import 'package:audio_engine/audio_engine.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:music_theory/music_theory.dart';

import 'key_sounder.dart';
import 'piano_keyboard/piano_keyboard.dart';

/// A sounding keyboard for use inside scrolling content (lessons).
///
/// Reads the [AudioEngine] from the widget tree. Drags that start on the keys
/// are claimed here, so playing (including glissando) never scrolls the page.
///
/// White keys are never narrower than [minWhiteKeyWidth]: if the keyboard does
/// not fit, it keeps that size and is panned with the scroll bar below it.
class LessonKeyboard extends StatefulWidget {
  const LessonKeyboard({
    super.key,
    required this.firstMidi,
    required this.lastMidi,
    this.showLabels = true,
    this.highlights = const {},
    this.onPlayed,
    this.height = 150,
    this.minWhiteKeyWidth = 36,
  });

  final int firstMidi;
  final int lastMidi;
  final bool showLabels;
  final Map<int, KeyHighlight> highlights;
  final ValueChanged<int>? onPlayed;
  final double height;
  final double minWhiteKeyWidth;

  @override
  State<LessonKeyboard> createState() => _LessonKeyboardState();
}

class _LessonKeyboardState extends State<LessonKeyboard> {
  late final KeySounder _sounder = KeySounder(context.read<AudioEngine>());
  final _pan = ScrollController();

  @override
  void dispose() {
    _sounder.releaseAll();
    _pan.dispose();
    super.dispose();
  }

  static String? _label(int midi) {
    final note = Note.fromMidi(midi);
    if (note.accidental != Accidental.natural) return null;
    return note.letter == NoteLetter.c
        ? note.displayNameWithOctave
        : note.displayName;
  }

  @override
  Widget build(BuildContext context) {
    final keyboard = GestureDetector(
      // Win the drag arena over enclosing scroll views.
      onVerticalDragStart: (_) {},
      onHorizontalDragStart: (_) {},
      child: PianoKeyboard(
        firstMidi: widget.firstMidi,
        lastMidi: widget.lastMidi,
        highlights: widget.highlights,
        labelFor: widget.showLabels ? _label : null,
        onKeyDown: (midi) {
          _sounder.down(midi);
          widget.onPlayed?.call(midi);
        },
        onKeyUp: _sounder.up,
      ),
    );
    final whiteKeys = [
      for (var m = widget.firstMidi; m <= widget.lastMidi; m++)
        if (!PitchClass(m).isBlackKey) m,
    ].length;
    return LayoutBuilder(
      builder: (context, constraints) {
        final needed = whiteKeys * widget.minWhiteKeyWidth;
        if (constraints.maxWidth >= needed) {
          return SizedBox(height: widget.height, child: keyboard);
        }
        // Too narrow: keep keys playable and pan with the scroll bar.
        return Scrollbar(
          controller: _pan,
          thumbVisibility: true,
          trackVisibility: true,
          interactive: true,
          thickness: 10,
          child: SingleChildScrollView(
            controller: _pan,
            scrollDirection: Axis.horizontal,
            child: Padding(
              // Room for the scroll bar, so it never covers the keys.
              padding: const EdgeInsets.only(bottom: 16),
              child: SizedBox(
                width: needed,
                height: widget.height,
                child: keyboard,
              ),
            ),
          ),
        );
      },
    );
  }
}
