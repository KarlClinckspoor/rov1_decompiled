# B6 — Link cable and two-player: findings

Scope: boot handshake, WRAM serial handlers, the event queue and its producers, the two-player
main loop 1:`$4000` and its dispatch/helpers, post-handshake negotiation, record swap, and the
two-player area set. Mostly **static reading**; the emulator cannot negotiate a real handshake
(see limitation below), so I forced the negotiated state and probed the dispatch instead.

Verification key: **read** = traced in `src/`; **probed** = forced-state run under `build/b6/`;
**unverified** = inferred, not exercised.

## Emulator limitation (do not retry)
`tools/emu.py` exchanges serial bytes only when exactly one side uses the internal clock, so two
emulated instances never negotiate (simultaneous boots deadlock in the external-clock arm;
staggered boots exchange against SB=0 from the RX re-arm). The integrator already scanned staggers
12–30 frames. I did **not** try to make two instances handshake. Instead I forced
`wTwoPlayer=$80`, `$C510=$81`, `$C7EA=$80`, seeded the `$CC00` queue, and jumped to 1:`$4000`
(`build/b6/dispatch_probe.py`, `dispatch_probe2.py`). Every command below marked *probed* was
observed to dispatch and change the expected RAM/IO.

## Roles and clocking (read)
- `$C510` = role: `$81` master (internal clock), `$80` slave (external clock).
- The master's serial clock is the **LYC compare**: `STAT=$40`, and the master RX handler
  `LinkMasterSerialHandler` (0:`$1A47`) advances `rLYC` by `$10` (wrap at `$99`) on each received
  byte, so each LYC match clocks the next transfer. `LinkWaitSerialByte` (0:`$3B10`) detects a new
  byte by watching `rLYC` change / `$C514 != $FF`.
- The slave replies with `wJoyTx` (`$C53F`) each transfer (`LinkSlaveSerialHandler`, 0:`$1A68`).
- The serial vector is a `jp` in WRAM at `$C550`. Boot installs 0:`$1A2E`; `Start` rewrites it to
  the master (0:`$1A47`) or slave (0:`$1A68`) handler by role.

## Control bytes (RAM proposals below)
- `$C512` RX-ready flag (boot/negotiation only), `$C514` last RX byte, `$C515` boot re-arm inhibit,
  `$C518` master's last **command** byte (polled by the 1P/master loop for `$CC`/`$CE`).
- `$C53E` link inhibit: non-zero stops `StatHandler` TX, stops slave RX enqueue, and makes
  `WaitEventQueueEmpty` return at once. Used to freeze the queue during record exchange.
- `$C553` bulk-RX: non-zero forces the slave to enqueue **every** byte (even 0) during the `$FB`
  state transfer so nothing is dropped.
- `$C7EA` sfx mute (enabled in 2P; toggled around coordinated sfx).

## Boot handshake (read)
`LinkBootHandshake` (3:`$7A4D`): send `$FF` internal-clock, set role `$81`, poll `$C514` for `$40`
with a 16-bit counter (`HL=$00C8`, ~65k polls). On `$40`: role `$80`, `wTwoPlayer=$80`, mute. On
timeout: send `$40` external-clock, stay `$81`. `LinkAcceptBootPartner` (3:`$7A3A`) turns a received
boot byte (`$C512 != 0`) into `wTwoPlayer=$80`. The **retry block** at 3:`$719x` (inside
`L_03_7008`) is `call $7A3A; jr nz,done; call $7A4D; call z,$7A3A` — a second handshake attempt
after title setup. Real hardware breaks the both-internal symmetry with boot jitter.

