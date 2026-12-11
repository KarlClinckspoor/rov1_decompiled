# Ultima: Runes of Virtue: the game's mechanics, read from its source

This is how the Game Boy *Ultima: Runes of Virtue* (USA ROM) actually plays: the champions and
their numbers, moving and the special floors, combat, the creatures, the items and their magic
point costs, the runes, death on each difficulty, saving, the score and the end. It is read from the
byte-identical RGBDS disassembly in `src/` (the ground truth) and from the lane notes that read it
(`names/notes-b2.md` to `notes-b7.md`). Data formats are in [FORMATS.md](FORMATS.md) and how the
code works as software is in [ENGINE.md](ENGINE.md); this file holds the rules and links those two
instead of repeating them.

**What was checked.** Nothing in this file was checked by running the game. The repo's lane notes
record emulator probes (`tools/probe.py` forcing one routine and dumping RAM) and a scripted
coverage run that walks every area (`tools/coverage.py`); where a statement rests on one of those,
it says **(probed, notes-bN)**. No note records a human playthrough. The ROM's data blocks are
`INCBIN`s of files extracted from the user's ROM, so table contents (creature templates, prices,
score tables) are not in the repo: where a value is quoted from a table, it comes from a lane note
or FORMATS.md, which say they decoded it.

**Conventions**

- **Citations** are `bank:$addr` plus the routine name from `labels.csv`, e.g. `CollectRune`
  (0:$0A14). Local labels are given as `Owner.local`. File paths are `src/bank_0N.asm`.
- **Numbers.** `$` is hexadecimal. A **cell** is one of the 256 squares of a 16 x 16 area, written as
  `$RC` (row nibble, column nibble). A **graphic** is a cell value with bit 6 (and, for placed tiles,
  bit 7) masked off, as the code does with `and $bf` (FORMATS sections 2 and 3).
- **BCD.** Gold, Strength/Intelligence/Dexterity and the score are packed BCD (`daa` after every add).
  HP, MP and speed are plain binary (`sub` without `daa`).
- **Item ids** are the bytes stored in the inventory (`$D100-$D11F`), the B/A slots (`$D125`/`$D126`)
  and the floor-item slots (`wFloorItems`, `$C5B0`). No item names are stored as text (HANDOFF), so
  items are named here only by what the code does with them.
- **Marks.** **(inferred)** marks a conclusion drawn from how several pieces of code fit together
  rather than read from one routine. **(outside knowledge)** marks anything not in the repo.
  **(probed, notes-bN)** marks what a lane note says was observed in the emulator.
- `Random` (0:$030F) returns one byte; "1 in N" below assumes that byte is uniform **(inferred)**.

---

## At a glance

Things the code does that a player might not expect:

- **Difficulty changes only what happens when you die** (section 9). `wDifficulty` (`$D1F3`) is read
  in two places, both in `PlayerDeath` (0:$342B). On Easy you reload the last save; on Medium you
  return to the last dungeon entrance at full HP; Hard does the same but takes all your gold and the
  two restore items.
- **The champions differ only in starting numbers and kit.** Speed ranges from `$01` to `$80`
  (section 2.2); champion 0 always gets an item `$34` back when it respawns.
- **Each rune raises one, two, three or none of the three attributes**, each with its own bonus
  (+8 max HP, +8 max MP, +`$33` speed), then heals you fully (section 7.1).
- **Any "spell" works while you have at least 1 MP.** `SpendMp` (1:$51B1) fails only at MP 0 and
  floors MP at 0, so a 32-MP item works with 1 MP left (section 6.4).
- **The player has no melee attack.** Creatures lose HP only in `ResolveCombatHits` (0:$30CC), from
  projectile records **(inferred)**; even the starting weapon is a projectile type (section 4).
- **Walking past a slime slows you to half speed** (section 5.4).
- **Dying gives back the score you had at the last dungeon entrance** (section 10).
- **The shown score is ten times the stored one**: the printer adds a literal `0` (section 10).

---

## 1. Game flow

### 1.1 From power-on to the first step

`Start` (0:$1AE2) runs `InitGame` (3:$7008), which seeds the random generator, tries the link
handshake, loads the save and runs the attract loop (ENGINE.md "Boot and the main loop" and
"Screens, save data, high scores"). With a valid save the title offers "Journey Onward / Begin a New
Game" (`TitleContinueMenu`, 3:$7515); otherwise `StartNewGame` (3:$7555) runs: champion select
(`SelectChampion`, 3:$78F2), three initials, difficulty (`SelectDifficulty`, 3:$7A91, one-player
only) and the intro text (notes-b5).

### 1.2 What a new game sets (`StartNewGame`, 3:$7555)

| Field | One player | Two players |
|---|---|---|
| Gold `$D120` | `$30` (30, BCD) | 0 |
| Start area `wAreaId` | `$02` (overworld, set 0) | `$03` |
| Inventory `$D100-$D11E` | empty (`$FF`) | empty |
| Inventory slot 31 `$D11F` | item `$36` (return to the castle) | item `$36` |
| Runes `$D135` | 0 | 0 |
| Score `$D180-$D182` | 0 | 0 |
| Dungeon return point | area `$02`, cell `$52` | same |
| Door return `$D130` | none (`$FF`) | none |
| Ending-seen flag `$D1F4` | 0 | 0 |

Then the champion's numbers (section 2.2) are written.

### 1.3 The end

