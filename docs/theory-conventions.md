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

## Chords
- Chord tones are spelled by **interval from the root**, so a tertian chord in
  root position skips one letter between tones: E major is E G♯ B (not A♭),
  B°7 is B D F A♭ (not G♯). Roots that would need a triple accidental (B♯+)
  are rejected, not re-spelled.
- **Symbols are lead-sheet style**: C, Cm, C°, C+, Csus2, Csus4, Cmaj7, C7,
  Cm7, Cø7, C°7, Cm(maj7). Inversions are slash chords with the bass after the
  slash (C/E). Lessons should mention common alternatives: Cmin/C−, Cdim,
  Caug, CΔ7, Cm7♭5 (= Cø7), Cdim7, CmM7. The ° and ø match the Roman numerals
  planned for M8.
- Quality names: "dominant seventh" is the name of the chord quality
  (major triad + minor 7th) wherever it occurs; Kostka/Payne also call it
  "major-minor seventh". "Diminished seventh" means fully diminished.
- **Inversion** is decided by the lowest note only (1st inversion = 3rd in
  the bass, 2nd = 5th, 3rd = 7th); the order and doubling of the upper notes
  does not matter. Close position stacks the tones upward from the bass.
- **Naming a chord from notes** goes by spelling, like intervals: C E G♯ is
  C+, C E A♭ is A♭+/C; B D F A♭ is B°7, B D F G♯ is G♯°7/B. Keys pressed on the
  keyboard have no spelling, so exercises check them by sound (same pitch
  classes, any octave).
- **Suspended chords** have no third and can be read two ways: C D G is Csus2
  and also Gsus4/C. The engine reports both, root position first. music21 cannot
  identify them, so they are hand-tested.
- Not yet covered: 6th chords (C6 sounds like Am7/C, which is what the engine
  reports), extended chords (9, 11, 13), added-note chords, power chords.

## Harmony (keys, Roman numerals, function, cadences)
- **Keys** are major or minor. The engine class is `MusicalKey` (Flutter
  already has a `Key`). The relative minor's tonic is placed a minor 3rd
  *below* the major tonic (C4 major ↔ A3 minor).
- **Roman numerals follow Kostka/Payne.** The numeral is the scale degree of
  the root; **case shows the 3rd** (upper case = major 3rd: I, V, III+; lower
  case = minor 3rd: ii, vii°). Marks: ° diminished (triad and diminished
  7th), ø half-diminished, + augmented, M for a major 7th (IM7, IVM7). A
  plain 7 after upper case is a dominant seventh (V7, IV7), after lower case a
  minor seventh (ii7).
- **Figured-bass inversions:** triads 6 and 64; seventh chords 7, 65, 43 and
  42. "V2" is accepted as input and written V42.
- **Minor keys use all three forms of the minor scale.** The chords taught
  are i ii° III iv V VI vii° (and i7 iiø7 IIIM7 iv7 V7 VIM7 vii°7): V and vii°
  take the harmonic minor's leading tone. The other forms' chords (v, VII,
  ii, IV, III+, vi°, …) are also recognised. **Degrees 6 and 7 in minor:** a
  lower-case numeral uses the raised note (vi°, vii° → F♯, G♯ in A minor), an
  upper-case one the natural note (VI, VII → F, G). music21 uses the same rule
  for spelling; when *naming* a chord it writes ♭VI/♭VII and adds accidentals
  to figures (vii°♯6/3), so those cases are hand-tested. We write VII and VI
  without flats, as Kostka/Payne do.
- **Applied (secondary) chords:** V, V7, vii°, vii°7 of any major or minor
  triad of the key except I (major keys: ii iii IV V vi; minor keys: III iv
  V VI VII); viiø7 only of major triads (Kostka/Payne). The applied chord is
  spelled as V or vii° in the key of its target, so V7/V in C is D F♯ A C and
  vii°7/V is F♯ A C E♭.
