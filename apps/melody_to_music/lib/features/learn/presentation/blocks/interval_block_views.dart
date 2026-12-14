import 'package:audio_engine/audio_engine.dart';
import 'package:curriculum/curriculum.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
// Flutter's animation curve is also called Interval.
import 'package:material_ui/material_ui.dart' hide Interval;
import 'package:music_theory/music_theory.dart';

import '../../../../shared/music_ui/lesson_keyboard.dart';
import '../../../../shared/music_ui/piano_keyboard/piano_keyboard.dart';

/// Tap an interval to hear it (melodic, then harmonic) and see both notes.
class IntervalDemoView extends StatefulWidget {
  const IntervalDemoView(this.block, {super.key});

  final IntervalDemoBlock block;

  @override
  State<IntervalDemoView> createState() => _IntervalDemoViewState();
}

class _IntervalDemoViewState extends State<IntervalDemoView> {
  late final Note _root = Note.parse(widget.block.root);
  late final List<Interval> _intervals = widget.block.intervalNames
      .map(Interval.parse)
      .toList();
  Interval? _selected;
  ScheduledPlayback? _playback;

  @override
  void dispose() {
    _playback?.cancel();
    super.dispose();
  }

  void _select(Interval interval) {
    setState(() => _selected = interval);
    final audio = context.read<AudioEngine>();
    if (!audio.isReady) return;
    final top = _root.transpose(interval);
    _playback?.cancel();
    const gap = Duration(milliseconds: 600);
    // Melodic (one note, then the other), then harmonic (together).
    _playback = audio.schedule([
      ScheduledNote(midi: _root.midi, offset: Duration.zero, duration: gap),
      ScheduledNote(midi: top.midi, offset: gap, duration: gap),
      ScheduledNote(midi: _root.midi, offset: gap * 2, duration: gap * 2),
      ScheduledNote(midi: top.midi, offset: gap * 2, duration: gap * 2),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final selected = _selected;
    final top = selected == null ? null : _root.transpose(selected);
    return Card.outlined(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Hear it', style: Theme.of(context).textTheme.titleSmall),
            const SizedBox(height: 8),
            Text(widget.block.caption),
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final i in _intervals)
                  ChoiceChip(
                    label: Text(i.fullName),
                    selected: i == selected,
                    onSelected: (_) => _select(i),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            LessonKeyboard(
              firstMidi: widget.block.firstMidi,
              lastMidi: widget.block.lastMidi,
              highlights: {
                _root.midi: KeyHighlight(color: scheme.primaryContainer),
                if (top != null)
                  top.midi: KeyHighlight(color: scheme.tertiaryContainer),
              },
            ),
            if (top != null && selected != null) ...[
              const SizedBox(height: 8),
              Text(
                '${_root.displayNameWithOctave} → ${top.displayNameWithOctave}: '
                '${selected.fullName}, ${selected.semitones} semitones',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 4),
              Text(explainInterval(_root, top)),
            ],
          ],
        ),
      ),
    );
  }
}

/// Interval sizes computed by the engine.
class IntervalTableView extends StatelessWidget {
  const IntervalTableView(this.block, {super.key});

  final IntervalTableBlock block;

  @override
  Widget build(BuildContext context) {
    final intervals = block.intervalNames.map(Interval.parse).toList();
    final text = Theme.of(context).textTheme;
    return Card.filled(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(block.title, style: text.titleSmall),
            const SizedBox(height: 6),
            Table(
              columnWidths: const {1: IntrinsicColumnWidth()},
              children: [
                for (final i in intervals)
                  TableRow(
                    children: [
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 2),
                        child: Text('${i.fullName} (${i.name})'),
                      ),
                      Text(
                        '${i.semitones}',
                        textAlign: TextAlign.end,
                        style: text.bodyMedium?.copyWith(
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