The main loop checks the runes after every frame (0:$1F0D, in `RunPerFrameUpdates`). In one player,
once `wRuneFlags` is `$FF` (all eight) and `$D1F4` is 0, it sets `$D1F4` = 1, sets the saved
position to area `$00`, set 0, with the door return at overworld `$02`/`$86` (`ResetToOverworld`, 1:$519D), saves,
plays sound `$23` and runs `ShowEnding` (7:$4A2A), then reboots (`jp BootGame`). Because `$D1F4` is
saved, a save continued after the ending does not end again **(inferred)**. In two players the game
completes when the partner's rune byte (`$D175`) is also `$FF` (0:$1F4A).

---

## 2. The player

### 2.1 The record

The player is the 64-byte record at `$D100` (swapped with the partner's at `$D140` in two players).
The layout is in notes-b4 section 4; the fields that matter for play:

| Address | Field | Notes |
|---|---|---|
| `$D100-$D11F` | inventory, 32 slots | `$FF` = empty |
| `$D120` | gold | BCD, capped at 99 on pickup |
| `$D121-$D123` | Strength, Intelligence, Dexterity | BCD; shown as ST/IQ/DX on the status screen |
| `$D124` | defense | high nibble = eighths of damage removed (section 4.3) |
| `$D125` / `$D126` | B item / A item | |
| `$D127`/`$D128` | HP / max HP | binary; max capped at `$4F` (79) |
| `$D129`/`$D12A` | MP / max MP | binary; max capped at `$4F` |
| `$D132` | speed | section 3.1 |
| `$D133` | champion | 0-3 |
| `$D134` | armor | item id, `$FF` none |
| `$D135` | runes | bitmask (section 7.1) |

The HP and MP bars draw 8 points per tile (`UpdateHpDisplay` 0:$138B, `DrawMpBar` 0:$13E8; notes-b4).

ST/IQ/DX are written only at a new game and by `CollectRune`, and read by name only by
`LoadSaveOrClear` (3:$78AD, a save with HP 0 and Strength 0 counts as dead). The bonuses a rune
gives (max HP, max MP, speed) are applied directly, so the three attributes look like display values
**(inferred:** the status screen may read them through a pointer; no other reader was found**)**.

### 2.2 The four champions

`StartNewGame` (3:$75E5-$7633) loads each champion's numbers from immediates. The repo names only
champion 3, Shamino (the select default, notes-b5); the others are given by index.

| Champion | ST | IQ | DX | HP | MP | Speed | A item | B item | Armor |
|---|---|---|---|---|---|---|---|---|---|
| 0 | 15 | 18 | 15 | `$27` (39) | `$2F` (47) | `$40` | `$19` | `$34` | none |
| 1 | 12 | 15 | 18 | `$1F` (31) | `$27` (39) | `$80` | `$01` | none | none |
| 2 | 18 | 12 | 12 | `$2F` (47) | `$1F` (31) | `$01` | `$1A` | none | `$0B` (2/8) |
| 3 Shamino | 15 | 15 | 15 | `$27` (39) | `$27` (39) | `$40` | `$0F` | none | none |

The emulator dump of a new Shamino game (gold `$30`, ST/IQ/DX `$15`, HP/MP `$27`, speed `$40`, A item
`$0F`) matches row 3 **(probed, notes-b4 section 6)**. Champion 0 also gets item `$34` back on every
respawn if it has none and has a free slot (`InitPlayerOnRespawn`, 1:$50C6, after the key strip).
The champion also picks the player's sprite (`UpdatePlayerSpriteFrame`, 0:$1926).

### 2.3 Progression

There is no experience or level. The player grows only through runes (section 7.1), armor (section
4.3) and items. HP and MP refill fully on each rune, through items `$22`/`$23` and on respawn
(section 9). No routine that raises `wHp` or `wMp` over time was found: the writes are the rune,
the items of section 6, `RestoreHpMp` (0:$19E8) and the two-player sync **(inferred:** there is no
regeneration**)**.

---

## 3. Movement and terrain

### 3.1 Speed and steps

The camera follows the player, so moving is scrolling (`UpdatePlayerMovement` 0:$2039,
`.ScrollStep` 0:$20C1). Each frame scrolls one pixel; `wMoveSpeed` is added to an 8-bit
accumulator (`$C546`) and a carry adds a second pixel that frame (notes-b4 section 1). So a cell of
16 pixels takes about 16 / (1 + speed/256) frames **(inferred)**: speed `$40` is about 12.8 frames,
`$80` about 10.7, `$01` almost 16. A Dexterity rune adds `$33`, capped at `$FF` (0:$0AA0).

The player moves cell by cell; a held direction steps again only after the step ends
(`wJoyHoldMask` `$C525`, notes-b4 section 1).

- **Half speed.** When the cell under the player is `$0D`, or `$C538` is set (a slime next to the
  path, section 5.4), the movement routine runs only every other frame (0:$1E6F-$1E86).
- **Holding still while shooting.** While the B or A item's projectile still shows a sprite tile
  `$10-$17` or `$20-$27` (`IsProjectileActive`, 0:$36DB), the player does not move (0:$20A8)
  **(inferred:** these are the hand-held weapon sprites**)**.

### 3.2 What blocks

`CheckCellPassability` (0:$04EF) blocks the graphics in `ImpassableGraphics` (1:$685F: `05 03 10 11
20 21 09 1E 0E 1D 08 01 0B 14 38 39 3B 3C 3D 12 2C 2D 33 0C`) everywhere, and in non-surface areas
also `1C 3A 1F 2B 30 13 1A 1B 0F 2A` (notes-b2, cross-lane section). Creatures can be allowed one
extra graphic (`$C536`) or restricted to one (`$C50E`) (section 5.3). Water is `$0B`; item `$2E`
lets the player cross it (section 6.3).

### 3.3 Bumping into cells (`HandleSpecialCellStep`, 0:$2996)

| Cell graphic | What happens |
|---|---|
| `$03` / `$10` / `$11` | if item `$1D` / `$1E` / `$1F` is anywhere in the inventory or B/A slots, that item is removed and the cell becomes `$02` (sound `$1A`) **(inferred:** three kinds of locked door and key**)** |
| `$14` | becomes `$02` with sound `$1B`, no item needed |
| `$12`, `$05` | pushed one cell in the direction of the move, if the far cell's value is 0 and it is not off the map; sound `$12` (`.L_00_2A31`) |
| `$3F` | in the Abyss (`wAbyssFlag` `$C7D3`), loads the surface atlas (purpose open) |

Item `$33` also breaks an adjacent `$12` (section 6.3), and a dying creature with loot code `$9x`
leaves a `$05` (section 4.5).

### 3.4 Stepping onto cells

After each step the game runs, in order, `RemoveCreaturesUnderPlayer`, `HandleSpecialCell`, the
triggers, `PickUpFloorItem` and `HandleWaterCurrent` (`HandlePlayerCellEffects`, 0:$1F5F; also
0:$225B, which adds `HandleDamageCell`, `UpdateFishingBobber` and `UpdateSummon`).

| Cell | Effect | Source |
|---|---|---|
| `$20` / `$21` | toggles to the other (a gate) | `HandleSpecialCell.ToggleGate` (0:$3CB4) |
| `$31`, `$32`, `$34` | cleared to 0 | `HandleSpecialCell.ClearSpecialCell` (0:$3CA9) |
| `$24` (exact value) | 8 damage per step, through the usual invincibility | `HandleDamageCell` (0:$3F69) |
| `$36` | moved to the nearest other `$36` cell (fewest rows plus columns), unless it is occupied; sound `$21` | `HandleWaterCurrent` (0:$3C1E) |
| `$25`-`$28` | pushed two cells left, right, up or down if the destination is free and passable | `HandlePlayerCellEffects.ArrowFloorPush` (0:$1F79), notes-b2 |
| `$2E`, `$13` (doors) | taking a warp here saves the return point | `WarpToArea.SaveDoorReturn` (0:$2331) |
| `$3A`, `$18` | taking a warp here saves the dungeon return point and the score (section 9) | `WarpToArea.DungeonEntrance` (0:$22DB) |
| `$2B` in a surface area | the boat | `SailBoat` (1:$528B), screenshot in notes-b2 |
| a floor item | picked up (section 6.2) | `PickUpFloorItem` (0:$0B16) |
| a trigger key | its 5-byte records fire | `ApplyTriggers` (0:$15C3), FORMATS section 5 |

`$32` is the mushroom graphic and the commonest trigger key (FORMATS section 5), so stepping on a
mushroom fires its records and then removes it **(inferred)**. `$0B 0D 24 36` are the animated
graphics (FORMATS section 3), so `$24` is an animated damaging floor **(inferred)**.

### 3.5 Warps, edges and places

Warps, the set switches, the overworld layout and the dungeon lists are in FORMATS section 7.
Walking off a map edge returns you to the saved door (`UpdatePlayerMovement.LeaveByEdge`,
0:$21D9); with no door saved nothing happens. That is how shops are left. Creatures standing on the
arrival cell or the cell in front of it are killed on arrival (`RemoveCreaturesUnderPlayer`,
0:$372B). The first entry into each area adds to the score (section 10).

---

## 4. Combat

### 4.1 How damage is dealt

All attacks on creatures are projectile records (`$D300`, 32 records of 8 bytes; ENGINE.md
"Player, creatures, combat, items"). Pressing (and holding) A or B uses that slot's item
(`MainLoop` 0:$1DF0, `HandleBButton` 0:$1E61). `UseEquippedItem` (0:$2D37) refuses while the slot's
earlier projectile is still alive or its cooldown runs, then sets a cooldown of `$20` frames
(`$D138`/`$D139`, counted down in `UpdateFrameCounters` 0:$083D) and either runs a special item
(section 6.3) or calls `FireProjectile` (0:$2DD8) with the item id as the projectile type.

`FireProjectile` knows types `$01 $02 $05 $06 $07 $0F $11 $13 $17 $19 $1A $1B $78 $79 $7A $7B $F0
$F1 $F2` and gives each a speed pattern, flags and sprite (0:$2DE5-$2ED8). Four of them (`$07`,
`$13`, `$79`, `$7A`) set the MP-cost flag: the player can fire them only with MP above 0 and each
shot takes 1 MP (the test at 0:$2EED; the subtraction follows `.L_00_2FAA`) **(inferred:** the flag value is 1**)**. Items `$06` and `$17` are
used up when thrown: the first copy in the inventory, or else the slot itself, is cleared
(0:$2D83). Type `$7B` is a burst around the player (`SpawnBurst`, 0:$0802).

### 4.2 Hits on creatures (`ResolveCombatHits`, 0:$30CC)

Each frame every projectile is matched against every creature's cell (or the cell it is moving
into) within a small window. On a hit:

