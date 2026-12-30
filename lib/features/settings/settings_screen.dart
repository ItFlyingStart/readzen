import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../core/database/database.dart';
import '../../core/providers.dart';
import '../../core/system/system_channel.dart';
import '../../core/theme/app_theme.dart';
import '../../engines/sound_player.dart';
import '../library/library_screen.dart' show showProblem, withProgress;
import '../narration/voice_store.dart';
import '../reader/reader_sheets.dart' show CheckpointChoice;
import '../speak/model_store.dart';
import '../speak/recording_store.dart';
import 'privacy_screen.dart';

String formatBytes(int bytes) => '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l;
    final prefs = ref.watch(prefsProvider);
    void put(String k, Object? v) => ref.read(prefsProvider.notifier).put(k, v);
    Widget section(String title, List<Widget> children) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 20, 16, 8),
          child: Semantics(
            header: true,
            child: Text(title, style: context.type.titleMedium?.copyWith(color: context.colors.primary)),
          ),
        ),
        ...children,
        const Divider(indent: 16, endIndent: 16),
      ],
    );
    Widget choice<T>(String label, T value, Map<T, String> options, ValueChanged<T?> on) => Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
      child: DropdownButtonFormField<T>(
        key: ValueKey((label, value)),
        initialValue: value,
        isExpanded: true,
        decoration: InputDecoration(labelText: label),
        items: [for (final e in options.entries) DropdownMenuItem(value: e.key, child: Text(e.value))],
        onChanged: on,
      ),
    );
    Widget toggle(String label, String hint, String key, bool value) =>
        SwitchListTile(title: Text(label), subtitle: Text(hint), value: value, onChanged: (v) => put(key, v));

    return Scaffold(
      appBar: AppBar(title: Text(l.settings)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(4, 0, 4, 32),
        children: [
          section(l.general, [
            choice<String?>(l.appLanguage, prefs.locale?.languageCode, {
              null: l.systemDefault,
              'en': l.english,
              'nl': l.dutch,
            }, (v) => put('locale', v)),
            choice<ThemeMode>(l.appTheme, prefs.themeMode, {
              ThemeMode.system: l.systemDefault,
              ThemeMode.dark: l.dark,
              ThemeMode.light: l.light,
            }, (v) => put('theme', v!.name)),
          ]),
          section(l.alertAndTraining, [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
              child: CheckpointChoice(value: prefs.checkpointWords),
            ),
            toggle(l.keepAlertness, l.keepAlertnessHint, 'trackAlertness', prefs.trackAlertness),
          ]),
          section(l.zenBreaks, [
            toggle(l.breakReminder, l.breakReminderHint(prefs.breakMinutes), 'breakReminders', prefs.breakReminders),
            choice<int>(l.remindAfter, prefs.breakMinutes, {
              for (final m in [10, 15, 20, 30, 45, 60]) m: l.minutesShort(m),
            }, (v) => put('breakMinutes', v)),
            toggle(l.sceneMotion, l.sceneMotionHint, 'sceneMotion', prefs.sceneMotion),
            toggle(l.keepBreaks, l.keepBreaksHint, 'trackBreaks', prefs.trackBreaks),
          ]),
          section(l.narration, [
            const _NaturalVoices(),
            ListTile(
              title: Text(l.voiceSettingsAndroid),
              subtitle: Text(l.voiceSettingsHint),
              trailing: const Icon(Icons.open_in_new),
              onTap: () async {
                final ok = await SystemChannel.openTtsSettings();
                if (!ok && context.mounted) toast(context, l.openTtsManually);
              },
            ),
          ]),
          section(l.practiseAloud, [
            const _Models(),
            choice<int>(l.keepRecordings, prefs.keepRecordingsDays, {
              0: l.untilDeleted,
              7: l.daysCount(7),
              30: l.daysCount(30),
            }, (v) => put('keepRecordingsDays', v)),
            const _Recordings(),
          ]),
          section(l.privacyAndData, [
            Padding(padding: const EdgeInsets.symmetric(horizontal: 16), child: Text(l.privacyText)),
            ListTile(
              leading: const Icon(Icons.history_toggle_off),
              title: Text(l.deleteHistory),
              subtitle: Text(l.deleteHistoryHint),
              onTap: () async {
                if (!await confirm(context, title: l.deleteHistory, body: l.deleteHistoryBody, action: l.delete)) return;
                await ref.read(dbProvider).deleteHistory();
                if (context.mounted) toast(context, l.deleted);
              },
            ),
            ListTile(
              leading: const Icon(Icons.delete_forever_outlined),
              title: Text(l.deleteEverything),
              subtitle: Text(l.deleteEverythingHint),
              onTap: () async {
                if (!await confirm(context, title: l.deleteEverything, body: l.deleteEverythingBody, action: l.delete)) return;
                await ref.read(dbProvider).deleteAll();
                await ref.read(storageProvider).wipe();
                ref.invalidate(naturalVoicesProvider);
                ref.read(prefsProvider.notifier).reset();
                if (context.mounted) context.go('/');
              },
            ),
          ]),
          section(l.about, [
            Padding(padding: const EdgeInsets.symmetric(horizontal: 16), child: Text(l.wellnessNote)),
            ListTile(title: Text(l.privacyPolicy), trailing: const Icon(Icons.chevron_right), onTap: () => context.push('/privacy')),
            ListTile(
              title: Text(l.sourceCode),
              subtitle: Text(l.sourceCodeHint),
              trailing: const Icon(Icons.open_in_new),
              onTap: () async {
                final ok = await SystemChannel.openLink(sourceUrl);
                if (!ok && context.mounted) toast(context, l.noBrowser);
              },
            ),
            ListTile(
              title: Text(l.licences),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => showLicensePage(context: context, applicationName: 'ReadZen'),
            ),
          ]),
        ],
      ),
    );
  }
}

