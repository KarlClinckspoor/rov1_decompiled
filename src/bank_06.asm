INCLUDE "src/hardware.inc"
INCLUDE "src/constants.inc"

SECTION "bank06", ROMX[$4000], BANK[6]

D_06_4000::
    INCBIN "assets/bank_06/4000.bin"
CreatureGfx::  ; 16x16 sprite frames (64 bytes each) for sprite bytes with bit 6 clear
    INCBIN "assets/bank_06/6ad9_CreatureGfx.bin"
AreaLengthsTwoPlayer::  ; length in bytes of each area of the two-player set (areas packed from 6:$4000)
    INCBIN "assets/bank_06/7ad9_AreaLengthsTwoPlayer.bin"
TwoPlayerTalkRecords::  ; bank-6 talk records
    INCBIN "assets/bank_06/7b2a_TwoPlayerTalkRecords.bin"
