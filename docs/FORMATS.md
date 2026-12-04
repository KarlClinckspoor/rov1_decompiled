# Runes of Virtue data formats

Each statement is marked **sure** (read in the code and confirmed by a check), **likely** or **open**. Addresses are
`bank:addr`. `tools/rov_maps.py` implements sections 1–3. Tests can quote the counts here.

## 1. Areas and area sets

- **sure.** An area is one 16×16-cell map, chosen by `wAreaId` (`$D12F`) within a set. `EnterArea` (0:`$2454`)
  picks the set:

  | Set | Chosen when | Bank | Length table | Valid areas |
  |---|---|---|---|---|
  | 0 | `wAreaSet` (`$D13E`) = 0 | 4 | `AreaLengthsSet0` 4:`$69A4` | `$00-$55` (86) |
  | 1 | `wAreaSet` = 1 | 5 | `AreaLengthsSet1` 5:`$7C4B` | `$00-$65` (102) |
  | 2 | `wTwoPlayer` (`$C511`) ≠ 0 | 6 | `AreaLengthsTwoPlayer` 6:`$7AD9` | open |

  The valid ranges are from the RoV DX notes. Above them, the loader reads text as map data.
- **sure.** Area *n* of a set starts at `$4000` plus the sum of the lengths of areas 0 to *n*−1 (one byte each)
  (0:`$262D`).
- **sure.** A length of 0 makes an area share the next area's data. Set 0: `$22` = `$23`, `$32` = `$33`,
  `$53` = `$54`. Set 1: `$08` = `$09`, and `$65` is the last entry.
- **sure.** For the other 182 of the 188 areas, the decoded data is exactly as long as the table says. The exception
  is set 0 area `$55`, the last one: 122 bytes decoded, 154 in the table (open: what the other 32 bytes are).
- **sure.** If `EnterArea` reloads the area that was just left (`$C500`), it restores the cells saved at
  `wSavedAreaMap` (`$CA00`) instead of decoding, so changes made in the area survive a quick return.

## 2. Area record

All **sure** (0:`$2641-$26DF`, checked by decoding every area and comparing with the emulator's `wAreaMap`, §2.6).

1. **Header, 2 bytes.**
   - Byte 0: bits 0–2 = number of graphic slots − 9; bit 3 → `$C55C` (meaning open); bits 4–7 = number of 5-byte
     records.
   - Byte 1: bits 0–3 = pairs in list A − 1; bits 4–7 = pairs in list B.
2. **Slots, (byte 0 & 7) + 9 bytes,** copied to `hSlotGfx` (`$FFA0`, or `$FFB0` while `$C501` is set); unused slots
   become `$FF`.
   - Bits 0–5 = metatile graphic; bit 6 is kept in the cell (meaning open).
   - Bit 7 marks one slot: it is cleared, and slot × 4 is stored at `$C53B` (meaning open).
3. **Records, (byte 0 >> 4) × 5 bytes,** copied to `wAreaRecords` (`$C750`). Meaning open.
4. **Pairs: list A, then list B,** 2 bytes each, sorted by `SplitAreaPairs` (0:`$2438`).
   - If the second byte has bit 7 clear, the pair is a warp (cell, destination area) and goes to `wWarps` (`$C560`).
     The list ends with 0.
   - If bit 7 is set, the pair is an object (cell, type | `$80`) and goes to `wObjects` (`$C5C0`).
   - Example: the overworld start area `02` has warps `86→00` (Lord British's castle), `66→18`, `19→12`, `20→05`,
     `4F→03`, `FA→04`, `A5→1D`, `89→4E`, identical to the warp list in RAM.
5. **Map.** One byte primes the bit reader (`ReadMapBits`, 0:`$27FA`, most significant bit first). Then come 256
   cells, row by row. Each cell is 2 bits giving slot 0–2, or the value 3 followed by 4 bits giving slot 0–15. The
   cell byte is that slot's value (graphic plus bit 6).
6. **Check.** The decoded cells equal the emulator's `wAreaMap` after the loader runs, for set 0 areas `00 02 03 04
   05 18 19 33 40 4E` and set 1 areas `19 46 50`, except for cells changed after loading:
   - floor items and objects become cells `$80` and up;
   - area 1/`$46` gets the loader's hard-coded `$C6FF` = `$0B` (and `$C62B` = `$3A` when `$D158` bit 0 is set);
   - area 0/`$04` gets `$C64F` = `$2B` when `$D158` bit 1 is set;
   - area 0/`$40`'s `$1D` cells change soon after arrival (open: why).

## 3. Metatile graphics

- **sure.** Graphic *g* (cell & `$3F`) is 64 bytes: 4 tiles of 2bpp at `MetatileGfx` 1:`$689B` + 64·*g*.
  `PutMetatile` (0:`$066B`) lays them out top-left, bottom-left, top-right, bottom-right.
- **sure.** Surface areas use another atlas: `SurfaceAreas` 1:`$7E8B` = `00 02 03 04 05 32 33 4E 51` (set 0),
  `SurfaceAreasSet1` 1:`$7E98` = `45 46`, `SurfaceAreasTwoPlayer` 1:`$7E95` = `03 4C`. There, a graphic found in
  `SurfaceGfxRemap` 1:`$7E74` (0-terminated, 22 entries) at position *i* is drawn from `SurfaceMetatileGfx`
  1:`$789B` + 64·*i* instead (`DrawAreaMap`, 1:`$4F1C-$4F6F`).
- **sure.** `DrawAreaMap` (1:`$4E5E`) finds each cell's slot by exact value, or else by graphic alone. It draws cells
  of `$80` and up from slots 16 and up (floor items). Graphics `0B 0D 24 25 26 27 28 36` get extra handling when
  loaded (water animation and others; open).
