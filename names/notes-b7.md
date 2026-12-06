# Lane B7 — bank-2 creature-AI behaviour handlers

Scope: the 45 unnamed bank-2 routines listed in the brief (per-type AI handlers dispatched by
`2:$65bb`, motion helpers, the shared returns, and the sound-side leftover `2:$4571`).
**All 45 named** (`names/proposed-b7.csv`); 6 behaviours probed in the emulator, the rest read in
code and marked `unverified` in the CSV comments. Method: decoded both template tables
(`build/b7/templates-decoded.txt`, decoder `build/b7/decode_templates.py`), identified sprites from
`assets/gfx/CreatureGfx.png` / `PeopleGfx.png`, read every handler, probed with
`probe.py --area 0:18 --force`.

## 1. How the AI loop ticks (for ENGINE.md) — corrects B4's slot byte 6/7

`UpdateCreatureAi` (2:$580b) / `CreatureAiLoop` iterate the 16 slots at `$d000`. Per slot, with
HL=slot+9:
- byte9 = AI type; `$ff` = free → skip. Bit7 (`type & $80`) is stored to `$c54d` and later gates
  `ApplyTriggers` in `ApplyCreatureVelocity` (only bit7-set types fire cell triggers when moving).
- **AI rate gate:** `byte6 += byte7`; the handler runs only when the add **carries**. So
  **byte7 = AI tick rate** (template byte2) and **byte6 = the accumulator**. B4 called byte6 a
  "spawn-HP snapshot" and byte7 "flags"; in the AI loop byte7 is the per-frame increment and byte6
  the running total. High byte7 (e.g. bat `$ff`) → acts almost every frame; low (`$20`) → slower.
  `CreatureMotionLoop` (2:$6565) uses the **same** byte6/byte7 gate, so behaviour and motion share
  one accumulator.
- Bomb freeze: while `wBombTimer` ($c7d2) ≠ 0, types other than `$10` are skipped unless their
  velocity bytes 4/5 are nonzero (already moving).
- Dispatch: index = `type & $7f` into the word table at `$65bb`; handler entered with **A = slot
  offset + 6** (HL is rebuilt by `CheckCreatureActive`). Handlers that move end in
  `MoveCreatureAndSync`; `CheckCreatureActive` (2:$62ae) returns Z when velocity bytes 4/5 are both
  0 (creature idle → run behaviour), NZ when mid-move (just keep integrating velocity).

Slot bytes 4/5 are **signed sub-cell velocity** (`$10`=+16px/down-right, `$f0`=−16px/up-left);
`TryMoveCreature` (2:$63c5) sets them, `ApplyCreatureVelocity` (2:$62fd) decrements toward 0 and
updates the cell (bytes 0/1) + OAM on arrival. This settles B4's "magnitude open" question.

## 2. AI type → handler → behaviour (for ENGINE.md)

Dispatch table `$65bb` (index = AI type = template byte4). Creature sprites from the template tables
(list A 1:$55af, list B 1:$580a); `P` = person (byte5 bit7). Probed = exercised in emulator.

