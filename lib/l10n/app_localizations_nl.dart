// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Dutch Flemish (`nl`).
class AppLocalizationsNl extends AppLocalizations {
  AppLocalizationsNl([String locale = 'nl']) : super(locale);

  @override
  String get home => 'Start';

  @override
  String get library => 'Bibliotheek';

  @override
  String get zen => 'Zen';

  @override
  String get progress => 'Voortgang';

  @override
  String get settings => 'Instellingen';

  @override
  String get cancel => 'Annuleren';

  @override
  String get close => 'Sluiten';

  @override
  String get save => 'Opslaan';

  @override
  String get delete => 'Verwijderen';

  @override
  String get deleted => 'Verwijderd';

  @override
  String get skip => 'Overslaan';

  @override
  String get start => 'Starten';

  @override
  String get stop => 'Stoppen';

  @override
  String get pause => 'Pauzeren';

  @override
  String get paused => 'gepauzeerd';

  @override
  String get resume => 'Hervatten';

  @override
  String get play => 'Afspelen';

  @override
  String get off => 'Uit';

  @override
  String get unknown => 'onbekend';

  @override
  String get continueLabel => 'Verder';

  @override
  String get tryAgain => 'Opnieuw proberen';

  @override
  String get goodMorning => 'Goedemorgen';

  @override
  String get goodAfternoon => 'Goedemiddag';

  @override
  String get goodEvening => 'Goedenavond';

  @override
  String get welcome => 'Welkom bij ReadZen';

  @override
  String get pickABook => 'Wat ga je lezen?';

  @override
  String get pickABookHint => 'Je boeken staan klaar in de bibliotheek.';

  @override
  String get continueReading => 'Verder lezen';

  @override
  String get recentBooks => 'Recente boeken';

  @override
  String percentRead(int percent) {
    return '$percent% gelezen';
  }

  @override
  String get dailyGoal => 'Dagdoel';

  @override
  String get editGoal => 'Doel wijzigen';

  @override
  String get goalFromToday =>
      'Het nieuwe doel geldt vanaf vandaag. Eerdere dagen veranderen niet.';

  @override
  String get target => 'Doel';

  @override
  String get invalidTarget => 'Vul een getal boven nul in dat in een dag past.';

  @override
  String get words => 'Woorden';

  @override
  String get minutes => 'Minuten';

  @override
  String wordsOfGoal(String value, String target) {
    return '$value van $target woorden';
  }

  @override
  String minutesOfGoal(String value, String target) {
    return '$value van $target minuten';
  }