## Post-handshake negotiation (read) — 3:`$7210`–`$72F5` (local labels of `L_03_7008`)
`.NegotiateTwoPlayer`: clear `$C514`, set `wAreaId=3`, send `$F0` (role clock), wait for `$F0`/`$F1`;
on timeout **flip the role bit** (`$C510 xor 1`) and retry — this resolves master/slave symmetry.
Then send `$F1`, wait for the partner's `$F1` (`.NegotiateAck`). Then `.NegotiateSwapRecords`:
`LinkExchangeRecordBytes` (3:`$7AF3`) exchanges the 64-byte record (`$D100`↔`$D140`) and 3 initials
(`$D183`↔`$D189`), one byte per transfer with a 2000-poll timeout each; both sides run it in
lockstep. Final `$F1` ack, then `.NegotiateSetPositions` sets start scroll by role (master `$30`,
slave `$08`; `$D12D/$D12E` own, `$D16D/$D16E` partner). Note: a stray `ldh [rLY],a` writes the
read-only LY register (harmless on hardware; flagged as a quirk).

## Record swap (read)
`SwapPlayerAndPartner` (0:`$0965`, already named) exchanges `$D100`/`$D140` (64 bytes) and flips
`wRecordsSwapped` (`$C51C`, xor `$FF`). Many producers gate on it: HP/MP updates (`$F0`/`$F2`),
item removal (`$AC`), talk (`$CF`) and music routing (`$80` vs `$AF`) are forwarded only when the
records are swapped, because the local HUD then shows the partner's character.

## Two-player area set (read)
`EnterArea` (0:`$2454`) sets `$C517=$FF` (area-sync pending). At 0:`$2607` it maps **bank 6** and
uses `AreaLengthsTwoPlayer` when `wTwoPlayer != 0` (else bank 4/set0 or bank 5/set1). The 2P path
places the partner from `$D16D/$D16E`, sets `$C537=6` (transition), and the visited-area bitmap
lives at `$CD60+` (0:`$3EB6`) instead of `$D140+`. The master loop sees `$C517` and sends `$FB`.

## The event queue (read + probed)
256-byte ring `$CC00`, write `$C519`, read `$C51A`. `QueueEventByte` (0:`$064A`, named) enqueues A.
Two consumers: `StatHandler` (0:`$1A9F`, named) pumps the next byte over serial (or `$F7` idle);
the slave loop 1:`$4000` dequeues and dispatches. `WaitEventQueueEmpty` (0:`$3AF0`, named) drains.
**All 34 producers are 2P/link-only** — none ran in one-player coverage (confirms ENGINE "open").

### Dispatch mechanism (probed)
1:`$4000` polls a byte (`LinkPollQueueByte`), then a chain of `cp $XX; jr nz,next`. Range commands
(`$B0`,`$FC`,`$40`,`$E0`) use `and` masks; the `$E0` test leaves A masked (`& $F0`), so the later
`cp $D0/$A0/$90/$80` are **ranges** too. `$00`/`$F7` are idle; an unknown command drains bytes until
a `0` to resync. On empty queue it waits VBlank and runs the per-frame sprite update.

### Protocol table — byte, meaning, producer → consumer
Payload bytes follow the command in the queue. "master" = the 0:`$1B7B` loop, "slave" = 1:`$4000`.

