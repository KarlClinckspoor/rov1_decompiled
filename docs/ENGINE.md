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
- **open.** Which producers run in one player: none of the 34 call sites ran in the one-player coverage,
  so the queue looks like a two-player/link facility that one-player code never feeds.

## Joypad

- **sure.** `ReadJoypad` (0:`$0153`) reads both halves of `rP1` into C (buttons low nibble, directions high),
  updates `$FF8C`/`$FF8D` from the previous mask `$C525`, and builds `wJoyTx` (`$C53F`, bit 3 always set) —
  the byte the link slave sends each transfer (0:`$1A68`).
- **open.** The exact edge/hold semantics of `$FF8C`/`$FF8D`/`$C525`: the main loop mixes scroll bits into
  `$FF8C`, so a probe of the flags alone is not enough. B4 to settle.

## The shift register at $FF92

- **sure.** `StepLfsr` (0:`$030F`) right-shifts the 32-bit value at `$FF92-$FF95` and adds `$0DD48BB4` on
  carry; init seeds it `$93 $B7 $0D $D4`. A and flags are preserved.
- **open.** No routine reads the state (searched every traced bank). 25 callers, many in the sound driver.
  Either a reader hides in indirect accesses or the calls are timing padding. Do not call it "random"
  until a reader is found.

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
- **sure.** After negotiation, 3:`$7210` exchanges `$F0`/`$F1`, flips the role bit on timeout, and compares
  the two 64-byte player records (`$D100` vs `$D140`, 3:`$7AF3`) before the game starts.
  `SwapPlayerAndPartner` (0:`$0965`) exchanges the records and flips `wRecordsSwapped` (`$C51C`).

## Sound (B3 expands)

- **sure.** Two bank-0 trampolines into bank 2: `PlayMusic` (0:`$042E` → 2:`$4010` → 2:`$4151`) and
  `PlaySfx` (0:`$1A13` → 2:`$40D3`). The sfx driver keeps the current id in `$C88C` and a queued id in
  `$D1F5` (`PlayQueuedSfx`, 0:`$1A06`); ids `$23`/`$25`/`$27` bypass the queue. `$C7EA` ≠ 0 mutes sfx.

## Maps on screen (B2 expands)

- **sure.** The BG map shadow at `$C100` holds 32×32 tiles for the 16×16 cells: `CellToBgAddress`
  (0:`$0680`) gives `$C100 + row*32 + col*2`. `CenterScrollOnCell` (0:`$363D`) sets SCY/SCX from a cell;
  `UpdatePlayerCell` (0:`$09ED`) derives `hPlayerCell` from the scroll centre.
