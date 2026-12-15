import 'package:curriculum/curriculum.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/router/app_routes.dart';
import '../../../shared/widgets/settings_button.dart';
import '../application/lesson_catalog_cubit.dart';

class LearnPage extends StatelessWidget {
  const LearnPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Learn'),
        actions: const [SettingsButton()],
      ),
      body: BlocBuilder<LessonCatalogCubit, List<LessonEntry>>(
        builder: (context, entries) {
          final numbers = {
            for (final (i, e) in entries.indexed) e.lesson.id: i + 1,
          };
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              if (entries.isNotEmpty) _ContinueCard(entries: entries),
              for (final unit in Curriculum.units) ...[
                _UnitHeader(unit: unit, entries: entries.inUnit(unit)),
                for (final entry in entries.inUnit(unit))
                  _LessonCard(number: numbers[entry.lesson.id]!, entry: entry),
              ],
            ],
          );
        },
      ),
    );
  }
}

Future<void> _open(BuildContext context, LessonEntry entry) async {
  final catalog = context.read<LessonCatalogCubit>();
  await context.push(AppRoutes.lesson(entry.lesson.id));
  await catalog.refresh();
}

/// "Continue: Chords in a key" or "Start: …", or a note that all is done.
class _ContinueCard extends StatelessWidget {
  const _ContinueCard({required this.entries});

  final List<LessonEntry> entries;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final next = entries.next;
    return Card(
      color: scheme.primaryContainer,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: next == null
            ? Text(
                'You have finished all ${entries.length} lessons. Revisit any '
                'lesson below, or explore the Playground.',
                style: text.bodyLarge?.copyWith(
                  color: scheme.onPrimaryContainer,
                ),
              )
            : Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    next.progress.isStarted ? 'Continue' : 'Up next',
                    style: text.labelLarge?.copyWith(
                      color: scheme.onPrimaryContainer,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    next.lesson.title,
                    style: text.titleLarge?.copyWith(
                      color: scheme.onPrimaryContainer,
                    ),
                  ),
                  const SizedBox(height: 12),
                  FilledButton.icon(
                    onPressed: () => _open(context, next),
                    icon: const Icon(Icons.play_arrow),
                    label: Text(
                      next.progress.isStarted
                          ? 'Continue lesson'
                          : 'Start lesson',
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}

class _UnitHeader extends StatelessWidget {
  const _UnitHeader({required this.unit, required this.entries});

  final CurriculumUnit unit;
  final List<LessonEntry> entries;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 20, 4, 8),
      child: Semantics(
        header: true,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(unit.title, style: text.titleLarge),
            Text(
              '${unit.summary} ${entries.completed} of ${entries.length} '
              'done.',
              style: text.bodyMedium,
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
          child: p.isComplete
              ? const Icon(Icons.check, semanticLabel: 'Completed')
              : Text('$number'),
        ),
        title: Text('$number. ${entry.lesson.title}'),
        subtitle: Text('${entry.lesson.summary}\n$status'),
        isThreeLine: true,
        onTap: () => _open(context, entry),
      ),
    );
  }
}
