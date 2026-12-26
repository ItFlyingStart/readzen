import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/providers.dart';
import '../../core/theme/app_theme.dart';
import 'break_screen.dart';
import 'retreats.dart';

class ZenScreen extends ConsumerWidget {
  const ZenScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l;
    final prefs = ref.watch(prefsProvider);
    return Scaffold(
      appBar: AppBar(title: Text(l.zenBreaks)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        children: [
          Text(l.breaksHint),
          const SizedBox(height: 12),
          Card(
            clipBehavior: Clip.antiAlias,
            child: Column(
              children: [
                for (final t in BreakType.values)
                  ListTile(
                    leading: Icon(breakIcon(t), color: context.colors.primary),
                    title: Text(breakName(context, t)),
                    subtitle: Text(breakHint(context, t)),
                    onTap: () => context.push('/break/${t.name}'),
                  ),
                SwitchListTile(
                  secondary: const Icon(Icons.notifications_none),
                  title: Text(l.breakReminder),
                  subtitle: Text(l.breakReminderHint(prefs.breakMinutes)),
                  value: prefs.breakReminders,
                  onChanged: (v) => ref.read(prefsProvider.notifier).put('breakReminders', v),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          Text(l.retreats, style: context.type.titleLarge),
          Text(l.retreatsHint, style: context.type.bodySmall),
          const SizedBox(height: 12),
          LayoutBuilder(
            builder: (context, box) {
              final scale = MediaQuery.textScalerOf(context).scale(1);
              final columns = box.maxWidth / scale > 700 ? 3 : (box.maxWidth / scale > 300 ? 2 : 1);
              final width = (box.maxWidth - 12 * (columns - 1)) / columns;
              return Wrap(
                spacing: 12,
                runSpacing: 12,
                children: [
                  for (final r in Retreat.all)
                    SizedBox(
                      width: width,
                      child: Card(
                        clipBehavior: Clip.antiAlias,
                        child: InkWell(
                          onTap: () => context.push('/retreat/${r.id}'),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              SizedBox(height: 110, width: double.infinity, child: RetreatScene(r.id)),
                              Padding(padding: const EdgeInsets.all(12), child: Text(retreatName(context, r.id))),
                            ],
                          ),
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}
