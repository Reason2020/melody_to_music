import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:music_theory/music_theory.dart';

import '../../../../shared/music_ui/piano_keyboard/piano_keyboard.dart';
import '../application/keyboard_explorer_cubit.dart';
import '../application/keyboard_explorer_state.dart';
import 'explorer_info_panel.dart';

/// Playground: play the keyboard, identify notes, and measure half and whole
/// steps.
class KeyboardExplorerPage extends StatefulWidget {
  const KeyboardExplorerPage({super.key});

  @override
  State<KeyboardExplorerPage> createState() => _KeyboardExplorerPageState();
}

class _KeyboardExplorerPageState extends State<KeyboardExplorerPage> {
  bool _orientationLocked = false;

  @override
  void initState() {
    super.initState();
    unawaited(context.read<KeyboardExplorerCubit>().start());
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Phones get landscape: a keyboard needs width. Tablets and desktops keep
    // whatever orientation they are in.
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
      // An empty list restores the orientations the app declares.
      unawaited(SystemChrome.setPreferredOrientations(const []));
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: BlocBuilder<KeyboardExplorerCubit, KeyboardExplorerState>(
          builder: (context, state) {
            final cubit = context.read<KeyboardExplorerCubit>();
            return Column(
              children: [
                _Toolbar(state: state, cubit: cubit),
                Expanded(
                  flex: 2,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: ExplorerInfoPanel(state: state),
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
                      highlights: _highlights(context, state),
                      labelFor: _labeller(state),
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

  static String? Function(int) _labeller(KeyboardExplorerState state) {
    return (midi) {
      final note = Note.fromMidi(midi, prefer: state.preference);
      final isC =
          note.letter == NoteLetter.c && note.accidental.alteration == 0;
      return switch (state.labelMode) {
        LabelMode.none => null,
        LabelMode.cOnly => isC ? note.displayNameWithOctave : null,
        LabelMode.all => isC ? note.displayNameWithOctave : note.displayName,
      };
    };
  }

  static Map<int, KeyHighlight> _highlights(
    BuildContext context,
    KeyboardExplorerState state,
  ) {
    final scheme = Theme.of(context).colorScheme;
    final selected = KeyHighlight(color: scheme.primaryContainer);
    if (state.selection.isEmpty) return const {};
    if (state.mode == ExplorerMode.identify) {
      return {state.selection.last: selected};
    }
    final step = state.step;
    if (step == null) {
      return {state.selection.first: selected};
    }
    final path = step.path;
    return {
      state.selection.first: selected,
      for (final (i, midi) in path.indexed)
        midi: KeyHighlight(
          color: i == path.length - 1
              ? scheme.primaryContainer
              : scheme.tertiaryContainer,
          badge: '${i + 1}',
        ),
    };
  }
}

class _Toolbar extends StatelessWidget {
  const _Toolbar({required this.state, required this.cubit});

  final KeyboardExplorerState state;
  final KeyboardExplorerCubit cubit;

  @override
  Widget build(BuildContext context) {
    final range =
        '${Note.fromMidi(state.firstMidi).displayNameWithOctave}–'
        '${Note.fromMidi(state.lastMidi).displayNameWithOctave}';
    // Scales down rather than overflowing on narrow landscape phones.
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 4, 8, 0),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        alignment: Alignment.centerLeft,
        child: SizedBox(
          width: _toolbarWidth(context),
          child: _row(context, range),
        ),
      ),
    );
  }

  /// Lays the toolbar out at the screen width, but never narrower than its
  /// content needs; FittedBox shrinks it if the screen is narrower.
  static double _toolbarWidth(BuildContext context) =>
      MediaQuery.sizeOf(context).width < _minWidth
      ? _minWidth
      : MediaQuery.sizeOf(context).width - 12;

  static const double _minWidth = 680;

  Widget _row(BuildContext context, String range) {
    return Row(
      children: [
        const BackButton(),
        const SizedBox(width: 8),
        SegmentedButton<ExplorerMode>(
          showSelectedIcon: false,
          segments: const [
            ButtonSegment(
              value: ExplorerMode.identify,
              label: Text('Name notes'),
            ),
            ButtonSegment(value: ExplorerMode.steps, label: Text('Steps')),
          ],
          selected: {state.mode},
          onSelectionChanged: (s) => cubit.setMode(s.first),
        ),
        const Spacer(),
        Tooltip(
          message: 'Name black keys with sharps or flats',
          child: TextButton(
            onPressed: cubit.togglePreference,
            child: Text(
              state.preference == AccidentalPreference.sharps
                  ? '♯ names'
                  : '♭ names',
            ),
          ),
        ),
        PopupMenuButton<LabelMode>(
          tooltip: 'Key labels',
          icon: const Icon(Icons.label_outline),
          initialValue: state.labelMode,
          onSelected: cubit.setLabelMode,
          itemBuilder: (context) => const [
            PopupMenuItem(value: LabelMode.all, child: Text('Label all keys')),
            PopupMenuItem(value: LabelMode.cOnly, child: Text('Label C only')),
            PopupMenuItem(value: LabelMode.none, child: Text('No labels')),
          ],
        ),
        IconButton(
          tooltip: 'Octave down',
          onPressed: state.canShiftDown ? () => cubit.shiftOctave(-1) : null,
          icon: const Icon(Icons.chevron_left),
        ),
        Text(range),
        IconButton(
          tooltip: 'Octave up',
          onPressed: state.canShiftUp ? () => cubit.shiftOctave(1) : null,
          icon: const Icon(Icons.chevron_right),
        ),
      ],
    );
  }
}
