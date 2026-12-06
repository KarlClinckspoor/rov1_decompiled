# B5 — screens (title, menus, status, death, ending, high scores)

Scope: banks 3 and 7 plus the screen helpers of bank 0. Method: read `src/bank_03.asm` /
`src/bank_07.asm` and the bank-0 helpers, decoded the screen text blocks (`assets/bank_0N/*.bin`),
and verified each state in the emulator (`tools/emu.py` intro route + `tools/probe.py --force`).
Screenshots in `build/b5/`: `frame_0400` (attract castle), `champion` (4 portraits, Shamino boxed),
`frame_1000` (initials AAA), `frame_1400` (Select Difficulty), `status` (start screen),
`ending`, `death` (skull), `shrine`, `dungeoncard` (cavern approach), `scores`.

## Screen state machine (for docs/ENGINE.md)

There is no single "screen id" byte. The flow is a chain of calls from boot, and each screen is a
self-contained routine that saves the map screen, draws, waits for input, and restores:

- `Start` (0:$1ae2) -> `InitGame` (3:$7008). Init clears WRAM, installs the serial handler at $c550
  and the OAM DMA at $ff80, seeds the LFSR, runs `LinkHandshake` (3:$7a4d), `LoadSaveOrClear`
  (3:$78ad), saves the boot count, then **always** runs `RunTitleAttract` (0:$073e -> 7:$4445).
- The attract loop exits on any button. Back in `InitGame`, the saved checksum flags decide:
  invalid save -> `StartNewGame` (3:$7555); valid save -> `TitleContinueMenu` (3:$7515)
  ("Journey Onward" = continue, "Begin a New Game" = restart). Two-player always restarts.
- `StartNewGame` runs, in order: `SelectChampion` (3:$78f2) -> initials entry (inline) ->
  `SelectDifficulty` (3:$7a91) -> intro text (D_03_7e53). Verified frame route: champion ~879,
  initials ~940, difficulty ~1300, intro ~1660, overworld ~2020.
- In game, Start opens `ShowStatusScreen` (0:$0f3a) which falls into `SetStatusCursor` (0:$10ab) /
  `StatusInputLoop` (0:$10d6); Start again closes it via `CloseStatusScreen` (0:$1106).
- Death: `ShowDeathTrampoline` (0:$17d8) -> `ShowDeathScreen` (7:$4276), guarded by `$c7e3 = 0`.
  The game-over/score path is `GameOverSaveScore` (3:$6f09), reached from 0:$0708 (two-player loop).
- Shrine: `ShowShrineTrampoline` (0:$3f9c, B = shrine index) -> `ShowShrine` (7:$4000).
- Dungeon entry: `ShowDungeonEntrance` (7:$4602), name card then `.EntranceCutscene` (7:$4620).
- Ending: `ShowEndingTrampoline` (0:$19cd) or the main loop 0:$1e6f -> `ShowEnding` (7:$4a2a);
  `ShowCredits` (7:$47d6) scrolls the friends/foes pages.

The common save/restore pair is `SaveScrollLcdOff` (7:$41e3) / `RestoreScrollLcdOn` (7:$437b)
(scroll saved in $c521/$c520), plus `RestoreGameScreen` (0:$035e) which restores VRAM tiles from
$d800/$d700/$d500/$d400 and the shadow OAM from $d200. `WaitFramesOrButton` (0:$184a) and
`WaitFramesOrButtonMusic` (0:$185e) are the timed "press any button to skip" waits.

Text width / mode byte: `$c50d` is the PrintString line-wrap width ($18 on screens, $16 in game,
$13 in the ending), not a screen selector. `$ff8f` (hBitBuffer) doubles as the progress-string
index for champion descriptions and dungeon names.

## Save format (MBC2 RAM $a000-$a1ff)

