import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router/app_routes.dart';
import '../application/lesson_catalog_cubit.dart';

class LearnPage extends StatelessWidget {
  const LearnPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Learn')),
      body: BlocBuilder<LessonCatalogCubit, List<LessonEntry>>(
        builder: (context, entries) => ListView(
          padding: const EdgeInsets.all(16),
          children: [
            if (entries.isNotEmpty) _NextUpCard(entries: entries),
            for (final (i, entry) in entries.indexed)
              _LessonCard(number: i + 1, entry: entry),
          ],
        ),
      ),
    );
  }
}

/// What to do next: start, continue, or (when all is done) go and play.
class _NextUpCard extends StatelessWidget {
  const _NextUpCard({required this.entries});

  final List<LessonEntry> entries;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final next = LessonCatalogCubit.nextUp(entries);
    final number = next == null ? 0 : entries.indexOf(next) + 1;
    final started = next?.progress.isStarted ?? false;
    return Card.filled(
      color: scheme.primaryContainer,
      margin: const EdgeInsets.fromLTRB(4, 4, 4, 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              next == null
                  ? 'You have finished every lesson. Use what you know in the '
                        'Playground.'
                  : 'Lesson $number: ${next.lesson.title}',
              style: text.titleMedium?.copyWith(
                color: scheme.onPrimaryContainer,
              ),
            ),
            const SizedBox(height: 12),
            FilledButton(
              onPressed: next == null
                  ? () => context.go(AppRoutes.playground)
                  : () => context.push(AppRoutes.lesson(next.lesson.id)),
              child: Text(
                next == null
                    ? 'Open the Playground'
                    : started
                    ? 'Continue'
                    : 'Start',
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LessonCard extends StatelessWidget {
  const _LessonCard({required this.number, required this.entry});

  final int number;
  final LessonEntry entry;

  @override
  Widget build(BuildContext context) {
    final p = entry.progress;
    final sections = entry.lesson.sections.length;
    final status = p.isComplete
        ? 'Completed'
        : p.isStarted
        ? '${p.completedSections.length} of $sections steps done'
        : 'Not started';
    return Card(
      child: ListTile(
        leading: CircleAvatar(
          child: p.isComplete ? const Icon(Icons.check) : Text('$number'),
        ),
        title: Text(entry.lesson.title),
        subtitle: Text('${entry.lesson.summary}\n$status'),
        isThreeLine: true,
        onTap: () => context.push(AppRoutes.lesson(entry.lesson.id)),
      ),
    );
  }
}
