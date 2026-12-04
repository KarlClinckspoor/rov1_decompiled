# What Runes of Virtue DX already established

A starting point for the disassembly. The facts come from the notes in
[struktured-labs/ultima-rov-dx](https://github.com/struktured-labs/ultima-rov-dx) (no license: facts only, no code
copied). **[V]** = checked against our ROM's bytes on 2026-12-04. Everything else is to be confirmed in the
disassembly. Addresses are `bank:addr`.

## Cartridge, vectors, init

- MBC2 + battery, 8 banks [V]. Banks are selected with `ld [$2100],a`: 113 sites, all in bank 0, with no shadow of
  the current bank in RAM [V].

| Vector | Contents |
|---|---|
| `$0000` | `jp $1AE2` [V] |
| `$0008-$003F` | `$FF`, unused [V] |
| `$0040` | VBlank: `jp $1ACB` [V] |
| `$0048` | STAT (link/serial pump): `jp $1A9F` [V] |
| `$0050`, `$0060` | `reti` [V] |
| `$0058` | serial: `jp $C550` [V] |
| `$0100` | `nop; jp $0150` [V] |
| `$0150` | `jp $1AE2` [V] |

- The only IE write sets `$0B` [V].
- Init 0:`$1AE2` [V]: `xor a; ld [$C511],a; di; ld sp,$CFFF; ld a,3; ld [$2100],a; call $7008`. Bank 3 `$7008` clears
  WRAM and installs the DMA routine (`game_layout.py` says `$7071`; to check).
- Main loop around 0:`$1B7B`: halt wait 0:`$1EE7`, DMA 0:`$1EF3`.
- VBlank 0:`$1ACB` [V]: if `[$C522]` ≠ 1, `call $FF80`; then `[$FF8E]` = 1.
- OAM DMA routine: 3:`$735C` (12 bytes), runs at `$FF80`, source `$C000` [V].
- Utility routines:
  - 0:`$01A0`: memcpy HL→DE, BC bytes
  - 0:`$01A9`: wait for LY `$91`, then copy 64 bytes
  - 0:`$02DC`: wait for LY `$91`
  - 0:`$078F` / `$079D`: LCD off
  - 0:`$066B`: write one 2×2 metatile
  - 0:`$1512`: restore the map after a dialog

## RAM

| Address | Use |
|---|---|
| `$C000` | Shadow OAM, also the text buffer |
| `$C100-$C4FF` | BG map shadow |
| `$C511` | 2-player flag |
| `$C522` | DMA inhibit |
| `$C560` | Warp list: 16 × (cell, destination area) |
| `$C580` | Sprite graphic per slot |
| `$C5B0+k` | Floor items |
| `$C5C0` | Object list |
| `$C600-$C6FF` | **Live area map**, 16×16 cells |
| `$D000-$D0FF` | Object records, 16 bytes each |
| `$D100-$D11F` | Inventory |
| `$D125` / `$D126` | B / A item |
| `$D127` / `$D128` | HP / max HP |
| `$D12F` | **Area id** |
| `$D133` | Champion |
| `$D135` | Runes bitmask |
| `$D13E` | **Area set** (0 or 1) |
| `$D140-$D17F` | 2-player partner |
| `$FF8E` | VBlank flag |
| `$FF8F` | Text / title-card parameter |
| `$FF91` | Player cell (row in the high nibble, column in the low) |
| `$FFA0-$FFAF` | Metatile slot → graphic |

## Maps (the part UltimaCartographer needs)

- **Every area is one 16×16-cell map.** A cell byte holds the metatile graphic in bits 0–5 and flags in bits 6–7.
  `$80-$82` are hidden or special cells.
- **An area is named by (`$D13E`, `$D12F`).** Valid ids are `$00-$55` with the set at 0 and `$00-$65` with it at 1.
  Some ids are unreached copies: `$22`≈`$23`, `$32`≈`$33`, `$53`≈`$54`.
