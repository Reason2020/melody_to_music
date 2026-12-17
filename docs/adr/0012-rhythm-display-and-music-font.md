# 0012 — Showing rhythm: beat grid plus note symbols from the Bravura font

**Status:** Accepted (2026-12-17, product owner)

## Context
M10 adds rhythm. The product owner chose to show it **both** ways (decision,
2026-12-17):
- a **beat grid**: one box per note, as long as its value, on a bar of beats.
  It is the main editing surface and fits singing input later (ADR 0011).
- **note-value symbols** (whole note … sixteenth note, rests, dots) as labels
  and in lesson text.

The app has no music notation today. Unicode has musical symbols (𝅝 𝅗𝅥 ♩ ♪
𝅘𝅥𝅯 and rests), but whether they render depends on the system fonts, and
iOS and Android differ. Lessons need them to look the same on every device.

## Alternatives considered
| Option | For | Against |
|---|---|---|
| **A. Bravura, unmodified OTF as an app asset** | The reference SMuFL font (Steinberg, used by Dorico). Correct engraving. Licence: **SIL Open Font License 1.1**: free to embed and redistribute, also commercially | Adds the full font file to the app. Size to be measured when added. Must ship the OFL text and credit |
| B. Bravura subset (only the glyphs we use) | Small asset | Under the OFL a subset is a *derivative font*: it **must not be called "Bravura"** (Reserved Font Name), must stay OFL, and needs a build step (e.g. fontTools `pyftsubset`) |
| C. Draw the symbols ourselves (`CustomPainter`) | No asset, no licence | Rests and flags are fiddly to draw well; we would maintain our own engraving |
| D. Unicode symbols from system fonts | Nothing to ship | Rendering differs by device; missing glyphs show as boxes |

## Decision
- **Grid** (always): a shared widget in `lib/shared/music_ui/` drawing beats,
  bar lines and note boxes from the engine's ticks. Colours follow the theme
  and `AppPalette`; it must pass the accessibility suite. Each box has a
  spoken label (e.g. "C4, quarter note, beat 2").
- **Symbols**: option **A**, Bravura unmodified, using SMuFL code points
  through a small Dart map (note value → code point). Symbols are always
  paired with words or a semantic label; they never carry meaning alone.
- Credit Bravura (copyright Steinberg Media Technologies GmbH, OFL 1.1)
  in-app next to the Salamander piano credits, and include the OFL text with
  the font asset.
- If the measured file size is a problem, move to option B with a renamed
  font (e.g. "MtmMusicSymbols") built by a script in `tools/`, and record
  that in a new ADR.

## Consequences
- One font asset and one licence notice added to the app.
- Staff notation (pitches on a staff) is **not** decided by this ADR. The
  font would support it later.
- Lesson text can use the symbols, rendered with the asset font.

## Sources (accessed 2026-12-17)
- [Fontsource: Bravura](https://fontsource.org/fonts/bravura/about): Steinberg copyright, Reserved Font Name "Bravura", SIL OFL 1.1.
- [Bravura repository mirror](https://github.com/lenmus/bravura): free to download, use, embed and redistribute, including in commercial software.
- [Steinberg blog, "Introducing Bravura"](https://blog.steinberg.net/2013/05/introducing-bravura-music-font/) (2013): cannot be sold on its own; derivatives may not use the name and keep the same licence.
- [W3C SMuFL 1.4 implementations](https://www.w3.org/2021/03/smufl14/about/implementations.html) and [smufl.org fonts](https://www.smufl.org/fonts/).
- To verify when adding the asset: the licence file in the official `steinbergmedia/bravura` repository, and the font's file size.