1. A creature's own shot does not hit itself: a projectile that is not player-owned skips the
   creature whose slot matches its owner nibble (just before `.L_00_32B1`) **(inferred)**.
2. **Immunity.** `CheckProjectileImmunity` (0:$36FC) looks the projectile type up in
   `ProjectileImmunityTable` (1:$6826; 3-byte entries type, mask 1, mask 2, from offset 2). If the
   type is not listed, or the creature's slot byte 12 shares a bit with mask 1 or byte 13 with mask
   2, the hit does no damage. Either way the projectile is spent (flag bit 1 set).
3. **Damage** = (low 3 bits of projectile byte 7 + 1) x 8, so 8 to 64, subtracted from slot byte 8
   (the creature's HP, template byte 3). At 0 or below the creature dies (`KillCreature`, 0:$0922),
   the player scores if the projectile was player-owned (`AwardKillScore`, 0:$3E6B) and loot may
   drop (section 4.5).
4. Otherwise the creature flashes; hitting a snake or dragon head (AI type `$0F`) also flashes its
   body parts (0:$33B9).

### 4.3 Hits on the player and defense

The player takes damage three ways, all through `DamagePlayer` (0:$05C0) in one player:

- a creature's melee hit: `CreatureMeleeAttack` (2:$5FD2) passes the creature's slot byte 10 as the
  damage (persons, byte 10 bit 7, never attack) **(inferred:** A survives `FarCallBank1`, which
  saves AF**)**;
- a projectile that is not player-owned: (byte 7 low bits + 1) x 8 (`ResolveCombatHits.L_00_33DF`);
- the `$24` floor: 8.

`DamagePlayer` does nothing while the invincibility timer (`$C7D4`) runs, then sets it to `$24`
(36 frames, counted down each frame at 0:$1EF6), reduces the damage, subtracts it from HP, flashes
the player's palette and plays sound `$0C`. HP 0 or below (borrow) is death (section 9).

`ReduceDamageByDefense` (0:$3615): with n = high nibble of `wDefense`, the damage C loses
(C >> 3) x n, at least 1, and the result is at least 1 **(probed:** C `$40`, defense `$30` gives
`$28`, notes-b4 section 6**)**. Defense comes from the equipped armor (`ArmorDefenseValue`,
0:$35F6):

| Armor item | Defense | Damage removed |
|---|---|---|
| `$0B` | `$20` | 2/8 |
| `$00` | `$30` | 3/8 |
| `$0A` | `$40` | 4/8 |
| `$20` | `$50` | 5/8 |
| none (`$FF`) | 0 | nothing |

Picking up armor equips it only if it is better than what you wear; the old armor is simply
replaced (`PickUpFloorItem`, 0:$0B61-$0B83). Defense is recomputed after every pickup
(`ClearFloorItemCell`, after `.L_00_0CE0`) and at boot (`BootGame`, 0:$1AE6).

### 4.4 Creature hit points

A creature's HP is its template byte 3 (FORMATS section 4, notes-b4 section 2); a bat had 8 and a
skeleton `$18` in the dump **(probed, notes-b4)**. So the bat dies to any hit and the skeleton to
three of the weakest (8 points) **(inferred)**.

### 4.5 Loot (`ResolveCombatHits`, 0:$330B-$336E)

`KillCreature` copies the dead creature's slot byte 12 (template byte 7) into a loot code L:

| L | Result |
|---|---|
| `$9x` | the creature's cell becomes graphic `$05` |
| `$Ax` | a burst at its cell |
| bits 7-6 = `10` (other) | nothing |
| bits 7-6 = `00` | always drops |
| bits 7-6 = `01` | drops if `Random & 4` = 0 (1 in 2) |
| bits 7-6 = `11` | drops if `Random & $0C` = 0 (1 in 4) |

The drop is chosen by bits 5-4: `00` item `$09` (1 gold), `01` item `$15` (5 gold), `10` item `$10`
(+8 HP), `11` item `$14` (+8 MP); it is placed with `PlaceFloorItem` (0:$1445), which needs a
plain floor cell (`$00` or `$0A`) and a free floor slot. Byte 12 is also immunity mask 1 (section
4.2), so a creature's loot and its immunities share bits **(inferred)**.

---

## 5. Creatures

### 5.1 Where they come from

An area's objects of type `$00-$47` are creatures, each a 9-byte template (FORMATS section 4);
template byte 0 is how many to spawn, and cell `$FF` means a random free cell (`SpawnCreatures`,
0:$2821; `CheckCellForSpawn`, 0:$055C). Triggers can place more (FORMATS section 5,
`PlaceObject` 0:$0D09). There are 16 slots (`$D000`), slot 0 being the partner in two players.

### 5.2 How often they act

`UpdateCreatureAi` (2:$580B) adds slot byte 7 (the rate, template byte 2) to byte 6 each frame and
runs the creature's handler only on a carry, so a rate of `$FF` acts almost every frame and `$20`
one frame in 8 (notes-b7 section 1). Handlers are picked by AI type (slot byte 9, template byte 4)
from the word table at 2:$65BB; persons mostly have type `$FF` and never act.

While the freeze timer `$C7D2` (named `wBombTimer`) is non-zero, every creature that is not already
moving is skipped, except AI type `$10` (`CreatureAiLoop`, 2:$580E) (section 6.3).

### 5.3 What they do

The full type table, with the creature each type serves, is in notes-b7 section 2. In short:

| Behaviour | AI types | Notes |
|---|---|---|
| random walk, melee when adjacent | `$00` bat | 1 in 16 melee; passes water |
| chase, melee | `$04`, `$09`, `$16`, `$19` | melee 1 in 8 or 1 in 16; `$09` bites then flees about 10 ticks |
| shoot | `$01`, `$07`, `$0B`-`$0F`, `$12`, `$13`, `$15`, `$17` | most only when lined up (`CheckTargetInLine`, 2:$607A: same row or column, under 5 cells); `$12` and `$17` at any range |
| dodge shots, flee at low HP | `$05`, `$1C` | flee when HP < 8 |
| blink to a random cell | `$02` | 1 in 4 |
| steal | `$03` | section 5.4 |
| split when hurt | `$06` slime | section 5.4 |
| spin webs | `$08` spider | leaves graphic `$1D` |
| disguised chest | `$0A` mimic | reveals when you are adjacent |
| die with the head | `$10` snake and dragon bodies | section 5.4 |
| roll on a track | `$14` boulder | only on graphic `$40`; hurts on contact |
| water-bound | `$15`, `$16`, `$1D` | |
| burst and vanish | `$1B` | unless 20 or more projectiles are alive |

Shooters fire their slot byte 10 as the projectile type (`CreatureFireProjectile`, 2:$6489,
**probed, notes-b7**), so byte 10 is a projectile type for shooters and the melee damage for the
others **(inferred)**. Water and track creatures use the passability overrides `$C536`/`$C50E`
(notes-b7 section 4.5). Only types with bit 7 set fire floor triggers when they move
(`$C54D`, notes-b7 section 1).

**Targets.** `PickCreatureTarget` (2:$60A0) aims at the player (in two players the nearer player),
at a random cell while item `$31` is active (section 6.3), and at the cell in `wForcedTargetCell`
(`$C55D`) when one is set (`StepTowardTarget`, 2:$6239). That cell is set by dropping item `$2F`
(it becomes item `$35` on the floor) or placing a `$35` (`PlaceFloorItem`, before `.L_00_1469`; `MainLoop`,
before `.L_00_1E1E`) **(inferred:** a lure**)**.

### 5.4 Special cases

- **Slime (AI `$06`).** When damaged it copies itself into an adjacent free cell; the copy cannot
  split again **(probed, notes-b7)**. When the player moves into a cell next to (or onto) a slime,
  `IsCreatureAtCell` (0:$2AFD) sets `$C538` and keeps scanning, so the slime does not block, and
  that flag halves the player's speed (section 3.1) and lets the slime attack **(inferred)**.
- **Thief (AI `$03`, `AiThief` 2:$5985).** When adjacent it takes the first item `$22` in the
  inventory, or else up to 4 gold, then flees while its byte 14 counts up from 1 **(probed** for
  gold: `$30` to `$26`, notes-b7**)**. The counter is a byte, so the thief steals again after it
  wraps **(inferred)**.
- **Heads and bodies (`AiPackFollower`, 2:$5EDA).** A body segment kills itself when no creature of
  AI type `$0F` remains **(probed, notes-b7)**.
- **Persons.** A creature with slot byte 10 bit 7 set is a person: bumping into it shows its talk
  record (`TalkToAdjacentPerson`, 0:$1227; section 8). Persons never attack.

---

## 6. Items, inventory and magic

### 6.1 The inventory

32 slots plus the B and A slots and the armor slot. Items in the B and A slots are used with the
buttons (section 4.1); others are used from the status screen (Start, `ShowStatusScreen` 0:$0F3A).

On the status screen (`StatusUseOrDropItem`, 0:$1124):

- **Select** drops the item under the cursor onto the player's cell, if that cell is plain floor
  (`$00` or `$0A`) and a floor slot is free. Item `$36` cannot be dropped; item `$2F` lands as `$35`.
- **B or A** on item `$36` returns to the castle; on `$2F` drops it as above; on `$22` refills HP;
  on `$23` refills MP (each then removed); on anything else swaps it with that button's slot.

### 6.2 Picking things up (`PickUpFloorItem`, 0:$0B16)

Floor items sit in `wFloorItems` and are taken by stepping on them. In order:

1. Items `$24-$2B` are runes (section 7.1).
2. Bit 7 set means a shop item (one player only): the price is `ShopBuyPrices[item & $7F]`
   (1:$5571, BCD). With less gold nothing happens; otherwise it is paid now and refunded in step 6.
3. Armor: kept only if better (section 4.3).
4. Items `$1D $1E $1F $2E` are refused if you already hold one (`$2E` also while its effect lasts).
5. Effects: `$35` cannot be picked up; `$09` +1 gold and `$15` +5 gold (capped at 99); `$10` +8 HP
   and `$14` +8 MP (capped at the maximum); `$22 $23 $2F` go to the inventory.
6. Anything else goes to the A slot if empty, else the B slot, else the first free inventory slot.
   With no room the item stays and a shop price is refunded (0:$0BF4).

Each kept item adds `ItemSfxTable[item]` (1:$7EB1) to the score and plays sound `$0E` (`$0F` for a
purchase); gold adds its own amount and `$10`/`$14` add 1 (0:$0C3D-$0C73).

### 6.3 Items with their own effect

`UseEquippedItem` (0:$2D37) runs these instead of firing:

| Item | Name in labels | What the code does | MP | Used up |
|---|---|---|---|---|
| `$2D` | `UseFishingRod` (0:$3CBA) | turns the water cell in front (`$0B`) into `$15`; it turns back to water once the player is no longer on a `$15` cell (`UpdateFishingBobber`, 0:$3E29) **(inferred:** a stepping cell on water**)** | 8 | no |
| `$2E` | `UseWaterWalkItem` (0:$3CF2) | sets `$C53D` = `$17`; cleared on the next area entry (`EnterArea`, 0:$2454) and lets the player cross water (notes-b4: likely) | 8 | yes |
| `$31` | `UseSummonItem` (0:$3D1F) | swaps the player's sprite for creature frame `$22` (`CreatureGfx + $880`); creatures then aim at random cells. Lasts as many counts as the MP you had (`UpdateSummon`, 0:$3D4C, called from the step code near `.L_00_2263`, so per step **(inferred)**); using any item ends it **(inferred:** a disguise**)** | 32 | no |
| `$32` | `UseHealingPotion` (0:$3D71) | +8 HP, capped | 8 | no |
| `$33` | `UsePickaxe` (0:$3D96) | breaks the `$12` cell in front (`SpawnCellEffect`) | 0 | yes |
| `$34` | `UseBombItem` (0:$3DFD) | sets the creature freeze `$C7D2` = 2 (section 5.2) | 8 | yes |
| `$37` | `UseBombItem` | the same | 24 | no |
| `$36` | (status screen) `UseReturnItem` (0:$3F06) | full HP/MP, strips the key items (section 9.3), warps to area `$00` cell `$77` with the door return at `$02`/`$86` (`ReturnToCastle`, 0:$3F31) | 0 | no |

The freeze counts down in the main loop: each time a frame counter at `$C7D1` reaches 0, `$C7D2`
loses 1 (in `RunPerFrameUpdates`, before `.L_00_1EE2`). Its length in frames depends on where `$C7D1` starts and is open.

The labels call `$34`/`$37` bombs, but the code only freezes creatures. `UpdateBombs` (0:$3D0A) is
a separate rule: every frame each cell of graphic `$3C` (listed by `FindBombableCells`, 1:$5187)
bursts if `Random` returns `$A4`, about 1 in 256 per cell per frame **(inferred)**.

### 6.4 Magic points

MP pays for the items above and for the MP-flagged projectile types (section 4.1). `SpendMp`
(1:$51B1) fails only when MP is already 0; otherwise it subtracts the cost and floors MP at 0. A
32-MP disguise or a 24-MP freeze therefore works with 1 MP left. Failure plays sound `$04`. MP is
refilled by a rune, item `$23`, a floor `$14` (+8) and respawn (section 2.3).

### 6.5 Shops

A shop is an area whose items carry bit 7 and whose price tags (object types `$68-$74`) are drawn
from `ShopPrices` (1:$55A1) (FORMATS section 4, `SpawnPriceTag` 0:$0DB4). The price charged comes
from the separate `ShopBuyPrices` (1:$5571). In Utomo's armoury both read 25/50/60/20/35
**(probed, notes-b4)**. Shops are left by walking off the edge (section 3.5). In two players no price
is charged (0:$0B3D) **(inferred:** shops may not occur there**)**.

---

## 7. Runes, Lord British and the dungeons

### 7.1 Collecting a rune (`CollectRune`, 0:$0A14)

`PickUpFloorItem` sends items `$24-$2B` here (through `LinkSlaveRequestDialog`, 0:$0A02, which falls
into `CollectRune` in one player). The rune's bit is `$80 >> (item - $24)`, so `$24` is bit 7 and
`$2B` bit 0. A rune already held only sets its bit again. A new rune shows the shrine
(`ShowShrineTrampoline`, 0:$3F9C) and the "You have reclaimed the rune of..." text (1:$7EF1), then
applies three tests on its bit:

| Mask | Bonus | Message (1:$7F63) |
|---|---|---|
| `$2E` (items `$26 $28 $29 $2A`) | Strength +3, max HP +8 (cap `$4F`) | "You have gained Strength!" |
| `$96` (items `$24 $27 $29 $2A`) | Intelligence +3, max MP +8 (cap `$4F`) | "...Intelligence!" |
| `$5A` (items `$25 $27 $28 $2A`) | Dexterity +3, speed +`$33` (cap `$FF`) | "...Dexterity!" |

So `$24`, `$25`, `$26` give one bonus each, `$27`, `$28`, `$29` two, `$2A` all three and `$2B` none.
A capped maximum skips both that bonus and its attribute. Then HP and MP refill and the score gains
1000 (`AddScoreBcd` with `$1000`). **(outside knowledge:** this matches the Ultima virtues built from
Truth, Love and Courage, with Humility built from none**)**.

Runes already taken are not placed again in list-B areas (`IsRuneCollected`, 0:$3F79).

### 7.2 Lord British and progress

Lord British's talk record holds one message per stage (FORMATS section 6). `ShowTalkRecord`
(0:$126E) computes the stage from `wRuneFlags` against the 8-mask table `D_01_7E1B` (0:$12D5-$12F2),
so the stage depends on which runes are held, in the table's order **(inferred:** the quest has a
set order**)**. The first stage reads "Seek thou the Rune of Compassion in the Cavern of Hatred". The
table's bytes are not in the repo.

