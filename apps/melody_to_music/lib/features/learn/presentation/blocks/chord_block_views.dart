import 'package:audio_engine/audio_engine.dart';
import 'package:curriculum/curriculum.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart' hide Interval;
import 'package:music_theory/music_theory.dart';

import '../../../../shared/music_ui/lesson_keyboard.dart';
import '../../../../shared/music_ui/piano_keyboard/piano_keyboard.dart';

/// Tap a chord to hear it (one note at a time, then together) and see its
/// notes, chord-tone labels (R 3 5 7) and stacked intervals. Everything shown
/// comes from the theory engine.
class ChordDemoView extends StatefulWidget {
  const ChordDemoView(this.block, {super.key});

  final ChordDemoBlock block;

  @override
  State<ChordDemoView> createState() => _ChordDemoViewState();
}

class _ChordDemoViewState extends State<ChordDemoView> {
  late final List<Chord> _chords = [
    for (final ref in widget.block.chords) ref.chord,
  ];
  Chord? _selected;
  ScheduledPlayback? _playback;

  static const noteGap = Duration(milliseconds: 350);

  @override
  void dispose() {
    _playback?.cancel();
    super.dispose();
  }

  void _select(Chord chord) {
    setState(() => _selected = chord);
    final audio = context.read<AudioEngine>();
    if (!audio.isReady) return;
    _playback?.cancel();
    final broken = chord.notes.length;
    _playback = audio.schedule([
      for (final (i, note) in chord.notes.indexed)
        ScheduledNote(midi: note.midi, offset: noteGap * i, duration: noteGap),
      for (final note in chord.notes)
        ScheduledNote(
          midi: note.midi,
          offset: noteGap * (broken + 1),
          duration: const Duration(milliseconds: 1500),
        ),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final selected = _selected;
    return Card.outlined(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Hear it', style: text.titleSmall),
            const SizedBox(height: 8),
            Text(widget.block.caption),
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final c in _chords)
                  ChoiceChip(
                    label: Text(c.symbol),
                    tooltip: '${c.name}, ${c.inversionName}',
                    selected: c == selected,
                    onSelected: (_) => _select(c),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            LessonKeyboard(
              firstMidi: widget.block.firstMidi,
              lastMidi: widget.block.lastMidi,
              highlights: {
                if (selected != null)
                  for (final note in selected.notes)
                    note.midi: KeyHighlight(
                      color: selected.toneIndexOf(note) == 0
                          ? scheme.primaryContainer
                          : scheme.tertiaryContainer,
                      badge: chordToneBadge(
                        selected.type,
                        selected.toneIndexOf(note)!,
                      ),
                    ),
              },
            ),
            if (selected != null) ...[
              const SizedBox(height: 8),
              Text(
                '${selected.symbol}: ${chordNoteNames(selected)}',
                style: text.titleMedium,
              ),
              const SizedBox(height: 4),
              Text(
                selected.inversion == 0
                    ? selected.name
                    : '${selected.name}, ${selected.inversionName}',
              ),
              for (final line in stackedIntervals(selected))
                Text(line, style: text.bodySmall),
            ],
          ],
        ),
      ),
    );
  }
}
