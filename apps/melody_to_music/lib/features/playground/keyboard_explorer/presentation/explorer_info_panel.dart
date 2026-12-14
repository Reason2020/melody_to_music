import 'package:material_ui/material_ui.dart';
import 'package:music_theory/music_theory.dart';

import '../application/keyboard_explorer_state.dart';

/// The text above the keyboard: what was played and what it means.
class ExplorerInfoPanel extends StatelessWidget {
  const ExplorerInfoPanel({super.key, required this.state});

  final KeyboardExplorerState state;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final child = switch (state.mode) {
      ExplorerMode.identify => _identify(context, text),
      ExplorerMode.steps => _steps(context, text),
    };
    return Align(
      alignment: Alignment.centerLeft,
      child: SingleChildScrollView(child: child),
    );
  }

  Widget _identify(BuildContext context, TextTheme text) {
    final d = state.description;
    if (d == null) {
      return Text(
        'Tap any key to hear it and see its name.',
        style: text.titleMedium,
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Wrap(
          crossAxisAlignment: WrapCrossAlignment.end,
          spacing: 12,
          children: [
            Text(d.name.displayNameWithOctave, style: text.displaySmall),
            if (d.alternativeNames.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Text(
                  'also ${d.alternativeNames.map((n) => n.displayNameWithOctave).join(' / ')}',
                  style: text.titleMedium,
                ),
              ),
          ],
        ),
        const SizedBox(height: 6),
        Wrap(
          spacing: 8,
          runSpacing: 4,
          children: [
            _Fact(d.isBlackKey ? 'Black key' : 'White key'),
            _Fact('Octave ${d.octave}'),
            _Fact('${d.frequency.toStringAsFixed(2)} Hz'),
            _Fact('MIDI ${d.midi}'),
          ],
        ),
        const SizedBox(height: 6),
        Text(d.explanation, style: text.bodyMedium),
      ],
    );
  }

  Widget _steps(BuildContext context, TextTheme text) {
    String name(int midi) =>
        Note.fromMidi(midi, prefer: state.preference).displayNameWithOctave;
    if (state.selection.isEmpty) {
      return Text(
        'Tap a first key, then a second key, to count the half steps between '
        'them.',
        style: text.titleMedium,
      );
    }
    final step = state.step;
    if (step == null) {
      return Text(
        'From ${name(state.selection.first)}: now tap a second key.',
        style: text.titleMedium,
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          '${name(step.from)} → ${name(step.to)} '
          '(${step.semitones == 0
              ? 'same key'
              : step.ascending
              ? 'up'
              : 'down'})',
          style: text.titleLarge,
        ),
        Text(step.summary, style: text.headlineSmall),
        const SizedBox(height: 6),
        Text(step.explanation, style: text.bodyMedium),
      ],
    );
  }
}

class _Fact extends StatelessWidget {
  const _Fact(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    return Chip(label: Text(label), visualDensity: VisualDensity.compact);
  }
}
