"""Generate golden test fixtures for packages/music_theory from music21.

music21 is an independent, widely used music analysis library (BSD-3). Its
answers act as an oracle: the Dart engine must agree with it, except for the
conventions documented in docs/theory-conventions.md.

Usage (from the repo root):
    tools/theory_oracle/.venv/bin/python -I tools/theory_oracle/generate_fixtures.py

Output: packages/music_theory/test/fixtures/*.json
"""

import json
import sys
from pathlib import Path

import music21
from music21 import chord as m21chord
from music21 import duration as m21duration
from music21 import harmony as m21harmony
from music21 import interval as m21interval
from music21 import key as m21key
from music21 import meter as m21meter
from music21 import pitch as m21pitch
from music21 import roman as m21roman
from music21 import scale as m21scale
from music21 import tempo as m21tempo

REPO_ROOT = Path(__file__).resolve().parents[2]
OUT_DIR = REPO_ROOT / "packages" / "music_theory" / "test" / "fixtures"

LETTERS = ["C", "D", "E", "F", "G", "A", "B"]
# Our ASCII spelling -> music21 spelling.
ALTERATIONS = {-2: "bb", -1: "b", 0: "", 1: "#", 2: "##"}
M21_ACC = {-2: "--", -1: "-", 0: "", 1: "#", 2: "##"}


def spelled(letter: str, alt: int, octave: int) -> tuple[str, str]:
    """Return (our name, music21 name) for one spelled pitch."""
    return (
        f"{letter}{ALTERATIONS[alt]}{octave}",
        f"{letter}{M21_ACC[alt]}{octave}",
    )


def staff_position(p: m21pitch.Pitch) -> int:
    return p.octave * 7 + LETTERS.index(p.step)


def to_ours(name_with_octave: str) -> str:
    """music21 'E-4' / 'F##3' -> our 'Eb4' / 'F##3'."""
    return name_with_octave.replace("-", "b")


def write(name: str, payload: object) -> None:
    OUT_DIR.mkdir(parents=True, exist_ok=True)
    path = OUT_DIR / name
    path.write_text(json.dumps(payload, indent=1) + "\n")
    print(f"wrote {path.relative_to(REPO_ROOT)}", file=sys.stderr)


def notes() -> list[dict]:
    rows = []
    for octave in range(0, 9):
        for letter in LETTERS:
            for alt in ALTERATIONS:
                ours, theirs = spelled(letter, alt, octave)
                p = m21pitch.Pitch(theirs)
                rows.append(
                    {"note": ours, "midi": p.midi, "frequency": p.frequency}
                )
    return rows


def intervals() -> list[dict]:
    """Every spelled lower note in octave 4 against every spelled upper note
    from the same staff position up to two octaves above."""
    rows = []
    lowers = [spelled(l, a, 4) for l in LETTERS for a in ALTERATIONS]
    uppers = [
        spelled(l, a, o) for o in (4, 5, 6) for l in LETTERS for a in ALTERATIONS
    ]
    for low_ours, low_m21 in lowers:
        lp = m21pitch.Pitch(low_m21)
        for up_ours, up_m21 in uppers:
            up = m21pitch.Pitch(up_m21)
            dist = staff_position(up) - staff_position(lp)
            if dist < 0 or dist > 14:
                continue
            # For unisons our engine measures from the lower-sounding note,
            # so only feed music21 pairs that are already in that order.
            if dist == 0 and up.midi < lp.midi:
                continue
            try:
                i = m21interval.Interval(lp, up)
            except m21interval.IntervalException:
                # music21 cannot name intervals beyond ~quadruply
                # augmented/diminished; those are covered by hand tests.
                continue
            if not _self_consistent(i):
                continue
            rows.append(
                {
                    "lower": low_ours,
                    "upper": up_ours,
                    "name": i.name,
                    "semitones": i.semitones,
                }
            )
    return rows


def _self_consistent(i: m21interval.Interval) -> bool:
    """Guard against a music21 bug: for very extreme spellings its specifier
    lookup uses a negative list index, which Python wraps around, so e.g.
    B##4 -> Fbb5 (2 semitones) is named "AAAA5" (which is 11 semitones).
    Keep a case only if the name music21 gives has the size it measured."""
    try:
        return m21interval.Interval(i.name).semitones == i.semitones
    except m21interval.IntervalException:
        return False


