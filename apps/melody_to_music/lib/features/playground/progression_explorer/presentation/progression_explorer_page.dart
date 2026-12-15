import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart' hide Interval;
import 'package:music_theory/music_theory.dart';

import '../../../../shared/music_ui/piano_keyboard/piano_keyboard.dart';
import '../../../../shared/music_ui/progression_strip.dart';
import '../application/progression_explorer_cubit.dart';
import 'saved_progressions_menu.dart';

/// Playground: build a chord progression in any key and hear it.
class ProgressionExplorerPage extends StatefulWidget {
  const ProgressionExplorerPage({super.key});

  @override
  State<ProgressionExplorerPage> createState() =>
      _ProgressionExplorerPageState();
}

class _ProgressionExplorerPageState extends State<ProgressionExplorerPage> {
  bool _orientationLocked = false;

  @override
  void initState() {
    super.initState();
    unawaited(context.read<ProgressionExplorerCubit>().start());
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
        child: BlocBuilder<ProgressionExplorerCubit, ProgressionExplorerState>(
          builder: (context, state) {
            final cubit = context.read<ProgressionExplorerCubit>();
            final scheme = Theme.of(context).colorScheme;
            final key = state.key;
            final chords = state.chords;
            final voicing = cubit.voicing;
            final active = state.active;
            // Keys of the sounding chord are labelled with its spelling.
            final spelled = {
              if (active != null && active < voicing.length)
                for (final n in voicing[active]) n.midi: n,
            };
            return Column(
              children: [
                _Toolbar(state: state, cubit: cubit),
                SizedBox(
                  height: 40,
                  child: _Palette(state: state, cubit: cubit),
                ),
                Expanded(
                  flex: 2,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: _Info(state: state, cubit: cubit),
                  ),
                ),
                Expanded(
                  flex: 3,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(8, 4, 8, 8),
                    child: PianoKeyboard(
                      firstMidi: 48,
                      lastMidi: 84,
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
                      highlights:
                          active != null &&
                              chords != null &&
                              active < voicing.length
                          ? voicingHighlights(
                              chords[active],
                              voicing[active],
                              scheme,
                            )
                          : {
                              for (var m = 48; m <= 84; m++)
                                if (m % 12 == key.tonic.pitchClass.value)
                                  m: KeyHighlight(
                                    color: scheme.secondaryContainer,
                                    badge: m == state.tonicMidi ? '1' : null,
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

  final ProgressionExplorerState state;
  final ProgressionExplorerCubit cubit;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final empty = state.numerals.isEmpty;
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
              Text('Progressions', style: text.titleMedium),
              const SizedBox(width: 12),
              Text(state.key.name, style: text.titleMedium),
              const SizedBox(width: 8),
              SegmentedButton<KeyMode>(
                showSelectedIcon: false,
                segments: const [
                  ButtonSegment(value: KeyMode.major, label: Text('Major')),
                  ButtonSegment(value: KeyMode.minor, label: Text('Minor')),
                ],
                selected: {state.mode},
                onSelectionChanged: (s) => cubit.selectMode(s.first),
              ),
              TextButton(
                onPressed: cubit.togglePreference,
                child: Text(
                  state.preference == AccidentalPreference.sharps
                      ? '♯ names'
                      : '♭ names',
                ),
              ),
              FilterChip(
                label: const Text('7ths'),
                selected: state.sevenths,
                onSelected: (_) => cubit.toggleSevenths(),
              ),
              const SizedBox(width: 6),
              PopupMenuButton<ProgressionPreset>(
                tooltip: 'Presets',
                onSelected: cubit.loadPreset,
                itemBuilder: (_) => [
                  for (final p in cubit.presets)
                    PopupMenuItem(value: p, child: Text(p.name)),
                ],
                child: const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 8),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [Text('Presets'), Icon(Icons.arrow_drop_down)],
                  ),
                ),
              ),
              SavedProgressionsMenu(state: state, onOpen: cubit.loadSaved),
              IconButton(
                tooltip: 'Slower',
                onPressed: () => cubit.changeTempo(-10),
                icon: const Icon(Icons.remove),
              ),
              Text('♩ = ${state.bpm}'),
              IconButton(
                tooltip: 'Faster',
                onPressed: () => cubit.changeTempo(10),
                icon: const Icon(Icons.add),
              ),
              FilledButton.tonalIcon(
                onPressed: empty ? null : cubit.play,
                icon: const Icon(Icons.play_arrow),
                label: const Text('Play'),
              ),
              IconButton(
                tooltip: 'Stop',
                onPressed: cubit.stop,
                icon: const Icon(Icons.stop),
              ),
              IconButton(
                tooltip: 'Remove last chord',
                onPressed: empty ? null : cubit.removeLast,
                icon: const Icon(Icons.backspace_outlined),
              ),
              IconButton(
                tooltip: 'Clear',
                onPressed: empty ? null : cubit.clear,
                icon: const Icon(Icons.clear_all),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Chords to add: the key's chords, then applied chords.
class _Palette extends StatelessWidget {
  const _Palette({required this.state, required this.cubit});

  final ProgressionExplorerState state;
  final ProgressionExplorerCubit cubit;

  @override
  Widget build(BuildContext context) {
    final key = state.key;
    final full = state.numerals.length >= ProgressionExplorerState.maxChords;
    Widget chip(RomanNumeral n) => Padding(
      padding: const EdgeInsets.only(right: 6),
      child: ActionChip(
        key: ValueKey('add-${n.symbol}'),
        label: Text('${n.symbol}  ${key.chord(n).symbol}'),
        onPressed: full ? null : () => cubit.add(n),
      ),
    );
    return ListView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      children: [
        for (final n in state.diatonicPalette) chip(n),
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 8),
          child: Center(child: Text('Applied:')),
        ),
        for (final n in state.appliedPalette) chip(n),
      ],
    );
  }
}

class _Info extends StatelessWidget {
  const _Info({required this.state, required this.cubit});

  final ProgressionExplorerState state;
  final ProgressionExplorerCubit cubit;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final chords = state.chords;
    if (chords == null) {
      return Align(
        alignment: Alignment.centerLeft,
        child: Text(
          'A chord here would need a triple sharp or flat in '
          '${state.key.name}. Try the other name for this key (♯/♭).',
          style: text.titleMedium,
        ),
      );
    }
    if (state.numerals.isEmpty) {
      return Align(
        alignment: Alignment.centerLeft,
        child: Text(
          'Tap chords above to build a progression (up to '
          '${ProgressionExplorerState.maxChords}), or pick a preset. Tap a '
          'key to change the tonic.',
          style: text.bodyMedium,
        ),
      );
    }
    final progression = state.progression;
    final cadence = cadenceSentence(progression);
    return Align(
      alignment: Alignment.centerLeft,
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: ProgressionStrip(
                numerals: progression.numerals,
                chords: chords,
                active: state.active,
                onTap: cubit.select,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              cadence ??
                  'T = tonic, PD = predominant, D = dominant; → shows what an '
                      'applied chord leads to.',
              style: text.bodySmall,
            ),
          ],
        ),
      ),
    );
  }
}
