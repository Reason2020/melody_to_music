import 'dart:typed_data';

import 'package:audio_engine/audio_engine.dart';
import 'package:audio_engine/src/record/record_audio_input.dart';
import 'package:flutter_test/flutter_test.dart';

Uint8List _pcm(List<int> samples) {
  final data = ByteData(samples.length * 2);
  for (final (i, s) in samples.indexed) {
    data.setInt16(i * 2, s, Endian.little);
  }
  return data.buffer.asUint8List();
}

void main() {
  group('pcm16ToFloat', () {
    test('maps the 16-bit range to −1…1, little-endian', () {
      final out = pcm16ToFloat(_pcm([0, 16384, -16384, 32767, -32768]));
      expect(out, [0, 0.5, -0.5, closeTo(1, 1e-4), -1]);
    });

    test('ignores a trailing half sample', () {
      final bytes = Uint8List.fromList([
        ..._pcm([16384]),
        0x7f,
      ]);
      expect(pcm16ToFloat(bytes), [0.5]);
    });

    test('empty input gives no samples', () {
      expect(pcm16ToFloat(Uint8List(0)), isEmpty);
    });
  });

  group('levelOf', () {
    test('silence is 0', () {
      expect(levelOf(_pcm(List.filled(64, 0))), 0);
      expect(levelOf(Uint8List(0)), 0);
    });

    test('full-scale square wave is 1', () {
      expect(
        levelOf(_pcm([for (var i = 0; i < 64; i++) i.isEven ? 32767 : -32768])),
        closeTo(1, 1e-3),
      );
    });

    test('−30 dBFS is half way', () {
      // RMS of a constant signal is its value; 10^(−30/20) ≈ 0.0316.
      expect(levelOf(_pcm(List.filled(64, 1036))), closeTo(0.5, 0.01));
    });

    test('below −60 dBFS clamps to 0', () {
      expect(levelOf(_pcm(List.filled(64, 10))), 0);
    });
  });

  test('Recording length follows the sample rate', () {
    final r = Recording(samples: Float32List(22050), sampleRate: 44100);
    expect(r.length, const Duration(milliseconds: 500));
  });
}
