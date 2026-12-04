INCLUDE "src/hardware.inc"
INCLUDE "src/constants.inc"

SECTION "bank04", ROMX[$4000], BANK[4]

D_04_4000::
    INCBIN "assets/bank_04/4000.bin"
D_04_69a4::
    INCBIN "assets/bank_04/69a4.bin"
