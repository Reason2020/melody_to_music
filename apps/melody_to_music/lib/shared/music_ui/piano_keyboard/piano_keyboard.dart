import 'package:flutter/foundation.dart' show mapEquals, setEquals;
import 'package:flutter/semantics.dart' show OrdinalSortKey;
import 'package:material_ui/material_ui.dart';

import 'keyboard_layout.dart';

/// How a key is marked on the keyboard (selected note, scale member, …).
@immutable
class KeyHighlight {
  const KeyHighlight({required this.color, this.badge});

  final Color color;

  /// Short text drawn on the key, e.g. a step number.
  final String? badge;

  @override
  bool operator ==(Object other) =>
      other is KeyHighlight && other.color == color && other.badge == badge;

  @override
  int get hashCode => Object.hash(color, badge);
}

/// Fixed piano colours: a keyboard should look like a keyboard in both light
/// and dark themes.
abstract final class PianoColors {
  static const Color white = Color(0xFFFAF7F0);
  static const Color black = Color(0xFF1C1B1F);
  static const Color border = Color(0xFF8A8A8A);
  static const Color whiteLabel = Color(0xFF5F5F5F);
  static const Color blackLabel = Color(0xFFE8E8E8);
}

/// An interactive piano keyboard.
///
/// - Multi-touch: each finger plays its own key.
/// - Sliding a finger across keys plays each key it reaches (glissando),
///   with hysteresis at key edges (see [KeyboardLayout.stillOn]).
/// - Raw pointer events are used instead of tap gestures, which wait to rule
///   out other gestures and would add latency.
///
/// [onKeyDown] fires for every new press (also when a second finger presses a
/// key that is already down); [onKeyUp] fires when the last finger leaves a
/// key.
class PianoKeyboard extends StatefulWidget {
  const PianoKeyboard({
    super.key,
    required this.firstMidi,
    required this.lastMidi,
    required this.onKeyDown,
    required this.onKeyUp,
    this.highlights = const {},
    this.labelFor,
    this.pressedColor,
  });

  final int firstMidi;
  final int lastMidi;
  final ValueChanged<int> onKeyDown;
  final ValueChanged<int> onKeyUp;
  final Map<int, KeyHighlight> highlights;

  /// Text printed at the bottom of a key, or null for none.
  final String? Function(int midi)? labelFor;

  /// Colour of a key while it is held. Defaults to the theme's primary colour.
  final Color? pressedColor;

  @override
  State<PianoKeyboard> createState() => _PianoKeyboardState();
}

class _PianoKeyboardState extends State<PianoKeyboard> {
  /// Which key each active pointer is on.
  final Map<int, int> _pointers = {};

  Set<int> get _pressed => _pointers.values.toSet();

  void _down(int pointer, int? midi) {
    if (midi == null) return;
    setState(() => _pointers[pointer] = midi);
    widget.onKeyDown(midi);
  }

  void _up(int pointer) {
    final midi = _pointers.remove(pointer);
    if (midi == null) return;
    setState(() {});
    if (!_pointers.containsValue(midi)) widget.onKeyUp(midi);
  }

  void _move(int pointer, Offset position, KeyboardLayout layout) {
    final current = _pointers[pointer];
    final midi = layout.keyAt(position);
    if (current == midi) return;
    // Hysteresis: only move to another key once clearly inside it.
    if (current != null && layout.stillOn(current, position)) return;
    _up(pointer);
    _down(pointer, midi);
  }

