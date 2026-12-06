# Lane B3 — sound driver (bank 2)

## Headline finding: bank 2 is TWO subsystems, not one

The brief assumed bank 2 is "the whole sound driver (~52 routines), 45 sound-register accesses and little
else." That is only half true. Bank 2 holds:

- **Sound driver: 20 routines, $4000–$4988** (19 sound + 1 LCD oddity at $4000), plus its data tables in the
  `4989.bin` INCBIN ($4989–$580a). All 45 sound-register accesses live here.
- **Creature AI: 55 routines, $580b–$65ad**, plus tables $65ae–$6fff. This is squarely **B4** (AI/combat). It
  iterates the creature slots at `$D000`, dispatches per-type behavior through a jump table at `$65bb`, and
  calls bank-1 routines (passability, triggers, projectile spawn) through the `0:060e` bank-1 trampoline.

`xref.py --order` lists **75** bank-2 routines total. I named the 20 sound-side routines (high confidence,
probed) and 15 unambiguous AI infrastructure routines (flagged `cross-lane B4`, read statically, not probed).
The ~40 per-type creature behavior handlers are left unnamed for B4 — see "Left unnamed" and the decoded
dispatch table in `build/b3/tables-decoded.txt`.

## StepLfsr investigation (the brief's open question) — RESOLVED

`0:030f` (StepLfsr) is **not used by the sound driver at all**. No routine in $4000–$4988 calls it. All 16
bank-2 callers are creature-AI routines ($584e, $5884, $58a3, $59f4, $5a25, $5afc, $5bc5, $5c21, $5cfd,
$5d6c, $5da8, $5dd9, $5e11, $5e9b, $60a0, $63a9, $6489). They use it as an **RNG**, not timing padding and
not a noise channel.

Mechanism (read in code): StepLfsr shifts the 32-bit register at `$ff92–$ff95`, but it `push af` *after*
loading `$ff92` and `pop af` before `ret`, so **it returns A = the pre-shift value of `$ff92`** (flags are
preserved, A is not). The AI does `call StepLfsr; and a,$3c` / `and a,$03` etc. to get random bits. The AI
also reads `$ff91` and `$ff97` directly (without stepping) as a random-position source.

**Correction for the integrator:** the `labels.csv` comment on `0:030f` says "A and flags preserved; no
reader found yet (open)". Both halves are wrong: A is clobbered with the old `$ff92` byte, and the readers
are the bank-2 AI routines. Suggested comment: "advance LFSR $ff92-$ff95; returns A = pre-shift $ff92
(random byte); flags preserved; used as RNG by bank-2 creature AI". (I cannot edit labels.csv — flagging.)

## Subsystem: the sound driver (for docs/ENGINE.md)

### Entries and the update path
- Bank-0 trampolines (already named): `PlayMusic` `0:042e` → `PlayMusicSaveRegs` `2:4010` → `StartMusic`
  `2:4151`; `PlaySfx` `0:1a13` → `StartSfx` `2:40d3`. Both map bank 2, call, restore bank 1. **Confirmed.**
- `StartSfx` (probed a=01): masks id `$7f`, stores current id `$c88c`, queues id `$d1f5`; ids `$23/$25/$27`
  skip the queue; `$c7ea != 0` mutes. Copies 4 channel pointers from `SoundIdTable` into `$c810+4i`, sets
  `wSoundActiveChannels` low nibble, calls `FetchSoundPointer` per active channel. Probe showed id 1 → noise
  channel only, `$c88e` low nibble = $01, opcode-stream ptr `$4bcd` fetched into `$c81e/$c81f`.
- `StartMusic` (probed a=00): same table, but byte 0 of each record is a **priority**; a channel is taken
  only if the new priority ≥ the channel's stored priority (`$ffe3–$ffe6`). Probe showed song 0 priority
  `$64` → `$ffe6`, `$c88e` bit 7 set, opcode-stream ptr `$4b2d` fetched. Music uses the high nibble of
  `wSoundActiveChannels`.