class _NaturalVoices extends ConsumerWidget {
  const _NaturalVoices();

  Future<void> _add(BuildContext context, WidgetRef ref) async {
    final l = context.l;
    final access = ref.read(folderAccessProvider);
    try {
      final file = await access.pickDownload();
      if (file == null || !context.mounted) return;
      await withProgress(
        context,
        l.checkingVoices,
        () => ref.read(voiceStoreProvider).install((path) => access.copy(file, path), size: file.size),
      );
      // Someone who adds these voices wants to hear them.
      final prefs = ref.read(prefsProvider);
      for (final language in const ['en', 'nl']) {
        await ref.read(prefsProvider.notifier).put('narration:$language', {...prefs.narration(language).toJson(), 'voice': null});
      }
      ref.invalidate(naturalVoicesProvider);
      if (context.mounted) toast(context, l.voicesAdded);
    } on ModelException catch (e) {
      if (!context.mounted) return;
      await showProblem(context, l.importFailed, switch (e.error) {
        ModelError.noSpace => l.lowStorage,
        ModelError.damaged => l.modelDamaged,
        _ => l.voicesUnsupported(NaturalVoicePackage.file),
      });
    } catch (_) {
      if (context.mounted) await showProblem(context, l.importFailed, l.errStorage);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l;
    final size = ref.watch(naturalVoicesProvider).value;
    if (size != null) {
      return ListTile(
        leading: const Icon(Icons.record_voice_over_outlined),
        title: Text(l.naturalVoices),
        subtitle: Text(l.voicesInstalled(formatBytes(size))),
        trailing: IconButton(
          tooltip: l.removeVoices,
          icon: const Icon(Icons.delete_outline),
          onPressed: () async {
            if (!await confirm(context, title: l.removeVoices, body: l.removeVoicesBody, action: l.delete)) return;
            await ref.read(ttsProvider).stop();
            await ref.read(voiceStoreProvider).remove();
            ref.invalidate(naturalVoicesProvider);
          },
        ),
      );
    }
    return Column(
      children: [
        ListTile(
          leading: const Icon(Icons.record_voice_over_outlined),
          title: Text(l.getVoices),
          subtitle: Text(l.getVoicesHint),
          trailing: const Icon(Icons.open_in_new),
          onTap: () async {
            final ok = await SystemChannel.openLink(NaturalVoicePackage.url);
            if (!ok && context.mounted) toast(context, l.noBrowser);
          },
        ),
        ListTile(
          leading: const Icon(Icons.file_open_outlined),
          title: Text(l.addVoices),
          subtitle: Text(l.addVoicesHint),
          onTap: () => _add(context, ref),
        ),
      ],
    );
  }
}

class _Models extends ConsumerWidget {
  const _Models();

