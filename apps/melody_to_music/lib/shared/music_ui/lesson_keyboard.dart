import 'dart:async';

import 'package:audio_engine/audio_engine.dart';
import 'package:flutter/foundation.dart' show setEquals;
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:music_theory/music_theory.dart';

import 'key_sounder.dart';
import 'piano_keyboard/piano_keyboard.dart';
import 'spoken_music.dart';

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
  void initState() {
    super.initState();
    _scheduleReveal();
  }

  @override
  void didUpdateWidget(LessonKeyboard old) {
    super.didUpdateWidget(old);
    if (!setEquals(
      old.highlights.keys.toSet(),
      widget.highlights.keys.toSet(),
    )) {
      _scheduleReveal();
    }
  }

  @override
  void dispose() {
    _sounder.releaseAll();
    _pan.dispose();
    super.dispose();
  }

  /// When the keyboard pans, scrolls so the marked keys are in view (centred
  /// on them), so a question never marks a key the learner cannot see.
  void _scheduleReveal() {
    if (widget.highlights.isEmpty) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_pan.hasClients) return;
      final position = _pan.position;
      final xs = [
        for (final m in widget.highlights.keys)
          if (m >= widget.firstMidi && m <= widget.lastMidi) _keyCentre(m),
      ];
      if (xs.isEmpty) return;
      final lo = xs.reduce((a, b) => a < b ? a : b);
      final hi = xs.reduce((a, b) => a > b ? a : b);
      final view = position.viewportDimension;
      final visible =
          lo >= position.pixels + 20 && hi <= position.pixels + view - 20;
      if (visible) return;
      final target = ((lo + hi) / 2 - view / 2).clamp(
        0.0,
        position.maxScrollExtent,
      );
      unawaited(
        _pan.animateTo(
          target,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
        ),
      );
    });
  }

  /// Horizontal centre of [midi] at the panned (minimum) key width.
  double _keyCentre(int midi) {
    var whites = 0;
    for (var m = widget.firstMidi; m < midi; m++) {
      if (!PitchClass(m).isBlackKey) whites++;
    }
    final w = widget.minWhiteKeyWidth;
    return PitchClass(midi).isBlackKey ? whites * w : whites * w + w / 2;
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
        semanticLabelFor: widget.showLabels ? spokenKeyName : null,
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
