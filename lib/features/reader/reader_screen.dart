import 'dart:async';

import 'package:drift/drift.dart' show Value;
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/database/database.dart';
import '../../core/providers.dart';
import '../../core/settings/focus_settings.dart';
import '../../core/settings/prefs.dart';
import '../../core/system/system_channel.dart';
import '../../core/text/blocks.dart';
import '../../core/text/segmentation.dart';
import '../../core/theme/app_theme.dart';
import '../../engines/tts/local_tts.dart' show TtsException;
import '../alert/sprint.dart';
import '../course/course.dart';
import '../dictionary/dictionary.dart';
import '../dictionary/word_panel.dart';
import '../focus_lens/focus_sheet.dart';
import '../home/home_screen.dart' show goalText;
import '../library/library_screen.dart' show editBook;
import '../library/reading_strategy.dart' show personalPace;
import '../library/strategy_sheet.dart';
import '../narration/narration_bar.dart';
import '../narration/narration_controller.dart';
import '../zen/break_screen.dart';
import 'book_search.dart';
import 'reader_controller.dart';
import 'reader_sheets.dart';
import 'reader_view.dart';

String formatDuration(Duration d) {
  final s = d.inSeconds < 0 ? 0 : d.inSeconds;
  return '${(s ~/ 60).toString().padLeft(2, '0')}:${(s % 60).toString().padLeft(2, '0')}';
}

/// Words a minute, measured once there is enough reading to measure.
final _paceStartProvider = Provider.autoDispose.family<int, int>(
  (ref, bookId) => startPace(bookId, ref.watch(speedResultsProvider).value ?? const [], ref.watch(sessionsProvider).value ?? const []),
);
final _paceProvider = Provider.autoDispose<int>((ref) => personalPace(ref.watch(sessionsProvider).value ?? const []));

class ReaderScreen extends ConsumerStatefulWidget {
  const ReaderScreen({super.key, required this.bookId, this.practise = false});
  final int bookId;

  /// Go straight to practising the current paragraph aloud.
  final bool practise;
  @override
  ConsumerState<ReaderScreen> createState() => _ReaderScreenState();
}

