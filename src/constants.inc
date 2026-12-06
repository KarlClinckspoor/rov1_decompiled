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
