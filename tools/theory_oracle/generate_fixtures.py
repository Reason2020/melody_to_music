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
from music21 import interval as m21interval
from music21 import pitch as m21pitch
from music21 import scale as m21scale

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


def main() -> None:
    meta = {"generator": "music21", "music21Version": music21.__version__}
    write("notes.json", {"meta": meta, "cases": notes()})
    write("intervals_between.json", {"meta": meta, "cases": intervals()})
    write("interval_properties.json", {"meta": meta, "cases": interval_properties()})
    write("transpositions.json", {"meta": meta, "cases": transpositions()})
    write("scales.json", {"meta": meta, "cases": scales()})


if __name__ == "__main__":
    main()
