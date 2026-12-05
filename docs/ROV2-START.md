# Runes of Virtue II: how to start

A brief for the session that starts decompiling **Ultima: Runes of Virtue II** (Game Boy, USA), written
2026-12-05 from a first look at the ROM. It assumes nothing else from the conversation that wrote it. Read it with
this repo's `docs/LESSONS-LEARNED.md` (what the first game taught), `docs/LESSONS.md` (the earlier projects) and
`PLAN.md` (the phases, which carry over).

**The short version.** RoV2 is not RoV1 with new maps. The cartridge type is the same, and the fonts and the joypad
reader carry over, but the code was largely rewritten (§2). Reuse this repo's toolchain and process; don't expect
its addresses or formats to hold.

## 1. The ROM

| | |
|---|---|
| File | `Ultima - Runes of Virtue II (USA).gb` |
| SHA-1 | `99c4fbf832edb9b58960ec744ae784b55c7d63d2` |
| Size | 256 KiB = 16 banks of 16 KiB (header byte `$148` = `$03`), MBC2's maximum |
| Cartridge | MBC2 + battery (`$147` = `$06`); the save RAM is inside the MBC (`$149` = `$00`) |
| Hardware | Original Game Boy only: the title fills `$134`–`$143` ("RUNES OF VIRTUE2"), so there's no CGB flag; SGB flag `$00` |
| Licensee | old code `$CE` (FCI), as RoV1; header checksum valid |

The next session needs the ROM again: ask the user to upload it, and check the SHA-1 before anything else. Never
commit it, or anything extracted from it.

## 2. What differs from RoV1

Everything here was read from the ROM (addresses as `bank:addr`); check it before building on it.

- **The code was rewritten.** Of RoV1's 12,144 executed instruction starts, only 216 (1.8%) have their next 12 bytes
  anywhere in RoV2. None of RoV1's named routines (`EnterArea`, `ReadMapBits`, `StatHandler`, ...) appear as they
  were. Don't port RoV1 addresses or labels.
- **Banks are switched through `rst`, not inline.** RoV1 wrote `ld [$2100], a` 113 times; RoV2 writes it 8 times.
  - `rst $08` (0:`$0008`): `ldh [$FF8E], a` / `ld [$2100], a` / `ret`. `hFF8E` is the current-bank shadow, which
    RoV1 didn't have.
  - `rst $10` (0:`$0010` → 0:`$02E3`): **far call**. The 3 bytes after the `rst` are the target address (low, high)
    and its bank. It patches a stub in WRAM at `$C220` (operand at `$C221`/`$C222`), switches bank, jumps to the
    stub, and restores the caller's bank on return (0:`$0306`). It returns past the 3 inline bytes. The order was
    checked on real call sites: of 38 plausible far calls in bank 0, the targets fall on the entry tables below.
  - `rst $18` (0:`$0018` → 0:`$0061`): takes **1 inline byte**, puts it in `l`, and calls bank 4's `$4003` (bank
    4's second entry). Most likely "play sound effect `n`".
  - `rst $20` (0:`$0020` → 0:`$0082`): **1 inline byte** too; compares positions (`$C1E0`, `$C2E0`) against the
    player and plays the same call only when close. Probably a positional sound.
  - `rst $28` (0:`$0028` → 0:`$00A5`): no inline bytes; adjusts `l` by a flag at `$C213`.
  - `rst $00` (0:`$0000`): `xor a` / `ldh [$FF93], a` / `jp $0150`, a soft reset.
- **Vectors.** VBlank → 0:`$0E58`, STAT → 0:`$0E07`, serial → `$C210` (code in WRAM, as RoV1's serial vector
  jumped to `$C550`), timer and joypad `reti`. Entry `$0100`: `nop` / `jp $0150`.
