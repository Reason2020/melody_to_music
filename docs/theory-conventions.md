# Theory conventions

Melody to Music teaches established common-practice theory. Where reputable
sources differ, this file records the choice we made and why. Lessons should
mention the alternative when a learner is likely to meet it.

## Pitch and octaves
- **Scientific pitch notation**: middle C is **C4** = MIDI 60. Some software
  (e.g. Yamaha, some DAWs) calls middle C "C3"; lessons should mention this.
- The octave number belongs to the **letter**: B♯3 sounds like C4 and C♭4
  sounds like B3.
- **Tuning**: twelve-tone equal temperament, A4 = 440 Hz (configurable).
- **Enharmonic** notes (C♯/D♭) sound the same but are different notes. The
  engine never treats them as interchangeable when naming intervals, scales or
  chords.
- Supported accidentals: 𝄫 ♭ ♮ ♯ 𝄪. Triple accidentals are rejected.

## Intervals
- Named by **number** (count letter names inclusively) and **quality**.
  Unisons, 4ths, 5ths, octaves → perfect / augmented / diminished.
  2nds, 3rds, 6ths, 7ths → major / minor / augmented / diminished.
- **Unisons are measured from the lower-sounding note.** C and C♭ form an
  *augmented unison* (C♭ up to C). music21 instead reports C→C♭ as a
  "diminished unison"; many teaching texts say a diminished unison cannot
  exist, since nothing is smaller than a unison. Our choice follows the
  teaching texts.
- **Semitone vocabulary**: C–C♯ (same letter) is a *chromatic semitone*
  (augmented unison); C–D♭ (adjacent letters) is a *diatonic semitone*
  (minor 2nd).
- **Compound intervals** are larger than an octave; the octave itself is
  simple. Inversion reduces compound intervals first (M9 inverts to m7).

## Interval vocabulary (lessons)
- Full names in prose ("major third"), abbreviations in tools (M3, P5, A4, d5).
- **Melodic** = notes one after the other; **harmonic** = together.
- **Tritone** = 6 semitones, named A4 or d5 by its spelling (C–F♯ vs C–G♭).
- Lessons teach semitone counts within the octave from the engine's values;
  the step vocabulary is "half step = semitone", "whole step = whole tone".
- Stylistic tendencies (stepwise melodies are common, a leap is often followed
  by a step back) are presented as habits of many styles, never as rules.

## Scales
- A scale's notes are spelled by **interval from the tonic**, so a seven-note
  scale uses every letter once (F major has B♭, not A♯; G♯ harmonic minor has
  F𝄪, not G). Tonics that would need a triple accidental (e.g. D𝄪 major)
  are rejected, not re-spelled.
- **Melodic minor**: "melodic minor" means the *classical* form (raised 6th
  and 7th going up, natural minor coming down). The same notes in both
  directions are called **jazz melodic minor**. Lessons should mention that
  jazz musicians often just say "melodic minor" for the latter.
- **Degree names** (tonic … submediant) are given for major and minor scales
  only. The 7th is the **leading tone** when it is a semitone below the tonic
  and the **subtonic** when it is a whole tone below (Kostka/Payne).
- **Modes** are named Ionian … Locrian with capitals; Ionian = major and
  Aeolian = natural minor.
- **Pentatonic**: major = degrees 1 2 3 5 6 of major; minor = 1 3 4 5 7 of
  natural minor. The blues scale is left out for now: its added note is spelled
  ♭5 or ♯4 depending on the source.

## To be decided in later milestones
- Roman numerals: case shows quality (I, ii, vii°), ° for diminished, ø for
  half-diminished, figured-bass inversion symbols — following Kostka/Payne style.
- Harmonic function (tonic / predominant / dominant) is taught as a tendency
  model, not an absolute law.

## References
- Open Music Theory (Gotham et al.), https://viva.pressbooks.pub/openmusictheory/
- Kostka, Payne & Almén, *Tonal Harmony*.
- Aldwell, Schachter & Cadwallader, *Harmony and Voice Leading*.
- music21 documentation (oracle tool), https://www.music21.org/
