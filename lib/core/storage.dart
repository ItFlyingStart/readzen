import 'dart:io';

import 'package:path/path.dart' as p;

/// App-private folders. Nothing here is visible to other apps or backed up.
class AppStorage {
  const AppStorage(this.root);
  final Directory root;

  Directory dir(String name) => Directory(p.join(root.path, name));
  Directory get books => dir('books');
  Directory get recordings => dir('recordings');
  Directory get models => dir('models');
  Directory get voices => dir('voices');
  Directory get temp => dir('incoming');

  Future<void> prepare() async {
    // Anything in here belongs to an import that never finished.
    if (await temp.exists()) await temp.delete(recursive: true);
    for (final d in [books, recordings, models, voices, temp]) {
      await d.create(recursive: true);
    }
  }

  Future<void> wipe() async {
    for (final d in [books, recordings, models, voices, temp]) {
      if (await d.exists()) await d.delete(recursive: true);
      await d.create(recursive: true);
    }
  }
}
