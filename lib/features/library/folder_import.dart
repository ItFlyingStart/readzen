import 'dart:io';

import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;

import '../../core/storage.dart';
import '../../core/text/blocks.dart';
import 'book_repository.dart';
import 'categories.dart';

class FolderFile {
  const FolderFile({required this.uri, required this.name, this.size, this.folders = const []});
  final String uri;
  final String name;
  final int? size;

  /// Names of the folders between the picked folder and the file.
  final List<String> folders;
}

class PickedFolder {
  const PickedFolder(this.name, this.files);
  final String name;
  final List<FolderFile> files;
}

abstract class FolderAccess {
  /// Null when the user cancels.
  Future<PickedFolder?> pick();

  /// Lets the user choose one file, starting in Downloads. Null when cancelled.
  Future<FolderFile?> pickDownload();
  Future<void> copy(FolderFile file, String path);
}

class AndroidFolderAccess implements FolderAccess {
  static const _channel = MethodChannel('readzen/system');

  @override
  Future<PickedFolder?> pick() async {
    final r = await _channel.invokeMapMethod<String, Object?>('pickFolder');
    if (r == null) return null;
    return PickedFolder(r['name']! as String, [
      for (final f in (r['files']! as List).cast<Map<Object?, Object?>>())
        FolderFile(
          uri: f['uri']! as String,
          name: f['name']! as String,
          size: f['size'] as int?,
          folders: (f['folders']! as List).cast<String>(),
        ),
    ]);
  }

  @override
  Future<FolderFile?> pickDownload() async {
    final f = await _channel.invokeMapMethod<String, Object?>('pickDownload');
    return f == null ? null : FolderFile(uri: f['uri']! as String, name: f['name']! as String, size: f['size'] as int?);
  }

  @override
  Future<void> copy(FolderFile file, String path) => _channel.invokeMethod('copyDocument', {'uri': file.uri, 'path': path});
}

class FolderImportReport {
  final imported = <int>[];
  int duplicates = 0;
  final failed = <(String, ImportError)>[];
}

/// Imports files one at a time, so one bad file never stops the rest.
class FolderImporter {
  FolderImporter({required this.access, required this.repository, required this.storage, required this.genreName, required this.other});
  final FolderAccess access;
  final BookRepository repository;
  final AppStorage storage;
  final String Function(Genre) genreName;

  /// Category for books that give no clue.
  final String other;
  bool _cancelled = false;

  /// Stops after the current book. Books already imported stay.
  void cancel() => _cancelled = true;

  Future<FolderImportReport> run(PickedFolder folder, List<FolderFile> files, void Function(int done, FolderFile file) onProgress) async {
    final report = FolderImportReport();
    for (final (i, f) in files.indexed) {
      if (_cancelled) break;
      onProgress(i, f);
      final copy = File(p.join(storage.temp.path, 'folder-import'));
      try {
        if ((f.size ?? 0) > BookRepository.maxFile) throw const ImportException(ImportError.tooLarge);
        await access.copy(f, copy.path);
        final r = await repository.import(f.name, copy.openRead());
        if (r.duplicate) {
          report.duplicates++;
          continue;
        }
        report.imported.add(r.bookId);
        final category = suggestCategory(
          title: r.title,
          author: r.author,
          subjects: r.subjects,
          folders: f.folders,
          root: folder.name,
          genreName: genreName,
        );
        await repository.db.assignCategory(r.bookId, category ?? other);
      } on ImportException catch (e) {
        report.failed.add((f.name, e.error));
      } catch (_) {
        report.failed.add((f.name, ImportError.storage));
      } finally {
        if (await copy.exists()) await copy.delete();
      }
    }
    return report;
  }
}
