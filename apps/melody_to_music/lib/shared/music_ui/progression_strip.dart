import 'package:curriculum/curriculum.dart';
import 'package:material_ui/material_ui.dart' hide Interval;
import 'package:music_theory/music_theory.dart';

import 'piano_keyboard/piano_keyboard.dart';
import 'spoken_music.dart';

/// A row of chords: Roman numeral, chord symbol and function (T, PD, D, or
/// "→ V" for an applied chord). The [active] chord is highlighted.
class ProgressionStrip extends StatelessWidget {
  const ProgressionStrip({
    super.key,
    required this.numerals,
    required this.chords,
    this.active,
    this.onTap,
  });

  final List<RomanNumeral> numerals;
  final List<Chord> chords;
  final int? active;
  final void Function(int index)? onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    return Wrap(
      spacing: 6,
      runSpacing: 6,
      children: [
        for (var i = 0; i < numerals.length; i++)
          Material(
            key: ValueKey('chord-step-$i'),
            color: i == active
                ? scheme.primaryContainer
                : scheme.surfaceContainerHighest,
            borderRadius: BorderRadius.circular(8),
            child: Semantics(
              button: onTap != null,
              selected: i == active,
              excludeSemantics: true,
              label: spokenChordStep(numerals[i], chords[i]),
              onTap: onTap == null ? null : () => onTap!(i),
              child: InkWell(
                borderRadius: BorderRadius.circular(8),
                onTap: onTap == null ? null : () => onTap!(i),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(numerals[i].symbol, style: text.titleMedium),
                      Text(chords[i].symbol, style: text.bodyMedium),
                      Text(
                        functionLabel(numerals[i]),
                        style: text.labelSmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// Keyboard highlights for a voiced chord: the bass in the primary colour,
/// every note badged with its chord tone (R, 3, 5, 7).
Map<int, KeyHighlight> voicingHighlights(
  Chord chord,
  List<Note> voicing,
  ColorScheme scheme,
) => {
  for (final (i, note) in voicing.indexed)
    note.midi: KeyHighlight(
      color: i == 0 ? scheme.primaryContainer : scheme.tertiaryContainer,
      badge: switch (chord.toneIndexOf(note)) {
        final index? => chordToneBadge(chord.type, index),
        null => null,
      },
    ),
};

/// "Ends with an authentic cadence (V → I)." or null.
String? cadenceSentence(Progression progression) =>
    switch (progression.cadence) {
      final c? =>
        'Ends with a${c == Cadence.authentic ? 'n' : ''} ${c.name}: '
            '${explainCadence(c, mode: progression.key.mode)}',
      null => null,
    };
