import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/providers.dart';
import '../../core/theme/app_theme.dart';
import 'break_screen.dart';
import 'moving_scene.dart';
import 'retreats.dart';

class ZenScreen extends ConsumerWidget {
  const ZenScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l;
    final prefs = ref.watch(prefsProvider);
    final featured = Retreat.featured;
    return Scaffold(
      appBar: mainAppBar(
        context,
        l.zenBreaks,
        actions: [IconButton(tooltip: l.settings, icon: const Icon(Icons.settings_outlined), onPressed: () => context.push('/settings'))],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 32),
        children: [
          Text(l.zenSubtitle, style: context.type.bodyMedium?.copyWith(color: context.colors.onSurfaceVariant)),
          const SizedBox(height: 20),
          PhotoHero(
            scene: MovingScene(featured, card: true),
            label: '${l.featuredRetreat}. ${retreatName(context, featured.id)}. ${retreatHint(context, featured.id)}',
            onTap: () => context.push('/retreat/${featured.id}'),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              spacing: 12,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 2,
                    children: [
                      Text(l.featuredRetreat, style: context.type.labelMedium?.copyWith(color: Tokens.primary)),
                      Headline(retreatName(context, featured.id), style: context.type.headlineSmall?.copyWith(color: Tokens.text)),
                      Text(retreatHint(context, featured.id), style: context.type.bodySmall?.copyWith(color: Tokens.text)),
                    ],
                  ),
                ),
                const CircleAvatar(
                  radius: 22,
                  backgroundColor: Tokens.primary,
                  child: Icon(Icons.arrow_forward, color: Tokens.onPrimary),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Card(
            clipBehavior: Clip.antiAlias,
            child: ListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              leading: CircleAvatar(
                backgroundColor: context.colors.primaryContainer,
                child: Icon(breakIcon(BreakType.breathing), color: context.colors.primary),
              ),
              title: Text(l.guidedBreathing, style: context.type.titleMedium),
              subtitle: Text(l.guidedBreathingHint),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => context.push('/break/${BreakType.breathing.name}'),
            ),
          ),
          SectionTitle(l.exploreRetreats),
          LayoutBuilder(
            builder: (context, box) {
              final scale = MediaQuery.textScalerOf(context).scale(1);
              final room = box.maxWidth / scale;
              final columns = room > 700 ? 3 : (room > 280 ? 2 : 1);
              final width = (box.maxWidth - 16 * (columns - 1)) / columns;
              return Wrap(
                spacing: 16,
                runSpacing: 20,
                children: [
                  for (final r in Retreat.all)
                    if (r != featured) SizedBox(width: width, child: _RetreatCard(r)),
                ],
              );
            },
          ),
          SectionTitle(l.eyeCare, hint: l.retreatsHint),
          for (final t in BreakType.values)
            if (t != BreakType.breathing)
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Icon(breakIcon(t), color: context.colors.primary),
                title: Text(breakName(context, t)),
                subtitle: Text(breakHint(context, t)),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => context.push('/break/${t.name}'),
              ),
          const Divider(),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(l.breakReminder),
            subtitle: Text(l.breakReminderHint(prefs.breakMinutes)),
            value: prefs.breakReminders,
            onChanged: (v) => ref.read(prefsProvider.notifier).put('breakReminders', v),
          ),
        ],
      ),
    );
  }
}

/// Image first, with the title on the page below it.
class _RetreatCard extends StatelessWidget {
  const _RetreatCard(this.retreat);
  final Retreat retreat;
  @override
  Widget build(BuildContext context) => MergeSemantics(
    child: Semantics(
      button: true,
      child: InkWell(
        borderRadius: BorderRadius.circular(Radii.card),
        onTap: () => context.push('/retreat/${retreat.id}'),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(Radii.card),
              child: AspectRatio(aspectRatio: 4 / 3, child: MovingScene(retreat, card: true)),
            ),
            const SizedBox(height: 8),
            Text(retreatName(context, retreat.id), style: context.type.titleSmall),
            Text(soundName(context, retreat.sound), style: context.type.bodySmall),
          ],
        ),
      ),
    ),
  );
}
