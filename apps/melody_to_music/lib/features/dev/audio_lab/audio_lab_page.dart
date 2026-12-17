// M2 audio test bench. Developer tool only: it exists to measure and listen to
// the audio engine, and is replaced by the real keyboard and players from M3.
import 'dart:async';
import 'dart:io';

import 'package:audio_engine/audio_engine.dart';
import 'package:material_ui/material_ui.dart';
import 'package:music_theory/music_theory.dart';

import '../../../shared/music_ui/piano_keyboard/piano_keyboard.dart';
import 'mic_check_section.dart';

class AudioLabPage extends StatefulWidget {
  const AudioLabPage({super.key, required this.engine, required this.input});

  final AudioEngine engine;

  /// Microphone, for the M11 mic check.
  final AudioInput input;

  @override
  State<AudioLabPage> createState() => _AudioLabPageState();
}

class _AudioLabPageState extends State<AudioLabPage> {
  String _status = 'Loading piano…';
  Duration? _loadTime;
  int? _rssMb;
  final List<int> _triggerMicros = [];
  final Map<int, VoiceId> _voices = {};
  ScheduledPlayback? _playback;
  Timer? _timerSequence;

  AudioEngine get _engine => widget.engine;

  @override
  void initState() {
    super.initState();
    unawaited(_init());
  }

  Future<void> _init() async {
    final stopwatch = Stopwatch()..start();
    try {
      await _engine.initialize();
      if (!mounted) return;
      setState(() {
        _status = 'Ready';
        _loadTime = stopwatch.elapsed;
        _rssMb = ProcessInfo.currentRss ~/ (1024 * 1024);
      });
    } on Object catch (e) {
      if (mounted) setState(() => _status = 'Failed: $e');
    }
  }

  @override
  void dispose() {
    _timerSequence?.cancel();
    _engine.stopAll();
    super.dispose();
  }

  VoiceId _timedNoteOn(int midi) {
    final sw = Stopwatch()..start();
    final voice = _engine.noteOn(midi);
    sw.stop();
    setState(() {
      _triggerMicros.add(sw.elapsedMicroseconds);
      if (_triggerMicros.length > 50) _triggerMicros.removeAt(0);
    });
    return voice;
  }

  static List<int> _midis(String notes) =>
      notes.split(' ').map((n) => Note.parse(n).midi).toList();

  void _scheduledScale() {
    _stop();
    const beat = Duration(milliseconds: 250); // eighth notes at 120 bpm
    final scale = _midis('C4 D4 E4 F4 G4 A4 B4 C5 B4 A4 G4 F4 E4 D4 C4');
    _playback = _engine.schedule([
      for (final (i, midi) in scale.indexed)
        ScheduledNote(midi: midi, offset: beat * i, duration: beat),
    ]);
  }

  void _timerScale() {
    _stop();
    final scale = _midis('C4 D4 E4 F4 G4 A4 B4 C5 B4 A4 G4 F4 E4 D4 C4');
    var i = 0;
    _timerSequence = Timer.periodic(const Duration(milliseconds: 250), (t) {
      if (i >= scale.length) {
        t.cancel();
        return;
      }
      final voice = _engine.noteOn(scale[i++]);
      Timer(const Duration(milliseconds: 250), () => _engine.noteOff(voice));
    });
  }

  void _progression() {
    _stop();
    const bar = Duration(milliseconds: 1200);
    final chords = [
      _midis('C3 C4 E4 G4'),
      _midis('F2 C4 F4 A4'),
      _midis('G2 B3 D4 G4'),
      _midis('C3 C4 E4 G4'),
    ];
    _playback = _engine.schedule([
      for (final (i, chord) in chords.indexed)
        for (final midi in chord)
          ScheduledNote(midi: midi, offset: bar * i, duration: bar),
    ]);
  }

  void _metronome() {
    _stop();
    _playback = _engine.scheduleClicks(
      count: 8,
      interval: const Duration(milliseconds: 600), // 100 bpm
    );
  }

  void _stop() {
    _timerSequence?.cancel();
    _playback?.cancel();
    _playback = null;
  }

  @override
  Widget build(BuildContext context) {
    final ready = _engine.isReady;
    final triggers = [..._triggerMicros]..sort();
    final text = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Audio Lab (M2)')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text('Status: $_status', style: text.titleMedium),
          if (_loadTime != null)
            Text(
              'Load: ${_loadTime!.inMilliseconds} ms · '
              'process memory: ${_rssMb ?? '?'} MB',
            ),
          if (triggers.isNotEmpty)
            Text(
              'noteOn() call cost: median ${triggers[triggers.length ~/ 2]} µs, '
              'max ${triggers.last} µs (n=${triggers.length})',
            ),
          const SizedBox(height: 16),
          Text('Keyboard (C4–B5), multi-touch', style: text.titleSmall),
          const SizedBox(height: 8),
          if (ready)
            SizedBox(
              height: 140,
              child: PianoKeyboard(
                firstMidi: 60,
                lastMidi: 83,
                onKeyDown: (midi) => _voices[midi] = _timedNoteOn(midi),
                onKeyUp: (midi) {
                  final voice = _voices.remove(midi);
                  if (voice != null) _engine.noteOff(voice);
                },
                labelFor: (midi) => Note.fromMidi(midi).displayName,
              ),
            ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              FilledButton(
                onPressed: ready
                    ? () => _engine.playNotes(_midis('C4 E4 G4'))
                    : null,
                child: const Text('C major triad'),
              ),
              FilledButton(
                onPressed: ready
                    ? () => _engine.playNotes(
                        _midis('C2 G2 C3 E3 G3 C4 E4 G4 C5 E5'),
                      )
                    : null,
                child: const Text('10-note chord'),
              ),
              FilledButton(
                onPressed: ready ? _scheduledScale : null,
                child: const Text('Scale: scheduled'),
              ),
              OutlinedButton(
                onPressed: ready ? _timerScale : null,
                child: const Text('Scale: Dart Timer'),
              ),
              FilledButton(
                onPressed: ready ? _progression : null,
                child: const Text('I–IV–V–I'),
              ),
              FilledButton(
                onPressed: ready ? _metronome : null,
                child: const Text('Metronome 2 bars'),
              ),
              OutlinedButton(onPressed: _stop, child: const Text('Stop')),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            'Listen for: delay between touch and sound, clicks or crackles, '
            'whether all chord notes start together, and whether the '
            'scheduled scale is steadier than the Dart Timer one.',
            style: text.bodySmall,
          ),
          const Divider(height: 32),
          if (ready) MicCheckSection(engine: _engine, input: widget.input),
        ],
      ),
    );
  }
}