| AI | handler | name | creature(s) / sprite | behaviour |
|----|---------|------|----------------------|-----------|
| 00 | 5856 | AiBat | bat $0a | random walk; 1/16 melee when adjacent; passes water ($c536=$0b). **probed** |
| 01 | 590c | AiBouncerShooter | imp $0e, boulder $20, horse $a2, vamp-person $e4 | patrol direction byte14, turn when boxed in ($65b7 table), aligned shot mode0 |
| 02 | 58a3 | AiTeleporter | wisp $08 | 1/4 blink to random passable cell (sfx $13); else aligned shot + walk |
| 03 | 5985 | AiThief | imp $0e | steal rune item $22 else ≤4 gold when adjacent, then flee. **probed** |
| 04 | 59f4 | AiChaser | ghost $04 | chase; 1/8 melee when adjacent |
| 05 | 5a52 | AiSkirmisher | vampire $e4, horse $a2 | dodge projectiles, flee at HP<8, shoot when target in line |
| 06 | 5afc | AiSlime | slime $0c | **split a copy when damaged**; melee when $c538; walk/chase. **probed** |
| 07 | 5b98 | AiSentryShooter | imp/gargoyle $02 etc | stationary; aligned shot mode0; 32-frame cooldown when adjacent |
| 08 | 5bc5 | AiSpider | spider $16 | spin web (graphic $1d) on cell; 1/16 melee; chase. **probed** |
| 09 | 5c21 | AiRat | rat $15, centipede $33, persons | chase; bite when adjacent then flee ~10 ticks |
| 0a | 5cab | AiMimic | chest $18 | disguised until adjacent → reveal (icon $21) → AiMimicAttack |
| 0b | 5d1a | AiSkeletonShooter | skeleton $9a | patrol + shoot, axis bias 0 (→ AiPatrolShooter) |
| 0c | 5d15 | AiSkeletonShooterAlt | skeleton $9a | patrol + shoot, axis bias 2 (→ AiPatrolShooter) |
| 0d | 5d6c | AiChaseShooter | skeleton $9a, ape $34, orc $2d | chase; aligned shot 1/16 when adjacent |
| 0e | 5e9b | AiChaseShooterFar | orc $a2 | chase; shot 1/16 when player within 2 cells |
| 0f | 5ec4 | AiGuardShooter | hound $00, dragon-head $06 | stationary aligned shot (== AiSentryShooter); **leader** of type $10 |
| 10 | 5eda | AiPackFollower | snake $10/$12, dragon tail $3c/$3e | **kill self when no type-$0f leader**. **probed** |
| 11 | 5a25 | AiWanderChaser | (no template) | 1/8 unaimed shot else chase/walk; **likely unused** |
| 12 | 5bae | AiSentryShooterFar | imp $02 | stationary shot mode1 (any range) |
| 13 | 5da8 | AiCobra | cobra $29 | chase; aligned shot 1/16 when adjacent |
| 14 | 5f00 | AiBoulder | boulder $20 | roll only on graphic-$40 cells; melee on player contact ($c7d6) |
| 15 | 5d93 | AiWaterCobra | cobra $29 | water-bound wrapper around AiCobra |
| 16 | 5e11 | AiSquid | squid $2a | water-bound; chase; melee 1/8 when adjacent |
| 17 | 5884 | AiWanderShooter | bat $0a, hostile persons | random walk; shot mode1 (skip 1/16 when adjacent) |
| 18 | 5dd9 | *(not in scope)* | worm variant | shared body $5ddb, wander mask $10 |
| 19 | 5dd1 | AiWorm | worm $2d, persons | wander(mask $18)/chase 1/4; melee 1/16 when adjacent |
| 1a | 5dd5 | *(not in scope)* | variant | shared body $5ddb, mask $00 (always chase); no template |
| 1b | 5c75 | AiBomb | bomb/blob $30 (byte10=$7b) | fire burst + KillCreatureSlot unless ≥20 projectiles active |
| 1c | 5aa3 | AiSkirmisherAlt | vampire $e4 | skirmisher variant (in-line shot, dodge, flee at HP<8) |
| 1d | 5e46 | AiWaterLurker | fiend $2f | water-bound; HP≠127 → byte7=$ff + shoot/chase, else walk |
| 1e–27 | 6598/65a7/6597 | CreatureMoveStep/Once *(B3 named)* | motion-only types | just integrate velocity |
| 7f | — | *(no handler)* | stationary persons/objects (byte9=$ff) | never AI-ticked |

The motion table `$65f7` is the **tail of the same word table** (AI types $1e+); the motion loop
indexes it by `type & $7f`, so every creature also gets a motion handler (mostly CreatureMoveOnce).

## 3. Shared helpers (all named)

- `CheckPlayerAdjacent` $6127 / `CheckPlayerWithinTwo` $61ad: Z if player (or 2P partner slot0)
  same-cell / orthogonally adjacent (within 1 / within 2). Set `wDamageCellFlag` $c51f=1 when the
  partner is the target. `$618e` (`.checkAligned`) is the shared row/col alignment test.
