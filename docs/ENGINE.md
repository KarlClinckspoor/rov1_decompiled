# How the engine works

Companion to `docs/FORMATS.md` (the data): this file says how the code uses it. One section per subsystem,
citing routine names from `labels.csv`. Grows with each naming lane (PLAN-NAMING.md §6). Statements are
**sure** (read in the code or checked in the emulator) or **open**.

## Boot and the main loop

- **sure.** `Start` (0:`$1AE2`) clears `wTwoPlayer`, sets SP=`$CFFF`, maps bank 3 and calls the init
  3:`$7008` (WRAM clear, serial handler install at `$C550`, OAM DMA routine to `$FF80`, title graphics).
  Then bank 1: `L_00_071b`, `L_00_04C1`, `EnterArea`, `RestoreMapAfterDialog`, … and the screen comes up.
- **sure.** One player runs the main loop at 0:`$1B7B` (joypad, scroll, per-frame map strip update
  1:`$4956`, HUD). Two players run 1:`$4000` instead — the largest routine in the ROM (754 instructions):
  it consumes the event queue and dispatches game commands. The choice is made at 0:`$1B6E`:
  `wTwoPlayer` = 0 → `$1B78`/`$1B7B`; role `$C510` = `$81` → `$1B7B` as well; otherwise `jp 1:$4000`.
- **sure.** VBlank (0:`$1ACB`) does the OAM DMA from `$C000` through `$FF80` unless `wDmaInhibit` = 1,
  then sets `hVBlankFlag`. `WaitVBlank` (0:`$02EA`) and `WaitLY145` (0:`$02DC`) are the two waits.

## The event queue

- **sure.** A 256-byte ring at `wEventQueue` (`$CC00`), write index `wEventQueueWrite` (`$C519`), read index
  `wEventQueueRead` (`$C51A`). `QueueEventByte` (0:`$064A`) enqueues A, spinning while full.
- **sure.** Two consumers: `StatHandler` (0:`$1A9F`, the STAT interrupt) sends the next byte over serial
  (`rSB`/`rSC` = `$81`), or `$F7` when the queue is empty; and the two-player loop 1:`$4000` dequeues and
  dispatches commands (`$FB` …). `WaitEventQueueEmpty` (0:`$3AF0`) spins until drained, unless `$C53E` ≠ 0.
- **sure (B6).** All 34 producers are two-player/link-only: none ran in one-player coverage. The command
  bytes they enqueue are the protocol table in `names/notes-b6.md` (33 commands, probed dispatch).

## Joypad

- **sure.** `ReadJoypad` (0:`$0153`) reads both halves of `rP1` into C (buttons low nibble, directions high),
  updates `$FF8C`/`$FF8D` from the previous mask `$C525`, and builds `wJoyTx` (`$C53F`, bit 3 always set) —
  the byte the link slave sends each transfer (0:`$1A68`).
- **sure (B4, code + probe).** `$FF8C` = latched joypad state, `$FF8D` = rising edge, `$C525` = direction
  hold-mask cleared on release. The main loop mixes scroll bits into `$FF8C` after reading it.

## The random number generator

- **sure.** `Random` (0:`$030F`) right-shifts the 32-bit LFSR at `$FF92-$FF95`, adds `$0DD48BB4` on carry,
  and **returns A = the pre-shift low byte** (it pushes AF after loading `$FF92`); flags are preserved.
  Init seeds it `$93 $B7 $0D $D4`. The creature AI (bank 2, `$580B`+) masks the result (`and $3c`,
  `and $03`) for random choices; the sound driver never calls it. (B3 resolved the earlier "no reader"
  open question: the readers use the return value, not the memory.)

## Link cable and two-player (B6 expands)

