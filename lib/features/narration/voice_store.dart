import 'dart:io';
import 'dart:isolate';

import 'package:archive/archive_io.dart';
import 'package:path/path.dart' as p;

import '../../core/storage.dart';
import '../../core/system/system_channel.dart';
import '../../engines/tts/natural_tts.dart';
import '../speak/model_store.dart';

/// The natural voices this version works with: Supertonic 3 for sherpa-onnx.
abstract final class NaturalVoicePackage {
  static const file = 'sherpa-onnx-supertonic-3-tts-int8-2026-05-11.tar.bz2';
  static const url = 'https://github.com/k2-fsa/sherpa-onnx/releases/download/tts-models/$file';
  static const sha256 = '82fa96f91c4ef8abaae3a14a3f4153facf88bed821d1f7331cec2700f432c427';
}

class VoiceStore {
  VoiceStore(this.storage, {this.freeSpace = SystemChannel.freeSpace, this.sha256 = NaturalVoicePackage.sha256});
  final AppStorage storage;
  final Future<int?> Function() freeSpace;

  /// Only this exact file is accepted: a damaged one would end the app.
  final String sha256;

  static Directory folder(AppStorage storage) => Directory(p.join(storage.voices.path, 'supertonic-3'));

  /// Bytes the installed voices take, or null when there are none.
  Future<int?> installed() async {
    var total = 0;
    for (final name in naturalVoiceFiles) {
      final f = File(p.join(folder(storage).path, name));
      if (!await f.exists()) return null;
      total += await f.length();
    }
    return total;
  }

  Future<void> install(Stream<List<int>> source, {int? size}) async {
    final free = await freeSpace();
    // The unpacked archive and the extracted files exist side by side.
    if (free != null && size != null && free < size * 3) throw const ModelException(ModelError.noSpace);
    final work = Directory(p.join(storage.temp.path, 'voices'));
    if (await work.exists()) await work.delete(recursive: true);
    await work.create(recursive: true);
    try {
      final sink = File(p.join(work.path, 'archive')).openWrite();
      try {
        await sink.addStream(source);
      } finally {
        await sink.close();
      }
      final (path, expected) = (work.path, sha256);
      await Isolate.run(() => _unpack(path, expected));
      final target = folder(storage);
      if (await target.exists()) await target.delete(recursive: true);
      await target.parent.create(recursive: true);
      await Directory(p.join(work.path, 'files')).rename(target.path);
    } on ModelException {
      rethrow;
    } catch (_) {
      throw const ModelException(ModelError.damaged);
    } finally {
      if (await work.exists()) await work.delete(recursive: true);
    }
  }

  static Future<void> _unpack(String work, String expected) async {
    if (await fileHash(p.join(work, 'archive')) != expected) throw const ModelException(ModelError.unsupported);
    readPackage(work, false, (archive) {
      final target = Directory(p.join(work, 'files'))..createSync();
      for (final name in naturalVoiceFiles) {
        // Entry names are only matched, never used as paths.
        final entry = archive.where((f) => f.isFile && !f.isSymbolicLink && p.posix.basename(f.name) == name).firstOrNull;
        if (entry == null) throw const ModelException(ModelError.incomplete);
        final out = OutputFileStream(p.join(target.path, name));
        entry.writeContent(out);
        out.closeSync();
      }
    });
  }

  Future<void> remove() async {
    final d = folder(storage);
    if (await d.exists()) await d.delete(recursive: true);
  }
}