`SaveGameToRam` (0:$06de) and `LoadSaveRam` (3:$74da) are exact mirrors. 254 bytes $d100-$d1fd are
stored as **nibble pairs** (low nibble first, `StoreNibblePair` 0:$242d / `ReadSaveNibblePair`
3:$7509), i.e. 508 bytes, followed by a 2-byte rolling checksum (D = rol(D xor byte), E = sum),
also as nibble pairs = 512 bytes total, exactly the MBC2 RAM. RAM is enabled with $0a at $0000 and
disabled after. The saved range covers: player record $d100-$d13f, partner $d140-$d17f, current
score entry $d180-$d185, other-player score $d186-$d18b, 1P high-score table $d192-$d1c1, 2P table
$d1c2-$d1f1, boot count $d1f2, difficulty $d1f3. `LoadSaveOrClear` (3:$78ad) clears $d100-$d1ff on
a bad checksum and returns $ff for a valid-but-dead save (HP and $d121 both 0).
`SaveGameIfOnePlayer` (0:$2425) gates saving to one-player; it is called from the warp code
(0:$22a3) and the main loop (0:$1e6f), so saving happens on area changes, not only at quit.

## High scores

`ShowHighScores` (3:$6e90): A=0 -> "One Player" from $d192 (current entry $d180 merged in first),
A!=0 -> "Two Player" from $d1c2. `SortHighScores` (3:$7801) bubble-sorts 8 entries of 6 bytes
(3-byte BCD score + 3 initials) descending. `PrintScoreAndInitials` (3:$78e4) = `PrintBcd4`
(0:$06bd) + a literal '0' + `PrintInitials` (0:$1777), so the stored score is 4 BCD digits shown
with a trailing zero (5 digits). `ShowHighScoresBoth` (3:$6e89) shows 1P then, on timeout, 2P.

## Title graphics: rotated textures

`GenerateRotatedTile` (3:$73c2) builds a 64-byte tile by rotating the source at $d240: it reads two
coefficients from the **wave table** 3:$6449 ([A&$7f] and [(A+$20)&$7f]) and computes
u=(w1*x+w2*y+$400)>>7, v=(w2*x-w1*y+$400)>>7 over a 16x16 grid (x,y = -15..15 step 2) with
`MultiplySigned8` (3:$779d), sampling the source through hBitMasks ($ffb0-$ffb7). This is the same
128-byte table the sound driver uses as wave RAM (cross-lane B3). `StageRotatedTile` (3:$73a7)
stages the source + masks; `LoadTileWithRotations` (3:$74a8) emits one plain + three rotated tiles.
These produce the dithered castle/mountain backgrounds of the attract loop and shrine.

## RAM proposals (DEF lines for src/constants.inc)

DEF wChampion        EQU $d133   ; champion index 0-3 (3 = Shamino, the select default)
DEF wRunes           EQU $d135   ; bitmask of the eight runes recovered
DEF wDifficulty      EQU $d1f3   ; 0 Easy / 1 Medium / 2 Hard (SelectDifficulty)
DEF wScoreEntry      EQU $d180   ; 6 bytes: 3-byte BCD score + 3 initials of the current game
DEF wHighScores1P    EQU $d192   ; 8 entries of 6 bytes, one-player high scores
DEF wHighScores2P    EQU $d1c2   ; 8 entries of 6 bytes, two-player high scores
DEF wBootCount       EQU $d1f2   ; incremented every boot, saved to RAM
DEF wLinkRole        EQU $c510   ; $80 master / $81 slave in two-player
DEF wLinkRx          EQU $c514   ; last serial byte received
DEF wLinkRxFlag      EQU $c512   ; non-zero when a serial byte arrived
DEF wGameCompleted   EQU $c7e3   ; 0 alive; $36 two-player win sent; $ff triggers the ending
DEF wTextWidth       EQU $c50d   ; PrintString line-wrap width ($18 screens / $16 game / $13 ending)
DEF wMusicRequest    EQU $c88b   ; queued song id, drained by PlayQueuedMusic
DEF wTitleCycle      EQU $c548   ; attract-loop cycle counter
DEF hJoyHeld         EQU $ff8c   ; buttons held this frame, masked by wJoyIgnore (ReadJoypad)
DEF hJoyNew          EQU $ff8d   ; buttons newly pressed this frame (ReadJoypad)
DEF wJoyIgnore       EQU $c525   ; buttons to ignore until released (ReadJoypad / WaitJoyRelease)
DEF hBitMasks        EQU $ffb0   ; 8 masks $80..$01 used by GenerateRotatedTile
DEF wTileScratch     EQU $d240   ; 64-byte source tile for GenerateRotatedTile
DEF wTileOut         EQU $d200   ; 64-byte output tile of GenerateRotatedTile
DEF wScrollSaveX     EQU $c521   ; saved SCX (SaveScrollLcdOff / RestoreScrollLcdOn)
DEF wScrollSaveY     EQU $c520   ; saved SCY
DEF wSpriteAnimIdx   EQU $c504   ; sparkle/skull animation frame index (death + title)

