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
DEF hLfsr0          EQU $ff92   ; 32-bit shift register, low byte first (StepLfsr); no reader found yet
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
DEF hVBlankFlag     EQU $ff8e   ; set by VBlankHandler, cleared by WaitLY145
DEF hBitBuffer      EQU $ff8f   ; ReadMapBits' byte buffer (also used elsewhere as a parameter)
DEF hSlotGfx        EQU $ffa0   ; 16 metatile slots: the graphic each slot holds in this area
