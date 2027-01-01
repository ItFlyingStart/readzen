import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import 'app.dart';
import 'core/database/database.dart';
import 'core/providers.dart';
import 'core/settings/prefs.dart';
import 'core/storage.dart';
import 'features/speak/recording_store.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  LicenseRegistry.addLicense(() async* {
    yield LicenseEntryWithLineBreaks(['Inter', 'Lora'], await rootBundle.loadString('assets/fonts/OFL.txt'));
    yield LicenseEntryWithLineBreaks(['Open English WordNet'], await rootBundle.loadString('assets/dictionary/LICENSE.txt'));
  });
  final db = AppDatabase();
  final storage = AppStorage(Directory(p.join((await getApplicationSupportDirectory()).path, 'readzen')));
  await storage.prepare();
  final prefs = await loadPrefs(db);
  await db.closeInterruptedBreaks();
  unawaited(RecordingStore(db, storage).purge(keepDays: prefs.keepRecordingsDays));
  runApp(
    ProviderScope(
      overrides: [
        dbProvider.overrideWithValue(db),
        storageProvider.overrideWithValue(storage),
        prefsProvider.overrideWith(() => PrefsNotifier(prefs)),
      ],
      child: const ReadZenApp(),
    ),
  );
}
