/// Shared checks for the `pitch_analysis` acceptance tests: run the public
/// analyzer on a [Phrase] and compare its notes with the ground truth.
///
/// Tolerances (M11 acceptance criteria, docs/milestones/M11-singing-input.md):
/// - pitch of steady synthetic tones: ±10 cents (criterion 1);
/// - onsets: ±50 ms (criterion 5; the usual note-onset tolerance in singing
///   transcription evaluation, Molina et al. ISMIR 2014);
/// - offsets: within max(50 ms, 20 % of the note's length), the offset rule
///   of the same evaluation (MIREX / Molina et al. 2014). Offsets are not in
///   the M11 criteria; this is the "reasonable" bound the tests use.
library;

import 'package:pitch_analysis/pitch_analysis.dart';
import 'package:test/test.dart';

import 'signals.dart';

/// Every input sample rate the tests exercise (8 kHz telephone-quality,
/// 16 kHz analysis rate, 44.1 kHz and 48 kHz typical device rates).
const inputRates = [8000, 16000, 44100, 48000];

/// Pitch tolerance for steady synthetic tones (criterion 1).
const steadyCentsTolerance = 10.0;

/// Onset tolerance (criterion 5's matching rule).
const onsetTolerance = Duration(milliseconds: 50);

/// Analyses [phrase] with the default settings (ADR 0011).
PitchAnalysis analyzePhrase(
  Phrase phrase, {
  PitchAnalysisSettings settings = const PitchAnalysisSettings(),
}) =>
    PitchAnalyzer(settings: settings)
        .analyze(phrase.samples, phrase.sampleRate);

/// A one-line summary of [result] for failure messages.
String describe(PitchAnalysis result) =>
    '${result.verdict.name}, tuning '
    '${result.tuningOffsetCents.toStringAsFixed(1)}c, notes ${result.notes}';

/// Pitch error of [note] against [expected], in cents (positive = sharp).
double centsError(SungNote note, ExpectedNote expected) =>
    (note.sungMidi - expected.steadyMidi) * 100;

/// Offset tolerance for [expected]: max(50 ms, 20 % of its length).
Duration offsetToleranceFor(ExpectedNote expected) {
  final fifth = expected.duration * 0.2;
  return fifth > onsetTolerance ? fifth : onsetTolerance;
}

/// Expects the result to be [AnalysisVerdict.ok] with exactly the notes of
/// [expected], in order: the same MIDI numbers, each pitch within
/// [centsTolerance] of the true steady pitch (`null` skips the cents check),
/// onsets within [onsetTolerance] (or, with [allowScoopOnset], anywhere from
/// the start of the scoop to 50 ms after the steady pitch begins), and, if
/// [checkOffsets], offsets within [offsetToleranceFor].
void expectNotes(
  PitchAnalysis result,
  List<ExpectedNote> expected, {
  double? centsTolerance = steadyCentsTolerance,
  bool checkOnsets = true,
  bool allowScoopOnset = false,
  bool checkOffsets = false,
}) {
  final summary = describe(result);
  expect(result.verdict, AnalysisVerdict.ok, reason: summary);
  expect(
    result.notes.map((n) => n.midi).toList(),
    expected.map((e) => e.midi).toList(),
    reason: 'MIDI numbers; $summary',
  );
  for (var i = 0; i < expected.length; i++) {
    final note = result.notes[i];
    final truth = expected[i];
    final which = 'note $i ($truth): got $note';
    if (centsTolerance != null) {
      expect(
        centsError(note, truth).abs(),
        lessThanOrEqualTo(centsTolerance),
        reason: 'pitch error in cents, $which',
      );
    }
    if (checkOnsets) {
      final earliest = truth.start - onsetTolerance;
      final latest =
          (allowScoopOnset ? truth.steadyStart : truth.start) + onsetTolerance;
      expect(
        note.start >= earliest && note.start <= latest,
        isTrue,
        reason: 'onset outside $earliest…$latest, $which',
      );
    }
    if (checkOffsets) {
      final tolerance = offsetToleranceFor(truth);
      expect(
        (note.end - truth.end).abs() <= tolerance,
        isTrue,
        reason: 'offset more than $tolerance from ${truth.end}, $which',
      );
    }
  }
}

/// Invariants every result must satisfy, whatever the input (the public
/// contract in `pitch_analysis_types.dart`).
void expectContract(
  PitchAnalysis result, {
  required Duration inputDuration,
  PitchAnalysisSettings settings = const PitchAnalysisSettings(),
}) {
  final summary = describe(result);
  if (result.verdict != AnalysisVerdict.ok) {
    expect(result.notes, isEmpty, reason: 'notes only when ok; $summary');
  }
  expect(result.tuningOffsetCents, inInclusiveRange(-50, 50), reason: summary);
  expect(result.track.hop, settings.hop);
  Duration? previousEnd;
  for (final note in result.notes) {
    expect(note.confidence, inInclusiveRange(0, 1), reason: '$note');
    expect(note.start, greaterThanOrEqualTo(Duration.zero), reason: '$note');
    expect(note.start, lessThan(note.end), reason: '$note');
    expect(note.end, lessThanOrEqualTo(inputDuration), reason: '$note');
    if (previousEnd != null) {
      expect(
        note.start,
        greaterThanOrEqualTo(previousEnd),
        reason: 'notes in time order and not overlapping; $summary',
      );
    }
    previousEnd = note.end;
  }
  final track = result.track;
  expect(track.voicedProbability, hasLength(track.length));
  // Pitches stay in the searched range, allowing a quarter-tone for
  // interpolation between candidates at the edges.
  final lowest = settings.minHz * 0.9715; // −50 cents
  final highest = settings.maxHz * 1.0293; // +50 cents
  for (var i = 0; i < track.length; i++) {
    expect(track.voicedProbability[i], inInclusiveRange(0, 1));
    final hz = track.hz[i];
    if (hz != null) {
      expect(hz, inInclusiveRange(lowest, highest), reason: 'frame $i');
    }
  }
}
