# Lane B4 — player, creatures, combat, items, inventory, shops

Method: leaves-first via `xref.py --order`, read `src/bank_00.asm`/`bank_01.asm`, probed with
`probe.py --area 0:18 --force` and a scratch dumper (`build/b4/dump_slots.py`, reuses `emu`/`coverage`
without editing tools). Movement checked with `emu.py` playing the INTRO route then holding a direction.
`labels.csv` grew from 78 to 189 rows while I worked (B1/B3/B6 merged); I dropped 12 proposals whose
addresses were already named (see Cross-lane). 145 rows proposed (129 routines/data + 16 local labels).

## 1. Movement, scroll and warps (for ENGINE.md)

The player is **not** a creature slot in 1P: it is drawn as OAM sprites 0/1 (`$c000`/`$c004`) by
`UpdatePlayerSpriteFrame` (0:$1926), which loads a 64-byte frame from bank 3 `$4000 + champion*$c0 +
facing*$40` (champion `wChampion` $d133; facing bits 7/6 = down/up add $40/$80; left flips via OAM).
Creature slots `$d000` hold monsters; in 2P slot 0 is the partner.

Per-frame movement (`UpdatePlayerMovement` 0:$2039, called from the main loop 0:$1e6f):
- `wMoveSpeed` ($d132, init $40) is added to `wSpeedAccum` ($c546); the carry sets `wScrollStepFlag`
  ($c548) = "scroll a second pixel this frame". So speed is pixels/frame in 1/256 units.
- Direction comes from `hJoyLatch` ($ff8c) high nibble (bits 7/6/5/4 = down/up/left/right), latched into
  `wScrollDir` ($c505, bit0 = "cell move in progress") and `wLastDir` ($c533).
- `.ScrollStep` ($20c1) scrolls SCY/SCX one pixel. The camera is centred on the player
  (`CenterScrollOnCell`: SCY=row*16-$40), so the map edge is reached at SCY/SCX = $b0 (row/col 15) or
  $c0 (row/col 0). Hitting it jumps to `.LeaveByEdge` ($21d9): return to door area `wReturnArea` ($d130)
  / cell `wReturnCell` ($d131) via `WarpToArea` D=1 (FORMATS §7).
- After the last pixel, `.StepOnCell` ($21b3) runs `HandleSpecialCell` + `ApplyTriggers`, then latches the
  held direction into `wJoyHoldMask` ($c525). A blocked move goes to `.BumpBlocked` ($21f6):
  `BumpAttack`/`BumpSprites` (0:$08c1/$08d5) shift every creature sprite 1px.