- **Cells that switch the area set** [V]: areas at 1:`$6878` (`05 04 04 04` → set 1) and 1:`$687C`
  (`00 14 29 46` → set 0), with their cells at 1:`$6880` and 1:`$6884`.
- **Dungeon entrances** [V]: 1:`$6888`, 9 × (area | set<<7, cell): `02/66` Hatred, `02/19` Deceit, `03/8B` Cowardice,
  `05/5D` Injustice, `04/51` Dishonor, `03/3B` Selfishness, `04/ED` Pride, `C6/E1` Pride (from the Abyss isle),
  `C6/2B` Abyss. Names are at 7:`$7C24` [V].
- **Metatiles.** Each area loads 16 graphics into the slots `$FFA0-$FFAF`.
  - The loader 1:`$4ECD-$4F7C` copies 64 bytes per graphic from 1:`$689B + g*64` [V] to `$9000 + slot*64`.
  - Atlas A (g 0–63) is for towns, castles and dungeons. Atlas B (overworld, 1:`$789B`) is chosen through the
    remap table 1:`$7E74` [V] for the surface areas listed at 1:`$7E8B` = `00 02 03 04 05 32 33 4E 51` [V].
    Alternative lists: 1:`$7E95` = `03 4C` (2-player) and 1:`$7E98` = `45 46` (set 1, the Abyss isle) [V].
  - Animated water frames are at 3:`$5B00`.
- **Per-area data in bank 4: not decoded yet.**
  - Area `$18`'s graphics list is at 4:`$4CC8` [V]: `00 81 12 04 06 09 0C 13 14 17 18 19 1B 2D 2E 02`.
  - The bytes after it include `66 02` and `9E 19`, which match area `$18`'s exits (cell `$66` → overworld `02`,
    cell `$9E` → area `$19`). So the warp list probably follows the graphics list. (This is an observation by our
    research agent, not something rov-dx established.)
  - Still unknown: the area pointer table, the map encoding (rov-dx calls it compressed) and the decompressor.
  - The floor-item part of the loader is at 0:`$2721`.
  - **This is the first thing to decode.**
- **Area list per dungeon and every named place** (castles, shops, Lycaeum, Empath Abbey, side caves): see rov-dx
  `reverse_engineering/notes/dungeons.md` and `areas.md`.

## Rendering, objects, text

- **Rendering.**
  - Tile-program generator 1:`$4A61` writes code to `$D800`; executor 1:`$4B45`; return 1:`$4B8F`.
  - Single-cell redraw 1:`$544E`.
  - HUD in the window at `$9C00`.
- **Monster and NPC templates.** 9 bytes each at 1:`$55AF + 9*U` [V: U=0 is the rat]. The alternate group starts at
  1:`$580A`. Fields: count, graphic (bit 7 large, bit 6 person), flags, HP, AI, damage (`$80+` = talk id), 3 misc.
- **Spawning and sprite graphics.**
  - Spawner 0:`$2895`, record allocator 2:`$5FE6`, sprite loader 0:`$28E1`.
  - Graphics: monsters 6:`$6AD9`, people 1:`$5A92`, player 3:`$4300 + champion*$180`, item icons 3:`$4B00`.
  - Floor-item types are `$48-$67`.
- **Talk text.** Pointer table at 4:`$69F9 + 2*id` [V]. Ids below `$12` point into bank 4, the rest into bank 6.
  Each record is a portrait byte, a name, then (position or `$FF`, text) entries. The text is plain ASCII with
  control bytes `$9C/$9D/$01/$00`.
- **Screens.**
  - Title card 7:`$4602`, entrance cutscene 7:`$4620`, shrine 7:`$4000`, death 7:`$4276`, ending 7:`$4A2A`.
  - Champion select is in bank 3.
  - Dialog box hook point: 0:`$1323`.

## Free space (for later mods)

- Bank 0: `$0003-$0037` and `$0061-$00FF`. The game keeps `$0038`: `rst $38` on a `$FF` byte acts as a crash trap.
- Padding: 2:`$7F34-$7FFF`, 3:`$7F59-$7FFF`, 7:`$7FF8-$7FFF`.
