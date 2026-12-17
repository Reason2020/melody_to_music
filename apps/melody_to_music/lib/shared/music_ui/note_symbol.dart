import 'package:material_ui/material_ui.dart' hide Interval;
import 'package:music_theory/music_theory.dart';

import 'spoken_music.dart';

/// Whether the Bravura music font is bundled with the app (ADR 0012,
/// accepted; asset and OFL licence in `assets/fonts/`). When false, note
/// values are shown in words.
const bool musicFontBundled = true;

/// The font family the glyphs need.
const String musicFontFamily = 'Bravura';

// SMuFL code points (Standard Music Font Layout).
// Verified 2026-12-17 against SMuFL metadata/glyphnames.json and against the
// cmap of the bundled Bravura.otf (version 1.482):
// noteWhole U+E1D2, noteHalfUp U+E1D3, noteQuarterUp U+E1D5,
// note8thUp U+E1D7, note16thUp U+E1D9; restWhole U+E4E3, restHalf U+E4E4,
// restQuarter U+E4E5, rest8th U+E4E6, rest16th U+E4E7;
// augmentationDot U+E1E7.
const Map<NoteValue, String> _noteGlyphs = {
  NoteValue.whole: '\uE1D2',
  NoteValue.half: '\uE1D3',
  NoteValue.quarter: '\uE1D5',
  NoteValue.eighth: '\uE1D7',
  NoteValue.sixteenth: '\uE1D9',
};

const Map<NoteValue, String> _restGlyphs = {
  NoteValue.whole: '\uE4E3',
  NoteValue.half: '\uE4E4',
  NoteValue.quarter: '\uE4E5',
  NoteValue.eighth: '\uE4E6',
  NoteValue.sixteenth: '\uE4E7',
};

const String _augmentationDot = '\uE1E7';

/// The SMuFL text for a note value (or its rest), with the dot if dotted.
/// Needs the [musicFontFamily] font to display.
String smuflGlyph(RhythmicValue value, {bool rest = false}) {
  final base = (rest ? _restGlyphs : _noteGlyphs)[value.noteValue]!;
  return value.dotted ? '$base$_augmentationDot' : base;
}

/// Short words for a value: "quarter", "dotted half", "eighth rest".
String valueWords(RhythmicValue value, {bool rest = false}) =>
    rest ? '${value.americanName} rest' : value.americanName;

/// A note or rest value: the music-font symbol next to its name ("𝅗𝅥 half"),
/// so learners see the symbol and the word together (ADR 0012). With
/// [showWords] false only the symbol is drawn. Without the font (or with
/// [useMusicFont] false) only the words are shown. Always read as words.
class NoteSymbol extends StatelessWidget {
  const NoteSymbol({
    super.key,
    required this.value,
    this.rest = false,
    this.style,
    this.useMusicFont,
    this.showWords = true,
  });

  final RhythmicValue value;
  final bool rest;
  final TextStyle? style;

  /// Defaults to [musicFontBundled].
  final bool? useMusicFont;

  /// Show the name next to the symbol (ignored when there is no symbol).
  final bool showWords;

  /// SMuFL glyphs are drawn small for their font size (a notehead is a
  /// quarter of the em), so the symbol is set larger than the text.
  static const double glyphScale = 1.8;

  @override
  Widget build(BuildContext context) {
    final glyph = useMusicFont ?? musicFontBundled;
    final base = DefaultTextStyle.of(context).style.merge(style);
    final words = Text(valueWords(value, rest: rest), style: style);
    return Semantics(
      label: spokenValue(value, rest: rest),
      child: ExcludeSemantics(
        child: !glyph
            ? words
            : Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    smuflGlyph(value, rest: rest),
                    style: base.copyWith(
                      fontFamily: musicFontFamily,
                      fontSize: (base.fontSize ?? 14) * glyphScale,
                      height: 1,
                    ),
                  ),
                  if (showWords) ...[
                    const SizedBox(width: 6),
                    Flexible(child: words),
                  ],
                ],
              ),
      ),
    );
  }
}