| byte | meaning | producer(s) | consumer |
|---|---|---|---|
| `$FB` | full area/state sync: 256+256+16+16+1+16+1+1+1+1 bytes + checksum; retry on mismatch | master area-sync path 0:`$1D22` (on `$C517`) | slave `.FbReceiveBlock` |
| `$FA` +cell | move player to cell, redraw map + scroll | 0:`$2017` (B4) | slave `.CheckFa` (probed) |
| `$F9` +cell,tile\|$80 | place tile at cell + load graphics | 0:`$046F`, `ApplyTriggers` 0:`$15C3` (B2) | slave `.CheckF9` |
| `$F8` | show wait-for-partner screen, then wait `$F7` | 0:`$3B27` | slave `.CheckF8` (probed) |
| `$F7` | idle / no-op (also the serial idle byte) | `StatHandler`, 0:`$3B4B` | both (probed) |
| `$F6` +cell,tile | place tile at cell | 0:`$0D09` (B2) | slave `.CheckF6` |
| `$F5` +flag | partner fallen: set `$C7E6`, clear player slot | (death path, B4) | slave `.CheckF5` (probed) |
| `$F4` | hide player+partner sprites, `$C537=$F0` | (transition, B4) | slave `.CheckF4` (probed) |
| `$F3` | show sprites, clear `$C537` | 0:`$2039`, `EnterArea` (B4) | slave `.CheckF3` (probed) |
| `$CD` | blank palette then show sprites | master 0:`$1D04` | slave `.CheckCd` (probed) |
| `$F2` +mp | set partner MP `$D129` + redraw bar | 0:`$13EB` (B5, when swapped) | slave `.CheckF2` (probed) |
| `$F1` +slot | refresh creature slot `$D3xx` | 1:`$4BAB` (B4) | slave `.CheckF1` (probed) |
| `$F0` +hp | set partner HP `$D127` + redraw bar | 0:`$138E` (B5, when swapped) | slave `.CheckF0` (probed) |
| `$A8` +x | register effect/item in `$C590` table | (B4) | slave `.CheckA8` (probed) |
| `$A9` | slave sends its record to master | master queues it in `$CC` handler | slave `.A9SendRecord` |
| `$AA` | play sfx `$25` + request record exchange | master `$CC` handler | slave `.CheckAa` (probed) |
| `$AB` +cell,type | spawn creature | 0:`$0D6B` (B4) | slave `.CheckAb` |
| `$AC` +item | remove item from inventory | 0:`$3F56` (when swapped) | slave `.CheckAc` (probed) |
| `$AD` +3 bytes | receive 3 complemented bytes → `$D180` | master `$CC` handler | slave `.CheckAd` (probed) |
| `$AE` +12 bytes+sfx | receive 12 complemented bytes + sfx, restart | 3:`$6EF1` (game over) | slave `.CheckAe` |
| `$AF` +id | play music id (unconditional) | 0:`$043D` (swapped), 1:`$4BAB` | slave `.CheckAf` (probed) |
| `$CF` +id,cell | set talk state, request record exchange | 0:`$1227` (B2, when swapped) | slave `.CheckCf` (probed) |
| `$CE` | invoke bank-2 sound routine (0:`$0630`, ptr `$5CD7`) | 2:`$5CAB` (B3) | slave `.CheckCe` |
| `$B0-$BF` +type,cell,flags | spawn creature, full params | 0:`$3BCC`, 2:`$62B5` (B3/B4) | slave `.CheckB0Range` |
| `$FC-$FF` | scroll map one cell (dir = cmd&3) | 0:`$2039` (B4) | slave `.CheckFcRange` |
| `$40-$7F` +cell | set creature slot (cmd&$0F) cell + move delta | 0:`$1FE7`, 0:`$2039` (B4) | slave `.Check40Range` |
| `$E0-$EF` | creature movement tick (direction) | 0:`$08C1` | slave `.CheckE0Range` |
| `$D0-$DF` +cell | update metatile slot (cmd&$0F) at player cell | 0:`$0C76` (B2) | slave `.CheckD0Range` |
| `$A0-$AE` | update player status (record-swap aware) | 0:`$30CC` region (B4) | slave `.CheckA0Range` |
| `$90-$9F` | refresh creature slot (cmd&$0F) | 0:`$03C3` (B4) | slave `.Check90Range` (probed) |
| `$80-$8F` +id | play music for slot if slot byte 3 set | 0:`$043D`, 0:`$30CC`, 2:`$58A3` (B3) | slave `.Check80Range` (probed) |
| `$00` | idle | — | both |

Raw serial (not queue) bytes: boot `$FF`/`$40`; negotiation `$F0`/`$F1`; record exchange encoded
bytes (xor `$80`); `$CC` = "send me your record" request; `$CF` = null (master RX ignores it);
`$08` ×16 = slave's post-`$FB` ready ack; `$CE` on the **master** = "pause serial clock 4 VBlanks".

