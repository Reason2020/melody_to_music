import 'dart:async';

import 'package:curriculum/curriculum.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
// Flutter's animation curve is also called Interval.
import 'package:material_ui/material_ui.dart' hide Interval;
import 'package:music_theory/music_theory.dart';

import '../../../../shared/music_ui/piano_keyboard/piano_keyboard.dart';
import '../application/interval_explorer_cubit.dart';

/// Playground: intervals from any starting note, spelled by the engine.
class IntervalExplorerPage extends StatefulWidget {
  const IntervalExplorerPage({super.key});

  @override
  State<IntervalExplorerPage> createState() => _IntervalExplorerPageState();
}

class _IntervalExplorerPageState extends State<IntervalExplorerPage> {
  bool _orientationLocked = false;

  @override
  void initState() {
    super.initState();
    unawaited(context.read<IntervalExplorerCubit>().start());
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
        child: BlocBuilder<IntervalExplorerCubit, IntervalExplorerState>(
          builder: (context, state) {
            final cubit = context.read<IntervalExplorerCubit>();
            final scheme = Theme.of(context).colorScheme;
            final other = state.other;
            return Column(
              children: [
                _Toolbar(state: state, cubit: cubit),
                SizedBox(
                  height: 40,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    children: [
                      for (final i in IntervalExplorerCubit.intervals)
                        Padding(
                          padding: const EdgeInsets.only(right: 6),
                          child: ChoiceChip(
                            label: Text(i.name),
                            tooltip: i.fullName,
                            selected: i == state.interval,
                            onSelected: (_) => cubit.selectInterval(i),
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
                        final n = Note.fromMidi(m, prefer: state.preference);
                        return n.letter == NoteLetter.c &&
                                n.accidental == Accidental.natural
                            ? n.displayNameWithOctave
                            : n.displayName;
                      },
                      highlights: {
                        state.rootMidi: KeyHighlight(
                          color: scheme.primaryContainer,
                          badge: '1',
                        ),
                        if (other != null && other.midi != state.rootMidi)
                          other.midi: KeyHighlight(
                            color: scheme.tertiaryContainer,
                            badge: '2',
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

  final IntervalExplorerState state;
  final IntervalExplorerCubit cubit;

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
              Text('Intervals', style: Theme.of(context).textTheme.titleMedium),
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
                onPressed: cubit.playMelodic,
                icon: const Icon(Icons.play_arrow),
                label: const Text('One by one'),
              ),
              const SizedBox(width: 6),
              FilledButton.tonalIcon(
                onPressed: cubit.playHarmonic,
                icon: const Icon(Icons.queue_music),
                label: const Text('Together'),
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

  final IntervalExplorerState state;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final pair = state.pair;
    final root = state.root;
    if (pair == null) {
      return Align(
        alignment: Alignment.centerLeft,
        child: Text(
          'A ${state.interval.fullName} ${state.descending ? 'below' : 'above'} '
          '${root.displayName} would need a triple sharp or flat. Try the other '
          'name for this key (♯/♭) or another interval.',
          style: text.titleMedium,
        ),
      );
    }
    final other = state.other!;
    final (lower, upper) = pair;
    final inversion = state.interval.inversion;
    return Align(
      alignment: Alignment.centerLeft,
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              '${root.displayNameWithOctave} ${state.descending ? 'down' : 'up'} '
              'a ${state.interval.fullName} = ${other.displayNameWithOctave}',
              style: text.headlineSmall,
            ),
            const SizedBox(height: 4),
            Text(explainInterval(lower, upper), style: text.bodyMedium),
            const SizedBox(height: 4),
            Text(
              'Turned upside down it becomes a ${inversion.fullName} '
              '(${state.interval.semiSimple.number} + ${inversion.number} = 9).',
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
