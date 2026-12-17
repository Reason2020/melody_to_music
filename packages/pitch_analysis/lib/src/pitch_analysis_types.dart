import 'dart:collection';

/// Settings for [PitchAnalyzer]. The defaults follow ADR 0011.
///
/// Checked by [PitchAnalyzer.analyze], which throws [ArgumentError] for
/// invalid values in every build mode (an assert here would be off in
/// release builds).
final class PitchAnalysisSettings {
  const PitchAnalysisSettings({
    this.minHz = 70,
    this.maxHz = 1000,
    this.analysisRate = 16000,
    this.hop = const Duration(milliseconds: 10),
    this.minNoteLength = const Duration(milliseconds: 80),
  });

  /// Lowest pitch searched (about D♭2; below a bass's low E2 at 82 Hz).
  final double minHz;

  /// Highest pitch searched: 1000 Hz, just below C6 (1046.5 Hz), so the
  /// range ends at B5. A pitch above it gives no note (never one folded
  /// down an octave). Must be at most analysisRate / 8 and at most 2500 Hz
  /// (the pitch tracker's pre-filter); [PitchAnalyzer.analyze] checks.
  final double maxHz;

  /// Input is downsampled to this rate before analysis.
  final int analysisRate;

  /// Time between pitch frames.
  final Duration hop;

  /// Shorter notes are dropped as blips (scoops, consonants).
  final Duration minNoteLength;
}

/// One sung note.
final class SungNote {
  const SungNote({
    required this.midi,
    required this.cents,
    required this.start,
    required this.end,
    required this.confidence,
  });

  /// The note it was heard as: equal temperament, A4 = 440 Hz = MIDI 69,
  /// after allowing for the phrase's [PitchAnalysis.tuningOffsetCents].
  final int midi;

  /// How far the sung pitch (the note's steady part) was from [midi] in
  /// equal temperament at A4 = 440 Hz: negative is flat. Usually −50…50, but
  /// can go beyond when the phrase's tuning offset moved the rounding.
  final double cents;

  /// When the note starts and ends, from the start of the recording.
  final Duration start;
  final Duration end;

  /// 0–1: how sure the analysis is that this was one sung note at [midi].
  final double confidence;

  /// The sung pitch as a fractional MIDI number (e.g. 60.25).
  double get sungMidi => midi + cents / 100;

  @override
  bool operator ==(Object other) =>
      other is SungNote &&
      other.midi == midi &&
      other.cents == cents &&
      other.start == start &&
      other.end == end &&
      other.confidence == confidence;

  @override
  int get hashCode => Object.hash(midi, cents, start, end, confidence);

  @override
  String toString() =>
      'SungNote($midi ${cents >= 0 ? '+' : ''}${cents.toStringAsFixed(1)}c, '
      '${start.inMilliseconds}–${end.inMilliseconds} ms, '
      'conf ${confidence.toStringAsFixed(2)})';
}

/// The pitch curve, one value per [hop], for drawing and debugging.
final class F0Track {
  F0Track({
    required this.hop,
    required List<double?> hz,
    required List<double> voicedProbability,
  }) : assert(hz.length == voicedProbability.length, 'lengths differ'),
       hz = UnmodifiableListView(hz),
       voicedProbability = UnmodifiableListView(voicedProbability);

  /// Time between frames; frame `i` is centred at `hop * i`.
  final Duration hop;

  /// Pitch in Hz, or null where the frame is not sung (silence, breath,
  /// consonants, noise).
  final List<double?> hz;

  /// 0–1 per frame: how likely the frame is sung (pitched).
  final List<double> voicedProbability;

  int get length => hz.length;
}

/// Whether the result is usable, and if not, why: the app turns each value
/// into a friendly tip.
enum AnalysisVerdict {
  /// Notes were found.
  ok,

  /// Under 100 ms of audio: nothing to analyse.
  tooShort,

  /// The loudest part is below about −45 dBFS: sing closer or louder.
  tooQuiet,

  /// Loud enough, but no sung notes were found (speech, noise, clapping).
  nothingSung,

  /// Background noise is too strong to trust the pitches: no notes are
  /// returned rather than wrong ones.
  tooNoisy,
}

/// The result of [PitchAnalyzer.analyze].
final class PitchAnalysis {
  PitchAnalysis({
    required List<SungNote> notes,
    required this.track,
    required this.tuningOffsetCents,
    required this.verdict,
  }) : notes = List.unmodifiable(notes);

  /// Notes in time order, not overlapping. Empty unless [verdict] is ok.
  final List<SungNote> notes;

  final F0Track track;

  /// How far the whole phrase sat from A4 = 440 Hz equal temperament, in
  /// cents (−50…50; negative is flat). Used to round each note, so a phrase
  /// sung consistently 30 cents flat is still heard as the right notes.
  ///
  /// Near ±50 cents the choice is a coin toss: a phrase sung about a
  /// quarter-tone off sits halfway between two sets of notes, and a small
  /// change (+49 vs −49 cents) moves **every** note by a semitone. Both
  /// readings are equally valid; [SungNote.cents] shows how far each note
  /// was from the one chosen, so the app can say "between two notes" when
  /// this offset is close to ±50. It is deliberately not capped: capping
  /// would only move the coin toss elsewhere.
  final double tuningOffsetCents;

  final AnalysisVerdict verdict;
}
