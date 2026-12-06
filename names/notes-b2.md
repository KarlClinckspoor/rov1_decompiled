# Lane B2 — maps, objects, triggers, talk, sprites (banks 0–1)

Proposals: `names/proposed-b2.csv`. **37 rows = 34 global routines + 3 local labels**,
of which 4 are bonus map-pipeline routines outside the explicit list (0:046f, 0:3696, 0:1717, 0:16ef).
Left unnamed: **0:1323** (not a routine boundary) and **0:04ef** (cross-lane B4 — investigated below, not proposed).
Method: leaves-first via `xref.py --order`, read `src/bank_0{0,1}.asm`, probes with `probe.py` (one emulator at a time).

---

## ENGINE.md — map pipeline (loader → shadow → VRAM)

**Loader.** `EnterArea` (0:2454) decodes the area record (FORMATS §2) into `wAreaMap` ($C600), slots into
`hSlotGfx` ($FFA0), records into `wAreaRecords` ($C750), warps/objects into `wWarps`/`wObjects`. It then calls
`DrawAreaMap` (1:4e5e). Helpers named this lane:
- `EncodeAreaId` (0:3fef) = `wAreaId | $80` for set 1; the form stored in `$C50F` and compared to `$C500` to pick
  restore-vs-decode.
- `MarkAreaEntered` (0:3eb6) = first-visit bookkeeping: a bit array at `$D140` (1P) / `$CD60` (2P), indexed
  `area/8` byte + `area&7` bit (mask table 1:$7EE9), and a BCD count of distinct areas entered at `$D182`
  (added via the DAA helper 0:3e46).
- `IsRuneTileTaken` (0:3f79) = list-B placed tiles 0–7 are gated by rune bits in `$D135`; a taken rune's tile is
  not re-placed.
- `CellToBgAddressFromE` (0:27e4) = same math as `CellToBgAddress` (0:0680) but cell in E. **Note:** both compute
  `$C100 + cellrow*64 + cellcol*2` (a cell is 2×2 tiles in a 32-tile-wide shadow). The existing comment on
  0:0680 says "row*32" — that is only true if "row" means *tile* row; for a cell index it is row*64.

**Shadow → VRAM.** `DrawAreaMap` writes each cell's 2×2 metatile into the BG shadow `$C100` (32×32 tiles) via
`PutMetatile`, and loads each used slot's 64-byte metatile into VRAM `$9000+slot*64`. Surface areas remap through
`SurfaceGfxRemap`/`SurfaceMetatileGfx`. `RedrawCell` (1:544e) refreshes one cell: `CellToBgAddress` then
`CopyCellTilePair` (1:546c, copies 2 shadow tiles to VRAM) for the top and bottom rows. `DrawGraphicAtCell`
(0:046f) is the general "put graphic H at cell L" used by triggers/items/water: it finds or allocates a slot
(`AllocGraphicSlot` 0:3696) and draws to shadow+VRAM.

**Scroll streaming.** The whole 16×16-cell map fits the 32×32-tile BG map, but the game still streams edge strips
as the scroll centre crosses half-map boundaries. `UpdateScrollStrips` (1:4956) derives a cell column/row from
SCX/SCY (`(SC+$40)>>4 & $0F`), keeps four half-flags (`$C506/$C50C` horizontal, `$C513/$C516` vertical), and on a
0↔1 transition calls the tile-program builder with a strip type. `RestoreMapAfterDialog` (0:1512) forces a full
refresh by setting all four flags to 2.

**Tile program (code copied to RAM).** `BuildAndRunTileProgram` (1:4a61) emits a self-contained blast program at
`$D800` using `LD SP,<vram>` + repeated `LD BC,<tilepair>; PUSH BC` (stack writes during VBlank), ending
`jp $4b8f`. Four strip types (A at entry):
- A=1: **fill** a vertical strip (4 cells wide, C rows) with the *marked* metatile (`$C53B`), alternating
  `push bc` (TL,TR) / `push de` (BL,BR) per row.
