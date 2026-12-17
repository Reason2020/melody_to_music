import 'dart:async';

import 'package:audio_engine/audio_engine.dart';
import 'package:curriculum/curriculum.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:music_theory/music_theory.dart';

import '../../../../shared/music_ui/lesson_keyboard.dart';
import '../../../../shared/music_ui/piano_keyboard/piano_keyboard.dart';
import '../../application/composition_cubit.dart';
import '../../application/exercise_cubit.dart';
import '../../application/keyboard_task_cubit.dart';
import '../../application/listen_cubit.dart';
import '../../application/quiz_cubit.dart';
import '../../domain/lesson_progress.dart';
import 'chord_block_views.dart';
import 'circle_of_fifths_view.dart';
import 'interval_block_views.dart';
import 'progression_block_views.dart';
import 'rhythm_block_views.dart';
import 'scale_block_views.dart';

/// Builds the view for any lesson block.
///
/// [onCompleted] is called once when a block that requires completion is
/// done; [onScore] when an exercise finishes.
class LessonBlockView extends StatelessWidget {
  const LessonBlockView({
    super.key,
    required this.block,
    required this.done,
    required this.onCompleted,
    required this.onScore,
  });

  final LessonBlock block;
  final bool done;
  final VoidCallback onCompleted;
  final void Function(String exerciseId, ExerciseScore score) onScore;

  @override
  Widget build(BuildContext context) {
    return switch (block) {
      final TextBlock b => _TextView(b),
      final KeyboardDemoBlock b => _DemoView(b),
      final ListenBlock b => _ListenView(b),
      final KeyboardTaskBlock b => _TaskView(b, onCompleted),
      final ExerciseBlock b => _ExerciseView(b, onCompleted, onScore),
      final QuizBlock b => _QuizView(b, onCompleted),
      final CompositionBlock b => _CompositionView(b, onCompleted),
      final IntervalDemoBlock b => IntervalDemoView(b),
      final IntervalTableBlock b => IntervalTableView(b),
      final ScaleDemoBlock b => ScaleDemoView(b),
      final ChordDemoBlock b => ChordDemoView(b),
      final DiatonicChordsBlock b => DiatonicChordsView(b),
      final ProgressionDemoBlock b => ProgressionDemoView(b),
      final CircleOfFifthsBlock b => CircleOfFifthsView(b),
      final RhythmDemoBlock b => RhythmDemoView(b),
    };
  }
}

/// A card around interactive blocks, so they stand apart from text.
class _ActivityCard extends StatelessWidget {
  const _ActivityCard({required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Card.outlined(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: Theme.of(context).textTheme.titleSmall),
            const SizedBox(height: 8),
            child,
          ],
        ),
      ),
    );
  }
}

/// Coloured message for feedback and success.
class FeedbackMessage extends StatelessWidget {
  const FeedbackMessage({
    super.key,
    required this.text,
    required this.positive,
  });

  final String text;
  final bool positive;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    // A live region: screen readers announce feedback when it appears.
    return Semantics(
      liveRegion: true,
      child: Container(
        width: double.infinity,
        margin: const EdgeInsets.only(top: 8),
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: positive ? scheme.primaryContainer : scheme.secondaryContainer,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              positive ? Icons.check_circle_outline : Icons.lightbulb_outline,
              size: 20,
              color: positive
                  ? scheme.onPrimaryContainer
                  : scheme.onSecondaryContainer,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                text,
                style: TextStyle(
                  color: positive
                      ? scheme.onPrimaryContainer
                      : scheme.onSecondaryContainer,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TextView extends StatelessWidget {
  const _TextView(this.block);

  final TextBlock block;

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.bodyLarge;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final paragraph in block.text.split('\n\n'))
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Text(paragraph, style: style),
          ),
      ],
    );
  }
}

class _DemoView extends StatelessWidget {
  const _DemoView(this.block);

  final KeyboardDemoBlock block;

