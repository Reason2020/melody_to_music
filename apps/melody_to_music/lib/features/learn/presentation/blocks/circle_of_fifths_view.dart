import 'dart:math' as math;

import 'package:audio_engine/audio_engine.dart';
import 'package:curriculum/curriculum.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart' hide Interval;

import '../../../../shared/music_ui/lesson_keyboard.dart';
import '../../../../shared/music_ui/piano_keyboard/piano_keyboard.dart';
import '../../../../shared/music_ui/spoken_music.dart';

/// The circle of fifths: tap a key to hear its scale and see its signature
/// and relative minor. Everything shown comes from the theory engine.
class CircleOfFifthsView extends StatefulWidget {
  const CircleOfFifthsView(this.block, {super.key});

  final CircleOfFifthsBlock block;

  @override
  State<CircleOfFifthsView> createState() => _CircleOfFifthsViewState();
}

class _CircleOfFifthsViewState extends State<CircleOfFifthsView> {
  CirclePosition? _selected;
  ScheduledPlayback? _playback;

  static const _noteLength = Duration(milliseconds: 300);

  @override
  void dispose() {
    _playback?.cancel();
    super.dispose();
  }

  void _select(CirclePosition position) {
    setState(() => _selected = position);
    final audio = context.read<AudioEngine>();
    if (!audio.isReady) return;
    _playback?.cancel();
    _playback = audio.schedule([
      for (final (i, note) in position.key.scale.ascending().indexed)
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
    final line = selected?.key.scale.ascending() ?? const [];
    return Card.outlined(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Explore', style: text.titleSmall),
            const SizedBox(height: 8),
            Text(widget.block.caption),
            const SizedBox(height: 8),
            Center(
              child: _Circle(selected: selected, onSelected: _select),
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
              Text(explainSignature(selected.key), style: text.bodyLarge),
              const SizedBox(height: 4),
              Text(explainRelative(selected.key)),
              if (selected.enharmonic case final e?) ...[
                const SizedBox(height: 4),
                Text(
                  'The same keys on the piano are also called ${e.name}, with '
                  '${signatureSize(e.signatureCount)}.',
                ),
              ],
            ],
          ],
        ),
      ),
    );
  }
}

class _Circle extends StatelessWidget {
  const _Circle({required this.selected, required this.onSelected});

  final CirclePosition? selected;
  final ValueChanged<CirclePosition> onSelected;

  static const double _maxSize = 360;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    return LayoutBuilder(
      builder: (context, constraints) {
        final size = math.min(constraints.maxWidth, _maxSize);
        // Buttons as large as fit side by side: their centres lie on a circle
        // of radius (size - button) / 2, and neighbours are 2r·sin(15°) apart.
        final s = math.sin(math.pi / 12);
        final button = size * s / (1 + s);
        final radius = (size - button) / 2;
        return SizedBox.square(
          dimension: size,
          child: Stack(
            children: [
              Center(
                child: SizedBox(
                  width: size - 2.4 * button,
                  child: Text(
                    selected == null
                        ? 'Clockwise: up a 5th'
                        : '${selected!.majorLabel} major\n'
                              '${signatureSize(selected!.key.signatureCount)}',
                    textAlign: TextAlign.center,
                    style: text.titleMedium,
                  ),
                ),
              ),
              for (final (i, position) in circleOfFifths.indexed)
                Positioned(
                  left:
                      size / 2 +
                      radius * math.sin(i * math.pi / 6) -
                      button / 2,
                  top:
                      size / 2 -
                      radius * math.cos(i * math.pi / 6) -
                      button / 2,
                  width: button,
                  height: button,
                  child: Semantics(
                    button: true,
                    selected: position == selected,
                    excludeSemantics: true,
                    label:
                        '${spokenMusic(position.majorLabel)} major, '
                        '${signatureSize(position.key.signatureCount)}',
                    onTap: () => onSelected(position),
                    child: Material(
                      key: ValueKey('fifths-$i'),
                      shape: const CircleBorder(),
                      color: position == selected
                          ? scheme.primaryContainer
                          : scheme.surfaceContainerHighest,
                      child: InkWell(
                        customBorder: const CircleBorder(),
                        onTap: () => onSelected(position),
                        child: Padding(
                          padding: const EdgeInsets.all(5),
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  position.majorLabel,
                                  style: text.titleMedium,
                                ),
                                Text(
                                  position.minorLabel,
                                  style: text.bodySmall,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}