- A=2: **copy** a vertical strip (4 cells wide, C rows) from the shadow.
- A=3: **fill** a horizontal strip (8 rows, B*2 tiles wide) with the marked metatile.
- A=4: **copy** a horizontal strip (8 rows, D*2 tiles wide) from the shadow.
The executor (local `.RunTileProgram` at 1:4b45) saves SP to `$C54E`, waits for VBlank/safe STAT (with a
`wDmaInhibit` handshake and a `$C53F` flag checked against the VBlank handler), then `jp $D800`.
`FinishTileBlast` (1:4b8f, a global routine — jumped to from RAM) restores SP and rets.
Probed: `probe.py 1:4a61 --regs a=01,c=10,de=9820` produced the `$31 … $C5×4/$D5×4 … $C3 8F 4B` program and
changed VRAM. **Slot bit 7 (FORMATS §2 open) resolved:** the bit-7 slot is the *background fill* metatile;
`EnterArea` clears bit 7 and stores `slot*4` in `$C53B`, which types 1/3 paint. Every area has one (overworld 02 =
water $0B; dungeons typically wall $08/$01). It is the terrain surrounding the map, painted into edge strips.

**Water & arrow animation.** Two families of "special" graphics get per-frame VRAM tile swaps:
- Graphics **0B, 0D, 24, 36** (water / liquids / whirlpool): slots tracked in `$C53A/$C54A/$C54C/$C55B`, frame
  counters `$C52F/$C549/$C54B/$C55A` (0–3). `AnimateWater` (0:167c) copies the next 64-byte frame from bank 3
  `$5B00/$5C00/$5D00/$5E00` into `$9000+slot*64` (address math `AnimFrameAddress` 0:16ef). Probed in 0:02:
  `$C52F` 00→01 and VRAM metatile bytes changed.
- Graphics **25, 26, 27, 28** (arrow floors): slots `$C7D8-$C7DB`, animated by `AnimateArrowFloors` (0:1717) at
  frames 5/15/20/30 of `$C503` from bank 3 `$5EC0/$5F40/$5FC0/$6040`. They are ALSO conveyors — see triggers below.
  `DrawAreaMap` records their slots but nothing else reads `$C7D8-DB` except 0:1717.

**Talk printing.** `ShowTalkRecord` (0:126e) picks the record (FORMATS §6), then local `.FindKeyedString` (0:12a4)
skips strings until key `$FF` or the speaker's cell. It counts runes to set the Lord-British progress index, copies
the dictionary (4:$6A35) and prints name + string via `PrintString` (0:01c2). `PrintTextWordWrap` (0:0255) is the
word-wrapping printer (right column `$C50D`), used by `PrintString` for wrapped text. `WaitForButtonPress`
(0:137c) advances pages. `UpdateHpDisplay` (0:138b) / 0:13e8 draw the HP/MP heart bars at `$9D00/$9D01` (or queue
to the partner in 2P). `ShowFallenPartnerMessage` (0:14bd) prints the 2P "Please wait for the <class> who has
fallen!" notice (text 1:$7F98/$7FCA).

**Objects & triggers.** `PlaceObject` (0:0d09) is the FORMATS §5 "v≥$80" action: place object B at cell A
($FF=random free, 0=nothing), dispatching creature (`SpawnCreatureAtCell` 0:0d6b → `SpawnCreatures`), placed tile
(`PlaceTileObject` 0:1445), or price. `IsCellFree` (0:055c) is the free-cell predicate (Z=blocked/occupied) used by
the random-cell loops; it checks passability (0:04ef), the player's cell, then creature occupancy via 0:2afd.
`CollectGraphic3CCells` (1:5187) rebuilds the `$C7C0` list of graphic-$3C cells after load and after triggers;
0:3d0a rolls a 1/256 chance per listed cell per frame (purpose of $3C still open).

**Sprites.** `LoadCreatureSprite` (0:28e8) loads a creature's frames into VRAM `$8800+n*128`, dedup via the
`$C580` table (`$C539` = count). Bit 6 selects PeopleGfx (bank 1) vs CreatureGfx (bank 6). **Sprite bit 7 (FORMATS
§4 open) resolved:** large creatures load 6 frames (384 bytes = 3 sprite slots) instead of 2; `$C539` advances by 3.
`UpdateCreatureOam` (1:5005) builds a creature's OAM entry; `RefreshOamAndProjectiles` (1:506a) clears creature
OAM, animates `$D300` projectiles and DMAs OAM. `ClearCreatureSlot0` (1:514a) frees slot 0.

---

## Trigger callers / the $25–$28 path (FORMATS §5 open — resolved)