  @override
  Widget build(BuildContext context) {
    final mark = KeyHighlight(
      color: Theme.of(context).colorScheme.tertiaryContainer,
    );
    return _ActivityCard(
      title: 'Try it',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(block.caption),
          const SizedBox(height: 8),
          LessonKeyboard(
            firstMidi: block.firstMidi,
            lastMidi: block.lastMidi,
            showLabels: block.showLabels,
            highlights: {for (final m in block.highlighted) m: mark},
          ),
        ],
      ),
    );
  }
}

class _ListenView extends StatelessWidget {
  const _ListenView(this.block);

  final ListenBlock block;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) => ListenCubit(
        block.notes,
        block.noteLength,
        context.read<AudioEngine>(),
      ),
      child: BlocBuilder<ListenCubit, int?>(
        builder: (context, playing) {
          final cubit = context.read<ListenCubit>();
          final scheme = Theme.of(context).colorScheme;
          return _ActivityCard(
            title: 'Listen',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(child: Text(block.caption)),
                    FilledButton.tonalIcon(
                      onPressed: playing == null ? cubit.play : cubit.stop,
                      icon: Icon(
                        playing == null ? Icons.play_arrow : Icons.stop,
                      ),
                      label: Text(playing == null ? 'Play' : 'Stop'),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                LessonKeyboard(
                  firstMidi: block.firstMidi,
                  lastMidi: block.lastMidi,
                  highlights: {
                    if (playing != null)
                      block.notes[playing]: KeyHighlight(
                        color: scheme.primaryContainer,
                      ),
                  },
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _TaskView extends StatelessWidget {
  const _TaskView(this.block, this.onCompleted);

  final KeyboardTaskBlock block;
  final VoidCallback onCompleted;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => KeyboardTaskCubit(block.targets),
      child: BlocConsumer<KeyboardTaskCubit, Set<int>>(
        listenWhen: (before, after) =>
            !before.containsAll(block.targets) &&
            after.containsAll(block.targets),
        listener: (_, _) => onCompleted(),
        builder: (context, found) {
          final cubit = context.read<KeyboardTaskCubit>();
          final mark = KeyHighlight(
            color: Theme.of(context).colorScheme.primaryContainer,
            badge: '✓',
          );
          return _ActivityCard(
            title: 'Your turn',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(block.instruction),
                const SizedBox(height: 4),
                Text(
                  'Found ${found.length} of ${block.targets.length}',
                  style: Theme.of(context).textTheme.labelLarge,
                ),
                const SizedBox(height: 8),
                LessonKeyboard(
                  firstMidi: block.firstMidi,
                  lastMidi: block.lastMidi,
                  showLabels: block.showLabels,
                  highlights: {for (final m in found) m: mark},
                  onPlayed: cubit.played,
                ),
                if (cubit.done)
                  FeedbackMessage(text: block.successMessage, positive: true),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _ExerciseView extends StatefulWidget {
  const _ExerciseView(this.block, this.onCompleted, this.onScore);

  final ExerciseBlock block;
  final VoidCallback onCompleted;
  final void Function(String exerciseId, ExerciseScore score) onScore;

  @override
  State<_ExerciseView> createState() => _ExerciseViewState();
}

class _ExerciseViewState extends State<_ExerciseView> {
  late final ExerciseCubit _cubit = ExerciseCubit(
    widget.block.generator,
    context.read<AudioEngine>(),
  );

  @override
  void dispose() {
    unawaited(_cubit.close());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final block = widget.block;
    return BlocProvider.value(
      value: _cubit,
      child: BlocConsumer<ExerciseCubit, ExerciseState>(
        listenWhen: (before, after) => !before.done && after.done,
        listener: (_, state) {
          widget.onScore(block.id, state.score);
          widget.onCompleted();
        },
        builder: (context, state) {
          final cubit = _cubit;
          final scheme = Theme.of(context).colorScheme;
          final text = Theme.of(context).textTheme;
          if (state.done) {
            return _ActivityCard(
              title: block.title,
              child: FeedbackMessage(
                positive: true,
                text:
                    'Done: ${state.firstTryCorrect} of ${state.questions.length} '
                    'right first time. Every mistake was a chance to learn.',
              ),
            );
          }
          final question = state.current!;
          final g = block.generator;
          final hasStarted = state.index > 0 || state.feedback != null;
          return _ActivityCard(
            title:
                '${block.title} · ${state.index + 1} of '
                '${state.questions.length}',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(question.prompt, style: text.titleMedium),
                    ),
                    if (question.hasSound)
                      IconButton.filledTonal(
                        tooltip: hasStarted ? 'Play again' : 'Play',
                        onPressed: cubit.playCurrent,
                        icon: const Icon(Icons.volume_up),
                      ),
                  ],
                ),
                const SizedBox(height: 8),
                if (question.showKeyboard)
                  LessonKeyboard(
                    firstMidi: g.firstMidi,
                    lastMidi: g.lastMidi,
                    showLabels: false,
                    highlights: {
                      for (final m in question.markedKeys)
                        m: KeyHighlight(
                          color: scheme.tertiaryContainer,
                          badge: question is NameKeyQuestion ? '?' : null,
                        ),
                      for (final m in state.selectedKeys)
                        m: KeyHighlight(
                          color: scheme.primaryContainer,
                          badge: '✓',
                        ),
                    },
                    onPlayed: switch (question) {
                      KeyQuestion() => cubit.answerKey,
                      KeysQuestion() => cubit.toggleKey,
                      _ => null,
                    },
                  ),
                if (question is KeysQuestion) ...[
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        state.selectedKeys.isEmpty
                            ? 'Selected: (tap keys)'
                            : 'Selected: ${[for (final m in state.selectedKeys.toList()..sort()) keyName(m)].join('  ')}',
                      ),
                      TextButton.icon(
                        onPressed:
                            state.selectedKeys.isEmpty ||
                                state.answeredCorrectly
                            ? null
                            : cubit.clearKeys,
                        icon: const Icon(Icons.clear),
                        label: const Text('Clear'),
                      ),
                      OutlinedButton(
                        onPressed:
                            state.selectedKeys.isEmpty ||
                                state.answeredCorrectly
                            ? null
                            : cubit.checkKeys,
                        child: const Text('Check'),
                      ),
                    ],
                  ),
                ],
                if (question is RhythmBuildQuestion) ...[
                  const SizedBox(height: 8),
                  RhythmBuildControls(
                    question: question,
                    state: state,
                    cubit: cubit,
                  ),
                ],
                if (question is ChoiceQuestion) ...[
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      for (final (i, option) in question.options.indexed)
                        OutlinedButton(
                          onPressed:
                              state.answeredCorrectly ||
                                  state.wrongChoices.contains(i)
                              ? null
                              : () => cubit.choose(i),
                          child: Text(option),
                        ),
                    ],
                  ),
                ],
                if (state.feedback case final f?)
                  FeedbackMessage(text: f.message, positive: f.correct),
                if (state.answeredCorrectly)
                  Align(
                    alignment: Alignment.centerRight,
                    child: Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: FilledButton(
                        onPressed: cubit.next,
                        child: const Text('Next'),
                      ),
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _QuizView extends StatelessWidget {
  const _QuizView(this.block, this.onCompleted);

  final QuizBlock block;
  final VoidCallback onCompleted;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => QuizCubit(block.questions),
      child: BlocConsumer<QuizCubit, QuizState>(
        listenWhen: (before, after) => !before.done && after.done,
        listener: (_, _) => onCompleted(),
        builder: (context, state) {
          final cubit = context.read<QuizCubit>();
          if (state.done) {
            return _ActivityCard(
              title: block.title,
              child: const FeedbackMessage(
                positive: true,
                text: 'All questions answered.',
              ),
            );
          }
          final q = state.current!;
          return _ActivityCard(
            title:
                '${block.title} · ${state.index + 1} of '
                '${state.questions.length}',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(q.prompt, style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 8),
                for (final (i, option) in q.options.indexed)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: SizedBox(
                      width: double.infinity,
                      child: OutlinedButton(
                        onPressed:
                            state.answeredCorrectly ||
                                state.wrongChoices.contains(i)
                            ? null
                            : () => cubit.choose(i),
                        style: OutlinedButton.styleFrom(
                          alignment: Alignment.centerLeft,
                        ),
                        child: Row(
                          children: [
                            Expanded(child: Text(option)),
                            if (state.wrongChoices.contains(i))
                              const Icon(Icons.close, size: 18),
                            if (state.answeredCorrectly && q.isCorrect(i))
                              const Icon(Icons.check, size: 18),
                          ],
                        ),
                      ),
                    ),
                  ),
                if (state.answeredCorrectly)
                  FeedbackMessage(text: q.explanation, positive: true)
                else if (state.chosen != null)
                  const FeedbackMessage(
                    text: 'Not quite. Have another look and try again.',
                    positive: false,
                  ),
                if (state.answeredCorrectly)
                  Align(
                    alignment: Alignment.centerRight,
                    child: Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: FilledButton(
                        onPressed: cubit.next,
                        child: const Text('Next'),
                      ),
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _CompositionView extends StatelessWidget {
  const _CompositionView(this.block, this.onCompleted);

  final CompositionBlock block;
  final VoidCallback onCompleted;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) => CompositionCubit(
        block.rules,
        context.read<AudioEngine>(),
        backing: switch (block.backing) {
          final ref? => [
            for (final chord in voiceProgression(ref.progression.chords))
              [for (final n in chord) n.midi],
          ],
          null => const [],
        },
        rhythm: block.rhythm,
        rhythmRules: block.rhythmRules,
      ),
      child: BlocConsumer<CompositionCubit, CompositionState>(
        listenWhen: (before, after) => !before.succeeded && after.succeeded,
        listener: (_, _) => onCompleted(),
        builder: (context, state) {
          final cubit = context.read<CompositionCubit>();
          final problems = state.problems;
          return _ActivityCard(
            title: 'Compose',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(block.instruction),
                const SizedBox(height: 6),
                for (final rule in block.rules) Text('•  ${rule.description}'),
                for (final rule in block.rhythmRules)
                  Text('•  ${rule.description}'),
                const SizedBox(height: 8),
                LessonKeyboard(
                  firstMidi: block.firstMidi,
                  lastMidi: block.lastMidi,
                  onPlayed: cubit.addNote,
                ),
                const SizedBox(height: 8),
                if (block.rhythm case final spec?)
                  RhythmCompositionControls(
                    spec: spec,
                    state: state,
                    cubit: cubit,
                  )
                else
                  Text(
                    state.notes.isEmpty
                        ? 'Your melody: (play some keys)'
                        : 'Your melody: ${state.notes.map((m) => Note.fromMidi(m).displayName).join('  ')}',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                const SizedBox(height: 4),
                Wrap(
                  spacing: 8,
                  children: [
                    TextButton.icon(
                      onPressed: state.events.isEmpty ? null : cubit.undo,
                      icon: const Icon(Icons.undo),
                      label: const Text('Undo'),
                    ),
                    TextButton.icon(
                      onPressed: state.events.isEmpty ? null : cubit.clear,
                      icon: const Icon(Icons.clear),
                      label: const Text('Clear'),
                    ),
                    OutlinedButton.icon(
                      onPressed: state.events.isEmpty ? null : cubit.play,
                      icon: const Icon(Icons.play_arrow),
                      label: const Text('Play'),
                    ),
                    FilledButton(
                      onPressed: state.events.isEmpty ? null : cubit.check,
                      child: const Text('Check'),
                    ),
                  ],
                ),
                if (problems != null && problems.isNotEmpty)
                  FeedbackMessage(text: problems.join('\n'), positive: false)
                else if (problems != null)
                  FeedbackMessage(text: block.successMessage, positive: true),
              ],
            ),
          );
        },
      ),
    );
  }
}