  Future<void> _import(BuildContext context, WidgetRef ref) async {
    final l = context.l;
    final file = await FilePicker.pickFile();
    if (file == null || !context.mounted) return;
    final store = ModelStore(ref.read(dbProvider), ref.read(storageProvider));
    try {
      final size = await file.length();
      if (!context.mounted) return;
      final c = await withProgress(context, l.checkingModel, () => store.inspect(file.name, file.readAsByteStream(), size: size));
      if (!context.mounted) return await store.discard();
      final yes = await confirm(
        context,
        title: l.installModel(c.name),
        body: l.modelDetails(
          formatBytes(c.sizeBytes),
          c.languages == 'multi' ? '${l.english}, ${l.dutch}' : l.english,
          c.version.isEmpty ? l.unknown : c.version,
          c.sha256,
        ),
        action: l.install,
      );
      yes ? await store.install(c) : await store.discard();
    } on ModelException catch (e) {
      if (!context.mounted) return;
      await showProblem(context, l.importFailed, switch (e.error) {
        ModelError.unsupported => l.modelUnsupported,
        ModelError.incomplete => l.modelIncomplete,
        ModelError.noSpace => l.lowStorage,
        ModelError.damaged => l.modelDamaged,
      });
    } catch (_) {
      if (context.mounted) await showProblem(context, l.importFailed, l.errStorage);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l;
    final models = ref.watch(modelsProvider).value ?? const [];
    return Column(
      children: [
        for (final m in models)
          ListTile(
            title: Text(m.name),
            subtitle: Text('${formatBytes(m.sizeBytes)} · ${m.languages == 'multi' ? '${l.english}, ${l.dutch}' : l.english}'),
            trailing: IconButton(
              tooltip: l.removeModel,
              icon: const Icon(Icons.delete_outline),
              onPressed: () async {
                if (!await confirm(context, title: l.removeModel, body: l.removeModelBody(m.name), action: l.delete)) return;
                await ModelStore(ref.read(dbProvider), ref.read(storageProvider)).remove(m);
              },
            ),
          ),
        ListTile(
          leading: const Icon(Icons.file_open_outlined),
          title: Text(l.importModel),
          subtitle: Text(l.importModelHint),
          onTap: () => _import(context, ref),
        ),
      ],
    );
  }
}

class _Recordings extends ConsumerWidget {
  const _Recordings();
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l;
    final all = ref.watch(recordingsProvider).value ?? const [];
    if (all.isEmpty) return const SizedBox.shrink();
    final store = RecordingStore(ref.watch(dbProvider), ref.watch(storageProvider));
    final books = {for (final b in ref.watch(booksProvider).value ?? const <Book>[]) b.id: b.title};
    final date = DateFormat.yMMMd(Localizations.localeOf(context).toString()).add_Hm();
    return ExpansionTile(
      title: Text(l.savedRecordings(all.length)),
      children: [
        for (final r in all) _RecordingTile(r, books[r.bookId] ?? '', date.format(r.createdAt), store),
        TextButton(
          onPressed: () async {
            if (await confirm(context, title: l.deleteAllRecordings, body: l.cannotUndo, action: l.delete)) await store.deleteAll();
          },
          child: Text(l.deleteAllRecordings),
        ),
      ],
    );
  }
}

class _RecordingTile extends ConsumerStatefulWidget {
  const _RecordingTile(this.recording, this.title, this.date, this.store);
  final Recording recording;
  final String title;
  final String date;
  final RecordingStore store;
  @override
  ConsumerState<_RecordingTile> createState() => _RecordingTileState();
}

class _RecordingTileState extends ConsumerState<_RecordingTile> {
  late final SoundPlayer _player;
  bool _playing = false;

  @override
  void initState() {
    super.initState();
    _player = ref.read(soundPlayerProvider)();
  }

  @override
  void dispose() {
    _player.dispose();
    super.dispose();
  }

  Future<void> _toggle() async {
    if (_playing) return _player.stop();
    setState(() => _playing = true);
    try {
      await _player.playFile(widget.store.pathOf(widget.recording.fileName));
    } catch (_) {
      if (mounted) toast(context, context.l.recordingFailed);
    }
    if (mounted) setState(() => _playing = false);
  }

  @override
  Widget build(BuildContext context) => ListTile(
    leading: IconButton(
      tooltip: _playing ? context.l.stop : context.l.replay,
      icon: Icon(_playing ? Icons.stop : Icons.play_arrow),
      onPressed: _toggle,
    ),
    title: Text(widget.title, maxLines: 1, overflow: TextOverflow.ellipsis),
    subtitle: Text(widget.date),
    trailing: IconButton(
      tooltip: context.l.delete,
      icon: const Icon(Icons.delete_outline),
      onPressed: () => widget.store.delete(widget.recording),
    ),
  );
}
