# Plan: turn the progress bar green

Written 2026-12-05. The card (`docs/progress.svg`, `tools/progress.py`) turns a tile green when its routine has a real
name instead of the tracer's `L_bb_aaaa`. Today 19 of 412 routines are named. This plan gets the other 393 named,
with names that are true. Nothing here has been started, and no workers have been issued.

**Revised 2026-12-06.** Phase A is done (xref, probe, NAMING.md, the honest card, coverage scenarios) and B1 named
the core bank-0 utilities. The total grew from 412 to 446 because a tracer bug hid routines that coverage traced
before `orphan_scan` ran (dispatch-table entries, mostly bank 2): they had no label at all. Fixed in
`tools/gb_dis.py`; the per-bank counts in §2 are therefore lower bounds, bank 2 especially.
Phase B runs as five parallel proposal lanes (B2–B6, `docs/BRIEF-naming.md`); the integrator applies and reviews.
**B2–B6 integrated:** 365 of **445** routines named (82%). Bank 2 turned out to be two subsystems: 20 sound
routines and 55 creature-AI routines; the per-type AI behaviour handlers fell between B3 and B4 and are B7's
scope, with B3's decoded dispatch table (`build/b3/tables-decoded.txt`) and B4's slot layout as input.
See `docs/ENGINE.md`, `docs/FINDINGS.md`, `names/notes-b*.md`.

**Final (2026-12-06): 440 of 445 named (98.9%)** after B7 (45 AI/sound handlers) and the integrator's leftovers
and data-block passes. Five fragments remain unnamed on purpose. The plan's §8 follow-ups (data/RAM card,
freezing `src/`) and the C port are the next work; `docs/LESSONS-LEARNED.md` records what the campaign taught.

## 1. What "done" means

A routine counts as done when:

1. it has a name in `labels.csv` that says what it does (`CamelCase` verb phrase, pret style: `LoadAreaObjects`,
   `PlaySfx`), and a one-line comment;
2. the name is backed by evidence: what it reads and writes, who calls it, and for anything not obvious, a check in
   the emulator;
3. the RAM it uses has names too, as far as its meaning is known (`wCamelCase` in `src/constants.inc`);
4. `make compare`, `make check` and `tools/progress.py --check` pass.

A wrong name is worse than `L_00_064a`, because nobody looks again. If the meaning isn't clear, the routine stays
unnamed (yellow or grey), not `Unk...`. To keep the card honest, step A5 makes `progress.py` count `Unk`/`Maybe`
names as not done.

## 2. The size of the job

| Bank | Unnamed | Instructions | Not reached by coverage | Probably (from the registers it touches) |
|---|---|---|---|---|
| 0 | 215 | 8,329 | 55 | engine core: input, LCD/OAM, link cable (69 serial accesses), area loading, map, text |
| 1 | 40 | 2,923 | 26 | map drawing, objects, creatures; some link code |
| 2 | 52 | 3,576 | 8 | the sound driver (45 sound-register accesses, nothing else) |
| 3 | 37 | 1,670 | 14 | screens and menus (LCD, OAM), some link code |
| 7 | 49 | 1,622 | 26 | screens (title, status, ending?) and some link code |
| **all** | **393** | **18,120** | **129** | |

- Routine size: median 19 instructions, 90th percentile 107, largest 754.
- 137 are leaves (they call no other routine), a good place to start in each subsystem.
- The most-called unnamed routines are all in bank 0: `L_00_064a` (34 callers), `L_00_19f5` (20), `L_00_01c2` (19),
  `L_00_0153` (17, the joypad reader), `L_00_01b5` (17), `L_00_030f` (16), `L_00_078f` (15), `L_00_043d` (15).
  Naming the top 40 makes every other routine easier to read.
- RAM: 238 distinct WRAM addresses are still written as numbers, and only 13 constants have names. Routine names
  and RAM names have to grow together.
- The 129 routines that weren't reached hold 4,610 instructions. The coverage run only did the intro and walked
  every one-player area; it never visited the title options, saving and loading, dying, the two-player game,
  shops, the inventory screen or the ending.

## 3. Phase A: tools and groundwork (one session, before any naming)

- **A1. Call graph and RAM cross-reference** (`tools/xref.py`). For each routine: callers, callees, and the WRAM/HRAM
  addresses it reads and writes. Its output gives the work order: leaves first, and most-called first within that.
  It also answers "who writes `$D135`?" in one command.
- **A2. Probe a routine in the emulator** (`tools/probe.py`, on top of `tools/emu.py`). Play to a state, break when
  a routine is entered, and dump its registers and the RAM it changed by the time it returns. That's the evidence for
  names that aren't obvious from the code.
- **A3. Coverage for the parts not reached.** Add scenarios to `tools/coverage.py`, then fold the new
  `coverage.csv` into the tracer:
  - title screen options, a new game with each character, continue from a save (MBC2 RAM);
  - dying and continuing; the inventory and status screens; buying in a shop;
  - collecting a rune; the ending (teleport to the last area, set the rune count at `$D135` to 8);
  - two-player mode. The link cable needs a partner, so the emulator gets a loopback or a second instance; if
    that's too costly, read the link code statically and test only the handshake.