INTERVAL_NAMES = [
    "P1", "A1",
    "d2", "m2", "M2", "A2",
    "d3", "m3", "M3", "A3",
    "d4", "P4", "A4",
    "d5", "P5", "A5",
    "d6", "m6", "M6", "A6",
    "d7", "m7", "M7", "A7",
    "d8", "P8",
    "m9", "M9", "m10", "M10", "P11", "A11", "P12", "M13", "P15",
]


def interval_properties() -> list[dict]:
    rows = []
    for name in INTERVAL_NAMES + ["dd5", "AA4", "AAA4", "dd2"]:
        i = m21interval.Interval(name)
        rows.append(
            {
                "name": name,
                "semitones": i.semitones,
                "inversion": i.complement.name,
                "semiSimple": i.semiSimpleName,
                "simple": i.simpleName,
            }
        )
    return rows


def transpositions() -> list[dict]:
    rows = []
    starts = [spelled(l, a, 4) for l in LETTERS for a in ALTERATIONS]
    for ours, theirs in starts:
        for name in INTERVAL_NAMES:
            p = m21pitch.Pitch(theirs)
            up = p.transpose(name)
            down = p.transpose(m21interval.Interval(name).reverse())
            rows.append(
                {
                    "start": ours,
                    "interval": name,
                    "up": _result(up),
                    "down": _result(down),
                }
            )
    return rows


def _result(p: m21pitch.Pitch) -> str | None:
    """None when the spelling needs more than a double accidental."""
    if p.accidental is not None and abs(p.accidental.alter) > 2:
        return None
    return to_ours(p.nameWithOctave)


# Our ScaleType id -> music21 scale class. The jazz melodic minor and the
# pentatonic scales have no music21 class; they are covered by hand tests.
SCALE_CLASSES = {
    "major": m21scale.MajorScale,
    "natural_minor": m21scale.MinorScale,
    "harmonic_minor": m21scale.HarmonicMinorScale,
    "melodic_minor": m21scale.MelodicMinorScale,
    "dorian": m21scale.DorianScale,
    "phrygian": m21scale.PhrygianScale,
    "lydian": m21scale.LydianScale,
    "mixolydian": m21scale.MixolydianScale,
    "locrian": m21scale.LocrianScale,
}


def scales() -> list[dict]:
    """One octave up and down from every spelled tonic in octave 4.
    None when some degree needs more than a double accidental."""
    rows = []
    for letter in LETTERS:
        for alt in ALTERATIONS:
            ours, theirs = spelled(letter, alt, 4)
            top = f"{letter}{M21_ACC[alt]}5"
            for type_id, cls in SCALE_CLASSES.items():
                sc = cls(theirs)
                up = sc.getPitches(theirs, top, direction=m21scale.Direction.ASCENDING)
                down = sc.getPitches(theirs, top, direction=m21scale.Direction.DESCENDING)
                rows.append(
                    {
                        "tonic": ours,
                        "type": type_id,
                        "ascending": _line(up),
                        "descending": _line(down),
                    }
                )
    return rows


def _line(pitches: list[m21pitch.Pitch]) -> list[str] | None:
    names = [_result(p) for p in pitches]
    return None if None in names else names


# Our ChordType id -> (music21 chord-symbol suffix, music21 commonName or None).
# commonName is None for suspended chords: music21 calls both a "quartal
# trichord" and cannot tell their root, so identification is hand-tested.
CHORD_TYPES = {
    "major": ("", "major triad"),
    "minor": ("m", "minor triad"),
    "diminished": ("dim", "diminished triad"),
    "augmented": ("+", "augmented triad"),
    "sus2": ("sus2", None),
    "sus4": ("sus4", None),
    "major_seventh": ("maj7", "major seventh chord"),
    "dominant_seventh": ("7", "dominant seventh chord"),
    "minor_seventh": ("m7", "minor seventh chord"),
    "half_diminished_seventh": ("m7b5", "half-diminished seventh chord"),
    "diminished_seventh": ("dim7", "diminished seventh chord"),
    # music21's name for this one is "minor-augmented tetrachord".
    "minor_major_seventh": ("mM7", "minor-augmented tetrachord"),
}


def chords() -> list[dict]:
    """Spelling: the tones music21's ChordSymbol gives for every spelled root
    (C𝄫 … B𝄪) and type, root first, without octaves. None when a tone needs
    more than a double accidental."""
    rows = []
    for letter in LETTERS:
        for alt in ALTERATIONS:
            ours, _ = spelled(letter, alt, 4)
            for type_id, (suffix, _name) in CHORD_TYPES.items():
                cs = m21harmony.ChordSymbol(f"{letter}{M21_ACC[alt]}{suffix}")
                names = [_result(p) for p in cs.pitches]
                tones = None
                if None not in names:
                    tones = [n.rstrip("0123456789") for n in names]
                    if tones[0] != ours[:-1]:
                        raise SystemExit(f"music21 changed the root of {ours} {type_id}")
                rows.append({"root": ours, "type": type_id, "tones": tones})
    return rows


