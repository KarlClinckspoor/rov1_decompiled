INCLUDE "src/hardware.inc"
INCLUDE "src/constants.inc"

SECTION "bank05", ROMX[$4000], BANK[5]

D_05_4000::
    INCBIN "assets/bank_05/4000.bin"
D_05_744b::
    INCBIN "assets/bank_05/744b.bin"
AreaLengthsSet1::  ; length in bytes of each area of set 1 (areas packed from 5:$4000)
    INCBIN "assets/bank_05/7c4b_AreaLengthsSet1.bin"