- `PickCreatureTarget` $60a0: b/c = target col/row. Summon active (`wSummonTimer` $c55e) → random
  cell; else player cell `hPlayerCell` **$ff91**. 2P → nearer of player/partner, $c51f for partner.
- `StepTowardTarget` $6239: one cell toward target; e bit1 = flee (reverse), bit0 = axis preference;
  `wForcedTargetCell` $c55d overrides the target; tries the other axis if blocked.
- `CreatureFireProjectile` $6489: A = mode; fires **slot byte10** as the projectile type via
  `FireProjectile` 0:$2dd8, temporarily setting `hPlayerCell`/`wActivePlayer` to the creature so the
  shot aims from it. Persons (byte10 bit7) skip. Mode 0 fires only when aligned. **probed** ($d300
  record, type $0f). `CreatureMeleeAttack` $5fd2: direct `DamagePlayer`, persons skip.
- `CheckBoxedIn` $5f7a: Z if any orthogonal neighbour blocked/occupied or at map edge (used by
  bouncers/boulder to turn). `IsCellBlockedOrOccupied` $5fbf: Z if impassable or player/$ff97 cell.
- `CheckTargetInLine` $607a: Z if target same row/col and <5 cells (line of fire).
- `CreatureDodgeProjectile` $5ffe: step aside from a near player-owned projectile; A=$ff if dodged.
- `UpdateCreatureOamFacing` $641f: OAM tile from graphic byte2 (+8 side frame) + flip from velocity.
- Shared returns: `$5d14` `AiSkipTick` (bare ret, no-action exit); `$5d1c` `AiPatrolShooter` (shoot +
  patrol body); `$5d1a`/`$5d15` are the a=0/a=2 skeleton entry stubs into it.

## 4. Key findings / corrections

1. **AI type 6 is a SLIME, not a person.** The brief and B4 say "9 AI type (6=person)". Wrong:
   `TalkToAdjacentPerson` (0:$1227) detects persons by **slot byte10 bit7** (template byte5 bit7),
   not AI type. AI-6 (template type 02, sprite $0c = slime) is a **splitter**: `AiSlime` copies
   itself into an adjacent passable cell when damaged (byte14 ≠ HP), and the child is sterile
   (byte14 = HP). **Probed**: child slot spawned at (6,5) with copied type 6. Most persons have AI
   type `$ff` (stationary, never ticked); a few hostile persons use AI $17/$19/$09.
2. **Leader/follower multi-part creatures.** `AiPackFollower` (AI $10) scans for a creature whose
   type+1 == its own (i.e. AI type **$0f**) and **kills itself if none remains** — the snake/dragon
   tail segments die with the head (`AiGuardShooter`, AI $0f, a stationary fire-breather).
   **Probed**: dies with no leader, survives with one. `$5b98` and `$5ec4` are byte-identical
   (named AiSentryShooter / AiGuardShooter to keep names unique).
3. **`2:$4571` is sound, not AI** (cross-lane B3): `HandleSoundCmdC2`, the `$C2` counted-loop
   command — reads the count byte, clears forever-flag `$ffc0`, pushes the loop record via
   `.loopPush`. It is dispatch index 2 in the `$4450` C-subtable (B3 left it unnamed). `$C3`
   (loop-forever, `$4579`) sets `$ffc0=1` instead.
4. **`hPlayerCell` = $ff91** (confirmed in constants.inc), not $ff96. `$ff97` is a second
   player/partner-cell register used for occupancy checks (`IsCellBlockedOrOccupied`,
   `CheckCellForSpawn`) and as `CreatureFireProjectile`'s fallback target — **not** a "random
   position source" as B3 suggested. Exact 1P role of $ff97 still open.
5. **Passability overrides** drive the water/path creatures: `CheckCellPassability` (0:$04ef) lets
   a creature pass the graphic in `$c536`, and if `$c50e`≠0 lets it pass **only** that graphic
   (& $3f). Hence AiBat/AiCobra/AiSquid pass water ($0b), AiBoulder rolls only on graphic $40.

## 5. RAM proposals (DEF lines for src/constants.inc)