- Per-frame: main loop `0:1e6f` (and 9 other sites) call `0:0720`, which gates on `wSoundStatus` ($c88b) ≠ 0,
  maps bank 2, and calls `UpdateSound` `2:401a`. `UpdateSound`: if status bit 7 → `.resetAll` (silence all,
  NR50=$77/NR51=$bb/NR52=$8b, clear state); in two-player plays sfx `$25`; starts queued sfx (`$c88c` bit 7)
  and music (`$c88d` bit 7); calls `TickChannelTimers` for each active channel; jumps `UpdateSoundHardware`.
  `0:071b` sets `wSoundStatus=$83` (enable + reset request) — cross-lane, sound-related.

### Channel state (c = 1..8; music 1–4, sfx 5–8)
- Channel struct `$c7fc+4c` (= `$c800+4(c-1)` music, `$c810+4(c-1)` sfx): {pointer-array ptr lo/hi,
  opcode-stream ptr lo/hi}. `FetchSoundPointer` reads the array ptr (+0/+1), fetches the next word into
  +2/+3; `ExecSoundCommands` then reads opcodes from +2/+3 and `AdvanceSoundStream` writes the advanced
  opcode ptr back there.
- Pitch block `$c818+8c` (= `$c820+8(c-1)`), 8 bytes: {bend-sequence ptr lo/hi (+0/+1), bend tick counter
  (+2), bend index (+3), base freq lo (+4), freq hi = instrument<<4 | freqhi&$0f (+5), duty/bend byte (+6),
  envelope index (+7)}.
- `SetChannelNote` adds per-channel transpose (`$c870+2(c-1)`) to the note frequency and stamps the
  instrument nibble; stores the note's **duration** byte to `$ffca+c`; if flags bit 1, loads the instrument
  record's duty byte into block+6 and resets envelope index.
- `TickChannelTimers` decrements the note duration (`$ffca+c`); at 0 it sets flags bits 0–1 and runs
  `ExecSoundCommands`. Otherwise it decrements the envelope timer (`$c868+(c-1)`, `$ff`=off); at 0 it shifts
  block+6 right, increments envelope index (block+7), and sets flags bit 1 (retrigger) until index ≥ 4.
- Flags `$c87f+c` (= `$c880+(c-1)`): bit 0 note active, bit 1 retrigger this frame, bits 2–3 panning.
  `UpdateSound` clears bits 0–1 each frame before ticking.

### Sequence format (three levels)
1. `SoundIdTable` `$4d24`, **41 records × 9 bytes** ($4d24–$4e94): byte 0 priority + 4 word pointers
   (`$ffff` = channel unused). Music and sfx share this table; sfx just skips byte 0 (sfx base `$4d25`).
2. Each pointer → a **pointer array**: a list of word pointers to opcode streams, terminated by `$ffXX`
   where XX is an end code (`$80` = loop current id, `$00–$7f` = chain to that id, else stop). `FetchSoundPointer`
   walks these. Verified: id 0 music array `$4a4b` = {`$4b2d`, `$ff81`}; sfx `$24` array `$5196` = {`$5262`, `$ff80`}.
3. Each pointer → an **opcode stream**: `$00–$7f` = note (2 bytes: note index + duration); `$80–$fe` =
   command; `$ff` = end of stream (return to pointer array, or pop a `$C5` call).

### Command set (opcode high nibble → handler via `$4432` table; index = 2*(opcode>>4))
- `$8n` `HandleSoundCmd8`: n0 retrigger + new duration; n1 envelope retrigger; n2 exit noise mode; n3 define
  noise volume pattern (expands one byte into 8 entries at `$ce8b`).
- `$9n` `HandleSoundCmd9`: set instrument n.
- `$An` `HandleSoundCmdA`: define instrument n (copy 10 bytes → `$ce00+n*16`).
- `$Bn` `HandleSoundCmdB`: set frequency directly (n = freq hi; next bytes freq lo + duration).
- `$Cn` `HandleSoundCmdC` → sub-table `$4450`: C0 master volume (`$c888`); C1 bend index; C2 counted loop;
  C3 loop-forever; C4 loop end; C5 call sub-stream; C6/C7 nop. Loop records `{count,flag,ptr}` at
  `$cd80+16c+4*depth` (depth `$ffdb+c`); call return ptrs at `$c890+4c` (depth `$ffd3+c`).
