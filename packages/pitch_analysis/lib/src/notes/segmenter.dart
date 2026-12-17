import 'dart:math' as math;
import 'dart:typed_data';

/// A note found by [segmentNotes], in frames. [pitch] is a fractional MIDI
/// number (A4 = 69) from the steady part of the note.
final class NoteSegment {
  const NoteSegment({
    required this.start,
    required this.end,
    required this.pitch,
    required this.confidence,
  });

  /// First frame of the note.
  final int start;

  /// One past the last frame.
  final int end;

  final double pitch;
  final double confidence;

  int get length => end - start;
}

/// Converts Hz to a fractional MIDI number (A4 = 440 Hz = 69).
double hzToMidi(double hz) => 69 + 12 * math.log(hz / 440) / math.ln2;

/// Splits a frame-wise pitch track into notes.
///
/// [midi] is the fractional MIDI pitch per frame (NaN = unvoiced) and
/// [voicedProbability] its voicing probability. The method follows the
/// usual rule-based approach for sung melodies (cf. Molina et al., "Evaluation
/// framework for automatic singing transcription", ISMIR 2014, and the note
/// stage of Tony, Mauch et al. 2015) without a learned model:
///
/// 1. Unvoiced frames always end a note (breaths, consonants, staccato).
/// 2. Inside a voiced run, the pitch is smoothed twice: a 5-frame median
///    (outliers) and a ±[smoothRadius]-frame moving average (≈ 170 ms,
///    which flattens 5–7 Hz vibrato to about ±10 cents of ±50).
/// 3. The smoothed pitch is quantised to semitones relative to
///    [offsetSemitones] with hysteresis ([hysteresis] semitones past the
///    half-way point), and a new semitone must hold for [stableFrames]
///    frames (≈ 50 ms) before it starts a new note. The boundary is placed
///    where the lightly smoothed pitch crosses half-way between the notes.
/// 4. Short pieces (under [minNoteFrames]) and glides (short, wide,
///    one-directional pieces) are not notes of their own. Inside a run they
///    go to the neighbouring steady notes: before the first steady note
///    (a scoop) to that note, after the last (a fall-off) to that note,
///    and between two steady notes the non-steady stretch is split at its
///    midpoint. A run with nothing steady is one note if it has at least
///    [minNoteFrames] frames, otherwise it is dropped.
/// 5. A note's pitch is the mean of its frames within ±0.7 semitone of the
///    note's median, so scoops and falls do not pull it and vibrato averages
///    out.
///
/// Known limit: the same pitch sung twice legato, without any unvoiced gap,
/// stays one note (no energy-based onset detector yet).
List<NoteSegment> segmentNotes(
  Float64List midi,
  Float64List voicedProbability, {
  required int minNoteFrames,
  double offsetSemitones = 0,
  int stableFrames = 5,
  double hysteresis = 0.15,
  int smoothRadius = 8,
  int glideMaxFrames = 20,
}) {
  final notes = <NoteSegment>[];
  final n = midi.length;
  var i = 0;
  while (i < n) {
    if (midi[i].isNaN) {
      i++;
      continue;
    }
    var j = i;
    while (j < n && !midi[j].isNaN) {
      j++;
    }
    notes.addAll(
      _segmentRun(
        midi,
        voicedProbability,
        i,
        j,
        minNoteFrames: minNoteFrames,
        offset: offsetSemitones,
        stableFrames: stableFrames,
        hysteresis: hysteresis,
        smoothRadius: smoothRadius,
        glideMaxFrames: glideMaxFrames,
      ),
    );
    i = j;
  }
  return notes;
}

List<NoteSegment> _segmentRun(
  Float64List midi,
  Float64List voicedP,
  int a,
  int b, {
  required int minNoteFrames,
  required double offset,
  required int stableFrames,
  required double hysteresis,
  required int smoothRadius,
  required int glideMaxFrames,
}) {
  final len = b - a;
  final light = _median5(midi, a, b);
  final heavy = _movingAverage(light, smoothRadius);

  // Step 3: semitone changes on the heavily smoothed pitch.
  final bounds = <int>[0];
  var level = (heavy[0] - offset).round();
  var pendingLevel = level;
  var pendingStart = -1;
  var pendingCount = 0;
  for (var k = 0; k < len; k++) {
    final rel = heavy[k] - offset;
    final candidate = rel.round();
    final far = (rel - level).abs() > 0.5 + hysteresis;
    if (candidate != level && far) {
      if (pendingCount > 0 && candidate == pendingLevel) {
        pendingCount++;
      } else {
        pendingLevel = candidate;
        pendingStart = k;
        pendingCount = 1;
      }
      if (pendingCount >= stableFrames) {
        final boundary = _crossing(
          light,
          from: math.max(bounds.last + 1, pendingStart - smoothRadius - 2),
          to: math.min(len - 1, pendingStart + 2),
          midpoint: (level + pendingLevel) / 2 + offset,
          rising: pendingLevel > level,
          fallback: pendingStart,
        );
        if (boundary > bounds.last) bounds.add(boundary);
        level = pendingLevel;
        pendingCount = 0;
      }
    } else {
      pendingCount = 0;
    }
  }
  bounds.add(len);

  // Step 4: classify pieces as steady or absorbable.
  final pieces = <_Piece>[];
  for (var p = 0; p + 1 < bounds.length; p++) {
    final s = bounds[p];
    final e = bounds[p + 1];
    pieces.add(
      _Piece(
        s,
        e,
        steady:
            e - s >= minNoteFrames && !_isGlide(light, s, e, glideMaxFrames),
      ),
    );
  }
  final steady = pieces.where((p) => p.steady).toList();
  if (steady.isEmpty) {
    if (len < minNoteFrames) return const [];
    return [_note(midi, voicedP, light, a, 0, len, 0, len)];
  }

  final out = <NoteSegment>[];
  for (var k = 0; k < steady.length; k++) {
    final piece = steady[k];
    final start = k == 0 ? 0 : (steady[k - 1].end + piece.start) ~/ 2;
    final end = k == steady.length - 1
        ? len
        : (piece.end + steady[k + 1].start) ~/ 2;
    out.add(_note(midi, voicedP, light, a, start, end, piece.start, piece.end));
  }
  return out;
}