### 7.3 Dungeons

The eight dungeons, their areas and the two area sets are in FORMATS section 7. Taking a warp from a
dungeon-entrance cell (`$3A` or `$18`) records the area, cell and set (`$D12B`, `$D12C`, `$D13F`),
copies the score to `$D18C` and shows the dungeon's title card if the entrance is in
`DungeonEntrances` (1:$6888) (`WarpToArea.DungeonEntrance`, 0:$22DB). That record is where Medium
and Hard respawn (section 9).

---

## 8. People, talk, triggers and puzzles

- **Talk.** Moving into a person records its slot (`IsCreatureAtCell`, 0:$2AFD); the main loop then
  shows the record named by its slot byte 10 (`TalkToAdjacentPerson`, 0:$1227). Which string is
  shown depends on the cell the person stands on (FORMATS section 6). On death the game shows talk
  record `$00` (Lord British) (`PlayerDeath`, 0:$3460).
- **Triggers.** A cell value can be a key for up to 15 five-byte records that replace cell values or
  place objects; stepping onto it fires them all (FORMATS section 5). Combined with gates
  (`$20`/`$21`), pushable blocks (`$12`/`$05`), locked cells and the `$36` teleports, these are the
  puzzles **(inferred)**.
- **Changes persist briefly.** Returning to the area you just left restores its cells from
  `$CA00` (FORMATS section 1), so opened doors and moved blocks stay until you go elsewhere.