**Joypad semantics (resolves the integrator's open question; code + probe):**
- `hJoyLatch` $ff8c = `raw & ~wJoyHoldMask`, then the main loop ORs back latched A/B buttons
  (`wJoyBtnLatch` $c52b & 3) when the scroll is cell-aligned, or the raw direction bits while scrolling.
- `hJoyEdge` $ff8d = `(prev $ff8c ^ raw) & raw` = newly-pressed bits (Start bit3 opens the menu,
  A bit0 / B bit1 use the equipped items).
- `wJoyHoldMask` $c525 = the direction bits consumed by the current cell step; set at step end
  ($21cc), cleared by `ReadJoypad` when `($c525 & raw)==0` (key released). Probe: holding right set
  $c525=$10 at the cell boundary and cleared it on release; the player advanced cell-by-cell.
- `wJoyBtnLatch` $c52b accumulates the button bits so a tap is not lost between frames.

`WarpToArea` (0:$22a3, A=dest area, D=door flag): `GetAreaWithSetBit`/save map; if the cell under the
player is $3a/$18 (`.DungeonEntrance` $22db) play SFX $24, save area/cell/set to $d12b/$d12c/$d13f and
show the title card (`ShowDungeonTitleCard` 0:$17cb) when the (area,cell) is in 1:$6888; if the cell is
$2e/$13 (door, `.SaveDoorReturn` $2331) save the return point and spawn at cell $f7; `.CheckSetSwitch`
($2354) scans the 8 pairs at 1:$6878/$6880 (first 4 → set 1, last 4 → set 0); `.LoadTargetArea` ($2387)
sets `wAreaId`, `ClearSprites` + `EnterArea`, restores the screen and `SaveGame`. `ShiftScrollForWarp`
(0:$0696) adds $40 to SCY/SCX (wrap $c0..$b0) for non-door warps. `SaveGame` (0:$2425) →
`SavePlayerRecordToMbc2` (0:$06de): MBC2 RAMG=$0a, `$d100-$d1fd` written as nibbles to `$a000` with a
xor/sum checksum, RAMG=0. `MarkAreaVisited` (0:$3eb6) sets a bit in the visited bitmap and adds 100 score.
`StartNewGame` (0:$3f06) warps to overworld 02, return cell $86.

## 2. Creature slots and AI (for ENGINE.md)

16 slots × 16 bytes at `$d000` (`wCreatureSlots`). Byte0=$ff = free. Confirmed by reading
`SpawnCreatures` (0:$2821), `IsCreatureAtCell` (0:$2afd), `UpdateCreatureOam` (1:$5005),
`KillCreature` (0:$0922) and a live dump of area 0/18 and 0/20:

| byte | meaning | evidence |
|---|---|---|
| 0 | column ($ff free) | SpawnCreatures, dump |
| 1 | row | SpawnCreatures, dump |
| 2 | sprite graphic = template byte1 (bit0 anim, bit6 person sheet, bit7 large) | SpawnCreatures, LoadSpriteFrames |
| 3 | OAM base offset (0=none); freed by FreeCreatureOam (0:$065f) | $065f, $36db, $1926, dump (slot5=$08) |
| 4 | col facing/move, bit7 = left/negative (magnitude open) | $2afd, $5005, $372b |
| 5 | row facing/move, bit7 = up/negative (magnitude open) | same |
| 6 | spawn-time snapshot of `wSpawnHpAccum` ($c7e2); exact use open | SpawnCreatures |
| 7 | flags = template byte2 (bit2 used by combat) | SpawnCreatures, $30cc |
| 8 | current HP = template byte3 | $3518 sets $7f; dump (bat 8, skeleton $18) |
| 9 | AI type = template byte4 (6 = talkable person) | $2afd sets $c538/$c528 when 6 |
| 10 | damage / talk id = template byte5 (bit7 person, bits0-6 talk id) | TalkToAdjacentPerson $1227; dump shopkeeper $92 |
| 11 | misc = template byte6 | SpawnCreatures |
| 12 | projectile-immunity mask 1 = template byte7 | CheckProjectileImmunity $36fc |
| 13 | projectile-immunity mask 2 = template byte8 | $36fc |
| 14 | 0 at spawn; use open | SpawnCreatures |
| 15 | projectile ref+1 (the $d300 record it fired) | ExpireProjectileRefs $3589 |

Bytes 7-13 = template bytes 2-8 (confirms FORMATS §4). `RemoveCreaturesUnderPlayer` (0:$372b) kills
creatures on the player cell or its facing-adjacent cell on arrival. `IsCreatureAtCell` (0:$2afd) checks
a slot's cell and the cell adjacent in its facing direction; for AI 6 it records `wAdjacentPersonSlot`
($c528) so `TalkToAdjacentPerson` (0:$1227) can show that person's talk record. Creature walking AI is
not in this lane's routine list (the main loop's creature step is in B2's 1:$46f9/$482c); the routines
here are the projectile/combat engine. `UpdateCreatureOam` (1:$5005) picks the sprite frame from the
facing bytes and the animation phase (`wFrameCounter` $c503 & 7).

## 3. Combat and projectiles (for ENGINE.md)

`$d300` = 32 projectile records × 8 bytes (`wProjectileRecords`); `$c7a0` = the projectile type per
record (`wProjectileTypes`, indexed by record/8). Byte0 = OAM ref+1 (0 = free), bytes1/2 = col/row,
byte4 = flags (bit1 hit, bit2 player-owned, bit4 homing, bit6 bounce); the remaining bytes (velocity,
lifetime, target) are filled differently by spells vs death effects — **partly open**, see below.

- `FireProjectile` (0:$2dd8, A=type→`wProjectileType` $c545) is the spell/projectile dispatcher: a big
  table maps type → velocity template (HL), flags (DE), sprite id (`wProjectileSprite` $c543) and MP cost
  flag (`wProjectileMpCost` $c542). It aims using `wFacing` ($c533) and the player cell, checks the target
  cell (`CheckCellPassability`, `IsCellProjectilePassable` 1:$516a), allocates a record
  (`FindFreeSlotD300`) and fills it. Type $7b → `SpawnBurst`; $0a spawns a follow-up $f1.
- `UpdateProjectiles` (1:$4bab, called every frame) moves each record by its velocity
  (`MoveProjectileSprite` 1:$4df4), decrements lifetime, tests cell collisions ($1d/$38 →
  `SpawnCellEffect` 0:$1786) and creature hits, and on expiry transforms (tile $30 → $34/$35/$36) or frees
  the record (`FreeProjectile` 1:$4e46); flag bit3 → `SpawnRadialBurst` explosion.
- `ResolveCombatHits` (0:$30cc) builds two target lists: `$cd00` = each creature's facing cell,
  `$cd20` = each projectile's cell. It matches projectiles to creatures (within 5 cells), checks immunity
  (`CheckProjectileImmunity` 0:$36fc against `ProjectileImmunityTable` 1:$6826), applies damage
  (`ApplyDamageToPlayerRecord`/`DamagePlayer`), kills (`KillCreature` 0:$0922 → `SpawnDeathEffect`
  0:$364e), awards score (`AwardKillScore` 0:$3e6b via `CreatureScoreTable` 1:$7e9b) and drops loot
  (StepLfsr chance → `PlaceObject`). `.HitPlayer` ($33df) is the player-damage branch.
- Damage math: `ReduceDamageByDefense` (0:$3615) does `C -= (C>>3) * (high nibble of wDefense $d124)`,
  min 1. **Probed:** C=$40, $d124=$30 → C=$28 (reduction 24 = 8*3). `wDefense` comes from equipped armor
  `wArmor` ($d134) via `UpdateDefenseFromArmor` (0:$35e9) / `ArmorDefenseValue` (0:$35f6): item
  0/$0a/$0b/$20 → $30/$40/$20/$50 (eighths reduced). `DamagePlayer` (0:$05c0) gates on invincibility
  timers ($c7d4/$c7d5=$24), reduces, subtracts HP, flashes the player (`RegisterSpriteFlash` A=3) and
  calls `PlayerDeath` (0:$342b) at HP≤0. `PlayerDeath` 1P: death screen (`ShowDeathScreen` 0:$17d8),
  drop rune items $22/$23, respawn at the dungeon entrance ($d12b/$d13f) or castle with full HP.
- Sprite flash: `RegisterSpriteFlash` (0:$07a4, A=OAM attr offset) adds (timer 12, offset) to
  `wSpriteFlashTable` ($c590, 16×2); `UpdateSpriteFlashes` (0:$07ca) toggles OAM attr bit4 (OBP1) every 4
  frames and restores on expiry. **Probed:** $07a4(3) wrote $c590=$0c/$c591=$03; $07ca toggled
  $c003/$c007 $00→$10 and decremented the timer. So "flash" = palette flip, not a hop.
- `ExpireProjectileRefs` (0:$3589) clears the player's B/A projectile refs ($d136/$d137) and each
  creature's byte15 (and partner $d176/$d177) when the referenced record is freed.

**StepLfsr is the RNG (resolves the integrator's open question).** `StepLfsr` (0:$030f) returns A = the
*pre-shift* low byte ($ff92); callers use it as a random value: `CheckCellForSpawn` ($055c, `and $30`),
`PlaceObject` ($0d09 random free cell), `SpawnCreatures`, `FireProjectile` ($2dd8), combat loot ($30cc),
`UpdateBombs` ($3d0a, `cp $a4`). constants.inc already notes "Random returns the pre-shift low byte".

## 4. Inventory, items and shops (for ENGINE.md)

Player record `$d100-$d13f` (64 bytes, swapped with partner in 2P), confirmed by dump:
`$d100-$d11f` inventory (32 slots, $ff empty); `$d120` gold (BCD); `$d121/$d122/$d123` =
Strength/Intelligence/Dexterity (BCD, init $15; the status text 1:$7fdc prints "ST/IQ/DX" from these);
`$d124` defense; `$d125/$d126` B/A equipped items; `$d127-$d12a` HP/maxHP/MP/maxMP; `$d12b/$d12c/$d13f`
dungeon-entrance save; `$d12d/$d12e` saved scroll; `$d130/$d131` return area/cell; `$d132` speed;
`$d133` champion; `$d134` armor; `$d135` runes bitmask; `$d136/$d137` B/A projectile refs;
`$d138/$d139` B/A reuse cooldowns; `$d13a/$d13b/$d13c` player blink tile/attr/timer; `$d13d` push timer.

- Floor items live in `wFloorItems` ($c5b0, 16 bytes); a map cell with bit7 set holds `$80 | slot`
  (bit6 kept). `PlaceFloorItem` (0:$1445) stores an item and draws its icon (`ItemIconAddress`);
  `PickUpFloorItem` (0:$0b16) is the step-on handler, `ClearFloorItemCell` (0:$0c76) removes it.
- `PickUpFloorItem` dispatches by item: $24-$2b → `CollectRuneDispatch`/`CollectRune`; bit7-set →
  **shop purchase** (price = `ShopBuyPrices` 1:$5571[item&$7f], BCD, subtracted from gold; $99 = not for
  sale); keys $1d/$1e/$1f and $2e → only if not already held; $10 → HP+8, $14 → MP+8; $09 → gold+1,
  $15 → gold+5; $22/$23/$2f → inventory; else equip to A ($d126) then B ($d125) then inventory.
  **Probed shop 0/20:** floor items $8b/$80/$81/$9a/$82 → prices 25/50/60/20/35 (matches FORMATS §4).
- `CollectRune` (0:$0a14, A=rune graphic $23-$2a): set the `wRunes` bit; runes grant +3 to a stat and a
  bonus — mask $2e → Strength+3 & maxHP+8 (cap $4f), $96 → Intelligence+3 & maxMP+8, $5a → Dexterity+3 &
  speed+$33 (cap $ff); then full heal and `ShowRuneShrine` (0:$3f9c). `PrintStatBonus` (0:$0b02) prints
  "You have gained Strength/Intelligence/Dexterity!" (1:$7f63). `IsRuneCollected` (0:$3f79) hides
  collected runes in list-B areas.
- `UseEquippedItem` (0:$2d37, HL=$d125/$d126): checks cooldowns, sets $d138/$d139=$20, dispatches special
  items then `FireProjectile`. Special items: $2d `UseFishingRod` (hook water $0b → bobber $15, $c53c);
  $2e `UseWaterWalkItem` (likely; $c53d=$17 lets the player pass water $0b); $31 `UseSummonItem` (spend MP,
  $c55e timer, `UpdateSummon` $3d4c); $32 `UseHealingPotion` (HP+8); $33 `UsePickaxe` (likely; break rock
  $12); $34/$37 `UseBombItem` ($c7d2=2, `UpdateBombs` $3d0a scans `wBombCells` $c7c0 from
  `FindBombableCells` 1:$5187 which collects graphic $3c cells). `ConsumeEquippedItem` (0:$3dac) removes
  the B/A item. `GetFacingAdjacentCell` (0:$3dbb) returns the cell in facing direction $c533.
- `SpawnRadialBurst` (0:$0809) fires projectiles in 7 directions (`DirectionBurstTable` 1:$681f) around a
  cell; `SpawnBurst` (0:$0802) presets the type. Used by explosions and the 2P burst.
- Shops: display prices `ShopPrices` (1:$55a1, already named) are drawn by `SpawnPriceTag` (0:$0db4,
  object type $68-$74) via `PriceTagLayoutA/B` (1:$7e23/$7e3a); buy prices are the separate
  `ShopBuyPrices` (1:$5571). Shop areas (set0 1D/1E/20/21, set1 0F/45) are left by walking off the edge
  (FORMATS §7). `PlaceObject` (0:$0d09) dispatches object types: <$48 creature, $48-$67 placed tile,
  $68-$74 price, $7f special (`SpawnObjectCreature` 0:$0e72 — left unnamed, see below).
- HUD: `DrawHpBar`/`DrawMpBar` (0:$138b/$13e8) draw bars at $9d00 from HP/maxHP (8 HP per tile);
  `DrawGoldHud` (0:$040f) prints gold at $9ce0; `UpdateEquippedIcons` (0:$04c1) loads B/A icons.
  `AddScoreBcd` (0:$3e46) adds to the 3-byte BCD score `wScore` ($d182, partner $d188).

## 5. RAM proposals (DEF lines for src/constants.inc)

Already named by B1/B3/B6 and NOT re-proposed: $c51d wScrollDir, $c533 wActivePlayer (also the facing
mask, see open), $c537 wTransitionState, $c50b wTalkRecord, $c535 wTalkCell, $c510 wLinkRole, $ff92-95.

```
DEF hJoyLatch        EQU $ff8c   ; latched joypad: directions live, A/B latched via wJoyBtnLatch (ReadJoypad + main loop)
DEF hJoyEdge         EQU $ff8d   ; newly-pressed joypad bits = (prev hJoyLatch ^ raw) & raw
DEF wJoyHoldMask     EQU $c525   ; direction bits consumed by the current cell step; cleared on release
DEF wJoyBtnLatch     EQU $c52b   ; latched A/B button bits carried between frames
DEF wMoveSpeed       EQU $d132   ; player speed, pixels/frame in 1/256 units (init $40; +$33 per speed rune)
DEF wSpeedAccum      EQU $c546   ; speed accumulator; carry -> wScrollStepFlag
DEF wScrollStepFlag  EQU $c548   ; 1 = scroll a second pixel this frame
DEF wMoveStartCell   EQU $c523   ; player cell saved at move start (RestorePlayerCellSave)
DEF wLastDir         EQU $c533   ; (see wActivePlayer) facing bits 7/6/5/4 = down/up/left/right
DEF wDefense         EQU $d124   ; damage reduction: high nibble = eighths reduced (ReduceDamageByDefense)
DEF wArmor           EQU $d134   ; equipped armor item id (UpdateDefenseFromArmor)
DEF wGold            EQU $d120   ; gold coins, BCD (DrawGoldHud)
DEF wStrength        EQU $d121   ; Strength, BCD (drives maxHP; status "ST")
DEF wIntelligence    EQU $d122   ; Intelligence, BCD (drives maxMP; status "IQ")
DEF wDexterity       EQU $d123   ; Dexterity, BCD (drives speed; status "DX")
DEF wBItem           EQU $d125   ; equipped B item ($ff empty)
DEF wAItem           EQU $d126   ; equipped A item ($ff empty)
DEF wChampion        EQU $d133   ; champion id (player sprite frame base)
DEF wRunes           EQU $d135   ; runes recovered bitmask (CollectRune)
DEF wReturnArea      EQU $d130   ; door return area ($ff none)
DEF wReturnCell      EQU $d131   ; door return cell
DEF wDungeonArea     EQU $d12b   ; area saved when entering a dungeon title card
DEF wDungeonCell     EQU $d12c   ; cell saved at dungeon entrance
DEF wDungeonSet      EQU $d13f   ; set saved at dungeon entrance
DEF wSavedScx        EQU $d12d   ; saved SCX (respawn/scroll restore)
DEF wSavedScy        EQU $d12e   ; saved SCY
DEF wBItemProjectile EQU $d136   ; B-item projectile record ref+1 (ExpireProjectileRefs)
DEF wAItemProjectile EQU $d137   ; A-item projectile record ref+1
DEF wBItemCooldown   EQU $d138   ; B-item reuse cooldown (UpdateFrameCounters)
DEF wAItemCooldown   EQU $d139   ; A-item reuse cooldown
DEF wPlayerBlinkTile EQU $d13a   ; player sprite tile saved for damage blink
DEF wPlayerBlinkAttr EQU $d13b   ; player sprite attr saved for blink
DEF wPlayerBlinkTimer EQU $d13c  ; player blink countdown
DEF wPushTimer       EQU $d13d   ; boulder-push animation countdown ($10)
DEF wCreatureSlots   EQU $d000   ; 16 creature slots x 16 bytes (see notes 2)
DEF wFloorItems      EQU $c5b0   ; 16 floor-item slots; cell bit7 set = $80|slot
DEF wProjectileRecords EQU $d300 ; 32 projectile records x 8 bytes
DEF wProjectileTypes EQU $c7a0   ; projectile type per record (index = record/8)
DEF wCreatureTargets EQU $cd00   ; 16 x (col,row) creature facing cells (ResolveCombatHits)
DEF wProjectileTargets EQU $cd20 ; 32 x (col,row) projectile cells
DEF wSpriteFlashTable EQU $c590  ; 16 x (timer, OAM attr offset) palette flashes
DEF wScore           EQU $d182   ; 3-byte BCD score (AddScoreBcd)
DEF wPartnerScore    EQU $d188   ; partner's 3-byte BCD score (2P)
DEF wVisitedAreas    EQU $d140   ; 1P visited-area bitmap (overlaps wPartnerRecord in 2P; 2P uses $cd40)
DEF wFishingCell     EQU $c53c   ; cell of the fishing bobber (UseFishingRod)
DEF wWaterWalkTimer  EQU $c53d   ; frames the player may pass water $0b (UseWaterWalkItem, likely)
DEF wSummonTimer     EQU $c55e   ; summon duration/MP (UseSummonItem)
DEF wBombTimer       EQU $c7d2   ; bomb active timer (UseBombItem)
DEF wBombCells       EQU $c7c0   ; 0-terminated list of bombable $3c cells (FindBombableCells)
DEF wInvincibilityTimer EQU $c7d4 ; player post-hit invincibility frames ($24)
DEF wPartnerInvincibility EQU $c7d5 ; partner post-hit invincibility (2P)
DEF wAdjacentPersonSlot EQU $c528 ; slot offset+1 of the talkable person adjacent in facing dir
DEF wCreatureCount   EQU $c526   ; number of creature slots used (SpawnCreatures)
DEF wSpawnHpAccum    EQU $c7e2   ; cumulative HP of creatures spawned this area (snapshot in slot byte6)
DEF wNextOamIndex    EQU $c539   ; next free OAM sprite index for creature allocation
DEF wOamSpriteGfx    EQU $c580   ; 16 bytes: sprite graphic per OAM slot (AwardKillScore)
DEF wFrameCounter    EQU $c503   ; frame counter mod 32 (animation phase; UpdateFrameCounters)
DEF wProjectileType  EQU $c545   ; current projectile/spell type (FireProjectile)
DEF wProjectileMpCost EQU $c542  ; MP cost flag for the current projectile
DEF wProjectileSprite EQU $c543  ; projectile sprite/behavior id
DEF wDeathCount      EQU $c7dc   ; player deaths (2P game over at 2)
DEF wAbyssFlag       EQU $c7d3   ; in the Abyss (passability/enter changes)
DEF wDeathFlag       EQU $c7e0   ; player death in progress
DEF wWarpCooldown    EQU $c7e5   ; frames before warp cells re-trigger (FindWarpAtPlayerCell)
DEF wDamageCellFlag  EQU $c51f   ; damage applies to the swapped record (HandleDamageCell)
```
Partner mirrors (2P, cross-lane B6): $d172 speed, $c586 speed accum, $c7e9 dir, $c52c hold mask,
$d17d partner-local, $d176/$d177 projectile refs, $d178/$d179 cooldowns, $d17a/$d17b/$d17c blink,
$c7dd/$c7de saved scroll. Proposed only if B6 has not named them.

## 6. Evidence for non-obvious names (probes)

- `ReduceDamageByDefense` $3615: `--regs c=40 --poke d124=30` → C $40→$28. Confirms (C>>3)*defense.
- `RegisterSpriteFlash` $07a4(3): wrote $c590=$0c, $c591=$03. `UpdateSpriteFlashes` $07ca with
  $c590/$c591/$c503 poked: $c003/$c007 $00→$10, timer $0c→$0b. Confirms palette-flash, OAM attr offset.
- `CheckCellPassability` $04ef: a=$02→A=$ff NZ (passable); a=$05/$0b/$1c→A=value Z (blocked).
  Convention: Z = blocked, NZ ($ff) = passable.
- Creature/player dump (area 0/18, 0/20): slot bytes 2/3/8/9/10/12/13 and the whole player record
  (gold $30, ST/IQ/DX $15, HP/MP $27, speed $40, champion 3, A item $0f) as in §2/§4.
- Movement: INTRO then hold right → player cell $96→$97→$98, $c525=$10 latched then cleared on release.

## 7. Cross-lane flags and conflicts

- Cross-lane proposed (flagged in CSV comments): B2 — PlaceObject $0d09, PlaceFloorItem $1445,
  RedrawCellGraphic $046f, PutMetatileAlloc $3696, AllocMetatileSlot 1:$5210, CalcGfxCopyAddr $16ef;
  B5 — ShowDungeonTitleCard $17cb, ShowDeathScreen $17d8, ShowRuneShrine $3f9c, ShowEnding $19cd,
  RestoreAfterScreen $17e7, EnterAbyss 1:$528b; B6 — UpdatePartnerMovement $37c7, PartnerScrollStep
  $3804, PartnerMoveCell $3880, and the Link* helpers (dropped, already named by B6).
- **Dropped (already named by B1/B6 while I worked):** $0a02, $08c1, $3bcc, $3f56, $3b27, $3b4b, $3b70,
  $3b72, $3afe, $3b0a, $3b10, 1:$55a1.
- **Conflict for the integrator:** B6 named 0:$0a02 `LinkSlaveRequestDialog`, but it is also the rune
  entry point: `PickUpFloorItem` calls it for runes $24-$2b, and when `wLinkRole`!=$80 it falls straight
  into `CollectRune` ($0a14). The slave path ($c510=$80) stores A in $c50b and jumps 1:$46c8. Suggest a
  name covering both (e.g. `CollectRuneOrSlaveDialog`) or a comment noting the fall-through.
- $08c1 (B6 `LinkQueueCreatureMove`) falls into $08d5 `BumpSprites` (proposed): the 1P bump animation.
- $c533 is B6's `wActivePlayer` but in 1P it is the **facing direction** mask (bits 7/6/5/4 =
  down/up/left/right) used by FireProjectile, UpdatePlayerSpriteFrame, GetFacingAdjacentCell. The comment
  should mention both uses. $c535 (`wTalkCell`) is also reused as the price-layout scratch byte in
  SpawnPriceTag.

## 8. Left unnamed (and why)

- 0:$0e72 `SpawnObjectCreature` candidate — object type $7f handler has two paths: (1) cell-indexed
  `CreatureSpawnTable` (1:$7e51) spawning a creature/effect, (2) a talk-byte swap across slots
  (1:$7e55 word pointers). Path 2's purpose is not clear; left unnamed rather than guess.
- 0:$19f5 — bank2 music-update + WaitLY145 + bank7; a screen/sound helper (B3/B5), exact role unclear.
- 0:$1717 `UpdateWaterAnimation` candidate — water frame copy (B2 scope); not named here to avoid
  stepping on B2's tile-program names.
- 0:$0802/$0809 are named, but the exact meaning of the burst type bytes $c530/$c531 ($f0/$f2) is open.

## 9. Open questions

- Creature slot bytes 4/5 magnitude (values $0f/$fa/$08 seen): sign is the facing, magnitude unknown
  (sub-cell movement offset? AI move delta?). Byte6 ($c7e2 snapshot) and byte14 runtime use unknown.
- `$d300` projectile record: byte0 OAM ref, bytes1/2 col/row, byte4 flags confirmed; the velocity /
  lifetime / target byte positions differ between `FireProjectile` and `SpawnDeathEffect` fills — needs
  a focused probe of `UpdateProjectiles` to settle the full 8-byte layout.
- `UseWaterWalkItem` ($3cf2) and `UsePickaxe` ($3d96) are **likely**: $c53d lets the player pass water
  $0b (read in CheckCellForPlayer), and $33 breaks rock $12; item names are not stored as text.
- `EnterAbyss` (1:$528b) likely the Abyss boat (cell $2b, $c7d3); not probed.
- Movement auto-repeat cadence: holding a direction steps cell-by-cell with $c525 gating; the exact
  re-trigger timing (why two cells advanced in the test) was not fully settled — the RAM roles are solid.
