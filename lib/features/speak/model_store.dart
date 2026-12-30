import 'dart:convert';
import 'dart:io';
import 'dart:isolate';

import 'package:archive/archive_io.dart';
import 'package:crypto/crypto.dart';
import 'package:drift/drift.dart';
import 'package:path/path.dart' as p;

import '../../core/database/database.dart';
import '../../core/storage.dart';
import '../../core/system/system_channel.dart';

enum ModelError { unsupported, incomplete, noSpace, damaged }

class ModelException implements Exception {
  const ModelException(this.error);
  final ModelError error;
}

/// A speech model that was unpacked and checked but not yet installed.
class ModelCandidate {
  const ModelCandidate({
    required this.folder,
    required this.name,
    required this.languages,
    required this.version,
    required this.license,
    required this.sha256,
    required this.sizeBytes,
  });
  final String folder;
  final String name;

  /// `en` for English-only models, otherwise `multi`.
  final String languages;
  final String version;
  final String license;

  /// Of the imported file, to compare with the publisher's value.
  final String sha256;
  final int sizeBytes;
}

bool supportsLanguage(SpeechModel m, String language) =>
    const {'en', 'nl'}.contains(language) && (m.languages == 'multi' || m.languages.split(',').contains(language));

Future<String> fileHash(String path) async => (await sha256.bind(File(path).openRead()).first).toString();

/// Opens the file named archive in [work], a zip or otherwise a tar.bz2.
T readPackage<T>(String work, bool zip, T Function(Archive archive) read) {
  final file = File(p.join(work, 'archive'));
  final InputFileStream input;
  if (zip) {
    input = InputFileStream(file.path);
  } else {
    final tar = p.join(work, 'archive.tar');
    final packed = InputFileStream(file.path);
    final out = OutputFileStream(tar);
    try {
      BZip2Decoder().decodeStream(packed, out);
    } finally {
      out.closeSync();
      packed.closeSync();
    }
    file.deleteSync(); // saves space for what follows
    input = InputFileStream(tar);
  }
  try {
    return read(zip ? ZipDecoder().decodeStream(input) : TarDecoder().decodeStream(input));
  } finally {
    input.closeSync();
  }
}

class ModelStore {
  ModelStore(this.db, this.storage, {this.freeSpace = SystemChannel.freeSpace});
  final AppDatabase db;
  final AppStorage storage;
  final Future<int?> Function() freeSpace;

  /// Copies and unpacks a Whisper archive (zip or tar.bz2) without installing it.
  Future<ModelCandidate> inspect(String fileName, Stream<List<int>> source, {int? size}) async {
    final lower = fileName.toLowerCase();
    final zip = lower.endsWith('.zip');
    if (!zip && !lower.endsWith('.tar.bz2')) throw const ModelException(ModelError.unsupported);
    final free = await freeSpace();
    // Archive, unpacked archive and extracted files exist side by side.
    if (free != null && size != null && free < size * 5) throw const ModelException(ModelError.noSpace);
    final work = Directory(p.join(storage.temp.path, 'model'));
    if (await work.exists()) await work.delete(recursive: true);
    await work.create(recursive: true);
    try {
      final archive = File(p.join(work.path, 'archive'));
      final sink = archive.openWrite();
      try {
        await sink.addStream(source);
      } finally {
        await sink.close();
      }
      final path = work.path;
      return await Isolate.run(() => _unpack(path, zip));
    } on ModelException {
      await work.delete(recursive: true);
      rethrow;
    } catch (_) {
      await work.delete(recursive: true);
      throw const ModelException(ModelError.damaged);
    }
  }

  static Future<ModelCandidate> _unpack(String work, bool zip) async {
    final hash = await fileHash(p.join(work, 'archive'));
    return readPackage(work, zip, (archive) => _extract(archive, work, hash));
  }

  static ModelCandidate _extract(Archive archive, String work, String hash) {
    // Entry names are only matched, never used as paths.
    final entries = archive.where((f) => f.isFile && !f.isSymbolicLink).toList();
    ArchiveFile? pick(RegExp pattern) {
      final found = entries.where((f) => pattern.hasMatch(p.posix.basename(f.name))).toList()
        ..sort((a, b) => a.size.compareTo(b.size)); // the quantized file is the smaller one
      return found.firstOrNull;
    }

    final encoder = pick(RegExp(r'encoder.*\.onnx$'));
    final decoder = pick(RegExp(r'decoder.*\.onnx$'));
    final tokens = pick(RegExp(r'tokens\.txt$'));
    if (encoder == null || decoder == null || tokens == null) throw const ModelException(ModelError.incomplete);
    final target = Directory(p.join(work, 'files'))..createSync();
    var total = 0;
    for (final (f, name) in [(encoder, 'encoder.onnx'), (decoder, 'decoder.onnx'), (tokens, 'tokens.txt')]) {
      final out = OutputFileStream(p.join(target.path, name));
      f.writeContent(out);
      out.closeSync();
      total += File(p.join(target.path, name)).lengthSync();
    }
    Map<String, dynamic> info = const {};
    final meta = entries.where((f) => p.posix.basename(f.name) == 'readzen-model.json' && f.size < 65536).firstOrNull;
    if (meta != null) info = jsonDecode(utf8.decode(meta.content)) as Map<String, dynamic>;
    final base = p.posix.basename(encoder.name).split(RegExp(r'[-_.]?encoder')).first;
    final english = base.endsWith('.en');
    return ModelCandidate(
      folder: target.path,
      name: '${info['name'] ?? 'Whisper ${base.isEmpty ? 'model' : base}'}',
      languages: '${info['languages'] ?? (english ? 'en' : 'multi')}',
      version: '${info['version'] ?? ''}',
      license: '${info['license'] ?? ''}',
      sha256: hash,
      sizeBytes: total,
    );
  }

  Future<void> install(ModelCandidate c) async {
    final folder = c.sha256.substring(0, 24);
    final target = Directory(p.join(storage.models.path, folder));
    if (await target.exists()) await target.delete(recursive: true);
    await Directory(c.folder).rename(target.path);
    await db.transaction(() async {
      await (db.delete(db.speechModels)..where((m) => m.folder.equals(folder))).go();
      await db
          .into(db.speechModels)
          .insert(
            SpeechModelsCompanion.insert(
              name: c.name,
              folder: folder,
              languages: c.languages,
              license: Value(c.license),
              version: Value(c.version),
              sha256: c.sha256,
              sizeBytes: c.sizeBytes,
              installedAt: DateTime.now(),
            ),
          );
    });
    await discard();
  }

  Future<void> discard() async {
    final work = Directory(p.join(storage.temp.path, 'model'));
    if (await work.exists()) await work.delete(recursive: true);
  }

  String folderOf(SpeechModel m) => p.join(storage.models.path, m.folder);

  Future<void> remove(SpeechModel m) async {
    await (db.delete(db.speechModels)..where((x) => x.id.equals(m.id))).go();
    final d = Directory(folderOf(m));
    if (await d.exists()) await d.delete(recursive: true);
  }
}