---

## 9. Death, respawn and saving

### 9.1 Saving

`SaveGameIfOnePlayer` (0:$2425) writes `$D100-$D1FD` to the cartridge RAM on warps and from the main
loop (ENGINE.md "Screens, save data, high scores"; notes-b5). There is no save menu.

### 9.2 Death in one player (`PlayerDeath`, 0:$342B)

Sound `$25`, music `$27`, the death screen (`ShowDeathTrampoline`, 0:$17D8), Lord British's talk
record `$00`, then:

1. The score is set back to the copy made at the last dungeon entrance (`$D18C` to `$D180`).
2. **Hard** (`wDifficulty` = 2): gold becomes 0 and every `$22` and `$23` in the inventory is removed.
3. Where you go back:

| Case | Respawn | HP/MP |
|---|---|---|
| in the Abyss (`wAbyssFlag`) | area `$00` cell `$33` in set 0, door return `$02`/`$86` (`ResetToOverworld`) | full |
| Easy (0) | the save is reloaded (`LoadSaveOrClear`) and you appear in the saved area at the saved scroll position | as saved |
| Medium (1), Hard (2) | the last dungeon entrance (`$D12B`/`$D12C`/`$D13F`) | full |

4. `InitPlayerOnRespawn` (1:$50C6) then strips the key items (section 9.3) and gives champion 0 its
   item `$34`, and pending sprite flashes are cut short.

