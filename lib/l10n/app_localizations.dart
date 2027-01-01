import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' show GlobalMaterialLocalizations;
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_nl.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegates.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        ...GlobalMaterialLocalizations.delegates,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('nl'),
  ];

  /// No description provided for @home.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get home;

  /// No description provided for @library.
  ///
  /// In en, this message translates to:
  /// **'Library'**
  String get library;

  /// No description provided for @zen.
  ///
  /// In en, this message translates to:
  /// **'Zen'**
  String get zen;

  /// No description provided for @progress.
  ///
  /// In en, this message translates to:
  /// **'Progress'**
  String get progress;

  /// No description provided for @settings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settings;

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @close.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get close;

  /// No description provided for @save.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get save;

  /// No description provided for @delete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get delete;

  /// No description provided for @deleted.
  ///
  /// In en, this message translates to:
  /// **'Deleted'**
  String get deleted;

  /// No description provided for @skip.
  ///
  /// In en, this message translates to:
  /// **'Skip'**
  String get skip;

  /// No description provided for @start.
  ///
  /// In en, this message translates to:
  /// **'Start'**
  String get start;

  /// No description provided for @stop.
  ///
  /// In en, this message translates to:
  /// **'Stop'**
  String get stop;

  /// No description provided for @pause.
  ///
  /// In en, this message translates to:
  /// **'Pause'**
  String get pause;

  /// No description provided for @paused.
  ///
  /// In en, this message translates to:
  /// **'paused'**
  String get paused;

  /// No description provided for @resume.
  ///
  /// In en, this message translates to:
  /// **'Resume'**
  String get resume;

  /// No description provided for @play.
  ///
  /// In en, this message translates to:
  /// **'Play'**
  String get play;

  /// No description provided for @off.
  ///
  /// In en, this message translates to:
  /// **'Off'**
  String get off;

  /// No description provided for @unknown.
  ///
  /// In en, this message translates to:
  /// **'unknown'**
  String get unknown;

  /// No description provided for @continueLabel.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get continueLabel;

  /// No description provided for @tryAgain.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get tryAgain;

  /// No description provided for @goodMorning.
  ///
  /// In en, this message translates to:
  /// **'Good morning'**
  String get goodMorning;

  /// No description provided for @goodAfternoon.
  ///
  /// In en, this message translates to:
  /// **'Good afternoon'**
  String get goodAfternoon;

  /// No description provided for @goodEvening.
  ///
  /// In en, this message translates to:
  /// **'Good evening'**
  String get goodEvening;

  /// No description provided for @welcome.
  ///
  /// In en, this message translates to:
  /// **'Welcome to ReadZen'**
  String get welcome;

  /// No description provided for @pickABook.
  ///
  /// In en, this message translates to:
  /// **'What will you read?'**
  String get pickABook;

  /// No description provided for @pickABookHint.
  ///
  /// In en, this message translates to:
  /// **'Your books are ready in the library.'**
  String get pickABookHint;

  /// No description provided for @continueReading.
  ///
  /// In en, this message translates to:
  /// **'Continue reading'**
  String get continueReading;

  /// No description provided for @recentBooks.
  ///
  /// In en, this message translates to:
  /// **'Recent books'**
  String get recentBooks;

  /// No description provided for @percentRead.
  ///
  /// In en, this message translates to:
  /// **'{percent}% read'**
  String percentRead(int percent);

  /// No description provided for @dailyGoal.
  ///
  /// In en, this message translates to:
  /// **'Daily goal'**
  String get dailyGoal;

  /// No description provided for @editGoal.
  ///
  /// In en, this message translates to:
  /// **'Change goal'**
  String get editGoal;

  /// No description provided for @goalFromToday.
  ///
  /// In en, this message translates to:
  /// **'The new goal applies from today. Earlier days do not change.'**
  String get goalFromToday;

  /// No description provided for @target.
  ///
  /// In en, this message translates to:
  /// **'Target'**
  String get target;

  /// No description provided for @invalidTarget.
  ///
  /// In en, this message translates to:
  /// **'Enter a number above zero that fits in a day.'**
  String get invalidTarget;

  /// No description provided for @words.
  ///
  /// In en, this message translates to:
  /// **'Words'**
  String get words;

  /// No description provided for @minutes.
  ///
  /// In en, this message translates to:
  /// **'Minutes'**
  String get minutes;

  /// No description provided for @wordsOfGoal.
  ///
  /// In en, this message translates to:
  /// **'{value} of {target} words'**
  String wordsOfGoal(String value, String target);

  /// No description provided for @minutesOfGoal.
  ///
  /// In en, this message translates to:
  /// **'{value} of {target} minutes'**
  String minutesOfGoal(String value, String target);

  /// No description provided for @streakDays.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No streak yet} =1{1 day in a row} other{{count} days in a row}}'**
  String streakDays(int count);

  /// No description provided for @thisWeekWords.
  ///
  /// In en, this message translates to:
  /// **'Words this week'**
  String get thisWeekWords;

  /// No description provided for @thisWeekMinutes.
  ///
  /// In en, this message translates to:
  /// **'Minutes this week'**
  String get thisWeekMinutes;

  /// No description provided for @goalLineHint.
  ///
  /// In en, this message translates to:
  /// **'The dashed line is today’s goal.'**
  String get goalLineHint;

  /// No description provided for @activeMinutesWeek.
  ///
  /// In en, this message translates to:
  /// **'Active minutes, last 7 days'**
  String get activeMinutesWeek;

  /// No description provided for @averagePace.
  ///
  /// In en, this message translates to:
  /// **'Average pace'**
  String get averagePace;

  /// No description provided for @wpm.
  ///
  /// In en, this message translates to:
  /// **'{count} words/min'**
  String wpm(int count);

  /// No description provided for @booksFinished.
  ///
  /// In en, this message translates to:
  /// **'Books finished'**
  String get booksFinished;

  /// No description provided for @minutesListened.
  ///
  /// In en, this message translates to:
  /// **'Minutes listened'**
  String get minutesListened;

  /// No description provided for @practiceRecordings.
  ///
  /// In en, this message translates to:
  /// **'Saved practice recordings'**
  String get practiceRecordings;

  /// No description provided for @estimateNote.
  ///
  /// In en, this message translates to:
  /// **'Words and pace are estimates based on the text you moved through. They say nothing about how well you understood it.'**
  String get estimateNote;

  /// No description provided for @alertRating.
  ///
  /// In en, this message translates to:
  /// **'Alert'**
  String get alertRating;

  /// No description provided for @okayRating.
  ///
  /// In en, this message translates to:
  /// **'Okay'**
  String get okayRating;

  /// No description provided for @sleepyRating.
  ///
  /// In en, this message translates to:
  /// **'Sleepy'**
  String get sleepyRating;

  /// No description provided for @verySleepyRating.
  ///
  /// In en, this message translates to:
  /// **'Very sleepy'**
  String get verySleepyRating;

  /// No description provided for @morning.
  ///
  /// In en, this message translates to:
  /// **'Morning'**
  String get morning;

  /// No description provided for @afternoon.
  ///
  /// In en, this message translates to:
  /// **'Afternoon'**
  String get afternoon;

  /// No description provided for @evening.
  ///
  /// In en, this message translates to:
  /// **'Evening'**
  String get evening;

  /// No description provided for @night.
  ///
  /// In en, this message translates to:
  /// **'Night'**
  String get night;

  /// No description provided for @ratingsCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 rating} other{{count} ratings}}'**
  String ratingsCount(int count);

  /// No description provided for @alertnessTitle.
  ///
  /// In en, this message translates to:
  /// **'How alert you felt'**
  String get alertnessTitle;

  /// No description provided for @alertnessNotEnough.
  ///
  /// In en, this message translates to:
  /// **'Patterns appear after at least five ratings.'**
  String get alertnessNotEnough;

  /// No description provided for @alertnessNote.
  ///
  /// In en, this message translates to:
  /// **'These are averages of your own ratings. They show what went together, not what caused it.'**
  String get alertnessNote;

  /// No description provided for @yourRatings.
  ///
  /// In en, this message translates to:
  /// **'Your ratings'**
  String get yourRatings;

  /// No description provided for @editRating.
  ///
  /// In en, this message translates to:
  /// **'Change rating'**
  String get editRating;

  /// No description provided for @importing.
  ///
  /// In en, this message translates to:
  /// **'Importing book…'**
  String get importing;

  /// No description provided for @importFailed.
  ///
  /// In en, this message translates to:
  /// **'Import failed'**
  String get importFailed;

  /// No description provided for @alreadyInLibrary.
  ///
  /// In en, this message translates to:
  /// **'This book is already in your library.'**
  String get alreadyInLibrary;

  /// No description provided for @errUnsupported.
  ///
  /// In en, this message translates to:
  /// **'This file type is not supported. Choose an EPUB, MOBI, AZW3, FB2, HTML or TXT file.'**
  String get errUnsupported;

  /// No description provided for @errMalformed.
  ///
  /// In en, this message translates to:
  /// **'This file is damaged or is not a valid ebook. Try downloading it again.'**
  String get errMalformed;

  /// No description provided for @errDrm.
  ///
  /// In en, this message translates to:
  /// **'This book is protected with DRM, so ReadZen cannot open it. Books without DRM work.'**
  String get errDrm;

  /// No description provided for @errTooLarge.
  ///
  /// In en, this message translates to:
  /// **'This file is too large to import safely.'**
  String get errTooLarge;

  /// No description provided for @errUnsafe.
  ///
  /// In en, this message translates to:
  /// **'This file contains unsafe paths and was not imported.'**
  String get errUnsafe;

  /// No description provided for @errEmpty.
  ///
  /// In en, this message translates to:
  /// **'No readable text was found in this file.'**
  String get errEmpty;

  /// No description provided for @errStorage.
  ///
  /// In en, this message translates to:
  /// **'The file could not be read or stored. Check the free space on your phone.'**
  String get errStorage;

  /// No description provided for @bookDetails.
  ///
  /// In en, this message translates to:
  /// **'Book details'**
  String get bookDetails;

  /// No description provided for @editDetails.
  ///
  /// In en, this message translates to:
  /// **'Edit details'**
  String get editDetails;

  /// No description provided for @title.
  ///
  /// In en, this message translates to:
  /// **'Title'**
  String get title;

  /// No description provided for @author.
  ///
  /// In en, this message translates to:
  /// **'Author'**
  String get author;

  /// No description provided for @bookLanguage.
  ///
  /// In en, this message translates to:
  /// **'Language of the book'**
  String get bookLanguage;

  /// No description provided for @otherLanguage.
  ///
  /// In en, this message translates to:
  /// **'Other or unknown'**
  String get otherLanguage;

  /// No description provided for @english.
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get english;

  /// No description provided for @dutch.
  ///
  /// In en, this message translates to:
  /// **'Dutch'**
  String get dutch;

  /// No description provided for @category.
  ///
  /// In en, this message translates to:
  /// **'Category'**
  String get category;

  /// No description provided for @noCategory.
  ///
  /// In en, this message translates to:
  /// **'No category'**
  String get noCategory;

  /// No description provided for @newCategory.
  ///
  /// In en, this message translates to:
  /// **'New category'**
  String get newCategory;

  /// No description provided for @deleteBook.
  ///
  /// In en, this message translates to:
  /// **'Delete book'**
  String get deleteBook;

  /// No description provided for @deleteBookTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete “{title}”?'**
  String deleteBookTitle(String title);

  /// No description provided for @deleteBookBody.
  ///
  /// In en, this message translates to:
  /// **'The book, your place, bookmarks, notes and recordings are removed. Your daily totals stay.'**
  String get deleteBookBody;

  /// No description provided for @allBooks.
  ///
  /// In en, this message translates to:
  /// **'All books'**
  String get allBooks;

  /// No description provided for @searchLibrary.
  ///
  /// In en, this message translates to:
  /// **'Search your library'**
  String get searchLibrary;

  /// No description provided for @noResults.
  ///
  /// In en, this message translates to:
  /// **'No books found'**
  String get noResults;

  /// No description provided for @emptyLibrary.
  ///
  /// In en, this message translates to:
  /// **'Your library is empty'**
  String get emptyLibrary;

  /// No description provided for @emptyLibraryHint.
  ///
  /// In en, this message translates to:
  /// **'Import an EPUB, MOBI or other ebook. Books stay on this phone.'**
  String get emptyLibraryHint;

  /// No description provided for @bookSemantics.
  ///
  /// In en, this message translates to:
  /// **'{title}, {author}, {percent}% read'**
  String bookSemantics(String title, String author, int percent);

  /// No description provided for @bookOptions.
  ///
  /// In en, this message translates to:
  /// **'book options'**
  String get bookOptions;

  /// No description provided for @bookMissing.
  ///
  /// In en, this message translates to:
  /// **'This book is no longer in your library.'**
  String get bookMissing;

  /// No description provided for @chapterN.
  ///
  /// In en, this message translates to:
  /// **'Chapter {number}'**
  String chapterN(int number);

  /// No description provided for @chapterOf.
  ///
  /// In en, this message translates to:
  /// **'Chapter {number} of {total}'**
  String chapterOf(int number, int total);

  /// No description provided for @nextChapter.
  ///
  /// In en, this message translates to:
  /// **'Next chapter'**
  String get nextChapter;

  /// No description provided for @bookFinished.
  ///
  /// In en, this message translates to:
  /// **'You have finished this book'**
  String get bookFinished;

  /// No description provided for @contents.
  ///
  /// In en, this message translates to:
  /// **'Contents'**
  String get contents;

  /// No description provided for @bookmarksCount.
  ///
  /// In en, this message translates to:
  /// **'Bookmarks ({count})'**
  String bookmarksCount(int count);

  /// No description provided for @bookmarkAdded.
  ///
  /// In en, this message translates to:
  /// **'Bookmark added'**
  String get bookmarkAdded;

  /// No description provided for @addBookmark.
  ///
  /// In en, this message translates to:
  /// **'Add bookmark'**
  String get addBookmark;

  /// No description provided for @addNote.
  ///
  /// In en, this message translates to:
  /// **'Add note'**
  String get addNote;

  /// No description provided for @editNote.
  ///
  /// In en, this message translates to:
  /// **'Edit note'**
  String get editNote;

  /// No description provided for @note.
  ///
  /// In en, this message translates to:
  /// **'Note'**
  String get note;

  /// No description provided for @noteOptional.
  ///
  /// In en, this message translates to:
  /// **'Note (optional)'**
  String get noteOptional;

  /// No description provided for @appearance.
  ///
  /// In en, this message translates to:
  /// **'Appearance'**
  String get appearance;

  /// No description provided for @moreOptions.
  ///
  /// In en, this message translates to:
  /// **'More options'**
  String get moreOptions;

  /// No description provided for @paragraphOptions.
  ///
  /// In en, this message translates to:
  /// **'Paragraph options'**
  String get paragraphOptions;

  /// No description provided for @saveFailed.
  ///
  /// In en, this message translates to:
  /// **'Your progress could not be saved. Check the free space on your phone.'**
  String get saveFailed;

  /// No description provided for @themeMidnight.
  ///
  /// In en, this message translates to:
  /// **'Midnight'**
  String get themeMidnight;

  /// No description provided for @themePaper.
  ///
  /// In en, this message translates to:
  /// **'Paper'**
  String get themePaper;

  /// No description provided for @themeBright.
  ///
  /// In en, this message translates to:
  /// **'Bright'**
  String get themeBright;

  /// No description provided for @themeWarm.
  ///
  /// In en, this message translates to:
  /// **'Warm'**
  String get themeWarm;

  /// No description provided for @themeContrast.
  ///
  /// In en, this message translates to:
  /// **'High contrast'**
  String get themeContrast;

  /// No description provided for @serif.
  ///
  /// In en, this message translates to:
  /// **'Serif'**
  String get serif;

  /// No description provided for @sans.
  ///
  /// In en, this message translates to:
  /// **'Sans serif'**
  String get sans;

  /// No description provided for @fontSize.
  ///
  /// In en, this message translates to:
  /// **'Text size'**
  String get fontSize;

  /// No description provided for @lineSpacing.
  ///
  /// In en, this message translates to:
  /// **'Line spacing'**
  String get lineSpacing;

  /// No description provided for @margins.
  ///
  /// In en, this message translates to:
  /// **'Margins'**
  String get margins;

  /// No description provided for @focusLens.
  ///
  /// In en, this message translates to:
  /// **'Focus lens'**
  String get focusLens;

  /// No description provided for @focusLensHint.
  ///
  /// In en, this message translates to:
  /// **'A calm guide that keeps your place.'**
  String get focusLensHint;

  /// No description provided for @dimming.
  ///
  /// In en, this message translates to:
  /// **'Dimming'**
  String get dimming;

  /// No description provided for @enlargeLine.
  ///
  /// In en, this message translates to:
  /// **'Show the line enlarged below'**
  String get enlargeLine;

  /// No description provided for @haptics.
  ///
  /// In en, this message translates to:
  /// **'Gentle vibration per line'**
  String get haptics;

  /// No description provided for @onlyThisBook.
  ///
  /// In en, this message translates to:
  /// **'Only for this book'**
  String get onlyThisBook;

  /// No description provided for @onlyThisBookHint.
  ///
  /// In en, this message translates to:
  /// **'Keep separate settings for this book.'**
  String get onlyThisBookHint;

  /// No description provided for @previousLine.
  ///
  /// In en, this message translates to:
  /// **'Previous line'**
  String get previousLine;

  /// No description provided for @nextLine.
  ///
  /// In en, this message translates to:
  /// **'Next line'**
  String get nextLine;

  /// No description provided for @lineOf.
  ///
  /// In en, this message translates to:
  /// **'Line {line} of {total}'**
  String lineOf(int line, int total);

  /// No description provided for @startAuto.
  ///
  /// In en, this message translates to:
  /// **'Move the lens automatically'**
  String get startAuto;

  /// No description provided for @stopAuto.
  ///
  /// In en, this message translates to:
  /// **'Pause the automatic lens'**
  String get stopAuto;

  /// No description provided for @readingMode.
  ///
  /// In en, this message translates to:
  /// **'Reading mode'**
  String get readingMode;

  /// No description provided for @alertMode.
  ///
  /// In en, this message translates to:
  /// **'Alert'**
  String get alertMode;

  /// No description provided for @trainingMode.
  ///
  /// In en, this message translates to:
  /// **'Training'**
  String get trainingMode;

  /// No description provided for @zenModeHint.
  ///
  /// In en, this message translates to:
  /// **'Quiet reading without prompts.'**
  String get zenModeHint;

  /// No description provided for @alertModeHint.
  ///
  /// In en, this message translates to:
  /// **'Short sprints with optional recall questions.'**
  String get alertModeHint;

  /// No description provided for @trainingModeHint.
  ///
  /// In en, this message translates to:
  /// **'Practise your pace and recall. Understanding comes before speed.'**
  String get trainingModeHint;

  /// No description provided for @startSprint.
  ///
  /// In en, this message translates to:
  /// **'Start a sprint'**
  String get startSprint;

  /// No description provided for @sprintHint.
  ///
  /// In en, this message translates to:
  /// **'A sprint is a short, voluntary session. You can stop at any time.'**
  String get sprintHint;

  /// No description provided for @byTime.
  ///
  /// In en, this message translates to:
  /// **'By time'**
  String get byTime;

  /// No description provided for @byWords.
  ///
  /// In en, this message translates to:
  /// **'By words'**
  String get byWords;

  /// No description provided for @minutesShort.
  ///
  /// In en, this message translates to:
  /// **'{count} min'**
  String minutesShort(int count);

  /// No description provided for @wordsCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 word} other{{count} words}}'**
  String wordsCount(int count);

  /// No description provided for @checkpointEvery.
  ///
  /// In en, this message translates to:
  /// **'Recall question every'**
  String get checkpointEvery;

  /// No description provided for @timeRemaining.
  ///
  /// In en, this message translates to:
  /// **'{time} left'**
  String timeRemaining(String time);

  /// No description provided for @sprintWords.
  ///
  /// In en, this message translates to:
  /// **'{count} of {target} words'**
  String sprintWords(int count, int target);

  /// No description provided for @pauseSprint.
  ///
  /// In en, this message translates to:
  /// **'Pause sprint'**
  String get pauseSprint;

  /// No description provided for @resumeSprint.
  ///
  /// In en, this message translates to:
  /// **'Resume sprint'**
  String get resumeSprint;

  /// No description provided for @endSprint.
  ///
  /// In en, this message translates to:
  /// **'End sprint'**
  String get endSprint;

  /// No description provided for @sprintDone.
  ///
  /// In en, this message translates to:
  /// **'Sprint finished: {time}, about {words} words.'**
  String sprintDone(String time, int words);

  /// No description provided for @checkpoint.
  ///
  /// In en, this message translates to:
  /// **'Look back'**
  String get checkpoint;

  /// No description provided for @checkpointReady.
  ///
  /// In en, this message translates to:
  /// **'A good moment to recall what you just read.'**
  String get checkpointReady;

  /// No description provided for @checkpointPrompt.
  ///
  /// In en, this message translates to:
  /// **'What was the main idea? Think of it, or write it down.'**
  String get checkpointPrompt;

  /// No description provided for @recall.
  ///
  /// In en, this message translates to:
  /// **'Look back'**
  String get recall;

  /// No description provided for @understood.
  ///
  /// In en, this message translates to:
  /// **'Understood'**
  String get understood;

  /// No description provided for @unsure.
  ///
  /// In en, this message translates to:
  /// **'Unsure'**
  String get unsure;

  /// No description provided for @howAlert.
  ///
  /// In en, this message translates to:
  /// **'How alert are you?'**
  String get howAlert;

  /// No description provided for @alertnessHint.
  ///
  /// In en, this message translates to:
  /// **'Only your own impression. ReadZen does not measure alertness.'**
  String get alertnessHint;

  /// No description provided for @timeToRest.
  ///
  /// In en, this message translates to:
  /// **'Time to rest'**
  String get timeToRest;

  /// No description provided for @timeToRestHint.
  ///
  /// In en, this message translates to:
  /// **'You are very sleepy. Rest will help more than reading on. Your place is saved.'**
  String get timeToRestHint;

  /// No description provided for @takeItEasy.
  ///
  /// In en, this message translates to:
  /// **'Take it easy'**
  String get takeItEasy;

  /// No description provided for @takeItEasyHint.
  ///
  /// In en, this message translates to:
  /// **'A short break or a shorter sprint may feel better. Stopping is fine too.'**
  String get takeItEasyHint;

  /// No description provided for @shorterSprint.
  ///
  /// In en, this message translates to:
  /// **'3-minute sprint'**
  String get shorterSprint;

  /// No description provided for @stopReading.
  ///
  /// In en, this message translates to:
  /// **'Stop reading'**
  String get stopReading;

  /// No description provided for @keepReading.
  ///
  /// In en, this message translates to:
  /// **'Keep reading'**
  String get keepReading;

  /// No description provided for @zenBreaks.
  ///
  /// In en, this message translates to:
  /// **'Zen breaks'**
  String get zenBreaks;

  /// No description provided for @breaksHint.
  ///
  /// In en, this message translates to:
  /// **'Short pauses for eyes and mind. Break time never counts as reading.'**
  String get breaksHint;

  /// No description provided for @takeBreak.
  ///
  /// In en, this message translates to:
  /// **'Take a break'**
  String get takeBreak;

  /// No description provided for @eyeRest.
  ///
  /// In en, this message translates to:
  /// **'Eye rest'**
  String get eyeRest;

  /// No description provided for @eyeRestHint.
  ///
  /// In en, this message translates to:
  /// **'Look away from the screen at something far away for 20 seconds.'**
  String get eyeRestHint;

  /// No description provided for @blinkRelax.
  ///
  /// In en, this message translates to:
  /// **'Blink and relax'**
  String get blinkRelax;

  /// No description provided for @blinkHint.
  ///
  /// In en, this message translates to:
  /// **'Let your eyes soften and blink naturally.'**
  String get blinkHint;

  /// No description provided for @eyesClosed.
  ///
  /// In en, this message translates to:
  /// **'Eyes closed'**
  String get eyesClosed;

  /// No description provided for @eyesClosedHint.
  ///
  /// In en, this message translates to:
  /// **'Close your eyes. The screen goes dark and vibrates once at the end.'**
  String get eyesClosedHint;

  /// No description provided for @movementBreak.
  ///
  /// In en, this message translates to:
  /// **'2-minute movement break'**
  String get movementBreak;

  /// No description provided for @movementHint.
  ///
  /// In en, this message translates to:
  /// **'Stand up, stretch or walk around if that feels good.'**
  String get movementHint;

  /// No description provided for @breathing.
  ///
  /// In en, this message translates to:
  /// **'Breathing'**
  String get breathing;

  /// No description provided for @breathingHint.
  ///
  /// In en, this message translates to:
  /// **'Follow the slow rhythm, or breathe comfortably in your own way.'**
  String get breathingHint;

  /// No description provided for @breatheIn.
  ///
  /// In en, this message translates to:
  /// **'Breathe in'**
  String get breatheIn;

  /// No description provided for @breatheOut.
  ///
  /// In en, this message translates to:
  /// **'Breathe out'**
  String get breatheOut;

  /// No description provided for @breakDone.
  ///
  /// In en, this message translates to:
  /// **'Well rested'**
  String get breakDone;

  /// No description provided for @breakReminder.
  ///
  /// In en, this message translates to:
  /// **'Remind me to rest my eyes'**
  String get breakReminder;

  /// No description provided for @breakReminderHint.
  ///
  /// In en, this message translates to:
  /// **'After {minutes} minutes of active reading'**
  String breakReminderHint(int minutes);

  /// No description provided for @breakDue.
  ///
  /// In en, this message translates to:
  /// **'You have been reading for a while. Rest your eyes?'**
  String get breakDue;

  /// No description provided for @restEyes.
  ///
  /// In en, this message translates to:
  /// **'Rest eyes'**
  String get restEyes;

  /// No description provided for @snooze.
  ///
  /// In en, this message translates to:
  /// **'In 5 minutes'**
  String get snooze;

  /// No description provided for @retreats.
  ///
  /// In en, this message translates to:
  /// **'Virtual retreats'**
  String get retreats;

  /// No description provided for @retreatsHint.
  ///
  /// In en, this message translates to:
  /// **'A calm view on your screen. For your eyes, look away instead.'**
  String get retreatsHint;

  /// No description provided for @retreatGarden.
  ///
  /// In en, this message translates to:
  /// **'Japanese Zen Garden'**
  String get retreatGarden;

  /// No description provided for @retreatBeach.
  ///
  /// In en, this message translates to:
  /// **'Tropical Beach'**
  String get retreatBeach;

  /// No description provided for @retreatLake.
  ///
  /// In en, this message translates to:
  /// **'Mountain Lake'**
  String get retreatLake;

  /// No description provided for @retreatWaterfall.
  ///
  /// In en, this message translates to:
  /// **'Waterfall Sanctuary'**
  String get retreatWaterfall;

  /// No description provided for @retreatForest.
  ///
  /// In en, this message translates to:
  /// **'Enchanted Forest'**
  String get retreatForest;

  /// No description provided for @retreatObservatory.
  ///
  /// In en, this message translates to:
  /// **'Celestial Observatory'**
  String get retreatObservatory;

  /// No description provided for @leaveRetreat.
  ///
  /// In en, this message translates to:
  /// **'Leave retreat'**
  String get leaveRetreat;

  /// No description provided for @ambientSound.
  ///
  /// In en, this message translates to:
  /// **'Ambient sound'**
  String get ambientSound;

  /// No description provided for @soundUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Sound is not available.'**
  String get soundUnavailable;

  /// No description provided for @volume.
  ///
  /// In en, this message translates to:
  /// **'Volume'**
  String get volume;

  /// No description provided for @listen.
  ///
  /// In en, this message translates to:
  /// **'Listen'**
  String get listen;

  /// No description provided for @listenFromHere.
  ///
  /// In en, this message translates to:
  /// **'Listen from here'**
  String get listenFromHere;

  /// No description provided for @narration.
  ///
  /// In en, this message translates to:
  /// **'Read aloud'**
  String get narration;

  /// No description provided for @preparingVoice.
  ///
  /// In en, this message translates to:
  /// **'Preparing voice…'**
  String get preparingVoice;

  /// No description provided for @offlineVoice.
  ///
  /// In en, this message translates to:
  /// **'Offline voice · {language}'**
  String offlineVoice(String language);

  /// No description provided for @noOfflineVoice.
  ///
  /// In en, this message translates to:
  /// **'No offline voice for this language ({language}). Install one in Android’s text-to-speech settings, or add natural voices in ReadZen’s settings. ReadZen never uses online voices.'**
  String noOfflineVoice(String language);

  /// No description provided for @speechFailed.
  ///
  /// In en, this message translates to:
  /// **'The speech engine did not respond.'**
  String get speechFailed;

  /// No description provided for @narrationDone.
  ///
  /// In en, this message translates to:
  /// **'End of the book'**
  String get narrationDone;

  /// No description provided for @stopNarration.
  ///
  /// In en, this message translates to:
  /// **'Stop reading aloud'**
  String get stopNarration;

  /// No description provided for @previousSentence.
  ///
  /// In en, this message translates to:
  /// **'Previous sentence'**
  String get previousSentence;

  /// No description provided for @nextSentence.
  ///
  /// In en, this message translates to:
  /// **'Next sentence'**
  String get nextSentence;

  /// No description provided for @repeatSentence.
  ///
  /// In en, this message translates to:
  /// **'Repeat sentence'**
  String get repeatSentence;

  /// No description provided for @voiceAndSpeed.
  ///
  /// In en, this message translates to:
  /// **'Voice and speed'**
  String get voiceAndSpeed;

  /// No description provided for @voice.
  ///
  /// In en, this message translates to:
  /// **'Voice'**
  String get voice;

  /// No description provided for @speed.
  ///
  /// In en, this message translates to:
  /// **'Speed'**
  String get speed;

  /// No description provided for @speedValue.
  ///
  /// In en, this message translates to:
  /// **'{rate}×'**
  String speedValue(String rate);

  /// No description provided for @pitch.
  ///
  /// In en, this message translates to:
  /// **'Pitch'**
  String get pitch;

  /// No description provided for @followSpeech.
  ///
  /// In en, this message translates to:
  /// **'Page follows the voice'**
  String get followSpeech;

  /// No description provided for @voiceSettingsAndroid.
  ///
  /// In en, this message translates to:
  /// **'Android voice settings'**
  String get voiceSettingsAndroid;

  /// No description provided for @voiceSettingsHint.
  ///
  /// In en, this message translates to:
  /// **'Install or change offline voices.'**
  String get voiceSettingsHint;

  /// No description provided for @openTtsManually.
  ///
  /// In en, this message translates to:
  /// **'Open Android settings and search for “text-to-speech”.'**
  String get openTtsManually;

  /// No description provided for @practiseAloud.
  ///
  /// In en, this message translates to:
  /// **'Practise aloud'**
  String get practiseAloud;

  /// No description provided for @practiseThisParagraph.
  ///
  /// In en, this message translates to:
  /// **'Practise this paragraph aloud'**
  String get practiseThisParagraph;

  /// No description provided for @hearExample.
  ///
  /// In en, this message translates to:
  /// **'Hear example'**
  String get hearExample;

  /// No description provided for @exampleNote.
  ///
  /// In en, this message translates to:
  /// **'The voice is an example, not the only correct pronunciation.'**
  String get exampleNote;

  /// No description provided for @record.
  ///
  /// In en, this message translates to:
  /// **'Record'**
  String get record;

  /// No description provided for @recordAgain.
  ///
  /// In en, this message translates to:
  /// **'Record again'**
  String get recordAgain;

  /// No description provided for @recording.
  ///
  /// In en, this message translates to:
  /// **'Recording…'**
  String get recording;

  /// No description provided for @yourRecording.
  ///
  /// In en, this message translates to:
  /// **'Your recording'**
  String get yourRecording;

  /// No description provided for @stopRecording.
  ///
  /// In en, this message translates to:
  /// **'Stop recording'**
  String get stopRecording;

  /// No description provided for @replay.
  ///
  /// In en, this message translates to:
  /// **'Play recording'**
  String get replay;

  /// No description provided for @analyze.
  ///
  /// In en, this message translates to:
  /// **'Get feedback'**
  String get analyze;

  /// No description provided for @analyzing.
  ///
  /// In en, this message translates to:
  /// **'Listening back on this phone…'**
  String get analyzing;

  /// No description provided for @analysisFailed.
  ///
  /// In en, this message translates to:
  /// **'Feedback failed. Your recording is still here. Try a shorter one, or import the model again.'**
  String get analysisFailed;

  /// No description provided for @micTitle.
  ///
  /// In en, this message translates to:
  /// **'Use the microphone?'**
  String get micTitle;

  /// No description provided for @micBody.
  ///
  /// In en, this message translates to:
  /// **'ReadZen records only while you see the recording indicator. Audio stays on this phone and is deleted when you leave, unless you save it.'**
  String get micBody;

  /// No description provided for @agree.
  ///
  /// In en, this message translates to:
  /// **'Agree'**
  String get agree;

  /// No description provided for @micDenied.
  ///
  /// In en, this message translates to:
  /// **'Without microphone access you cannot record. You can allow it in Android’s app settings. Reading works without it.'**
  String get micDenied;

  /// No description provided for @lowStorage.
  ///
  /// In en, this message translates to:
  /// **'There is not enough free space on your phone.'**
  String get lowStorage;

  /// No description provided for @recordingFailed.
  ///
  /// In en, this message translates to:
  /// **'The recording could not be made or played.'**
  String get recordingFailed;

  /// No description provided for @recordingSaved.
  ///
  /// In en, this message translates to:
  /// **'Saved on this phone.'**
  String get recordingSaved;

  /// No description provided for @notSavedNote.
  ///
  /// In en, this message translates to:
  /// **'Not saved. It is deleted when you leave this screen.'**
  String get notSavedNote;

  /// No description provided for @noModelFor.
  ///
  /// In en, this message translates to:
  /// **'Feedback needs a speech model for this language ({language}). You can import one in settings.'**
  String noModelFor(String language);

  /// No description provided for @languageNotSupported.
  ///
  /// In en, this message translates to:
  /// **'Feedback works for English and Dutch only, not for this language ({language}).'**
  String languageNotSupported(String language);

  /// No description provided for @readingEstimate.
  ///
  /// In en, this message translates to:
  /// **'Reading accuracy and fluency estimate'**
  String get readingEstimate;

  /// No description provided for @wordsRecognized.
  ///
  /// In en, this message translates to:
  /// **'Words recognized as written'**
  String get wordsRecognized;

  /// No description provided for @completion.
  ///
  /// In en, this message translates to:
  /// **'Text read'**
  String get completion;

  /// No description provided for @paceLabel.
  ///
  /// In en, this message translates to:
  /// **'Pace'**
  String get paceLabel;

  /// No description provided for @pauses.
  ///
  /// In en, this message translates to:
  /// **'Pauses'**
  String get pauses;

  /// No description provided for @pausesValue.
  ///
  /// In en, this message translates to:
  /// **'{count}, longest {seconds} s'**
  String pausesValue(int count, String seconds);

  /// No description provided for @repetitions.
  ///
  /// In en, this message translates to:
  /// **'Repeated words'**
  String get repetitions;

  /// No description provided for @assessmentNote.
  ///
  /// In en, this message translates to:
  /// **'This compares what the speech model heard with the text. Accent, noise and model errors affect it, so it is not a judgement of your pronunciation.'**
  String get assessmentNote;

  /// No description provided for @legendDifferent.
  ///
  /// In en, this message translates to:
  /// **'Heard differently'**
  String get legendDifferent;

  /// No description provided for @legendMissing.
  ///
  /// In en, this message translates to:
  /// **'Not heard'**
  String get legendMissing;

  /// No description provided for @legendUncertain.
  ///
  /// In en, this message translates to:
  /// **'Uncertain'**
  String get legendUncertain;

  /// No description provided for @wordHeardAs.
  ///
  /// In en, this message translates to:
  /// **'“{word}” was heard as “{heard}”'**
  String wordHeardAs(String word, String heard);

  /// No description provided for @wordNotHeard.
  ///
  /// In en, this message translates to:
  /// **'“{word}” was not heard'**
  String wordNotHeard(String word);

  /// No description provided for @limitNoSpeech.
  ///
  /// In en, this message translates to:
  /// **'No speech was recognized.'**
  String get limitNoSpeech;

  /// No description provided for @limitShort.
  ///
  /// In en, this message translates to:
  /// **'This is very short, so the estimate is unreliable.'**
  String get limitShort;

  /// No description provided for @limitNoise.
  ///
  /// In en, this message translates to:
  /// **'There is background noise, so the estimate is unreliable.'**
  String get limitNoise;

  /// No description provided for @general.
  ///
  /// In en, this message translates to:
  /// **'General'**
  String get general;

  /// No description provided for @appLanguage.
  ///
  /// In en, this message translates to:
  /// **'App language'**
  String get appLanguage;

  /// No description provided for @systemDefault.
  ///
  /// In en, this message translates to:
  /// **'Same as phone'**
  String get systemDefault;

  /// No description provided for @appTheme.
  ///
  /// In en, this message translates to:
  /// **'App theme'**
  String get appTheme;

  /// No description provided for @dark.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get dark;

  /// No description provided for @light.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get light;

  /// No description provided for @alertAndTraining.
  ///
  /// In en, this message translates to:
  /// **'Alert and Training'**
  String get alertAndTraining;

  /// No description provided for @keepAlertness.
  ///
  /// In en, this message translates to:
  /// **'Keep my alertness ratings'**
  String get keepAlertness;

  /// No description provided for @keepAlertnessHint.
  ///
  /// In en, this message translates to:
  /// **'Stored only on this phone.'**
  String get keepAlertnessHint;

  /// No description provided for @remindAfter.
  ///
  /// In en, this message translates to:
  /// **'Remind me after'**
  String get remindAfter;

  /// No description provided for @keepBreaks.
  ///
  /// In en, this message translates to:
  /// **'Keep a break history'**
  String get keepBreaks;

  /// No description provided for @keepBreaksHint.
  ///
  /// In en, this message translates to:
  /// **'Stored only on this phone.'**
  String get keepBreaksHint;

  /// No description provided for @keepRecordings.
  ///
  /// In en, this message translates to:
  /// **'Keep saved recordings'**
  String get keepRecordings;

  /// No description provided for @untilDeleted.
  ///
  /// In en, this message translates to:
  /// **'Until I delete them'**
  String get untilDeleted;

  /// No description provided for @daysCount.
  ///
  /// In en, this message translates to:
  /// **'{count} days'**
  String daysCount(int count);

  /// No description provided for @savedRecordings.
  ///
  /// In en, this message translates to:
  /// **'Saved recordings ({count})'**
  String savedRecordings(int count);

  /// No description provided for @deleteAllRecordings.
  ///
  /// In en, this message translates to:
  /// **'Delete all recordings'**
  String get deleteAllRecordings;

  /// No description provided for @cannotUndo.
  ///
  /// In en, this message translates to:
  /// **'This cannot be undone.'**
  String get cannotUndo;

  /// No description provided for @importModel.
  ///
  /// In en, this message translates to:
  /// **'Import speech model'**
  String get importModel;

  /// No description provided for @importModelHint.
  ///
  /// In en, this message translates to:
  /// **'A Whisper model for sherpa-onnx, as a .tar.bz2 or .zip file on this phone. Multilingual models support English and Dutch.'**
  String get importModelHint;

  /// No description provided for @checkingModel.
  ///
  /// In en, this message translates to:
  /// **'Unpacking and checking the model. This can take a few minutes.'**
  String get checkingModel;

  /// No description provided for @installModel.
  ///
  /// In en, this message translates to:
  /// **'Install {name}?'**
  String installModel(String name);

  /// No description provided for @install.
  ///
  /// In en, this message translates to:
  /// **'Install'**
  String get install;

  /// No description provided for @modelDetails.
  ///
  /// In en, this message translates to:
  /// **'Size: {size}\nLanguages: {languages}\nVersion: {version}\n\nSHA-256 of the file:\n{hash}\n\nCompare this with the value from the publisher.'**
  String modelDetails(
    String size,
    String languages,
    String version,
    String hash,
  );

  /// No description provided for @modelUnsupported.
  ///
  /// In en, this message translates to:
  /// **'Choose a .tar.bz2 or .zip file.'**
  String get modelUnsupported;

  /// No description provided for @modelIncomplete.
  ///
  /// In en, this message translates to:
  /// **'This file does not contain a Whisper encoder, decoder and tokens file.'**
  String get modelIncomplete;

  /// No description provided for @modelDamaged.
  ///
  /// In en, this message translates to:
  /// **'This file is damaged and could not be unpacked.'**
  String get modelDamaged;

  /// No description provided for @removeModel.
  ///
  /// In en, this message translates to:
  /// **'Remove model'**
  String get removeModel;

  /// No description provided for @removeModelBody.
  ///
  /// In en, this message translates to:
  /// **'Remove {name}? You can import it again later.'**
  String removeModelBody(String name);

  /// No description provided for @privacyAndData.
  ///
  /// In en, this message translates to:
  /// **'Privacy and data'**
  String get privacyAndData;

  /// No description provided for @privacyText.
  ///
  /// In en, this message translates to:
  /// **'Books, notes, recordings and statistics stay on this phone. ReadZen has no internet permission, account or tracking.'**
  String get privacyText;

  /// No description provided for @deleteHistory.
  ///
  /// In en, this message translates to:
  /// **'Delete reading history'**
  String get deleteHistory;

  /// No description provided for @deleteHistoryHint.
  ///
  /// In en, this message translates to:
  /// **'Books, bookmarks and notes stay.'**
  String get deleteHistoryHint;

  /// No description provided for @deleteHistoryBody.
  ///
  /// In en, this message translates to:
  /// **'Daily totals, streak, sessions, speed tests, recall answers, alertness ratings and breaks are removed. This cannot be undone.'**
  String get deleteHistoryBody;

  /// No description provided for @deleteEverything.
  ///
  /// In en, this message translates to:
  /// **'Delete everything'**
  String get deleteEverything;

  /// No description provided for @deleteEverythingHint.
  ///
  /// In en, this message translates to:
  /// **'Returns the app to how it was when installed.'**
  String get deleteEverythingHint;

  /// No description provided for @deleteEverythingBody.
  ///
  /// In en, this message translates to:
  /// **'All books, notes, recordings, speech models, statistics and settings are removed. This cannot be undone.'**
  String get deleteEverythingBody;

  /// No description provided for @about.
  ///
  /// In en, this message translates to:
  /// **'About'**
  String get about;

  /// No description provided for @wellnessNote.
  ///
  /// In en, this message translates to:
  /// **'ReadZen is a reading aid. Breaks and alertness questions are not medical advice, and rest is the answer to real tiredness.'**
  String get wellnessNote;

  /// No description provided for @licences.
  ///
  /// In en, this message translates to:
  /// **'Open-source licences'**
  String get licences;

  /// No description provided for @importTitle.
  ///
  /// In en, this message translates to:
  /// **'Import'**
  String get importTitle;

  /// No description provided for @importOne.
  ///
  /// In en, this message translates to:
  /// **'One book'**
  String get importOne;

  /// No description provided for @importOneHint.
  ///
  /// In en, this message translates to:
  /// **'Choose an EPUB, MOBI, AZW3, FB2, HTML or TXT file.'**
  String get importOneHint;

  /// No description provided for @importFolder.
  ///
  /// In en, this message translates to:
  /// **'Whole folder'**
  String get importFolder;

  /// No description provided for @importFolderHint.
  ///
  /// In en, this message translates to:
  /// **'Finds all ebooks, also in subfolders, and sorts them into categories.'**
  String get importFolderHint;

  /// No description provided for @folderFailed.
  ///
  /// In en, this message translates to:
  /// **'This folder could not be read. Choose another folder.'**
  String get folderFailed;

  /// No description provided for @folderEmpty.
  ///
  /// In en, this message translates to:
  /// **'There are no ebooks in this folder.'**
  String get folderEmpty;

  /// No description provided for @folderHint.
  ///
  /// In en, this message translates to:
  /// **'Clear files that are not books.'**
  String get folderHint;

  /// No description provided for @filesFound.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 file found} other{{count} files found}}'**
  String filesFound(int count);

  /// No description provided for @importCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Import 1 book} other{Import {count} books}}'**
  String importCount(int count);

  /// No description provided for @importingOf.
  ///
  /// In en, this message translates to:
  /// **'Book {number} of {total}'**
  String importingOf(int number, int total);

  /// No description provided for @stoppingImport.
  ///
  /// In en, this message translates to:
  /// **'Stopping after this book…'**
  String get stoppingImport;

  /// No description provided for @importDone.
  ///
  /// In en, this message translates to:
  /// **'Import finished'**
  String get importDone;

  /// No description provided for @importedCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{No new books} =1{1 new book} other{{count} new books}}'**
  String importedCount(int count);

  /// No description provided for @duplicatesCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 book was already in your library.} other{{count} books were already in your library.}}'**
  String duplicatesCount(int count);

  /// No description provided for @failedCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 file could not be imported} other{{count} files could not be imported}}'**
  String failedCount(int count);

  /// No description provided for @reviewHint.
  ///
  /// In en, this message translates to:
  /// **'Tap a book for its reading strategy, or the pencil to change its category.'**
  String get reviewHint;

  /// No description provided for @done.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get done;

  /// No description provided for @useAllStrategies.
  ///
  /// In en, this message translates to:
  /// **'Use all strategies'**
  String get useAllStrategies;

  /// No description provided for @strategiesUsed.
  ///
  /// In en, this message translates to:
  /// **'Strategies set. You can change the reading mode at any time.'**
  String get strategiesUsed;

  /// No description provided for @strategyInUse.
  ///
  /// In en, this message translates to:
  /// **'Strategy in use'**
  String get strategyInUse;

  /// No description provided for @categories.
  ///
  /// In en, this message translates to:
  /// **'Categories'**
  String get categories;

  /// No description provided for @noCategories.
  ///
  /// In en, this message translates to:
  /// **'There are no categories yet. They appear when you import books.'**
  String get noCategories;

  /// No description provided for @booksCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 book} other{{count} books}}'**
  String booksCount(int count);

  /// No description provided for @renameCategory.
  ///
  /// In en, this message translates to:
  /// **'Rename category'**
  String get renameCategory;

  /// No description provided for @renameCategoryHint.
  ///
  /// In en, this message translates to:
  /// **'Use the name of another category to merge them.'**
  String get renameCategoryHint;

  /// No description provided for @deleteCategory.
  ///
  /// In en, this message translates to:
  /// **'Delete category'**
  String get deleteCategory;

  /// No description provided for @deleteCategoryBody.
  ///
  /// In en, this message translates to:
  /// **'The books stay in your library without a category.'**
  String get deleteCategoryBody;

  /// No description provided for @categoryOther.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get categoryOther;

  /// No description provided for @strategy.
  ///
  /// In en, this message translates to:
  /// **'Reading strategy'**
  String get strategy;

  /// No description provided for @strategyNone.
  ///
  /// In en, this message translates to:
  /// **'This book is too short to plan, or you have almost finished it.'**
  String get strategyNone;

  /// No description provided for @strategySummary.
  ///
  /// In en, this message translates to:
  /// **'{mode}, {sessions} × {minutes} min a day, about {days, plural, =1{1 day} other{{days} days}}'**
  String strategySummary(String mode, int sessions, int minutes, int days);

  /// No description provided for @strategySessions.
  ///
  /// In en, this message translates to:
  /// **'{sessions, plural, =1{1 session} other{{sessions} sessions}} of {minutes} minutes a day'**
  String strategySessions(int sessions, int minutes);

  /// No description provided for @strategyWords.
  ///
  /// In en, this message translates to:
  /// **'About {count} words a day'**
  String strategyWords(int count);

  /// No description provided for @strategyDays.
  ///
  /// In en, this message translates to:
  /// **'{days, plural, =1{Finished in about 1 day} other{Finished in about {days} days}}'**
  String strategyDays(int days);

  /// No description provided for @strategyWhyStudy.
  ///
  /// In en, this message translates to:
  /// **'This looks like a book to learn from. Short sessions with recall questions help you remember it.'**
  String get strategyWhyStudy;

  /// No description provided for @strategyWhyDemanding.
  ///
  /// In en, this message translates to:
  /// **'The sentences are demanding. Short sessions with recall questions help you keep hold of the text.'**
  String get strategyWhyDemanding;

  /// No description provided for @strategyWhyLong.
  ///
  /// In en, this message translates to:
  /// **'This is a long book. Short sprints make steady progress easier.'**
  String get strategyWhyLong;

  /// No description provided for @strategyWhyZen.
  ///
  /// In en, this message translates to:
  /// **'This book suits calm reading without prompts.'**
  String get strategyWhyZen;

  /// No description provided for @difficultyEasy.
  ///
  /// In en, this message translates to:
  /// **'Easy sentences'**
  String get difficultyEasy;

  /// No description provided for @difficultyAverage.
  ///
  /// In en, this message translates to:
  /// **'Average sentences'**
  String get difficultyAverage;

  /// No description provided for @difficultyDemanding.
  ///
  /// In en, this message translates to:
  /// **'Demanding sentences'**
  String get difficultyDemanding;

  /// No description provided for @strategyNote.
  ///
  /// In en, this message translates to:
  /// **'An estimate from the length, sentences and category of the book, and your own pace once known. Your daily goal does not change.'**
  String get strategyNote;

  /// No description provided for @useStrategy.
  ///
  /// In en, this message translates to:
  /// **'Use this strategy'**
  String get useStrategy;

  /// No description provided for @notNow.
  ///
  /// In en, this message translates to:
  /// **'Not now'**
  String get notNow;

  /// No description provided for @suggestedMinutes.
  ///
  /// In en, this message translates to:
  /// **'{count} min, suggested'**
  String suggestedMinutes(int count);

  /// No description provided for @genreScienceFiction.
  ///
  /// In en, this message translates to:
  /// **'Science fiction'**
  String get genreScienceFiction;

  /// No description provided for @genreFantasy.
  ///
  /// In en, this message translates to:
  /// **'Fantasy'**
  String get genreFantasy;

  /// No description provided for @genreMystery.
  ///
  /// In en, this message translates to:
  /// **'Mystery and thrillers'**
  String get genreMystery;

  /// No description provided for @genreRomance.
  ///
  /// In en, this message translates to:
  /// **'Romance'**
  String get genreRomance;

  /// No description provided for @genreChildren.
  ///
  /// In en, this message translates to:
  /// **'Children and youth'**
  String get genreChildren;

  /// No description provided for @genrePoetry.
  ///
  /// In en, this message translates to:
  /// **'Poetry'**
  String get genrePoetry;

  /// No description provided for @genreFiction.
  ///
  /// In en, this message translates to:
  /// **'Fiction'**
  String get genreFiction;

  /// No description provided for @genreBiography.
  ///
  /// In en, this message translates to:
  /// **'Biography'**
  String get genreBiography;

  /// No description provided for @genreHistory.
  ///
  /// In en, this message translates to:
  /// **'History'**
  String get genreHistory;

  /// No description provided for @genrePhilosophy.
  ///
  /// In en, this message translates to:
  /// **'Philosophy'**
  String get genrePhilosophy;

  /// No description provided for @genreReligion.
  ///
  /// In en, this message translates to:
  /// **'Religion'**
  String get genreReligion;

  /// No description provided for @genreHealth.
  ///
  /// In en, this message translates to:
  /// **'Health'**
  String get genreHealth;

  /// No description provided for @genreSelfHelp.
  ///
  /// In en, this message translates to:
  /// **'Self-help'**
  String get genreSelfHelp;

  /// No description provided for @genreBusiness.
  ///
  /// In en, this message translates to:
  /// **'Business'**
  String get genreBusiness;

  /// No description provided for @genreTechnology.
  ///
  /// In en, this message translates to:
  /// **'Technology'**
  String get genreTechnology;

  /// No description provided for @genreScience.
  ///
  /// In en, this message translates to:
  /// **'Science'**
  String get genreScience;

  /// No description provided for @genreCooking.
  ///
  /// In en, this message translates to:
  /// **'Cooking'**
  String get genreCooking;

  /// No description provided for @genreTravel.
  ///
  /// In en, this message translates to:
  /// **'Travel'**
  String get genreTravel;

  /// No description provided for @genreLanguages.
  ///
  /// In en, this message translates to:
  /// **'Language learning'**
  String get genreLanguages;

  /// No description provided for @genreArt.
  ///
  /// In en, this message translates to:
  /// **'Art and music'**
  String get genreArt;

  /// No description provided for @zenSubtitle.
  ///
  /// In en, this message translates to:
  /// **'A quiet moment for your mind.'**
  String get zenSubtitle;

  /// No description provided for @featuredRetreat.
  ///
  /// In en, this message translates to:
  /// **'Featured retreat'**
  String get featuredRetreat;

  /// No description provided for @exploreRetreats.
  ///
  /// In en, this message translates to:
  /// **'Explore retreats'**
  String get exploreRetreats;

  /// No description provided for @guidedBreathing.
  ///
  /// In en, this message translates to:
  /// **'Guided breathing'**
  String get guidedBreathing;

  /// No description provided for @guidedBreathingHint.
  ///
  /// In en, this message translates to:
  /// **'A gentle breathing rhythm'**
  String get guidedBreathingHint;

  /// No description provided for @eyeCare.
  ///
  /// In en, this message translates to:
  /// **'Eye care and movement'**
  String get eyeCare;

  /// No description provided for @duration.
  ///
  /// In en, this message translates to:
  /// **'Duration'**
  String get duration;

  /// No description provided for @beginRetreat.
  ///
  /// In en, this message translates to:
  /// **'Begin retreat'**
  String get beginRetreat;

  /// No description provided for @endRetreat.
  ///
  /// In en, this message translates to:
  /// **'End retreat'**
  String get endRetreat;

  /// No description provided for @soundOn.
  ///
  /// In en, this message translates to:
  /// **'Turn sound on'**
  String get soundOn;

  /// No description provided for @soundOff.
  ///
  /// In en, this message translates to:
  /// **'Turn sound off'**
  String get soundOff;

  /// No description provided for @soundStream.
  ///
  /// In en, this message translates to:
  /// **'Flowing water'**
  String get soundStream;

  /// No description provided for @soundWaves.
  ///
  /// In en, this message translates to:
  /// **'Ocean waves'**
  String get soundWaves;

  /// No description provided for @soundWind.
  ///
  /// In en, this message translates to:
  /// **'Soft wind'**
  String get soundWind;

  /// No description provided for @retreatGardenHint.
  ///
  /// In en, this message translates to:
  /// **'Maple leaves and a still pond at dawn.'**
  String get retreatGardenHint;

  /// No description provided for @retreatBeachHint.
  ///
  /// In en, this message translates to:
  /// **'Slow waves in the last sunlight.'**
  String get retreatBeachHint;

  /// No description provided for @retreatLakeHint.
  ///
  /// In en, this message translates to:
  /// **'Mist and still water at dawn.'**
  String get retreatLakeHint;

  /// No description provided for @retreatWaterfallHint.
  ///
  /// In en, this message translates to:
  /// **'Cool water, moss and ferns.'**
  String get retreatWaterfallHint;

  /// No description provided for @retreatForestHint.
  ///
  /// In en, this message translates to:
  /// **'Soft sunbeams between ancient trees.'**
  String get retreatForestHint;

  /// No description provided for @retreatObservatoryHint.
  ///
  /// In en, this message translates to:
  /// **'A clear night full of stars.'**
  String get retreatObservatoryHint;

  /// No description provided for @focus.
  ///
  /// In en, this message translates to:
  /// **'Focus'**
  String get focus;

  /// No description provided for @speak.
  ///
  /// In en, this message translates to:
  /// **'Speak'**
  String get speak;

  /// No description provided for @bookmark.
  ///
  /// In en, this message translates to:
  /// **'Bookmark'**
  String get bookmark;

  /// No description provided for @zenMoment.
  ///
  /// In en, this message translates to:
  /// **'Zen moment'**
  String get zenMoment;

  /// No description provided for @sortBy.
  ///
  /// In en, this message translates to:
  /// **'Sort by'**
  String get sortBy;

  /// No description provided for @sortRecent.
  ///
  /// In en, this message translates to:
  /// **'Recently read'**
  String get sortRecent;

  /// No description provided for @sortTitle.
  ///
  /// In en, this message translates to:
  /// **'Title'**
  String get sortTitle;

  /// No description provided for @sortAuthor.
  ///
  /// In en, this message translates to:
  /// **'Author'**
  String get sortAuthor;

  /// No description provided for @sortProgress.
  ///
  /// In en, this message translates to:
  /// **'Progress'**
  String get sortProgress;

  /// No description provided for @showList.
  ///
  /// In en, this message translates to:
  /// **'Show as list'**
  String get showList;

  /// No description provided for @showGrid.
  ///
  /// In en, this message translates to:
  /// **'Show as covers'**
  String get showGrid;

  /// No description provided for @statusNew.
  ///
  /// In en, this message translates to:
  /// **'Not started'**
  String get statusNew;

  /// No description provided for @statusFinished.
  ///
  /// In en, this message translates to:
  /// **'Finished'**
  String get statusFinished;

  /// No description provided for @measured.
  ///
  /// In en, this message translates to:
  /// **'Measured'**
  String get measured;

  /// No description provided for @estimated.
  ///
  /// In en, this message translates to:
  /// **'Estimated'**
  String get estimated;

  /// No description provided for @wordsWeek.
  ///
  /// In en, this message translates to:
  /// **'Words, last 7 days'**
  String get wordsWeek;

  /// No description provided for @recallUnderstood.
  ///
  /// In en, this message translates to:
  /// **'Recall questions understood'**
  String get recallUnderstood;

  /// No description provided for @countOf.
  ///
  /// In en, this message translates to:
  /// **'{count} of {total}'**
  String countOf(int count, int total);

  /// No description provided for @practiceTrend.
  ///
  /// In en, this message translates to:
  /// **'Words recognized, last practices'**
  String get practiceTrend;

  /// No description provided for @sceneMotion.
  ///
  /// In en, this message translates to:
  /// **'Moving scenes'**
  String get sceneMotion;

  /// No description provided for @sceneMotionHint.
  ///
  /// In en, this message translates to:
  /// **'Soft movement in water, mist and light. Off saves battery.'**
  String get sceneMotionHint;

  /// No description provided for @showLens.
  ///
  /// In en, this message translates to:
  /// **'Show the lens'**
  String get showLens;

  /// No description provided for @focusLine.
  ///
  /// In en, this message translates to:
  /// **'Line'**
  String get focusLine;

  /// No description provided for @focusWindow.
  ///
  /// In en, this message translates to:
  /// **'Window'**
  String get focusWindow;

  /// No description provided for @focusRuler.
  ///
  /// In en, this message translates to:
  /// **'Ruler'**
  String get focusRuler;

  /// No description provided for @focusRulerHint.
  ///
  /// In en, this message translates to:
  /// **'Guide only'**
  String get focusRulerHint;

  /// No description provided for @lineCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 line} other{{count} lines}}'**
  String lineCount(int count);

  /// No description provided for @windowSize.
  ///
  /// In en, this message translates to:
  /// **'Window size'**
  String get windowSize;

  /// No description provided for @dimLimited.
  ///
  /// In en, this message translates to:
  /// **'Limited to {percent}% with these colours, so all text stays readable.'**
  String dimLimited(int percent);

  /// No description provided for @readingPace.
  ///
  /// In en, this message translates to:
  /// **'Reading pace'**
  String get readingPace;

  /// No description provided for @autoMove.
  ///
  /// In en, this message translates to:
  /// **'Auto advance'**
  String get autoMove;

  /// No description provided for @autoMoveHint.
  ///
  /// In en, this message translates to:
  /// **'Moves the lens at your reading pace. Start and pause it below the page.'**
  String get autoMoveHint;

  /// No description provided for @pauseOnTouch.
  ///
  /// In en, this message translates to:
  /// **'Pause on touch'**
  String get pauseOnTouch;

  /// No description provided for @sentencePause.
  ///
  /// In en, this message translates to:
  /// **'Short pause after sentences'**
  String get sentencePause;

  /// No description provided for @askNextChapter.
  ///
  /// In en, this message translates to:
  /// **'Ask to continue after a chapter'**
  String get askNextChapter;

  /// No description provided for @askNextChapterHint.
  ///
  /// In en, this message translates to:
  /// **'Otherwise the lens just stops.'**
  String get askNextChapterHint;

  /// No description provided for @focusPerBook.
  ///
  /// In en, this message translates to:
  /// **'The lens settings are kept for this book. Colours follow the reader appearance.'**
  String get focusPerBook;

  /// No description provided for @resetLens.
  ///
  /// In en, this message translates to:
  /// **'Reset the lens for this book'**
  String get resetLens;

  /// No description provided for @readingSession.
  ///
  /// In en, this message translates to:
  /// **'Reading session'**
  String get readingSession;

  /// No description provided for @sessionTime.
  ///
  /// In en, this message translates to:
  /// **'{time} active'**
  String sessionTime(String time);

  /// No description provided for @showControls.
  ///
  /// In en, this message translates to:
  /// **'Show reading controls'**
  String get showControls;

  /// No description provided for @hideControls.
  ///
  /// In en, this message translates to:
  /// **'Hide reading controls'**
  String get hideControls;

  /// No description provided for @chapterDone.
  ///
  /// In en, this message translates to:
  /// **'End of this chapter. Continue with the next?'**
  String get chapterDone;

  /// No description provided for @stayHere.
  ///
  /// In en, this message translates to:
  /// **'Stay here'**
  String get stayHere;

  /// No description provided for @readWithLens.
  ///
  /// In en, this message translates to:
  /// **'Read with the lens'**
  String get readWithLens;

  /// No description provided for @searchBook.
  ///
  /// In en, this message translates to:
  /// **'Search in this book'**
  String get searchBook;

  /// No description provided for @clear.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get clear;

  /// No description provided for @highlight.
  ///
  /// In en, this message translates to:
  /// **'Highlight'**
  String get highlight;

  /// No description provided for @lookUp.
  ///
  /// In en, this message translates to:
  /// **'Look up'**
  String get lookUp;

  /// No description provided for @copy.
  ///
  /// In en, this message translates to:
  /// **'Copy'**
  String get copy;

  /// No description provided for @more.
  ///
  /// In en, this message translates to:
  /// **'More'**
  String get more;

  /// No description provided for @copied.
  ///
  /// In en, this message translates to:
  /// **'Copied'**
  String get copied;

  /// No description provided for @noDictionary.
  ///
  /// In en, this message translates to:
  /// **'No dictionary or translation app found on this phone. Install one to look up words.'**
  String get noDictionary;

  /// No description provided for @removeHighlight.
  ///
  /// In en, this message translates to:
  /// **'Remove highlight'**
  String get removeHighlight;

  /// No description provided for @readingTools.
  ///
  /// In en, this message translates to:
  /// **'Reading tools'**
  String get readingTools;

  /// No description provided for @edgeTurns.
  ///
  /// In en, this message translates to:
  /// **'Tap the edges to turn the page'**
  String get edgeTurns;

  /// No description provided for @volumeTurns.
  ///
  /// In en, this message translates to:
  /// **'Turn pages with the volume buttons'**
  String get volumeTurns;

  /// No description provided for @bookAdded.
  ///
  /// In en, this message translates to:
  /// **'Book added'**
  String get bookAdded;

  /// No description provided for @backTo.
  ///
  /// In en, this message translates to:
  /// **'Back to {chapter}'**
  String backTo(String chapter);

  /// No description provided for @bookAddedTo.
  ///
  /// In en, this message translates to:
  /// **'Added to {category}'**
  String bookAddedTo(String category);

  /// No description provided for @chapterLeft.
  ///
  /// In en, this message translates to:
  /// **'{minutes} min left in chapter'**
  String chapterLeft(int minutes);

  /// No description provided for @searchMany.
  ///
  /// In en, this message translates to:
  /// **'More than {n} places. Type more to narrow it down.'**
  String searchMany(int n);

  /// No description provided for @searchCount.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =0{Nothing found} =1{1 place} other{{n} places}}'**
  String searchCount(int n);

  /// No description provided for @highlightsCount.
  ///
  /// In en, this message translates to:
  /// **'Highlights ({n})'**
  String highlightsCount(int n);

  /// No description provided for @bookStart.
  ///
  /// In en, this message translates to:
  /// **'Start of the book'**
  String get bookStart;

  /// No description provided for @bookRepaired.
  ///
  /// In en, this message translates to:
  /// **'This book was already in your library. Its chapters are now up to date.'**
  String get bookRepaired;

  /// No description provided for @naturalVoice.
  ///
  /// In en, this message translates to:
  /// **'Natural voice {number}'**
  String naturalVoice(int number);

  /// No description provided for @higherVoice.
  ///
  /// In en, this message translates to:
  /// **'Higher voice'**
  String get higherVoice;

  /// No description provided for @lowerVoice.
  ///
  /// In en, this message translates to:
  /// **'Lower voice'**
  String get lowerVoice;

  /// No description provided for @naturalVoices.
  ///
  /// In en, this message translates to:
  /// **'Natural voices'**
  String get naturalVoices;

  /// No description provided for @getVoices.
  ///
  /// In en, this message translates to:
  /// **'Get natural voices'**
  String get getVoices;

  /// No description provided for @getVoicesHint.
  ///
  /// In en, this message translates to:
  /// **'Step 1. Ten lifelike voices for English, Dutch and 29 other languages, free of charge. Your browser downloads one file of 129 MB, so Wi-Fi is best.'**
  String get getVoicesHint;

  /// No description provided for @addVoices.
  ///
  /// In en, this message translates to:
  /// **'Add the downloaded file'**
  String get addVoices;

  /// No description provided for @addVoicesHint.
  ///
  /// In en, this message translates to:
  /// **'Step 2. Choose the file in Downloads. After that, reading aloud works without internet and you can delete the download.'**
  String get addVoicesHint;

  /// No description provided for @checkingVoices.
  ///
  /// In en, this message translates to:
  /// **'Checking and unpacking the voices. This can take a few minutes.'**
  String get checkingVoices;

  /// No description provided for @voicesAdded.
  ///
  /// In en, this message translates to:
  /// **'Natural voices added. Books are now read with them.'**
  String get voicesAdded;

  /// No description provided for @voicesInstalled.
  ///
  /// In en, this message translates to:
  /// **'Installed, {size}. Choose a voice with the speed button while listening.'**
  String voicesInstalled(String size);

  /// No description provided for @voicesUnsupported.
  ///
  /// In en, this message translates to:
  /// **'This is not the right file, or the download was not complete. Choose {file}.'**
  String voicesUnsupported(String file);

  /// No description provided for @removeVoices.
  ///
  /// In en, this message translates to:
  /// **'Remove natural voices'**
  String get removeVoices;

  /// No description provided for @removeVoicesBody.
  ///
  /// In en, this message translates to:
  /// **'Books are then read with the voices of Android. You can add the file again later.'**
  String get removeVoicesBody;

  /// No description provided for @noBrowser.
  ///
  /// In en, this message translates to:
  /// **'No browser found on this phone.'**
  String get noBrowser;

  /// No description provided for @privacyPolicy.
  ///
  /// In en, this message translates to:
  /// **'Privacy policy'**
  String get privacyPolicy;

  /// No description provided for @sourceCode.
  ///
  /// In en, this message translates to:
  /// **'Source code'**
  String get sourceCode;

  /// No description provided for @sourceCodeHint.
  ///
  /// In en, this message translates to:
  /// **'ReadZen is free software under the GPL-3.0 licence.'**
  String get sourceCodeHint;

  /// No description provided for @translate.
  ///
  /// In en, this message translates to:
  /// **'Translate'**
  String get translate;

  /// No description provided for @explain.
  ///
  /// In en, this message translates to:
  /// **'Explain'**
  String get explain;

  /// No description provided for @translateParagraph.
  ///
  /// In en, this message translates to:
  /// **'Translate paragraph'**
  String get translateParagraph;

  /// No description provided for @explainParagraph.
  ///
  /// In en, this message translates to:
  /// **'Explain paragraph'**
  String get explainParagraph;

  /// No description provided for @explainAge.
  ///
  /// In en, this message translates to:
  /// **'As if I am {age}'**
  String explainAge(int age);

  /// No description provided for @explainAgeQuestion.
  ///
  /// In en, this message translates to:
  /// **'Explain the text below as if I am {age} years old. Use short sentences, easy words and an example from daily life. Answer in English.'**
  String explainAgeQuestion(int age);

  /// No description provided for @explainPlain.
  ///
  /// In en, this message translates to:
  /// **'In plain words'**
  String get explainPlain;

  /// No description provided for @explainPlainQuestion.
  ///
  /// In en, this message translates to:
  /// **'Explain the text below in plain words for an adult. Keep it short and explain difficult terms. Answer in English.'**
  String get explainPlainQuestion;

  /// No description provided for @explainHint.
  ///
  /// In en, this message translates to:
  /// **'Choose an app that answers questions, such as an AI app. It receives this text and the question, and may use the internet. Its answer can be wrong.'**
  String get explainHint;

  /// No description provided for @noAppForText.
  ///
  /// In en, this message translates to:
  /// **'No app found on this phone that accepts text.'**
  String get noAppForText;

  /// No description provided for @textTooLong.
  ///
  /// In en, this message translates to:
  /// **'This text is too long. Select a shorter part.'**
  String get textTooLong;

  /// No description provided for @sayWord.
  ///
  /// In en, this message translates to:
  /// **'Say the word'**
  String get sayWord;

  /// No description provided for @noMeaning.
  ///
  /// In en, this message translates to:
  /// **'No meaning found for this word.'**
  String get noMeaning;

  /// No description provided for @noun.
  ///
  /// In en, this message translates to:
  /// **'noun'**
  String get noun;

  /// No description provided for @verb.
  ///
  /// In en, this message translates to:
  /// **'verb'**
  String get verb;

  /// No description provided for @adjective.
  ///
  /// In en, this message translates to:
  /// **'adjective'**
  String get adjective;

  /// No description provided for @adverb.
  ///
  /// In en, this message translates to:
  /// **'adverb'**
  String get adverb;

  /// No description provided for @readingCourse.
  ///
  /// In en, this message translates to:
  /// **'Reading course'**
  String get readingCourse;

  /// No description provided for @courseIntro.
  ///
  /// In en, this message translates to:
  /// **'Read a little faster and still understand it. Eight short lessons, each with an exercise.'**
  String get courseIntro;

  /// No description provided for @speedTest.
  ///
  /// In en, this message translates to:
  /// **'Speed test'**
  String get speedTest;

  /// No description provided for @speedTestHint.
  ///
  /// In en, this message translates to:
  /// **'Read a short text and answer five questions. Takes about three minutes.'**
  String get speedTestHint;

  /// No description provided for @lessonsTitle.
  ///
  /// In en, this message translates to:
  /// **'Lessons'**
  String get lessonsTitle;

  /// No description provided for @lessonOf.
  ///
  /// In en, this message translates to:
  /// **'Lesson {number}'**
  String lessonOf(int number);

  /// No description provided for @lessonFinished.
  ///
  /// In en, this message translates to:
  /// **'Finished'**
  String get lessonFinished;

  /// No description provided for @courseSources.
  ///
  /// In en, this message translates to:
  /// **'About the advice'**
  String get courseSources;

  /// No description provided for @courseSourcesBody.
  ///
  /// In en, this message translates to:
  /// **'The advice follows research on reading: reading speed of adults (Brysbaert, 2019), what speed reading can and cannot do (Rayner and others, 2016), and why looking back helps understanding (Schotter and others, 2014). The texts were written for this course. People and places in them are made up.'**
  String get courseSourcesBody;

  /// No description provided for @exercise.
  ///
  /// In en, this message translates to:
  /// **'Exercise'**
  String get exercise;

  /// No description provided for @startExercise.
  ///
  /// In en, this message translates to:
  /// **'Start the exercise'**
  String get startExercise;

  /// No description provided for @textLength.
  ///
  /// In en, this message translates to:
  /// **'{words} words. The time starts when you tap the button.'**
  String textLength(int words);

  /// No description provided for @startReading.
  ///
  /// In en, this message translates to:
  /// **'Start reading'**
  String get startReading;

  /// No description provided for @finishedReading.
  ///
  /// In en, this message translates to:
  /// **'I have read it'**
  String get finishedReading;

  /// No description provided for @skimDone.
  ///
  /// In en, this message translates to:
  /// **'I have skimmed it'**
  String get skimDone;

  /// No description provided for @goalQuestion.
  ///
  /// In en, this message translates to:
  /// **'Look for the answer to this question:'**
  String get goalQuestion;

  /// No description provided for @previewHint.
  ///
  /// In en, this message translates to:
  /// **'These are the first sentences:'**
  String get previewHint;

  /// No description provided for @recallPrompt.
  ///
  /// In en, this message translates to:
  /// **'What do you remember? Write a few words without looking back. This is not saved.'**
  String get recallPrompt;

  /// No description provided for @recallField.
  ///
  /// In en, this message translates to:
  /// **'What I remember'**
  String get recallField;

  /// No description provided for @toQuestions.
  ///
  /// In en, this message translates to:
  /// **'Go to the questions'**
  String get toQuestions;

  /// No description provided for @questions.
  ///
  /// In en, this message translates to:
  /// **'Questions'**
  String get questions;

  /// No description provided for @checkAnswers.
  ///
  /// In en, this message translates to:
  /// **'Check my answers'**
  String get checkAnswers;

  /// No description provided for @yourResult.
  ///
  /// In en, this message translates to:
  /// **'Your result'**
  String get yourResult;

  /// No description provided for @understanding.
  ///
  /// In en, this message translates to:
  /// **'Understanding'**
  String get understanding;

  /// No description provided for @percent.
  ///
  /// In en, this message translates to:
  /// **'{value}%'**
  String percent(int value);

  /// No description provided for @resultGood.
  ///
  /// In en, this message translates to:
  /// **'You understood the text well. Next time you can try a little faster.'**
  String get resultGood;

  /// No description provided for @resultFair.
  ///
  /// In en, this message translates to:
  /// **'You understood most of it. Stay at this speed for now.'**
  String get resultFair;

  /// No description provided for @resultLow.
  ///
  /// In en, this message translates to:
  /// **'You missed a lot. Read a little slower next time. Understanding comes first.'**
  String get resultLow;

  /// No description provided for @resultTooFast.
  ///
  /// In en, this message translates to:
  /// **'This went too fast to have read the whole text, so the result is not saved.'**
  String get resultTooFast;

  /// No description provided for @skimFound.
  ///
  /// In en, this message translates to:
  /// **'You found the main idea without reading everything. That is what skimming is for.'**
  String get skimFound;

  /// No description provided for @skimMissed.
  ///
  /// In en, this message translates to:
  /// **'That was not the main idea. When a text matters, read it in full.'**
  String get skimMissed;

  /// No description provided for @readBefore.
  ///
  /// In en, this message translates to:
  /// **'You have read this text before, so the result says less.'**
  String get readBefore;

  /// No description provided for @answerWas.
  ///
  /// In en, this message translates to:
  /// **'Answer: {answer}'**
  String answerWas(String answer);

  /// No description provided for @answerRight.
  ///
  /// In en, this message translates to:
  /// **'Correct'**
  String get answerRight;

  /// No description provided for @answerWrong.
  ///
  /// In en, this message translates to:
  /// **'Not correct'**
  String get answerWrong;

  /// No description provided for @nextLesson.
  ///
  /// In en, this message translates to:
  /// **'Next lesson'**
  String get nextLesson;

  /// No description provided for @speedAndUnderstanding.
  ///
  /// In en, this message translates to:
  /// **'Speed and understanding'**
  String get speedAndUnderstanding;

  /// No description provided for @speedCardEmpty.
  ///
  /// In en, this message translates to:
  /// **'Take a speed test to see how fast you read and how much you understand.'**
  String get speedCardEmpty;

  /// No description provided for @speedCardHint.
  ///
  /// In en, this message translates to:
  /// **'A higher speed only counts when understanding stays high. Left is oldest, right is newest.'**
  String get speedCardHint;

  /// No description provided for @testsFilter.
  ///
  /// In en, this message translates to:
  /// **'Tests'**
  String get testsFilter;

  /// No description provided for @booksFilter.
  ///
  /// In en, this message translates to:
  /// **'In your books'**
  String get booksFilter;

  /// No description provided for @booksFilterHint.
  ///
  /// In en, this message translates to:
  /// **'In your books, understanding is your own judgement.'**
  String get booksFilterHint;

  /// No description provided for @paceTraining.
  ///
  /// In en, this message translates to:
  /// **'Pace training'**
  String get paceTraining;

  /// No description provided for @paceTrainingHint.
  ///
  /// In en, this message translates to:
  /// **'The lens moves at a set pace for a few minutes. Afterwards you say how well you understood the text. The next round goes up 5 percent, stays the same or goes down.'**
  String get paceTrainingHint;

  /// No description provided for @paceStart.
  ///
  /// In en, this message translates to:
  /// **'Pace of this round'**
  String get paceStart;

  /// No description provided for @paceSlower.
  ///
  /// In en, this message translates to:
  /// **'Slower'**
  String get paceSlower;

  /// No description provided for @paceFaster.
  ///
  /// In en, this message translates to:
  /// **'Faster'**
  String get paceFaster;

  /// No description provided for @roundLength.
  ///
  /// In en, this message translates to:
  /// **'Length of the round'**
  String get roundLength;

  /// No description provided for @startRound.
  ///
  /// In en, this message translates to:
  /// **'Start the round'**
  String get startRound;

  /// No description provided for @endRound.
  ///
  /// In en, this message translates to:
  /// **'End the round'**
  String get endRound;

  /// No description provided for @paceQuestion.
  ///
  /// In en, this message translates to:
  /// **'Round finished at {wpm} words/min. How well did you understand the text?'**
  String paceQuestion(int wpm);

  /// No description provided for @paceWell.
  ///
  /// In en, this message translates to:
  /// **'Well'**
  String get paceWell;

  /// No description provided for @pacePartly.
  ///
  /// In en, this message translates to:
  /// **'Partly'**
  String get pacePartly;

  /// No description provided for @paceHardly.
  ///
  /// In en, this message translates to:
  /// **'Hardly'**
  String get paceHardly;

  /// No description provided for @skimChapter.
  ///
  /// In en, this message translates to:
  /// **'Skim'**
  String get skimChapter;

  /// No description provided for @skimming.
  ///
  /// In en, this message translates to:
  /// **'Skimming: does not count as reading'**
  String get skimming;

  /// No description provided for @stopSkimming.
  ///
  /// In en, this message translates to:
  /// **'Stop skimming'**
  String get stopSkimming;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'nl'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'nl':
      return AppLocalizationsNl();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
