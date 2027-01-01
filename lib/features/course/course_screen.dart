import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/providers.dart';
import '../../core/theme/app_theme.dart';
import 'course.dart';

/// Lessons and the speed test.
class CourseScreen extends ConsumerWidget {
  const CourseScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l;
    final course = ref.watch(courseProvider(l.localeName)).value;
    final done = {for (final r in ref.watch(speedResultsProvider).value ?? const []) r.lesson};
    return Scaffold(
      appBar: AppBar(title: Text(l.readingCourse)),
      body: course == null
          ? const SizedBox.shrink()
          : SafeArea(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                children: [
                  Text(l.courseIntro),
                  const SizedBox(height: 20),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        spacing: 12,
                        children: [
                          Text(l.speedTest, style: context.type.titleMedium),
                          Text(l.speedTestHint),
                          FilledButton(onPressed: () => context.push('/course/exercise'), child: Text(l.start)),
                        ],
                      ),
                    ),
                  ),
                  SectionTitle(l.lessonsTitle),
                  for (final (i, lesson) in course.lessons.indexed)
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      minTileHeight: 56,
                      leading: done.contains(lesson.id)
                          ? Icon(Icons.check_circle, color: context.colors.primary, semanticLabel: l.lessonFinished)
                          : SizedBox(
                              width: 24,
                              child: Text('${i + 1}', textAlign: TextAlign.center, style: context.type.titleMedium),
                            ),
                      title: Text(lesson.title),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => context.push('/course/lesson/${lesson.id}'),
                    ),
                  SectionTitle(l.courseSources),
                  Text(l.courseSourcesBody, style: context.type.bodySmall),
                ],
              ),
            ),
    );
  }
}

class LessonScreen extends ConsumerWidget {
  const LessonScreen({super.key, required this.id});
  final String id;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = context.l;
    final course = ref.watch(courseProvider(l.localeName)).value;
    final lesson = course?.lesson(id);
    if (course == null || lesson == null) return Scaffold(appBar: AppBar());
    return Scaffold(
      appBar: AppBar(title: Text(l.lessonOf(course.lessons.indexOf(lesson) + 1))),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 16,
            children: [
              Semantics(header: true, child: Headline(lesson.title)),
              for (final p in lesson.body) Text(p),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 8,
                    children: [
                      Text(l.exercise, style: context.type.titleMedium),
                      Text(lesson.task),
                    ],
                  ),
                ),
              ),
              FilledButton(
                onPressed: () async {
                  final next = await context.push<String>('/course/exercise?lesson=$id');
                  if (next != null && context.mounted) context.pushReplacement('/course/lesson/$next');
                },
                child: Text(l.startExercise),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