def chord_identification() -> list[dict]:
    """Every tertian chord on every root with at most one accidental, in every
    inversion (close position, root in octave 4): music21 names the root, the
    inversion and the chord from the notes alone."""
    rows = []
    for letter in LETTERS:
        for alt in (-1, 0, 1):
            ours, theirs = spelled(letter, alt, 4)
            for type_id, (suffix, common_name) in CHORD_TYPES.items():
                if common_name is None:
                    continue
                cs = m21harmony.ChordSymbol(f"{letter}{M21_ACC[alt]}{suffix}")
                # Re-voice from our root in octave 4, tones stacked upward.
                root = m21pitch.Pitch(theirs)
                tones = _stack_upward(root, cs.pitches)
                if tones is None:
                    continue
                for inversion in range(len(tones)):
                    voiced = tones[inversion:] + [
                        p.transpose("P8") for p in tones[:inversion]
                    ]
                    c = m21chord.Chord(voiced)
                    if c.commonName != common_name:
                        raise SystemExit(f"{voiced}: {c.commonName} != {common_name}")
                    rows.append(
                        {
                            "notes": [to_ours(p.nameWithOctave) for p in voiced],
                            "root": to_ours(c.root().nameWithOctave),
                            "type": type_id,
                            "inversion": c.inversion(),
                        }
                    )
    return rows


def _stack_upward(root: m21pitch.Pitch, pitches) -> list | None:
    """The chord tones from [root] upward, each on a higher staff position
    than the previous one. None if a tone needs more than a double accidental."""
    out = [root]
    for p in pitches[1:]:
        q = m21pitch.Pitch(p.name + str(out[-1].octave))
        while q.diatonicNoteNum <= out[-1].diatonicNoteNum:
            q.octave += 1
        if q.accidental is not None and abs(q.accidental.alter) > 2:
            return None
        out.append(q)
    return out


# Keys whose tonic has at most one accidental, in both modes.
KEY_TONICS = [(l, a) for l in LETTERS for a in (-1, 0, 1)]

TRIAD_FIGURES = ["", "6", "64"]
SEVENTH_FIGURES = ["7", "65", "43", "42"]

# Roman numerals (Kostka/Payne style, our spelling) checked in every key.
# Minor keys use every form of the minor scale (docs/theory-conventions.md).
MAJOR_NUMERALS = (
    [t + f for t in ["I", "ii", "iii", "IV", "V", "vi", "vii°"] for f in TRIAD_FIGURES]
    + [t + f for t in ["IM", "ii", "iii", "IVM", "V", "vi", "viiø"] for f in SEVENTH_FIGURES]
)
MINOR_NUMERALS = (
    [
        t + f
        for t in ["i", "ii°", "ii", "III", "III+", "iv", "IV", "v", "V", "VI", "vi°", "VII", "vii°"]
        for f in TRIAD_FIGURES
    ]
    + [
        t + f
        for t in ["i", "iiø", "ii", "IIIM", "iv", "IV", "v", "V", "VIM", "viø", "VII", "vii°", "viiø"]
        for f in SEVENTH_FIGURES
    ]
)
MAJOR_TARGETS = ["ii", "iii", "IV", "V", "vi"]
MINOR_TARGETS = ["III", "iv", "V", "VI", "VII"]
APPLIED = ["V", "V6", "V7", "V65", "V42", "vii°", "vii°7", "vii°65", "viiø7"]


def _m21_figure(figure: str) -> str:
    return figure.replace("°", "o")


def _key_name(letter: str, alt: int, mode: str) -> str:
    """music21 key name: upper case tonic for major, lower case for minor."""
    tonic = f"{letter}{M21_ACC[alt]}"
    return tonic if mode == "major" else tonic.lower()


def keys() -> list[dict]:
    rows = []
    for letter, alt in KEY_TONICS:
        for mode in ("major", "minor"):
            k = m21key.Key(_key_name(letter, alt, mode))
            relative = k.relative
            rows.append(
                {
                    "tonic": f"{letter}{ALTERATIONS[alt]}",
                    "mode": mode,
                    "sharps": k.sharps,
                    "relative": to_ours(relative.tonic.name),
                }
            )
    return rows