- `$Dn`/`$En` `HandleSoundCmdD`: set pitch-bend index (block+3).
- Noise mode (`$ce7f+c` ≠ 0): opcodes `$00–$df` select a timbre from `NoiseTimbreTable` (`$4991`, indexed
  opcode>>3); `$e0–$e7` take the next byte as raw NR43; `$f8` exits noise mode.

### Hardware write
`UpdateSoundHardware` `2:4687` (probed with a forced active ch1): for each active channel calls
`ApplyPitchBend` (modulates freq by a bend delta sequence; shift amount from `PitchBendShiftTable` `$4989`),
writes NR13/NR14; if flags bit 1, full retrigger from the instrument record at `$ce00+instrument*16`
(record[0] duty→NR11, [1] sweep→NR10, envelope table[2*index]→NR12, [2*index+1]→envelope timer). Probe
output: NR10=$00, NR12=$f0, NR13=$2c, NR14=$80 (trigger). Builds a NR51 panning shadow in `$ffe7` and gives
newly-active channels a silent trigger. NR50/51/52 are written only at `.resetAll`.

### Tables (offsets / counts) — see build/b3/tables-decoded.txt
- `PitchBendShiftTable` `$4989`, 8 bytes.
- `NoiseTimbreTable` `$4991`, 28 bytes used.
- `NoteFrequencyTable` `$49b1`, **77 words** ($49b1–$4a4a): idx 0–11 = 0, idx 12–76 = C2..E7.
- `SoundIdTable` `$4d24`, **41 × 9 bytes** ($4d24–$4e94).
- Sequence data (pointer arrays + opcode streams) fills `$4a4b–$580a`.
- `SoundChannelBitMasks` `$428d` (8 bytes), `SoundChannelEnvelopeRegs` `$4295` (4 bytes).
- Jump tables embedded in code: `$4432` (7 command handlers), `$4450` (8 C-subhandlers).

## RAM proposals (DEF lines for src/constants.inc)

```
DEF wSoundMasterVolume  EQU $c888 ; NR50 shadow; set at reset ($77) and by cmd $C0
DEF wSoundStatus        EQU $c88b ; bit7 = reset request; bits0-1 gate sfx/music clear; $83 = enable+reset
DEF wSfxCurrentId       EQU $c88c ; current sfx id; bit7 = pending/loop
DEF wMusicCurrentId     EQU $c88d ; current song id; bit7 = pending/loop
DEF wSoundActiveChannels EQU $c88e ; bits7-4 music ch1-4; bits3-0 sfx ch1-4
DEF wMusicChannels      EQU $c800 ; 4 structs x4 bytes {pointer-array ptr, opcode-stream ptr}
DEF wSfxChannels        EQU $c810 ; 4 structs x4 bytes
DEF wSoundPitchBlocks   EQU $c820 ; 8 blocks x8 bytes {bend ptr, bend ctr, bend idx, freq lo, freq hi, duty, env idx}
DEF wSoundInstrument    EQU $c860 ; 8 bytes; instrument select per channel ($c85f+c)
DEF wSoundEnvelopeTimer EQU $c868 ; 8 bytes; envelope step timer per channel ($c867+c); $ff = off
DEF wSoundTranspose     EQU $c870 ; 8 x2 bytes; per-channel pitch offset added to note freq; cleared at reset
DEF wSoundChannelFlags  EQU $c880 ; 8 bytes ($c87f+c); bit0 note active, bit1 retrigger, bits2-3 panning
DEF wSoundCallStack     EQU $c890 ; 8 x2 bytes; $C5 call return ptrs ($c88c+4c)
DEF wSoundLoopStack     EQU $cd80 ; 8 x16 bytes; loop records {count,flag,ptr} ($cd70+16c)
DEF wSoundInstruments   EQU $ce00 ; 16-byte instrument records (cmd $An); $ce80+ reused for noise state
DEF wNoisePattern       EQU $ce8b ; 8 bytes; noise volume pattern (cmd $83)
DEF wNoiseMode          EQU $ce94 ; current noise-mode opcode byte
DEF wSfxQueuedId        EQU $d1f5 ; queued sfx id (already known to integrator)
DEF hSoundNoteDuration  EQU $ffcb ; 8 bytes ($ffca+c); note duration counter; dec by TickChannelTimers
DEF hSoundCallDepth     EQU $ffd3 ; 8 bytes ($ffd2+c); $C5 call depth
DEF hSoundLoopDepth     EQU $ffdb ; 8 bytes ($ffda+c); loop depth
DEF hMusicPriority      EQU $ffe3 ; 4 bytes; per-channel music priority
DEF hSoundPanning       EQU $ffe7 ; NR51 panning shadow
```
Scratch HRAM `$ffc0–$ffc6` (pitch), `$ffc8` (duration), `$ffc9/$ffca` (freq lo/hi) are transient — left unnamed.

