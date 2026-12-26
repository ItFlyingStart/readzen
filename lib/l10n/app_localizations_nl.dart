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
  String get importBook => 'Boek importeren';

  @override
  String get importing => 'Boek importeren…';

  @override
  String get importFailed => 'Importeren mislukt';

  @override
  String get alreadyInLibrary => 'Dit boek staat al in je bibliotheek.';

  @override
  String get errUnsupported =>
      'Dit bestandstype wordt niet ondersteund. Kies een EPUB- of TXT-bestand.';

  @override
  String get errMalformed =>
      'Dit bestand is beschadigd of geen geldige EPUB. Probeer het opnieuw te downloaden.';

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
      'Importeer een EPUB- of TXT-bestand. Boeken blijven op deze telefoon.';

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
  String get finishBook => 'Boek afronden';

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
  String get focusLensHint => 'Licht één regel uit en dimt de rest.';

  @override
  String get clearLines => 'Heldere regels rond de lens';

  @override
  String get dimming => 'Dimmen';

  @override
  String get lensSize => 'Lensgrootte';

  @override
  String get autoSpeed => 'Automatisch tempo';

  @override
  String get lensTint => 'Gekleurde lens';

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
  String get stopAuto => 'Automatische lens stoppen';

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
  String get ambientSound => 'Achtergrondgeluid';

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
    return 'Geen offline stem voor deze taal ($language). Installeer er een via de tekst-naar-spraakinstellingen van Android. ReadZen gebruikt nooit online stemmen.';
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
    String license,
    String hash,
  ) {
    return 'Grootte: $size\nTalen: $languages\nVersie: $version\nLicentie: $license\n\nSHA-256 van het bestand:\n$hash\n\nVergelijk dit met de waarde van de uitgever.';
  }

  @override
  String get unknownLicence => 'niet vermeld, controleer de bron';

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
      'Dagtotalen, reeks, sessies, terugblikken, alertheid en pauzes worden verwijderd. Dit kan niet ongedaan worden gemaakt.';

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
}