def roman_numerals() -> list[dict]:
    """The chord each numeral stands for in each key: tones from the bass up
    (no octaves), root and inversion. None when a tone needs more than a
    double accidental."""
    rows = []
    for letter, alt in KEY_TONICS:
        for mode in ("major", "minor"):
            numerals = MAJOR_NUMERALS if mode == "major" else MINOR_NUMERALS
            targets = MAJOR_TARGETS if mode == "major" else MINOR_TARGETS
            figures = list(numerals) + [
                f"{a}/{t}"
                for t in targets
                for a in APPLIED
                # viiø7/x only tonicizes major triads (Kostka/Payne).
                if not (a.startswith("viiø") and t.islower())
            ]
            for figure in figures:
                rn = m21roman.RomanNumeral(
                    _m21_figure(figure), _key_name(letter, alt, mode)
                )
                names = [_result(p) for p in rn.pitches]
                notes = None
                if None not in names:
                    notes = [n.rstrip("0123456789") for n in names]
                rows.append(
                    {
                        "tonic": f"{letter}{ALTERATIONS[alt]}",
                        "mode": mode,
                        "numeral": figure,
                        "notes": notes,
                        "root": to_ours(rn.root().name) if notes else None,
                        "inversion": rn.inversion(),
                    }
                )
    return rows


def roman_identification() -> list[dict]:
    """music21 names each diatonic triad of each key, in every inversion,
    from its notes alone. Cases where music21 writes a chromatic numeral
    (e.g. bVII for G B D in A minor, which Kostka/Payne write VII) or adds
    accidentals to the figure (vii°#63 for vii°6 in minor) are excluded and
    hand-tested; so are seventh chords, whose figures music21
    reports in an expanded form (e.g. "viiob753")."""
    rows = []
    triads = {
        "major": ["I", "ii", "iii", "IV", "V", "vi", "vii°"],
        "minor": ["i", "ii°", "III", "III+", "iv", "IV", "v", "V", "VI", "vi°", "VII", "vii°"],
    }
    for letter, alt in KEY_TONICS:
        for mode in ("major", "minor"):
            k = m21key.Key(_key_name(letter, alt, mode))
            for numeral in triads[mode]:
                for figure in TRIAD_FIGURES:
                    rn = m21roman.RomanNumeral(_m21_figure(numeral + figure), k)
                    names = [_result(p) for p in rn.pitches]
                    if None in names:
                        continue
                    found = m21roman.romanNumeralFromChord(
                        m21chord.Chord(rn.pitches), k
                    ).figure
                    # Chromatic numerals (bVII) and figures with accidentals
                    # (music21 writes vii°#63 for vii°6 in minor).
                    if any(ch in found for ch in "#b-"):
                        continue
                    rows.append(
                        {
                            "tonic": f"{letter}{ALTERATIONS[alt]}",
                            "mode": mode,
                            "notes": names,
                            "numeral": found.replace("o", "°"),
                        }
                    )
    return rows


def key_spell() -> list[dict]:
    """Naming a MIDI note in a key (docs/theory-conventions.md, "Naming a MIDI
    note in a key"): every MIDI note 21-108 (the piano range) whose pitch
    belongs to the key, in every key of KEY_TONICS. "In the key" is the major
    scale, or the natural minor plus the raised 6th (ascending melodic minor)
    and raised 7th (harmonic minor). music21 spells those degrees; the octave
    is the one at which that spelling sounds the MIDI note (B#3 = 60).
    Notes outside the key follow our own convention, which music21 has no
    function for, so they are hand-tested (key_spell_test.dart)."""
    rows = []
    for letter, alt in KEY_TONICS:
        for mode in ("major", "minor"):
            k = m21key.Key(_key_name(letter, alt, mode))
            degrees = list(k.pitches[:7])
            if mode == "minor":
                tonic = k.tonic.name
                degrees.append(
                    m21scale.MelodicMinorScale(tonic).pitchFromDegree(
                        6, direction=m21scale.Direction.ASCENDING
                    )
                )
                degrees.append(
                    m21scale.HarmonicMinorScale(tonic).pitchFromDegree(7)
                )
            by_pitch_class = {}
            for d in degrees:
                pc = int(d.ps) % 12
                if pc in by_pitch_class:
                    raise SystemExit(f"{k}: two degrees share pitch class {pc}")
                by_pitch_class[pc] = d.name
            for midi in range(21, 109):
                name = by_pitch_class.get(midi % 12)
                if name is None:
                    continue
                p = m21pitch.Pitch(name)
                p.octave = 4
                p.octave += (midi - int(p.ps)) // 12
                if int(p.ps) != midi:
                    raise SystemExit(f"{k}: could not place {name} at {midi}")
                rows.append(
                    {
                        "tonic": f"{letter}{ALTERATIONS[alt]}",
                        "mode": mode,
                        "midi": midi,
                        "note": _result(p),
                    }
                )
    return rows


