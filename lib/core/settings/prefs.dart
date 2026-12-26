import 'dart:async';
import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../database/database.dart';
import '../providers.dart';

/// Reader appearance and focus lens options.
@immutable
class ReaderSettings {
  const ReaderSettings({
    this.serif = true,
    this.fontSize = 18,
    this.lineHeight = 1.6,
    this.margin = 20,
    this.palette = 'midnight',
    this.lens = true,
    this.radius = 1,
    this.dimming = 0.6,
    this.lensPadding = 2,
    this.tint = true,
    this.enlarge = false,
    this.wpm = 180,
    this.haptics = false,
  });
  final bool serif;
  final double fontSize;
  final double lineHeight;
  final double margin;
  final String palette;
  final bool lens;
  final int radius;
  final double dimming;
  final double lensPadding;
  final bool tint;
  final bool enlarge;
  final int wpm;
  final bool haptics;

  Map<String, Object?> toJson() => {
    'serif': serif, 'fontSize': fontSize, 'lineHeight': lineHeight, 'margin': margin, 'palette': palette, 'lens': lens, //
    'radius': radius, 'dimming': dimming, 'lensPadding': lensPadding, 'tint': tint, 'enlarge': enlarge, 'wpm': wpm, 'haptics': haptics,
  };

  factory ReaderSettings.fromJson(Map<String, dynamic> j) {
    const d = ReaderSettings();
    double n(String k, double fallback) => (j[k] as num?)?.toDouble() ?? fallback;
    return ReaderSettings(
      serif: j['serif'] as bool? ?? d.serif,
      fontSize: n('fontSize', d.fontSize),
      lineHeight: n('lineHeight', d.lineHeight),
      margin: n('margin', d.margin),
      palette: j['palette'] as String? ?? d.palette,
      lens: j['lens'] as bool? ?? d.lens,
      radius: j['radius'] as int? ?? d.radius,
      dimming: n('dimming', d.dimming),
      lensPadding: n('lensPadding', d.lensPadding),
      tint: j['tint'] as bool? ?? d.tint,
      enlarge: j['enlarge'] as bool? ?? d.enlarge,
      wpm: j['wpm'] as int? ?? d.wpm,
      haptics: j['haptics'] as bool? ?? d.haptics,
    );
  }

  ReaderSettings change(String key, Object value) => ReaderSettings.fromJson({...toJson(), key: value});
}

enum LibrarySort { recent, title, author, progress }

/// All preferences, held in memory and written through to the database.
@immutable
class Prefs {
  const Prefs([this.values = const {}]);
  final Map<String, Object?> values;

  T _get<T>(String key, T fallback) => values[key] is T ? values[key] as T : fallback;

  Locale? get locale => values['locale'] == null ? null : Locale(values['locale']! as String);
  ThemeMode get themeMode => ThemeMode.values.byName(_get('theme', 'dark'));

  LibrarySort get librarySort => LibrarySort.values.asNameMap()[values['librarySort']] ?? LibrarySort.recent;
  bool get libraryList => _get('libraryList', false);

  int get checkpointWords => _get('checkpointWords', 500);
  bool get trackAlertness => _get('trackAlertness', true);

  bool get breakReminders => _get('breakReminders', false);
  int get breakMinutes => _get('breakMinutes', 20);
  bool get trackBreaks => _get('trackBreaks', true);
  bool get breakSound => _get('breakSound', false);
  double get breakVolume => (values['breakVolume'] as num?)?.toDouble() ?? 0.5;

  bool get followSpeech => _get('followSpeech', true);
  NarrationPrefs narration(String language) =>
      NarrationPrefs.fromJson((values['narration:$language'] as Map?)?.cast<String, dynamic>() ?? const {});

  bool get speakConsent => _get('speakConsent', false);

  /// Days to keep saved recordings; zero keeps them until deleted.
  int get keepRecordingsDays => _get('keepRecordingsDays', 0);

  ReaderSettings reader(int bookId) {
    final own = values['reader:$bookId'] ?? values['reader'];
    return own == null ? const ReaderSettings() : ReaderSettings.fromJson((own as Map).cast<String, dynamic>());
  }

  /// Session length of the reading strategy the user chose for a book.
  int? strategyMinutes(int bookId) => values['strategy:$bookId'] as int?;

  bool hasOwnReader(int bookId) => values['reader:$bookId'] != null;
}

@immutable
class NarrationPrefs {
  const NarrationPrefs({this.voice, this.rate = 1, this.pitch = 1, this.volume = 1});
  final String? voice;
  final double rate;
  final double pitch;
  final double volume;
  factory NarrationPrefs.fromJson(Map<String, dynamic> j) => NarrationPrefs(
    voice: j['voice'] as String?,
    rate: (j['rate'] as num?)?.toDouble() ?? 1,
    pitch: (j['pitch'] as num?)?.toDouble() ?? 1,
    volume: (j['volume'] as num?)?.toDouble() ?? 1,
  );
  Map<String, Object?> toJson() => {'voice': voice, 'rate': rate, 'pitch': pitch, 'volume': volume};
}

Future<Prefs> loadPrefs(AppDatabase db) async {
  final rows = await db.select(db.preferences).get();
  return Prefs({for (final r in rows) r.key: jsonDecode(r.value)});
}

class PrefsNotifier extends Notifier<Prefs> {
  PrefsNotifier(this._initial);
  final Prefs _initial;
  @override
  Prefs build() => _initial;

  /// Stores [value]; null removes the key.
  Future<void> put(String key, Object? value) {
    final next = {...state.values};
    value == null ? next.remove(key) : next[key] = value;
    state = Prefs(next);
    final db = ref.read(dbProvider);
    return value == null
        ? (db.delete(db.preferences)..where((p) => p.key.equals(key))).go()
        : db.into(db.preferences).insertOnConflictUpdate(PreferencesCompanion.insert(key: key, value: jsonEncode(value)));
  }

  void reset() => state = const Prefs();
}
