INCLUDE "src/hardware.inc"
INCLUDE "src/constants.inc"

SECTION "bank05", ROMX[$4000], BANK[5]

D_05_4000::
    INCBIN "assets/bank_05/4000.bin"
D_05_744b::
    INCBIN "assets/bank_05/744b.bin"
D_05_7c4b::
    INCBIN "assets/bank_05/7c4b.bin"
