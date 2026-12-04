INCLUDE "src/hardware.inc"
INCLUDE "src/constants.inc"

SECTION "bank06", ROMX[$4000], BANK[6]

D_06_4000::
    INCBIN "assets/bank_06/4000.bin"
D_06_5a92::
    INCBIN "assets/bank_06/5a92.bin"
D_06_6ad9::
    INCBIN "assets/bank_06/6ad9.bin"
D_06_7359::
    INCBIN "assets/bank_06/7359.bin"
AreaLengthsTwoPlayer::  ; length in bytes of each area of the two-player set (areas packed from 6:$4000)
    INCBIN "assets/bank_06/7ad9_AreaLengthsTwoPlayer.bin"
