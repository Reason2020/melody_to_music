// The beat grid: each note or rest is read out with its bar and beat, the
// unfilled end of a bar says how many beats are left, notes that cross a
// barline are announced once, and it fits at 2× text on a small phone.
// Also the note-value symbol, which falls back to words until the music
// font is bundled (ADR 0012).
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' hide Interval;
import 'package:melody_to_music/app/theme/app_theme.dart';
import 'package:melody_to_music/shared/music_ui/note_symbol.dart';
import 'package:melody_to_music/shared/music_ui/rhythm_grid.dart';
import 'package:melody_to_music/shared/music_ui/spoken_music.dart';
import 'package:music_theory/music_theory.dart';

TimedNote n(String note, RhythmicValue v) => TimedNote(Note.parse(note), v);

void main() {
  const q = RhythmicValue.quarter;
  const h = RhythmicValue.half;
  const e = RhythmicValue.eighth;

  Future<void> show(
    WidgetTester tester,
    BarLayout layout, {
    int bars = 1,
    double textScale = 1,
    Size size = const Size(390, 844),
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: MediaQuery(
          data: MediaQueryData(
            size: size,
            textScaler: TextScaler.linear(textScale),
          ),
          child: Scaffold(
            body: Padding(
              padding: const EdgeInsets.all(16),
              child: RhythmGrid(layout: layout, bars: bars),
            ),
          ),
        ),
      ),
    );
  }

  testWidgets('each event is read with its bar and beat', (tester) async {
    final handle = tester.ensureSemantics();
    final layout = TimedSequence([
      n('C4', q),
      n('D4', e),
      const TimedRest(e),
      n('F#4', h),
    ]).layoutIn(TimeSignature.fourFour);
    await show(tester, layout);
    for (final label in [
      'C 4, quarter note, bar 1, beat 1',
      'D 4, eighth note, bar 1, beat 2',
      'eighth rest, bar 1, after beat 2',
      'F sharp 4, half note, bar 1, beat 3',
    ]) {
      expect(find.bySemanticsLabel(label), findsOneWidget, reason: label);
    }
    // The bar is full: no "left" box.
    expect(find.textContaining('left'), findsNothing);
    handle.dispose();
  });

  testWidgets('the unfilled rest of each bar says how much is left', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    final layout = TimedSequence([n('C4', q), n('D4', q), n('E4', q)])
        .layoutIn(TimeSignature.fourFour);
    await show(tester, layout, bars: 2);
    expect(find.text('Bar 1'), findsOneWidget);
    expect(find.text('Bar 2'), findsOneWidget);
    expect(find.bySemanticsLabel('1 beat left in bar 1'), findsOneWidget);
    expect(find.bySemanticsLabel('4 beats left in bar 2'), findsOneWidget);
    handle.dispose();
  });

  testWidgets('3/4: three beats per bar; a crossing note is read once', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    final layout = TimedSequence([
      n('C4', q),
      n('D4', q),
      n('E4', h), // beat 3 of bar 1 into bar 2
    ]).layoutIn(TimeSignature.threeFour);
    await show(tester, layout);
    expect(find.text('Bar 2'), findsOneWidget);
    expect(
      find.bySemanticsLabel(
        'E 4, half note, bar 1, beat 3, crosses the barline',
      ),
      findsOneWidget,
    );
    expect(find.bySemanticsLabel(RegExp('E 4')), findsOneWidget);
    expect(find.bySemanticsLabel('2 beats left in bar 2'), findsOneWidget);
    handle.dispose();
  });

  testWidgets('fits at 2× text on a 320×640 phone', (tester) async {
    final layout = TimedSequence([
      for (var i = 0; i < 8; i++) n('C#5', e),
      n('D4', RhythmicValue.dottedHalf),
    ]).layoutIn(TimeSignature.fourFour);
    await show(
      tester,
      layout,
      bars: 2,
      textScale: 2,
      size: const Size(320, 640),
    );
    expect(tester.takeException(), isNull);
  });

  test('beats left in words, with fractions of a beat', () {
    expect(beatsLeftText(480, TimeSignature.fourFour), '1 beat left');
    expect(beatsLeftText(960, TimeSignature.fourFour), '2 beats left');
    expect(beatsLeftText(240, TimeSignature.fourFour), '½ beat left');
    expect(beatsLeftText(720, TimeSignature.fourFour), '1½ beats left');
    expect(beatsLeftText(120, TimeSignature.fourFour), '¼ beat left');
    expect(
      beatsLeftText(240, TimeSignature.sixEight),
      '⅓ beat left',
    ); // an eighth in 6/8
  });

  test('spoken labels for notes and values', () {
    expect(spokenNote(Note.parse('Bb3')), 'B flat 3');
    expect(spokenValue(RhythmicValue.dottedQuarter), 'dotted quarter note');
    expect(spokenValue(e, rest: true), 'eighth rest');
  });

  group('NoteSymbol', () {
    Future<void> symbol(WidgetTester tester, Widget child) =>
        tester.pumpWidget(MaterialApp(home: Scaffold(body: child)));

    testWidgets('symbol next to its name; words only without the font', (
      tester,
    ) async {
      final handle = tester.ensureSemantics();
      expect(musicFontBundled, isTrue);
      await symbol(
        tester,
        const NoteSymbol(value: RhythmicValue.dottedQuarter),
      );
      expect(find.text('dotted quarter'), findsOneWidget);
      expect(
        find.text(smuflGlyph(RhythmicValue.dottedQuarter)),
        findsOneWidget,
      );
      expect(find.bySemanticsLabel('dotted quarter note'), findsOneWidget);
      await symbol(
        tester,
        const NoteSymbol(value: e, rest: true, useMusicFont: false),
      );
      expect(find.text('eighth rest'), findsOneWidget);
      expect(find.text(smuflGlyph(e, rest: true)), findsNothing);
      await symbol(tester, const NoteSymbol(value: e, showWords: false));
      expect(find.text('eighth'), findsNothing);
      expect(find.bySemanticsLabel('eighth note'), findsOneWidget);
      handle.dispose();
    });

    testWidgets('the glyph uses the music font, read as words', (tester) async {
      final handle = tester.ensureSemantics();
      await symbol(
        tester,
        const NoteSymbol(value: RhythmicValue.dottedHalf, useMusicFont: true),
      );
      final text = tester.widget<Text>(
        find.text(smuflGlyph(RhythmicValue.dottedHalf)),
      );
      expect(text.style?.fontFamily, musicFontFamily);
      expect(find.bySemanticsLabel('dotted half note'), findsOneWidget);
      handle.dispose();
    });

    test('dotted values add the augmentation dot', () {
      expect(smuflGlyph(q), hasLength(1));
      expect(smuflGlyph(RhythmicValue.dottedQuarter), hasLength(2));
      expect(smuflGlyph(q, rest: true), isNot(smuflGlyph(q)));
    });
  });
}