The Easy reload restores the whole saved record, so on Easy you also get back anything lost since
the last save **(inferred)**.

### 9.3 The key strip

`InitPlayerOnRespawn` clears every item for which `IsKeyDoorItem` (1:$513B) answers yes: `$1D $1E
$1F $2E $33`, in the inventory and in the B/A slots. It runs on every respawn and when item `$36`
is used (`ResetPlayerForRespawn`, 1:$50C3). The routine's comment says "strip inventory to key
items"; the code removes the key items and keeps the rest (open question 6).

### 9.4 Death in two players

The fallen player sees Lord British's record, respawns with full HP/MP and the key strip
(`ResetPlayerForRespawn`), and `wDeathCount` (`$C7DC`) goes up; at 2 the game ends and the record is
sent to the partner (`PlayerDeath`, 0:$342B-$3460). The partner sees "Please wait for the ... who has
fallen!" (notes-b2).

---

## 10. Score and high scores

The score is 3 BCD bytes at `$D180-$D182` (most significant first), capped at 999999
(`AddScoreBcd`, 0:$3E46: on overflow all three bytes become `$99`). The partner's is at `$D186-$D188`.

| Event | Points (stored) | Source |
|---|---|---|
| first entry into an area | 100 (both players in two-player) | `MarkAreaEntered` (0:$3EB6) |
| a rune | 1000 | `CollectRune` |
| a kill by a player-owned projectile | `CreatureScoreTable` entry (1:$7E9B), chosen by the creature's loaded sprite set | `AwardKillScore` (0:$3E6B) |
| gold on the floor | its amount (1 or 5) | `PickUpFloorItem` |
| `$10`/`$14` on the floor | 1 | `PickUpFloorItem` |
| any other kept item | `ItemSfxTable[item]` (1:$7EB1) | `PickUpFloorItem` |

