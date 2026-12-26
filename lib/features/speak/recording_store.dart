import 'dart:io';

import 'package:path/path.dart' as p;

import '../../core/database/database.dart';
import '../../core/storage.dart';

class RecordingStore {
  RecordingStore(this.db, this.storage);
  final AppDatabase db;
  final AppStorage storage;

  String pathOf(String fileName) => p.join(storage.recordings.path, fileName);

  Future<void> deleteFile(String fileName) async {
    final f = File(pathOf(fileName));
    if (await f.exists()) await f.delete();
  }

  Future<void> delete(Recording r) async {
    await deleteFile(r.fileName);
    await (db.delete(db.recordings)..where((x) => x.id.equals(r.id))).go();
  }

  Future<void> deleteAll() async {
    for (final r in await db.select(db.recordings).get()) {
      await delete(r);
    }
  }

  /// Removes recordings past the retention time and audio that was never
  /// saved, such as after the app was closed during practice.
  Future<void> purge({required int keepDays, DateTime? now}) async {
    final rows = await db.select(db.recordings).get();
    final limit = (now ?? DateTime.now()).subtract(Duration(days: keepDays));
    final keep = <String>{};
    for (final r in rows) {
      if (keepDays > 0 && r.createdAt.isBefore(limit)) {
        await delete(r);
      } else {
        keep.add(r.fileName);
      }
    }
    if (!await storage.recordings.exists()) return;
    await for (final f in storage.recordings.list()) {
      if (f is File && !keep.contains(p.basename(f.path))) await f.delete();
    }
  }
}