class _ReaderScreenState extends ConsumerState<ReaderScreen> with WidgetsBindingObserver {
  late final ReaderController c;
  late final NarrationController narration;
  bool _ready = false;
  bool _missing = false;
  bool _controls = false;
  bool _details = false;
  bool _wasSpeaking = false;
  bool _warned = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    HardwareKeyboard.instance.addHandler(_key);
    final prefs = ref.read(prefsProvider.notifier);
    final db = ref.read(dbProvider);
    c = ReaderController(db: db, prefs: () => ref.read(prefsProvider), putPref: prefs.put, now: ref.read(nowProvider));
    narration = NarrationController(
      tts: ref.read(ttsProvider),
      focus: ref.read(audioFocusProvider),
      prefs: () => ref.read(prefsProvider).narration(_language),
      onSpeech: c.onSpeech,
      nextChapter: () async {
        if (!c.hasNext) return null;
        await c.goTo(c.chapter!.index + 1, 0);
        return NarrationText(c.chapter!.text, c.chapter!.sentences);
      },
      onListened: (at, seconds) => db
          .into(db.listeningSessions)
          .insert(ListeningSessionsCompanion.insert(bookId: Value(widget.bookId), startedAt: at, seconds: seconds)),
    )..addListener(_narrationChanged);
    // A message would cover what can be done with the selected text.
    c.selection.addListener(() => c.selection.value == null ? null : ScaffoldMessenger.of(context).removeCurrentSnackBar());
    c.load(widget.bookId).then((ok) {
      if (!mounted) return;
      setState(() => ok ? _ready = true : _missing = true);
      if (ok && widget.practise) WidgetsBinding.instance.addPostFrameCallback((_) => _speakHere());
    });
  }

  /// Page turning with a keyboard, a remote or, when chosen, the volume buttons.
  bool _key(KeyEvent e) {
    if (!_ready || !mounted || ModalRoute.of(context)?.isCurrent != true) return false;
    final volume = ref.read(prefsProvider).volumeTurns && !narration.active;
    final direction = switch (e.logicalKey) {
      LogicalKeyboardKey.pageDown || LogicalKeyboardKey.arrowRight => 1,
      LogicalKeyboardKey.pageUp || LogicalKeyboardKey.arrowLeft => -1,
      LogicalKeyboardKey.audioVolumeDown when volume => 1,
      LogicalKeyboardKey.audioVolumeUp when volume => -1,
      _ => 0,
    };
    if (direction == 0) return false;
    if (e is KeyDownEvent) c.turnPage?.call(direction);
    return true;
  }

  /// Speech needs a language; without one in the book, use the app's.
  String get _language => c.book.language.isEmpty ? Localizations.localeOf(context).languageCode : c.book.language;

  void _narrationChanged() {
    if (narration.speaking != _wasSpeaking) {
      _wasSpeaking = narration.speaking;
      // Listening time is recorded separately from reading time.
      _wasSpeaking ? c.suspend('narration') : c.unsuspend('narration');
    }
    if (mounted) setState(() {});
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (!_ready) return;
    if (state == AppLifecycleState.resumed) {
      c.unsuspend('background');
    } else if (state == AppLifecycleState.inactive) {
      c.flush();
    } else if (state == AppLifecycleState.hidden || state == AppLifecycleState.paused) {
      narration.pause(); // speech is foreground only
      c.suspend('background');
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    HardwareKeyboard.instance.removeHandler(_key);
    narration
      ..removeListener(_narrationChanged)
      ..dispose();
    c.dispose();
    super.dispose();
  }

  Future<T?> _sheet<T>(String title, Widget child) async {
    c.suspend('sheet');
    final r = await showAppSheet<T>(context, title: title, children: [child]);
    if (mounted) c.unsuspend('sheet');
    return r;
  }

  void _listen([int? offset]) => narration.start(NarrationText(c.chapter!.text, c.chapter!.sentences), offset ?? c.offset, _language);

  Future<void> _bookmark(int offset, {bool withNote = false}) async {
    final db = ref.read(dbProvider);
    final text = c.chapter!.text;
    var end = offset + 120 > text.length ? text.length : offset + 120;
    if (end < text.length && (text.codeUnitAt(end) & 0xFC00) == 0xDC00) end--;
    final row = await db
        .into(db.bookmarks)
        .insertReturning(
          BookmarksCompanion.insert(
            bookId: c.book.id,
            chapter: c.chapter!.index,
            textOffset: offset,
            excerpt: text.substring(offset, end).replaceAll('\n', ' ').trim(),
            createdAt: DateTime.now(),
          ),
        );
    if (!mounted) return;
    withNote ? await editNote(context, db, row) : toast(context, context.l.bookmarkAdded);
  }

  String _selected() => c.chapter!.text.substring(c.selection.value!.start, c.selection.value!.end);

  Future<void> _highlight(TextSpanRange range, {bool withNote = false}) async {
    final db = ref.read(dbProvider);
    final row = await db.addHighlight(c.book.id, c.chapter!.index, range, c.chapter!.text);
    c.selection.value = null;
    if (withNote && mounted) await editHighlightNote(context, db, row);
  }

  Future<void> _copy(String text) async {
    await Clipboard.setData(ClipboardData(text: text));
    if (mounted) toast(context, context.l.copied);
  }

  /// Hands [text] to another app with [open]. ReadZen itself has no internet.
  Future<void> _handOver(String text, Future<bool> Function(String) open, String noApp) async {
    c.selection.value = null;
    if (text.length > 5000) return toast(context, context.l.textTooLong); // the limit of most translation apps
    if (!await open(text) && mounted) toast(context, noApp);
  }

  void _translate(String text) => _handOver(text, SystemChannel.translate, context.l.noDictionary);

  Future<void> _explain(String text) async {
    c.selection.value = null;
    final question = await _sheet<String>(context.l.explain, const ExplainPanel());
    if (question != null && mounted) await _handOver('$question\n\n$text', SystemChannel.send, context.l.noAppForText);
  }

  /// Says one word in the voice that reads the book.
  Future<void> _sayWord(String word) async {
    narration.pause();
    final tts = ref.read(ttsProvider), prefs = ref.read(prefsProvider).narration(_language);
    try {
      final voices = await tts.offlineVoices('en');
      final voice = voices.where((v) => v.name == prefs.voice).firstOrNull ?? voices.firstOrNull;
      if (voice != null) {
        await tts.stop();
        await tts.speak(word, voice: voice, rate: prefs.rate, pitch: prefs.pitch, volume: prefs.volume);
      } else if (mounted) {
        toast(context, context.l.noOfflineVoice(languageName(context, 'en')));
      }
    } on TtsException {
      if (mounted) toast(context, context.l.speechFailed);
    }
  }

  Future<void> _wikipedia(String word) async {
    final page = Uri.https('en.wikipedia.org', '/wiki/Special:Search', {'search': word});
    if (!await SystemChannel.openLink('$page') && mounted) toast(context, context.l.noBrowser);
  }

  /// What can be done with the selected text, and the meaning of an English word.
  Widget _selectionBar(ThemeData theme, TextSpanRange selected, double room) {
    final word = room > 0 && _language == 'en' ? Dictionary.wordIn(_selected()) : null;
    return Theme(
      data: theme,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        spacing: 8,
        children: [
          _selectionTools(),
          if (word != null)
            Builder(
              builder: (context) => Material(
                color: context.colors.surfaceContainer,
                elevation: 3,
                borderRadius: BorderRadius.circular(Radii.card),
                clipBehavior: Clip.antiAlias,
                child: ConstrainedBox(
                  constraints: BoxConstraints(maxHeight: room),
                  child: WordPanel(word: word, onSay: _sayWord, onWikipedia: _wikipedia),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _selectionTools() => Builder(
    builder: (context) {
      final l = context.l;
      return Material(
        color: context.colors.surfaceContainer,
        elevation: 3,
        borderRadius: BorderRadius.circular(Radii.card),
        clipBehavior: Clip.antiAlias,
        child: Padding(
          padding: const EdgeInsets.all(8),
          child: Row(
            children: [
              _Tool(Icons.border_color_outlined, l.highlight, () => _highlight(c.selection.value!)),
              _Tool(Icons.translate, l.translate, () => _translate(_selected())),
              _Tool(Icons.lightbulb_outline, l.explain, () => _explain(_selected())),
              _Tool(Icons.copy, l.copy, () {
                final text = _selected();
                c.selection.value = null;
                _copy(text);
              }),
              _Tool(Icons.more_horiz, l.more, () {
                final at = c.selection.value!.start;
                final block = c.chapter!.blocks.where((b) => at >= b.start && at < b.end).firstOrNull;
                if (block != null) _blockMenu(block, at, selected: c.selection.value);
                c.selection.value = null;
              }),
            ],
          ),
        ),
      );
    },
  );

  /// Shows marked text with its note.
  void _openHighlight(Highlight h) {
    final l = context.l;
    final db = ref.read(dbProvider);
    _sheet<void>(
      l.highlight,
      Builder(
        builder: (context) => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 8,
          children: [
            Text(h.excerpt, maxLines: 8, overflow: TextOverflow.ellipsis),
            if (h.note.isNotEmpty) Text(h.note, style: context.type.bodyMedium?.copyWith(color: context.colors.onSurfaceVariant)),
            _item(Icons.edit_note, h.note.isEmpty ? l.addNote : l.editNote, () => editHighlightNote(this.context, db, h)),
            _item(Icons.copy, l.copy, () => _copy(h.excerpt)),
            _item(Icons.delete_outline, l.removeHighlight, () => (db.delete(db.highlights)..where((x) => x.id.equals(h.id))).go()),
          ],
        ),
      ),
    );
  }

  Future<void> _search() async {
    c.suspend('sheet');
    final hit = await Navigator.of(context).push<SearchHit>(
      MaterialPageRoute(
        builder: (_) => SearchScreen(db: ref.read(dbProvider), bookId: widget.bookId),
      ),
    );
    if (!mounted) return;
    c.unsuspend('sheet');
    if (hit == null) return;
    await c.goTo(hit.chapter, hit.range.start, remember: true);
    if (mounted) c.found.value = hit.range;
  }

  Widget _item(IconData icon, String label, VoidCallback run) => Builder(
    builder: (context) => ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Icon(icon),
      title: Text(label),
      onTap: () {
        Navigator.pop(context);
        run();
      },
    ),
  );

  /// Options for a paragraph, and for the [selected] words in it.
  void _blockMenu(TextBlock block, int offset, {TextSpanRange? selected}) {
    final l = context.l;
    final text = c.chapter!.text;
    final paragraph = text.substring(block.start, block.end);
    _sheet<void>(
      l.paragraphOptions,
      Column(
        children: [
          if (selected != null)
            _item(
              Icons.menu_book_outlined,
              l.lookUp,
              () => _handOver(text.substring(selected.start, selected.end), SystemChannel.lookUp, l.noDictionary),
            ),
          _item(Icons.translate, l.translateParagraph, () => _translate(paragraph)),
          _item(Icons.lightbulb_outline, l.explainParagraph, () => _explain(paragraph)),
          _item(Icons.headphones, l.listenFromHere, () => _listen(offset)),
          _item(Icons.record_voice_over_outlined, l.practiseAloud, () => _speak(block)),
          _item(Icons.bookmark_add_outlined, l.addBookmark, () => _bookmark(offset)),
          _item(
            Icons.edit_note,
            l.addNote,
            () => selected == null ? _bookmark(offset, withNote: true) : _highlight(selected, withNote: true),
          ),
        ],
      ),
    );
  }

  Future<void> _speak(TextBlock b) async {
    await narration.stop();
    if (!mounted) return;
    c.suspend('speak');
    await context.push('/speak/${c.book.id}/${c.chapter!.index}/${b.start}/${b.end}');
    if (mounted) c.unsuspend('speak');
  }

  void _speakHere() {
    final b = c.chapter?.blocks.where((b) => b.end > b.start && b.end >= c.offset).firstOrNull;
    if (b != null && mounted) _speak(b);
  }

  Future<void> _focusSheet() async {
    c.stopSkimming(); // the lens takes its place
    final before = ref.read(prefsProvider).focus(widget.bookId);
    setState(() => _controls = false); // show the page with the new lens
    await _sheet<void>(context.l.focusLens, FocusPanel(bookId: widget.bookId));
    if (!mounted) return;
    final now = ref.read(prefsProvider).focus(widget.bookId);
    // Switching it on is asking for it. Later on it waits for the play button.
    if (now.auto && !before.auto && !narration.active) c.startAuto();
  }

  Future<void> _takeBreak(String path) async {
    narration.pause();
    c.suspend('break');
    final completed = await context.push<bool>(path) ?? false;
    if (!mounted) return;
    c.unsuspend('break');
    if (completed) c.reminder.completed(c.clock.elapsed);
  }

  Future<void> _breakMenu() async {
    final path = await _sheet<String>(context.l.takeBreak, const BreakChoices());
    if (path != null && mounted) await _takeBreak(path);
  }

  Future<void> _sprintSetup() async {
    final r = await _sheet<({int? minutes, int? words})>(
      context.l.startSprint,
      SprintPanel(suggested: ref.read(prefsProvider).strategyMinutes(widget.bookId)),
    );
    c.applyPrefs();
    if (r == null) return;
    c.startSprint(
      time: r.minutes == null ? null : Duration(minutes: r.minutes!),
      words: r.words,
    );
  }

  Future<void> _paceSetup({int? suggested, int minutes = 3}) async {
    final r = await _sheet<({int wpm, int minutes})>(
      context.l.paceTraining,
      PacePanel(wpm: suggested ?? ref.read(_paceStartProvider(widget.bookId)), minutes: minutes),
    );
    if (r == null || !mounted) return;
    narration.stop();
    c.stopSkimming();
    final prefs = ref.read(prefsProvider);
    final focus = prefs.focus(widget.bookId);
    if (!focus.on) await ref.read(prefsProvider.notifier).put('focus:${widget.bookId}', focus.change('on', true).toJson());
    if (!mounted) return;
    setState(() => _controls = false);
    c
      ..applyPrefs()
      ..startPace(r.wpm, Duration(minutes: r.minutes));
  }

  /// Keeps the judgement and proposes the next round.
  Future<void> _ratePace(int understanding) async {
    final round = c.pace!;
    await c.endPace(understanding);
    if (mounted) await _paceSetup(suggested: nextPace(round.wpm, understanding), minutes: round.target.inMinutes);
  }

  void _skim() {
    if (c.skimming) return c.stopSkimming();
    narration.stop();
    setState(() => _controls = false);
    c.startSkimming();
  }

  Future<void> _mode() async {
    final m = await _sheet<ReadingMode>(context.l.readingMode, ModePanel(current: c.mode));
    if (m == null || !mounted) return;
    await c.setMode(m);
    if (m == ReadingMode.alert && !c.sprint.isOpen && mounted) await _sprintSetup();
  }

  Future<void> _strategy() async {
    c.suspend('sheet');
    try {
      await showStrategy(context, widget.bookId, onUse: c.setMode);
    } finally {
      if (mounted) c.unsuspend('sheet');
    }
  }

  Future<void> _alertness() async {
    final l = context.l;
    final rating = await _sheet<int>(l.howAlert, const AlertnessPanel());
    if (rating == null || !mounted) return;
    final db = ref.read(dbProvider);
    if (ref.read(prefsProvider).trackAlertness) {
      await db
          .into(db.alertnessChecks)
          .insert(AlertnessChecksCompanion.insert(bookId: Value(c.book.id), rating: rating, mode: c.mode.name, createdAt: DateTime.now()));
    }
    if (rating < 3 || !mounted) return;
    final very = rating == 4;
    final choice = await _sheet<String>(
      very ? l.timeToRest : l.takeItEasy,
      Builder(
        builder: (context) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 8,
          children: [
            Text(very ? l.timeToRestHint : l.takeItEasyHint),
            if (very) FilledButton(onPressed: () => Navigator.pop(context, 'stop'), child: Text(l.stopReading)),
            FilledButton.tonal(onPressed: () => Navigator.pop(context, 'break'), child: Text(l.movementBreak)),
            if (!very) FilledButton.tonal(onPressed: () => Navigator.pop(context, 'short'), child: Text(l.shorterSprint)),
            if (!very) OutlinedButton(onPressed: () => Navigator.pop(context, 'stop'), child: Text(l.stopReading)),
            TextButton(onPressed: () => Navigator.pop(context), child: Text(l.keepReading)),
          ],
        ),
      ),
    );
    if (!mounted) return;
    switch (choice) {
      case 'stop':
        context.pop();
      case 'break':
        await _takeBreak('/break/movement');
      case 'short':
        c.startSprint(time: const Duration(minutes: 3));
    }
  }

  Future<void> _checkpoint() async {
    final chapter = c.chapter!.index, offset = c.offset;
    final r = await _sheet<({String status, String note})>(context.l.checkpoint, const CheckpointPanel());
    c.closeNotice(ReaderNotice.checkpoint);
    if (r == null) return; // skipped questions are not recorded
    final db = ref.read(dbProvider);
    await db
        .into(db.checkpoints)
        .insert(
          CheckpointsCompanion.insert(
            bookId: c.book.id,
            chapter: chapter,
            textOffset: offset,
            status: r.status,
            note: Value(r.note),
            createdAt: DateTime.now(),
          ),
        );
  }

  void _step(int delta) {
    c.touch();
    if (c.move(delta) && ref.read(prefsProvider).focus(widget.bookId).haptics) HapticFeedback.selectionClick();
  }

  void _contents() {
    setState(() => _controls = false);
    _sheet<void>(context.l.contents, ContentsPanel(controller: c));
  }

  void _more() {
    final l = context.l;
    _sheet<void>(
      c.book.title,
      Column(
        children: [
          const _TodayRow(),
          _item(Icons.search, l.searchBook, _search),
          _item(Icons.edit_outlined, l.bookDetails, () => editBook(context, ref, c.book)),
          _item(Icons.tune, l.readingTools, _tools),
        ],
      ),
    );
  }

  /// Everything that is not needed to simply read.
  void _tools() {
    final l = context.l;
    _sheet<void>(
      l.readingTools,
      Column(
        children: [
          _item(modeIcon(c.mode), '${l.readingMode}: ${modeName(context, c.mode)}', _mode),
          _item(Icons.route_outlined, l.strategy, _strategy),
          _item(Icons.timer_outlined, l.startSprint, _sprintSetup),
          _item(Icons.speed, l.paceTraining, _paceSetup),
          _item(Icons.filter_list, c.skimming ? l.stopSkimming : l.skimChapter, _skim),
          _item(Icons.record_voice_over_outlined, l.practiseAloud, _speakHere),
          _item(Icons.spa_outlined, l.takeBreak, _breakMenu),
          _item(Icons.bolt_outlined, l.howAlert, _alertness),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    if (!_ready) {
      return Scaffold(
        appBar: AppBar(),
        body: Center(child: _missing ? Text(l.bookMissing) : const CircularProgressIndicator()),
      );
    }
    ref.listen(prefsProvider, (_, _) => c.applyPrefs());
    final settings = ref.watch(prefsProvider).reader(widget.bookId);
    final lens = ref.watch(prefsProvider).focus(widget.bookId);
    final skimLens = lens.change('on', false);
    final pace = ref.watch(_paceProvider);
    ref.watch(_paceStartProvider(widget.bookId)); // ready for the next round
    final palette = ReaderPalette.of(settings.palette);
    final base = appTheme(palette.brightness);
    final theme = base.copyWith(
      scaffoldBackgroundColor: palette.background,
      appBarTheme: base.appBarTheme.copyWith(backgroundColor: palette.background, foregroundColor: palette.text, scrolledUnderElevation: 0),
    );
    return ListenableBuilder(
      listenable: Listenable.merge([c, c.selection]),
      builder: (context, _) {
        final focus = c.skimming ? skimLens : lens;
        if (c.saveFailed && !_warned) {
          _warned = true;
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) toast(context, l.saveFailed);
          });
        }
        // Hidden controls would be unreachable with a screen reader.
        final always = MediaQuery.accessibleNavigationOf(context);
        final show = _controls || always;
        final selecting = c.selection.value != null;
        return PopScope(
          // Back first lets go of the selection, then returns from a jump.
          canPop: !selecting && !c.canReturn,
          onPopInvokedWithResult: (left, _) {
            if (left) return;
            selecting ? c.selection.value = null : c.goBack();
          },
          child: Theme(
            data: theme,
            child: Scaffold(
              appBar: AppBar(
                leading: BackButton(onPressed: () => context.pop()),
                title: Text(c.book.title, style: theme.textTheme.titleMedium?.copyWith(color: palette.text)),
                actions: [
                  IconButton(
                    tooltip: l.appearance,
                    icon: const Icon(Icons.text_format),
                    onPressed: () => _sheet<void>(l.appearance, ReaderSettingsPanel(bookId: widget.bookId)),
                  ),
                  IconButton(tooltip: l.moreOptions, icon: const Icon(Icons.more_vert), onPressed: _more),
                ],
              ),
              body: SafeArea(
                child: Column(
                  children: [
                    Expanded(
                      child: Stack(
                        children: [
                          Positioned.fill(
                            child: ReaderView(
                              controller: c,
                              settings: settings,
                              focus: focus,
                              controlsShown: _controls,
                              imagePath: (n) => ref.read(bookRepositoryProvider).imagePath(c.book, n),
                              onToggleControls: () => setState(() => _controls = !_controls),
                              onBlockMenu: _blockMenu,
                              onHighlight: _openHighlight,
                              selectionBar: (selected, room) => _selectionBar(theme, selected, room),
                              edgeTurns: ref.watch(prefsProvider).edgeTurns,
                            ),
                          ),
                          // Lies over the page, so showing it does not move the text.
                          if (show && !always) Positioned(left: 8, right: 8, bottom: 8, child: _panel(theme, focus, always)),
                        ],
                      ),
                    ),
                    if (always) _panel(theme, focus, always),
                    _bottom(theme, settings, focus, pace),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  /// Large text may need scrolling, but must leave room for the page.
  Widget _limited(Widget child) => ConstrainedBox(
    constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.45),
    child: SingleChildScrollView(child: child),
  );

  /// Reading controls, shown after a tap.
  Widget _panel(ThemeData theme, FocusSettings focus, bool always) => Theme(
    data: theme,
    child: Builder(
      builder: (context) {
        final open = _details || always;
        return Material(
          color: context.colors.surfaceContainer,
          elevation: 3,
          borderRadius: BorderRadius.circular(Radii.card),
          clipBehavior: Clip.antiAlias,
          child: _limited(
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (!always)
                  Semantics(
                    button: true,
                    expanded: open,
                    child: InkWell(
                      onTap: () => setState(() => _details = !_details),
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                        child: Row(
                          children: [
                            Expanded(child: Text(context.l.readingSession, style: context.type.titleSmall)),
                            Icon(open ? Icons.expand_more : Icons.expand_less, size: 24),
                          ],
                        ),
                      ),
                    ),
                  ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(8, 0, 8, 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: 6,
                    children: [
                      // First, so it stays in sight when the rest must scroll.
                      _toolbar(context, focus),
                      if (c.pace != null)
                        Row(
                          children: [
                            const SizedBox(width: 8),
                            const Icon(Icons.speed, size: 20),
                            const SizedBox(width: 8),
                            Expanded(child: Text(context.l.paceTraining)),
                            TextButton(onPressed: c.endPace, child: Text(context.l.endRound)),
                          ],
                        ),
                      if (open) ...[
                        _session(context),
                        if (c.sprint.isOpen) _sprint(context),
                        if (focus.on && !narration.active) _steps(context),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    ),
  );

  /// Always there: the place in the book, and whatever is running.
  Widget _bottom(ThemeData theme, ReaderSettings settings, FocusSettings focus, int pace) => Theme(
    data: theme,
    child: Builder(
      builder: (context) => Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (c.notice != null || narration.active || (focus.on && focus.enlarge))
            _limited(
              ColoredBox(
                color: context.colors.surfaceContainer,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: 6,
                    children: [
                      if (c.notice case final n?) _notice(context, n),
                      if (focus.on && focus.enlarge)
                        ExcludeSemantics(
                          child: Text(
                            _lineText(),
                            style: TextStyle(fontSize: settings.fontSize * 1.4, fontFamily: settings.serif ? Fonts.book : Fonts.ui),
                          ),
                        ),
                      if (narration.active) NarrationBar(controller: narration, language: _language, onPlay: _listen),
                    ],
                  ),
                ),
              ),
            ),
          _place(context, focus, pace),
        ],
      ),
    ),
  );

  Widget _place(BuildContext context, FocusSettings focus, int pace) => Padding(
    padding: const EdgeInsets.fromLTRB(20, 0, 8, 4),
    child: Row(
      children: [
        // Takes no extra room, so the pages stay as they are.
        if (c.canReturn) ...[
          Expanded(
            child: Align(
              alignment: AlignmentDirectional.centerStart,
              child: TextButton.icon(
                onPressed: c.goBack,
                icon: const Icon(Icons.undo),
                label: Text(context.l.backTo(chapterName(context, c, c.returnChapter)), maxLines: 1, overflow: TextOverflow.ellipsis),
              ),
            ),
          ),
          IconButton(tooltip: context.l.stayHere, onPressed: c.forgetReturn, icon: const Icon(Icons.close)),
        ] else
          Expanded(
            child: ListenableBuilder(
              listenable: Listenable.merge([c.ticker, c.marks]),
              builder: (context, _) => Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 6,
                children: [
                  Row(
                    spacing: 12,
                    children: [
                      Expanded(
                        child: Text(
                          c.skimming
                              ? context.l.skimming
                              : c.pace != null
                              ? context.l.wpm(c.pace!.wpm)
                              : c.named
                              ? chapterName(context, c, c.chapter!.index)
                              : context.l.chapterOf(c.chapter!.index + 1, c.chapters.length),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: context.type.labelSmall,
                        ),
                      ),
                      if (c.skimming)
                        const SizedBox.shrink()
                      else if (c.pace case final round?)
                        Flexible(
                          child: Text(
                            context.l.timeRemaining(formatDuration(round.remaining)),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: context.type.labelSmall,
                          ),
                        )
                      else
                        Flexible(
                          child: Text(
                            '${context.l.chapterLeft((c.wordsLeftInChapter / pace).ceil())} · ${(c.progress * 100).round()}%',
                            semanticsLabel:
                                '${context.l.chapterLeft((c.wordsLeftInChapter / pace).ceil())}, ${context.l.percentRead((c.progress * 100).round())}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: context.type.labelSmall,
                          ),
                        ),
                    ],
                  ),
                  ExcludeSemantics(
                    child: LinearProgressIndicator(value: c.progress, minHeight: 3, borderRadius: BorderRadius.circular(2)),
                  ),
                ],
              ),
            ),
          ),
        const SizedBox(width: 8),
        if (c.skimming) IconButton(tooltip: context.l.stopSkimming, onPressed: c.stopSkimming, icon: const Icon(Icons.close)),
        if (focus.on && (focus.auto || c.autoAdvance || c.pace != null) && !narration.active)
          IconButton(
            tooltip: c.autoAdvance ? context.l.stopAuto : context.l.startAuto,
            onPressed: c.toggleAuto,
            icon: Icon(c.autoAdvance ? Icons.pause_circle_outline : Icons.play_circle_outline),
          ),
        if (!MediaQuery.accessibleNavigationOf(context))
          IconButton(
            tooltip: _controls ? context.l.hideControls : context.l.showControls,
            onPressed: () => setState(() => _controls = !_controls),
            icon: Icon(_controls ? Icons.expand_more : Icons.expand_less),
          ),
      ],
    ),
  );

  Widget _session(BuildContext context) => ListenableBuilder(
    listenable: c.ticker,
    builder: (context, _) {
      final elapsed = c.clock.elapsed;
      return Row(
        children: [
          const SizedBox(width: 8),
          Icon(modeIcon(c.mode), size: 18, semanticLabel: modeName(context, c.mode)),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              [
                context.l.sessionTime(formatDuration(elapsed)),
                // Too early to say anything about pace in the first minute.
                if (elapsed.inSeconds >= 60) context.l.wpm((c.sessionWords * 60 / elapsed.inSeconds).round()),
              ].join(' · '),
              style: context.type.bodySmall,
            ),
          ),
        ],
      );
    },
  );

  Widget _toolbar(BuildContext context, FocusSettings focus) {
    final l = context.l;
    return Row(
      children: [
        _Tool(Icons.center_focus_strong_outlined, l.focus, _focusSheet, selected: focus.on),
        _Tool(Icons.headphones, l.listen, () => narration.active ? narration.stop() : _listen(), selected: narration.active),
        _Tool(Icons.toc, l.contents, _contents),
        _Tool(Icons.bookmark_add_outlined, l.bookmark, () => _bookmark(c.offset)),
      ],
    );
  }

  String _lineText() {
    final line = c.lensLine;
    final layout = c.layout;
    return line < 0 || layout == null ? '' : layout.text.substring(layout.lines[line].start, layout.lines[line].end).trim();
  }

  Widget _steps(BuildContext context) {
    final l = context.l;
    return Row(
      children: [
        IconButton.filledTonal(tooltip: l.previousLine, onPressed: () => _step(-1), icon: const Icon(Icons.keyboard_arrow_up)),
        Expanded(
          child: Semantics(
            liveRegion: true,
            label: _lineText(),
            excludeSemantics: true,
            child: Text(l.lineOf(c.lensLine + 1, c.layout?.lines.length ?? 0), textAlign: TextAlign.center, style: context.type.bodyMedium),
          ),
        ),
        IconButton.filledTonal(tooltip: l.nextLine, onPressed: () => _step(1), icon: const Icon(Icons.keyboard_arrow_down)),
      ],
    );
  }

  Widget _sprint(BuildContext context) => ListenableBuilder(
    listenable: c.ticker,
    builder: (context, _) {
      final s = c.sprint;
      final paused = s.state == SprintState.paused;
      return Row(
        children: [
          const Icon(Icons.timer_outlined, size: 20),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              '${s.targetTime != null ? context.l.timeRemaining(formatDuration(s.remaining)) : context.l.sprintWords(s.words, s.targetWords!)}'
              '${paused ? ' · ${context.l.paused}' : ''}',
            ),
          ),
          IconButton(
            tooltip: paused ? context.l.resumeSprint : context.l.pauseSprint,
            onPressed: paused ? c.resumeSprint : c.pauseSprint,
            icon: Icon(paused ? Icons.play_arrow : Icons.pause),
          ),
          IconButton(tooltip: context.l.endSprint, onPressed: c.stopSprint, icon: const Icon(Icons.stop)),
        ],
      );
    },
  );

  Widget _notice(BuildContext context, ReaderNotice n) {
    final l = context.l;
    final (icon, text, actions) = switch (n) {
      ReaderNotice.paceDone => (
        Icons.speed,
        l.paceQuestion(c.pace?.wpm ?? 0),
        [
          for (final (label, understanding) in [(l.paceWell, paceWell), (l.pacePartly, pacePartly), (l.paceHardly, paceHardly)])
            FilledButton.tonal(onPressed: () => _ratePace(understanding), child: Text(label)),
          TextButton(onPressed: c.endPace, child: Text(l.skip)),
        ],
      ),
      ReaderNotice.sprintDone => (
        Icons.flag_outlined,
        l.sprintDone(formatDuration(c.sprint.elapsed), c.sprint.words),
        [
          FilledButton.tonal(
            onPressed: () {
              c.closeNotice(n);
              _alertness();
            },
            child: Text(l.howAlert),
          ),
          TextButton(onPressed: () => c.closeNotice(n), child: Text(l.close)),
        ],
      ),
      ReaderNotice.breakDue => (
        Icons.remove_red_eye_outlined,
        l.breakDue,
        [
          FilledButton.tonal(
            onPressed: () {
              c.reminder.dismiss(c.clock.elapsed);
              c.closeNotice(n);
              _takeBreak('/break/eyeRest');
            },
            child: Text(l.restEyes),
          ),
          TextButton(
            onPressed: () {
              c.reminder.snooze(c.clock.elapsed);
              c.closeNotice(n);
            },
            child: Text(l.snooze),
          ),
          TextButton(
            onPressed: () {
              c.reminder.dismiss(c.clock.elapsed);
              c.closeNotice(n);
            },
            child: Text(l.skip),
          ),
        ],
      ),
      ReaderNotice.checkpoint => (
        Icons.lightbulb_outline,
        l.checkpointReady,
        [
          FilledButton.tonal(onPressed: _checkpoint, child: Text(l.recall)),
          TextButton(onPressed: () => c.closeNotice(n), child: Text(l.skip)),
        ],
      ),
      ReaderNotice.chapterEnd => (
        Icons.auto_stories_outlined,
        l.chapterDone,
        [
          FilledButton.tonal(onPressed: c.continueAuto, child: Text(l.nextChapter)),
          TextButton(onPressed: () => c.closeNotice(n), child: Text(l.stayHere)),
        ],
      ),
    };
    return Semantics(
      liveRegion: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: context.colors.secondary),
              const SizedBox(width: 10),
              Expanded(child: Text(text)),
            ],
          ),
          Wrap(spacing: 8, children: actions),
        ],
      ),
    );
  }
}

/// One action in the bar below the page.
class _Tool extends StatelessWidget {
  const _Tool(this.icon, this.label, this.onTap, {this.selected});
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  /// Null for actions that cannot be on or off.
  final bool? selected;
  @override
  Widget build(BuildContext context) {
    final on = selected ?? false;
    final color = on ? context.colors.primary : context.colors.onSurface;
    return Expanded(
      child: Semantics(
        button: true,
        toggled: selected,
        child: InkWell(
          borderRadius: BorderRadius.circular(Radii.control),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Column(
              spacing: 2,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 3),
                  decoration: BoxDecoration(color: on ? context.colors.primaryContainer : null, borderRadius: BorderRadius.circular(14)),
                  child: Icon(icon, color: color, size: 22),
                ),
                // Four labels share the width, as in the navigation bar.
                MediaQuery.withClampedTextScaling(
                  maxScaleFactor: 1.3,
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: context.type.labelMedium?.copyWith(color: color),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Today's goal, one tap away while reading.
class _TodayRow extends ConsumerWidget {
  const _TodayRow();
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final today = ref.watch(todayProvider);
    return MergeSemantics(
      child: Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 8,
          children: [
            Text('${context.l.dailyGoal}: ${goalText(context, today.goal, today.total)}', style: context.type.bodySmall),
            ExcludeSemantics(
              child: LinearProgressIndicator(value: today.fraction, minHeight: 4, borderRadius: BorderRadius.circular(2)),
            ),
          ],
        ),
      ),
    );
  }
}
