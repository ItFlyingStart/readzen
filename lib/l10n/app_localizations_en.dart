// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get home => 'Home';

  @override
  String get library => 'Library';

  @override
  String get zen => 'Zen';

  @override
  String get progress => 'Progress';

  @override
  String get settings => 'Settings';

  @override
  String get cancel => 'Cancel';

  @override
  String get close => 'Close';

  @override
  String get save => 'Save';

  @override
  String get delete => 'Delete';

  @override
  String get deleted => 'Deleted';

  @override
  String get skip => 'Skip';

  @override
  String get start => 'Start';

  @override
  String get stop => 'Stop';

  @override
  String get pause => 'Pause';

  @override
  String get paused => 'paused';

  @override
  String get resume => 'Resume';

  @override
  String get play => 'Play';

  @override
  String get off => 'Off';

  @override
  String get unknown => 'unknown';

  @override
  String get continueLabel => 'Continue';

  @override
  String get tryAgain => 'Try again';

  @override
  String get goodMorning => 'Good morning';

  @override
  String get goodAfternoon => 'Good afternoon';

  @override
  String get goodEvening => 'Good evening';

  @override
  String get welcome => 'Welcome to ReadZen';

  @override
  String get pickABook => 'What will you read?';

  @override
  String get pickABookHint => 'Your books are ready in the library.';

  @override
  String get continueReading => 'Continue reading';

  @override
  String get recentBooks => 'Recent books';

  @override
  String percentRead(int percent) {
    return '$percent% read';
  }

  @override
  String get dailyGoal => 'Daily goal';

  @override
  String get editGoal => 'Change goal';

  @override
  String get goalFromToday =>
      'The new goal applies from today. Earlier days do not change.';

  @override
  String get target => 'Target';

  @override
  String get invalidTarget => 'Enter a number above zero that fits in a day.';

  @override
  String get words => 'Words';

  @override
  String get minutes => 'Minutes';

  @override
  String wordsOfGoal(String value, String target) {
    return '$value of $target words';
  }

  @override
  String minutesOfGoal(String value, String target) {
    return '$value of $target minutes';
  }

  @override
  String streakDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count days in a row',
      one: '1 day in a row',
      zero: 'No streak yet',
    );
    return '$_temp0';
  }

  @override
  String get thisWeekWords => 'Words this week';

  @override
  String get thisWeekMinutes => 'Minutes this week';

  @override
  String get goalLineHint => 'The dashed line is today’s goal.';

  @override
  String get activeMinutesWeek => 'Active minutes, last 7 days';

  @override
  String get averagePace => 'Average pace';

  @override
  String wpm(int count) {
    return '$count words/min';
  }

  @override
  String get booksFinished => 'Books finished';

  @override
  String get minutesListened => 'Minutes listened';

  @override
  String get practiceRecordings => 'Saved practice recordings';

  @override
  String get estimateNote =>
      'Words and pace are estimates based on the text you moved through. They say nothing about how well you understood it.';

  @override
  String get alertRating => 'Alert';

  @override
  String get okayRating => 'Okay';

  @override
  String get sleepyRating => 'Sleepy';

  @override
  String get verySleepyRating => 'Very sleepy';

  @override
  String get morning => 'Morning';

  @override
  String get afternoon => 'Afternoon';

  @override
  String get evening => 'Evening';

  @override
  String get night => 'Night';

  @override
  String ratingsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ratings',
      one: '1 rating',
    );
    return '$_temp0';
  }

  @override
  String get alertnessTitle => 'How alert you felt';

  @override
  String get alertnessNotEnough =>
      'Patterns appear after at least five ratings.';

  @override
  String get alertnessNote =>
      'These are averages of your own ratings. They show what went together, not what caused it.';

  @override
  String get yourRatings => 'Your ratings';

  @override
  String get editRating => 'Change rating';

  @override
  String get importing => 'Importing book…';

  @override
  String get importFailed => 'Import failed';

  @override
  String get alreadyInLibrary => 'This book is already in your library.';

  @override
  String get errUnsupported =>
      'This file type is not supported. Choose an EPUB, MOBI, AZW3, FB2, HTML or TXT file.';

  @override
  String get errMalformed =>
      'This file is damaged or is not a valid ebook. Try downloading it again.';

  @override
  String get errDrm =>
      'This book is protected with DRM, so ReadZen cannot open it. Books without DRM work.';

  @override
  String get errTooLarge => 'This file is too large to import safely.';

  @override
  String get errUnsafe =>
      'This file contains unsafe paths and was not imported.';

  @override
  String get errEmpty => 'No readable text was found in this file.';

  @override
  String get errStorage =>
      'The file could not be read or stored. Check the free space on your phone.';

  @override
  String get bookDetails => 'Book details';

  @override
  String get editDetails => 'Edit details';

  @override
  String get title => 'Title';

  @override
  String get author => 'Author';

  @override
  String get bookLanguage => 'Language of the book';

  @override
  String get otherLanguage => 'Other or unknown';

  @override
  String get english => 'English';

  @override
  String get dutch => 'Dutch';

  @override
  String get category => 'Category';

  @override
  String get noCategory => 'No category';

  @override
  String get newCategory => 'New category';

  @override
  String get deleteBook => 'Delete book';

  @override
  String deleteBookTitle(String title) {
    return 'Delete “$title”?';
  }

  @override
  String get deleteBookBody =>
      'The book, your place, bookmarks, notes and recordings are removed. Your daily totals stay.';

  @override
  String get allBooks => 'All books';

  @override
  String get searchLibrary => 'Search your library';

  @override
  String get noResults => 'No books found';

  @override
  String get emptyLibrary => 'Your library is empty';

  @override
  String get emptyLibraryHint =>
      'Import an EPUB, MOBI or other ebook. Books stay on this phone.';

  @override
  String bookSemantics(String title, String author, int percent) {
    return '$title, $author, $percent% read';
  }

  @override
  String get bookOptions => 'book options';

  @override
  String get bookMissing => 'This book is no longer in your library.';

  @override
  String chapterN(int number) {
    return 'Chapter $number';
  }

  @override
  String chapterOf(int number, int total) {
    return 'Chapter $number of $total';
  }

  @override
  String get nextChapter => 'Next chapter';

  @override
  String get bookFinished => 'You have finished this book';

  @override
  String get contents => 'Contents';

  @override
  String bookmarksCount(int count) {
    return 'Bookmarks ($count)';
  }

  @override
  String get bookmarkAdded => 'Bookmark added';

  @override
  String get addBookmark => 'Add bookmark';

  @override
  String get addNote => 'Add note';

  @override
  String get editNote => 'Edit note';

  @override
  String get note => 'Note';

  @override
  String get noteOptional => 'Note (optional)';

  @override
  String get appearance => 'Appearance';

  @override
  String get moreOptions => 'More options';

  @override
  String get paragraphOptions => 'Paragraph options';

  @override
  String get saveFailed =>
      'Your progress could not be saved. Check the free space on your phone.';

  @override
  String get themeMidnight => 'Midnight';

  @override
  String get themePaper => 'Paper';

  @override
  String get themeBright => 'Bright';

  @override
  String get themeWarm => 'Warm';

  @override
  String get themeContrast => 'High contrast';

  @override
  String get serif => 'Serif';

  @override
  String get sans => 'Sans serif';

  @override
  String get fontSize => 'Text size';

  @override
  String get lineSpacing => 'Line spacing';

  @override
  String get margins => 'Margins';

  @override
  String get focusLens => 'Focus lens';

  @override
  String get focusLensHint => 'A calm guide that keeps your place.';

  @override
  String get dimming => 'Dimming';

  @override
  String get enlargeLine => 'Show the line enlarged below';

  @override
  String get haptics => 'Gentle vibration per line';

  @override
  String get onlyThisBook => 'Only for this book';

  @override
  String get onlyThisBookHint => 'Keep separate settings for this book.';

  @override
  String get previousLine => 'Previous line';

  @override
  String get nextLine => 'Next line';

  @override
  String lineOf(int line, int total) {
    return 'Line $line of $total';
  }

  @override
  String get startAuto => 'Move the lens automatically';

  @override
  String get stopAuto => 'Pause the automatic lens';

  @override
  String get readingMode => 'Reading mode';

  @override
  String get alertMode => 'Alert';

  @override
  String get trainingMode => 'Training';

  @override
  String get zenModeHint => 'Quiet reading without prompts.';

  @override
  String get alertModeHint => 'Short sprints with optional recall questions.';

  @override
  String get trainingModeHint =>
      'Practise your pace and recall. Understanding comes before speed.';

  @override
  String get startSprint => 'Start a sprint';

  @override
  String get sprintHint =>
      'A sprint is a short, voluntary session. You can stop at any time.';

  @override
  String get byTime => 'By time';

  @override
  String get byWords => 'By words';

  @override
  String minutesShort(int count) {
    return '$count min';
  }

  @override
  String wordsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count words',
      one: '1 word',
    );
    return '$_temp0';
  }

  @override
  String get checkpointEvery => 'Recall question every';

  @override
  String timeRemaining(String time) {
    return '$time left';
  }

  @override
  String sprintWords(int count, int target) {
    return '$count of $target words';
  }

  @override
  String get pauseSprint => 'Pause sprint';

  @override
  String get resumeSprint => 'Resume sprint';

  @override
  String get endSprint => 'End sprint';

  @override
  String sprintDone(String time, int words) {
    return 'Sprint finished: $time, about $words words.';
  }

  @override
  String get checkpoint => 'Look back';

  @override
  String get checkpointReady => 'A good moment to recall what you just read.';

  @override
  String get checkpointPrompt =>
      'What was the main idea? Think of it, or write it down.';

  @override
  String get recall => 'Look back';

  @override
  String get understood => 'Understood';

  @override
  String get unsure => 'Unsure';

  @override
  String get howAlert => 'How alert are you?';

  @override
  String get alertnessHint =>
      'Only your own impression. ReadZen does not measure alertness.';

  @override
  String get timeToRest => 'Time to rest';

  @override
  String get timeToRestHint =>
      'You are very sleepy. Rest will help more than reading on. Your place is saved.';

  @override
  String get takeItEasy => 'Take it easy';

  @override
  String get takeItEasyHint =>
      'A short break or a shorter sprint may feel better. Stopping is fine too.';

  @override
  String get shorterSprint => '3-minute sprint';

  @override
  String get stopReading => 'Stop reading';

  @override
  String get keepReading => 'Keep reading';

  @override
  String get zenBreaks => 'Zen breaks';

  @override
  String get breaksHint =>
      'Short pauses for eyes and mind. Break time never counts as reading.';

  @override
  String get takeBreak => 'Take a break';

  @override
  String get eyeRest => 'Eye rest';

  @override
  String get eyeRestHint =>
      'Look away from the screen at something far away for 20 seconds.';

  @override
  String get blinkRelax => 'Blink and relax';

  @override
  String get blinkHint => 'Let your eyes soften and blink naturally.';

  @override
  String get eyesClosed => 'Eyes closed';

  @override
  String get eyesClosedHint =>
      'Close your eyes. The screen goes dark and vibrates once at the end.';

  @override
  String get movementBreak => '2-minute movement break';

  @override
  String get movementHint =>
      'Stand up, stretch or walk around if that feels good.';

  @override
  String get breathing => 'Breathing';

  @override
  String get breathingHint =>
      'Follow the slow rhythm, or breathe comfortably in your own way.';

  @override
  String get breatheIn => 'Breathe in';

  @override
  String get breatheOut => 'Breathe out';

  @override
  String get breakDone => 'Well rested';

  @override
  String get breakReminder => 'Remind me to rest my eyes';

  @override
  String breakReminderHint(int minutes) {
    return 'After $minutes minutes of active reading';
  }

  @override
  String get breakDue => 'You have been reading for a while. Rest your eyes?';

  @override
  String get restEyes => 'Rest eyes';

  @override
  String get snooze => 'In 5 minutes';

  @override
  String get retreats => 'Virtual retreats';

  @override
  String get retreatsHint =>
      'A calm view on your screen. For your eyes, look away instead.';

  @override
  String get retreatGarden => 'Japanese Zen Garden';

  @override
  String get retreatBeach => 'Tropical Beach';

  @override
  String get retreatLake => 'Mountain Lake';

  @override
  String get retreatWaterfall => 'Waterfall Sanctuary';

  @override
  String get retreatForest => 'Enchanted Forest';

  @override
  String get retreatObservatory => 'Celestial Observatory';

  @override
  String get leaveRetreat => 'Leave retreat';

  @override
  String get ambientSound => 'Ambient sound';

  @override
  String get soundUnavailable => 'Sound is not available.';

  @override
  String get volume => 'Volume';

  @override
  String get listen => 'Listen';

  @override
  String get listenFromHere => 'Listen from here';

  @override
  String get narration => 'Read aloud';

  @override
  String get preparingVoice => 'Preparing voice…';

  @override
  String offlineVoice(String language) {
    return 'Offline voice · $language';
  }

  @override
  String noOfflineVoice(String language) {
    return 'No offline voice for this language ($language). Install one in Android’s text-to-speech settings, or add natural voices in ReadZen’s settings. ReadZen never uses online voices.';
  }

  @override
  String get speechFailed => 'The speech engine did not respond.';

  @override
  String get narrationDone => 'End of the book';

  @override
  String get stopNarration => 'Stop reading aloud';

  @override
  String get previousSentence => 'Previous sentence';

  @override
  String get nextSentence => 'Next sentence';

  @override
  String get repeatSentence => 'Repeat sentence';

  @override
  String get voiceAndSpeed => 'Voice and speed';

  @override
  String get voice => 'Voice';

  @override
  String get speed => 'Speed';

  @override
  String speedValue(String rate) {
    return '$rate×';
  }

  @override
  String get pitch => 'Pitch';

  @override
  String get followSpeech => 'Page follows the voice';

  @override
  String get voiceSettingsAndroid => 'Android voice settings';

  @override
  String get voiceSettingsHint => 'Install or change offline voices.';

  @override
  String get openTtsManually =>
      'Open Android settings and search for “text-to-speech”.';

  @override
  String get practiseAloud => 'Practise aloud';

  @override
  String get practiseThisParagraph => 'Practise this paragraph aloud';

  @override
  String get hearExample => 'Hear example';

  @override
  String get exampleNote =>
      'The voice is an example, not the only correct pronunciation.';

  @override
  String get record => 'Record';

  @override
  String get recordAgain => 'Record again';

  @override
  String get recording => 'Recording…';

  @override
  String get yourRecording => 'Your recording';

  @override
  String get stopRecording => 'Stop recording';

  @override
  String get replay => 'Play recording';

  @override
  String get analyze => 'Get feedback';

  @override
  String get analyzing => 'Listening back on this phone…';

  @override
  String get analysisFailed =>
      'Feedback failed. Your recording is still here. Try a shorter one, or import the model again.';

  @override
  String get micTitle => 'Use the microphone?';

  @override
  String get micBody =>
      'ReadZen records only while you see the recording indicator. Audio stays on this phone and is deleted when you leave, unless you save it.';

  @override
  String get agree => 'Agree';

  @override
  String get micDenied =>
      'Without microphone access you cannot record. You can allow it in Android’s app settings. Reading works without it.';

  @override
  String get lowStorage => 'There is not enough free space on your phone.';

  @override
  String get recordingFailed => 'The recording could not be made or played.';

  @override
  String get recordingSaved => 'Saved on this phone.';

  @override
  String get notSavedNote =>
      'Not saved. It is deleted when you leave this screen.';

  @override
  String noModelFor(String language) {
    return 'Feedback needs a speech model for this language ($language). You can import one in settings.';
  }

  @override
  String languageNotSupported(String language) {
    return 'Feedback works for English and Dutch only, not for this language ($language).';
  }

  @override
  String get readingEstimate => 'Reading accuracy and fluency estimate';

  @override
  String get wordsRecognized => 'Words recognized as written';

  @override
  String get completion => 'Text read';

  @override
  String get paceLabel => 'Pace';

  @override
  String get pauses => 'Pauses';

  @override
  String pausesValue(int count, String seconds) {
    return '$count, longest $seconds s';
  }

  @override
  String get repetitions => 'Repeated words';

  @override
  String get assessmentNote =>
      'This compares what the speech model heard with the text. Accent, noise and model errors affect it, so it is not a judgement of your pronunciation.';

  @override
  String get legendDifferent => 'Heard differently';

  @override
  String get legendMissing => 'Not heard';

  @override
  String get legendUncertain => 'Uncertain';

  @override
  String wordHeardAs(String word, String heard) {
    return '“$word” was heard as “$heard”';
  }

  @override
  String wordNotHeard(String word) {
    return '“$word” was not heard';
  }

  @override
  String get limitNoSpeech => 'No speech was recognized.';

  @override
  String get limitShort => 'This is very short, so the estimate is unreliable.';

  @override
  String get limitNoise =>
      'There is background noise, so the estimate is unreliable.';

  @override
  String get general => 'General';

  @override
  String get appLanguage => 'App language';

  @override
  String get systemDefault => 'Same as phone';

  @override
  String get appTheme => 'App theme';

  @override
  String get dark => 'Dark';

  @override
  String get light => 'Light';

  @override
  String get alertAndTraining => 'Alert and Training';

  @override
  String get keepAlertness => 'Keep my alertness ratings';

  @override
  String get keepAlertnessHint => 'Stored only on this phone.';

  @override
  String get remindAfter => 'Remind me after';

  @override
  String get keepBreaks => 'Keep a break history';

  @override
  String get keepBreaksHint => 'Stored only on this phone.';

  @override
  String get keepRecordings => 'Keep saved recordings';

  @override
  String get untilDeleted => 'Until I delete them';

  @override
  String daysCount(int count) {
    return '$count days';
  }

  @override
  String savedRecordings(int count) {
    return 'Saved recordings ($count)';
  }

  @override
  String get deleteAllRecordings => 'Delete all recordings';

  @override
  String get cannotUndo => 'This cannot be undone.';

  @override
  String get importModel => 'Import speech model';

  @override
  String get importModelHint =>
      'A Whisper model for sherpa-onnx, as a .tar.bz2 or .zip file on this phone. Multilingual models support English and Dutch.';

  @override
  String get checkingModel =>
      'Unpacking and checking the model. This can take a few minutes.';

  @override
  String installModel(String name) {
    return 'Install $name?';
  }

  @override
  String get install => 'Install';

  @override
  String modelDetails(
    String size,
    String languages,
    String version,
    String hash,
  ) {
    return 'Size: $size\nLanguages: $languages\nVersion: $version\n\nSHA-256 of the file:\n$hash\n\nCompare this with the value from the publisher.';
  }

  @override
  String get modelUnsupported => 'Choose a .tar.bz2 or .zip file.';

  @override
  String get modelIncomplete =>
      'This file does not contain a Whisper encoder, decoder and tokens file.';

  @override
  String get modelDamaged => 'This file is damaged and could not be unpacked.';

  @override
  String get removeModel => 'Remove model';

  @override
  String removeModelBody(String name) {
    return 'Remove $name? You can import it again later.';
  }

  @override
  String get privacyAndData => 'Privacy and data';

  @override
  String get privacyText =>
      'Books, notes, recordings and statistics stay on this phone. ReadZen has no internet permission, account or tracking.';

  @override
  String get deleteHistory => 'Delete reading history';

  @override
  String get deleteHistoryHint => 'Books, bookmarks and notes stay.';

  @override
  String get deleteHistoryBody =>
      'Daily totals, streak, sessions, speed tests, recall answers, alertness ratings and breaks are removed. This cannot be undone.';

  @override
  String get deleteEverything => 'Delete everything';

  @override
  String get deleteEverythingHint =>
      'Returns the app to how it was when installed.';

  @override
  String get deleteEverythingBody =>
      'All books, notes, recordings, speech models, statistics and settings are removed. This cannot be undone.';

  @override
  String get about => 'About';

  @override
  String get wellnessNote =>
      'ReadZen is a reading aid. Breaks and alertness questions are not medical advice, and rest is the answer to real tiredness.';

  @override
  String get licences => 'Open-source licences';

  @override
  String get importTitle => 'Import';

  @override
  String get importOne => 'One book';

  @override
  String get importOneHint =>
      'Choose an EPUB, MOBI, AZW3, FB2, HTML or TXT file.';

  @override
  String get importFolder => 'Whole folder';

  @override
  String get importFolderHint =>
      'Finds all ebooks, also in subfolders, and sorts them into categories.';

  @override
  String get folderFailed =>
      'This folder could not be read. Choose another folder.';

  @override
  String get folderEmpty => 'There are no ebooks in this folder.';

  @override
  String get folderHint => 'Clear files that are not books.';

  @override
  String filesFound(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count files found',
      one: '1 file found',
    );
    return '$_temp0';
  }

  @override
  String importCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Import $count books',
      one: 'Import 1 book',
    );
    return '$_temp0';
  }

  @override
  String importingOf(int number, int total) {
    return 'Book $number of $total';
  }

  @override
  String get stoppingImport => 'Stopping after this book…';

  @override
  String get importDone => 'Import finished';

  @override
  String importedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count new books',
      one: '1 new book',
      zero: 'No new books',
    );
    return '$_temp0';
  }

  @override
  String duplicatesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count books were already in your library.',
      one: '1 book was already in your library.',
    );
    return '$_temp0';
  }

  @override
  String failedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count files could not be imported',
      one: '1 file could not be imported',
    );
    return '$_temp0';
  }

  @override
  String get reviewHint =>
      'Tap a book for its reading strategy, or the pencil to change its category.';

  @override
  String get done => 'Done';

  @override
  String get useAllStrategies => 'Use all strategies';

  @override
  String get strategiesUsed =>
      'Strategies set. You can change the reading mode at any time.';

  @override
  String get strategyInUse => 'Strategy in use';

  @override
  String get categories => 'Categories';

  @override
  String get noCategories =>
      'There are no categories yet. They appear when you import books.';

  @override
  String booksCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count books',
      one: '1 book',
    );
    return '$_temp0';
  }

  @override
  String get renameCategory => 'Rename category';

  @override
  String get renameCategoryHint =>
      'Use the name of another category to merge them.';

  @override
  String get deleteCategory => 'Delete category';

  @override
  String get deleteCategoryBody =>
      'The books stay in your library without a category.';

  @override
  String get categoryOther => 'Other';

  @override
  String get strategy => 'Reading strategy';

  @override
  String get strategyNone =>
      'This book is too short to plan, or you have almost finished it.';

  @override
  String strategySummary(String mode, int sessions, int minutes, int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days days',
      one: '1 day',
    );
    return '$mode, $sessions × $minutes min a day, about $_temp0';
  }

  @override
  String strategySessions(int sessions, int minutes) {
    String _temp0 = intl.Intl.pluralLogic(
      sessions,
      locale: localeName,
      other: '$sessions sessions',
      one: '1 session',
    );
    return '$_temp0 of $minutes minutes a day';
  }

  @override
  String strategyWords(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'About $countString words a day';
  }

  @override
  String strategyDays(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'Finished in about $days days',
      one: 'Finished in about 1 day',
    );
    return '$_temp0';
  }

  @override
  String get strategyWhyStudy =>
      'This looks like a book to learn from. Short sessions with recall questions help you remember it.';

  @override
  String get strategyWhyDemanding =>
      'The sentences are demanding. Short sessions with recall questions help you keep hold of the text.';

  @override
  String get strategyWhyLong =>
      'This is a long book. Short sprints make steady progress easier.';

  @override
  String get strategyWhyZen => 'This book suits calm reading without prompts.';

  @override
  String get difficultyEasy => 'Easy sentences';

  @override
  String get difficultyAverage => 'Average sentences';

  @override
  String get difficultyDemanding => 'Demanding sentences';

  @override
  String get strategyNote =>
      'An estimate from the length, sentences and category of the book, and your own pace once known. Your daily goal does not change.';

  @override
  String get useStrategy => 'Use this strategy';

  @override
  String get notNow => 'Not now';

  @override
  String suggestedMinutes(int count) {
    return '$count min, suggested';
  }

  @override
  String get genreScienceFiction => 'Science fiction';

  @override
  String get genreFantasy => 'Fantasy';

  @override
  String get genreMystery => 'Mystery and thrillers';

  @override
  String get genreRomance => 'Romance';

  @override
  String get genreChildren => 'Children and youth';

  @override
  String get genrePoetry => 'Poetry';

  @override
  String get genreFiction => 'Fiction';

  @override
  String get genreBiography => 'Biography';

  @override
  String get genreHistory => 'History';

  @override
  String get genrePhilosophy => 'Philosophy';

  @override
  String get genreReligion => 'Religion';

  @override
  String get genreHealth => 'Health';

  @override
  String get genreSelfHelp => 'Self-help';

  @override
  String get genreBusiness => 'Business';

  @override
  String get genreTechnology => 'Technology';

  @override
  String get genreScience => 'Science';

  @override
  String get genreCooking => 'Cooking';

  @override
  String get genreTravel => 'Travel';

  @override
  String get genreLanguages => 'Language learning';

  @override
  String get genreArt => 'Art and music';

  @override
  String get zenSubtitle => 'A quiet moment for your mind.';

  @override
  String get featuredRetreat => 'Featured retreat';

  @override
  String get exploreRetreats => 'Explore retreats';

  @override
  String get guidedBreathing => 'Guided breathing';

  @override
  String get guidedBreathingHint => 'A gentle breathing rhythm';

  @override
  String get eyeCare => 'Eye care and movement';

  @override
  String get duration => 'Duration';

  @override
  String get beginRetreat => 'Begin retreat';

  @override
  String get endRetreat => 'End retreat';

  @override
  String get soundOn => 'Turn sound on';

  @override
  String get soundOff => 'Turn sound off';

  @override
  String get soundStream => 'Flowing water';

  @override
  String get soundWaves => 'Ocean waves';

  @override
  String get soundWind => 'Soft wind';

  @override
  String get retreatGardenHint => 'Maple leaves and a still pond at dawn.';

  @override
  String get retreatBeachHint => 'Slow waves in the last sunlight.';

  @override
  String get retreatLakeHint => 'Mist and still water at dawn.';

  @override
  String get retreatWaterfallHint => 'Cool water, moss and ferns.';

  @override
  String get retreatForestHint => 'Soft sunbeams between ancient trees.';

  @override
  String get retreatObservatoryHint => 'A clear night full of stars.';

  @override
  String get focus => 'Focus';

  @override
  String get speak => 'Speak';

  @override
  String get bookmark => 'Bookmark';

  @override
  String get zenMoment => 'Zen moment';

  @override
  String get sortBy => 'Sort by';

  @override
  String get sortRecent => 'Recently read';

  @override
  String get sortTitle => 'Title';

  @override
  String get sortAuthor => 'Author';

  @override
  String get sortProgress => 'Progress';

  @override
  String get showList => 'Show as list';

  @override
  String get showGrid => 'Show as covers';

  @override
  String get statusNew => 'Not started';

  @override
  String get statusFinished => 'Finished';

  @override
  String get measured => 'Measured';

  @override
  String get estimated => 'Estimated';

  @override
  String get wordsWeek => 'Words, last 7 days';

  @override
  String get recallUnderstood => 'Recall questions understood';

  @override
  String countOf(int count, int total) {
    return '$count of $total';
  }

  @override
  String get practiceTrend => 'Words recognized, last practices';

  @override
  String get sceneMotion => 'Moving scenes';

  @override
  String get sceneMotionHint =>
      'Soft movement in water, mist and light. Off saves battery.';

  @override
  String get showLens => 'Show the lens';

  @override
  String get focusLine => 'Line';

  @override
  String get focusWindow => 'Window';

  @override
  String get focusRuler => 'Ruler';

  @override
  String get focusRulerHint => 'Guide only';

  @override
  String lineCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count lines',
      one: '1 line',
    );
    return '$_temp0';
  }

  @override
  String get windowSize => 'Window size';

  @override
  String dimLimited(int percent) {
    return 'Limited to $percent% with these colours, so all text stays readable.';
  }

  @override
  String get readingPace => 'Reading pace';

  @override
  String get autoMove => 'Auto advance';

  @override
  String get autoMoveHint =>
      'Moves the lens at your reading pace. Start and pause it below the page.';

  @override
  String get pauseOnTouch => 'Pause on touch';

  @override
  String get sentencePause => 'Short pause after sentences';

  @override
  String get askNextChapter => 'Ask to continue after a chapter';

  @override
  String get askNextChapterHint => 'Otherwise the lens just stops.';

  @override
  String get focusPerBook =>
      'The lens settings are kept for this book. Colours follow the reader appearance.';

  @override
  String get resetLens => 'Reset the lens for this book';

  @override
  String get readingSession => 'Reading session';

  @override
  String sessionTime(String time) {
    return '$time active';
  }

  @override
  String get showControls => 'Show reading controls';

  @override
  String get hideControls => 'Hide reading controls';

  @override
  String get chapterDone => 'End of this chapter. Continue with the next?';

  @override
  String get stayHere => 'Stay here';

  @override
  String get readWithLens => 'Read with the lens';

  @override
  String get searchBook => 'Search in this book';

  @override
  String get clear => 'Clear';

  @override
  String get highlight => 'Highlight';

  @override
  String get lookUp => 'Look up';

  @override
  String get copy => 'Copy';

  @override
  String get more => 'More';

  @override
  String get copied => 'Copied';

  @override
  String get noDictionary =>
      'No dictionary or translation app found on this phone. Install one to look up words.';

  @override
  String get removeHighlight => 'Remove highlight';

  @override
  String get readingTools => 'Reading tools';

  @override
  String get edgeTurns => 'Tap the edges to turn the page';

  @override
  String get volumeTurns => 'Turn pages with the volume buttons';

  @override
  String get bookAdded => 'Book added';

  @override
  String backTo(String chapter) {
    return 'Back to $chapter';
  }

  @override
  String bookAddedTo(String category) {
    return 'Added to $category';
  }

  @override
  String chapterLeft(int minutes) {
    return '$minutes min left in chapter';
  }

  @override
  String searchMany(int n) {
    return 'More than $n places. Type more to narrow it down.';
  }

  @override
  String searchCount(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n places',
      one: '1 place',
      zero: 'Nothing found',
    );
    return '$_temp0';
  }

  @override
  String highlightsCount(int n) {
    return 'Highlights ($n)';
  }

  @override
  String get bookStart => 'Start of the book';

  @override
  String get bookRepaired =>
      'This book was already in your library. Its chapters are now up to date.';

  @override
  String naturalVoice(int number) {
    return 'Natural voice $number';
  }

  @override
  String get higherVoice => 'Higher voice';

  @override
  String get lowerVoice => 'Lower voice';

  @override
  String get naturalVoices => 'Natural voices';

  @override
  String get getVoices => 'Get natural voices';

  @override
  String get getVoicesHint =>
      'Step 1. Ten lifelike voices for English, Dutch and 29 other languages, free of charge. Your browser downloads one file of 129 MB, so Wi-Fi is best.';

  @override
  String get addVoices => 'Add the downloaded file';

  @override
  String get addVoicesHint =>
      'Step 2. Choose the file in Downloads. After that, reading aloud works without internet and you can delete the download.';

  @override
  String get checkingVoices =>
      'Checking and unpacking the voices. This can take a few minutes.';

  @override
  String get voicesAdded =>
      'Natural voices added. Books are now read with them.';

  @override
  String voicesInstalled(String size) {
    return 'Installed, $size. Choose a voice with the speed button while listening.';
  }

  @override
  String voicesUnsupported(String file) {
    return 'This is not the right file, or the download was not complete. Choose $file.';
  }

  @override
  String get removeVoices => 'Remove natural voices';

  @override
  String get removeVoicesBody =>
      'Books are then read with the voices of Android. You can add the file again later.';

  @override
  String get noBrowser => 'No browser found on this phone.';

  @override
  String get privacyPolicy => 'Privacy policy';

  @override
  String get sourceCode => 'Source code';

  @override
  String get sourceCodeHint =>
      'ReadZen is free software under the GPL-3.0 licence.';

  @override
  String get translate => 'Translate';

  @override
  String get explain => 'Explain';

  @override
  String get translateParagraph => 'Translate paragraph';

  @override
  String get explainParagraph => 'Explain paragraph';

  @override
  String explainAge(int age) {
    return 'As if I am $age';
  }

  @override
  String explainAgeQuestion(int age) {
    return 'Explain the text below as if I am $age years old. Use short sentences, easy words and an example from daily life. Answer in English.';
  }

  @override
  String get explainPlain => 'In plain words';

  @override
  String get explainPlainQuestion =>
      'Explain the text below in plain words for an adult. Keep it short and explain difficult terms. Answer in English.';

  @override
  String get explainHint =>
      'Choose an app that answers questions, such as an AI app. It receives this text and the question, and may use the internet. Its answer can be wrong.';

  @override
  String get noAppForText => 'No app found on this phone that accepts text.';

  @override
  String get textTooLong => 'This text is too long. Select a shorter part.';

  @override
  String get sayWord => 'Say the word';

  @override
  String get noMeaning => 'No meaning found for this word.';

  @override
  String get noun => 'noun';

  @override
  String get verb => 'verb';

  @override
  String get adjective => 'adjective';

  @override
  String get adverb => 'adverb';

  @override
  String get readingCourse => 'Reading course';

  @override
  String get courseIntro =>
      'Read a little faster and still understand it. Eight short lessons, each with an exercise.';

  @override
  String get speedTest => 'Speed test';

  @override
  String get speedTestHint =>
      'Read a short text and answer five questions. Takes about three minutes.';

  @override
  String get lessonsTitle => 'Lessons';

  @override
  String lessonOf(int number) {
    return 'Lesson $number';
  }

  @override
  String get lessonFinished => 'Finished';

  @override
  String get courseSources => 'About the advice';

  @override
  String get courseSourcesBody =>
      'The advice follows research on reading: reading speed of adults (Brysbaert, 2019), what speed reading can and cannot do (Rayner and others, 2016), and why looking back helps understanding (Schotter and others, 2014). The texts were written for this course. People and places in them are made up.';

  @override
  String get exercise => 'Exercise';

  @override
  String get startExercise => 'Start the exercise';

  @override
  String textLength(int words) {
    return '$words words. The time starts when you tap the button.';
  }

  @override
  String get startReading => 'Start reading';

  @override
  String get finishedReading => 'I have read it';

  @override
  String get skimDone => 'I have skimmed it';

  @override
  String get goalQuestion => 'Look for the answer to this question:';

  @override
  String get previewHint => 'These are the first sentences:';

  @override
  String get recallPrompt =>
      'What do you remember? Write a few words without looking back. This is not saved.';

  @override
  String get recallField => 'What I remember';

  @override
  String get toQuestions => 'Go to the questions';

  @override
  String get questions => 'Questions';

  @override
  String get checkAnswers => 'Check my answers';

  @override
  String get yourResult => 'Your result';

  @override
  String get understanding => 'Understanding';

  @override
  String percent(int value) {
    return '$value%';
  }

  @override
  String get resultGood =>
      'You understood the text well. Next time you can try a little faster.';

  @override
  String get resultFair =>
      'You understood most of it. Stay at this speed for now.';

  @override
  String get resultLow =>
      'You missed a lot. Read a little slower next time. Understanding comes first.';

  @override
  String get resultTooFast =>
      'This went too fast to have read the whole text, so the result is not saved.';

  @override
  String get skimFound =>
      'You found the main idea without reading everything. That is what skimming is for.';

  @override
  String get skimMissed =>
      'That was not the main idea. When a text matters, read it in full.';

  @override
  String get readBefore =>
      'You have read this text before, so the result says less.';

  @override
  String answerWas(String answer) {
    return 'Answer: $answer';
  }

  @override
  String get answerRight => 'Correct';

  @override
  String get answerWrong => 'Not correct';

  @override
  String get nextLesson => 'Next lesson';

  @override
  String get speedAndUnderstanding => 'Speed and understanding';

  @override
  String get speedCardEmpty =>
      'Take a speed test to see how fast you read and how much you understand.';

  @override
  String get speedCardHint =>
      'A higher speed only counts when understanding stays high. Left is oldest, right is newest.';

  @override
  String get testsFilter => 'Tests';

  @override
  String get booksFilter => 'In your books';

  @override
  String get booksFilterHint =>
      'In your books, understanding is your own judgement.';

  @override
  String get paceTraining => 'Pace training';

  @override
  String get paceTrainingHint =>
      'The lens moves at a set pace for a few minutes. Afterwards you say how well you understood the text. The next round goes up 5 percent, stays the same or goes down.';

  @override
  String get paceStart => 'Pace of this round';

  @override
  String get paceSlower => 'Slower';

  @override
  String get paceFaster => 'Faster';

  @override
  String get roundLength => 'Length of the round';

  @override
  String get startRound => 'Start the round';

  @override
  String get endRound => 'End the round';

  @override
  String paceQuestion(int wpm) {
    return 'Round finished at $wpm words/min. How well did you understand the text?';
  }

  @override
  String get paceWell => 'Well';

  @override
  String get pacePartly => 'Partly';

  @override
  String get paceHardly => 'Hardly';

  @override
  String get skimChapter => 'Skim';

  @override
  String get skimming => 'Skimming: does not count as reading';

  @override
  String get stopSkimming => 'Stop skimming';
}