## Evidence / probes
- `probe.py 2:40d3 --force --regs a=01`: sfx id 1 → noise ch only; `$c88c`=01, `$d1f5`=01, `$c88e` low nibble
  $01; opcode ptr `$4bcd` fetched. Confirms StartSfx + pointer-array format.
- `probe.py 2:4151 --force --regs a=00`: song 0 priority $64 → `$ffe6`; `$c88e` bit7; opcode ptr `$4b2d`.
  Confirms StartMusic + priority mechanism + shared id table.
- `probe.py 2:4687 --force` with forced ch1 state: NR10=$00 NR12=$f0 NR13=$2c NR14=$80. Confirms
  UpdateSoundHardware writes the sound registers (entries themselves do not).
- Static read of all 20 sound routines + decoded tables (`build/b3/tables-decoded.txt`).

## Left unnamed (and why)
- **~40 creature-AI behavior handlers** ($5884, $58a3, $590c, $5985, $59f4, $5a25, $5a52, $5aa3, $5afc,
  $5b98, $5bae, $5bc5, $5c21, $5c75, $5cab, $5cd7, $5cfd, $5d6c, $5d93, $5da8, $5dd9, $5e11, $5e9b, $5ec4,
  $5eda, $5f00, plus combat helpers $5f7a, $5fbf, $5fd2, $5ffe, $607a, $60a0, $6127, $618e, $61ad, $6239,
  $641f, $6489): per-type creature behaviors dispatched by `$65bb`. **Cross-lane B4.** They need creature-type
  context and combat probing to name truly; a generic guess risks a wrong name. The dispatch table is decoded
  in `build/b3/tables-decoded.txt` to hand off to B4.
- `2:5d14` (bare `ret`) and `2:5d15` (3 insns, unreached): trivial/ambiguous shared returns; no clear meaning.
- Sound-side: none — all 20 named.

## Open questions / integrator decisions
1. **Pitch-bend table overlap:** `ApplyPitchBend` reads a bend-sequence pointer table at `$4400+2*index`,
   but `$4400` is traced **code** (inside ExecSoundCommands), not data. Either bend is never enabled with a
   valid index in practice, or this is a latent bug. I named `ApplyPitchBend` by its clear mechanism but did
   **not** propose a data label at `$4400`. Mark the bend path `unverified` until probed with a real bend.
2. **Data-block splitting:** `PitchBendShiftTable`/`NoiseTimbreTable`/`NoteFrequencyTable`/`SoundIdTable` all
   live inside the single `4989.bin` INCBIN ($4989–$580a). Applying these data labels requires splitting that
   block in `data.csv` (integrator action). The sequence region $4a4b–$580a is heterogeneous (arrays+streams);
   I left it as one block rather than inventing a single noun.
3. **C3 loop-forever:** static read says `$C3` loops forever (count overwritten with 1 each pass). Not probed;
   marked `unverified`.
4. **NR51 panning** is computed into `$ffe7` each frame but rNR51 is only written at reset ($bb). Possibly
   vestigial; noted, not resolved.
5. **Cross-lane names:** the 15 AI infrastructure names and `LcdBlinkDelayLoop` ($4000) and `0:071b`
   (EnableSound, not proposed — bank 0) are flagged cross-lane; integrator should reconcile with B4/B7 to avoid
   duplicate names. `PlayMusicSaveRegs`/`StartSfx`/`StartMusic` are deliberately distinct from the bank-0
   `PlayMusic`/`PlaySfx` trampoline names (tracer rejects duplicates).
6. **StepLfsr comment** in labels.csv is wrong (see above) — integrator to fix.
