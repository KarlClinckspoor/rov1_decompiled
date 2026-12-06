INCLUDE "src/hardware.inc"
INCLUDE "src/constants.inc"

SECTION "bank04", ROMX[$4000], BANK[4]

D_04_4000::
    INCBIN "assets/bank_04/4000.bin"
AreaLengthsSet0::  ; length in bytes of each area of set 0 (areas packed from 4:$4000)
    INCBIN "assets/bank_04/69a4_AreaLengthsSet0.bin"
TalkPointerTable::  ; 30 words: talk id -> record (ids < $12 bank 4
    INCBIN "assets/bank_04/69f9_TalkPointerTable.bin"
TalkDictionary::  ; zero-terminated words for control codes $05-$12 (FORMATS 6)
    INCBIN "assets/bank_04/6a35_TalkDictionary.bin"
