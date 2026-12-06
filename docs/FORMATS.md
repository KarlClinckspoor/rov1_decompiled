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
  | 2 | `wTwoPlayer` (`$C511`) ≠ 0 | 6 | `AreaLengthsTwoPlayer` 6:`$7AD9` | `$00-$51` (82) |

  The ranges for sets 0 and 1 are from the RoV DX notes. Above them, the loader reads text as map data.
  For set 2, all 82 areas decode exactly, and the highest warp target is `$51`. Set 2 area `$05` shares `$06`'s
  data (length 0).
- **sure: each table has one entry fewer than the set has areas.** The last area's data runs to the end of the set's
  maps: 4:`$69A4`, 5:`$744B` and 6:`$6AD9` (CreatureGfx). The byte where its entry would be is the first byte of
  what follows the table:
  - set 0 `$69F9`: the talk pointer table, so the "154" is a pointer's low byte;
  - set 1 `$7CB0`;
  - set 2 `$7B2A`: the first bank-6 talk record, whose portrait byte is the "18".
  The loader never reads that byte, because nothing comes after the last area.
- **sure.** Area *n* of a set starts at `$4000` plus the sum of the lengths of areas 0 to *n*−1 (one byte each)
  (0:`$262D`).
- **sure.** A length of 0 makes an area share the next area's data. Set 0: `$22` = `$23`, `$32` = `$33`,
  `$53` = `$54`. Set 1: `$08` = `$09`. Set 2: `$05` = `$06`.
- **sure.** Every area's decoded data is exactly as long as its table entry; the last area of each set runs to the
  end of the maps (see above). `tools/assets_build.py` re-encodes all 264 areas with data byte for byte: slot
  indices 0-2 in 2 bits, others as `%11` + 4 bits, padded with zero bits.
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
   - **sure (B2, probed).** Bit 7 marks the background-fill slot: it is cleared, and slot × 4 is stored at
     `$C53B`; the scroll tile-program (1:`$4A61`, code built at `$D800` and run in VBlank) paints edge strips
     with that metatile. Every area has one.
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
   - placed tiles (§4) become cells `$80` and up;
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
  of `$80` and up from slots 16 and up (placed tiles, §4).
- **sure (B2, probed).** Graphics `0B 0D 24 36` are water, animated by `AnimateWater` (0:`$167C`); `25-28` are
  arrow/conveyor floors, animated by `AnimateArrowFloors` (0:`$1717`) and pushing the player two cells
  (0:`$1F79`); `$2B` is the boat (`SailBoat`, 1:`$528B`, screenshot-verified).

## 4. Objects

