import 'package:audio_engine/audio_engine.dart';
import 'package:curriculum/curriculum.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart' hide Interval;
import 'package:music_theory/music_theory.dart';

import '../../../../shared/music_ui/note_symbol.dart';
import '../../../../shared/music_ui/rhythm_grid.dart';
import '../../../../shared/music_ui/spoken_music.dart';
import '../../application/composition_cubit.dart';
import '../../application/exercise_cubit.dart';
import '../../application/rhythm_demo_cubit.dart';

/// [RhythmDemoBlock]: each rhythm on a beat grid, played over the metronome
/// with a bar of count-in; the grid follows playback.
class RhythmDemoView extends StatelessWidget {
  const RhythmDemoView(this.block, {super.key});

  final RhythmDemoBlock block;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return BlocProvider(
      create: (context) => RhythmDemoCubit(block, context.read<AudioEngine>()),
      child: BlocBuilder<RhythmDemoCubit, RhythmDemoState>(
        builder: (context, state) {
          final cubit = context.read<RhythmDemoCubit>();
          return Card.outlined(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Listen to the rhythm', style: text.titleSmall),
                  const SizedBox(height: 8),
                  Text(block.caption),
                  for (final (i, r) in block.rhythms.indexed) ...[
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                r.label ?? r.description,
                                style: text.titleSmall,
                              ),
                              Text(
                                '${r.meter} · ${r.bpm} beats a minute',
                                style: text.bodySmall,
                              ),
                            ],
                          ),
                        ),
                        if (state.rhythm == i)
                          FilledButton.tonalIcon(
                            onPressed: cubit.stop,
                            icon: const Icon(Icons.stop),
                            // Several rows each have a Stop/Play button: say
                            // which rhythm (review finding).
                            label: Text(
                              'Stop',
                              semanticsLabel:
                                  'Stop ${spokenMusic(r.label ?? r.description)}',
                            ),
                          )
                        else
                          FilledButton.tonalIcon(
                            onPressed: () => cubit.play(i),
                            icon: const Icon(Icons.play_arrow),
                            label: Text(
                              'Play',
                              semanticsLabel:
                                  'Play ${spokenMusic(r.label ?? r.description)}',
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    RhythmGrid(
                      layout: r.layout,
                      bars: r.layout.barCount,
                      highlighted: state.rhythm == i ? state.event : null,
                    ),
                  ],
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

/// Answer area of a [RhythmBuildQuestion]: the bar so far on a grid, a
/// palette of values to add, and Undo / Clear / Check.
class RhythmBuildControls extends StatelessWidget {
  const RhythmBuildControls({
    super.key,
    required this.question,
    required this.state,
    required this.cubit,
  });

  final RhythmBuildQuestion question;
  final ExerciseState state;
  final ExerciseCubit cubit;

  /// Key of the palette button that adds [value] (used by tests).
  static Key addKey(RhythmicValue value) =>
      ValueKey('add-${value.americanName}');

  @override
  Widget build(BuildContext context) {
    final q = question;
    final added = state.addedValues;
    final locked = state.answeredCorrectly;
    final layout = TimedSequence(ExerciseCubit.builtEvents(q, added))
        .layoutIn(q.meter);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        RhythmGrid(layout: layout, bars: q.bars),
        const SizedBox(height: 8),
        Text('Add a note:', style: Theme.of(context).textTheme.labelLarge),
        const SizedBox(height: 4),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            for (final v in q.palette)
              OutlinedButton(
                key: addKey(v),
                onPressed: locked ? null : () => cubit.addValue(v),
                child: NoteSymbol(value: v),
              ),
          ],
        ),
        const SizedBox(height: 4),
        Wrap(
          spacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            TextButton.icon(
              onPressed: added.isEmpty || locked ? null : cubit.undoValue,
              icon: const Icon(Icons.undo),
              label: const Text('Undo'),
            ),
            TextButton.icon(
              onPressed: added.isEmpty || locked ? null : cubit.clearValues,
              icon: const Icon(Icons.clear),
              label: const Text('Clear'),
            ),
            OutlinedButton(
              onPressed: added.isEmpty || locked ? null : cubit.checkRhythm,
              child: const Text('Check'),
            ),
          ],
        ),
      ],
    );
  }
}

/// Rhythm part of a composition challenge with a [RhythmSpec]: the value
/// for the next note, rests, the melody on a beat grid, and chips to pick a
/// note and change its value.
class RhythmCompositionControls extends StatelessWidget {
  const RhythmCompositionControls({
    super.key,
    required this.spec,
    required this.state,
    required this.cubit,
  });

  final RhythmSpec spec;
  final CompositionState state;
  final CompositionCubit cubit;

  /// Key of the palette chip for [value] (used by tests).
  static Key valueKey(RhythmicValue value) =>
      ValueKey('pen-${value.americanName}');

  static String _eventText(TimedEvent e) => switch (e) {
    TimedNote(:final note, :final value) =>
      '${note.displayNameWithOctave} · ${value.americanName}',
    TimedRest(:final value) => valueWords(value, rest: true),
  };

  /// [_eventText] for screen readers: "C sharp 4, quarter note" rather than
  /// the symbols.
  static String _eventSpoken(TimedEvent e) => switch (e) {
    TimedNote(:final note, :final value) =>
      '${spokenNote(note)}, ${spokenValue(value)}',
    TimedRest(:final value) => spokenValue(value, rest: true),
  };

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final picked = state.selectedIndex;
    final current = picked == null ? state.pen : state.events[picked].value;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          picked == null
              ? 'Value of the next note:'
              : 'Change the picked note to:',
          style: text.labelLarge,
        ),
        const SizedBox(height: 4),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            for (final v in spec.palette)
              ChoiceChip(
                key: valueKey(v),
                label: NoteSymbol(value: v),
                selected: v == current,
                onSelected: (_) => cubit.chooseValue(v),
              ),
            if (spec.allowRests)
              ActionChip(
                avatar: const Icon(Icons.add, size: 18),
                label: Text('Add ${valueWords(state.pen, rest: true)}'),
                onPressed: cubit.addRest,
              ),
          ],
        ),
        const SizedBox(height: 8),
        RhythmGrid(
          layout: cubit.layout!,
          bars: spec.bars,
          highlighted: state.playingIndex,
          selected: picked,
        ),
        if (state.events.isNotEmpty) ...[
          const SizedBox(height: 8),
          Text(
            'Your melody (tap a note to change it):',
            style: text.labelLarge,
          ),
          const SizedBox(height: 4),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final (i, e) in state.events.indexed)
                ChoiceChip(
                  label: Text(_eventText(e), semanticsLabel: _eventSpoken(e)),
                  selected: i == picked,
                  onSelected: (_) => cubit.select(i),
                ),
            ],
          ),
        ],
      ],
    );
  }
}
