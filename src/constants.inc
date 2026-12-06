; RAM variables, named from their use (at least two uses each; see docs/LESSONS.md).
DEF wTwoPlayer      EQU $c511   ; non-zero in the two-player game: areas come from bank 6
DEF wDmaInhibit     EQU $c522   ; 1: VBlankHandler skips the OAM DMA
DEF wBitsLeft       EQU $c502   ; ReadMapBits: bits left in hBitBuffer
DEF wWarps          EQU $c560   ; warp list: (cell, area) pairs, 0-terminated
DEF wObjects        EQU $c5c0   ; object list: (cell, type | $80) pairs
DEF wAreaMap        EQU $c600   ; the current area: 16 x 16 cells, row-major
DEF wAreaRecords    EQU $c750   ; 5-byte records from the area header
DEF wSavedAreaMap   EQU $ca00   ; the previous area's map, restored when EnterArea reloads the same area
DEF wAreaId         EQU $d12f   ; current area
DEF wAreaSet        EQU $d13e   ; 0 or 1: which set of areas wAreaId indexes
DEF hPlayerCell     EQU $ff91   ; the cell the player stands on (row in the high nibble, column in the low)
DEF hLfsr0          EQU $ff92   ; 32-bit LFSR state, low byte first (Random returns the pre-shift low byte)
DEF hLfsr1          EQU $ff93
DEF hLfsr2          EQU $ff94
DEF hLfsr3          EQU $ff95
DEF wEventQueueWrite EQU $c519  ; ring buffer write index (QueueEventByte, the serial RX pump)
DEF wEventQueueRead EQU $c51a   ; ring buffer read index (StatHandler, the two-player loop)
DEF wRecordsSwapped EQU $c51c   ; flipped by SwapPlayerAndPartner
DEF wJoyTx          EQU $c53f   ; joypad byte sent over the link (ReadJoypad; bit 3 always set)
DEF wPlayerRecord   EQU $d100   ; 64-byte player record: inventory, stats (swapped with wPartnerRecord in 2P)
DEF wPartnerRecord  EQU $d140   ; the other player's record in a two-player game
DEF wHp             EQU $d127   ; current HP
DEF wHpMax          EQU $d128   ; max HP
DEF wMp             EQU $d129   ; current MP
DEF wMpMax          EQU $d12a   ; max MP
DEF wEventQueue     EQU $cc00   ; 256-byte event ring buffer (indices wEventQueueWrite/wEventQueueRead)
DEF wLinkRole       EQU $c510   ; $81 master (internal clock) / $80 slave (external clock)
DEF wLinkRxFlag     EQU $c512   ; boot/negotiation: a serial byte arrived
DEF wLinkRxByte     EQU $c514   ; last received serial byte
DEF wLinkRxRearm    EQU $c515   ; non-zero: boot RX handler skips the SB=0 re-arm
DEF wAreaSyncPending EQU $c517  ; EnterArea sets $ff; the master sends $FB then clears it
DEF wLinkCmdByte    EQU $c518   ; master: last command byte (polled for $CC/$CE)
DEF wScrollDir      EQU $c51d   ; scroll direction bits (source of the $E0 commands)
DEF wDialogState    EQU $c507   ; $ff idle, 0..3 dialog stages
DEF wTalkRecord     EQU $c50b   ; talk record id being shown
DEF wTalkCell       EQU $c535   ; talk target cell
DEF wActivePlayer   EQU $c533   ; active-player mask ($A0 commands)
DEF wTransitionState EQU $c537  ; 0 normal, 6 partner transition, $f0 hidden, bit 1 partner fallen
DEF wLinkInhibit    EQU $c53e   ; non-zero: stop TX pump, slave RX enqueue and the queue-drain wait
DEF wLinkBulkRx     EQU $c553   ; non-zero: slave enqueues every byte during the $FB transfer
DEF wLinkCooldown   EQU $c7e4   ; 30-frame request cooldown (LinkRequestRecordExchange)
DEF wPartnerFallen  EQU $c7e6   ; partner has fallen (wait-screen text)
DEF wSfxMute        EQU $c7ea   ; non-zero mutes sfx (set in two-player)
DEF wSoundMasterVolume EQU $c888 ; NR50 shadow; $77 at reset, set by cmd $C0
DEF wSoundStatus    EQU $c88b   ; bit 7 reset request; $83 = enable + reset
DEF wSfxCurrentId   EQU $c88c   ; current sfx id; bit 7 pending/loop
DEF wMusicCurrentId EQU $c88d   ; current song id; bit 7 pending/loop
DEF wSoundActiveChannels EQU $c88e ; bits 7-4 music ch 1-4; bits 3-0 sfx ch 1-4
DEF wMusicChannels  EQU $c800   ; 4 structs x 4 bytes {pointer-array ptr, opcode-stream ptr}
DEF wSfxChannels    EQU $c810   ; 4 structs x 4 bytes
DEF wSoundPitchBlocks EQU $c820 ; 8 blocks x 8 bytes {bend ptr, bend ctr, bend idx, freq lo, freq hi, duty, env idx}
DEF wSoundInstrument EQU $c860  ; 8 bytes; instrument select per channel
DEF wSoundEnvelopeTimer EQU $c868 ; 8 bytes; envelope step timer per channel; $ff = off
DEF wSoundTranspose EQU $c870   ; 8 x 2 bytes; per-channel pitch offset added to the note frequency
DEF wSoundChannelFlags EQU $c880 ; 8 bytes; bit 0 note active, bit 1 retrigger, bits 2-3 panning
DEF wSoundCallStack EQU $c890   ; 8 x 2 bytes; $C5 call return pointers
DEF wSoundLoopStack EQU $cd80   ; 8 x 16 bytes; loop records {count, flag, ptr}
DEF wSoundInstruments EQU $ce00 ; 16-byte instrument records (cmd $An)
DEF wNoisePattern   EQU $ce8b   ; 8 bytes; noise volume pattern (cmd $83)
DEF wNoiseMode      EQU $ce94   ; current noise-mode opcode byte
DEF wSfxQueuedId    EQU $d1f5   ; queued sfx id (PlayQueuedSfx)
DEF wPartnerStartX  EQU $d16d   ; partner initial scroll X (negotiation -> EnterArea)
DEF wPartnerStartY  EQU $d16e   ; partner initial scroll Y
DEF hSoundNoteDuration EQU $ffcb ; 8 bytes; note duration counter, dec by TickChannelTimers
DEF hSoundCallDepth EQU $ffd3   ; 8 bytes; $C5 call depth
DEF hSoundLoopDepth EQU $ffdb   ; 8 bytes; loop depth
DEF hMusicPriority  EQU $ffe3   ; 4 bytes; per-channel music priority
DEF hSoundPanning   EQU $ffe7   ; NR51 panning shadow
DEF hVBlankFlag     EQU $ff8e   ; set by VBlankHandler, cleared by WaitLY145
DEF hBitBuffer      EQU $ff8f   ; ReadMapBits' byte buffer (also used elsewhere as a parameter)
DEF hSlotGfx        EQU $ffa0   ; 16 metatile slots: the graphic each slot holds in this area
DEF hBitMasks        EQU $ffb0   ; 8 masks $80..$01 used by GenerateRotatedTile
DEF hJoyEdge         EQU $ff8d   ; newly-pressed joypad bits = (prev hJoyLatch ^ raw) & raw
DEF hJoyHeld         EQU $ff8c   ; buttons held this frame, masked by wJoyIgnore (ReadJoypad)
DEF hJoyLatch        EQU $ff8c   ; latched joypad: directions live, A/B latched via wJoyBtnLatch (ReadJoypad + main loop)
DEF hJoyNew          EQU $ff8d   ; buttons newly pressed this frame (ReadJoypad)
DEF wAbyssFlag       EQU $c7d3   ; in the Abyss (passability/enter changes)
DEF wAdjacentPersonSlot EQU $c528 ; slot offset+1 of the talkable person adjacent in facing dir
DEF wAItemCooldown   EQU $d139   ; A-item reuse cooldown
DEF wAItem           EQU $d126   ; equipped A item ($ff empty)
DEF wAItemProjectile EQU $d137   ; A-item projectile record ref+1
DEF wAnim24Frame      EQU $c54b ; graphic 24 frame counter
DEF wAnim24Slot       EQU $c54c ; graphic 24 slot
DEF wAnim36Frame      EQU $c55a ; graphic 36 frame counter (skips 3)
DEF wAnim36Slot       EQU $c55b ; graphic 36 slot (whirlpool/teleporter)
DEF wAreasEntered     EQU $d182 ; BCD count of distinct areas entered
DEF wArmor           EQU $d134   ; equipped armor item id (UpdateDefenseFromArmor)
DEF wArrow25Slot      EQU $c7d8 ; graphic 25 slot (arrow floor)
DEF wArrow26Slot      EQU $c7d9 ; graphic 26 slot
DEF wArrow27Slot      EQU $c7da ; graphic 27 slot
DEF wArrow28Slot      EQU $c7db ; graphic 28 slot
DEF wBItemCooldown   EQU $d138   ; B-item reuse cooldown (UpdateFrameCounters)
DEF wBItem           EQU $d125   ; equipped B item ($ff empty)
DEF wBItemProjectile EQU $d136   ; B-item projectile record ref+1 (ExpireProjectileRefs)
DEF wBombCells       EQU $c7c0   ; 0-terminated list of bombable $3c cells (FindBombableCells)
DEF wBombTimer       EQU $c7d2   ; bomb active timer (UseBombItem)
DEF wBootCount       EQU $d1f2   ; incremented every boot, saved to RAM
DEF wChampion        EQU $d133   ; champion id (player sprite frame base)
DEF wCreatureCount   EQU $c526   ; number of creature slots used (SpawnCreatures)
DEF wCreatureSlots   EQU $d000   ; 16 creature slots x 16 bytes (see notes 2)
DEF wCreatureTargets EQU $cd00   ; 16 x (col,row) creature facing cells (ResolveCombatHits)
DEF wCurAreaEncoded   EQU $c50f ; current area id | set<<7 (copied to $c500 on enter)
DEF wDamageCellFlag  EQU $c51f   ; damage applies to the swapped record (HandleDamageCell)
DEF wDeathCount      EQU $c7dc   ; player deaths (2P game over at 2)
DEF wDeathFlag       EQU $c7e0   ; player death in progress
DEF wDefense         EQU $d124   ; damage reduction: high nibble = eighths reduced (ReduceDamageByDefense)
DEF wDexterity       EQU $d123   ; Dexterity, BCD (drives speed; status "DX")
DEF wDifficulty      EQU $d1f3   ; 0 Easy / 1 Medium / 2 Hard (SelectDifficulty)
DEF wDungeonArea     EQU $d12b   ; area saved when entering a dungeon title card
DEF wDungeonCell     EQU $d12c   ; cell saved at dungeon entrance
DEF wDungeonSet      EQU $d13f   ; set saved at dungeon entrance
DEF wFishingCell     EQU $c53c   ; cell of the fishing bobber (UseFishingRod)
DEF wFloorItems      EQU $c5b0   ; 16 floor-item slots; cell bit7 set = $80|slot
DEF wFrameCounter    EQU $c503   ; frame counter mod 32 (animation phase; UpdateFrameCounters)
DEF wGameCompleted   EQU $c7e3   ; 0 alive; $36 two-player win sent; $ff triggers the ending
DEF wGfx3CCellList    EQU $c7c0 ; 0-terminated list of graphic-$3C cells (rebuilt by 1:5187)
DEF wGold            EQU $d120   ; gold coins, BCD (DrawGoldHud)
DEF wHighScores1P    EQU $d192   ; 8 entries of 6 bytes, one-player high scores
DEF wHighScores2P    EQU $d1c2   ; 8 entries of 6 bytes, two-player high scores
DEF wIntelligence    EQU $d122   ; Intelligence, BCD (drives maxMP; status "IQ")
DEF wInvincibilityTimer EQU $c7d4 ; player post-hit invincibility frames ($24)
DEF wJoyBtnLatch     EQU $c52b   ; latched A/B button bits carried between frames
DEF wJoyHoldMask     EQU $c525   ; direction bits consumed by the current cell step; cleared on release
DEF wJoyIgnore       EQU $c525   ; buttons to ignore until released (ReadJoypad / WaitJoyRelease)
DEF wLastDir         EQU $c533   ; (see wActivePlayer) facing bits 7/6/5/4 = down/up/left/right
DEF wLinkRx          EQU $c514   ; last serial byte received
DEF wMoveSpeed       EQU $d132   ; player speed, pixels/frame in 1/256 units (init $40; +$33 per speed rune)
DEF wMoveStartCell   EQU $c523   ; player cell saved at move start (RestorePlayerCellSave)
DEF wMusicRequest    EQU $c88b   ; queued song id, drained by PlayQueuedMusic
DEF wNextOamIndex    EQU $c539   ; next free OAM sprite index for creature allocation
DEF wOamSpriteGfx    EQU $c580   ; 16 bytes: sprite graphic per OAM slot (AwardKillScore)
DEF wObjectTableSel   EQU $c509 ; 0 = list A, nonzero = list B (creature/placed-tile template table)
DEF wObjTableByHeader EQU $c55c ; area header bit 3: object table select for trigger-placed objects
DEF wPartnerInvincibility EQU $c7d5 ; partner post-hit invincibility (2P)
DEF wPartnerScore    EQU $d188   ; partner's 3-byte BCD score (2P)
DEF wPlacedTileSlots  EQU $c5b0 ; 16 entries: metatile graphic per placed-tile slot ($ff = free)
DEF wPlayerBlinkAttr EQU $d13b   ; player sprite attr saved for blink
DEF wPlayerBlinkTile EQU $d13a   ; player sprite tile saved for damage blink
DEF wPlayerBlinkTimer EQU $d13c  ; player blink countdown
DEF wPrevAreaEncoded  EQU $c500 ; area id | set<<7 of the area just left (restore-on-return key)
DEF wProjectileMpCost EQU $c542  ; MP cost flag for the current projectile
DEF wProjectileRecords EQU $d300 ; 32 projectile records x 8 bytes
DEF wProjectileSprite EQU $c543  ; projectile sprite/behavior id
DEF wProjectileTargets EQU $cd20 ; 32 x (col,row) projectile cells
DEF wProjectileType  EQU $c545   ; current projectile/spell type (FireProjectile)
DEF wProjectileTypes EQU $c7a0   ; projectile type per record (index = record/8)
DEF wPushTimer       EQU $d13d   ; boulder-push animation countdown ($10)
DEF wReturnArea      EQU $d130   ; door return area ($ff none)
DEF wReturnCell      EQU $d131   ; door return cell
DEF wRuneFlags        EQU $d135 ; bitmask of the 8 runes recovered (one bit each; NOT a plain count)
DEF wRunes           EQU $d135   ; bitmask of the eight runes recovered
DEF wSavedScx        EQU $d12d   ; saved SCX (respawn/scroll restore)
DEF wSavedScy        EQU $d12e   ; saved SCY
DEF wSavedWaterCell   EQU $c53c ; cell to restore to water $0B (set by the MP-cost interaction at 0:3cba)
DEF wScoreEntry      EQU $d180   ; 6 bytes: 3-byte BCD score + 3 initials of the current game
DEF wScore           EQU $d182   ; 3-byte BCD score (AddScoreBcd)
DEF wScrollFillTile   EQU $c53b ; tile base (marked slot*4) of the background fill metatile
DEF wScrollSaveX     EQU $c521   ; saved SCX (SaveScrollLcdOff / RestoreScrollLcdOn)
DEF wScrollSaveY     EQU $c520   ; saved SCY
DEF wScrollStepFlag  EQU $c548   ; 1 = scroll a second pixel this frame
DEF wSpawnHpAccum    EQU $c7e2   ; cumulative HP of creatures spawned this area (snapshot in slot byte6)
DEF wSpeedAccum      EQU $c546   ; speed accumulator; carry -> wScrollStepFlag
DEF wSpriteAnimIdx   EQU $c504   ; sparkle/skull animation frame index (death + title)
DEF wSpriteFlashTable EQU $c590  ; 16 x (timer, OAM attr offset) palette flashes
DEF wSpriteSetCount   EQU $c539 ; number of loaded creature sprite sets
DEF wSpriteSetTable   EQU $c580 ; 16 entries: sprite byte (frame bit cleared) per loaded set
DEF wStrength        EQU $d121   ; Strength, BCD (drives maxHP; status "ST")
DEF wSummonTimer     EQU $c55e   ; summon duration/MP (UseSummonItem)
DEF wTextWidth       EQU $c50d   ; PrintString line-wrap width ($18 screens / $16 game / $13 ending)
DEF wTileOut         EQU $d200   ; 64-byte output tile of GenerateRotatedTile
DEF wTileScratch     EQU $d240   ; 64-byte source tile for GenerateRotatedTile
DEF wTitleCycle      EQU $c548   ; attract-loop cycle counter
DEF wVisitedAreas    EQU $d140   ; 1P visited-area bitmap (overlaps wPartnerRecord in 2P; 2P uses $cd40)
DEF wWarpCooldown    EQU $c7e5   ; frames before warp cells re-trigger (FindWarpAtPlayerCell)
DEF wWater0BFrame     EQU $c52f ; water 0B animation frame counter (0-3)
DEF wWater0BSlot      EQU $c53a ; graphic 0B slot (water)
DEF wWater0DFrame     EQU $c549 ; water 0D frame counter
DEF wWater0DSlot      EQU $c54a ; graphic 0D slot
DEF wWaterWalkTimer  EQU $c53d   ; frames the player may pass water $0b (UseWaterWalkItem, likely)
DEF wBoulderContactFlag  EQU $c7d6 ; AiBoulder sets $ff; CheckCellForSpawn sets 1 on player contact; AiBoulder then melees
DEF wCreatureOnlyGraphic EQU $c50e ; if nonzero, creature passes ONLY this graphic (& $3f); $40 boulder track, $0b water
DEF wCreaturePassGraphic EQU $c536 ; cell graphic the moving creature may pass (CheckCellPassability); per-AI ($0b water, $1d web)
DEF wCreatureTriggerFlag EQU $c54d ; AI type bit7; gates ApplyTriggers in ApplyCreatureVelocity
DEF wForcedTargetCell    EQU $c55d ; overrides creature chase target (PlaceFloorItem/MainLoop/EnterArea write; StepTowardTarget reads)
