import 'dart:async';

import 'package:curriculum/curriculum.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart' hide Interval;
import 'package:music_theory/music_theory.dart';

import '../../../../shared/music_ui/piano_keyboard/piano_keyboard.dart';
import '../application/chord_explorer_cubit.dart';

/// Playground: any chord on any root, spelled by the engine.
class ChordExplorerPage extends StatefulWidget {
  const ChordExplorerPage({super.key});

  @override
  State<ChordExplorerPage> createState() => _ChordExplorerPageState();
}

class _ChordExplorerPageState extends State<ChordExplorerPage> {
  bool _orientationLocked = false;

  @override
  void initState() {
    super.initState();
    unawaited(context.read<ChordExplorerCubit>().start());
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_orientationLocked && MediaQuery.sizeOf(context).shortestSide < 600) {
      _orientationLocked = true;
      unawaited(
        SystemChrome.setPreferredOrientations([
          DeviceOrientation.landscapeLeft,
          DeviceOrientation.landscapeRight,
        ]),
      );
    }
  }

  @override
  void dispose() {
    if (_orientationLocked) {
      unawaited(SystemChrome.setPreferredOrientations(const []));
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: BlocBuilder<ChordExplorerCubit, ChordExplorerState>(
          builder: (context, state) {
            final cubit = context.read<ChordExplorerCubit>();
            final scheme = Theme.of(context).colorScheme;
            final chord = state.chord;
            final notes = chord?.notes ?? const <Note>[];
            // Chord keys are labelled with the chord's own spelling (B♯ in
            // G♯+), other keys with the chosen ♯/♭ name.
            final spelled = {for (final n in notes) n.midi: n};
            return Column(
              children: [
                _Toolbar(state: state, cubit: cubit),
                SizedBox(
                  height: 40,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    children: [
                      for (final t in ChordExplorerCubit.types)
                        Padding(
                          padding: const EdgeInsets.only(right: 6),
                          child: ChoiceChip(
                            label: Text(t.name),
                            selected: t == state.type,
                            onSelected: (_) => cubit.selectType(t),
                          ),
                        ),
                    ],
                  ),
                ),
                Expanded(
                  flex: 2,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: _Info(state: state),
                  ),
                ),
                Expanded(
                  flex: 3,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(8, 4, 8, 8),
                    child: PianoKeyboard(
                      firstMidi: state.firstMidi,
                      lastMidi: state.lastMidi,
                      onKeyDown: cubit.keyDown,
                      onKeyUp: cubit.keyUp,
                      labelFor: (m) {
                        final n =
                            spelled[m] ??
                            Note.fromMidi(m, prefer: state.preference);
                        return n.letter == NoteLetter.c &&
                                n.accidental == Accidental.natural
                            ? n.displayNameWithOctave
                            : n.displayName;
                      },
                      highlights: {
                        if (chord != null)
                          for (final note in notes)
                            note.midi: KeyHighlight(
                              color: chord.toneIndexOf(note) == 0
                                  ? scheme.primaryContainer
                                  : scheme.tertiaryContainer,
                              badge: chordToneBadge(
                                chord.type,
                                chord.toneIndexOf(note)!,
                              ),
                            ),
                      },
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _Toolbar extends StatelessWidget {
  const _Toolbar({required this.state, required this.cubit});

  final ChordExplorerState state;
  final ChordExplorerCubit cubit;

  static const _inversionLabels = ['Root', '1st', '2nd', '3rd'];

  @override
  Widget build(BuildContext context) {
    // Natural width, scaled down on narrow screens instead of overflowing.
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 4, 8, 4),
      child: Align(
        alignment: Alignment.centerLeft,
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const BackButton(),
              Text('Chords', style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(width: 12),
              SegmentedButton<int>(
                showSelectedIcon: false,
                segments: [
                  for (var i = 0; i < state.type.size; i++)
                    ButtonSegment(value: i, label: Text(_inversionLabels[i])),
                ],
                selected: {state.inversion},
                onSelectionChanged: (s) => cubit.selectInversion(s.first),
              ),
              const SizedBox(width: 16),
              FilledButton.tonalIcon(
                onPressed: cubit.play,
                icon: const Icon(Icons.play_arrow),
                label: const Text('Play'),
              ),
              const SizedBox(width: 6),
              OutlinedButton(
                onPressed: cubit.playBroken,
                child: const Text('Broken'),
              ),
              TextButton(
                onPressed: cubit.togglePreference,
                child: Text(
                  state.preference == AccidentalPreference.sharps
                      ? '♯ names'
                      : '♭ names',
                ),
              ),
              IconButton(
                tooltip: 'Octave down',
                onPressed: () => cubit.shiftOctave(-1),
                icon: const Icon(Icons.chevron_left),
              ),
              IconButton(
                tooltip: 'Octave up',
                onPressed: () => cubit.shiftOctave(1),
                icon: const Icon(Icons.chevron_right),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Info extends StatelessWidget {
  const _Info({required this.state});

  final ChordExplorerState state;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final chord = state.chord;
    if (chord == null) {
      return Align(
        alignment: Alignment.centerLeft,
        child: Text(
          '${state.root.displayName}${state.type.symbol} would need a triple '
          'sharp or flat. Try the other name for this key (♯/♭).',
          style: text.titleMedium,
        ),
      );
    }
    final also = state.alsoReadAs;
    return Align(
      alignment: Alignment.centerLeft,
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              '${chord.symbol}: ${chordNoteNames(chord)}',
              style: text.headlineSmall,
            ),
            const SizedBox(height: 4),
            Text(
              '${chord.name}, ${chord.inversionName}',
              style: text.bodyMedium,
            ),
            Text(stackedIntervals(chord).join(' · '), style: text.bodySmall),
            if (also.isNotEmpty)
              Text(
                'The same notes can also be read as '
                '${also.map((c) => c.symbol).join(', ')}.',
                style: text.bodySmall,
              ),
            Text('Tap a key to build on another root.', style: text.bodySmall),
          ],
        ),
      ),
    );
  }
}
