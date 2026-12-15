import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../learn/application/lesson_catalog_cubit.dart';

class ProgressPage extends StatelessWidget {
  const ProgressPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Progress')),
      body: BlocBuilder<LessonCatalogCubit, List<LessonEntry>>(
        builder: (context, entries) {
          final done = entries.where((e) => e.progress.isComplete).length;
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text(
                '$done of ${entries.length} '
                'lesson${entries.length == 1 ? '' : 's'} completed',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 12),
              for (final entry in entries)
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          entry.lesson.title,
                          style: Theme.of(context).textTheme.titleSmall,
                        ),
                        const SizedBox(height: 4),
                        LinearProgressIndicator(
                          semanticsLabel: 'Steps done',
                          value:
                              entry.progress.completedSections.length /
                              entry.lesson.sections.length,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          entry.progress.isComplete
                              ? 'Completed'
                              : '${entry.progress.completedSections.length} of '
                                    '${entry.lesson.sections.length} steps '
                                    'done',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                        for (final e in entry.lesson.exercises)
                          if (entry.progress.exerciseScores[e.id] case final s?)
                            Text(
                              '${e.title}: ${s.firstTryCorrect} of ${s.total} '
                              'right first time',
                            ),
                      ],
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}
