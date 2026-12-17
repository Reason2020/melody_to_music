// M11 step A device check (ADR 0011). Developer tool only: records from the
// microphone, shows what came in (measured sample rate, levels, the notes
// pitch_analysis hears), and checks that the piano sounds the same before and
// after a recording. Replaced by Playground → Sing in step D.
import 'dart:async';
import 'dart:io';
import 'dart:isolate';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:audio_engine/audio_engine.dart';
import 'package:material_ui/material_ui.dart';
import 'package:music_theory/music_theory.dart' show Note;
import 'package:pitch_analysis/pitch_analysis.dart';

class MicCheckSection extends StatefulWidget {
  const MicCheckSection({super.key, required this.engine, required this.input});

  final AudioEngine engine;
  final AudioInput input;

  @override
  State<MicCheckSection> createState() => _MicCheckSectionState();
}

class _MicCheckSectionState extends State<MicCheckSection> {
  MicPermission? _permission;
  double _level = 0;
  StreamSubscription<double>? _levelSub;
  final Stopwatch _elapsed = Stopwatch();
  Timer? _ticker;
  Recording? _last;
  String? _stats;
  String? _savedPath;
  String? _error;
  String? _heard;
  bool _busy = false;
  int _take = 0;

  AudioInput get _input => widget.input;

  @override
  void initState() {
    super.initState();
    _levelSub = _input.level.listen((l) {
      if (mounted) setState(() => _level = l);
    });
    unawaited(_refreshPermission());
  }

  @override
  void dispose() {
    _ticker?.cancel();
    unawaited(_levelSub?.cancel());
    unawaited(_input.cancel());
    super.dispose();
  }

  Future<void> _refreshPermission() async {
    final p = await _input.permission();
    if (mounted) setState(() => _permission = p);
  }

  Future<void> _ask() async {
    final p = await _input.requestPermission();
    if (mounted) setState(() => _permission = p);
  }

  Future<void> _openSettings() async {
    if (await _input.openSettings() || !mounted) return;
    setState(
      () => _error =
          'Open System Settings → Privacy & Security → Microphone yourself.',
    );
  }

