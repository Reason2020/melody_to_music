import 'package:audio_engine/audio_engine.dart';
import 'package:curriculum/curriculum.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart' hide Interval;
import 'package:music_theory/music_theory.dart';

import '../../../../shared/music_ui/lesson_keyboard.dart';
import '../../../../shared/music_ui/progression_player.dart';
import '../../../../shared/music_ui/progression_strip.dart';

/// The chords of a key: tap one to hear it and see its numeral, symbol,
/// notes, quality and function. Everything comes from the theory engine.
class DiatonicChordsView extends StatefulWidget {
  const DiatonicChordsView(this.block, {super.key});

  final DiatonicChordsBlock block;

  @override
  State<DiatonicChordsView> createState() => _DiatonicChordsViewState();
}

class _DiatonicChordsViewState extends State<DiatonicChordsView> {
  late final MusicalKey _key = widget.block.key.key;
  late final List<RomanNumeral> _numerals = widget.block.sevenths
      ? _key.sevenths
      : _key.triads;
  late final List<Chord> _chords = [for (final n in _numerals) _key.chord(n)];
  late final ProgressionPlayer _player;
  int? _selected;

  @override
  void initState() {
    super.initState();
    _player = ProgressionPlayer(context.read<AudioEngine>(), onStep: (_) {});
  }

  @override
  void dispose() {
    _player.dispose();
    super.dispose();
  }

  void _select(int index) {
    setState(() => _selected = index);
    _player.playChord([for (final n in _chords[index].notes) n.midi]);
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final selected = _selected;
    final chord = selected == null ? null : _chords[selected];
    return Card.outlined(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Chords of ${_key.name}', style: text.titleSmall),
            const SizedBox(height: 8),
            Text(widget.block.caption),
            const SizedBox(height: 8),
            ProgressionStrip(
              numerals: _numerals,
              chords: _chords,
              active: selected,
              onTap: _select,
            ),
            const SizedBox(height: 8),
            LessonKeyboard(
              firstMidi: widget.block.firstMidi,
              lastMidi: widget.block.lastMidi,
              highlights: chord == null
                  ? const {}
                  : voicingHighlights(chord, chord.notes, scheme),
            ),
            if (chord != null) ...[
              const SizedBox(height: 8),
              Text(
                '${_numerals[selected!].symbol} = ${chord.symbol}: '
                '${chordNoteNames(chord)}',
                style: text.titleMedium,
              ),
              const SizedBox(height: 4),
              Text(explainNumeral(_numerals[selected], _key)),
              if (HarmonicFunction.of(_numerals[selected]) != null)
                Text(
                  'Usual function: '
                  '${HarmonicFunction.of(_numerals[selected])!.name}.',
                  style: text.bodySmall,
                ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Progressions to choose from: tap one to hear its chords in turn; the
/// sounding chord is highlighted in the strip and shown on the keyboard.
class ProgressionDemoView extends StatefulWidget {
  const ProgressionDemoView(this.block, {super.key});

  final ProgressionDemoBlock block;

  @override
  State<ProgressionDemoView> createState() => _ProgressionDemoViewState();
}

class _ProgressionDemoViewState extends State<ProgressionDemoView> {
  late final List<Progression> _progressions = [
    for (final ref in widget.block.progressions) ref.progression,
  ];
  late final ProgressionPlayer _player;
  int? _selected;
  int? _step;

  @override
  void initState() {
    super.initState();
    _player = ProgressionPlayer(
      context.read<AudioEngine>(),
      onStep: (step) {
        if (mounted) setState(() => _step = step);
      },
    );
  }

  static const chordLength = Duration(milliseconds: 900);

  @override
  void dispose() {
    _player.dispose();
    super.dispose();
  }

  void _select(int index) {
    setState(() => _selected = index);
    final voiced = voiceProgression(_progressions[index].chords);
    _player.play([
      for (final chord in voiced) [for (final n in chord) n.midi],
    ], chordLength: chordLength);
  }

  String _label(int i) =>
      widget.block.progressions[i].label ?? _progressions[i].symbol;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme;
    final selected = _selected;
    final progression = selected == null ? null : _progressions[selected];
    final chords = progression?.chords ?? const <Chord>[];
    final voiced = progression == null
        ? const <List<Note>>[]
        : voiceProgression(chords);
    final step = _step;
    final cadence = progression == null ? null : cadenceSentence(progression);
    return Card.outlined(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Hear it', style: text.titleSmall),
            const SizedBox(height: 8),
            Text(widget.block.caption),
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (var i = 0; i < _progressions.length; i++)
                  ChoiceChip(
                    label: Text(_label(i)),
                    tooltip:
                        '${_progressions[i].symbol} in '
                        '${_progressions[i].key.name}',
                    selected: i == selected,
                    onSelected: (_) => _select(i),
                  ),
              ],
            ),
            if (progression != null) ...[
              const SizedBox(height: 8),
              Text(
                '${progression.symbol} in ${progression.key.name}: '
                '${progression.chordSymbols}',
                style: text.titleMedium,
              ),
              const SizedBox(height: 6),
              ProgressionStrip(
                numerals: progression.numerals,
                chords: chords,
                active: step,
              ),
            ],
            const SizedBox(height: 8),
            LessonKeyboard(
              firstMidi: widget.block.firstMidi,
              lastMidi: widget.block.lastMidi,
              highlights: step == null || progression == null
                  ? const {}
                  : voicingHighlights(chords[step], voiced[step], scheme),
            ),
            if (cadence != null) ...[const SizedBox(height: 8), Text(cadence)],
          ],
        ),
      ),
    );
  }
}
