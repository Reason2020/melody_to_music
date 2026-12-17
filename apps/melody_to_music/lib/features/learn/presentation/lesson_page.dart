import 'dart:async';

import 'package:audio_engine/audio_engine.dart';
import 'package:curriculum/curriculum.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/theme/app_palette.dart';
import '../../../shared/widgets/game_widgets.dart';
import '../application/lesson_player_cubit.dart';
import '../domain/game_stats.dart';
import '../domain/lesson_progress.dart';
import 'blocks/block_views.dart';

/// Plays one lesson: Learn → Experiment → Practice → Apply.
class LessonPage extends StatefulWidget {
  const LessonPage({super.key, this.nextLesson, this.onOpenLesson});

  /// Offered when this lesson is finished; null after the last lesson.
  final Lesson? nextLesson;
  final void Function(Lesson lesson)? onOpenLesson;

  @override
  State<LessonPage> createState() => _LessonPageState();
}

class _LessonPageState extends State<LessonPage> {
  final _scroll = ScrollController();

  @override
  void initState() {
    super.initState();
    unawaited(context.read<AudioEngine>().initialize());
    unawaited(context.read<LessonPlayerCubit>().start());
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<LessonPlayerCubit, LessonPlayerState>(
      listenWhen: (a, b) => a.sectionIndex != b.sectionIndex,
      listener: (_, _) {
        if (_scroll.hasClients) _scroll.jumpTo(0);
      },
      builder: (context, state) {
        return Scaffold(
          appBar: AppBar(
            leading: const CloseButton(),
            title: Text(state.lesson.title),
          ),
          body: state.loading
              ? const Center(child: CircularProgressIndicator())
              : state.finished
              ? _Summary(
                  state: state,
                  nextLesson: widget.nextLesson,
                  onOpenLesson: widget.onOpenLesson,
                )
              : _SectionView(state: state, scroll: _scroll),
          bottomNavigationBar: state.loading || state.finished
              ? null
              : _BottomBar(state: state),
        );
      },
    );
  }
}

class _SectionView extends StatelessWidget {
  const _SectionView({required this.state, required this.scroll});

  final LessonPlayerState state;
  final ScrollController scroll;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<LessonPlayerCubit>();
    final section = state.section;
    return ListView(
      controller: scroll,
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: [
        _Steps(state: state),
        const SizedBox(height: 12),
        if (state.sectionIndex == 0) ...[
          _Objectives(lesson: state.lesson),
          const SizedBox(height: 12),
        ],
        Semantics(
          header: true,
          child: Text(
            section.title,
            style: Theme.of(context).textTheme.headlineSmall,
          ),
        ),
        const SizedBox(height: 12),
        for (final (i, block) in section.blocks.indexed)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: LessonBlockView(
              key: ValueKey('${state.sectionIndex}:$i'),
              block: block,
              done: state.isBlockDone(i),
              onCompleted: () => cubit.completeBlock(i),
              onScore: cubit.recordScore,
            ),
          ),
        if (state.saveError case final error?)
          Text(
            error,
            style: TextStyle(color: Theme.of(context).colorScheme.error),
          ),
      ],
    );
  }
}

class _Steps extends StatelessWidget {
  const _Steps({required this.state});

  final LessonPlayerState state;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<LessonPlayerCubit>();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        LinearProgressIndicator(
          semanticsLabel: 'Lesson steps done',
          value: GameRules.stepsFraction(state.lesson, state.progress),
          minHeight: 14,
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            for (final (i, section) in state.lesson.sections.indexed)
              ChoiceChip(
                label: Text(section.kind.label),
                avatar: state.progress.completedSections.contains(i)
                    ? const Icon(Icons.check_rounded, size: 16)
                    : null,
                selected: i == state.sectionIndex,
                // Unreached steps are shown disabled, not as dead buttons.
                onSelected: state.canGoTo(i)
                    ? (_) => cubit.goToSection(i)
                    : null,
              ),
          ],
        ),
      ],
    );
  }
}

class _Objectives extends StatelessWidget {
  const _Objectives({required this.lesson});

  final Lesson lesson;

  @override
  Widget build(BuildContext context) {
    return Card.filled(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'In this lesson you will',
              style: Theme.of(context).textTheme.titleSmall,
            ),
            const SizedBox(height: 4),
            for (final objective in lesson.objectives) Text('•  $objective'),
          ],
        ),
      ),
    );
  }
}

