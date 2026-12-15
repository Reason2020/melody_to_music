import 'package:curriculum/curriculum.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../shared/widgets/settings_button.dart';
import '../../learn/application/lesson_catalog_cubit.dart';

class ProgressPage extends StatelessWidget {
  const ProgressPage({super.key});

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Progress'),
        actions: const [SettingsButton()],
      ),
      body: BlocBuilder<LessonCatalogCubit, List<LessonEntry>>(
        builder: (context, entries) {
          final steps = entries.fold(0, (n, e) => n + e.lesson.sections.length);
          final stepsDone = entries.fold(
            0,
            (n, e) => n + e.progress.completedSections.length,
          );
          final (right, answered) = entries.firstTryTotals;
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text(
                '${entries.completed} of ${entries.length} '
                'lesson${entries.length == 1 ? '' : 's'} completed',
                style: text.titleMedium,
              ),
              const SizedBox(height: 8),
              LinearProgressIndicator(
                value: steps == 0 ? 0 : stepsDone / steps,
                // The value must be a percentage; the counts go in the label.
                semanticsLabel: '$stepsDone of $steps lesson steps done',
                semanticsValue:
                    '${steps == 0 ? 0 : (100 * stepsDone / steps).round()}',
              ),
              const SizedBox(height: 4),
              Text('$stepsDone of $steps lesson steps done'),
              if (answered > 0)
                Text(
                  'Practice: $right of $answered questions right the first '
                  'time (${(100 * right / answered).round()}%). Every '
                  'mistake is part of learning.',
                ),
              for (final unit in Curriculum.units) ...[
                Padding(
                  padding: const EdgeInsets.fromLTRB(4, 20, 4, 8),
                  child: Semantics(
                    header: true,
                    child: Text(unit.title, style: text.titleLarge),
                  ),
                ),
                for (final entry in entries.inUnit(unit))
                  _LessonProgressCard(entry: entry),
              ],
            ],
          );
        },
      ),
    );
  }
}

class _LessonProgressCard extends StatelessWidget {
  const _LessonProgressCard({required this.entry});

  final LessonEntry entry;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final p = entry.progress;
    final sections = entry.lesson.sections.length;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(entry.lesson.title, style: text.titleSmall),
            const SizedBox(height: 4),
            LinearProgressIndicator(
              value: p.completedSections.length / sections,
              semanticsLabel:
                  '${entry.lesson.title}: ${p.completedSections.length} of '
                  '$sections steps done',
              semanticsValue:
                  '${(100 * p.completedSections.length / sections).round()}',
            ),
            const SizedBox(height: 4),
            Text(
              p.isComplete
                  ? 'Completed'
                  : '${p.completedSections.length} of $sections steps done',
              style: text.bodySmall,
            ),
            for (final s in p.exerciseScores.entries)
              Text(
                '${exerciseTitle(entry.lesson, s.key)}: '
                '${s.value.firstTryCorrect} of ${s.value.total} right first '
                'time',
              ),
          ],
        ),
      ),
    );
  }
}