- **sure.** Roles: `$C510` = `$81` internal-clock master, `$80` external-clock slave. The serial vector
  (`$C550`, a `jp` in WRAM) is rewritten at 0:`$1B47` to the master handler 0:`$1A47` (RX into `$C514`/`$C518`,
  advances `rLYC` by `$10` — the master's serial clock is the LYC compare) or the slave handler 0:`$1A68`
  (RX into the event queue, replies with `wJoyTx`). The boot handler 0:`$1A2E` stores RX in `$C514`, sets
  `$C512` and re-arms external clock with SB=0.
- **sure.** Boot handshake 3:`$7A4D`: send `$FF` (internal clock), wait for `$C514` = `$40`; on success role
  `$80` and `wTwoPlayer` = `$80`; on timeout send `$40` (external clock) and stay `$81`. 3:`$7A3A` turns a
  received byte (`$C512` ≠ 0) into `wTwoPlayer` = `$80`. The wait loop is a 16-bit counter (~19 frames).
- **sure (emulator limitation).** `tools/emu.py`'s serial model only exchanges bytes when exactly one side
  uses the internal clock. Two simultaneous boots therefore never negotiate (both time out into the
  external-clock arm and deadlock); staggered boots exchange against SB=0 from the RX re-arm, not `$40`.
  Real hardware breaks the symmetry with boot-time jitter and both-internal-clock sampling. Coverage
  reaches the two-player code by forcing the negotiated state instead (`tools/coverage.py --scenarios`).
- **sure.** After negotiation, 3:`$7210` (`.NegotiateTwoPlayer` in the boot init) exchanges `$F0`/`$F1`,
  flips the role bit on timeout, then both sides run `LinkExchangeRecordBytes` (3:`$7AF3`) to swap the
  64-byte record (`$D100`↔`$D140`) and 3 initials (`$D183`↔`$D189`), ack `$F1`, and set start positions
  by role. `SwapPlayerAndPartner` (0:`$0965`) exchanges the records and flips `wRecordsSwapped` (`$C51C`);
  HP/MP/item/talk/music forwarding gates on it (the local HUD then shows the partner's character).
- **sure (B6, probed dispatch).** The slave loop `TwoPlayerMainLoop` (1:`$4000`) dequeues command bytes and
  dispatches 33 commands (`names/notes-b6.md` has the byte→meaning→producer→consumer table): `$FB` area
  sync with checksum, `$FA`/`$40`/`$FC` movement/scroll, `$F9`/`$F6`/`$D0` tiles, `$F0`/`$F2` HP/MP,
  `$80`/`$AF` music, `$AB`/`$B0` spawn, `$AC` remove item, `$A9`/`$AA`/`$AD`/`$AE`/`$CC` record exchange,
  `$F3`/`$F4`/`$CD` transitions, `$F5` partner fallen, `$F8` wait screen. Range commands use `and` masks;
  the `$E0` test leaves A masked, so `$D0/$A0/$90/$80` are ranges too. Unknown commands drain to a `0`.
  Record bytes travel encoded (xor `$80`, escape `$4F`→`$4E`); `$CE` means "pause the serial clock" on the
  master but "invoke a bank-2 sound routine" in the slave queue.
- **sure.** Two-player areas load from bank 6 (`AreaLengthsTwoPlayer`); `EnterArea` sets
  `wAreaSyncPending` and the master sends `$FB`; the visited-area bitmap lives at `$CD60+`.

## Sound (B3)

Bank 2 is two subsystems: the sound driver (`$4000-$4988`, 20 routines) and the creature AI
(`$580B-$65AD`, B4's scope). Full detail in `names/notes-b3.md`; the shape:

- **sure.** Entries: `PlayMusic` (0:`$042E`) → `PlayMusicSaveRegs` (2:`$4010`) → `StartMusic` (2:`$4151`);
  `PlaySfx` (0:`$1A13`) → `StartSfx` (2:`$40D3`). Both look up `SoundIdTable` (2:`$4D24`, 41×9 bytes:
  priority + 4 channel pointers); music checks per-channel priority (`hMusicPriority`), sfx queues the id
  in `wSfxQueuedId` (ids `$23/$25/$27` bypass) and `wSfxMute` silences it.
- **sure.** Per frame, 0:`$0720` (gated on `wSoundStatus`) calls `UpdateSound` (2:`$401A`): reset on bit 7,
  start queued sfx/music, `TickChannelTimers` per active channel, then `UpdateSoundHardware` (2:`$4687`)
  writes NR10-NR52 (probed: NR13=`$2C`, NR14=`$80` trigger).
- **sure.** Three-level sequences: id table → pointer arrays (end marker `$FFXX`: `$80` loop, `$00-$7F`
  chain) → opcode streams (`<$80` note + duration, `$80-$FE` command via the 2:`$4432` table, `$FF` end).
  Commands: `$8n` note/noise control, `$9n` instrument, `$An` define instrument, `$Bn` direct frequency,
  `$Cn` sub-commands (volume, bend, loops, call), `$Dn/$En` pitch bend. Channel state: `wMusicChannels`/
  `wSfxChannels` (4×4 bytes), `wSoundPitchBlocks` (8×8), flags `wSoundChannelFlags`, durations
  `hSoundNoteDuration`. `NoteFrequencyTable` 2:`$49B1` = 77 words (C2-E7).
- **open.** `ApplyPitchBend` reads a bend pointer table at 2:`$4400` that is traced code (see
  `docs/FINDINGS.md`); the `$C3` loop-forever reading and the vestigial NR51 shadow are unverified.

## Maps on screen (B2)

- **sure.** The BG map shadow at `$C100` holds 32×32 tiles for the 16×16 cells: `CellToBgAddress`
  (0:`$0680`) gives `$C100 + row*64 + col*2`. `CenterScrollOnCell` (0:`$363D`) sets SCY/SCX from a cell;
  `UpdatePlayerCell` (0:`$09ED`) derives `hPlayerCell` from the scroll centre.
- **sure (probed).** Scrolling streams edge strips through a tile program: 1:`$4A61` builds `LD SP`/`PUSH`
  code at `$D800`, run in VBlank; it paints with the bit-7 background-fill slot (`$C53B`) or copies the
  shadow. `AllocGraphicSlot` (0:`$3696`) finds a free `hSlotGfx` slot, `ReclaimGraphicSlot` (1:`$5210`)
  reclaims one by matching cells when all 16 are used.
- **sure (probed).** `AnimateWater` (0:`$167C`) and `AnimateArrowFloors` (0:`$1717`) copy animation frames
  from bank 3; arrow floors push the player two cells (0:`$1F79`); `$2B` enters boat mode
  (`SailBoat`, 1:`$528B`). Detail and FORMATS corrections in `names/notes-b2.md`.

## Player, creatures, combat, items (B4)

- **sure (live dumps + probes).** Creature slots `$D000` (16×16): byte 0 free flag (`$FF`), 0/1 col/row,
  2 graphic, 3 OAM offset, 4/5 facing, 6/7 tick accumulator/rate (the AI runs on carry), 8 HP, 9 AI type
  (6 = slime, **not** person — B7 probed the split), 10 talk/damage (bit 7 = person; most persons are AI `$FF`,
  stationary), 12/13 projectile-immunity masks, 15 projectile ref. Player record `$D100`: `$D120` gold,
  `$D121-3` ST/IQ/DX, `$D124` defense, `$D132` speed, `$D134` armor. Damage: `C -= (C>>3) * (defense high
  nibble)` (0:`$3615`, probed).
- **sure (B7, six behaviours probed in 0/18).** Per-type AI handlers dispatch on byte 9 via 2:`$65BB`:
  `AiBat` walks, `AiSlime` splits a copy into an adjacent cell when damaged, `AiSpider` lays webs (`$1D`),
  `AiThief` steals gold, `AiPackFollower` (snake/dragon tails) dies when no AI-`$0F` head remains,
  `CreatureFireProjectile` allocates `$D300` records. Type→handler→evidence table in `names/notes-b7.md`.
- **sure.** Projectiles live at `$D300` (8-byte records): `UpdateProjectiles` (1:`$4BAB`) moves them by
  velocity, handles lifetime/collision/expiry; `FireProjectile` (0:`$2DD8`) costs MP and allocates a record;
  `ResolveCombatHits` (0:`$30CC`) matches projectile cells against creature facing cells and the player.
- **sure.** Shops show `ShopPrices` (1:`$55A1`) but buy at `ShopBuyPrices` (1:`$5571`) — two tables (probed
  25/50/60/20/35). Per-type creature AI behaviour handlers (bank 2 `$5856`+) are B7's remaining scope.
- Full detail, RAM map and probe evidence: `names/notes-b4.md`.

## Screens, save data, high scores (B5)

- **sure.** `SaveGameToRam` (0:`$06DE`) / `LoadSaveRam` (3:`$74DA`) mirror 254 bytes `$D100-$D1FD` as nibble
  pairs plus a 2-byte rolling checksum into MBC2 RAM `$A000-$A1FF`. Saving happens on warps and in the main
  loop (`SaveGameIfOnePlayer`, 0:`$2425`), not from a quit menu.
- **sure.** Title flow: boot runs the attract loop (7:`$4445`); on exit a valid save offers "Journey Onward /
  Begin a New Game" (3:`$7515`), else `StartNewGame` (3:`$7555`) → champion select (3:`$78F2`, Shamino = 3
  default) → initials → difficulty (3:`$7A91`, `$D1F3`) → intro text.
- **sure.** High scores: 8×6-byte tables at `$D192` (1P) / `$D1C2` (2P), sorted by `SortHighScores` (3:`$7801`).
- **sure.** Title/shrine backgrounds use procedurally rotated tiles: `GenerateRotatedTile` (3:`$73C2`)
  rotates a source tile with two coefficients from the sound wave table 3:`$6449` via signed multiply
  (3:`$779D`). Detail: `names/notes-b5.md`.