### Record-exchange flow (read)
Slave initiates via `LinkRequestRecordExchange` (`$CC`). Master `$CC` handler queues `$AD`+3 bytes,
calls `LinkShowWaitForPartnerScreen`, queues `$A9`, drains, sets `$C53E=1`, waits for `$CC` back.
Slave `$A9` handler cleans up dialog, sends `$CC`, waits 6 frames, `$AA`, then the encoded record
(`$D126`,`$D125`,`$D100`×32,`$D129`,`$D127`,`$C547`). Master reads it via `LinkReadRecordByte`
into `$D166`,`$D165`,`$D140`×32,`$D169`,`$D167`. Encode = `LinkSendRecordByte` (xor `$80`, escape
`$4F`); decode = `LinkReadRecordByte` (xor `$80`).

## RAM proposals (DEF lines for src/constants.inc)
```
DEF wLinkRole        EQU $c510  ; $81 master (internal clock) / $80 slave (external)
DEF wLinkRxFlag      EQU $c512  ; boot/negotiation: a serial byte arrived
DEF wLinkRxByte      EQU $c514  ; last received serial byte
DEF wLinkRxRearm     EQU $c515  ; non-zero: boot RX handler skips the SB=0 re-arm
DEF wLinkCmdByte     EQU $c518  ; master: last command byte (polled for $CC/$CE)
DEF wLinkInhibit     EQU $c53e  ; non-zero: stop TX pump + slave RX enqueue + queue-drain wait
DEF wLinkBulkRx      EQU $c553  ; non-zero: slave enqueues every byte during $FB transfer
DEF wSfxMute         EQU $c7ea  ; non-zero mutes sfx (set in two-player)
DEF wAreaSyncPending EQU $c517  ; EnterArea sets $ff; master sends $FB then clears
DEF wScrollDir       EQU $c51d  ; scroll direction bits (source of $E0 commands)
DEF wTransitionState EQU $c537  ; 0 normal, 6 partner transition, $f0 hidden, bit1 partner fallen
DEF wPartnerFallen   EQU $c7e6  ; partner has fallen (wait-screen text)
DEF wLinkCooldown    EQU $c7e4  ; 30-frame request cooldown (LinkRequestRecordExchange)
DEF wDialogState     EQU $c507  ; $ff idle, 0..3 dialog stages
DEF wTalkRecord      EQU $c50b  ; talk record id
DEF wTalkCell        EQU $c535  ; talk target cell
DEF wActivePlayer    EQU $c533  ; active-player mask ($A0 commands)
DEF wPartnerStartX   EQU $d16d  ; partner initial scroll X (negotiation -> EnterArea)
DEF wPartnerStartY   EQU $d16e  ; partner initial scroll Y
```
Each has ≥2 uses (read) or a probe. `$C547` (last sfx/effect id) and `$C7E3` (pending sfx) are
candidates but touch B3/B5; left for those lanes.

## Subsystem section for docs/ENGINE.md
> ### Link cable and two-player (B6)
> **Roles/clocking.** `$C510`=`$81` master / `$80` slave. The master clocks serial with the LYC
> compare (`STAT=$40`); `LinkMasterSerialHandler` (0:`$1A47`) advances `rLYC` by `$10` per byte.
> The slave replies with `wJoyTx` via `LinkSlaveSerialHandler` (0:`$1A68`). The WRAM vector `$C550`
> points at the boot handler 0:`$1A2E`, then the role handler.
> **Boot.** `LinkBootHandshake` (3:`$7A4D`) sends `$FF` internal, waits for `$40`; success → slave +
> `wTwoPlayer`, timeout → send `$40` external, stay master. `LinkAcceptBootPartner` (3:`$7A3A`) and
> the retry at 3:`$719x` confirm. Emulator cannot reproduce the boot-jitter symmetry break.
> **Negotiation.** 3:`$7210` sends `$F0`, flips the role bit on timeout, then both sides run
> `LinkExchangeRecordBytes` (3:`$7AF3`) to swap the 64-byte record and 3 initials, ack `$F1`, and set
> start positions by role.
> **Queue commands.** The slave loop `TwoPlayerMainLoop` (1:`$4000`) dispatches the protocol table
> (see notes-b6): `$FB` area sync, `$FA`/`$40`/`$FC` movement/scroll, `$F9`/`$F6`/`$D0` tiles,
> `$F0`/`$F2` HP/MP, `$80`/`$AF` music, `$AB`/`$B0` spawn, `$AC` remove item, `$A9`/`$AA`/`$AD`/`$AE`/
> `$CC` record exchange, `$F3`/`$F4`/`$CD` transition, `$F5` partner fallen, `$F8` wait screen.
> **Record swap.** `SwapPlayerAndPartner` (0:`$0965`) flips `wRecordsSwapped`; HP/MP/item/talk/music
> forwarding gates on it. **Areas.** 2P areas load from bank 6 (`AreaLengthsTwoPlayer`).

