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
DEF hVBlankFlag     EQU $ff8e   ; set by VBlankHandler, cleared by WaitLY145
DEF hBitBuffer      EQU $ff8f   ; ReadMapBits' byte buffer (also used elsewhere as a parameter)
DEF hSlotGfx        EQU $ffa0   ; 16 metatile slots: the graphic each slot holds in this area
