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
            for (final (i, entry) in entries.indexed)
              _LessonCard(number: i + 1, entry: entry),
            const SizedBox(height: 16),
            Text(
              'More lessons (intervals, scales, chords) are on the way.',
              style: Theme.of(context).textTheme.bodySmall,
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
        onTap: () async {
          final catalog = context.read<LessonCatalogCubit>();
          await context.push(AppRoutes.lesson(entry.lesson.id));
          await catalog.refresh();
        },
      ),
    );
  }
}
