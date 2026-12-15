import 'package:audio_engine/audio_engine.dart';
import 'package:curriculum/curriculum.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart' hide Interval;
import 'package:music_theory/music_theory.dart';

import '../../../../shared/music_ui/lesson_keyboard.dart';
import '../../../../shared/music_ui/piano_keyboard/piano_keyboard.dart';

/// Tap a scale to hear it go up (and come down again, if it uses other notes
/// on the way down) and see its notes, degree numbers and step pattern.
/// Everything shown comes from the theory engine.
class ScaleDemoView extends StatefulWidget {
  const ScaleDemoView(this.block, {super.key});

  final ScaleDemoBlock block;

  @override
  State<ScaleDemoView> createState() => _ScaleDemoViewState();
}

class _ScaleDemoViewState extends State<ScaleDemoView> {
  late final List<Scale> _scales = [
    for (final ref in widget.block.scales) ref.scale,
  ];
  Scale? _selected;
  ScheduledPlayback? _playback;

  static const _noteLength = Duration(milliseconds: 400);

  @override
  void dispose() {
    _playback?.cancel();
    super.dispose();
  }

  void _select(Scale scale) {
    setState(() => _selected = scale);
    final audio = context.read<AudioEngine>();
    if (!audio.isReady) return;
    _playback?.cancel();
    _playback = audio.schedule([
      for (final (i, note) in [
        ...scale.ascending(),
        if (scale.type.differsDescending) ...scale.descending().skip(1),
      ].indexed)
        ScheduledNote(
          midi: note.midi,
          offset: _noteLength * i,
          duration: _noteLength,
        ),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final selected = _selected;
    final line = selected?.ascending() ?? const <Note>[];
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
                for (final s in _scales)
                  ChoiceChip(
                    label: Text(s.name),
                    selected: s == selected,
                    onSelected: (_) => _select(s),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            LessonKeyboard(
              firstMidi: widget.block.firstMidi,
              lastMidi: widget.block.lastMidi,
              highlights: {
                for (final (i, note) in line.indexed)
                  note.midi: KeyHighlight(
                    color: i == 0 || i == line.length - 1
                        ? scheme.primaryContainer
                        : scheme.tertiaryContainer,
                    badge: '${i + 1}',
                  ),
              },
            ),
            if (selected != null) ...[
              const SizedBox(height: 8),
              Text(noteNames(selected), style: text.titleMedium),
              const SizedBox(height: 4),
              Text('Steps: ${stepPattern(selected)}'),
              if (selected.type.differsDescending)
                Text(
                  'Coming down: '
                  '${selected.descending().map((n) => n.displayName).join(' ')}',
                ),
            ],
          ],
        ),
      ),
    );
  }
}
