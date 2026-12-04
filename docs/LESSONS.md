# Lessons learned from earlier projects

Collected 2026-12-04 from:
- your own decomps: u0, u1, u2, u3 and u6se (`KarlClinckspoor/*-decompiled`);
- two Game Boy disassemblies made with AI: Painter Momopie (`Tenome/Painter-Momopi-Decompilation`, MIT) and
  BattleTanx (`TheGh0stShip/BattleTanx-GBC`, GPL-3.0);
- two GBC colorization projects by struktured-labs: Runes of Virtue DX (`ultima-rov-dx`, same ROM as ours, no license)
  and Penta Dragon DX (`penta-dragon-dx`).

The source of each lesson is in brackets.

## What to reuse rather than build

- **Painter Momopie's toolchain** [Momopi `AGENTS.md`, `CLAUDE.md`]. It is MIT-licensed, so we can adapt it with
  credit. The pieces:
  - `tools/sm83.py`: instruction table and encoder.
  - `tools/gb_dis.py`: tracing disassembler. It regenerates `src/bank_NN.asm` from the ROM plus `labels.csv`
    (`bank,addr,name,comment`), `seeds.csv` (entry points), `tables.csv` (jump-table lengths) and `nocode.csv`.
    `--check` proves the round trip.
  - `tools/emu.py`: headless emulator in pure Python, usable as a library to jump into a routine and render it.
  - `tools/coverage.py`, `callgraph.py`, `ram_map.py`, `rename_label.py`.
  - `tools/report.py`: progress report in objdiff format for bytematch.dev.

  Two things need changing:
  - MBC1 → MBC2. RoV writes `ld [$2100],a` 113 times, all in bank 0, and keeps no RAM shadow of the bank
    (checked against the ROM).
  - 4 banks → 8.
- **The data policy** [Momopi]. Data regions are `INCBIN "assets/bank_NN/AAAA_Label.bin"`, extracted from your own
  ROM into a git-ignored `assets/`, so the repo holds no game data. BattleTanx commits its assets sliced from the
  ROM; we shouldn't.
- **mgbdis** is the fallback if Momopi's tools don't adapt well.

## Gates and verification

- **One gate: the whole ROM's SHA-1, after every change.** Build the compile/compare loop first; it's "the biggest
  single saving" [u0 `PLAN.md` #3, u3 `PLAN.md` #1].
- **Generate the source once, then freeze `src/` and edit by hand.** Generators never write to it again
  [u3 `HANDOFF.md`, Momopi `AGENTS.md`]. Until then, regenerate from the CSVs freely.