```
DEF wCreaturePassGraphic EQU $c536 ; cell graphic the moving creature may pass (CheckCellPassability); per-AI ($0b water, $1d web)
DEF wCreatureOnlyGraphic EQU $c50e ; if nonzero, creature passes ONLY this graphic (& $3f); $40 boulder track, $0b water
DEF wForcedTargetCell    EQU $c55d ; overrides creature chase target (PlaceFloorItem/MainLoop/EnterArea write; StepTowardTarget reads)
DEF wCreatureTriggerFlag EQU $c54d ; AI type bit7; gates ApplyTriggers in ApplyCreatureVelocity
DEF wBoulderContactFlag  EQU $c7d6 ; AiBoulder sets $ff; CheckCellForSpawn sets 1 on player contact; AiBoulder then melees
```
Slot byte6 (AI accumulator) and byte7 (AI rate) live inside `wCreatureSlots` — described in §1, not
separate DEFs. Left open (not proposed): `$c538` (gates AiSlime melee; set by IsCreatureAtCell for
adjacent AI-6 and by CheckCellForSpawn — general meaning unclear), `$c544` (AiSlime sets it while
moving; CheckCellForSpawn reads it), `$ff97` (player/partner cell mirror, exact 1P role open),
`$c530` (multi-use scratch: wander mask / target row / burst byte — B4 already flagged it open).

## 6. Probes (area 0:18, --force, slot 0 at cell (5,5) unless noted)

- `2:5856` a=06, type0: velocity byte5 → $0f, OAM moved → **AiBat random walk**.
- `2:5afc` a=06, type6, byte14=$0a, HP=8: child slot1 spawned at (6,5), type6 copied, byte14→HP →
  **AiSlime split**.
- `2:5bc5` a=06, type8: map cell $c655 → $1d → **AiSpider web**.
- `2:5985` a=06, type3, hPlayerCell $ff91=$55, gold $30: gold → $26, byte14→1 → **AiThief steal**.
- `2:6489` a=00 hl=d004, type$0b byte10=$0f, target (5,7): `$d300` record created, `$c545`=$0f,
  slot byte15→1 → **CreatureFireProjectile**.
- `2:5eda` a=06, type$10: no leader → slot0 freed ($ff); leader type$0f at slot1 → survives →
  **AiPackFollower**.

## 7. Left unnamed / unverified / integrator decisions

- **None left unnamed** — all 45 scope addresses have a behaviour- or creature-backed name. The
  ~39 not probed are marked `unverified` in their CSV comments (read in code only).
- **Likely-unused:** `AiWanderChaser` ($5a25, AI $11) — no template references AI type $11; named by
  behaviour, flagged possibly dead. Integrator: confirm via coverage before treating as dead code.
- **Cross-lane:** `HandleSoundCmdC2` ($4571) is B3 sound scope — reconcile with B3 (B3 named the
  other C-subhandlers but left this one). `$5dd5`/`$5dd9` (AI $18/$1a stubs into the AiWorm body
  $5ddb) are **not in B7's scope list**; they remain unnamed — integrator may name them
  (AiWorm variants, wander masks $00/$10).
- **Naming judgement calls** (integrator may refine): creature names (AiBat/AiRat/AiSpider/AiSlime/
  AiSkeleton*/AiCobra/AiSquid/AiBoulder/AiBomb/AiWorm/AiMimic) are backed by sprites; several
  handlers serve multiple creatures, so behaviour names (AiChaser/AiSkirmisher/AiSentryShooter/…)
  are used where no single creature dominates. `Alt`/`Far` suffixes mark parameter variants of the
  same behaviour (axis bias, attack mode, range) — distinct names required (tracer rejects dups).
  `$618e` proposed as `.checkAligned` local of CheckPlayerAdjacent though also jumped to by
  CheckPlayerWithinTwo (emitter qualifies cross-scope refs); `$5cd7` as `.loadRevealIcon` local of
  AiMimic. Drop these two locals if the integrator prefers no cross-scope locals.
- **Open:** exact 1P role of `$ff97`; general meaning of `$c538`/`$c544`; whether AiWaterLurker's
  HP==127 gate and AiBoulder's graphic-$40 track appear in real play (not probed).