  @override
  String streakDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count dagen op rij',
      one: '1 dag op rij',
      zero: 'Nog geen reeks',
    );
    return '$_temp0';
  }

  @override
  String get thisWeekWords => 'Woorden deze week';

  @override
  String get thisWeekMinutes => 'Minuten deze week';

  @override
  String get goalLineHint => 'De stippellijn is het doel van vandaag.';

  @override
  String get activeMinutesWeek => 'Actieve minuten, laatste 7 dagen';

  @override
  String get averagePace => 'Gemiddeld tempo';

  @override
  String wpm(int count) {
    return '$count woorden/min';
  }

  @override
  String get booksFinished => 'Boeken uitgelezen';

  @override
  String get minutesListened => 'Minuten geluisterd';

  @override
  String get practiceRecordings => 'Bewaarde oefenopnamen';

  @override
  String get estimateNote =>
      'Woorden en tempo zijn schattingen op basis van de tekst waar je doorheen ging. Ze zeggen niets over hoe goed je die begreep.';

  @override
  String get alertRating => 'Alert';

  @override
  String get okayRating => 'Gaat wel';

  @override
  String get sleepyRating => 'Slaperig';

  @override
  String get verySleepyRating => 'Erg slaperig';

  @override
  String get morning => 'Ochtend';

  @override
  String get afternoon => 'Middag';

  @override
  String get evening => 'Avond';

  @override
  String get night => 'Nacht';

  @override
  String ratingsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count beoordelingen',
      one: '1 beoordeling',
    );
    return '$_temp0';
  }

  @override
  String get alertnessTitle => 'Hoe alert je je voelde';

  @override
  String get alertnessNotEnough =>
      'Patronen verschijnen na minstens vijf beoordelingen.';

  @override
  String get alertnessNote =>
      'Dit zijn gemiddelden van je eigen beoordelingen. Ze tonen wat samenviel, niet wat de oorzaak was.';

  @override
  String get yourRatings => 'Je beoordelingen';

  @override
  String get editRating => 'Beoordeling wijzigen';

  @override
  String get importing => 'Boek importeren…';

  @override
  String get importFailed => 'Importeren mislukt';

  @override
  String get alreadyInLibrary => 'Dit boek staat al in je bibliotheek.';

  @override
  String get errUnsupported =>
      'Dit bestandstype wordt niet ondersteund. Kies een EPUB-, MOBI-, AZW3-, FB2-, HTML- of TXT-bestand.';

  @override
  String get errMalformed =>
      'Dit bestand is beschadigd of geen geldig e-book. Probeer het opnieuw te downloaden.';

  @override
  String get errDrm =>
      'Dit boek is beveiligd met DRM, dus ReadZen kan het niet openen. Boeken zonder DRM werken wel.';

  @override
  String get errTooLarge => 'Dit bestand is te groot om veilig te importeren.';

  @override
  String get errUnsafe =>
      'Dit bestand bevat onveilige paden en is niet geïmporteerd.';

  @override
  String get errEmpty => 'Er is geen leesbare tekst gevonden in dit bestand.';

  @override
  String get errStorage =>
      'Het bestand kon niet worden gelezen of opgeslagen. Controleer de vrije ruimte op je telefoon.';

  @override
  String get bookDetails => 'Boekgegevens';

  @override
  String get editDetails => 'Gegevens bewerken';

  @override
  String get title => 'Titel';

  @override
  String get author => 'Auteur';

  @override
  String get bookLanguage => 'Taal van het boek';

  @override
  String get otherLanguage => 'Anders of onbekend';

  @override
  String get english => 'Engels';

  @override
  String get dutch => 'Nederlands';

  @override
  String get category => 'Categorie';

  @override
  String get noCategory => 'Geen categorie';

  @override
  String get newCategory => 'Nieuwe categorie';

  @override
  String get deleteBook => 'Boek verwijderen';

  @override
  String deleteBookTitle(String title) {
    return '‘$title’ verwijderen?';
  }

  @override
  String get deleteBookBody =>
      'Het boek, je leesplek, bladwijzers, notities en opnamen worden verwijderd. Je dagtotalen blijven.';

  @override
  String get allBooks => 'Alle boeken';

  @override
  String get searchLibrary => 'Zoek in je bibliotheek';

  @override
  String get noResults => 'Geen boeken gevonden';

  @override
  String get emptyLibrary => 'Je bibliotheek is leeg';

  @override
  String get emptyLibraryHint =>
      'Importeer een EPUB, MOBI of ander e-book. Boeken blijven op deze telefoon.';

  @override
  String bookSemantics(String title, String author, int percent) {
    return '$title, $author, $percent% gelezen';
  }

  @override
  String get bookOptions => 'boekopties';

  @override
  String get bookMissing => 'Dit boek staat niet meer in je bibliotheek.';

  @override
  String chapterN(int number) {
    return 'Hoofdstuk $number';
  }

  @override
  String chapterOf(int number, int total) {
    return 'Hoofdstuk $number van $total';
  }

  @override
  String get nextChapter => 'Volgend hoofdstuk';

  @override
  String get bookFinished => 'Je hebt dit boek uit';

  @override
  String get contents => 'Inhoud';

  @override
  String bookmarksCount(int count) {
    return 'Bladwijzers ($count)';
  }

  @override
  String get bookmarkAdded => 'Bladwijzer toegevoegd';

  @override
  String get addBookmark => 'Bladwijzer toevoegen';

  @override
  String get addNote => 'Notitie toevoegen';

  @override
  String get editNote => 'Notitie bewerken';

  @override
  String get note => 'Notitie';

  @override
  String get noteOptional => 'Notitie (optioneel)';

  @override
  String get appearance => 'Weergave';

  @override
  String get moreOptions => 'Meer opties';

  @override
  String get paragraphOptions => 'Alinea-opties';

  @override
  String get saveFailed =>
      'Je voortgang kon niet worden opgeslagen. Controleer de vrije ruimte op je telefoon.';

  @override
  String get themeMidnight => 'Middernacht';

  @override
  String get themePaper => 'Papier';

  @override
  String get themeBright => 'Helder';

  @override
  String get themeWarm => 'Warm';

  @override
  String get themeContrast => 'Hoog contrast';

  @override
  String get serif => 'Schreef';

  @override
  String get sans => 'Schreefloos';

  @override
  String get fontSize => 'Tekstgrootte';

  @override
  String get lineSpacing => 'Regelafstand';

  @override
  String get margins => 'Marges';

  @override
  String get focusLens => 'Focuslens';

  @override
  String get focusLensHint => 'Een rustige gids die je plek bewaart.';

  @override
  String get dimming => 'Dimmen';

  @override
  String get enlargeLine => 'Regel onderaan vergroot tonen';

  @override
  String get haptics => 'Zachte trilling per regel';

  @override
  String get onlyThisBook => 'Alleen voor dit boek';

  @override
  String get onlyThisBookHint => 'Bewaar aparte instellingen voor dit boek.';

  @override
  String get previousLine => 'Vorige regel';

  @override
  String get nextLine => 'Volgende regel';

  @override
  String lineOf(int line, int total) {
    return 'Regel $line van $total';
  }

  @override
  String get startAuto => 'Lens automatisch bewegen';

  @override
  String get stopAuto => 'Automatische lens pauzeren';

  @override
  String get readingMode => 'Leesmodus';

  @override
  String get alertMode => 'Alert';

  @override
  String get trainingMode => 'Training';

  @override
  String get zenModeHint => 'Rustig lezen zonder vragen.';

  @override
  String get alertModeHint => 'Korte sprints met optionele terugblikvragen.';

  @override
  String get trainingModeHint =>
      'Oefen je tempo en geheugen. Begrip gaat voor snelheid.';

  @override
  String get startSprint => 'Sprint starten';

  @override
  String get sprintHint =>
      'Een sprint is een korte, vrijwillige sessie. Je kunt altijd stoppen.';

  @override
  String get byTime => 'Op tijd';

  @override
  String get byWords => 'Op woorden';

  @override
  String minutesShort(int count) {
    return '$count min';
  }

  @override
  String wordsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count woorden',
      one: '1 woord',
    );
    return '$_temp0';
  }

  @override
  String get checkpointEvery => 'Terugblikvraag elke';

  @override
  String timeRemaining(String time) {
    return 'Nog $time';
  }

  @override
  String sprintWords(int count, int target) {
    return '$count van $target woorden';
  }

  @override
  String get pauseSprint => 'Sprint pauzeren';

  @override
  String get resumeSprint => 'Sprint hervatten';

  @override
  String get endSprint => 'Sprint beëindigen';

  @override
  String sprintDone(String time, int words) {
    return 'Sprint klaar: $time, ongeveer $words woorden.';
  }

  @override
  String get checkpoint => 'Terugblik';

  @override
  String get checkpointReady =>
      'Een goed moment om terug te halen wat je net las.';

  @override
  String get checkpointPrompt =>
      'Wat was de hoofdgedachte? Bedenk het, of schrijf het op.';

  @override
  String get recall => 'Terugblikken';

  @override
  String get understood => 'Begrepen';

  @override
  String get unsure => 'Niet zeker';

  @override
  String get howAlert => 'Hoe alert ben je?';

  @override
  String get alertnessHint =>
      'Alleen je eigen indruk. ReadZen meet je alertheid niet.';

  @override
  String get timeToRest => 'Tijd om te rusten';

  @override
  String get timeToRestHint =>
      'Je bent erg slaperig. Rust helpt meer dan doorlezen. Je leesplek is bewaard.';

  @override
  String get takeItEasy => 'Doe rustig aan';

  @override
  String get takeItEasyHint =>
      'Een korte pauze of kortere sprint is misschien fijner. Stoppen mag ook.';

  @override
  String get shorterSprint => 'Sprint van 3 minuten';

  @override
  String get stopReading => 'Stoppen met lezen';

  @override
  String get keepReading => 'Doorlezen';

  @override
  String get zenBreaks => 'Zen-pauzes';

  @override
  String get breaksHint =>
      'Korte pauzes voor ogen en hoofd. Pauzetijd telt nooit als lezen.';

  @override
  String get takeBreak => 'Neem een pauze';

  @override
  String get eyeRest => 'Ogenrust';

  @override
  String get eyeRestHint =>
      'Kijk 20 seconden weg van het scherm naar iets in de verte.';

  @override
  String get blinkRelax => 'Knipper en ontspan';

  @override
  String get blinkHint => 'Ontspan je ogen en knipper gewoon.';

  @override
  String get eyesClosed => 'Ogen dicht';

  @override
  String get eyesClosedHint =>
      'Sluit je ogen. Het scherm wordt donker en trilt één keer aan het eind.';

  @override
  String get movementBreak => 'Beweegpauze van 2 minuten';

  @override
  String get movementHint =>
      'Sta op, rek je uit of loop wat rond als dat prettig is.';

  @override
  String get breathing => 'Ademhalen';

  @override
  String get breathingHint =>
      'Volg het rustige ritme, of adem gewoon zoals het prettig is.';

  @override
  String get breatheIn => 'Adem in';

  @override
  String get breatheOut => 'Adem uit';

  @override
  String get breakDone => 'Goed uitgerust';

  @override
  String get breakReminder => 'Herinner me aan ogenrust';

  @override
  String breakReminderHint(int minutes) {
    return 'Na $minutes minuten actief lezen';
  }

  @override
  String get breakDue => 'Je leest al een tijdje. Even je ogen rust geven?';

  @override
  String get restEyes => 'Ogen rusten';

  @override
  String get snooze => 'Over 5 minuten';

  @override
  String get retreats => 'Virtuele retraites';

  @override
  String get retreatsHint =>
      'Een rustig beeld op je scherm. Kijk voor je ogen liever weg.';

  @override
  String get retreatGarden => 'Japanse zentuin';

  @override
  String get retreatBeach => 'Tropisch strand';

  @override
  String get retreatLake => 'Bergmeer';

  @override
  String get retreatWaterfall => 'Waterval';

  @override
  String get retreatForest => 'Betoverd bos';

  @override
  String get retreatObservatory => 'Sterrenwacht';

  @override
  String get leaveRetreat => 'Retraite verlaten';

  @override
  String get ambientSound => 'Geluid';

  @override
  String get soundUnavailable => 'Geluid is niet beschikbaar.';

  @override
  String get volume => 'Volume';

  @override
  String get listen => 'Luisteren';

  @override
  String get listenFromHere => 'Vanaf hier luisteren';

  @override
  String get narration => 'Voorlezen';

  @override
  String get preparingVoice => 'Stem voorbereiden…';

  @override
  String offlineVoice(String language) {
    return 'Offline stem · $language';
  }

  @override
  String noOfflineVoice(String language) {
    return 'Geen offline stem voor deze taal ($language). Installeer er een via de tekst-naar-spraakinstellingen van Android, of voeg natuurlijke stemmen toe in de instellingen van ReadZen. ReadZen gebruikt nooit online stemmen.';
  }

  @override
  String get speechFailed => 'De spraakengine reageerde niet.';

  @override
  String get narrationDone => 'Einde van het boek';

  @override
  String get stopNarration => 'Voorlezen stoppen';

  @override
  String get previousSentence => 'Vorige zin';

  @override
  String get nextSentence => 'Volgende zin';

  @override
  String get repeatSentence => 'Zin herhalen';

  @override
  String get voiceAndSpeed => 'Stem en snelheid';

  @override
  String get voice => 'Stem';

  @override
  String get speed => 'Snelheid';

  @override
  String speedValue(String rate) {
    return '$rate×';
  }

  @override
  String get pitch => 'Toonhoogte';

  @override
  String get followSpeech => 'Pagina volgt de stem';

  @override
  String get voiceSettingsAndroid => 'Steminstellingen van Android';

  @override
  String get voiceSettingsHint => 'Offline stemmen installeren of wijzigen.';

  @override
  String get openTtsManually =>
      'Open de Android-instellingen en zoek op ‘tekst-naar-spraak’.';

  @override
  String get practiseAloud => 'Hardop oefenen';

  @override
  String get practiseThisParagraph => 'Deze alinea hardop oefenen';

  @override
  String get hearExample => 'Voorbeeld horen';

  @override
  String get exampleNote =>
      'De stem is een voorbeeld, niet de enige juiste uitspraak.';

  @override
  String get record => 'Opnemen';

  @override
  String get recordAgain => 'Opnieuw opnemen';

  @override
  String get recording => 'Opname loopt…';

  @override
  String get yourRecording => 'Je opname';

  @override
  String get stopRecording => 'Opname stoppen';

  @override
  String get replay => 'Opname afspelen';

  @override
  String get analyze => 'Feedback krijgen';

  @override
  String get analyzing => 'Terugluisteren op deze telefoon…';

  @override
  String get analysisFailed =>
      'Feedback mislukt. Je opname is er nog. Probeer een kortere, of importeer het model opnieuw.';

  @override
  String get micTitle => 'Microfoon gebruiken?';

  @override
  String get micBody =>
      'ReadZen neemt alleen op zolang je de opname-indicator ziet. Audio blijft op deze telefoon en wordt verwijderd als je weggaat, tenzij je die bewaart.';

  @override
  String get agree => 'Akkoord';

  @override
  String get micDenied =>
      'Zonder toegang tot de microfoon kun je niet opnemen. Je kunt dit toestaan in de app-instellingen van Android. Lezen werkt ook zonder.';

  @override
  String get lowStorage => 'Er is niet genoeg vrije ruimte op je telefoon.';

  @override
  String get recordingFailed =>
      'De opname kon niet worden gemaakt of afgespeeld.';

  @override
  String get recordingSaved => 'Bewaard op deze telefoon.';

  @override
  String get notSavedNote =>
      'Niet bewaard. De opname wordt verwijderd als je dit scherm verlaat.';

  @override
  String noModelFor(String language) {
    return 'Feedback vereist een spraakmodel voor deze taal ($language). Je kunt er een importeren in de instellingen.';
  }

  @override
  String languageNotSupported(String language) {
    return 'Feedback werkt alleen voor Engels en Nederlands, niet voor deze taal ($language).';
  }

  @override
  String get readingEstimate =>
      'Schatting van leesnauwkeurigheid en vloeiendheid';

  @override
  String get wordsRecognized => 'Woorden herkend zoals geschreven';

  @override
  String get completion => 'Tekst gelezen';

  @override
  String get paceLabel => 'Tempo';

  @override
  String get pauses => 'Pauzes';

  @override
  String pausesValue(int count, String seconds) {
    return '$count, langste $seconds s';
  }

  @override
  String get repetitions => 'Herhaalde woorden';

  @override
  String get assessmentNote =>
      'Dit vergelijkt wat het spraakmodel hoorde met de tekst. Accent, ruis en modelfouten spelen mee, dus het is geen oordeel over je uitspraak.';

  @override
  String get legendDifferent => 'Anders gehoord';

  @override
  String get legendMissing => 'Niet gehoord';

  @override
  String get legendUncertain => 'Onzeker';

  @override
  String wordHeardAs(String word, String heard) {
    return '‘$word’ klonk als ‘$heard’';
  }

  @override
  String wordNotHeard(String word) {
    return '‘$word’ is niet gehoord';
  }

  @override
  String get limitNoSpeech => 'Er is geen spraak herkend.';

  @override
  String get limitShort =>
      'Dit is erg kort, dus de schatting is onbetrouwbaar.';

  @override
  String get limitNoise =>
      'Er is achtergrondgeluid, dus de schatting is onbetrouwbaar.';

  @override
  String get general => 'Algemeen';

  @override
  String get appLanguage => 'Taal van de app';

  @override
  String get systemDefault => 'Zelfde als telefoon';

  @override
  String get appTheme => 'Thema van de app';

  @override
  String get dark => 'Donker';

  @override
  String get light => 'Licht';

  @override
  String get alertAndTraining => 'Alert en Training';

  @override
  String get keepAlertness => 'Mijn alertheid bewaren';

  @override
  String get keepAlertnessHint => 'Alleen op deze telefoon bewaard.';

  @override
  String get remindAfter => 'Herinner me na';

  @override
  String get keepBreaks => 'Pauzegeschiedenis bewaren';

  @override
  String get keepBreaksHint => 'Alleen op deze telefoon bewaard.';

  @override
  String get keepRecordings => 'Bewaarde opnamen houden';

  @override
  String get untilDeleted => 'Tot ik ze verwijder';

  @override
  String daysCount(int count) {
    return '$count dagen';
  }

  @override
  String savedRecordings(int count) {
    return 'Bewaarde opnamen ($count)';
  }

  @override
  String get deleteAllRecordings => 'Alle opnamen verwijderen';

  @override
  String get cannotUndo => 'Dit kan niet ongedaan worden gemaakt.';

  @override
  String get importModel => 'Spraakmodel importeren';

  @override
  String get importModelHint =>
      'Een Whisper-model voor sherpa-onnx, als .tar.bz2- of .zip-bestand op deze telefoon. Meertalige modellen ondersteunen Engels en Nederlands.';

  @override
  String get checkingModel =>
      'Model uitpakken en controleren. Dit kan een paar minuten duren.';

  @override
  String installModel(String name) {
    return '$name installeren?';
  }

  @override
  String get install => 'Installeren';

  @override
  String modelDetails(
    String size,
    String languages,
    String version,
    String hash,
  ) {
    return 'Grootte: $size\nTalen: $languages\nVersie: $version\n\nSHA-256 van het bestand:\n$hash\n\nVergelijk dit met de waarde van de uitgever.';
  }

  @override
  String get modelUnsupported => 'Kies een .tar.bz2- of .zip-bestand.';

  @override
  String get modelIncomplete =>
      'Dit bestand bevat geen Whisper-encoder, -decoder en tokensbestand.';

  @override
  String get modelDamaged =>
      'Dit bestand is beschadigd en kon niet worden uitgepakt.';

  @override
  String get removeModel => 'Model verwijderen';

  @override
  String removeModelBody(String name) {
    return '$name verwijderen? Je kunt het later opnieuw importeren.';
  }

  @override
  String get privacyAndData => 'Privacy en gegevens';

  @override
  String get privacyText =>
      'Boeken, notities, opnamen en statistieken blijven op deze telefoon. ReadZen heeft geen internettoegang, account of tracking.';

  @override
  String get deleteHistory => 'Leesgeschiedenis verwijderen';

  @override
  String get deleteHistoryHint => 'Boeken, bladwijzers en notities blijven.';

  @override
  String get deleteHistoryBody =>
      'Dagtotalen, reeks, sessies, snelheidstests, terugblikken, alertheid en pauzes worden verwijderd. Dit kan niet ongedaan worden gemaakt.';

  @override
  String get deleteEverything => 'Alles verwijderen';

  @override
  String get deleteEverythingHint =>
      'Zet de app terug naar hoe die was bij installatie.';

  @override
  String get deleteEverythingBody =>
      'Alle boeken, notities, opnamen, spraakmodellen, statistieken en instellingen worden verwijderd. Dit kan niet ongedaan worden gemaakt.';

  @override
  String get about => 'Over';

  @override
  String get wellnessNote =>
      'ReadZen is een leeshulp. Pauzes en alertheidsvragen zijn geen medisch advies, en bij echte vermoeidheid helpt rust.';

  @override
  String get licences => 'Opensourcelicenties';

  @override
  String get importTitle => 'Importeren';

  @override
  String get importOne => 'Eén boek';

  @override
  String get importOneHint =>
      'Kies een EPUB-, MOBI-, AZW3-, FB2-, HTML- of TXT-bestand.';

  @override
  String get importFolder => 'Hele map';

  @override
  String get importFolderHint =>
      'Vindt alle e-books, ook in submappen, en verdeelt ze over categorieën.';

  @override
  String get folderFailed =>
      'Deze map kon niet worden gelezen. Kies een andere map.';

  @override
  String get folderEmpty => 'Er staan geen e-books in deze map.';

  @override
  String get folderHint => 'Vink bestanden uit die geen boek zijn.';

  @override
  String filesFound(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count bestanden gevonden',
      one: '1 bestand gevonden',
    );
    return '$_temp0';
  }

  @override
  String importCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count boeken importeren',
      one: '1 boek importeren',
    );
    return '$_temp0';
  }

  @override
  String importingOf(int number, int total) {
    return 'Boek $number van $total';
  }

  @override
  String get stoppingImport => 'Stopt na dit boek…';

  @override
  String get importDone => 'Importeren klaar';

  @override
  String importedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count nieuwe boeken',
      one: '1 nieuw boek',
      zero: 'Geen nieuwe boeken',
    );
    return '$_temp0';
  }

  @override
  String duplicatesCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count boeken stonden al in je bibliotheek.',
      one: '1 boek stond al in je bibliotheek.',
    );
    return '$_temp0';
  }

  @override
  String failedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count bestanden konden niet worden geïmporteerd',
      one: '1 bestand kon niet worden geïmporteerd',
    );
    return '$_temp0';
  }

  @override
  String get reviewHint =>
      'Tik op een boek voor de leesstrategie, of op het potlood om de categorie te wijzigen.';

  @override
  String get done => 'Klaar';

  @override
  String get useAllStrategies => 'Alle strategieën gebruiken';

  @override
  String get strategiesUsed =>
      'Strategieën ingesteld. Je kunt de leesmodus altijd wijzigen.';

  @override
  String get strategyInUse => 'Strategie in gebruik';

  @override
  String get categories => 'Categorieën';

  @override
  String get noCategories =>
      'Er zijn nog geen categorieën. Ze verschijnen als je boeken importeert.';

  @override
  String booksCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count boeken',
      one: '1 boek',
    );
    return '$_temp0';
  }

  @override
  String get renameCategory => 'Categorie hernoemen';

  @override
  String get renameCategoryHint =>
      'Gebruik de naam van een andere categorie om ze samen te voegen.';

  @override
  String get deleteCategory => 'Categorie verwijderen';

  @override
  String get deleteCategoryBody =>
      'De boeken blijven zonder categorie in je bibliotheek.';

  @override
  String get categoryOther => 'Overig';

  @override
  String get strategy => 'Leesstrategie';

  @override
  String get strategyNone =>
      'Dit boek is te kort om te plannen, of je hebt het bijna uit.';

  @override
  String strategySummary(String mode, int sessions, int minutes, int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days dagen',
      one: '1 dag',
    );
    return '$mode, $sessions × $minutes min per dag, ongeveer $_temp0';
  }

  @override
  String strategySessions(int sessions, int minutes) {
    String _temp0 = intl.Intl.pluralLogic(
      sessions,
      locale: localeName,
      other: '$sessions sessies',
      one: '1 sessie',
    );
    return '$_temp0 van $minutes minuten per dag';
  }

  @override
  String strategyWords(int count) {
    final intl.NumberFormat countNumberFormat =
        intl.NumberFormat.decimalPattern(localeName);
    final String countString = countNumberFormat.format(count);

    return 'Ongeveer $countString woorden per dag';
  }

  @override
  String strategyDays(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'Uit in ongeveer $days dagen',
      one: 'Uit in ongeveer 1 dag',
    );
    return '$_temp0';
  }

  @override
  String get strategyWhyStudy =>
      'Dit lijkt een boek om van te leren. Korte sessies met terugblikvragen helpen je het te onthouden.';

  @override
  String get strategyWhyDemanding =>
      'De zinnen zijn pittig. Korte sessies met terugblikvragen helpen je de tekst vast te houden.';

  @override
  String get strategyWhyLong =>
      'Dit is een lang boek. Korte sprints maken gestage voortgang makkelijker.';

  @override
  String get strategyWhyZen => 'Dit boek past bij rustig lezen zonder vragen.';

  @override
  String get difficultyEasy => 'Makkelijke zinnen';

  @override
  String get difficultyAverage => 'Gemiddelde zinnen';

  @override
  String get difficultyDemanding => 'Pittige zinnen';

  @override
  String get strategyNote =>
      'Een schatting op basis van lengte, zinnen en categorie van het boek, en je eigen tempo zodra dat bekend is. Je dagdoel verandert niet.';

  @override
  String get useStrategy => 'Deze strategie gebruiken';

  @override
  String get notNow => 'Niet nu';

  @override
  String suggestedMinutes(int count) {
    return '$count min, aanbevolen';
  }

  @override
  String get genreScienceFiction => 'Sciencefiction';

  @override
  String get genreFantasy => 'Fantasy';

  @override
  String get genreMystery => 'Mysterie en thrillers';

  @override
  String get genreRomance => 'Romantiek';

  @override
  String get genreChildren => 'Kinder- en jeugdboeken';

  @override
  String get genrePoetry => 'Poëzie';

  @override
  String get genreFiction => 'Fictie';

  @override
  String get genreBiography => 'Biografie';

  @override
  String get genreHistory => 'Geschiedenis';

  @override
  String get genrePhilosophy => 'Filosofie';

  @override
  String get genreReligion => 'Religie';

  @override
  String get genreHealth => 'Gezondheid';

  @override
  String get genreSelfHelp => 'Zelfhulp';

  @override
  String get genreBusiness => 'Business';

  @override
  String get genreTechnology => 'Technologie';

  @override
  String get genreScience => 'Wetenschap';

  @override
  String get genreCooking => 'Koken';

  @override
  String get genreTravel => 'Reizen';

  @override
  String get genreLanguages => 'Taalcursus';

  @override
  String get genreArt => 'Kunst en muziek';

  @override
  String get zenSubtitle => 'Een rustig moment voor je hoofd.';

  @override
  String get featuredRetreat => 'Uitgelichte retraite';

  @override
  String get exploreRetreats => 'Ontdek retraites';

  @override
  String get guidedBreathing => 'Begeleid ademhalen';

  @override
  String get guidedBreathingHint => 'Een rustig ademritme';

  @override
  String get eyeCare => 'Ogen en beweging';

  @override
  String get duration => 'Duur';

  @override
  String get beginRetreat => 'Retraite beginnen';

  @override
  String get endRetreat => 'Retraite beëindigen';

  @override
  String get soundOn => 'Geluid aanzetten';

  @override
  String get soundOff => 'Geluid uitzetten';

  @override
  String get soundStream => 'Stromend water';

  @override
  String get soundWaves => 'Golven van de zee';

  @override
  String get soundWind => 'Zachte wind';

  @override
  String get retreatGardenHint =>
      'Esdoornblad en een stille vijver bij dageraad.';

  @override
  String get retreatBeachHint => 'Trage golven in het laatste zonlicht.';

  @override
  String get retreatLakeHint => 'Mist en stil water bij dageraad.';

  @override
  String get retreatWaterfallHint => 'Koel water, mos en varens.';

  @override
  String get retreatForestHint => 'Zacht zonlicht tussen oude bomen.';

  @override
  String get retreatObservatoryHint => 'Een heldere nacht vol sterren.';

  @override
  String get focus => 'Focus';

  @override
  String get speak => 'Oefenen';

  @override
  String get bookmark => 'Bladwijzer';

  @override
  String get zenMoment => 'Zen-moment';

  @override
  String get sortBy => 'Sorteren op';

  @override
  String get sortRecent => 'Laatst gelezen';

  @override
  String get sortTitle => 'Titel';

  @override
  String get sortAuthor => 'Auteur';

  @override
  String get sortProgress => 'Voortgang';

  @override
  String get showList => 'Als lijst tonen';

  @override
  String get showGrid => 'Als omslagen tonen';

  @override
  String get statusNew => 'Niet begonnen';

  @override
  String get statusFinished => 'Uitgelezen';

  @override
  String get measured => 'Gemeten';

  @override
  String get estimated => 'Geschat';

  @override
  String get wordsWeek => 'Woorden, laatste 7 dagen';

  @override
  String get recallUnderstood => 'Terugblikvragen begrepen';

  @override
  String countOf(int count, int total) {
    return '$count van $total';
  }

  @override
  String get practiceTrend => 'Woorden herkend, laatste oefeningen';

  @override
  String get sceneMotion => 'Bewegende taferelen';

  @override
  String get sceneMotionHint =>
      'Zachte beweging in water, mist en licht. Uit spaart de batterij.';

  @override
  String get showLens => 'Lens tonen';

  @override
  String get focusLine => 'Regel';

  @override
  String get focusWindow => 'Venster';

  @override
  String get focusRuler => 'Liniaal';

  @override
  String get focusRulerHint => 'Alleen een lijn';

  @override
  String lineCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count regels',
      one: '1 regel',
    );
    return '$_temp0';
  }

  @override
  String get windowSize => 'Venstergrootte';

  @override
  String dimLimited(int percent) {
    return 'Met deze kleuren beperkt tot $percent%, zodat alle tekst leesbaar blijft.';
  }

  @override
  String get readingPace => 'Leestempo';

  @override
  String get autoMove => 'Automatisch verder';

  @override
  String get autoMoveHint =>
      'Beweegt de lens in je leestempo. Start en pauzeer onder de pagina.';

  @override
  String get pauseOnTouch => 'Pauzeren bij aanraken';

  @override
  String get sentencePause => 'Korte pauze na zinnen';

  @override
  String get askNextChapter => 'Vragen om verder te gaan na een hoofdstuk';

  @override
  String get askNextChapterHint => 'Anders stopt de lens gewoon.';

  @override
  String get focusPerBook =>
      'De lensinstellingen gelden voor dit boek. Kleuren volgen de weergave van de lezer.';

  @override
  String get resetLens => 'Lens voor dit boek herstellen';

  @override
  String get readingSession => 'Leessessie';

  @override
  String sessionTime(String time) {
    return '$time actief';
  }

  @override
  String get showControls => 'Leesknoppen tonen';

  @override
  String get hideControls => 'Leesknoppen verbergen';

  @override
  String get chapterDone => 'Einde van dit hoofdstuk. Verder met het volgende?';

  @override
  String get stayHere => 'Hier blijven';

  @override
  String get readWithLens => 'Lezen met de lens';

  @override
  String get searchBook => 'Zoeken in dit boek';

  @override
  String get clear => 'Wissen';

  @override
  String get highlight => 'Markeren';

  @override
  String get lookUp => 'Opzoeken';

  @override
  String get copy => 'Kopiëren';

  @override
  String get more => 'Meer';

  @override
  String get copied => 'Gekopieerd';

  @override
  String get noDictionary =>
      'Geen woordenboek- of vertaalapp gevonden op deze telefoon. Installeer er een om woorden op te zoeken.';

  @override
  String get removeHighlight => 'Markering verwijderen';

  @override
  String get readingTools => 'Leeshulp';

  @override
  String get edgeTurns => 'Tik op de rand om te bladeren';

  @override
  String get volumeTurns => 'Bladeren met de volumeknoppen';

  @override
  String get bookAdded => 'Boek toegevoegd';

  @override
  String backTo(String chapter) {
    return 'Terug naar $chapter';
  }

  @override
  String bookAddedTo(String category) {
    return 'Toegevoegd aan $category';
  }

  @override
  String chapterLeft(int minutes) {
    return 'nog $minutes min in hoofdstuk';
  }

  @override
  String searchMany(int n) {
    return 'Meer dan $n plaatsen. Typ meer om te verfijnen.';
  }

  @override
  String searchCount(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n plaatsen',
      one: '1 plaats',
      zero: 'Niets gevonden',
    );
    return '$_temp0';
  }

  @override
  String highlightsCount(int n) {
    return 'Markeringen ($n)';
  }

  @override
  String get bookStart => 'Begin van het boek';

  @override
  String get bookRepaired =>
      'Dit boek stond al in je bibliotheek. De hoofdstukken zijn nu bijgewerkt.';

  @override
  String naturalVoice(int number) {
    return 'Natuurlijke stem $number';
  }

  @override
  String get higherVoice => 'Hogere stem';

  @override
  String get lowerVoice => 'Lagere stem';

  @override
  String get naturalVoices => 'Natuurlijke stemmen';

  @override
  String get getVoices => 'Natuurlijke stemmen ophalen';

  @override
  String get getVoicesHint =>
      'Stap 1. Tien levensechte stemmen voor Nederlands, Engels en 29 andere talen, gratis. Je browser downloadt één bestand van 129 MB, dus liefst via wifi.';

  @override
  String get addVoices => 'Gedownload bestand toevoegen';

  @override
  String get addVoicesHint =>
      'Stap 2. Kies het bestand in Downloads. Daarna werkt voorlezen zonder internet en mag je de download verwijderen.';

  @override
  String get checkingVoices =>
      'De stemmen worden gecontroleerd en uitgepakt. Dit kan een paar minuten duren.';

  @override
  String get voicesAdded =>
      'Natuurlijke stemmen toegevoegd. Boeken worden er nu mee voorgelezen.';

  @override
  String voicesInstalled(String size) {
    return 'Geïnstalleerd, $size. Kies een stem via de snelheidsknop tijdens het luisteren.';
  }

  @override
  String voicesUnsupported(String file) {
    return 'Dit is niet het juiste bestand, of de download was niet compleet. Kies $file.';
  }

  @override
  String get removeVoices => 'Natuurlijke stemmen verwijderen';

  @override
  String get removeVoicesBody =>
      'Boeken worden dan voorgelezen met de stemmen van Android. Je kunt het bestand later weer toevoegen.';

  @override
  String get noBrowser => 'Geen browser gevonden op deze telefoon.';

  @override
  String get privacyPolicy => 'Privacybeleid';

  @override
  String get sourceCode => 'Broncode';

  @override
  String get sourceCodeHint =>
      'ReadZen is vrije software onder de GPL-3.0-licentie.';

  @override
  String get translate => 'Vertalen';

  @override
  String get explain => 'Uitleggen';

  @override
  String get translateParagraph => 'Alinea vertalen';

  @override
  String get explainParagraph => 'Alinea uitleggen';

  @override
  String explainAge(int age) {
    return 'Alsof ik $age ben';
  }

  @override
  String explainAgeQuestion(int age) {
    return 'Leg de tekst hieronder uit alsof ik $age jaar ben. Gebruik korte zinnen, makkelijke woorden en een voorbeeld uit het dagelijks leven. Antwoord in het Nederlands.';
  }

  @override
  String get explainPlain => 'In gewone taal';

  @override
  String get explainPlainQuestion =>
      'Leg de tekst hieronder in gewone taal uit voor een volwassene. Houd het kort en leg moeilijke woorden uit. Antwoord in het Nederlands.';

  @override
  String get explainHint =>
      'Kies een app die vragen beantwoordt, zoals een AI-app. Die krijgt deze tekst en de vraag, en kan internet gebruiken. Het antwoord kan fout zijn.';

  @override
  String get noAppForText =>
      'Geen app gevonden op deze telefoon die tekst aanneemt.';

  @override
  String get textTooLong => 'Deze tekst is te lang. Selecteer een korter stuk.';

  @override
  String get sayWord => 'Woord uitspreken';

  @override
  String get noMeaning => 'Geen betekenis gevonden voor dit woord.';

  @override
  String get noun => 'zelfstandig naamwoord';

  @override
  String get verb => 'werkwoord';

  @override
  String get adjective => 'bijvoeglijk naamwoord';

  @override
  String get adverb => 'bijwoord';

  @override
  String get readingCourse => 'Leescursus';

  @override
  String get courseIntro =>
      'Lees wat sneller en begrijp het nog steeds. Acht korte lessen, elk met een oefening.';

  @override
  String get speedTest => 'Snelheidstest';

  @override
  String get speedTestHint =>
      'Lees een korte tekst en beantwoord vijf vragen. Duurt ongeveer drie minuten.';

  @override
  String get lessonsTitle => 'Lessen';

  @override
  String lessonOf(int number) {
    return 'Les $number';
  }

  @override
  String get lessonFinished => 'Afgerond';

  @override
  String get courseSources => 'Over de adviezen';

  @override
  String get courseSourcesBody =>
      'De adviezen volgen onderzoek naar lezen: de leessnelheid van volwassenen (Brysbaert, 2019), wat snellezen wel en niet kan (Rayner en anderen, 2016) en waarom terugkijken helpt om te begrijpen (Schotter en anderen, 2014). De teksten zijn voor deze cursus geschreven. De mensen en plaatsen erin zijn verzonnen.';

  @override
  String get exercise => 'Oefening';

  @override
  String get startExercise => 'Start de oefening';

  @override
  String textLength(int words) {
    return '$words woorden. De tijd begint als je op de knop tikt.';
  }

  @override
  String get startReading => 'Begin met lezen';

  @override
  String get finishedReading => 'Ik heb het gelezen';

  @override
  String get skimDone => 'Ik heb het gescand';

  @override
  String get goalQuestion => 'Zoek het antwoord op deze vraag:';

  @override
  String get previewHint => 'Dit zijn de eerste zinnen:';

  @override
  String get recallPrompt =>
      'Wat weet je nog? Schrijf een paar woorden op zonder terug te kijken. Dit wordt niet bewaard.';

  @override
  String get recallField => 'Wat ik nog weet';

  @override
  String get toQuestions => 'Naar de vragen';

  @override
  String get questions => 'Vragen';

  @override
  String get checkAnswers => 'Controleer mijn antwoorden';

  @override
  String get yourResult => 'Je resultaat';

  @override
  String get understanding => 'Begrip';

  @override
  String percent(int value) {
    return '$value%';
  }

  @override
  String get resultGood =>
      'Je begreep de tekst goed. De volgende keer kun je iets sneller proberen.';

  @override
  String get resultFair =>
      'Je begreep het meeste. Blijf voorlopig op deze snelheid.';

  @override
  String get resultLow =>
      'Je hebt veel gemist. Lees de volgende keer iets langzamer. Begrip gaat voor.';

  @override
  String get resultTooFast =>
      'Dit ging te snel om de hele tekst gelezen te hebben, dus het resultaat wordt niet bewaard.';

  @override
  String get skimFound =>
      'Je vond de hoofdgedachte zonder alles te lezen. Daar is scannen voor bedoeld.';

  @override
  String get skimMissed =>
      'Dat was niet de hoofdgedachte. Lees een tekst die ertoe doet helemaal.';

  @override
  String get readBefore =>
      'Je hebt deze tekst eerder gelezen, dus het resultaat zegt minder.';

  @override
  String answerWas(String answer) {
    return 'Antwoord: $answer';
  }

  @override
  String get answerRight => 'Goed';

  @override
  String get answerWrong => 'Niet goed';

  @override
  String get nextLesson => 'Volgende les';

  @override
  String get speedAndUnderstanding => 'Snelheid en begrip';

  @override
  String get speedCardEmpty =>
      'Doe een snelheidstest en zie hoe snel je leest en hoeveel je begrijpt.';

  @override
  String get speedCardHint =>
      'Een hogere snelheid telt alleen als je begrip hoog blijft. Links is het oudst, rechts het nieuwst.';

  @override
  String get testsFilter => 'Tests';

  @override
  String get booksFilter => 'In je boeken';

  @override
  String get booksFilterHint => 'In je boeken is begrip je eigen oordeel.';

  @override
  String get paceTraining => 'Tempotraining';

  @override
  String get paceTrainingHint =>
      'De lens beweegt een paar minuten op een vast tempo. Daarna zeg je hoe goed je de tekst begreep. De volgende ronde gaat 5 procent omhoog, blijft gelijk of gaat omlaag.';

  @override
  String get paceStart => 'Tempo van deze ronde';

  @override
  String get paceSlower => 'Langzamer';

  @override
  String get paceFaster => 'Sneller';

  @override
  String get roundLength => 'Lengte van de ronde';

  @override
  String get startRound => 'Start de ronde';

  @override
  String get endRound => 'Beëindig de ronde';

  @override
  String paceQuestion(int wpm) {
    return 'Ronde klaar op $wpm woorden/min. Hoe goed begreep je de tekst?';
  }

  @override
  String get paceWell => 'Goed';

  @override
  String get pacePartly => 'Deels';

  @override
  String get paceHardly => 'Nauwelijks';

  @override
  String get skimChapter => 'Scannen';

  @override
  String get skimming => 'Scannen: telt niet als lezen';

  @override
  String get stopSkimming => 'Stop met scannen';
}
