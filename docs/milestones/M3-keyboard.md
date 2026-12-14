# M3 — Interactive keyboard, note identification, half/whole steps

**Status:** Done in code; awaiting a check on iPhone (2026-12-14).

## Acceptance criteria
| # | Criterion | Verified by |
|---|---|---|
| 1 | Realistic layout: narrow, shorter black keys in 2+3 groups; fixed ivory/black colours in light *and* dark theme | `keyboard_layout_test`, rendered image check (dark theme) |
| 2 | Multi-touch and glissando; each touch plays a note via `AudioEngine`, releasing it fades | `keyboard_explorer_cubit_test`, page test (fake engine) |
| 3 | Tapping a key names it; black keys show both spellings; plus octave, MIDI number, frequency | `descriptions_test`, page test |
| 4 | Labels can show all keys, C only, or none; black keys can prefer sharps or flats | cubit test |
| 5 | Steps mode: distance in semitones, named half and whole steps, numbered path, E–F / B–C explained | `descriptions_test`, page tests |
| 6 | Landscape and full-screen on phones; octave shift within C1–C8 | cubit test, 740×360 overflow test |

## Where things live
- `lib/shared/music_ui/piano_keyboard/`: `KeyboardLayout` (pure geometry and
  hit-testing) and `PianoKeyboard` (widget). Reused by lessons from M4.
- `lib/features/playground/keyboard_explorer/`: `domain` (note/step
  descriptions), `application` (cubit), `presentation` (page).

## Theory notes
- Steps are counted in semitones (pitch distance). Interval *names* depend on
  spelling and are taught in M5.
- Context-free keys are spelled with `Note.fromMidi` (sharps or flats as the
  user chooses), per ADR 0002. Only single-accidental alternatives are shown
  (E = F♭, F = E♯, B = C♭, C = B♯).

## Open
- Glissando and multi-touch feel need a real device.
- Keyboard size: 2 octaves by default; `setOctaves` exists but has no control in the UI yet.