- **A4. Naming conventions** (`docs/NAMING.md`): routine verbs, `w`/`h` RAM prefixes, constant names, local-label
  rules, prefixes per subsystem (`Sfx`, `Link`, `Map`, `Text`), and when to leave a routine unnamed.
- **A5. Make the card honest.** `progress.py` counts `Unk*`/`Maybe*` names as not done. Add a lint for duplicate
  names and for every `labels.csv` row with a name but no comment.
- **A6. Labels that can be edited in parallel.** Split `labels.csv` into `labels/bank_00.csv` … `bank_07.csv` (and
  RAM names by area of WRAM), so two lanes never edit the same file. `gb_dis.py` reads all of them.

Gate: `make compare`, `make check` and `gb_dis.py --check` pass; the card hasn't moved; xref and probe work on a
named routine (`EnterArea`).

## 4. Phase B: naming, by subsystem

Each step names its routines and RAM, writes what it learned into `docs/` (FORMATS for data, a new
`docs/ENGINE.md` for how the code works), and regenerates the card. Steps B2–B6 are independent once B1 is done.

| Step | Scope | Routines (about) | Why this order | How to name with confidence |
|---|---|---|---|---|
| B1 | Bank-0 utilities: the 40 most-called routines and their leaves (copy, fill, multiply, random, joypad, wait VBlank, OAM, put tile, print character) | 60 | everything else calls them | short, read directly; probe where unsure |
| B2 | Areas, maps, objects, triggers, talk, sprites (banks 0–1) | 70 | `docs/FORMATS.md` §1–8 already decodes their data | match each routine to the format it reads (`EnterArea`, `ReadMapBits`, the trigger code at 0:`$15C3`, the text routine at 0:`$126E`, the sprite loader at 0:`$2945`) |
| B3 | The sound driver (bank 2) | 52 | self-contained | standard driver layout: entry, per-channel update, notes, envelopes, tables; probe by calling its entry points in the emulator and watching the sound registers |
| B4 | Player, creatures, combat, items, inventory, shops (banks 0–1) | 80 | the game logic; needs B1–B2 names | probe with the emulator: move, fight, pick up, buy |
| B5 | Screens: title, menus, status, death, ending, high scores (banks 3, 7, part of 0) | 70 | needs A3's coverage | screenshot each state, and find the routine that draws it |
| B6 | Link cable and the two-player game (serial code in banks 0, 1, 3, 7) | 40 | needs A3's link scenario or a careful static read | protocol bytes, master/slave roles, documented in ENGINE.md |
| B7 | What's left: anything still unreached, dead code, oddities | 20 | last | dead code gets a real name (`UnusedFoo`) only if what it does is clear |

The counts are estimates; A1's call graph settles the real lists.

## 5. Order and effort

In one session at a time, about 8–10 sessions:

1. A (1 session).
2. B1 (1 session, bank 0's top routines).
3. B2 (1 session, mostly confirming against FORMATS).
4. B3 (1 session).
5. B4 (2 sessions; the biggest piece of real reading).
6. B5 (1–2 sessions).
7. B6 (1 session; more if the link needs an emulated partner).
8. B7 and an audit (1 session).

With workers (only when you say so), after A and B1 are merged, B2–B6 can run as parallel lanes. Each lane:
- owns its banks' label files and its RAM range, as in step A6;
- works in its own git worktree;
- merges only after `make compare`, `make check`, `gb_dis.py --check` and `progress.py --check` pass, and after a
  reviewer who didn't write the names checks a sample of 10 against the code.

Five lanes would cut the wall-clock time to about 4 sessions, at a higher token cost.

## 6. Checks that keep the names true

- Each step ends with a review pass: someone other than the namer reads a random 10% of the new names against the
  code and the probe output, and every disagreement is fixed or the name dropped.
- Claims about behaviour (what a routine computes, when it runs) are checked in the emulator, as the triggers were.
- `docs/ENGINE.md` grows with each step: a section per subsystem saying how it works, citing routine names. A name
  that ENGINE.md can't explain is suspect.
- UltimaCartographer's `tests/rov1-data.test.mjs` keeps passing, since B2 may refine FORMATS.

## 7. Risks

- **Names that fit the metric but not the code.** Mitigated by §1's rules, A5's lint and the review pass.
- **The link cable.** Two-player code may stay unreached without an emulated partner. B6 can fall back to a static
  read, but names there will be less certain.
- **Big routines.** Ten routines are over 300 instructions. Name them by what they do as a whole, and give their
  local labels names too, or they stay unreadable even when green.
- **Generated source.** `src/` is still regenerated from the CSVs, which suits naming. Freezing `src/` (for moving
  code and data) is a separate step after this plan.

## 8. After green

The card measures routines only. The same work should also cover:
- data blocks: 21 of 128 named today;
- RAM: 238 addresses;
- local labels inside big routines.

Next, a second card or a JSON field could track data and RAM, and `src/` can be frozen and split by subsystem
(PLAN.md Phase 6).
