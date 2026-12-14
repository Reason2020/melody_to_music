import 'dart:ui';

import 'package:music_theory/music_theory.dart';

/// Position of one key on the keyboard.
final class KeyGeometry {
  const KeyGeometry({
    required this.midi,
    required this.rect,
    required this.isBlack,
  });

  final int midi;
  final Rect rect;
  final bool isBlack;
}

/// Pure geometry of a piano keyboard: where each key is drawn and which key
/// lies under a point. No widgets, so it is unit-testable.
///
/// The range must start and end on white keys, like a real keyboard.
final class KeyboardLayout {
  KeyboardLayout({
    required this.firstMidi,
    required this.lastMidi,
    required this.size,
    this.blackWidthRatio = 0.58,
    this.blackHeightRatio = 0.62,
  }) {
    if (isBlackKey(firstMidi) || isBlackKey(lastMidi)) {
      throw ArgumentError('The keyboard must start and end on white keys.');
    }
    if (lastMidi <= firstMidi) {
      throw ArgumentError('lastMidi must be above firstMidi.');
    }
    final whites = [
      for (var m = firstMidi; m <= lastMidi; m++)
        if (!isBlackKey(m)) m,
    ];
    final whiteWidth = size.width / whites.length;
    whiteKeys = [
      for (final (i, midi) in whites.indexed)
        KeyGeometry(
          midi: midi,
          rect: Rect.fromLTWH(i * whiteWidth, 0, whiteWidth, size.height),
          isBlack: false,
        ),
    ];
    final blackWidth = whiteWidth * blackWidthRatio;
    blackKeys = [
      for (var m = firstMidi; m <= lastMidi; m++)
        if (isBlackKey(m))
          KeyGeometry(
            midi: m,
            // Centred on the boundary after the white key just below it.
            rect: Rect.fromLTWH(
              (whites.indexOf(m - 1) + 1) * whiteWidth - blackWidth / 2,
              0,
              blackWidth,
              size.height * blackHeightRatio,
            ),
            isBlack: true,
          ),
    ];
  }

  final int firstMidi;
  final int lastMidi;
  final Size size;
  final double blackWidthRatio;
  final double blackHeightRatio;

  late final List<KeyGeometry> whiteKeys;
  late final List<KeyGeometry> blackKeys;

  static bool isBlackKey(int midi) => PitchClass(midi).isBlackKey;

  /// The key under [point]. Black keys sit on top of white keys, so they win.
  int? keyAt(Offset point) {
    for (final key in blackKeys) {
      if (key.rect.contains(point)) return key.midi;
    }
    for (final key in whiteKeys) {
      if (key.rect.contains(point)) return key.midi;
    }
    return null;
  }

  /// How far (in pixels) a sliding finger must move past a key's edge before
  /// it counts as being on the next key.
  double get slideHysteresis => whiteKeys.first.rect.width * 0.15;

  /// Whether a finger that is on [midi] should stay there at [point]: true if
  /// the point, or a point within [slideHysteresis] of it, is still on [midi].
  ///
  /// Without this, a finger resting on the edge between two keys flips
  /// between them on tiny movements, restarting both notes many times a
  /// second, which sounds like crackling.
  bool stillOn(int midi, Offset point) {
    final m = slideHysteresis;
    for (final offset in [
      Offset.zero,
      Offset(m, 0),
      Offset(-m, 0),
      Offset(0, m),
      Offset(0, -m),
    ]) {
      if (keyAt(point + offset) == midi) return true;
    }
    return false;
  }

  KeyGeometry geometryOf(int midi) =>
      (isBlackKey(midi) ? blackKeys : whiteKeys).firstWhere(
        (k) => k.midi == midi,
        orElse: () => throw RangeError.range(midi, firstMidi, lastMidi),
      );
}