- **Naming a chord in a key** goes by spelling. A chord of the key is named as
  such even when it could also be an applied chord: C E G in C is I, not
  V/IV. Chords borrowed from the parallel key (A♭ in C major, vii°7 in
  major) and other chromatic chords get no numeral yet.
- **Harmonic function is a tendency model**, not a law (Open Music Theory,
  Kostka/Payne): tonic I, vi, iii; predominant ii, IV; dominant V (major) and
  vii°. Minor v, the subtonic VII and applied chords have no single function
  in the engine. Lessons present T → PD → D → T as a common path, not a rule.
- **Cadences** (from the last two chords, root position): authentic V(7)→I
  (also vii°→I in any inversion); half = ends on V; plagal IV→I; deceptive
  V(7)→vi. Perfect vs imperfect authentic needs the melody note, so the engine
  does not decide it; the lesson explains the difference. Ending on V7 is not
  counted as a half cadence.
- **Voicing for playback** (curriculum `voiceProgression`, not the engine —
  it is a stylistic habit): bass note in C3–B3, all chord tones in close
  position from C4–B4 in the right hand, each chord the arrangement that moves
  least from the one before.

## Key signatures and the circle of fifths (lessons)
- Signatures go from 7 flats (C♭ major) to 7 sharps (C♯ major). Theoretical
  keys with double sharps or flats in the signature are not taught.
- The circle shows 12 positions, named by the key with fewer accidentals. The
  three that have a second name in use show both: B/C♭, F♯/G♭, D♭/C♯. F♯ and G♭
  tie (6 each); F♯ is listed first.
- A minor key's signature is that of **natural minor**; the raised 6th and 7th
  are written as accidentals.

## Naming a MIDI note in a key (sung or played pitches)
**Approved** by the product owner (2026-12-17, M11 question 3b), including the
"fewest accidentals first" reading below.
A sung pitch (rounded to a semitone) or a MIDI number has no spelling, so the
engine (`MusicalKey.spellMidi`) names it from the key the learner chose. This
is a **convention**, not a fact: a single pitch with no harmony around it can
be spelled more than one way, and tonal-harmony texts spell chromatic notes
by their function (the leading tone of V/V is ♯4, a borrowed iv has ♭6;
Kostka/Payne, chapters on secondary functions and mode mixture), which a lone
pitch cannot tell us. Product owner approval: 2026-12-17 (M11, question 3b).
- **Notes of the key take the key's spelling.** Major keys: the major scale.
  Minor keys: the natural minor **plus the raised 6th and 7th** (ascending
  melodic and harmonic minor), because minor-key music uses all three forms
  (see Harmony above) and the raised notes are written as accidentals on the
  natural-minor signature. So in A minor, F, F♯, G and G♯ are all notes of
  the key, and the pitch between G and A is G♯ (the leading tone), never A♭;
  G♯ minor's leading tone is F𝄪, not G.
- **Other notes take the name with the fewest accidentals.** A white key is
  a natural (F in D major, not E♯; E in C minor, not F♭; B in F major, not
  C♭). A black key gets one sharp in sharp keys and in C major / A minor, and
  one flat in flat keys (D♯ in D major, D♭ in F major, G♭ in D minor). Notes
  outside the key therefore never need a double sharp or flat: in C♯ major
  (D E G A B) and C♭ major (C D F G A) they are all naturals.
- The key's own spellings keep their double accidentals and their octave
  rule: 60 is B♯3 in C♯ major, 71 is C♭5 in G♭ major (see Pitch and
  octaves).
- Why: the key signature is what a reader sees, and notation programs that
  name notes played on a MIDI keyboard work in a similar key-dependent way
  (details vary by program). Fewest accidentals keeps the names readable for
  beginners.