class _BottomBar extends StatelessWidget {
  const _BottomBar({required this.state});

  final LessonPlayerState state;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<LessonPlayerCubit>();
    final remaining = state.remainingInSection;
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (remaining > 0)
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Text(
                  'Finish $remaining more '
                  '${remaining == 1 ? 'activity' : 'activities'} to continue',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
            // Side by side, or stacked when large text does not fit.
            OverflowBar(
              alignment: state.sectionIndex > 0
                  ? MainAxisAlignment.spaceBetween
                  : MainAxisAlignment.end,
              overflowAlignment: OverflowBarAlignment.end,
              children: [
                if (state.sectionIndex > 0)
                  TextButton(
                    onPressed: () => cubit.goToSection(state.sectionIndex - 1),
                    child: const Text('Back'),
                  ),
                FilledButton(
                  onPressed: state.canContinue ? cubit.next : null,
                  child: Text(
                    state.isLastSection ? 'Finish lesson' : 'Continue',
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _Summary extends StatelessWidget {
  const _Summary({
    required this.state,
    required this.nextLesson,
    required this.onOpenLesson,
  });

  final LessonPlayerState state;
  final Lesson? nextLesson;
  final void Function(Lesson lesson)? onOpenLesson;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final lesson = state.lesson;
    final exercises = lesson.exercises;
    final next = nextLesson;
    final open = onOpenLesson;
    final canOpenNext = next != null && open != null;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _Rewards(lesson: lesson, progress: state.progress),
        const SizedBox(height: 20),
        Text('You can now', style: text.titleSmall),
        for (final objective in lesson.objectives) Text('✓  $objective'),
        if (exercises.isNotEmpty) ...[
          const SizedBox(height: 16),
          Text('Your best scores', style: text.titleSmall),
          for (final line in GameRules.scoreLines(lesson, state.progress))
            Text(line),
        ],
        const SizedBox(height: 16),
        Text('Sources', style: text.titleSmall),
        for (final r in lesson.references)
          Text('${r.title}: ${r.url}', style: text.bodySmall),
        const SizedBox(height: 24),
        if (canOpenNext) ...[
          FilledButton(
            onPressed: () => open(next),
            child: Text(
              'Next lesson: ${next.title}',
              textAlign: TextAlign.center,
            ),
          ),
          const SizedBox(height: 8),
          OutlinedButton(
            onPressed: () => Navigator.of(context).maybePop(),
            child: const Text('Back to lessons'),
          ),
        ] else
          FilledButton(
            onPressed: () => Navigator.of(context).maybePop(),
            child: const Text('Back to lessons'),
          ),
        TextButton(
          onPressed: context.read<LessonPlayerCubit>().reviewFromStart,
          child: const Text('Review this lesson'),
        ),
      ],
    );
  }
}

/// The game payoff at the end of a lesson: stars and XP.
class _Rewards extends StatelessWidget {
  const _Rewards({required this.lesson, required this.progress});

  final Lesson lesson;
  final LessonProgress progress;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final stars = GameRules.lessonStars(lesson, progress);
    final xp = GameRules.lessonXp(lesson, progress);
    const ink = AppPalette.ink;
    return ChunkyPanel.reward(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
      child: Column(
        children: [
          const ExcludeSemantics(
            child: Icon(Icons.emoji_events_rounded, size: 56, color: ink),
          ),
          const SizedBox(height: 4),
          Text(
            'Lesson complete',
            style: text.headlineSmall?.copyWith(color: ink),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          // Ink on the bright panel: filled = earned, outline = not yet.
          ExcludeSemantics(
            // The pill below says the count in words.
            child: StarRow(
              stars: stars,
              size: 44,
              filledColor: ink,
              emptyColor: ink.withValues(alpha: 0.6),
            ),
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(999),
            ),
            child: Text(
              '$stars of 3 stars · $xp XP earned in this lesson',
              style: text.labelLarge?.copyWith(color: ink),
              textAlign: TextAlign.center,
            ),
          ),
          if (stars < 3 && lesson.exercises.isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(
              'Get every answer right first time for 3 stars.',
              style: text.bodyMedium?.copyWith(color: ink),
              textAlign: TextAlign.center,
            ),
          ],
        ],
      ),
    );
  }
}