  @override
  Widget build(BuildContext context) {
    final pressedColor =
        widget.pressedColor ?? Theme.of(context).colorScheme.primary;
    return LayoutBuilder(
      builder: (context, constraints) {
        final layout = KeyboardLayout(
          firstMidi: widget.firstMidi,
          lastMidi: widget.lastMidi,
          size: constraints.biggest,
        );
        return Listener(
          behavior: HitTestBehavior.opaque,
          onPointerDown: (e) => _down(e.pointer, layout.keyAt(e.localPosition)),
          onPointerMove: (e) => _move(e.pointer, e.localPosition, layout),
          onPointerUp: (e) => _up(e.pointer),
          onPointerCancel: (e) => _up(e.pointer),
          child: Stack(
            children: [
              Positioned.fill(
                child: CustomPaint(
                  painter: _KeyboardPainter(
                    layout: layout,
                    pressed: _pressed,
                    pressedColor: pressedColor,
                    highlights: widget.highlights,
                    labelFor: widget.labelFor,
                  ),
                ),
              ),
              // Accessibility: one semantic node per key.
              // Without labels (e.g. "find the key" exercises) keys are
              // named by colour and position, which does not give the answer.
              for (final key in [...layout.whiteKeys, ...layout.blackKeys])
                Positioned.fromRect(
                  rect: key.rect,
                  child: Semantics(
                    button: true,
                    sortKey: OrdinalSortKey(key.midi.toDouble()),
                    label:
                        widget.labelFor?.call(key.midi) ??
                        _unlabelledName(layout, key.midi),
                    onTap: () {
                      widget.onKeyDown(key.midi);
                      widget.onKeyUp(key.midi);
                    },
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

/// "white key 3 of 15" / "black key 2 of 10", counted from the left.
String _unlabelledName(KeyboardLayout layout, int midi) {
  final black = KeyboardLayout.isBlackKey(midi);
  final keys = black ? layout.blackKeys : layout.whiteKeys;
  final position = keys.indexWhere((k) => k.midi == midi) + 1;
  return '${black ? 'black' : 'white'} key $position of ${keys.length}';
}

class _KeyboardPainter extends CustomPainter {
  _KeyboardPainter({
    required this.layout,
    required this.pressed,
    required this.pressedColor,
    required this.highlights,
    required this.labelFor,
  });

  final KeyboardLayout layout;
  final Set<int> pressed;
  final Color pressedColor;
  final Map<int, KeyHighlight> highlights;
  final String? Function(int midi)? labelFor;

  @override
  void paint(Canvas canvas, Size size) {
    final border = Paint()
      ..color = PianoColors.border
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    for (final key in layout.whiteKeys) {
      final rrect = RRect.fromRectAndCorners(
        key.rect.deflate(0.5),
        bottomLeft: const Radius.circular(4),
        bottomRight: const Radius.circular(4),
      );
      canvas
        ..drawRRect(rrect, Paint()..color = _fill(key))
        ..drawRRect(rrect, border);
      _paintText(canvas, key);
    }
    final blackOutline = Paint()
      ..color = PianoColors.black
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    for (final key in layout.blackKeys) {
      final rrect = RRect.fromRectAndCorners(
        key.rect,
        bottomLeft: const Radius.circular(3),
        bottomRight: const Radius.circular(3),
      );
      // The dark outline keeps a highlighted black key distinct from
      // highlighted white keys next to it.
      canvas
        ..drawRRect(rrect, Paint()..color = _fill(key))
        ..drawRRect(rrect.deflate(1), blackOutline);
      _paintText(canvas, key);
    }
  }

  Color _fill(KeyGeometry key) {
    if (pressed.contains(key.midi)) return pressedColor;
    final highlight = highlights[key.midi];
    if (highlight != null) return highlight.color;
    return key.isBlack ? PianoColors.black : PianoColors.white;
  }

  void _paintText(Canvas canvas, KeyGeometry key) {
    final coloured =
        pressed.contains(key.midi) || highlights.containsKey(key.midi);
    final textColor = coloured
        ? (_fill(key).computeLuminance() > 0.5 ? Colors.black : Colors.white)
        : (key.isBlack ? PianoColors.blackLabel : PianoColors.whiteLabel);
    final fontSize = (key.rect.width * (key.isBlack ? 0.42 : 0.32)).clamp(
      8.0,
      16.0,
    );

    final label = labelFor?.call(key.midi);
    if (label != null) {
      _drawCentered(
        canvas,
        label,
        TextStyle(color: textColor, fontSize: fontSize),
        key.rect.width,
        Offset(key.rect.left, key.rect.bottom - fontSize * 1.8),
      );
    }
    final badge = highlights[key.midi]?.badge;
    if (badge != null) {
      _drawCentered(
        canvas,
        badge,
        TextStyle(
          color: textColor,
          fontSize: fontSize * 1.1,
          fontWeight: FontWeight.bold,
        ),
        key.rect.width,
        Offset(
          key.rect.left,
          key.rect.top + key.rect.height * (key.isBlack ? 0.15 : 0.68),
        ),
      );
    }
  }

  void _drawCentered(
    Canvas canvas,
    String text,
    TextStyle style,
    double width,
    Offset topLeft,
  ) {
    final painter = TextPainter(
      text: TextSpan(text: text, style: style),
      textAlign: TextAlign.center,
      textDirection: TextDirection.ltr,
      maxLines: 1,
    )..layout(minWidth: width, maxWidth: width);
    painter.paint(canvas, topLeft);
    painter.dispose();
  }

  @override
  bool shouldRepaint(_KeyboardPainter old) =>
      old.layout.size != layout.size ||
      old.layout.firstMidi != layout.firstMidi ||
      old.layout.lastMidi != layout.lastMidi ||
      !setEquals(old.pressed, pressed) ||
      old.pressedColor != pressedColor ||
      !mapEquals(old.highlights, highlights) ||
      old.labelFor != labelFor;
}