- **Entry tables.**
  - Bank 0 at `$0150`: 13 `jp`s, the first to `$0F02` (the start);
  - bank 2: `jr` at `$4000`, then `jp`s from `$4002`;
  - bank 3: 7 `jp`s at `$4000`;
  - bank 4: 8 `jp`s at `$4000` (the sound driver's, probably);
  - bank 5: 2 `jp`s at `$4000`.

  Far calls go through these, so they're the natural seeds.
- **The same joypad routine and HRAM.** The reader right after the bank-0 table (0:`$0177`) is RoV1's
  (`L_00_0153`): `$FF8C` holds the buttons down and `$FF8D` the new presses. The HRAM layout may overlap more;
  check.
- **Text uses a different format.** There's no dictionary (no `" the \0mushroom"`) and no `|` apostrophe. The
  cutscene script in bank 6 (around 6:`$6A40`) uses:
  - `$` for a line break;
  - `&` followed by a position byte;
  - `$00` to end a string;
  - control bytes `$01`–`$0F` with arguments between strings.

  The cavern names are a table of zero-terminated strings at 2:`$6F2x`, each after one byte. Almost all printable
  text is in bank 6 (about 3,200 characters). **NPC talk wasn't found as plain text**, so it's probably compressed
  or tokenized: finding the text routine is an early job.
- **Graphics.**
  - Reused unchanged: RoV1's `FontUpper` and `FontLower` are at 12:`$4280` and 12:`$4440`. The 3 inventory icons
    and 3 of the 5 non-blank `FontHud` tiles occur too.
  - Partly reused: 42 of RoV1's 62 non-blank map metatile frames occur somewhere in RoV2.
  - New, or stored differently: 0 of RoV1's 54 people frames and 3 of 64 creature frames appear.
- **Bank survey** (CALL/RET opcode counts, entropy, `$FF` padding at the end):

  | Banks | Probably |
  |---|---|
  | 0–2 | code (467–603 CALL opcodes each) |
  | 3–5 | code and tables (bank 4 has the entry table that `rst $18` uses) |
  | 6 | low entropy (3.8 bits/byte): text, maps or tables; the cutscene text is here |
  | 7, 10 | dense data with some code |
  | 8, 9, 11–15 | data, no padding at the end; 12 holds the fonts; 11 has a few of RoV1's surface metatile frames |

  These are guesses until coverage replaces them, as in RoV1.

## 3. What carries over from rov1_decompiled

- **The toolchain.** Copy `tools/sm83.py`, `gb_dis.py`, `emu.py`, `coverage.py`, `where.py`, `check_rom.py`,
  `extract_assets.py`, `assets_build.py`, `progress.py`, the `Makefile` and the CSV-input scheme (`labels.csv`,
  `refs.csv`, `data.csv`, `ptables.csv`, `coverage.csv`, `gfx.csv`). Keep Painter Momopie's MIT credit
  (`tools/THIRD_PARTY.md` and the file headers). Copy the README layout, the progress card and its GitHub Action.
- **The process.** It's the same phases as `PLAN.md`:
  - a disassembly that rebuilds byte for byte;
  - code and data separated by an emulator coverage run;
  - the map pipeline before the rest of the engine;
  - editable assets;
  - a numbered `docs/FORMATS.md` that UltimaCartographer's extractor is written from, with counts its test checks.
- **The policies.**
  - The ROM, `assets/` and `build/` stay out of git.
  - Python that reads the ROM runs with `-I`.
  - Unlicensed prior work gives facts only.
  - `docs/HANDOFF.md` is kept up to date at the end of every phase.

## 4. Tool changes needed before the first disassembly

1. **16 banks:** `gb_dis.py`, `emu.py` (MBC2 with 16 banks), `extract_assets.py`, `progress.py` (`BANKS`) and the
   Makefile's bank list.
2. **Bank tracking through `rst $08`:** the tracer follows `ld a, N` then `rst $08` (and the shadow `hFF8E`), not
   `ld [$2100], a`.
3. **`rst $10` as a far call:** decode the 3 inline bytes as (target, bank), add the target as a seed in that bank,
   emit them as data (a macro, e.g. `farcall Label`, keeps it byte-identical), and continue tracing after them.
4. **`rst $18` and `rst $20`:** each is followed by 1 inline byte (`sfx n` macros); continue after it.
5. **Code that runs from WRAM:** the far-call stub at `$C220` and the serial handler at `$C210`. Make the emulator's
   coverage log attribute far calls to their real target (read `$C221`/`$C222` and the bank), not to `$C220`.
6. **Entry tables as seeds:** bank 0 at `$0150` (13), bank 2 from `$4002`, bank 3 (7), bank 4 (8), bank 5 (2).

## 5. Starting sequence

Each step ends with `make compare` byte-identical and a commit; update `docs/HANDOFF.md` as you go.

1. **Repo.** Ask the user to create the repo, e.g. `rov2_decompiled`, private like this one. Lay it out like
   rov1_decompiled: `src/`, `tools/`, `docs/`, CSV inputs, `.gitignore` for `*.gb`, `*.sav`, `/build/`, `/assets/`.
   Put the ROM at `baserom.gb` and check its SHA-1.
2. **Tools.** Copy the toolchain and make the §4 changes. Test the far-call decoding on the bank-0 call sites first
   (e.g. 0:`$0A33` → 2:`$4023`, 0:`$1025` → 3:`$400F`, 0:`$11BC` → 6:`$6006`).
3. **First disassembly.** Seed the vectors, the rst helpers and the entry tables; write `src/bank_00.asm` …
   `bank_0f.asm`; get `make compare` identical. Commit that as the baseline.
4. **Emulator route into the game.** Find the frame where the title gives way to play, as `tools/coverage.py`'s
   `INTRO` does for RoV1, and the RAM that holds the current area and the player's cell. RoV1's map buffer was 16×16
   at `$C600`; look for a block that fills when an area loads.
5. **Coverage.** Play every area headless (teleport by writing the area variable, as RoV1's run did) and fold
   `coverage.csv` into the tracer until nothing disagrees.
6. **Map pipeline** (Phase 3): find the routine that fills the map buffer, work back to the area table, decode one
   area by hand, then all of them. Prove it by rendering each area and comparing it with the emulator's buffer. Look
   for compression: RoV1 used a 2-bit/6-bit slot bitstream (FORMATS §2 there), which is worth testing first.
7. **Text.** Find the text routine through the cutscene script (6:`$6A40`), then look for NPC talk with the same
   decoder. Check every printed character against the font (RoV1's fonts are at 12:`$4280`/`$4440`).
8. **Then as in RoV1:** objects, people, triggers, places (`areas.csv`), editable assets, the UltimaCartographer
   module (`js/games/rov2/`, after rov1 by release date) and its data test.

## 6. Open questions to settle early

- Where the area table and maps are, and whether maps are compressed (bank 6's low entropy is a lead).
- How NPC talk is stored, since it isn't plain text.
- Whether the two-player mode and its area set survived from RoV1.
- What banks 8–15 hold; they're full to the end, with no padding.
- Whether a colorization or fan project has charted RoV2's RAM, as Runes of Virtue DX did for RoV1. Check
  `docs/related-projects.md` and search; facts only from unlicensed work.