## Evidence for non-obvious names
- Dispatch + `$F0/$F2/$F3/$F4/$CD/$AC/$AD/$FA/$F5/$F7/$AF/$80/$F1/$90/$F8/$CF/$A8/$AA`: **probed**
  (forced state, seeded queue; observed the exact RAM/IO change, e.g. `$F0`→`$D127`, `$AD`→`$D180`
  complemented, `$CF`→`wJoyTx=$CC`, `$AF`→sound RAM + `$C88D`).
- `LinkShowWaitForPartnerScreen`: read the strings at 1:`$7F98`/`$7FCA` ("Please wait for the …",
  "…who has fallen!") + probed `$F8`.
- Boot/negotiation/record-swap/area-set: **read** only (emulator limitation) → **unverified** in the
  sense of not exercised end-to-end; the byte-level code path is traced.

## Left unnamed (and why)
- Pure B1 utilities used here (0:`$0739` SmallDelay, 0:`$078F` LcdOff, 0:`$035E`, 0:`$0630` bank-2
  trampoline): other lanes own them; referenced but not proposed.
- Cross-lane game producers (0:`$03C3`,`$0C76`,`$0D09`,`$0D6B`,`$1227`,`$138E`,`$13EB`,`$1FE7`,
  `$2017`,`$2039`,`$046F`; 2:`$58A3`,`$5CAB`,`$62B5`): I decoded **what they enqueue** (table above)
  but naming the whole routine belongs to B2/B3/B4/B5; a wrong whole-routine name is worse than none.
- 0:`$1B7B` (master/1P main loop) and 3:`$7008` (boot init): huge, shared with other lanes; only
  their link local-labels are proposed.

## Open questions / decisions for the integrator
1. **0:`$1A2E` is currently the unlabeled tail of `L_00_1A25`** (tracer merged it; owner
   `.L_00_1A27`). It is a real interrupt entry. Proposing a global label there adds a routine —
   confirm the card/gates accept the split.
2. **`$4F` escape asymmetry:** `LinkSendRecordByte` maps `$4F`→`$4E`→`$CE`, but the decoder
   (`LinkReadRecordByte`) only xors `$80` (`$CE`→`$4E`), so a sent `$4F` arrives as `$4E`. Either
   records never contain `$4F` (defensive escape) or a latent bug. Could not probe (link limitation).
3. **`$FB` block asymmetry:** master sends `$C539`, slave receives into `$C71f` (and `EnterArea`
   swaps them). Confirm these are the paired current/previous object-count bytes (B2/B4).
4. **`$CE` is overloaded:** on the master it pauses the serial clock; on the slave queue it invokes
   a bank-2 sound routine. Both are real; keep the two meanings distinct in ENGINE.
5. Proposed model fix (not applied, integrator-owned `emu.py`): to emulate the handshake, exchange
   bytes when **both** sides use the internal clock by sampling SB at the clock edge, and add
   boot-time jitter; the current one-side-internal rule deadlocks two instances.
