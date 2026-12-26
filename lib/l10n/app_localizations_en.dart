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
  String get importBook => 'Import book';

  @override
  String get importing => 'Importing book…';

  @override
  String get importFailed => 'Import failed';

  @override
  String get alreadyInLibrary => 'This book is already in your library.';

  @override
  String get errUnsupported =>
      'This file type is not supported. Choose an EPUB or TXT file.';

  @override
  String get errMalformed =>
      'This file is damaged or is not a valid EPUB. Try downloading it again.';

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
      'Import an EPUB or TXT file. Books stay on this phone.';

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
  String get finishBook => 'Finish book';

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
  String get focusLensHint => 'Highlights one line and dims the rest.';

  @override
  String get clearLines => 'Clear lines around the lens';

  @override
  String get dimming => 'Dimming';

  @override
  String get lensSize => 'Lens size';

  @override
  String get autoSpeed => 'Automatic speed';

  @override
  String get lensTint => 'Coloured lens';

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
  String get stopAuto => 'Stop automatic lens';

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
    return 'No offline voice for this language ($language). Install one in Android’s text-to-speech settings. ReadZen never uses online voices.';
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
    String license,
    String hash,
  ) {
    return 'Size: $size\nLanguages: $languages\nVersion: $version\nLicence: $license\n\nSHA-256 of the file:\n$hash\n\nCompare this with the value from the publisher.';
  }

  @override
  String get unknownLicence => 'not stated, check the source';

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
      'Daily totals, streak, sessions, recall answers, alertness ratings and breaks are removed. This cannot be undone.';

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
}
