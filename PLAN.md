# Ultima: Runes of Virtue (USA): disassembly plan

Goal: a documented, byte-matching rebuild of the ROM that you can study, plus an extractor
that gets every map out of it for UltimaCartographer.

## 1. What the ROM is

From the uploaded `Ultima - Runes of Virtue (USA).gb`:

| | |
|---|---|
| Platform | Original Game Boy (DMG). No Color or Super Game Boy features (header 0x143 = 0x00, 0x146 = 0x00) |
| Cartridge | MBC2 + battery (0x147 = 0x06): 16 ROM banks max, 512 × 4-bit RAM inside the MBC for saves |
| Size | 128 KiB = 8 banks of 16 KiB |
| Publisher | FCI (licensee 0xCE) |
| SHA-1 | `8d911cbbc6bd1518a85282def7f01d3add16e596` |
| Text | Plain ASCII in the ROM ("You have reclaimed the rune of…", menus, character bios), so no text table to crack |
| Modes | One player and two player (link cable), each with high scores |

A quick count of CALL/RET opcodes and entropy per bank suggests where the code is:

| Bank | CALLs | RETs | Probably |
|---|---|---|---|
| 0 | 654 | 175 | engine core (always mapped) |
| 1–3 | 150–200 | 26–67 | code mixed with data |
| 4–6 | 27–61 | 3–12 | mostly data: maps, graphics, possibly compressed |
| 7 | 264 | 32 | code |

The menu text and character bios are near the end of bank 3 (file offset 0xFB21 onwards) and the rune
messages are at the end of bank 1 (0x7EF4).

These are only guesses at this point. Step 3 replaces them with real coverage data.

## 2. What the two repos can and can't do here

**snes2asm can't read this ROM.** It disassembles 65816 code (the SNES CPU) and the Game Boy uses an SM83, so
neither its instruction decoder nor its LoROM/HiROM mapping applies. Its design is still worth copying: a YAML
file that says which regions are code, data, graphics, tilemaps, text or compressed data, which the disassembler
reads to produce a project that rebuilds. The Game Boy tool that works this way is **mgbdis** (Python, writes
RGBDS source, reads a `.sym` file of labels and data regions). snes2asm would become useful later for the SNES
version of *Runes of Virtue II*.

**The decompilation skills are written for compiled C/C++.** `matcher`, `permute`, `wall-identifier` and
`helper-recovery` exist to make C source compile to the same bytes. A 1991 Game Boy game was almost certainly
written by hand in assembly, so there's no compiler output to match: a disassembly matches byte for byte as soon
as it's produced. The parts that still help:

- `orchestrator`: parallel work in git worktrees, e.g. one lane per bank or subsystem, merged through a fixed
  review step.
- The `AGENTS.md` template: a project guide giving the commands, conventions and the byte check every change
  must pass.
- `decomp-code-rules` naming and layout ideas, adapted to assembly.

So "decompiling" here means a **pokered/pokecrystal-style disassembly**: RGBDS source with real labels, constants,
structs and extracted assets, which rebuilds the identical ROM. Readable pseudo-C for each routine can go in
comments or docs. A C rewrite is a separate, optional project for later (§8).

## 3. Phases

### Phase 0: Repo and build (short)

- Toolchain: RGBDS (`rgbasm`, `rgblink`, `rgbfix`, `rgbgfx`), Python 3, make. Disassembler: adapt Painter Momopie's
  MIT-licensed `sm83.py`/`gb_dis.py`/`emu.py` (CSV-driven, with a round-trip check; see `docs/LESSONS.md`), changing
  MBC1 to MBC2 (`ld [$2100],a`) and 4 banks to 8. mgbdis is the fallback.