`.ArrowFloorPush` (local at 0:1f79 inside the movement handler L_00_1f5f): when the player's cell graphic is
$25–$28, it computes a neighbour 2 cells away (direction per graphic: $25=left, $26=right, $27=up, $28=down),
checks it is free (`IsCellBlockedByPartner` 1:51bf) and passable (0:04ef), sets a 16-step cooldown `$D13D`, then
scrolls SCX/SCY by ±32 px and falls into `UpdateAfterScroll` (0:1fe7). So **graphics $25–$28 are arrow/conveyor
floors that push the player 2 cells**, not a record-trigger path. Read from code; direction offsets verified by
hand ($00E0/$0020/$E000/$2000 → col/row ±2). `UpdateAfterScroll` blanks the palette, recomputes the player cell,
refreshes strips + OAM, restores palette $E4, and syncs in 2P.

## Boat (1:528b)

`SailBoat` is entered from the warp handler (0:22a3) when the player steps on graphic **$2B in a surface area**
(`$C7D3` set, `$C7E0`=0). It places a boat sprite (tile $BC from SurfaceMetatileGfx+$240) and runs a joypad-driven
scroll of the overworld. **Verified by screenshot** (`probe.py 1:528b --area 0:04 --force --shot`): the boat sprite
sits on open water. Corroborated by the "No fishing. / No boating." sign (FORMATS §6). Graphic $2B = boat.

---

## RAM proposals (DEF lines for src/constants.inc)

```
DEF wRuneFlags        EQU $d135 ; bitmask of the 8 runes recovered (one bit each; NOT a plain count)
DEF wVisitedAreas     EQU $d140 ; bit array of areas entered (1P); area|$80 for set 1; 2P at $cd60
DEF wAreasEntered     EQU $d182 ; BCD count of distinct areas entered
DEF wPrevAreaEncoded  EQU $c500 ; area id | set<<7 of the area just left (restore-on-return key)
DEF wCurAreaEncoded   EQU $c50f ; current area id | set<<7 (copied to $c500 on enter)
DEF wObjectTableSel   EQU $c509 ; 0 = list A, nonzero = list B (creature/placed-tile template table)
DEF wObjTableByHeader EQU $c55c ; area header bit 3: object table select for trigger-placed objects
DEF wCreatureCount    EQU $c526 ; number of occupied creature slots
DEF wSpriteSetCount   EQU $c539 ; number of loaded creature sprite sets
DEF wSpriteSetTable   EQU $c580 ; 16 entries: sprite byte (frame bit cleared) per loaded set
DEF wPlacedTileSlots  EQU $c5b0 ; 16 entries: metatile graphic per placed-tile slot ($ff = free)
DEF wScrollFillTile   EQU $c53b ; tile base (marked slot*4) of the background fill metatile
DEF wWater0BSlot      EQU $c53a ; graphic 0B slot (water)
DEF wWater0DSlot      EQU $c54a ; graphic 0D slot
DEF wAnim24Slot       EQU $c54c ; graphic 24 slot
DEF wAnim36Slot       EQU $c55b ; graphic 36 slot (whirlpool/teleporter)
DEF wArrow25Slot      EQU $c7d8 ; graphic 25 slot (arrow floor)
DEF wArrow26Slot      EQU $c7d9 ; graphic 26 slot
DEF wArrow27Slot      EQU $c7da ; graphic 27 slot
DEF wArrow28Slot      EQU $c7db ; graphic 28 slot
DEF wWater0BFrame     EQU $c52f ; water 0B animation frame counter (0-3)
DEF wWater0DFrame     EQU $c549 ; water 0D frame counter
DEF wAnim24Frame      EQU $c54b ; graphic 24 frame counter
DEF wAnim36Frame      EQU $c55a ; graphic 36 frame counter (skips 3)
DEF wSavedWaterCell   EQU $c53c ; cell to restore to water $0B (set by the MP-cost interaction at 0:3cba)
DEF wGfx3CCellList    EQU $c7c0 ; 0-terminated list of graphic-$3C cells (rebuilt by 1:5187)
```
Scroll-strip half-flags `$C506/$C50C/$C513/$C516` are described above but NOT given DEF names: they are 0/1
half-map state (2 = force refresh) and their exact spatial assignment is not fully settled.

---