High scores are two tables of 8 entries (3-byte score and 3 initials) for one and two players,
bubble-sorted (`SortHighScores`, 3:$7801; notes-b5). `PrintScoreAndInitials` (3:$78E4) prints the
score with `PrintBcd4` (0:$06BD) and then a literal `0`. `PrintBcd4` calls `PrintBcd2` twice and
falls into it a third time, so it prints all six digits; the shown score is the stored one times 10
**(inferred)**.

---

## 11. Random numbers

`Random` (0:$030F) steps a 32-bit LFSR at `$FF92-$FF95` and returns the low byte from before the
step (ENGINE.md "The random number generator"). It is called 40 times: 25 in bank 2 (creature AI,
targeting, creature shots), 7 in bank 0 (`EnterArea` x2, `CheckCellForSpawn`, `PlaceObject`,
`FireProjectile`, `ResolveCombatHits`, `UpdateBombs`) and 8 in bank 7 (title and death screens).
It is also stepped during boot. The uses that matter for play: random free cells for objects,
creature choices (masks `$03`, `$3C`, ...), loot chance, the `$3C` bursts and the spread of types
`$F0`/`$F2` (`Random & $30` + `$10`, 0:$2E2D).

---

## 12. Two players

Two linked Game Boys play a separate set of 82 areas (bank 6, FORMATS section 1) with each other's
record swapped in as the partner; the protocol is in ENGINE.md and notes-b6. Rule differences found
in this reading: no difficulty choice (3:$776D), start area `$03`, no shop charges, no sound toggle,
the death count (section 9.4), the partner's rune byte for the end (section 1.3), and item `$36`
sent to the partner (`UseReturnItem`, 0:$3F15).

