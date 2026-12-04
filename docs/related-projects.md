# Related projects (searched 2026-12-04)

## Runes of Virtue itself

No disassembly of Runes of Virtue (or RoV II) exists on GitHub. The closest:

- **[struktured-labs/ultima-rov-dx](https://github.com/struktured-labs/ultima-rov-dx)**: a Game Boy Color
  colorization (IPS patch) of the same USA ROM (same SHA-1). Not a disassembly, but its
  `reverse_engineering/notes/` already map much of what our Phase 3 needs. The repo has **no LICENSE file**:
  its facts can guide us, but copy no code or text from it without asking the author. Highlights (still to be checked
  against our own disassembly):
  - Every area is a 16×16-cell map (256×256 px) loaded into WRAM `$C600-$C6FF`, row-major. Cell byte: bits 0–5 =
    metatile graphic, bits 6–7 = flags.
  - Areas are named by the pair (`$D13E`, `$D12F`): ids `$00-$55` with `$D13E` = 0, `$00-$65` with `$D13E` = 1.
    Bank 1 `$6878`/`$6880` hold the cells that switch the set.
  - Each area loads 16 metatile graphics into HRAM slots `$FFA0-$FFAF` (Hatred `$18`'s list is at bank 4 `$4CC8`).
    Graphic bytes come from bank 1 `$689B + g*64` (loader bank 1 `$4ECD-$4F7C`). Atlas A (g 0–63) is for towns,
    castles and dungeons; atlas B is for the overworld, remapped through bank 1 `$7E74`.
  - Warp list: RAM `$C560`, 16 pairs (cell, destination area), loaded with the area from its bank 4 data.
  - Dungeon title-card table at bank 1 `$6888`, names at bank 7 `$7C24`. NPC text table at bank 4 `$6A03`.
  - Monster sprite ids at `$C580`. Object records at `$D000-$D0FF` (16 bytes each).
  - Area lists for all 8 dungeons, the overworld (4 quarters, `02-05`), castles, shops and side caves, named
    from the game's own dialogue (`areas.md`, `dungeons.md`).
  - Useful routines: `$01A0` memcpy, `$066B` metatile writer, `$01A9` VBlank copy.
- **Akeruz/Legend-of-Zelda-Skin-Hack-of-Ultima**: a sprite-swap hack, nothing to learn about the engine.

## Game Boy disassemblies to copy conventions from

All RGBDS, all rebuild the original ROM byte for byte.

| Repo | Game | Why look at it |
|---|---|---|
| [pret/pokered](https://github.com/pret/pokered), [pokeyellow](https://github.com/pret/pokeyellow) | Pokémon R/B/Y (DMG, 1996) | The reference layout: `home/`, `engine/`, `data/maps/`, `gfx/`, `constants/`, `macros/`; map headers, blocksets and tilesets as files |
| [pret/pokecrystal](https://github.com/pret/pokecrystal), [pokegold](https://github.com/pret/pokegold) | Pokémon G/S/C | The most finished; map scripts and event macros |
| [pret/poketcg](https://github.com/pret/poketcg), [poketcg2](https://github.com/pret/poketcg2), [pokepinball](https://github.com/pret/pokepinball) | | Non-Pokémon-engine games done the pret way |
| [pret/gb-asm-tools](https://github.com/pret/gb-asm-tools) | | pret's shared tooling |
| [zladx/LADX-Disassembly](https://github.com/zladx/LADX-Disassembly) | Link's Awakening DX | Overhead action-adventure with rooms of metatiles, chests, warps and entities: the closest genre match. Has room-map tooling |
| [Stewmath/oracles-disasm](https://github.com/Stewmath/oracles-disasm) | Oracle of Ages/Seasons | Same genre; rooms and warps as data, with a map editor (LynnaLab) built on it |
| [metroidret/M2RoS](https://github.com/metroidret/M2RoS) | Metroid II (DMG, 1991) | Same year and hardware generation as RoV |
| [alexsteb/tetris_disassembly](https://github.com/alexsteb/tetris_disassembly), [kaspermeerts/tetris](https://github.com/kaspermeerts/tetris) | Tetris (1989) | Small and fully labelled: good for learning the conventions |
| [iimarckus/megaman](https://github.com/iimarckus/megaman), [huderlem/carrotcrazy](https://github.com/huderlem/carrotcrazy), [not-chciken/jungle-book-gb-disassembly](https://github.com/not-chciken/jungle-book-gb-disassembly) | Mega Man, Carrot Crazy, Jungle Book | Western/third-party games of the era, like RoV |
| [TheGh0stShip/BattleTanx-GBC](https://github.com/TheGh0stShip/BattleTanx-GBC) | BattleTanx | Small recent project, "byte-exact annotated RGBDS disassembly" |

Tools found on the way: [icecr4ck/bnGB](https://github.com/icecr4ck/bnGB) (Binary Ninja loader),
[vs-sr-dev/gbkit](https://github.com/vs-sr-dev/gbkit) (SM83 analysis and static recompilation).

## Found in the second search (lessons-learned material)

- **[Tenome/Painter-Momopi-Decompilation](https://github.com/Tenome/Painter-Momopi-Decompilation)** (MIT): a
  Game Boy disassembly made with Claude that rebuilds the ROM byte for byte, plus a native port and a level editor.
  Its tools (`gb_dis.py`, `sm83.py`, `emu.py`, `report.py`), CSV inputs, `re_loop.sh` task loop and `dead_ends.md`
  are the model for our Phases 0–2.
- **[TheGh0stShip/BattleTanx-GBC](https://github.com/TheGh0stShip/BattleTanx-GBC)** (GPL-3.0): a complete byte-exact
  GBC disassembly. Read its `docs/PROVENANCE.md`, `TOOLS.md` and `VERIFICATION.md` for the gates: every byte
  accounted for, relocation audits, round-trip exporters.
- **struktured-labs/penta-dragon-dx**, **gb-game-verifier** and **mgba-mcp**: Game Boy emulator tooling and
  pitfalls.

Distilled in `docs/LESSONS.md`. Facts about our ROM are in `docs/rov-dx-facts.md`.
