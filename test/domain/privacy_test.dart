import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:readzen/features/settings/privacy_screen.dart';

void main() {
  test('the policy is complete in both languages, without Markdown', () {
    final policy = File('docs/PRIVACY.md').readAsStringSync();
    final en = policyBlocks(policy, dutch: false), nl = policyBlocks(policy, dutch: true);
    expect((en.first, nl.first), ('Privacy policy', 'Privacybeleid'));
    expect(en.length, nl.length);
    expect([...en, ...nl].where((b) => b.contains(RegExp('[*<>#]'))), isEmpty);
  });

  test('store texts fit the limits of Google Play', () {
    for (final (name, limit) in [('title', 30), ('short_description', 80), ('full_description', 4000), ('release_notes', 500)]) {
      for (final language in ['en-US', 'nl-NL']) {
        final text = File('store/$language/$name.txt').readAsStringSync().trim();
        expect(text.length, inInclusiveRange(5, limit), reason: '$language $name');
      }
    }
  });
}
