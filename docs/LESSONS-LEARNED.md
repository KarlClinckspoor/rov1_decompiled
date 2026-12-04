# Lessons learned

What this project taught, written after Phase 5 (2026-12-04). `docs/LESSONS.md` is the other half: lessons gathered
from earlier projects before this one started. This file is about what happened here. Most of it should carry over
to *Runes of Virtue II*, which very likely uses the same engine.

## The shape of the work

- **A hand-written Game Boy game matches from day one.** The first disassembly rebuilt the ROM byte for byte, so
  the "decompilation" is all reading: separating code from data, naming routines and decoding formats. Measure
  progress by what has been read (the card in `docs/progress.svg`), not by what matches.
- **Reusing a working toolchain saved the most time.** Painter Momopie's tracer, encoder and emulator (MIT) needed
  only MBC1 → MBC2 and 4 → 8 banks. Its round-trip check (`gb_dis.py --check`) caught every regression the CSV
  inputs introduced.
- **Go for the goal's data first.** Mapping the map pipeline before reading bank 0 got the maps out within the
  first day. Most of the engine is still unnamed (19 of 412 routines), and the Cartographer didn't need it.
- **A handoff file survives a context reset.** `docs/HANDOFF.md` (state, proven facts, next steps, loose ends) let
  the work continue after the conversation was summarized. Update it at the end of every phase.

## Code and data

- **Run the game to separate code from data.** An emulator coverage run over all 188 one-player areas (12,144
  instruction starts) settled what static tracing alone guessed. Two details mattered:
  - keep opcode fetches out of the data-read log, or every routine looks like data too;
  - run areas in parallel processes, or a full run takes too long to repeat.
- **A 16-bit immediate isn't always a pointer.** `ld hl, $5296` may be a sheet base plus a frame offset, an
  edge-scroll value or a plain constant. Treated as pointers, such values split graphics sheets into false pieces.
  `refs.csv` says what each one is (a value, another bank, or `Sheet + offset`), and `data.csv` lists known data
  ranges the heuristics must skip.
- **Jump tables can be traced as code.** One was, until coverage showed it never ran; `ptables.csv` fixed it.

## Formats

- **Find the routine that reads the data before you trust what it looks like.** Twice a visual guess was wrong:
  - the font was first taken to be title-screen tiles, then a wave table at 3:`$6449`; the character routine at
    0:`$0205` gave the real mapping (three blocks, 74 glyphs);
  - 3:`$4B00` was called "40 icons" when only the first 3 are item pictures.
- **A length table may have one entry fewer than the count.** Each area set's length table has count − 1 entries:
  the last area runs to the end of the maps, and the byte after the table belongs to what follows (the talk pointer,
  the first bank-6 record). Treating the table as count entries long was wrong.
- **Every string's first byte is its key, even when it prints as a character.** Talk keys like `#`, `'`, `S` or
  `$0F` (a dictionary code) looked like text, so both decoders first guessed which strings had keys. The guess lost
  the Black Knight's third line and broke signs like "Cavern Six". Read the rule from the routine (0:`$12A4`), not
  from the bytes.
- **Control bytes can take arguments that look printable.** `$9C`, `$9D` and `$9E` each take the next byte. It was
  found when a menu printed "mushroom": the argument `$06` is also a dictionary code.
- **Not every pointer in a table is used.** Talk ids `$19` and `$1B` point into the middle of other strings. A record
  start must be pointed at *and* follow a zero byte, at or after the first real record.
- **Check decoded behaviour in the emulator.** Triggers were decoded from the bytes, then confirmed by standing on a
  trigger cell (area 0/`$19` spawned its six creatures). The decoded maps were compared with the game's own map
  buffer.

## Porting and testing

- **A second, independent decoder is a test.** UltimaCartographer's JavaScript extractor was written from
  `docs/FORMATS.md`, and its test found that the talk decoding was wrong: FORMATS said 130 of 131 people have a
  line for their own cell, but it's all 131. Compare the two decoders record by record (they now agree on every
  key).
- **Write FORMATS as a contract.** Numbered sections, exact offsets and counts you can check (638 monsters, 131
  people, 652 placed tiles, 24 prices, 649 trigger records) let another repo's tests cite them.
- **Check every printed character against the font.** A test that every character the texts print has a glyph
  caught the control-byte arguments and would catch a wrong dictionary.
- **Read the consumer's contract before writing to it.** The Cartographer's `maps()` must return a list at once; an
  async one broke the whole page. The browser check found it in one run: open the page headless early.

## Editable assets

- **The Makefile must watch every editable folder.** At first it didn't watch `assets/text/`, so text edits were
  silently not rebuilt.
- **Write a piece only when its content changes**, so `make` stays incremental and `make check` (every piece rebuilt
  byte for byte from the editable files) stays fast.
- **Maps can't change size until `src/` is frozen.** What follows them sits at fixed addresses while `src/` is
  still generated. Freezing it is the step that lets data and code move.

## Policy

- **Never commit the ROM or anything extracted from it.** `assets/` and `build/` are git-ignored, rendered PNGs
  included, since they're game art. The build checks the ROM's SHA-1.
- **Unlicensed prior work gives facts, not code.** Runes of Virtue DX charted RAM addresses and area ids; only facts
  were taken (`docs/rov-dx-facts.md`). Keep the MIT credit for the reused tools (`tools/THIRD_PARTY.md`, file
  headers).
- **Run Python that reads untrusted files with `-I`**, so a stray module beside the input can't be imported.