- Layout:
  ```
  baserom.gb        (gitignored, never committed; checked by SHA-1)
  Makefile          make → rov1.gb; make compare → checks the SHA-1
  src/bank_00.asm … bank_07.asm, then split by subsystem as they get understood
  include/          hardware.inc, constants, macros, WRAM/HRAM layout
  assets/           data regions as INCBIN, extracted from your ROM, gitignored
  labels.csv seeds.csv tables.csv   disassembler inputs
  REVERSE.md dead_ends.md docs/HANDOFF.md   task list, failed approaches, handoff (docs/LESSONS.md)
  tools/            our Python scripts (extractors, asset converters)
  docs/             memory map, map format, notes
  AGENTS.md         project guide for Claude (from the skill's template)
  ```
- `.gitignore` for `*.gb`, `*.sav` and build output. The ROM itself is copyrighted; the repo holds only source
  and tools.
- CI (GitHub Actions) can't test against the ROM because it isn't in the repo. Locally, `make compare` is the gate.

### Phase 1: First disassembly that rebuilds

- Run the disassembler on the ROM, seeded with the vectors and the facts in `docs/rov-dx-facts.md`, to get eight bank files that rebuild byte for byte. Commit that as the baseline.
- From then on every commit must pass `make compare`. That's the whole "matching" requirement.

### Phase 2: Separate code from data

A first-pass disassembler guesses wrong where data looks like code and the other way round. To fix that:

1. **Runtime coverage.** Use an emulator with a code/data logger (Mesen 2 has one for Game Boy; Emulicious and
   SameBoy have tracing) and play through: title, both character choices, every town, every dungeon, the two-player
   mode, saving and loading, the ending. The log marks which bytes ran as code and which were read as data, and
   from which bank.
2. **Static tracing.** Follow jumps, calls and jump tables (`rst` targets and `jp hl` dispatch tables are common in
   this era). Find every ROM bank switch: on MBC2 a write to 0x2000–0x3FFF with address bit 8 set (the game will
   use one address, often 0x2100). That identifies the far-call helper and every bank's entry points.
3. Feed the result back through `labels.csv`/`seeds.csv`/`tables.csv` and regenerate, until nothing in the coverage log disagrees.

### Phase 3: Map the engine, maps first

Much of this is already charted by the RoV DX colorization project (see `docs/rov-dx-facts.md`): area ids,
the 16×16 map buffer at `$C600`, metatile slots, the warp list and the loader's bank 1 addresses. Start by
confirming those in the disassembly; that saves most of steps 1–2. The open problem is the per-area data in
bank 4 (graphics list at 4:`$4CC8` for area `$18`, then probably its warps, then the map encoding).

Since the end goal is maps, start with the map pipeline rather than reading bank 0 top to bottom:

1. **Find the map buffer in RAM.** Enter a level in the emulator, watch which WRAM area is filled, then put a
   write breakpoint on it. The routine that fills it is the map loader.
2. **Work back to ROM.** The loader reads a level table (likely a pointer table indexed by a level number, with a
   bank byte per level). Name it, then decode one entry by hand.
3. **Decode the format.** Expect some mix of: map dimensions; a grid of metatile numbers (Game Boy games
   usually build 16×16 metatiles from four 8×8 tiles); a metatile → tile table; per-level tileset graphics in 2bpp;
   object lists (chests, doors, switches, levers, secret walls, traps); monster spawn lists; NPCs and their dialogue;
   exits and stairs linking levels. If the grid is compressed (banks 4–6 look dense), name and document the
   decompressor and write it again in Python.
4. **Prove it.** A Python script renders every level to PNG. Compare each against stitched emulator screenshots.
   Wrong pictures mean the format isn't fully understood yet.
5. Write `docs/map-format.md` with the format, offsets and every value's meaning.

Then the rest of the engine, roughly in this order: memory map (WRAM/HRAM variables), main loop and game states,
input, the player and items, monsters and their AI, combat and stats, text and dialogue, save format (MBC2 RAM),
two-player link protocol, sound driver.

### Phase 4: Assets that rebuild