**sure** (`EnterArea`'s object loop 0:`$272C`, `SpawnCreatures` 0:`$2821`).

- **What an object is.** An object pair from §2.4 is (cell, type | `$80`). Cell `$FF` means a random free cell.
- **List A or list B.** `$C509` records which list the object came from (A: before `$C508`, B: after), and the list
  picks the table.
- **Three kinds, by type:**

| Type | Kind | Data |
|---|---|---|
| `$00-$47` | creature (monster or person) | 9-byte template at 1:`$55AF` + 9·type (list A) or 1:`$580A` + 9·type (list B): byte 0 = how many to spawn, byte 1 = sprite graphic (frame = bits 0-5, bit 6 = which sheet, bit 7 open; see below), byte 5 bit 7 set = **person**, bits 0-6 = talk id (§6). The rest open |
| `$48-$67` | placed tile | a metatile graphic from 1:`$5533` + (type − `$48`) (A) or 1:`$5553` + … (B): chests, doors, gates, ladders, wells, chairs, webs, mushrooms, arrow floors. `EnterArea` puts the graphic into a free graphic slot (16 and up) and points the cell at it, keeping bit 6 (0:`$276B`). If the cell doesn't hold graphic `$00` or `$0A`, a random free cell is used instead. These are not inventory items: no item names are stored as text (searched), and item pictures are separate graphics in bank 3 from 3:`$4B00` |
| `$68-$74` | shop price | BCD byte at 1:`$55A1` + (type − `$68`), drawn as two digit tiles (`$E8` + digit) under the cell |

- **Counts over all 188 areas:** 638 monsters, 131 people, 652 placed tiles, 24 prices.
- **People and talk records:** all 131 people stand on a cell that is a key of the talk record their byte 5 names,
  or the record has the key `$FF`. (The Black Knight, talk `$1A` in 0/`$36` at cell `$85`, has keys `$56`, `$A9` and
  `$85`; an earlier count missed the last.) Talk `$18` (Eep Eep) is used by 16 people.
- **sure: sprite frames.** The loader (frame selection at 0:`$2947`; the older note "0:`$2945" is an operand
  byte mid-instruction, FINDINGS 8) takes 16×16 frames (64 bytes, same tile order as metatiles):
  - from `PeopleGfx` 1:`$5A92` (54 frames, to `$6812`) when bit 6 of the sprite byte is set;
  - otherwise from `CreatureGfx` 6:`$6AD9` (64 frames, to `$7AD9`);
  - frame = sprite & `$3F`.

  It switches to bank 1 only after loading the address, which is why the tracer first filed it under bank 6.
  Checked against the emulator's VRAM (creature tiles go to `$8800+`):
  - sprites `$08`, `$0A`, `$15`, `$9A` (frames from 6:`$6AD9`);
  - town 0/`01`: `$40 $46 $56 $5C $6A` come from 1:`$5A92` + 64·(0, 6, `$16`, `$1C`, `$2A`), and `$3A` from
    6:`$7959`;
  - `$E4` (six frames from 1:`$6392`).

  The low bit is the animation frame (`$15` showed frame `$14`). **sure (B2):** bit 7 = large creature, which
  uses 6 frames (0:`$28E8`).
  Monster names: none found as text.
- **Creature slots** (seen in the emulator): 16 slots of 16 bytes at `$D000`. Byte 0 is `$FF` when free. Bytes 0/1
  are likely column/row. Bytes 7-13 are template bytes 2-8.
- **Checks against the game's text** (rov-dx `areas.md`):
  - Gnu Gnu's back room (0/`$4F`) shows price 7, and he sells items for 7 coins.
  - Utomo's armoury (0/`$20`) shows 25, 50, 60, 20 and 35.
  - The Hatred hideout (0/`$18`) spawns sprites `$0A` (bat, 4 of them), `$15` (rat), `$9A` (skeleton).

## 5. Triggers (the 5-byte records)

- **sure (code, 0:`$15C3`): what a record does.** A record is (key, b1, v1, b2, v2).
  - The handler gets a cell value: values `$80` and up are reduced to their bit 6 (`$00`/`$40`).
  - It applies **every** record (at most 15) whose key equals that value, in order, not only the first.
  - For each pair (b, v):
    - v = `$7F`: nothing;
    - v ≥ `$80`: place object v & `$7F` at cell b (0:`$0D09`; b = `$FF` means a random free cell, b = 0 means nothing).
      The object's table (A or B, §4) is chosen by header bit 3 (`$C55C`), not by list;
    - otherwise: every map cell whose value (reduced the same way) equals b becomes v, and is redrawn. b is a
      **value, not a cell**.
- **likely: when.** The usual caller passes `$FF96`, which holds `[$C600 + $FF91]`: the value of the cell the player
  stands on (0:`$1FE7` and several other places). So stepping onto a cell holding the key value fires it. Keys are
  graphic values: `$32` (59 records), `$23`, `$40` (graphic 0 with bit 6: a floor cell that looks plain), `$09`, `$20`,
  `$21`, `$63`, … Another path (0:`$1F79`) calls the handler for graphics `$25-$28` with the value of a neighbouring
  cell.
- **Counts:** 649 records over all areas, which hold:
  - 625 replace pairs. In 495 of them the "from" value is in the area's map as loaded; most of the rest are back-and-forth
    pairs (`$20↔$21`, `$02↔$3D`) whose "from" value only exists after an earlier change;
  - 494 object placements;
  - 179 `$7F` pairs.
- **Example:** set 0 area `$19` has three records keyed `$32` (the mushroom graphic) that place objects `$1F`/`$20`
  on six cells.
- `tools/rov_maps.py` writes them as `triggers: [{key, changes: [{do: replace, from, to} | {do: object, …}]}]`.
- **Emulator check (sure).** In set 0 area `$19`, calling 0:`$15C3` with A = `$32` applied all three `$32` records.
  It filled creature slots 3-8 (`$D000` + 16·slot) with three type-`$1F` and three type-`$20` creatures, near cells
  `$08 $38 $2C` / `$0E $1A $3E`. Each slot's bytes 7-13 equal list B's template bytes 2-8, the table header bit 3
  selects. No map cell changed, as expected for object-only records.
- **open:** the `$25-$28` path; whether walking onto a mushroom fires it in normal play (the player didn't move in
  the test).

## 6. Talk texts (people and signs)

`tools/rov_text.py` decodes them. The routine is 0:`$126E`.

- **sure: the pointer table.** It's at 4:`$69F9`, one word per talk id. The game masks the id with `& $7F`. Ids
  below `$12` point into bank 4, the rest into bank 6.
  - The table runs up to the dictionary: 30 ids.
  - Ids `$19` and `$1B` point at the middle of other text, so they're unused.
- **sure: the dictionary.** It's at 4:`$6A35`, passed to the text routine in BC: zero-terminated strings for codes
  `$05`–`$12`.

  | Code | Word | Code | Word |
  |---|---|---|---|
  | `$05` | " the " | `$0C` | " treasure" |
  | `$06` | "mushroom" | `$0D` | ". " |
  | `$07` | "Cavern " | `$0E` | " to" |
  | `$08` | "Welcome" | `$0F` | "The " |
  | `$09` | "Rune of " | `$10` | " boulder" |
  | `$0A` | "Cavern of " | `$11` | " south" |
  | `$0B` | " you " | `$12` | " and " |

  `|` is the apostrophe.
- **sure: a record.** It's a portrait byte (passed + `$66` as the bank-2 portrait address), the speaker's name
  (zero-terminated), then zero-terminated strings.
  - The game shows the first string whose first byte is `$FF` or equals the speaker's key (0:`$12A4`).
  - **sure: which record a person uses.** Byte 5 of the person's creature template (§4) holds the talk id.
  - **likely:** the key is the cell the speaker stands on. All 131 people placed in areas have an entry in their own
    record for their own cell or `$FF` (UltimaCartographer's `tests/rov1-data.test.mjs` checks this).
  - Every string's first byte is its key, even when it looks like a character (`#`, `'`, `S`) or a dictionary code.
  - A bare `$FF` key can be followed directly by the text, without `$01` (Eep Eep, talk `$18`).
- **likely: progress messages.** Control `$04` after the key means "this string or one of the following strings,
  chosen by progress". The following strings have no key byte.
  - Three records use `$04`: talk `$00` (Lord British when you die), `$05` (Lord British) and `$04` (Sherry). In each,
    the progress string is the last keyed one, so every string after it is an alternative.
  - In talks `$00` and `$04` the one alternative starts with `{04}{01}` and is the two-player text.
  - For Lord British, the runes recovered (`$D135`, a **bitmask** of the eight runes — B2; the progress loop at
    0:`$12CB` tests bits) go to the text routine in `hBitBuffer`. His record holds one message per stage, from
    "Seek thou the Rune of Compassion in the Cavern of Hatred" to "Congratulations! Thou hast returned the eight
    runes!", then a tenth for a two-player game.
- **likely: two-byte controls.** `$9C`, `$9D` and `$9E` each take the next byte as an argument:
  - `$9C xx`: in names, a line break (`Lord{9c}{8c}British`);
  - `$9D xx`: a position or line break in signs and menus (`No fishing.{9d}%No boating.`);
  - `$9E xx`: before a menu choice (`Continue{9e}{06}Quit for now`).

  The arguments look like printable characters or dictionary codes, but aren't printed: with them taken out, every
  character the texts print has a glyph in the font (§8). A string's first byte, its key, can look like a character
  too (`#` = cell `$23`).
- **open:** `$01` (the start of the text), `$03`, `$83`, and what the `$9C`/`$9D`/`$9E` arguments mean.
- **sure: linking people to texts.** A creature template's byte 5, if it's `$80` or more, is the talk id (rov-dx; it
  matches every linked record above).

- **sure: layout.** In bank 4: the pointer table (30 words), the dictionary, then the records of ids below `$12`,
  then `$FF` to the end of the bank. In bank 6 the records start at `$7B2A`, right after the two-player length
  table. A record runs to the next record. Id `$19` points at 6:`$7A0D` (inside CreatureGfx) and id `$1B` into the
  middle of the Black Knight's text, so neither is a record (both unused). `tools/assets_build.py` rebuilds both
  banks' text from `assets/text/talk.txt` byte for byte.
## 7. Places

`areas.csv` names all 188 areas, each with its evidence.

- **sure: dungeons.** The title-card table at 1:`$6888` holds 9 entries of (area | set<<7, cell): the surface warp
  cell of each dungeon entrance. Pride has two entrances; the second is on the Isle of the Avatar.
  - The names are at 7:`$7C24`, laid out with `$9C`/`$9D` position controls: Hatred, Deceit, Cowardice, Injustice,
    Dishonor, Selfishness, Pride, The Great Stygian Abyss.
  - Following warps from each entrance, with the set switches below, gives each dungeon's areas. This matches the
    RoV DX lists exactly:

  | Dungeon | Set | Areas |
  |---|---|---|
  | Hatred | 0 | `18-1C`, `23-28` |
  | Deceit | 0 | `12-17`, `2A-2F` |
  | Cowardice | 0 | `06-11` |
  | Selfishness | 0 | `34-4D` |
  | Injustice | 1 | `00-13` (`08` is a copy of `09`) |
  | Dishonor | 1 | `14-28` |
  | Pride | 1 | `29-43` |
  | The Abyss | 1 | `47-64` |

- **sure: set switches.** Stepping through a warp on one of 8 (area, cell) pairs sets `wAreaSet` (0:`$2354`):
  - areas at 1:`$6878` with cells at 1:`$6880` → set 1: `05/5D`, `04/51`, `04/ED`, `04/4F`;
  - areas at 1:`$687C` with cells at 1:`$6884` → set 0: `00/5D`, `14/51`, `29/ED`, `46/40`.
- **sure: other places.** The rest are named from the people who speak in them (§6): Lord British's Castle, Empath
  Abbey (with a developers' room, 0/`01`), Gnu Gnu's shops, the Cat's Lair, Zoltan's camp, Utomo's armoury, Loubet's
  cave, a spider cave, Lord Simon's Castle, the Lycaeum, the Isle of the Avatar.
- **sure (code): leaving by the edge.** Walking off any map edge (the scroll limits, 0:`$20C1`) goes to 0:`$21D9`.
  - If `$D130` isn't `$FF`, the player is put back in area `$D130` at cell `$D131`, and `$D130` is cleared to `$FF`.
    Otherwise nothing happens.
  - The return point is saved when the player takes a warp while standing on a cell holding graphic `$2E` or `$13`
    (doors; 0:`$2331`).
  - That's how areas without warps are left: set 0 `1D 1E 20 21` and set 1 `0F 45` (shops). They return to the door
    they were entered by.
  - A new game sets the return point to area `02`, cell `$86` (set 0) at 0:`$3F31`.
  `EnterArea`'s warp code saves the previous area and cell (`$D130`/`$D131`) when the cell is graphic `$2E` or
  `$13`, which may be the way back.
- **sure: the overworld layout.** Britannia is four areas in a T:

  ```
  05 02 03
     04
  ```

  They are joined by single-cell warps on matching edges:
  - `02` cell `20` (row 2, left edge) ↔ `05` cell `2F` (row 2, right edge);
  - `02` cell `4F` (row 4, right) ↔ `03` cell `40` (row 4, left);
  - `02` cell `FA` (column 10, bottom) ↔ `04` cell `0A` (column 10, top).

  Laid out this way, the four maps continue across the seams: one 48×32-cell map. The Isle of the Avatar (set 1,
  `46`) is separate: it's reached from `04` cell `4F`.

## 8. Font

- **sure (code): the character routine** 0:`$0205` (from the text and number printers at 0:`$01C2`) turns a
  character code into a VRAM tile:

  | Code | Tile |
  |---|---|
  | `' '` | `$00` (blank) |
  | `'0'-'9'` | `$E8-$F1` |
  | `':'` | `$F6` |
  | `'A'`, `'B'` | `$F2`, `$F3` |
  | `'.'` `'?'` `','` `'!'` | `$B8` `$B9` `$BA` `$BB` (they're set to `$5B-$5E`, then fall through to the next rule) |
  | other codes below `$61` | code + `$5D`: `'C'-'Z'` → `$A0-$B7` |
  | `$61` and up | code − `$21`: `'a'-'z'` → `$40-$59`, `'|'` (the apostrophe) → `$5B` |

- **sure (code): the glyphs** come from three blocks the game copies into VRAM:

  | Block | Bytes | VRAM | Holds |
  |---|---|---|---|
  | `FontLower` 3:`$6280` | 28 tiles | tile `$40` (0:`$034A`) | a-z, `)`, `'` |
  | `FontUpper` 3:`$60C0` | 28 tiles | tile `$A0` (0:`$2CE2`) | C-Z `.` `?` `,` `!` |
  | `FontHud` 3:`$49C0` | 20 tiles | tile `$E4` (`L_00_182B`) | HUD icons (star, heart, coin), 0-9, A, B, `:` |

  The shop prices of §4 use the digits here (`$E8` + digit).
- **Counts:** 74 printable codes have a glyph. The other 20 (`" # $ % & ' ( ) * + - / ; < = > @ _` `` ` `` `} ~`)
  land on tiles that aren't font, so the game never prints them in text. `[ \ ] ^` reuse the `. ? , !` tiles, and
  `{` draws as `)`.
- `tools/rov_font.py` writes the ASCII-ordered atlas (16 × 6 cells of 8×8, codes `$20-$7F`) and a JSON character
  map. `make assets` writes the three blocks as editable PNGs (`assets/gfx/Font*.png`).