Joypad bit layout as the game reads it (ReadJoypad 0:$0153): bit0=A, 1=B, 2=Select, 3=Start,
4=Right, 5=Left, 6=Up, 7=Down. Confirmed against the emulator's P1 model and the button routes.

## Evidence notes / non-obvious names

- `TitleContinueMenu` text D_03_7b1f = "Journey Onward / Begin a New Game" (NOT "Continue / Quit
  for now" — that phrase is a talk record, see open questions). Cursor rows $9c86/$9cc6; the
  returned A = L & $40 distinguishes the two rows.
- `SelectChampion` default wChampion=3 and the boxed rightmost portrait verified in
  `build/b5/champion.png`; description D_03_7c06 uses control $03 with hBitBuffer = champion+1.
- `SelectDifficulty` writes $d1f3 (watched: 0 -> 1 at frame 1300); cursor sprite at $9d2a+idx*$20.
- `ShowEnding` / `ShowDeathScreen` / `ShowShrine` / `ShowDungeonEntrance` verified by
  `probe.py --force --shot` (screenshots in build/b5/). The high-scores probe drew the text then
  restored the map, so its final shot is blank; the text blocks D_03_7b7f/7b9a confirm the screen.
- `ShowStatusScreen` (0:$0f3a) verified by the start-button screenshot (`build/b5/status.png`:
  portrait, ST/IQ/DX, S: score, inventory grid, B/A items).

## Left unnamed (and why)

- 0:$35e9 / 0:$35f6 — player-stat threshold math ($d134 -> $d124); meaning unclear, belongs to B4.
- 0:$079d — NOT a routine entry: it is the `ldh [rOBP1],a` inside 0:$0796 (the rov-dx fact
  "0:$079d LCD off" is approximate). Do not add a label here.
- 3:$735c OamDmaRoutine already named.
- The small sprite/BG shift helpers 7:$49be/49ca/49d6/49e2 are named generically by their effect;
  their exact credits choreography is not fully traced (low risk, they are leaf bit-movers).

## Open questions / integrator decisions

1. **7:$4602 is now a routine** (the integrator added a seed while I worked; `where.py` now says
   `code start; owner L_07_4602`, split from `L_07_45f4`'s `jp $ff80`). It contains BOTH the name
   card and the cutscene, so I name it `ShowDungeonEntrance` and propose 7:$4620 as a local marker
   `.EntranceCutscene` (a fallthrough point, not a branch target — drop it if the tracer rejects
   non-target locals). No static caller was found in banks 0/1/3; likely a bank-7 dispatch from the
   dungeon warp. Behavior verified by `probe.py 7:4602 --force --regs d=0 --shot`.
2. **"Continue / Quit for now"** (talk control $9e) was not located in banks 3/7; it is a talk
   record handled by the talk/print code (0:$126e / 0:$0255, lane B2). The title's own menu is
   "Journey Onward / Begin a New Game" (3:$7515). Saving is NOT tied to a quit menu: it happens in
   `SaveGameIfOnePlayer` on warps/main-loop. Flag for B2 to name the $9e menu handler.
3. `wHudCounter` ($d120, drawn by 0:$040f) meaning is uncertain (set to $30 for a new 1P game, 0 for
   2P, mutated by 0:$0b16). I named the drawer `DrawHudCounter` but did not propose a RAM name.
4. Cross-lane names proposed here: 3:$6ef1, 3:$7a3a, 3:$7a4d, 3:$7af3 (B6 link); 3:$6f09, 0:$1124,
   0:$3f06 (B4); 0:$3f56 (B6). The wave table 3:$6449 is shared with B3.