- Graphics: 2bpp tiles → PNG (`rgbgfx` converts back at build time), so the art can be viewed and edited.
- Maps and tables: generated `.asm`/`.inc` from readable source files (or kept as `db` blocks with labels and
  constants if regenerating would be fiddly).
- Text: plain ASCII, so `db "…"` with the game's control codes as named constants.

### Phase 5: UltimaCartographer

As with the other games, Cartographer writes its own extractor by reading this repo. So what this repo owes it is
`docs/FORMATS.md` with numbered sections, exact offsets and checkable counts (`docs/LESSONS.md`, maps section).


UltimaCartographer's pattern (from its README and `js/app.js`): an extractor in `tools/` reads the original game
file (and the sibling `*-decompiled` repo if needed) and writes `data/<game>/`; a module `js/games/<game>/index.js`
implements the viewer contract; the game goes into `js/games/index.js`; a test goes into `tests/`.

For Runes of Virtue:

- `tools/extract-rov1.mjs path/to/rov1.gb`: checks the SHA-1, then writes
  - `data/rov1/tiles.png`: every metatile used, one sheet per tileset (or one sheet with an offset per tileset);
  - `data/rov1/rov1.json`: per map its id, name, group (Britannia / towns / dungeons, as the game groups them),
    size, metatile grid, tileset, objects, monsters, NPCs and exits.

  It should port the Python decoder from Phase 3 one-for-one, the way `akgen.js` ports `u0-decompiled/tools/akmap.py`.
- `js/games/rov1/index.js`:
  - `maps()`: each level, grouped.
  - `render()`: draws the grid from the tile sheet (`images` or `draw()`), SVG layers for objects, monsters, NPCs,
    hidden switches/secret walls and exits, `features` for search, and `cell()` popups (what's in a chest, what a
    lever opens, NPC dialogue) with `links` from stairs and exits to the map and square they lead to.
  - `info`: the side panel, e.g. the dungeon's rune and what it takes to get through.
- Add it to `GAMES`. Where it goes in the list is up to you (it's a side story, like the note on `drash`).
- `tests/rov1-data.test.mjs`: map count, sizes, every exit lands on a real map and square.

### Phase 6: Full documentation (ongoing)

Name every routine and variable, comment every routine with what it does (pseudo-C where helpful), and split
the bank files by subsystem. Progress measure: the share of ROM bytes covered by named labels and documented
data, reported by a small script, much like the skill's match percentage.

## 4. How Claude does the work

- An `AGENTS.md` adapted from the skill's template: build and compare commands, naming rules
  (`CamelCase` routines, `wCamelCase` WRAM, `hCamelCase` HRAM, `CONSTANT_CASE`, as in pret), and the rule that
  every change must pass `make compare`.
- Only `orchestrator` is worth installing. Once Phase 2 is done, lanes split cleanly by bank or subsystem.
- Phases 0–2 need one session and no parallel work. Map decoding (Phase 3) is done headless: Claude pokes RAM,
  sets breakpoints and renders screens in a headless emulator, and you check the results.

## 5. Decisions (2026-12-04)

1. **Source form:** byte-matching RGBDS assembly first. Pseudo-C goes in comments and docs; a C port can come later.
2. **Emulator:** headless only. Claude drives a headless emulator in the container (Painter Momopie's `emu.py` or
   PyBoy); nothing needs your machine.
3. **Visibility:** public, like the other decomps, with progress published on bytematch.dev. The repo never holds the
   ROM or anything extracted from it.
4. **UltimaCartographer placement:** by release date. Runes of Virtue came out in Japan in December 1991 (USA:
   April 1992), so it goes after Martian Dreams (1991) and before Ultima Underworld (March 1992).

## 6. Later

- *Runes of Virtue II* (Game Boy) very likely reuses this engine, so most of the work carries over. The SNES
  version of RoV II is where snes2asm comes in.
- A C port built on the documented disassembly.
