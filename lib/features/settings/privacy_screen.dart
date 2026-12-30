import 'package:flutter/services.dart' show rootBundle;
import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_theme.dart';

const sourceUrl = 'https://github.com/ItFlyingStart/readzen';

/// The whole privacy policy, inside the app because that has no internet.
class PrivacyScreen extends StatefulWidget {
  const PrivacyScreen({super.key});
  @override
  State<PrivacyScreen> createState() => _PrivacyScreenState();
}

class _PrivacyScreenState extends State<PrivacyScreen> {
  // The same file is the policy on the web.
  final _policy = rootBundle.loadString('docs/PRIVACY.md');

  @override
  Widget build(BuildContext context) {
    final dutch = Localizations.localeOf(context).languageCode == 'nl';
    return Scaffold(
      appBar: AppBar(title: Text(context.l.privacyPolicy)),
      body: SafeArea(
        child: FutureBuilder(
          future: _policy,
          builder: (context, policy) => ListView(
            padding: const EdgeInsets.all(20),
            children: [
              if (policy.hasData)
                for (final block in policyBlocks(policy.data!, dutch: dutch).skip(1))
                  Padding(padding: const EdgeInsets.only(bottom: 12), child: Text(block)),
            ],
          ),
        ),
      ),
    );
  }
}

/// The paragraphs of one language, without Markdown signs.
List<String> policyBlocks(String policy, {required bool dutch}) => [
  for (final block in policy.replaceAll('\r', '').split('\n---\n')[dutch ? 1 : 0].split(RegExp(r'\n\n|\n(?=- )')))
    if (block.trim().isNotEmpty)
      block
          .trim()
          .replaceAll(RegExp(r'\s+'), ' ')
          .replaceFirst(RegExp('^# '), '')
          .replaceFirst(RegExp('^- '), '• ')
          .replaceAll(RegExp('[*<>]'), ''),
];