  Future<void> _record() async {
    if (_busy || _input.isRecording) return;
    widget.engine.stopAll();
    setState(() {
      _busy = true;
      _error = null;
      _stats = null;
      _heard = null;
      _savedPath = null;
    });
    try {
      final opened = Stopwatch()..start();
      await _input.start(onLimitReached: () => unawaited(_stop()));
      opened.stop();
      if (!mounted) return;
      _elapsed
        ..reset()
        ..start();
      _ticker = Timer.periodic(
        const Duration(milliseconds: 100),
        (_) => mounted ? setState(() {}) : null,
      );
      setState(
        () => _stats = 'Microphone opened in ${opened.elapsedMilliseconds} ms',
      );
    } on AudioInputException catch (e) {
      if (mounted) setState(() => _error = e.message);
    } on Object catch (e) {
      if (mounted) setState(() => _error = 'Unexpected: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _stop() async {
    if (!_input.isRecording) return;
    _ticker?.cancel();
    _elapsed.stop();
    final wallClock = _elapsed.elapsed;
    try {
      final closing = Stopwatch()..start();
      final recording = await _input.stop();
      closing.stop();
      if (!mounted) return;
      setState(() {
        _last = recording;
        _level = 0;
        _take++;
        _stats =
            '${describe(recording, closeMs: closing.elapsedMilliseconds)} · '
            '${measuredRate(recording, wallClock)}';
        _heard = 'Analysing…';
      });
      final analysing = Stopwatch()..start();
      final samples = recording.samples;
      final rate = recording.sampleRate;
      final result = await Isolate.run(
        () => const PitchAnalyzer().analyze(samples, rate),
      );
      analysing.stop();
      if (mounted) {
        setState(
          () => _heard = heardText(result, analysing.elapsedMilliseconds),
        );
      }
    } on Object catch (e) {
      if (mounted) setState(() => _error = 'Stop failed: $e');
    }
  }

  Future<void> _save() async {
    final recording = _last;
    if (recording == null) return;
    final file = File(
      '${Directory.systemTemp.path}/mtm_take_${DateTime.now().millisecondsSinceEpoch}.wav',
    );
    await file.writeAsBytes(wavBytes(recording));
    if (mounted) setState(() => _savedPath = file.path);
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final recording = _input.isRecording;
    final permission = _permission;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Mic check (M11 step A)', style: text.titleSmall),
        const SizedBox(height: 4),
        Text('Permission: ${permission?.name ?? '…'}'),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            OutlinedButton(
              onPressed: () => widget.engine.playNotes(const [60]),
              child: const Text('Piano C4'),
            ),
            OutlinedButton(
              onPressed: () => widget.engine.playNotes(const [69]),
              child: const Text('Piano A4'),
            ),
            if (permission != MicPermission.granted)
              OutlinedButton(
                onPressed: _ask,
                child: const Text('Ask permission'),
              ),
            if (permission == MicPermission.permanentlyDenied)
              OutlinedButton(
                onPressed: () => unawaited(_openSettings()),
                child: const Text('Open Settings'),
              ),
            FilledButton(
              onPressed: _busy ? null : (recording ? _stop : _record),
              child: Text(recording ? 'Stop' : 'Record (max 15 s)'),
            ),
            OutlinedButton(
              onPressed: _last == null || recording ? null : _save,
              child: const Text('Save WAV'),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Semantics(
          label: 'Input level',
          value: '${(_level * 100).round()} percent',
          child: LinearProgressIndicator(value: _level, minHeight: 10),
        ),
        if (recording)
          Text(
            'Recording… ${(_elapsed.elapsedMilliseconds / 1000).toStringAsFixed(1)} s',
          ),
        if (_error != null)
          Text(
            _error!,
            style: TextStyle(color: Theme.of(context).colorScheme.error),
          ),
        if (_stats != null) Text('Take $_take · $_stats'),
        if (_heard != null) Text('Heard: $_heard'),
        if (_savedPath != null) SelectableText('Saved: $_savedPath'),
        const SizedBox(height: 8),
        Text(
          'Check: play C4, record a few seconds of singing, stop, then play C4 '
          'again. The piano should sound as loud as before, from the speaker '
          '(not the earpiece). Try with the silent switch on and off, and with '
          'headphones. Peak near 0 dBFS or clipped samples mean too loud. '
          'Sample rate: "measured" should match "at … Hz" within about 2 %; '
          'if not, every pitch would be wrong. Pitch: hum or play an A4 from '
          'another device and check it is heard as A4 with small cents.',
          style: text.bodySmall,
        ),
      ],
    );
  }
}

String _db(double amplitude) => amplitude <= 0
    ? '−∞'
    : (20 * math.log(amplitude) / math.ln10).toStringAsFixed(1);

/// Summary of a recording for the device check.
String describe(Recording r, {required int closeMs}) {
  final s = r.samples;
  if (s.isEmpty) return 'empty recording (stopped in $closeMs ms)';
  var peak = 0.0, sum = 0.0, sumSq = 0.0, clipped = 0;
  for (final x in s) {
    final a = x.abs();
    if (a > peak) peak = a;
    if (a >= 0.999) clipped++;
    sum += x;
    sumSq += x * x;
  }
  final rms = math.sqrt(sumSq / s.length);
  return '${(r.length.inMilliseconds / 1000).toStringAsFixed(2)} s at '
      '${r.sampleRate} Hz · peak ${_db(peak)} dBFS · RMS ${_db(rms)} dBFS · '
      'clipped $clipped · DC ${(sum / s.length).toStringAsFixed(4)} · '
      'stopped in $closeMs ms';
}

/// The sample rate the device really delivered, estimated from the number of
/// samples and the wall-clock recording time. A device that ignores the
/// requested rate shows up here (48 kHz labelled 44.1 kHz would make every
/// pitch about 147 cents sharp).
String measuredRate(Recording r, Duration wallClock) {
  if (wallClock.inMilliseconds < 500) return 'measured rate: too short to tell';
  final rate = r.samples.length * 1000000 / wallClock.inMicroseconds;
  return 'measured ≈ ${rate.round()} Hz';
}

/// What pitch_analysis heard, as note names (sharp spellings: a dev view, not
/// the learner's key) with cents and times.
String heardText(PitchAnalysis result, int analysisMs) {
  final notes = [
    for (final n in result.notes)
      '${Note.fromMidi(n.midi).displayNameWithOctave} '
          '${n.cents >= 0 ? '+' : '−'}${n.cents.abs().round()}c '
          '(${(n.start.inMilliseconds / 1000).toStringAsFixed(2)}–'
          '${(n.end.inMilliseconds / 1000).toStringAsFixed(2)} s)',
  ];
  final tuning = result.tuningOffsetCents.round();
  return '${result.verdict.name}, tuning '
      '${tuning < 0 ? '−' : ''}${tuning.abs()}c, analysed in $analysisMs ms'
      '${notes.isEmpty ? '' : ': ${notes.join(', ')}'}';
}

/// A 16-bit mono WAV file of [r], for keeping test recordings.
Uint8List wavBytes(Recording r) {
  final n = r.samples.length;
  final data = ByteData(44 + n * 2);
  void ascii(int offset, String s) {
    for (var i = 0; i < s.length; i++) {
      data.setUint8(offset + i, s.codeUnitAt(i));
    }
  }

  ascii(0, 'RIFF');
  data.setUint32(4, 36 + n * 2, Endian.little);
  ascii(8, 'WAVE');
  ascii(12, 'fmt ');
  data
    ..setUint32(16, 16, Endian.little)
    ..setUint16(20, 1, Endian.little) // PCM
    ..setUint16(22, 1, Endian.little) // mono
    ..setUint32(24, r.sampleRate, Endian.little)
    ..setUint32(28, r.sampleRate * 2, Endian.little)
    ..setUint16(32, 2, Endian.little)
    ..setUint16(34, 16, Endian.little);
  ascii(36, 'data');
  data.setUint32(40, n * 2, Endian.little);
  for (var i = 0; i < n; i++) {
    final v = (r.samples[i] * 32768).round().clamp(-32768, 32767);
    data.setInt16(44 + i * 2, v, Endian.little);
  }
  return data.buffer.asUint8List();
}