final class _Piece {
  _Piece(this.start, this.end, {required this.steady});
  final int start;
  final int end;
  final bool steady;
}

/// A short, wide, one-directional piece: a scoop, fall or slide.
bool _isGlide(Float64List light, int s, int e, int maxFrames) {
  if (e - s > maxFrames) return false;
  final sorted = Float64List.fromList(light.sublist(s, e))..sort();
  final lo = sorted[(sorted.length * 0.1).floor()];
  final hi = sorted[((sorted.length - 1) * 0.9).ceil()];
  final range = hi - lo;
  if (range < 0.8) return false;
  return (light[e - 1] - light[s]).abs() > 0.6 * range;
}

/// The note over run-relative frames [start, end) whose pitch comes from the
/// steady core [coreStart, coreEnd).
NoteSegment _note(
  Float64List midi,
  Float64List voicedP,
  Float64List light,
  int runStart,
  int start,
  int end,
  int coreStart,
  int coreEnd,
) {
  // The first and last two frames' windows are only partly filled by the
  // note (attack, release, neighbours); leave them out when there is room.
  if (coreEnd - coreStart >= 9) {
    coreStart += 2;
    coreEnd -= 2;
  }
  final core = Float64List.fromList(light.sublist(coreStart, coreEnd))..sort();
  final median = core[core.length ~/ 2];
  var sum = 0.0;
  var count = 0;
  for (var k = coreStart; k < coreEnd; k++) {
    if ((light[k] - median).abs() <= 0.7) {
      sum += midi[runStart + k];
      count++;
    }
  }
  final pitch = count > 0 ? sum / count : median;
  var vp = 0.0;
  var steadyFrames = 0;
  for (var k = start; k < end; k++) {
    vp += voicedP[runStart + k];
    if ((light[k] - pitch).abs() <= 0.5) steadyFrames++;
  }
  final frames = end - start;
  final confidence = (vp / frames) * (0.5 + 0.5 * steadyFrames / frames);
  return NoteSegment(
    start: runStart + start,
    end: runStart + end,
    pitch: pitch,
    confidence: confidence.clamp(0, 1).toDouble(),
  );
}

/// First frame in [from, to] whose pitch is past [midpoint] in the direction
/// of the change; [fallback] if there is none.
int _crossing(
  Float64List light, {
  required int from,
  required int to,
  required double midpoint,
  required bool rising,
  required int fallback,
}) {
  for (var k = from; k <= to; k++) {
    if (rising ? light[k] >= midpoint : light[k] <= midpoint) return k;
  }
  return fallback;
}

/// 5-point median of midi[a, b), shrinking at the edges.
Float64List _median5(Float64List midi, int a, int b) {
  final len = b - a;
  final out = Float64List(len);
  final window = Float64List(5);
  for (var k = 0; k < len; k++) {
    final lo = math.max(0, k - 2);
    final hi = math.min(len - 1, k + 2);
    final count = hi - lo + 1;
    for (var m = 0; m < count; m++) {
      window[m] = midi[a + lo + m];
    }
    final view = Float64List.sublistView(window, 0, count)..sort();
    out[k] = count.isOdd
        ? view[count ~/ 2]
        : (view[count ~/ 2 - 1] + view[count ~/ 2]) / 2;
  }
  return out;
}

/// Centred moving average with radius [r], shrinking at the edges.
Float64List _movingAverage(Float64List x, int r) {
  final len = x.length;
  final prefix = Float64List(len + 1);
  for (var k = 0; k < len; k++) {
    prefix[k + 1] = prefix[k] + x[k];
  }
  final out = Float64List(len);
  for (var k = 0; k < len; k++) {
    final lo = math.max(0, k - r);
    final hi = math.min(len, k + r + 1);
    out[k] = (prefix[hi] - prefix[lo]) / (hi - lo);
  }
  return out;
}
