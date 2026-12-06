# Naming conventions

For `labels.csv` (routines and data), `src/constants.inc` (RAM) and the comments beside them.
From `docs/LESSONS.md` (u2/u3 NAMING.md plus pret), adapted to this project. PLAN-NAMING.md §1 says when a
routine counts as named; this file says how the names are written.

## Routines

- `CamelCase` verb phrase: `LoadAreaObjects`, `PlaySfx`, `WaitVBlank`. The verb comes first.
- Keep the game's own terms: champion, rune, area (not "level"), Cavern of Hatred, talk (the game's dialogue
  records), slot (a metatile slot), set (an area set).
- Subsystem prefixes where they help reading: `Sfx…`/`Sound…` (bank 2), `Link…` (serial / two-player),
  `Map…`/`Area…` (loader and drawing), `Text…` (talk and printing), `Oam…`/`Lcd…` (display).
- A name must be backed by evidence: what the routine reads and writes, who calls it, and for anything not
  obvious a check in the emulator (`tools/probe.py`). Write the evidence in the comment or `docs/ENGINE.md`.
- **A wrong name is worse than no name.** If the meaning isn't clear, leave the routine as `L_bb_aaaa`.
  Never `Unk…` or `Maybe…` for a routine: `tools/progress.py` counts those as not done.
- Dead code gets a real name (`UnusedFoo`) only if what it does is clear; otherwise it stays unnamed.
- Every named routine gets a one-line comment in `labels.csv`: what it does, and its in/out registers when
  they carry meaning (`A = object type`, `HL = pointer to …`). Long explanations go to `docs/ENGINE.md`.

## Local labels

- Branch targets inside a routine are generated as `.L_bb_aaaa` by the tracer. Naming them is optional but
  welcome for big routines: add a `labels.csv` row with a `.CamelCase` name scoped by the routine
  (RGBDS local labels), e.g. `.loopCells`. Local names must not repeat within one routine's scope.
- Do not rename a local label to a global one: that changes the routine count on the card.

## RAM (`src/constants.inc`)

- `wCamelCase` for WRAM ($C000–$DFFF), `hCamelCase` for HRAM ($FF80–$FFFE), `rFoo` for I/O (already in
  `hardware.inc`), `CONSTANT_CASE` for constants.
- Name a variable once its meaning is known from at least two uses, or one use plus an emulator check.
  Buffers get their extent in the comment (`wCreatureSlots EQU $d000 ; 16 slots of 16 bytes`).
- Unknown parts of a known structure stay numbers; don't invent names for them.
- RAM names are applied centrally (one file, `src/constants.inc`): lanes propose them in their report.

## Data labels

- Data blocks keep `D_bb_aaaa` until their format is known, then a `CamelCase` noun (`CreatureTemplatesA`).
  Tables say what they hold and their extent in the comment.
- `Unk_…` is allowed for data blocks of unknown use (the card counts data separately), not for routines.

## Mechanics

- Names go in `labels.csv` (`bank,addr,name,comment`); the tracer refuses duplicate names.
- Regenerate with `python3 -I tools/gb_dis.py --write`, then `make compare`, `make check`,
  `python3 tools/progress.py` and `python3 tools/progress.py --check` must all pass.
- `src/` is generated: never hand-edit it. Address changes come only from the CSV inputs.
- Cross-reference before naming: `python3 -I tools/xref.py 0:064a` (callers, callees, RAM, source),
  `python3 -I tools/xref.py --ram d135` (who touches a variable), `--order` (leaves first, most-called first).
