import 'dart:async';

import 'package:curriculum/curriculum.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart' hide Interval;
import 'package:music_theory/music_theory.dart';

import '../../../../shared/music_ui/piano_keyboard/piano_keyboard.dart';
import '../application/scale_explorer_cubit.dart';

/// Playground: any scale on any tonic, spelled by the engine.
class ScaleExplorerPage extends StatefulWidget {
  const ScaleExplorerPage({super.key});

  @override
  State<ScaleExplorerPage> createState() => _ScaleExplorerPageState();
}

class _ScaleExplorerPageState extends State<ScaleExplorerPage> {
  bool _orientationLocked = false;

  @override
  void initState() {
    super.initState();
    unawaited(context.read<ScaleExplorerCubit>().start());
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
        child: BlocBuilder<ScaleExplorerCubit, ScaleExplorerState>(
          builder: (context, state) {
            final cubit = context.read<ScaleExplorerCubit>();
            final scheme = Theme.of(context).colorScheme;
            final line = state.line;
            final degrees = state.degreeNumbers;
            // Keys in the scale are labelled with the scale's own spelling
            // (E♯ in F♯ major), others with the chosen ♯/♭ name.
            final spelled = {for (final n in line) n.midi: n};
            return Column(
              children: [
                _Toolbar(state: state, cubit: cubit),
                SizedBox(
                  height: 40,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    children: [
                      for (final t in ScaleExplorerCubit.types)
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
                        for (final (i, note) in line.indexed)
                          note.midi: KeyHighlight(
                            color: degrees[i] == 1 || degrees[i] == line.length
                                ? scheme.primaryContainer
                                : scheme.tertiaryContainer,
                            badge: '${degrees[i]}',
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

  final ScaleExplorerState state;
  final ScaleExplorerCubit cubit;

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
              Text('Scales', style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(width: 12),
              SegmentedButton<bool>(
                showSelectedIcon: false,
                segments: const [
                  ButtonSegment(value: false, label: Text('Up')),
                  ButtonSegment(value: true, label: Text('Down')),
                ],
                selected: {state.descending},
                onSelectionChanged: (s) => cubit.setDescending(s.first),
              ),
              const SizedBox(width: 16),
              FilledButton.tonalIcon(
                onPressed: cubit.play,
                icon: const Icon(Icons.play_arrow),
                label: const Text('Play'),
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

  final ScaleExplorerState state;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final scale = state.scale;
    if (scale == null) {
      return Align(
        alignment: Alignment.centerLeft,
        child: Text(
          '${state.tonic.displayName} ${state.type.name} would need a triple '
          'sharp or flat. Try the other name for this key (♯/♭).',
          style: text.titleMedium,
        ),
      );
    }
    final names = state.line.map((n) => n.displayName).join(' ');
    final steps = state.descending ? scale.descendingSteps : scale.steps;
    final degreeNames = [
      for (var n = 1; n <= scale.notes.length; n++)
        if ((state.descending
                ? scale.descendingDegreeName(n)
                : scale.degreeName(n))
            case final name?)
          '$n $name',
    ];
    return Align(
      alignment: Alignment.centerLeft,
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('${scale.name}: $names', style: text.headlineSmall),
            const SizedBox(height: 4),
            Text(
              'Steps ${state.descending ? 'down' : 'up'}: '
              '${steps.map(stepLabel).join(' ')}',
              style: text.bodyMedium,
            ),
            if (degreeNames.isNotEmpty)
              Text(degreeNames.join(' · '), style: text.bodySmall),
            if (scale.type.differsDescending)
              Text(
                state.descending
                    ? 'Coming down, ${scale.type.name} uses the natural '
                          'minor.'
                    : 'Going up, the 6th and 7th are raised. Switch to Down '
                          'to hear the other form.',
                style: text.bodySmall,
              ),
            Text(
              'Tap a key to start from another note.',
              style: text.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}