- **Alternative lessons may mention:** the *harmonic chromatic scale* (taught
  by ABRSM; Eric Taylor, *The AB Guide to Music Theory*) spells notes outside
  the key by degree whatever the signature: ♭2, ♭3, ♯4, ♭6, ♭7 (in C:
  D♭ E♭ F♯ A♭ B♭). Our rule differs from it, e.g. C♯ (not D♭) in C major,
  A♯ (not B♭) in A minor, G♭ (not F♯) in D minor.
- Only music21's spelling of the key's own notes is used as an oracle; it has
  no function for this rule, so notes outside the key are hand-tested.

## Modes (lessons)
- Each mode is described by how it differs from the familiar scale with the
  same 3rd on the same tonic: major for Lydian and Mixolydian, natural minor
  for Dorian, Phrygian and Locrian. Other texts compare every mode with major
  (Dorian = ♭3 ♭7); both are right.
- "Bright" and "dark" are presented as common impressions, not rules.

## Rhythm and meter
- **Ticks:** musical time is counted in whole ticks, 480 per quarter note
  (PPQ 480), never in fractional beats. Whole note 1920, half 960, quarter
  480, eighth 240, sixteenth 120. A **dot** adds half the value (dotted
  quarter 720, dotted sixteenth 180). A rest lasts as long as the note value
  of the same name. Only single dots; ties and tuplets come later.
- **Names are American** (whole, half, quarter, eighth, sixteenth note/rest).
  Lessons mention the British names once: semibreve, minim, crotchet,
  quaver, semiquaver.
- **Time signature** (Kostka/Payne; Open Music Theory, "Simple meter and time
  signatures" and "Compound meter and time signatures"). In **simple** meter
  the top number counts beats and the bottom number names the beat value
  (3/4 = three quarter-note beats). A meter is **compound** when the top
  number is a multiple of 3 greater than 3 (6, 9, 12, …): the top then counts
  *divisions*, the beat is the dotted value of three of them, and there are
  top ÷ 3 beats (6/8 = two dotted-quarter beats). So 6/8 and 3/4 both last
  1440 ticks but have different beats.
- **3/8 and 3/16 are simple triple** (Kostka/Payne, Open Music Theory).
  music21 instead treats them as one dotted beat per bar; at fast tempos
  musicians often count 3/8 "in one". Those two cases are hand-tested.
- 5/8, 7/8 and other odd tops are modelled as simple (one beat per bottom
  value). Grouping them unevenly (5/8 as 2 + 3) depends on the music and is
  not modelled. Bottom numbers 1, 2, 4, 8 and 16 are supported; others are
  rejected (non-powers of two are not time signatures, and 32 and beyond are
  not supported yet).
- **Bars:** the **downbeat** is beat 1, the start of each bar. The engine
  counts bars and beats from 1. A value that would cross a barline is
  reported, not split (that would need a tie). "Strong" and "weak" beats
  (beat 1 strongest, beat 3 of 4/4 fairly strong) are a common way of hearing
  meter, a tendency, not a rule, and they are not part of the engine.
- **Tempo** counts beats per minute of a stated note value, as a metronome
  mark does (♩ = 120, ♩. = 60). The default value is the quarter note. For a
  meter, the counted value is that meter's beat: the bottom value in simple
  meter, the dotted value in compound meter (6/8 at ♩. = 60 is 120 eighths a
  minute). MIDI files and most DAWs always count quarter notes; lessons should
  say so when tempo in 6/8 comes up.
- Ticks convert to wall-clock time in whole microseconds, rounded to the
  nearest (half rounds up). Times are computed from the absolute tick
  position, so rounding never builds up along a melody.

## To be decided in later milestones
- Mode mixture (borrowed chords such as ♭VI, iv in major), Neapolitan and
  augmented sixth chords; cadential 6/4 as a dominant-function chord.

## References
- Open Music Theory (Gotham et al.), https://viva.pressbooks.pub/openmusictheory/
- Kostka, Payne & Almén, *Tonal Harmony*.
- Aldwell, Schachter & Cadwallader, *Harmony and Voice Leading*.
- music21 documentation (oracle tool), https://www.music21.org/