# Rhythm and meter (docs/theory-conventions.md, "Rhythm and meter").
PPQ = 480
NOTE_VALUES = ["whole", "half", "quarter", "eighth", "16th"]


def _ticks(quarter_length) -> int:
    ticks = quarter_length * PPQ
    if ticks != int(ticks):
        raise SystemExit(f"{quarter_length} quarters is not a whole number of ticks")
    return int(ticks)


def rhythmic_values() -> list[dict]:
    """Length in ticks of every note value, plain and single-dotted."""
    return [
        {
            "type": "sixteenth" if t == "16th" else t,
            "dotted": dots == 1,
            "ticks": _ticks(m21duration.Duration(type=t, dots=dots).quarterLength),
        }
        for t in NOTE_VALUES
        for dots in (0, 1)
    ]


def time_signatures() -> list[dict]:
    """Bar length, beats and simple/compound classification. music21 calls
    3/8 and 3/16 "Other Single" (one dotted beat per bar); we follow
    Kostka/Payne and Open Music Theory (simple triple), so those are excluded
    here and hand-tested (time_signature_test)."""
    rows = []
    for denominator in (1, 2, 4, 8, 16):
        for numerator in range(1, 19):
            if denominator == 1 and numerator > 3 and numerator % 3 == 0:
                continue  # beat would be a dotted breve: not supported
            ts = m21meter.TimeSignature(f"{numerator}/{denominator}")
            kind = ts.classification.split()[0]
            division = ts.beatDivisionCount
            if kind == "Other":
                if numerator == 3:
                    continue
                # 1/x: music21 says "Other Single" with a division count of
                # 1. Its bar and beat match our simple-meter rule; the beat
                # still divides in two for us, so that field is hand-tested.
                kind = "Simple"
                division = None
            rows.append(
                {
                    "signature": f"{numerator}/{denominator}",
                    "barTicks": _ticks(ts.barDuration.quarterLength),
                    "beatCount": ts.beatCount,
                    "beatTicks": _ticks(ts.beatDuration.quarterLength),
                    "beatDivisionCount": division,
                    "compound": kind == "Compound",
                }
            )
    return rows


def tempi() -> list[dict]:
    """Seconds from the start to a tick position, from music21's metronome
    marks (floating point; the engine rounds to whole microseconds)."""
    referents = {"quarter": 1.0, "dottedQuarter": 1.5, "half": 2.0, "eighth": 0.5}
    positions = [0, 1, 60, 120, 180, 240, 480, 720, 1440, 1920, 4000, 7777, 96000]
    rows = []
    for bpm in (30, 60, 97, 120, 133, 240):
        for name, ql in referents.items():
            mm = m21tempo.MetronomeMark(number=bpm, referent=m21duration.Duration(ql))
            for tick in positions:
                rows.append(
                    {
                        "bpm": bpm,
                        "beat": name,
                        "tick": tick,
                        "seconds": mm.durationToSeconds(tick / PPQ),
                    }
                )
    return rows


def main() -> None:
    meta = {"generator": "music21", "music21Version": music21.__version__}
    write("notes.json", {"meta": meta, "cases": notes()})
    write("intervals_between.json", {"meta": meta, "cases": intervals()})
    write("interval_properties.json", {"meta": meta, "cases": interval_properties()})
    write("transpositions.json", {"meta": meta, "cases": transpositions()})
    write("scales.json", {"meta": meta, "cases": scales()})
    write("chords.json", {"meta": meta, "cases": chords()})
    write(
        "chord_identification.json",
        {"meta": meta, "cases": chord_identification()},
    )
    write("keys.json", {"meta": meta, "cases": keys()})
    write("roman_numerals.json", {"meta": meta, "cases": roman_numerals()})
    write(
        "roman_identification.json",
        {"meta": meta, "cases": roman_identification()},
    )
    write("key_spell.json", {"meta": meta, "cases": key_spell()})
    write("rhythmic_values.json", {"meta": meta, "cases": rhythmic_values()})
    write("time_signatures.json", {"meta": meta, "cases": time_signatures()})
    write("tempi.json", {"meta": meta, "cases": tempi()})


if __name__ == "__main__":
    main()