---

## 13. Bugs and quirks

Engine-level quirks are in [FINDINGS.md](FINDINGS.md). These are the rule-level ones found here:

1. **The Select sound toggle is unreachable.** `MainLoop` tests Select with `bit 2, a` and then
   jumps unconditionally (`jr HandleBButton`, at `.L_00_1E3B`); the code after it, the unnamed fragment
   `L_00_1E3F`, would toggle `wSfxMute` with Select in one player but nothing jumps to it
   **(inferred:** a `jr z` became `jr`**)**.
2. **Spells work at 1 MP** (section 6.4).
3. **A price of `$99` is payable**, but only with exactly 99 gold, since gold is capped at 99
   (notes-b4 calls `$99` "not for sale") **(inferred)**.
4. **Champion 2's speed is `$01`**, so it moves almost exactly one pixel a frame, about 20% slower
   than the default champion (section 2.2) **(inferred)**.
5. **Loot and immunity share a byte** (section 4.5).
6. **Score lost on death** is everything earned since the last dungeon entrance, including runes'
   1000 points (section 9.2) **(inferred)**.

---

## 14. Open questions

Where the repo's docs or labels disagree with the code, or with each other:

1. **Items `$22`/`$23`.** notes-b4 and notes-b7 call `$22`/`$23` "rune items" (the Hard death strip
   and the thief). The status screen code refills HP for `$22` and MP for `$23` and removes them
   (`StatusUseOrDropItem`, 0:$11BB-$11EB); the runes are `$24-$2B`. This file follows the code.
2. **`CollectRune`'s range.** Its comment says "A=rune graphic $23-$2a"; its caller passes `$24-$2B`
   and `sub $23` then rotates at least once (0:$0A14), which only works for `$24-$2B`.
3. **`ItemSfxTable` (1:$7EB1)** is read only in `PickUpFloorItem` (after `.L_00_0C62`), where its byte is added to the score; the
   sound played there comes from register B (`$0E`/`$0F`). The label looks wrong.
4. **`CheckProjectileImmunity`'s comment** says "A=$FF if ... immune"; its only caller damages the
   creature when it returns `$FF` (`jr nz, .L_00_32BB` in `ResolveCombatHits`). The comment is inverted, or the name is.
5. **Item names in labels.** `UseBombItem`/`wBombTimer` freeze creatures; `UpdateBombs`/`wBombCells`/
   `FindBombableCells` are the unrelated `$3C` bursts; `UseHealingPotion` is not used up;
   `UseSummonItem` changes the player's sprite and confuses targeting; `UseFishingRod` makes a
   temporary `$15` cell. notes-b2 already says the `$3C` and `$C53C` meanings are open.
6. **`ResetPlayerForRespawn`'s comment** ("strip inventory to key items") versus the code, which
   removes `$1D $1E $1F $2E $33` (section 9.3).
7. **`ReturnToCastle`'s comment** says "warp to area 02 cell $77"; the code stores 2 only in the door
   return and calls `WarpToArea` with A = 0 after `xor a` (`ReturnToCastle`, 0:$3F31), so the warp goes to area `$00`.
8. **The score's width.** notes-b5 says the score is "4 BCD digits shown with a trailing zero";
   `AddScoreBcd` keeps 3 bytes and `PrintBcd4` prints 6 digits (section 10). Also
   `src/constants.inc` names `$D182` `wAreasEntered` (from notes-b2), but `AddScoreBcd` uses it as
   the score's low byte; notes-b4 calls the score `wScore` at `$D182`, while the bytes run
   `$D180-$D182`.
9. **Projectile flag byte.** notes-b4 puts the flags in record byte 4; `ResolveCombatHits` reads
   bytes 3/4 as the two speeds and byte 5 as the flags (bit 2 player-owned, bit 4 homing), and byte 7
   as owner (high nibble) plus damage (low 3 bits). The full layout is still open (notes-b4 section 9).
10. **0:$3F06** is `StartNewGame` in notes-b4 section 1 but `UseReturnItem` in `labels.csv`; the code
    there handles item `$36`. ENGINE.md's `StartNewGame` (3:$7555) is the new-game routine.
11. **What `$D18C-$D191` is.** Only the dungeon entrance writes it and only death reads it; it is
    inside the saved range (notes-b5 lists `$D180-$D18B` as the two score entries).
12. **Units and starts of the timers**: the freeze (`$C7D1`), the water walk (`$C53D` = `$17`, never
    counted down in the code read here), the item cooldown (`$20` frames), and whether the water
    walk really lets the player cross water: the passability branch at
    `HandleSpecialCellStep.L_00_2AE8` (0:$2AE8) reads `$C53D`, but its flag convention was not settled.
13. **What the `FireProjectile` parameters mean** for each type (speed pattern, sprite, range), and
    which item is which weapon. The starting A items are `$19`, `$01`, `$1A`, `$0F`.
14. **The rune order and the stage rule** (section 7.2): table `D_01_7E1B` is not in the repo.
15. **The shop tables.** Whether `ShopPrices` and `ShopBuyPrices` ever differ (ENGINE.md says "two
    tables"; the one probe found them equal).
16. **Cell `$3F` in the Abyss** and cell `$0D` (half speed) have no confirmed meaning.