## FORMATS.md corrections / refinements (with evidence)

- **§2 slot bit 7 = background fill metatile.** `EnterArea` (0:2668) clears bit 7 and stores `slot*4`→`$C53B`;
  tile-program types 1/3 paint strips with it. Every area has one (scan of all 270 decoded areas). Resolves "open".
- **§2 slot/cell bit 6 = trigger variant flag (likely).** `DrawAreaMap` matches a cell to a slot by exact value,
  else by graphic `&$3F`; passability (0:04ef/0:055c) and trigger keys clear bit 6 (`&$BF`). So `G` and `G|$40`
  look identical but are distinct trigger keys. 1:5210 also matches bit-6 variants to reclaim slots. Marked likely
  (not probed end-to-end).
- **§2 header bit 3 (`$C55C`) = object table select** (already stated in §5; §2 left it open). Confirmed in
  `PlaceObject`/`SpawnCreatureAtCell`.
- **§3 water animation split.** Graphics 0B/0D/24/36 animate via `AnimateWater` (0:167c); graphics 25/26/27/28
  animate via `AnimateArrowFloors` (0:1717) AND act as conveyors (0:1f79). They are arrow floors, not water.
- **§4 sprite bit 7 = large creature, 6 frames** (0:28e8 loads 2+4 frames, `$C539`+=3). Resolves "open".
- **§5 $25–$28 path = arrow floors** pushing the player 2 cells (0:1f79), not a record trigger. Resolves "open".
- **§6 `$D135` is a rune bitmask, not a count.** The Lord-British progress loop (0:12d5) tests individual bits
  against table 1:$7E1B; `IsRuneTileTaken` (0:3f79) tests bits too. The "count" is derived. Also the rune-count
  address cited as 0:12CB is mid-instruction; the loop is 0:12d5–0:12f2 inside `ShowTalkRecord`.

## Cross-lane: 0:04ef passability (B4 owns the name — investigated, not proposed)

Returns **Z=1 for impassable, NZ (A=$FF) for passable** (the blocked path can leave A≠0; callers test Z).
Probed in 0:02: A=$00→$FF/NZ (passable); A=$0B→Z (blocked); A=$36→$FF/NZ (passable here, but `IsCellFree`
special-cases $36 as blocked for spawning). Logic: graphic `&$BF`; special override `$C536`/`$C50E`; then the
0-terminated impassable list 1:$685F = `05 03 10 11 20 21 09 1e 0e 1d 08 01 0b 14 38 39 3b 3c 3d 12 2c 2d 33 0c`;
if not listed and not surface (`$C7D3`=0), the dungeon-only values `$1c $3a $1f $2b $30 $13 $1a $1b $0f $2a` are
also blocked. Callers: 0:055c, 0:1f5f, 0:2996, 0:2dd8, 1:4bab.

Other cross-lane flags in the CSV: 0:2996 (B4 step-on handler), 1:50c3/1:514a/1:506a (B4 creature/respawn),
1:51bf (B6 partner), 0:14bd (B6 fallen-partner notice), 0:046f/0:3696 (shared map drawing).

## Left unnamed / open

- **0:1323** — not a routine or local-label boundary; it is the `call L_00_01b5` site inside `ShowTalkRecord`
  (owner `.L_00_12f2`). No meaningful name; the talk flow is covered by `ShowTalkRecord` + `.FindKeyedString`.
- **0:04ef** — cross-lane B4 (see above); deliberately not proposed.
- **1:5210 `ReclaimGraphicSlot`** — purpose is clear from its caller (0:3696 calls it only when all 16 slots are
  full and uses the returned slot), but the exact bit-6 reclaim/redraw strategy is only partly understood; review
  suggested. NOT reached by coverage.
- **Graphic $3C** (list at `$C7C0`, 1:5187) — collected and randomly acted on (1/256/frame, 0:3d0a) but the game
  meaning (crumbling wall? sparkle?) is open; named descriptively.
- **0:3e29 `RestoreWaterCell`** — behavior is clear (restore `$C53C` cell to water) but the creating interaction
  (0:3cba, costs MP, turns water to $15) is only partly understood; name describes the restore only.
- Scroll-strip half-flag geometry (`$C506/$C50C/$C513/$C516`) — fill-vs-copy trigger positions read from code but
  not probed end-to-end; no DEF names proposed.
