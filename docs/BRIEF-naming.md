# Brief: naming lanes (PLAN-NAMING.md Phase B)

You are one naming lane in a fan-out. The integrator (the session that spawned you) merges your proposals,
runs the gates and reviews a sample of your names against the code. **You propose; you do not apply.**

## Goal

Give every routine in your scope a true name and a one-line comment, backed by evidence, plus names for the
RAM variables you understood. A wrong name is worse than no name: if the meaning is not clear after reading
and probing, leave the routine unnamed and say why in your notes. Never `Unk…`/`Maybe…` for routines.

## Read first

1. `docs/HANDOFF.md`, `docs/PLAN-NAMING.md` (§1 rules), `docs/NAMING.md` (conventions).
2. `docs/FORMATS.md` — the decoded data formats; match routines to the format they read.
3. `docs/rov-dx-facts.md` — prior facts about this same ROM (secondary evidence: confirm before trusting).
4. Your lane's section below.

## Commands

```sh
python3 -I tools/xref.py 0:064a        # callers, callees, RAM reads/writes, and the routine's source
python3 -I tools/xref.py --ram d135    # every routine that reads/writes a RAM address
python3 -I tools/xref.py --order       # leaves first, most-called first
python3 -I tools/probe.py 0:15c3 --area 0:19 --force --regs a=32   # run a routine, dump what it changed
python3 -I tools/emu.py --frames N --press F:btn:H --shot N        # screenshots in build/shots/
```

`tools/probe.py --force` calls a routine from the main loop's halt with the registers you give; the diff
includes interrupt side effects (the writer PCs tell them apart). `--area SET:ID` teleports first.
Read code in `src/bank_NN.asm` (generated; the core utilities already have real names).

## Rules

- Write ONLY these files: `names/proposed-<lane>.csv`, `names/notes-<lane>.md`, and scratch under `build/<lane>/`.
- Do NOT edit `labels.csv`, `src/`, `docs/`, the CSV inputs or the tools. Do NOT run `tools/gb_dis.py --write`,
  `tools/coverage.py` or `make` (they rewrite shared files). Do NOT commit.
- `python3 -I tools/gb_dis.py --check` is allowed (read-only round trip) but slow; you rarely need it.
- Run one emulator at a time; never kill processes by name.
- Names: `CamelCase` verb phrases, pret style; keep the game's terms (area, set, slot, champion, rune, talk).
  Subsystem prefixes where they help: `Sfx`/`Sound`, `Link`, `Map`/`Area`, `Text`, `Oam`/`Lcd`.
- Every proposal row: `bank,addr,name,comment` — the comment says what it does and its in/out registers when
  meaningful. Cite evidence in `names/notes-<lane>.md`: what you read, what you probed, what stayed open.
- RAM proposals go in the notes as `DEF wName EQU $addr ; meaning` lines (the integrator applies them to
  `src/constants.inc`). Name a variable only from two uses or one use plus a probe.
- Local labels inside big routines: propose them as `.CamelCase` rows in the CSV (addr = the local target);
  they must not repeat within one routine.
- If a routine looks like another lane's scope, propose it anyway but flag it `cross-lane` in the notes.
- Behaviour claims must be checked in the emulator or read in the code; mark anything else `unverified`.

## Output contract

1. `names/proposed-<lane>.csv` — header `bank,addr,name,comment`, one row per named routine (and local label).
2. `names/notes-<lane>.md` — under 400 lines: per-subsystem findings (how the code works, for `docs/ENGINE.md`),
   RAM proposals, evidence for non-obvious names, the list of routines you left unnamed and why, open questions.
3. Final message: under 25 lines — counts (named / left unnamed), the three most important findings, anything
   the integrator must decide.

## Lanes

- **B2 maps/objects/talk/sprites** (banks 0–1): the area loader's remaining helpers (`EnterArea` callees),
  map drawing and scrolling (`DrawAreaMap`, 1:`$4956`, 1:`$4A61` tile program, 1:`$4B45`, 1:`$544E`),
  object placement (0:`$0D09`), creature spawning and sprite loading (0:`$2821`, `$28E8`, `$2945`),
  talk and printing (0:`$126E`, `$12A4`, `$1323`, `$0255`), triggers' callers (0:`$1F79`, `$1FE7`).
  FORMATS §1–8 is your contract: name each routine after the format part it implements.
- **B3 sound** (bank 2, plus the bank-0 trampolines already named): the whole driver. Standard layout:
  entry points (2:`$4010` music, 2:`$40D3` sfx), per-frame update, per-channel handlers, note/envelope tables,
  the wave table at 3:`$6449`. Probe by calling entries and watching `$FF10-$FF3F`.
- **B4 player/creatures/combat/items/shops** (banks 0–1): movement and scroll limits (0:`$1FE7`, `$2039`,
  `$20C1`, `$21D9`), warps and set switches (0:`$22A3`, `$2331`, `$2354`), the player record `$D100`,
  inventory `$D100-$D11F`, B/A items `$D125/$D126`, HP/MP `$D127-$D12A`, creature slots `$D000` (16×16),
  AI and combat, shops (prices §4), the step-on handler 0:`$3C93`, passability 0:`$04EF`.
- **B5 screens** (banks 3, 7, and the screen parts of 0): title and attract (3:`$7008` init, 3:`$7555`,
  3:`$784E`), champion select, initials, difficulty, intro text, HUD (0:`$182B`), status/inventory screens,
  death (7:`$4276`), ending (7:`$4A2A`), high scores, shrine (7:`$4000`), title card (7:`$4602`).
  Coverage now includes these states (tools/coverage.py --scenarios); screenshot each and find its drawer.
- **B6 link/two-player** (serial code in banks 0, 1, 3, 7): the boot handshake (3:`$7A4D`, `$7A3A`),
  the WRAM serial handlers (0:`$1A2E`, `$1A47`, `$1A68`, StatHandler 0:`$1A9F`), the event queue
  (`QueueEventByte`, `$CC00`), the two-player main loop 1:`$4000` and its dispatch, the negotiation at
  3:`$7210`, record swap (0:`$0965`), partner record `$D140`. Known: the handshake needs boot-time jitter
  this emulator's serial model does not reproduce (both-internal-clock transfers never exchange); read
  statically and mark names `unverified` where you could not probe. The forced-state coverage
  (wTwoPlayer=$80, role $C510) reaches 1:`$4000` — use `probe.py`/`emu.py` pokes to study it.