- **Prove the source is relocatable.** Pad between sections and check that only addresses move, then play the
  shifted build: a shift test can't see an address still written as a number [u2/u3 `HANDOFF.md`, BattleTanx
  `relocation_audit.py`]. Do this before the big naming push [u3 `PLAN.md` #8].
- **Account for every ROM byte exactly once.** Use a range map of code, data and padding, and report what's left
  [BattleTanx `rom_range_map.py`].
- **Prove that a rename-only commit changed only names and comments** (`lint.py --code-unchanged REV`, u2/u3).
- **"Tools must not lie."** If a difference looks impossible, check the tool first [u0 `PLAN.md` #7]. Mutation-test
  checkers [u2]. Exporters must refuse a lossy round trip [BattleTanx `TOOLS.md`].
- **Mark every claim "checked in play" or "unverified"** [u2 `FINDINGS.md`]. Record no fact that wasn't observed
  in the verified ROM, and cite the probe or offset [rov-dx `AGENTS.md`].
- **Names need evidence: behaviour, callers, data flow, or the game's own text.** "Appearance alone is insufficient
  for gameplay names" [BattleTanx `PROVENANCE.md`].
- **Commit early.** A session that ended mid-write once left a tool as all zero bytes [u0 `HANDOFF.md`].

## Workflow

- **Phases** [u3 `PLAN.md` §3]:
  1. skeleton;
  2. generate and iterate until identical;
  3. make it relocatable;
  4. decode the data formats;
  5. split into modules by subsystem;
  6. name and comment.

  Each phase ends identical, committed, with `HANDOFF.md` updated.
- **`dead_ends.md`** [Momopi]. After about 10 tool calls without progress, write down what was tried, why it failed
  and the better approach, then split the task. Every session reads it first.
- **A task list in `REVERSE.md` (`- [ ]` items) plus `re_loop.sh`** [Momopi]. The script runs headless Claude
  sessions one task at a time with a fixed tool allowlist. Each session must write findings after every 2–3 tool
  calls rather than at the end.
- **Data the code copies to RAM and runs there** needs base+offset labels [u3]. RoV builds code at `$D800` (tile
  program) and copies the DMA routine to `$FF80`.
- **Keep dead code and patches as labelled bytes** (`Dead_…`). Bugs go in `FINDINGS.md`, never in code comments as
  fixes [u0 `PLAN.md` #13].
- **A module cut must not split a `jr`** (8-bit relative branch) [u2].

## Parallel agents

- **Only after the source is relocatable.** Each agent gets a disjoint address range, its own work files and a
  written brief; one integrator merges [u3 `PLAN.md` #12].
- **Brief template** [u3 `BRIEF-naming.md`, u1 `AGENT_BRIEF.md`]:
  - goal, then the docs to read first;
  - exact commands;
  - rules: edit only your files, build into `build/<id>`, don't commit, don't touch docs or shared tools, report
    tool bugs;
  - what to produce;
  - final report under 25 lines.
- **Seed about 150 core names first, then fan out** [u3 phase 6]. Names shared across modules are proposed in
  `names/proposed-<id>.map` and applied centrally. Local labels are prefixed with their routine's name so workers
  don't pick the same names.
- **Set a time limit per item, then mark it and move on** [u1].
- **Test a brief on a small unit first** [u0 `PLAN.md` #11].
- **Use a shared notes file that later workers start from** [u6se `WRITEUP.md`].

## Emulators and runtime probing

- **PyBoy** is good for fast, deterministic headless probes: RAM pokes, hooks on bank:addr, savestates, scripted
  routes. It isn't accurate for timing: it allows VRAM and OAM writes during mode 3 [Penta Dragon `CLAUDE.md`,
  rov-dx]. Banked reads that end at `$A000` fail, so read row by row [Penta Dragon].
- **SameBoy (instrumented) or mGBA** are the authorities for pixels and timing [rov-dx `hardware_timing.md`, Penta
  Dragon]. Map extraction barely needs timing accuracy, so PyBoy or Momopi's `emu.py` is enough for us.
- **Run one emulator at a time.** Never `pkill`/`killall`, because other sessions run their own [rov-dx `AGENTS.md`,
  u0 `HANDOFF.md`].
- **Savestates belong to one exact ROM build and model.** Record the SHA and scene with each [rov-dx
  `save_states/README.md`].
- **To find "which PC wrote X"**, rov-dx wrote a small SM83 interpreter with MBC2 support (PyBoy can't answer it).
  An emulator with write watchpoints, or Momopi's `emu.py`, does the same.
- **Probe techniques that worked on this exact ROM** [rov-dx `areas.md`, `dungeons.md`, `ending.md`]:
  - Poke the warp list at `$C560` to teleport to any area id, then walk each area's warps breadth-first. This
    enumerated every area.
  - Area ids above `$55` (flag 0) or `$65` (flag 1) make the loader read text as map data: the valid range ends
    there.
  - Script navigation from `$FF91` (player cell) and `$D12F` (area id).
  - Name places from the game's own text by hooking the dialog box at 0:`$1323`.
  - Shortcuts: `$D135=$FF` starts the ending; force-calling 0:`$14BD` reaches the 2-player-only screens.
  - Teleport by calling the game's own entry handler. Jumping into the middle of a routine froze Penta Dragon.
- **Mistakes they recorded**:
  - A "feature" was never actually called. It was caught by grepping the built ROM for the CALL bytes.
  - One conclusion mixed up two separate bugs.
  - A speed probe skipped the frame counter. It was caught with a null control.
  - A scratch byte collided with a game buffer.
  - rov-dx took 0:`$0AEB` and 0:`$14FF` for map screens, and Selfishness areas `$45/$46/$4C` for surface areas.

  In short: confirm with a second, independent method before writing a fact down.

## Maps and data formats

- **Render to confirm a layout.** A wrong picture means the format isn't understood yet [u3 `HANDOFF.md`]. Compare
  against the running game, and write down when that hasn't been done yet [u0].
- **`FORMATS.md` marks every statement as sure, likely or open**, and a `check` command parses every instance
  [u3 `FORMATS.md`].
- **Rendered PNGs go to `build/` and aren't committed.** They're the game's art [u3]. Screenshots of the running
  game for docs are fine [Momopi `CLAUDE.md`].
- **The extractor model is u6se's `dialogue_export.py`**: no dependencies, a `--check` mode, committed JSON output.
- **How UltimaCartographer gets its maps** (its own `tools/extract-*.mjs` and `tests/`, which Cartographer's
  sessions wrote by reading the decomps; UW1/UW2/U8/U9 are the exceptions):
  - The extractor reads the original game files. Its header cites the decomp section it implements, e.g.
    `// Formats: u3-decompiled/docs/FORMATS.md sections 2-4`.
  - Tables that live in code are read from the decomp's source, which is passed as a second argument (u2 reads
    `src/U2DATA.ASM`, u4 the port's C).
  - `tests/<game>-data.test.mjs` checks the output against counts and facts quoted from the decomp's docs (cell-value
    histograms, a specific chest at a specific square, number of creatures per map).

  So the decomp's job is a precise `docs/FORMATS.md` with numbered sections, exact offsets and **checkable counts
  and facts**, plus named tables in `src/` that an extractor can read by label. Then Cartographer can write
  `extract-rov1.mjs` the same way, reading the `.gb` and, for code-side tables, our `src/`.

## Doc set to use (from your earlier repos plus Momopi)

| File | What |
|---|---|
| `README.md` | Status, SHA-1, progress badge, build commands, layout |
| `docs/HANDOFF.md` | Read first: headline, proven facts, repo table, next steps, loose ends |
| `PLAN.md` | Phases and gates |
| `REVERSE.md` | Findings and the `- [ ]` task list the loop works through |
| `dead_ends.md` | Failed approaches |
| `docs/MAP.md` | Banks and modules: address range, size, purpose |
| `docs/RAM_MAP.md` | WRAM and HRAM variables |
| `docs/FORMATS.md` | Data formats with sure/likely/open marks |
| `docs/FINDINGS.md` | Bugs and mechanics, each checked in play or not |
| `docs/NAMING.md` | Conventions |
| `docs/BRIEF-<task>.md` | One per fan-out |
| `labels.csv`, `seeds.csv`, `tables.csv` | Disassembler inputs |
| `names/` | Core, proposed and integrated name maps |

## Naming (u2/u3 `NAMING.md` plus pret)

- Routines `VerbObject`; `wFoo` WRAM, `hFoo` HRAM, `rFoo` I/O, `CONSTANT_CASE`.
- Generated placeholders are `L_<bank>_<addr>` and `D_<bank>_<addr>`.
- Every label gets a name, including local branch targets.
- Keep the game's own terms (champion, rune, Cavern of Hatred).
- Write uncertainty down as `; ?`.
- Every routine gets a header: what it does, in, out, what it clobbers.
- Rename only with the rename tool, which refuses clashes.
- Don't name a tool `dis.py`: it shadows Python's module [u2].
