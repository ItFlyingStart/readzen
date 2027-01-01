import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:readzen/features/dictionary/dictionary.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final dictionary = Dictionary(rootBundle);
  Future<List<String>> words(String w) async => [for (final e in await dictionary.lookUp(w)) '${e.word} ${e.part.name}'];

  test('a word has its sound, kind, meanings and examples', () async {
    final cosmic = (await dictionary.lookUp('cosmic')).single;
    expect((cosmic.word, cosmic.part, cosmic.sound), ('cosmic', PartOfSpeech.adjective, 'ˈkɒz.mɪk'));
    expect(cosmic.meanings.first.text, contains('universe'));
    expect(cosmic.meanings.first.examples, contains('cosmic laws'));
    expect(await words('big bang'), ['big bang noun']);
  });

  test('forms lead to the basic word', () async {
    for (final (form, base) in [
      ('stars', 'star noun'),
      ('stories', 'story noun'),
      ('boxes', 'box noun'),
      ('children', 'child noun'),
      ('went', 'go verb'),
      ('was', 'be verb'),
      ('hoping', 'hope verb'),
      ('stopped', 'stop verb'),
      ('calling', 'call verb'),
      ('agreed', 'agree verb'),
      ('visited', 'visit verb'),
      ('tried', 'try verb'),
      ('happiest', 'happy adjective'),
      ('shorter', 'short adjective'),
      ("teacher's", 'teacher noun'),
    ]) {
      expect(await words(form), contains(base), reason: form);
    }
    expect(await words('hoping'), isNot(contains('hop verb')));
    expect(await words('glass'), isNot(contains('glas noun')));
    expect(await words('qwrtz'), isEmpty);
  });

  test('only a word or a short term is looked up', () {
    expect(Dictionary.wordIn('“Cosmic,”'), 'cosmic');
    expect(Dictionary.wordIn('Big\nBang'), 'big bang');
    expect(Dictionary.wordIn('o’clock'), "o'clock");
    expect(Dictionary.wordIn('…'), isNull);
    expect(Dictionary.wordIn('the tide came in slowly'), isNull);
  });
}
