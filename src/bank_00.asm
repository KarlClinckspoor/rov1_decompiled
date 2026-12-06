INCLUDE "src/hardware.inc"
INCLUDE "src/constants.inc"

SECTION "bank00", ROM0[$0000]

RstReset::  ; jp Start
    jp Start
    INCBIN "assets/bank_00/0003.bin"
VBlankVector::  ; jp VBlankHandler
    jp VBlankHandler
    INCBIN "assets/bank_00/0043.bin"
StatVector::  ; jp StatHandler
    jp StatHandler
    INCBIN "assets/bank_00/004b.bin"
TimerVector::  ; reti: the timer interrupt is not used
    reti
    INCBIN "assets/bank_00/0051.bin"
SerialVector::  ; jp to code in WRAM ($c550)
    jp $c550
    INCBIN "assets/bank_00/005b.bin"
JoypadVector::  ; reti: the joypad interrupt is not used
    reti
    INCBIN "assets/bank_00/0061.bin"
Entry::  ; nop; jp $0150 (then Start)
    nop
    jp .L_00_0150
    INCBIN "assets/bank_00/0104.bin"
.L_00_0150:
    jp Start
ReadJoypad::  ; read rP1 (both halves) into C: buttons low nibble
    ld a, $20
    ldh [rP1], a
    ldh a, [rP1]
    ldh a, [rP1]
    cpl
    and a, $0f
    swap a
    ld b, a
    ld a, $10
    ldh [rP1], a
    ldh a, [rP1]
    ldh a, [rP1]
    ldh a, [rP1]
    ldh a, [rP1]
    ldh a, [rP1]
    ldh a, [rP1]
    cpl
    and a, $0f
    or a, b
    ld c, a
    ldh a, [hJoyHeld]
    xor a, c
    and a, c
    ldh [hJoyEdge], a
    ld a, [wJoyHoldMask]
    cpl
    and a, c
    ldh [hJoyHeld], a
    or a, $08
    ld b, a
    ld a, [wLinkInhibit]
    or a, a
    jr z, .L_00_018e
    ld b, $00
.L_00_018e:
    ld a, b
    ld [wJoyTx], a
    ld a, [wJoyHoldMask]
    and a, c
    jr nz, .L_00_019b
    ld [wJoyHoldMask], a
.L_00_019b:
    ld a, $30
    ldh [rP1], a
    ret
CopyBytes::  ; copy BC bytes from HL to DE
    ld a, [hl+]
    ld [de], a
    inc de
    dec bc
    ld a, b
    or a, c
    jr nz, CopyBytes
    ret
WaitVBlankCopy64::  ; wait for LY 145 then copy 64 bytes from DE to HL
    call WaitLY145
    ld c, $40
.L_00_01ae:
    ld a, [de]
    ld [hl+], a
    inc de
    dec c
    jr nz, .L_00_01ae
    ret
WaitJoyRelease::  ; clear the ignore mask and wait until no button is held
    xor a, a
    ld [wJoyHoldMask], a
    call ReadJoypad
    ldh a, [hJoyHeld]
    or a, a
    jr nz, WaitJoyRelease
    ret
PrintString::  ; print the zero-terminated string at HL with control codes ($01 text
    ld a, [hl+]
    or a, a
    jr nz, .L_00_01c7
    ret
.L_00_01c7:
    call SelectTwoPlayerString
    cp a, $02
    jr nz, .L_00_01d3
    call WaitLY145
    jr PrintString
.L_00_01d3:
    cp a, $01
    jr z, PrintTextWordWrap
    ld b, a
    and a, $f0
    cp a, $90
    jr nz, .L_00_01e6
    call WaitLY145
    ld d, b
    ld a, [hl+]
    ld e, a
    jr PrintString
.L_00_01e6:
    cp a, $d0
    jr nz, .L_00_01ff
    ld a, [hl+]
    ld c, a
    ld a, [bc]
    ld b, a
    swap a
    and a, $0f
    add a, $e8
    ld [de], a
    inc de
    ld a, b
    and a, $0f
    add a, $e8
    ld [de], a
    inc de
    jr PrintString
.L_00_01ff:
    ld a, b
    call PutCharTile
    jr PrintString
PutCharTile::  ; A = ASCII code -> VRAM tile index written at DE
    cp a, $20
    jr nz, .L_00_020c
    xor a, a
    jr .L_00_0252
.L_00_020c:
    cp a, $30
    jr c, .L_00_0218
    cp a, $3a
    jr nc, .L_00_0218
    add a, $b8
    jr .L_00_0252
.L_00_0218:
    cp a, $3a
    jr nz, .L_00_0220
    ld a, $f6
    jr .L_00_0252
.L_00_0220:
    cp a, $41
    jr nz, .L_00_0228
    ld a, $f2
    jr .L_00_0252
.L_00_0228:
    cp a, $42
    jr nz, .L_00_0230
    ld a, $f3
    jr .L_00_0252
.L_00_0230:
    cp a, $2e
    jr nz, .L_00_0236
    ld a, $5b
.L_00_0236:
    cp a, $3f
    jr nz, .L_00_023c
    ld a, $5c
.L_00_023c:
    cp a, $21
    jr nz, .L_00_0242
    ld a, $5e
.L_00_0242:
    cp a, $2c
    jr nz, .L_00_0248
    ld a, $5d
.L_00_0248:
    cp a, $61
    jr c, .L_00_0250
    sub a, $21
    jr .L_00_0252
.L_00_0250:
    add a, $5d
.L_00_0252:
    ld [de], a
    inc de
    ret
PrintTextWordWrap::  ; print text at HL to VRAM at DE with word wrap at right column $C50D; handles control $01/$03
    push de
    ld b, $01
    inc hl
.L_00_0259:
    dec hl
    push hl
    ld a, e
    and a, $1f
    ld c, a
    ld a, [wTextWidth]
    sub a, c
    ld c, a
    jr c, .L_00_027d
    jr z, .L_00_027d
.L_00_0268:
    ld a, [hl+]
    call SelectProgressString
    or a, a
    jr z, .L_00_0290
    cp a, $01
    jr z, .L_00_0290
    cp a, $20
    jr nz, .L_00_027a
    dec b
    jr z, .L_00_0290
.L_00_027a:
    dec c
    jr nz, .L_00_0268
.L_00_027d:
    pop hl
    pop de
    ld a, e
    add a, $20
    ld e, a
    ld a, $00
    adc a, d
    ld d, a
    push de
.L_00_0288:
    ld a, [hl]
    cp a, $20
    jr nz, .L_00_0291
    inc hl
    jr .L_00_0288
.L_00_0290:
    pop hl
.L_00_0291:
    call WaitLY145
    ld a, [hl]
    cp a, $20
    jr nz, .L_00_029d
    call PutCharTile
    inc hl
.L_00_029d:
    ld a, [hl+]
    call SelectProgressString
    or a, a
    jr nz, .L_00_02a6
    pop bc
    ret
.L_00_02a6:
    cp a, $01
    jr nz, .L_00_02ae
    pop bc
    jp PrintString
.L_00_02ae:
    ld b, $02
    cp a, $20
    jr z, .L_00_0259
    call PutCharTile
    jr .L_00_029d
SelectProgressString::  ; A must be $03: skip hBitBuffer zero-terminated strings at HL
    cp a, $03
    ret nz
    push bc
    ldh a, [hBitBuffer]
    ld b, a
.L_00_02c0:
    dec b
    jr z, .L_00_02c9
.L_00_02c3:
    ld a, [hl+]
    or a, a
    jr nz, .L_00_02c3
    jr .L_00_02c0
.L_00_02c9:
    pop bc
    ld a, [hl+]
    ret
SelectTwoPlayerString::  ; A must be $04: in a two-player game skip to the string after the next $04; return its first byte (FORMATS.md 6)
    cp a, $04
    ret nz
    ld a, [wTwoPlayer]
    or a, a
    jr z, .L_00_02da
.L_00_02d5:
    ld a, [hl+]
    cp a, $04
    jr nz, .L_00_02d5
.L_00_02da:
    ld a, [hl+]
    ret
WaitLY145::  ; return at once if LCDC is 0; else wait for LY 145 and clear hVBlankFlag
    ldh a, [rLCDC]
    or a, a
    ret z
.L_00_02e0:
    ldh a, [rLY]
    cp a, $91
    jr nz, .L_00_02e0
    xor a, a
    ldh [hVBlankFlag], a
    ret
WaitVBlank::  ; wait for one VBlank (hVBlankFlag); returns at once if the LCD is off
    ldh a, [rLCDC]
    or a, a
    ret z
    xor a, a
    ldh [hVBlankFlag], a
.L_00_02f1:
    ldh a, [hVBlankFlag]
    or a, a
    jr z, .L_00_02f1
    xor a, a
    ldh [hVBlankFlag], a
    ret
WaitJoyPress::  ; wait until no button is held
    xor a, a
    ld [wJoyHoldMask], a
    call ReadJoypad
    ldh a, [hJoyHeld]
    or a, a
    jr nz, WaitJoyPress
.L_00_0306:
    call ReadJoypad
    ldh a, [hJoyHeld]
    or a, a
    jr z, .L_00_0306
    ret
Random::  ; advance the 32-bit LFSR at hLfsr0-hLfsr3 ($ff92-$ff95): right shift
    push hl
    push bc
    ld c, $92
    ldh a, [c]
    push af
    ld l, a
    inc c
    ldh a, [c]
    ld h, a
    inc c
    ldh a, [c]
    ld b, a
    inc c
    ldh a, [c]
    ld c, a
    srl c
    rr b
    rr h
    rr l
    jr nc, .L_00_0339
    ld a, l
    add a, $b4
    ld l, a
    ld a, h
    adc a, $8b
    ld h, a
    ld a, c
    add a, $d4
    ld c, a
    ld a, b
    adc a, $0d
    ld b, a
.L_00_0339:
    ld a, c
    ld c, $95
    ldh [c], a
    dec c
    ld a, b
    ldh [c], a
    dec c
    ld a, h
    ldh [c], a
    dec c
    ld a, l
    ldh [c], a
    pop af
    pop bc
    pop hl
    ret
LoadFontLower::  ; set up the text overlay (0:$2bd5) then copy FontLower (3:$6280) to VRAM $9400 (tile $40)
    call OpenTextBox
    ld a, $03
    ld [rROMB], a
    ld hl, FontLower
    ld de, $9400
    ld bc, $01c0
    jp CopyBytes
RestoreGameScreen::  ; LCD off then restore VRAM tiles from $d800/$d700/$d500/$d400 and the shadow OAM from $d200
    call LcdOff
    ld hl, $9000
    ld de, $d800
    call Copy64Blocks32
    ld hl, $8800
    ld de, $d700
    ld b, $04
    call Copy64Blocks
    ld hl, $8a00
    ld de, $d500
    ld b, $08
    call Copy64Blocks
    ld hl, $8d40
    ld de, $d400
    ld b, $04
    call Copy64Blocks
    ld hl, wTileOut
    ld de, $c000
    ld bc, $00a0
    call CopyBytes
RestoreScrollAndOam::  ; restore SCX/SCY from wScrollSaveX/Y
    ld a, [wScrollSaveX]
    ldh [rSCX], a
    ld a, [wScrollSaveY]
    ldh [rSCY], a
    ld a, $e7
    ldh [rLCDC], a
    call WaitLY145
    jp $ff80
WaitButtonRelease::  ; wait until no joypad bit is held
    push hl
    push de
    push bc
    push af
.L_00_03af:
    call ReadJoypad
    ldh a, [hJoyHeld]
    or a, a
    jr nz, .L_00_03af
    ld a, $02
    ld [rROMB], a
    pop af
    pop bc
    pop de
    pop hl
    jp LcdBlinkLoop
KillCreatureSlot::  ; HL=slot pointer: free the slot ($ff x16)
    ld a, l
    and a, $f0
    ld b, a
    or a, $03
    ld l, a
    ld a, [wTwoPlayer]
    or a, a
    jr z, .L_00_03da
    ld a, b
    and a, $f0
    swap a
    or a, $90
    call QueueEventByte
.L_00_03da:
    ld a, [hl]
    ld l, b
    push hl
    or a, a
    jr z, .L_00_0405
    inc a
    jr z, .L_00_0405
    dec a
    ld b, a
    call FindFreeSlotD300
    jr z, .L_00_03f6
    ld l, b
    ld h, $c0
    ld c, $08
    xor a, a
.L_00_03f0:
    ld [hl+], a
    dec c
    jr nz, .L_00_03f0
    jr .L_00_0405
.L_00_03f6:
    pop hl
    push hl
    ld a, [hl+]
    ld c, a
    ld a, [hl]
    swap a
    or a, c
    ld h, $c0
    ld l, b
    ld b, a
    call SpawnDeathEffect
.L_00_0405:
    pop hl
    ld c, $10
    ld a, $ff
.L_00_040a:
    ld [hl+], a
    dec c
    jr nz, .L_00_040a
    ret
DrawGoldHud::  ; draw gold $d120 (BCD) as two digit tiles at $9ce0/$9ce1; skipped when wRecordsSwapped is set
    call WaitLY145
    ld a, [wRecordsSwapped]
    or a, a
    ret nz
    ld a, [wGold]
    ld b, a
    swap a
    and a, $0f
    add a, $e8
    ld [$9ce0], a
    ld a, b
    and a, $0f
    add a, $e8
    ld [$9ce1], a
    ret
PlayMusicPreserveAf::  ; push af
    push af
PlayMusic::  ; A = song id; call the bank-2 music driver (2:$4151 via 2:$4010) with bank 2 mapped
    ld a, $02
    ld [rROMB], a
    pop af
    call PlayMusicSaveRegs
    ld a, $01
    ld [rROMB], a
    ret
PlayMusicLinked::  ; music trampoline: 2P master queues $80/$AF + id for the partner
    push af
    ld a, [wTwoPlayer]
    or a, a
    jr z, PlayMusic
    ld a, [wLinkRole]
    cp a, $80
    jr z, .L_00_046d
    ld a, [wRecordsSwapped]
    or a, a
    jr nz, .L_00_045d
    ld a, $80
    call QueueEventByte
    pop af
    push af
    call QueueEventByte
    jr PlayMusic
.L_00_045d:
    ld a, $af
    call QueueEventByte
    pop af
    push af
    call QueueEventByte
    ld a, [$d003]
    or a, a
    jr nz, PlayMusic
.L_00_046d:
    pop af
    ret
DrawGraphicAtCell::  ; draw graphic H at cell L: find/alloc a slot then PutMetatile to shadow and VRAM; 2P sync. cross-lane shared
    ld a, h
    and a, $3f
    ld h, a
    ld a, [wTwoPlayer]
    or a, a
    jr z, .L_00_048f
    ld a, [wLinkRole]
    cp a, $80
    jr z, .L_00_048f
    ld a, $f9
    call QueueEventByte
    ld a, l
    call QueueEventByte
    ld a, h
    or a, $80
    call QueueEventByte
.L_00_048f:
    ld bc, $10a0
.L_00_0492:
    ldh a, [c]
    and a, $3f
    cp a, h
    jr z, .L_00_04a2
    inc c
    dec b
    jr nz, .L_00_0492
    push hl
    ld d, h
    call AllocGraphicSlot
    pop hl
.L_00_04a2:
    ld a, c
    and a, $0f
RedrawCellFromShadow::  ; A=cell: read its BG-shadow tile and PutMetatile it back into shadow+VRAM; HL adjusted for the caller (0:$3cba)
    rlca
    rlca
    ld c, a
    call CellToBgAddress
    push hl
    ld a, [hl]
    ld b, a
    ld a, c
    call PutMetatile
    pop hl
    ld a, h
    sub a, $29
    ld h, a
    call WaitVBlankDmaSafe
    ld a, [hl]
    cp a, b
    ret nz
    ld a, c
    jp PutMetatile
RefreshHudItemIcons::  ; copy the B-item and A-item icons into the HUD window tiles $8fc0/$8f80
    ld a, [wRecordsSwapped]
    or a, a
    ret nz
    ld hl, $8fc0
    ld a, [wBItem]
    call LoadItemIcon
    ld hl, $8f80
    ld a, [wAItem]
LoadItemIcon::  ; A=item: copy its icon (ItemIconAddress) or a blank metatile to VRAM HL
    cp a, $ff
    jr nz, .L_00_04de
    ld de, MetatileGfx
    jr .L_00_04e6
.L_00_04de:
    call ItemIconAddress
    ld a, $03
    ld [rROMB], a
.L_00_04e6:
    call WaitVBlankCopy64
    ld a, $01
    ld [rROMB], a
    ret
CheckCellPassability::  ; A=cell graphic: Z and A=graphic if blocked
    and a, $bf
    push hl
    push bc
    ld hl, wCreaturePassGraphic
    cp a, [hl]
    jr z, .L_00_0557
    ld c, a
    ld a, [wCreatureOnlyGraphic]
    or a, a
    jr z, .L_00_0508
    and a, $3f
    cp a, c
    jr z, .L_00_0557
    xor a, a
    jr .L_00_0559
.L_00_0508:
    ld hl, ImpassableGraphics
    ld a, c
    cp a, $1c
    jr z, .L_00_0518
    cp a, $1f
    jr z, .L_00_0518
    cp a, $08
    jr nz, .L_00_051f
.L_00_0518:
    ld a, [wCreaturePassGraphic]
    cp a, $01
    jr z, .L_00_0557
.L_00_051f:
    ld a, [hl+]
    or a, a
    jr z, .L_00_0528
    cp a, c
    jr z, .L_00_0559
    jr .L_00_051f
.L_00_0528:
    ld a, [wAbyssFlag]
    or a, a
    jr nz, .L_00_0557
    ld a, c
    cp a, $1c
    jr z, .L_00_0559
    cp a, $3a
    jr z, .L_00_0559
    cp a, $1f
    jr z, .L_00_0559
    cp a, $2b
    jr z, .L_00_0559
    cp a, $30
    jr z, .L_00_0559
    cp a, $13
    jr z, .L_00_0559
    cp a, $1a
    jr z, .L_00_0559
    cp a, $1b
    jr z, .L_00_0559
    cp a, $0f
    jr z, .L_00_0559
    cp a, $2a
    jr z, .L_00_0559
.L_00_0557:
    or a, $ff
.L_00_0559:
    pop bc
    pop hl
    ret
CheckCellForSpawn::  ; cell E suitable to spawn a creature? passability + player/creature occupancy + 25% StepLfsr chance ($c538)
    and a, $bf
    cp a, $36
    ret z
    call CheckCellPassability
    ret z
    ld a, [wTransitionState]
    rrca
    jr c, .L_00_0575
    ldh a, [hPlayerCell]
    cp a, e
    jr z, .L_00_059a
    ldh a, [$ff97]
    cp a, e
    jr z, .L_00_059a
.L_00_0575:
    ld a, [wTwoPlayer]
    or a, a
    jr z, .L_00_0591
    ld a, [wTransitionState]
    and a, $02
    jr nz, .L_00_0591
    push bc
    ld a, [wCreatureSlots]
    ld b, a
    ld a, [$d001]
    swap a
    or a, b
    pop bc
    cp a, e
    jr z, .L_00_059a
.L_00_0591:
    push hl
    push bc
    push de
    ld c, e
    ld a, $01
    jp IsCreatureAtCell
.L_00_059a:
    ld a, [wBoulderContactFlag]
    or a, a
    jr z, .L_00_05a6
    ld a, $01
    ld [wBoulderContactFlag], a
    ret
.L_00_05a6:
    ld a, [$c538]
    or a, a
    jr nz, .L_00_05be
    ld a, [$c544]
    or a, a
    ret z
    call Random
    and a, $30
    jr nz, .L_00_05be
    or a, $ff
    ld [$c538], a
    ret
.L_00_05be:
    xor a, a
    ret
DamagePlayer::  ; A=damage: invincibility timer ($c7d4/$c7d5=$24)
    ld c, a
    ld a, [wDamageCellFlag]
    or a, a
    jr z, .L_00_05e2
    ld a, [wPartnerInvincibility]
    or a, a
    ret nz
    ld a, $24
    ld [wPartnerInvincibility], a
    xor a, a
    call LinkSendFlash
    call ApplyDamageToPlayerRecord
    ld a, [$d003]
    or a, a
    ret z
    add a, $03
    jp RegisterSpriteFlash
.L_00_05e2:
    ld a, [wInvincibilityTimer]
    or a, a
    ret nz
    ld a, $24
    ld [wInvincibilityTimer], a
    call ReduceDamageByDefense
    ld a, [wHp]
    sub a, c
    ld [wHp], a
    push af
    ld a, $03
    call LinkSendFlash
    call RegisterSpriteFlash
    call UpdateHpDisplay
    ld a, $0c
    call PlayMusicPreserveAf
    pop af
    jr z, .L_00_060b
    ret nc
.L_00_060b:
    jp PlayerDeath
FarCallBank1::  ; set the WRAM jump at $c554 to DE
    push af
    ld a, e
    ld [$c555], a
    ld a, d
    ld [$c556], a
    ld a, $01
    ld [rROMB], a
    ld a, [$c557]
    ld e, a
    ld a, [$c558]
    ld d, a
    pop af
    call $c554
    push af
    ld a, $02
    ld [rROMB], a
    pop af
    ret
FarCallBank2::  ; set the WRAM jump at $c554 to DE
    push af
    ld a, e
    ld [$c555], a
    ld a, d
    ld [$c556], a
    ld a, $02
    ld [rROMB], a
    pop af
    call $c554
    push af
    ld a, $01
    ld [rROMB], a
    pop af
    ret
QueueEventByte::  ; enqueue A into the event ring buffer wEventQueue (write index $c519); spins while full (read index $c51a); drained by StatHandler (serial TX) and the two-player loop
    push hl
    push af
.L_00_064c:
    ld hl, wEventQueueRead
    ld a, [hl-]
    inc a
    cp a, [hl]
    jr z, .L_00_064c
    di
    ld a, [hl]
    inc [hl]
    ld l, a
    ld h, $cc
    pop af
    ld [hl], a
    ei
    pop hl
    ret
FreeCreatureOam::  ; [HL]=0 then zero 8 shadow-OAM bytes at $c000+A (A=OAM offset); falls into Clear8Bytes
    ld e, a
    xor a, a
    ld [hl], a
Clear8Bytes::  ; zero 8 bytes at DE (within one page)
    xor a, a
    ld b, $08
.L_00_0665:
    ld [de], a
    inc e
    dec b
    jr nz, .L_00_0665
    ret
PutMetatile::  ; write a 2x2 metatile at HL: tiles A A+2 / A+1 A+3 (column first); returns A+4
    ld [hl+], a
    add a, $02
    ld [hl], a
    dec a
    push af
    ld a, l
    add a, $1f
    ld l, a
    ld a, $00
    adc a, h
    ld h, a
    pop af
    ld [hl+], a
    add a, $02
    ld [hl], a
    inc a
    ret
CellToBgAddress::  ; HL = BG map shadow address of cell L: $c100 + row*64 + col*2 (L = row*16 + col; each cell is 2x2 tiles)
    ld a, l
    and a, $0f
    rlca
    ld e, a
    ld a, l
    and a, $f0
    rlca
    rlca
    ld l, a
    and a, $03
    add a, $c1
    ld h, a
    ld a, l
    and a, $c0
    add a, e
    ld l, a
    ret
ShiftScrollForWarp::  ; SCY/SCX += $40 with wrap in $c0..$b0 (camera shift for a non-door warp)
    ldh a, [rSCY]
    ld b, a
    add a, $40
    cp a, $f0
    jr nz, .L_00_06a1
    ld b, $c0
.L_00_06a1:
    or a, a
    jr nz, .L_00_06a6
    ld b, $b0
.L_00_06a6:
    ld a, b
    ldh [rSCY], a
    ldh a, [rSCX]
    ld b, a
    add a, $40
    cp a, $f0
    jr nz, .L_00_06b4
    ld b, $c0
.L_00_06b4:
    or a, a
    jr nz, .L_00_06b9
    ld b, $b0
.L_00_06b9:
    ld a, b
    ldh [rSCX], a
    ret
PrintBcd4::  ; print 4 BCD digits from 2 bytes at HL to DE
    call WaitLY145
    ld c, $00
    call PrintBcd2
    call PrintBcd2
PrintBcd2::  ; print the two BCD digits of [HL+] to DE
    ld a, [hl+]
    ld b, a
    swap a
    call PrintBcdDigit
    ld a, b
PrintBcdDigit::  ; print one BCD digit (A) to DE unless it is a leading zero (C bit 7)
    and a, $0f
    jr nz, .L_00_06d8
    bit 7, c
    jr z, .L_00_06dc
.L_00_06d8:
    add a, $e8
    ld [de], a
    dec c
.L_00_06dc:
    inc de
    ret
SaveGameToRam::  ; enable MBC2 RAM
    ld a, $0a
    ld de, RstReset
    ld [de], a
    ld c, e
    ld hl, $a000
.L_00_06e8:
    ld b, $d1
    ld a, [bc]
    call StoreNibblePair
    ld a, b
    xor a, d
    rlca
    ld d, a
    ld a, b
    add a, e
    ld e, a
    inc c
    ld a, c
    cp a, $fe
    jr nz, .L_00_06e8
    ld a, d
    call StoreNibblePair
    ld a, e
    call StoreNibblePair
    xor a, a
    ld [$0000], a
    ret
RestartAfterGameOver::  ; wait 16 VBlanks
    ld c, $10
.L_00_070a:
    call WaitVBlank
    dec c
    jr nz, .L_00_070a
    ld a, $03
    ld [rROMB], a
    call GameOverSaveScore
    jp BootGame
PlayMusic83::  ; queue song $83 ($c88b) and fall through to PlayQueuedMusic
    ld a, $83
    ld [wSoundStatus], a
PlayQueuedMusic::  ; if $c88b is non-zero call the bank-2 music driver with it
    ld a, [wSoundStatus]
    or a, a
    ret z
    ld a, $02
    ld [rROMB], a
    push hl
    push de
    push bc
    call UpdateSound
    pop bc
    pop de
    pop hl
    ld a, $01
    ld [rROMB], a
    ret
Delay256::  ; burn about 1 ms: 256 decrement loops
    xor a, a
.L_00_073a:
    dec a
    jr nz, .L_00_073a
    ret
RunTitleAttract::  ; load the bank-5 title map tiles
    call LoadTitleMapTiles
    ld a, $07
    ld [rROMB], a
    call TitleAttractLoop
    call PlaySfx25
    ld a, $03
    ld [rROMB], a
    ret
PlayTitleMusic::  ; queue the title music (0:$071b) and sfx $23 in one-player
    call PlayMusic83
    ld a, [wTwoPlayer]
    or a, a
    jr nz, .L_00_0760
    ld a, $23
    call PlaySfx
.L_00_0760:
    ld a, $07
    ld [rROMB], a
    ret
LoadTitleMapTiles::  ; copy the bank-5 title map tiles (5:$744b) to VRAM $9000
    ld a, $05
    ld [rROMB], a
    ld hl, D_05_744b
    ld de, $9000
    ld bc, $0800
    call CopyBytes
    ld a, $07
    ld [rROMB], a
    ret
SaveScrollSet20::  ; save SCX/SCY to $c521/$c520 then set SCX=$20
    ldh a, [rSCX]
    ld [wScrollSaveX], a
    ldh a, [rSCY]
    ld [wScrollSaveY], a
    ld a, $20
    ldh [rSCX], a
    xor a, a
    ldh [rSCY], a
    ret
LcdOff::  ; wait for LY 145 then clear rLCDC (LCD off
    call WaitLY145
    xor a, a
    ldh [rLCDC], a
    ret
LcdOffClearPalette::  ; clear BGP/OBP0/OBP1 then wait LY 145 and turn the LCD off
    xor a, a
    ldh [rBGP], a
    ldh [rOBP0], a
    ldh [rOBP1], a
    call WaitLY145
    xor a, a
    ldh [rLCDC], a
    ret
RegisterSpriteFlash::  ; A=OAM attribute offset: add (timer 12
    ld b, a
    ld hl, wSpriteFlashTable
    ld c, $10
.L_00_07aa:
    ld a, [hl+]
    or a, a
    jr z, .L_00_07b1
    ld a, [hl]
    cp a, b
    ret z
.L_00_07b1:
    inc l
    dec c
    jr nz, .L_00_07aa
    ld hl, wSpriteFlashTable
    ld c, $10
.L_00_07ba:
    ld a, [hl]
    or a, a
    jr nz, .L_00_07c4
    ld a, $0c
    ld [hl+], a
    ld a, b
    ld [hl], a
    ret
.L_00_07c4:
    inc l
    inc l
    dec c
    jr nz, .L_00_07ba
    ret
UpdateSpriteFlashes::  ; every 4 frames toggle OAM attr bit4 (OBP1) of registered sprites; restore on expiry (probed)
    ld a, [wFrameCounter]
    and a, $03
    ret nz
    ld hl, wSpriteFlashTable
    ld c, $10
    ld d, $c0
.L_00_07d7:
    ld a, [hl]
    or a, a
    jr z, .L_00_07fc
    dec a
    ld [hl+], a
    jr nz, .L_00_07ee
    ld a, [hl-]
    ld e, a
    ld a, [de]
    and a, $ef
    ld [de], a
    inc e
    inc e
    inc e
    inc e
    ld a, [de]
    and a, $ef
    jr .L_00_07fb
.L_00_07ee:
    ld a, [hl-]
    ld e, a
    ld a, [de]
    xor a, $10
    ld [de], a
    inc e
    inc e
    inc e
    inc e
    ld a, [de]
    xor a, $10
.L_00_07fb:
    ld [de], a
.L_00_07fc:
    inc l
    inc l
    dec c
    jr nz, .L_00_07d7
    ret
SpawnBurst::  ; $c530=$f0 then fall into SpawnRadialBurst (A=$f2)
    ld a, $f0
    ld [$c530], a
    ld a, $f2
SpawnRadialBurst::  ; fire projectiles (FireProjectile) in 7 directions around cell C (DirectionBurstTable 1:$681f)
    ld [$c531], a
    ldh a, [hPlayerCell]
    push af
    ld a, [wActivePlayer]
    push af
    ld a, c
    ldh [hPlayerCell], a
    ld hl, DirectionBurstTable
.L_00_0819:
    ld a, [hl+]
    or a, a
    jr z, .L_00_0835
    and a, $f0
    push hl
    ld [wActivePlayer], a
    ld a, [$c530]
    ld b, a
    ld a, $f0
    ld [wSpriteAnimIdx], a
    ld a, [$c531]
    call FireProjectile
    pop hl
    jr .L_00_0819
.L_00_0835:
    pop af
    ld [wActivePlayer], a
    pop af
    ldh [hPlayerCell], a
    ret
UpdateFrameCounters::  ; $c503++ (mod 32); animate water/creature sprites; decrement cooldowns $d138/$d139/$d178/$d179
    ld a, [wFrameCounter]
    inc a
    and a, $1f
    ld [wFrameCounter], a
    and a, $07
    jr nz, .L_00_088a
    ld hl, $c00a
    ld de, $c701
    ld b, $13
.L_00_0852:
    ld a, [hl]
    cp a, $80
    jr c, .L_00_0882
    cp a, $c0
    jr nc, .L_00_0882
    cp a, $b8
    jr c, .L_00_0865
    ld a, [wTwoPlayer]
    or a, a
    jr nz, .L_00_0882
.L_00_0865:
    ld a, [de]
    ld c, a
    and a, $0f
    jr nz, .L_00_087f
    ld a, c
    swap a
    or a, c
    ld [de], a
    push hl
    ld a, [hl]
    xor a, $04
    ld [hl+], a
    inc l
    inc l
    inc l
    ld a, [hl]
    xor a, $04
    ld [hl], a
    pop hl
    jr .L_00_0882
.L_00_087f:
    ld a, c
    dec a
    ld [de], a
.L_00_0882:
    ld a, l
    add a, $08
    ld l, a
    inc e
    dec b
    jr nz, .L_00_0852
.L_00_088a:
    ld a, [wFrameCounter]
    cp a, $0a
    jr z, .L_00_0895
    cp a, $1a
    jr nz, .L_00_0898
.L_00_0895:
    call AnimateWater
.L_00_0898:
    ld a, [wAItemCooldown]
    or a, a
    jr z, .L_00_08a2
    dec a
    ld [wAItemCooldown], a
.L_00_08a2:
    ld a, [wBItemCooldown]
    or a, a
    jr z, .L_00_08ac
    dec a
    ld [wBItemCooldown], a
.L_00_08ac:
    ld a, [$d179]
    or a, a
    jr z, .L_00_08b6
    dec a
    ld [$d179], a
.L_00_08b6:
    ld a, [$d178]
    or a, a
    jr z, .L_00_08c0
    dec a
    ld [$d178], a
.L_00_08c0:
    ret
LinkQueueCreatureMove::  ; 2P: queue $E0|direction from wScrollDir to step the partner's creatures
    ld a, [wTwoPlayer]
    or a, a
    jr z, BumpSprites
    ld a, [wScrollDir]
    and a, $f0
    jr z, BumpSprites
    swap a
    or a, $e0
    call QueueEventByte
BumpSprites::  ; shift every creature sprite ($c008+) 1px in direction $c51d (bits 7/6/5/4); C=count moved
    ld a, [wScrollDir]
    ld hl, $c008
    ld bc, $2600
    rla
    jr nc, .L_00_08ef
.L_00_08e1:
    ld a, [hl]
    or a, a
    jr z, .L_00_08e7
    dec a
    inc c
.L_00_08e7:
    ld [hl+], a
    inc l
    inc l
    inc l
    dec b
    jr nz, .L_00_08e1
    ret
.L_00_08ef:
    rla
    jr nc, .L_00_0900
.L_00_08f2:
    ld a, [hl]
    or a, a
    jr z, .L_00_08f8
    inc a
    inc c
.L_00_08f8:
    ld [hl+], a
    inc l
    inc l
    inc l
    dec b
    jr nz, .L_00_08f2
    ret
.L_00_0900:
    inc hl
    rla
    jr nc, .L_00_0912
.L_00_0904:
    ld a, [hl]
    or a, a
    jr z, .L_00_090a
    inc a
    inc c
.L_00_090a:
    ld [hl+], a
    inc l
    inc l
    inc l
    dec b
    jr nz, .L_00_0904
    ret
.L_00_0912:
    rla
    ret nc
.L_00_0914:
    ld a, [hl]
    or a, a
    jr z, .L_00_091a
    dec a
    inc c
.L_00_091a:
    ld [hl+], a
    inc l
    inc l
    inc l
    dec b
    jr nz, .L_00_0914
    ret
KillCreature::  ; C=slot offset: cell->$ff90
    ld e, c
    ld a, c
    or a, $0c
    ld b, a
    push de
    ld a, [de]
    ld c, a
    inc e
    ld a, [de]
    swap a
    or a, c
    ldh [$ff90], a
    inc e
    inc e
    ld a, [de]
    or a, a
    jr z, .L_00_093b
    cp a, $ff
    jr nz, .L_00_093d
.L_00_093b:
    ld a, $a0
.L_00_093d:
    ld l, a
    ld h, $c0
    ld e, b
    ld a, [de]
    ldh [hBitBuffer], a
    pop de
    ld a, [de]
    ld b, a
    inc e
    ld a, [de]
    dec e
    swap a
    or a, b
    ld b, a
    ld a, $ff
    ld c, $10
.L_00_0952:
    ld [de], a
    inc e
    dec c
    jr nz, .L_00_0952
    call FindFreeSlotD300
    jp z, SpawnDeathEffect
    ld c, $08
    xor a, a
.L_00_0960:
    ld [hl+], a
    dec c
    jr nz, .L_00_0960
    ret
SwapPlayerAndPartner::  ; exchange the 64-byte player records wPlayerRecord/wPartnerRecord and flip wRecordsSwapped (two-player)
    ld hl, wPlayerRecord
    ld de, wPartnerRecord
    ld c, $40
.L_00_096d:
    ld a, [hl]
    ld b, a
    ld a, [de]
    ld [hl+], a
    ld a, b
    ld [de], a
    inc e
    dec c
    jr nz, .L_00_096d
    ld a, [wRecordsSwapped]
    xor a, $ff
    ld [wRecordsSwapped], a
    ret
UpdatePlayerBlink::  ; restore player ($c002) and partner ($d003) sprite tiles/attrs after the damage blink ($d13c/$d17c countdowns)
    ld hl, $c002
    ld a, [hl+]
    and a, $f0
    cp a, $e0
    jr nz, .L_00_09af
    ld a, [wPlayerBlinkTimer]
    or a, a
    jr z, .L_00_0996
    dec a
    ld [wPlayerBlinkTimer], a
    jr nz, L_00_09b3
.L_00_0996:
    ld a, [wPlayerBlinkTile]
    and a, $ef
    ld c, l
    ld [hl+], a
    inc l
    inc l
    inc l
    ld [hl], a
    ld l, c
    dec l
    ld a, [wPlayerBlinkAttr]
    ld [hl+], a
    inc l
    inc l
    inc l
    xor a, $02
    ld [hl], a
    jr L_00_09b3
.L_00_09af:
    xor a, a
    ld [wPlayerBlinkTimer], a
L_00_09b3::
    ld a, [$d003]
    or a, a
    jr z, .L_00_09e8
    add a, $02
    ld l, a
    ld h, $c0
    ld a, [hl+]
    and a, $f0
    cp a, $bc
    jr nz, .L_00_09e8
    ld a, [$d17c]
    or a, a
    jr z, .L_00_09d0
    dec a
    ld [$d17c], a
    ret nz
.L_00_09d0:
    ld a, [$d17a]
    and a, $ef
    ld c, l
    ld [hl+], a
    inc l
    inc l
    inc l
    ld [hl], a
    ld l, c
    dec l
    ld a, [$d17b]
    ld [hl+], a
    inc l
    inc l
    inc l
    xor a, $02
    ld [hl], a
    ret
.L_00_09e8:
    xor a, a
    ld [$d17c], a
    ret
UpdatePlayerCell::  ; hPlayerCell ($ff91) and $ff97 = the cell at the screen centre (SCX+$40
    ldh a, [rSCY]
    add a, $40
    and a, $f0
    ld c, a
    ldh a, [rSCX]
    add a, $40
    swap a
    and a, $0f
    or a, c
    ldh [hPlayerCell], a
    ldh [$ff97], a
    ret
LinkSlaveRequestDialog::  ; slave: store talk id in wTalkRecord
    push af
    ld a, [wLinkRole]
    cp a, $80
    jr nz, .L_00_0a13
    pop af
    ld [wTalkRecord], a
    ld a, $01
    jp LinkRequestRecordExchange
.L_00_0a13:
    pop af
CollectRune::  ; A=rune graphic $23-$2a: set wRunes bit
    sub a, $23
    ld b, a
    ld c, a
    ld a, $01
.L_00_0a1a:
    rrca
    dec c
    jr nz, .L_00_0a1a
    ld c, a
    ld a, [wRuneFlags]
    and a, c
    jp nz, .L_00_0afa
    push bc
    ld a, [wRecordsSwapped]
    or a, a
    jr z, .L_00_0a32
    ld [$c51e], a
    jr .L_00_0a4f
.L_00_0a32:
    push bc
    call LinkPauseAndShowPartner
    pop bc
    call ShowShrineTrampoline
    ld d, $fe
    call LoadFontLower
    ld a, $01
    ld [rROMB], a
    pop bc
    push bc
    ld a, b
    ldh [hBitBuffer], a
    ld hl, D_01_7ef1
    call PrintString
.L_00_0a4f:
    pop bc
    push bc
    ld de, $9d05
    ld a, $2e
    and a, c
    jr z, .L_00_0a79
    ld a, [wHpMax]
    cp a, $4f
    jr z, .L_00_0a79
    add a, $08
    cp a, $50
    jr c, .L_00_0a68
    ld a, $4f
.L_00_0a68:
    ld [wHpMax], a
    ld a, $01
    call PrintStatBonus
    ld a, [wStrength]
    add a, $03
    daa
    ld [wStrength], a
.L_00_0a79:
    pop bc
    push bc
    ld a, $96
    and a, c
    jr z, .L_00_0aa0
    ld a, [wMpMax]
    cp a, $4f
    jr z, .L_00_0aa0
    add a, $08
    cp a, $50
    jr c, .L_00_0a8f
    ld a, $4f
.L_00_0a8f:
    ld [wMpMax], a
    ld a, $02
    call PrintStatBonus
    ld a, [wIntelligence]
    add a, $03
    daa
    ld [wIntelligence], a
.L_00_0aa0:
    pop bc
    push bc
    ld a, $5a
    and a, c
    jr z, .L_00_0ac5
    ld a, [wMoveSpeed]
    cp a, $ff
    jr z, .L_00_0ac5
    add a, $33
    jr nc, .L_00_0ab4
    ld a, $ff
.L_00_0ab4:
    ld [wMoveSpeed], a
    ld a, $03
    call PrintStatBonus
    ld a, [wDexterity]
    add a, $03
    daa
    ld [wDexterity], a
.L_00_0ac5:
    ld a, [wHpMax]
    ld [wHp], a
    ld a, [wMpMax]
    ld [wMp], a
    ld a, [wRecordsSwapped]
    ld de, $1000
    call AddScoreBcd
    ld a, [wRecordsSwapped]
    or a, a
    jr nz, .L_00_0af9
    call UpdateHpDisplay
    call DrawMpBar
    call CopyWindowMapStrip
    ld a, $8f
    ldh [rLCDC], a
    call WaitForButtonPress
    call WaitJoyRelease
    call LinkResumeSerial
    call RestoreGameScreen
.L_00_0af9:
    pop bc
.L_00_0afa:
    ld a, [wRuneFlags]
    or a, c
    ld [wRuneFlags], a
    ret
PrintStatBonus::  ; print "You have gained Strength/Intelligence/Dexterity!" (hBitBuffer=1/2/3) at DE
    ldh [hBitBuffer], a
    ld a, [wRecordsSwapped]
    or a, a
    ret nz
    push de
    ld hl, D_01_7f63
    call PrintString
    pop de
    ld a, e
    add a, $40
    ld e, a
    ret
PickUpFloorItem::  ; step on a floor item ($c5b0[cell&$0f]): rune
    ldh a, [$ff96]
    bit 7, a
    jr nz, .L_00_0b1d
    ret
.L_00_0b1d:
    and a, $0f
    ld hl, wFloorItems
    add a, l
    ld l, a
    ld a, [wGold]
    ld [$c7df], a
    ld a, [hl]
    cp a, $24
    jr c, .L_00_0b3d
    cp a, $2c
    jr nc, .L_00_0b3d
    push hl
    call LinkSlaveRequestDialog
    pop hl
    ld e, $00
    jp ClearFloorItemCell
.L_00_0b3d:
    ld a, [wTwoPlayer]
    or a, a
    jr nz, .L_00_0b61
    ld a, [hl]
    bit 7, a
    jr z, .L_00_0b61
    and a, $7f
    add a, $71
    ld c, a
    ld a, $55
    adc a, $00
    ld b, a
    ld a, [bc]
    ld c, a
    ld a, [wGold]
    cp a, c
    ret c
    sub a, c
    daa
    ld [wGold], a
    call DrawGoldHud
.L_00_0b61:
    ld a, [wDefense]
    ld b, a
    ld a, [wArmor]
    ld d, a
    ld a, [hl]
    and a, $7f
    cp a, d
    jp z, .L_00_0bf4
    call ArmorDefenseValue
    ld a, d
    or a, a
    jr z, .L_00_0b83
    ld a, [wDefense]
    cp a, b
    jr z, .L_00_0bf4
    ld de, wArmor
    jp .L_00_0c57
.L_00_0b83:
    ld a, [hl]
    and a, $7f
    cp a, $1d
    jr z, .L_00_0b9d
    cp a, $1e
    jr z, .L_00_0b9d
    cp a, $1f
    jr z, .L_00_0b9d
    cp a, $2e
    jr nz, .L_00_0bb8
    ld a, [wWaterWalkTimer]
    or a, a
    ret nz
    ld a, $2e
.L_00_0b9d:
    ld e, $20
    push hl
    ld hl, wPlayerRecord
.L_00_0ba3:
    cp a, [hl]
    jr z, .L_00_0bb6
    inc l
    dec e
    jr nz, .L_00_0ba3
    ld hl, wAItem
    cp a, [hl]
    jr z, .L_00_0bb6
    dec l
    cp a, [hl]
    pop hl
    jr nz, .L_00_0bb8
    ret
.L_00_0bb6:
    pop hl
    ret
.L_00_0bb8:
    ld e, $01
    cp a, $35
    ret z
    cp a, $22
    jr z, .L_00_0be7
    cp a, $23
    jr z, .L_00_0be7
    cp a, $2f
    jr z, .L_00_0be7
    cp a, $09
    jr z, .L_00_0c3d
    ld e, $05
    cp a, $15
    jr z, .L_00_0c3d
    cp a, $10
    jr z, .L_00_0bfd
    cp a, $14
    jr z, .L_00_0c1d
    ld de, wAItem
    ld a, [de]
    inc a
    jr z, .L_00_0c57
    dec e
    ld a, [de]
    inc a
    jr z, .L_00_0c57
.L_00_0be7:
    ld de, wPlayerRecord
    ld c, $20
.L_00_0bec:
    ld a, [de]
    inc a
    jr z, .L_00_0c57
    inc e
    dec c
    jr nz, .L_00_0bec
.L_00_0bf4:
    ld a, [$c7df]
    ld [wGold], a
    jp DrawGoldHud
.L_00_0bfd:
    ld a, [wHpMax]
    ld c, a
    ld a, [wHp]
    add a, $08
    cp a, c
    jr c, .L_00_0c0a
    ld a, c
.L_00_0c0a:
    ld [wHp], a
    push hl
    call UpdateHpDisplay
    ld e, $01
    call AddScore
    pop hl
    ld e, $00
    ld a, $11
    jr .L_00_0c73
.L_00_0c1d:
    ld a, [wMpMax]
    ld c, a
    ld a, [wMp]
    add a, $08
    cp a, c
    jr c, .L_00_0c2a
    ld a, c
.L_00_0c2a:
    ld [wMp], a
    push hl
    call DrawMpBar
    ld e, $01
    call AddScore
    pop hl
    ld e, $00
    ld a, $17
    jr .L_00_0c73
.L_00_0c3d:
    ld a, [wGold]
    add a, e
    daa
    jr nc, .L_00_0c46
    ld a, $99
.L_00_0c46:
    ld [wGold], a
    push de
    call DrawGoldHud
    pop de
    call AddScore
    ld e, $00
    ld a, $10
    jr .L_00_0c73
.L_00_0c57:
    ld a, [hl]
    ld b, $0e
    bit 7, a
    jr z, .L_00_0c62
    ld b, $0f
    and a, $7f
.L_00_0c62:
    ld [de], a
    push de
    add a, $b1
    ld e, a
    ld a, $7e
    adc a, $00
    ld d, a
    ld a, [de]
    ld e, a
    call AddScore
    pop de
    ld a, b
.L_00_0c73:
    call PlayMusicLinked
ClearFloorItemCell::  ; remove the floor item ([HL]=$ff)
    push de
    ld a, $ff
    ld [hl], a
    ldh a, [hPlayerCell]
    ld d, a
    ld b, $c6
    ld hl, D_01_6812
.L_00_0c82:
    ld a, [hl+]
    or a, a
    jr z, .L_00_0c92
    add a, d
    ld c, a
    ld a, [bc]
    or a, a
    jr z, .L_00_0c92
    cp a, $0a
    jr z, .L_00_0c92
    jr .L_00_0c82
.L_00_0c92:
    ld d, a
    ld bc, $10a0
.L_00_0c96:
    ldh a, [c]
    cp a, d
    jr z, .L_00_0cad
    inc c
    dec b
    jr nz, .L_00_0c96
    ld bc, $10a0
.L_00_0ca1:
    ldh a, [c]
    or a, a
    jr z, .L_00_0cad
    cp a, $0a
    jr z, .L_00_0cad
    inc c
    dec b
    jr nz, .L_00_0ca1
.L_00_0cad:
    ld b, a
    ld a, c
    and a, $0f
    rlca
    rlca
    ld d, a
    ldh a, [hPlayerCell]
    ld l, a
    ld h, $c6
    ld a, [hl]
    and a, $40
    or a, b
    ld [hl], a
    ld b, a
    ld a, [wTwoPlayer]
    or a, a
    jr z, .L_00_0ce0
    ld a, [wRecordsSwapped]
    or a, a
    jr nz, .L_00_0ce0
    ld a, [wLinkRole]
    cp a, $80
    jr z, .L_00_0ce0
    ldh a, [$ff96]
    and a, $0f
    or a, $d0
    call QueueEventByte
    ldh a, [hPlayerCell]
    call QueueEventByte
.L_00_0ce0:
    call CellToBgAddress
    ld a, [hl]
    ld e, a
    ld a, d
    push hl
    call PutMetatile
    push de
    call UpdateDefenseFromArmor
    pop de
    pop hl
    ld a, h
    sub a, $29
    ld h, a
    call WaitLY145
    ld a, [hl]
    cp a, e
    jr nz, .L_00_0cff
    ld a, d
    call PutMetatile
.L_00_0cff:
    pop de
    ld a, e
    and a, $f0
    cp a, $20
    ret nz
    jp RefreshHudItemIcons
PlaceObject::  ; place object B at cell A ($FF=random free cell; B=0 does nothing): dispatches creature / placed tile / shop price (FORMATS 5)
    ld d, a
    ld a, b
    or a, a
    ret z
    ld b, d
    cp a, $ff
    jr nz, .L_00_0d1f
.L_00_0d12:
    call Random
    ld e, a
    ld d, $c6
    ld a, [de]
    call CheckCellForSpawn
    jr z, .L_00_0d12
    ld a, e
.L_00_0d1f:
    ld e, a
    ld a, b
    and a, $7f
    cp a, $7f
    jp z, L_00_0e72
    cp a, $68
    jp nc, SpawnPriceTag
    cp a, $48
    jr c, SpawnCreatureAtCell
    ld l, a
    ld d, $c6
    ld a, [de]
    and a, $bf
    jr z, .L_00_0d3d
    cp a, $0a
    jr nz, .L_00_0d12
.L_00_0d3d:
    ld bc, $5533
    ld a, [wObjTableByHeader]
    or a, a
    jr z, .L_00_0d49
    ld bc, $5553
.L_00_0d49:
    ld a, l
    sub a, $48
    add a, c
    ld c, a
    ld a, b
    adc a, $00
    ld b, a
    ld a, [bc]
    ld b, a
    ld l, e
    ld a, [wTwoPlayer]
    or a, a
    jr z, .L_00_0d68
    ld a, $f6
    call QueueEventByte
    ld a, l
    call QueueEventByte
    ld a, b
    call QueueEventByte
.L_00_0d68:
    jp PlaceFloorItem
SpawnCreatureAtCell::  ; spawn creature type A at cell E: count occupied slots into $C526; set table $C509; call SpawnCreatures; 2P sync
    ld b, a
    ld c, $00
    ld hl, wCreatureSlots
    ld a, [wTwoPlayer]
    or a, a
    jr z, .L_00_0d7a
    ld l, $10
    inc c
.L_00_0d7a:
    ld a, [hl]
    inc a
    jr z, .L_00_0d7f
    inc c
.L_00_0d7f:
    ld a, l
    add a, $10
    ld l, a
    jr nz, .L_00_0d7a
    ld a, c
    ld [wCreatureCount], a
    ld a, [wObjTableByHeader]
    ld [wObjectTableSel], a
    ld a, b
    push bc
    push de
    call SpawnCreatures
    pop de
    pop bc
    ld a, [wTwoPlayer]
    or a, a
    ret z
    ld a, [wLinkRole]
    cp a, $81
    ret nz
    ld a, [wCreatureCount]
    cp a, c
    ret z
    ld a, $ab
    call QueueEventByte
    ld a, e
    call QueueEventByte
    ld a, b
    jp QueueEventByte
SpawnPriceTag::  ; object type $68-$74: spawn the price-digit creatures via FireProjectile (PriceTagLayoutA/B 1:$7e23/$7e3a)
    ld l, a
    ld bc, $7e23
    ld a, [wObjTableByHeader]
    or a, a
    jr z, .L_00_0dc1
    ld bc, $7e3a
.L_00_0dc1:
    ld a, l
    sub a, $68
    add a, c
    ld l, a
    ld a, b
    adc a, $00
    ld h, a
    ld a, [hl]
    ld [wTalkCell], a
    rrca
    and a, $06
    add a, $5f
    ld c, a
    ld a, $7e
    adc a, $00
    ld b, a
    ld a, [bc]
    ld l, a
    inc bc
    ld a, [bc]
    ld h, a
    ld d, e
.L_00_0ddf:
    push hl
    push de
    ldh a, [hPlayerCell]
    push af
    ld a, [wActivePlayer]
    push af
    ld a, e
    ldh [hPlayerCell], a
    ld a, [wTalkCell]
    ld b, $f0
    bit 5, a
    jr z, .L_00_0df6
    set 2, b
.L_00_0df6:
    ld c, a
    rlca
    rlca
    and a, $03
    ld d, a
    inc d
    ld a, $08
.L_00_0dff:
    rlca
    dec d
    jr nz, .L_00_0dff
    ld [wActivePlayer], a
    ld a, $f0
    ld [wSpriteAnimIdx], a
    ld a, c
    and a, $13
    ld c, $01
    cp a, $01
    jr nz, .L_00_0e15
    inc c
.L_00_0e15:
    cp a, $02
    jr nz, .L_00_0e1b
    ld c, $06
.L_00_0e1b:
    cp a, $03
    jr nz, .L_00_0e21
    ld c, $07
.L_00_0e21:
    cp a, $10
    jr nz, .L_00_0e27
    ld c, $13
.L_00_0e27:
    cp a, $11
    jr nz, .L_00_0e2d
    ld c, $78
.L_00_0e2d:
    cp a, $12
    jr nz, .L_00_0e33
    ld c, $17
.L_00_0e33:
    cp a, $13
    jr nz, .L_00_0e39
    ld c, $7b
.L_00_0e39:
    ld a, c
    call FireProjectile
    pop af
    ld [wActivePlayer], a
    pop af
    ldh [hPlayerCell], a
    pop de
    pop hl
    ld a, [wTalkCell]
    ld c, a
    and a, $80
    rrca
    xor a, c
    ld c, a
    ld a, [hl+]
    or a, a
    jr z, .L_00_0e71
    bit 6, c
    jr z, .L_00_0e59
    cpl
    inc a
.L_00_0e59:
    bit 7, c
    jr z, .L_00_0e6c
    ld c, a
    bit 7, c
    jr z, .L_00_0e64
    cpl
    inc a
.L_00_0e64:
    swap a
    bit 7, c
    jr z, .L_00_0e6c
    cpl
    inc a
.L_00_0e6c:
    add a, d
    ld e, a
    jp .L_00_0ddf
.L_00_0e71:
    ret
L_00_0e72::
    bit 3, e
    jp nz, .L_00_0eff
    ld a, e
    and a, $07
    add a, $51
    ld c, a
    ld a, $7e
    adc a, $00
    ld b, a
    ld a, [bc]
    ld c, a
    ld hl, $d009
.L_00_0e87:
    ld a, [hl]
    cp a, c
    jr z, .L_00_0e8f
    bit 7, c
    jr z, .L_00_0eaf
.L_00_0e8f:
    dec l
    ld a, [hl+]
    inc a
    jr z, .L_00_0eaf
    push hl
    ld a, l
    sub a, $06
    ld l, a
    ld a, [hl]
    pop hl
    inc a
    jr z, .L_00_0eaf
    dec a
    jr nz, .L_00_0eb8
    push hl
    ld a, l
    and a, $f0
    ld l, a
    ld b, $10
    ld a, $ff
.L_00_0eaa:
    ld [hl+], a
    dec b
    jr nz, .L_00_0eaa
    pop hl
.L_00_0eaf:
    ld a, l
    add a, $10
    ld l, a
    cp a, $09
    jr nz, .L_00_0e87
    ret
.L_00_0eb8:
    ld b, a
    call FindFreeSlotD300
    jr nz, .L_00_0eaf
    push hl
    push de
    ld d, $c0
    ld a, [hl]
    ld e, b
    call FindFreeOamSlot
    ld b, l
    ld a, [de]
    ld [hl+], a
    inc e
    ld a, [de]
    ld [hl+], a
    ld a, $08
    ld [hl+], a
    inc l
    inc e
    inc e
    inc e
    ld a, [de]
    ld [hl+], a
    inc e
    ld a, [de]
    ld [hl+], a
    ld a, $0a
    ld [hl+], a
    ld a, b
    pop de
    ld [de], a
    inc e
    pop hl
    push hl
    ld a, l
    and a, $f0
    ld l, a
    ld a, [hl+]
    ld [de], a
    inc e
    ld a, [hl+]
    ld [de], a
    inc e
    xor a, a
    ld [de], a
    inc e
    ld [de], a
    inc e
    ld a, $04
    ld [de], a
    inc e
    ld a, $16
    ld [de], a
    inc e
    ld a, $07
    ld [de], a
    pop hl
    jr .L_00_0eaf
.L_00_0eff:
    ld a, e
    and a, $07
    add a, a
    add a, $55
    ld c, a
    ld a, $7e
    adc a, $00
    ld b, a
    ld a, [bc]
    ld l, a
    inc bc
    ld a, [bc]
    ld b, a
    ld c, l
    ld hl, $d00a
.L_00_0f14:
    ld a, [hl-]
    rlca
    jr c, .L_00_0f31
    ld a, [hl]
    cp a, c
    jr z, .L_00_0f20
    bit 7, c
    jr z, .L_00_0f24
.L_00_0f20:
    ld a, b
    ld [hl], a
    jr .L_00_0f29
.L_00_0f24:
    cp a, b
    jr nz, .L_00_0f31
    ld a, c
    ld [hl], a
.L_00_0f29:
    push hl
    ld a, l
    add a, $05
    ld l, a
    xor a, a
    ld [hl], a
    pop hl
.L_00_0f31:
    ld a, l
    add a, $11
    ld l, a
    cp a, $0a
    jr nz, .L_00_0f14
    ret
ShowStatusScreen::  ; draw the portrait
    call WaitJoyRelease
    ld a, $ff
    ld [$c547], a
    ld hl, $9d46
    ld e, $33
    ld a, [wChampion]
    add a, $68
    ld d, a
    call OpenTextBox
    ld hl, $c900
    ld de, $8c00
    ld b, $04
    call Copy64Blocks
    ld hl, $6440
    ld de, $5400
    ld bc, $c008
    ld a, [wRuneFlags]
    ldh [hBitBuffer], a
.L_00_0f69:
    ld a, $03
    ld [rROMB], a
    ld a, [hl+]
    or a, a
    jr z, .L_00_0fdb
    push hl
    push bc
    push af
    swap a
    ld h, a
    and a, $f0
    ld l, a
    ld a, h
    and a, $0f
    or a, $80
    ld h, a
    push de
    ldh a, [hBitBuffer]
    rlca
    ldh [hBitBuffer], a
    jr c, .L_00_0f91
    ld a, $01
    ld [rROMB], a
    ld de, MetatileGfx
.L_00_0f91:
    call WaitVBlankCopy64
    pop de
    ld a, e
    add a, $40
    ld e, a
    ld a, $00
    adc a, d
    ld d, a
    pop af
    pop hl
    ld c, a
    ld a, l
    sub a, $08
    rrca
    rrca
    rrca
    cp a, $05
    jr c, .L_00_0fbc
    rlca
    add a, $e5
    push hl
    ld l, a
    ld h, $9d
    ld a, c
    call PutMetatile
    pop hl
    ld a, l
    add a, $08
    ld l, a
    jr .L_00_0fd6
.L_00_0fbc:
    inc a
    swap a
    ld b, a
    ld a, $88
    ld [hl+], a
    ld a, b
    ld [hl+], a
    ld a, c
    ld [hl+], a
    xor a, a
    ld [hl+], a
    ld a, $88
    ld [hl+], a
    ld a, b
    add a, $08
    ld [hl+], a
    ld a, c
    add a, $02
    ld [hl+], a
    xor a, a
    ld [hl+], a
.L_00_0fd6:
    ld b, h
    ld c, l
    pop hl
    jr .L_00_0f69
.L_00_0fdb:
    ld de, D_03_4e00
    ld hl, $8000
    call WaitVBlankCopy64
    ld a, $01
    ld [rROMB], a
    ld hl, $9d24
    ld de, $9dc4
    ld c, $10
    ld a, $02
    ld [hl+], a
    ld [de], a
    inc e
    inc a
    ld [$9d35], a
    ld [$9dd5], a
    ld a, $08
.L_00_0fff:
    ld [hl+], a
    ld [de], a
    inc e
    dec c
    jr nz, .L_00_0fff
    ld a, [wArmor]
    cp a, $ff
    jr z, .L_00_1027
    call ItemIconAddress
    ld a, $03
    ld [rROMB], a
    ld hl, $8bc0
    call WaitVBlankCopy64
    ld a, $01
    ld [rROMB], a
    ld a, $bc
    ld hl, $9d6b
    call PutMetatile
.L_00_1027:
    ld l, $03
    ld bc, wPlayerRecord
.L_00_102c:
    ld a, [bc]
    push bc
    ld de, MetatileGfx
    cp a, $ff
    jr z, .L_00_103d
    call ItemIconAddress
    ld a, $03
    ld [rROMB], a
.L_00_103d:
    push hl
    ld h, $88
    bit 5, l
    jr nz, .L_00_1046
    ld h, $90
.L_00_1046:
    ld a, l
    rrca
    rrca
    ld l, a
    and a, $07
    add a, h
    ld h, a
    ld a, l
    and a, $c0
    ld l, a
    ld b, $40
.L_00_1054:
    ld a, [de]
    ld [hl+], a
    inc de
    dec b
    jr nz, .L_00_1054
    ld a, $01
    ld [rROMB], a
    ld a, c
    and a, $07
    rlca
    add a, $25
    ld l, a
    ld a, $9c
    adc a, $00
    ld h, a
    ld a, c
    and a, $f8
    rlca
    rlca
    rlca
    ld b, a
    and a, $03
    ld c, a
    ld a, b
    and a, $c0
    add a, l
    ld l, a
    ld a, h
    adc a, c
    ld h, a
    pop de
    push de
    ld a, e
    rlca
    rlca
    call PutMetatile
    pop hl
    inc l
    pop bc
    inc c
    ld a, $20
    cp a, c
    jr nz, .L_00_102c
    ld hl, D_01_7fdc
    call PrintString
    ld de, $9dae
    ld hl, wScoreEntry
    call PrintBcd4
    xor a, a
    ld [$c002], a
    ld a, $02
    ld [$c006], a
    ld a, $8f
    ldh [rLCDC], a
    xor a, a
SetStatusCursor::  ; position the 2-sprite inventory cursor at $c000 from hBitBuffer (slot 0-31) and DMA
    and a, $1f
    ldh [hBitBuffer], a
    ldh a, [hBitBuffer]
    ld b, a
    and a, $07
    rlca
    rlca
    rlca
    rlca
    add a, $10
    ld [$c001], a
    add a, $08
    ld [$c005], a
    ld a, b
    and a, $f8
    rrca
    rlca
    rlca
    add a, $18
    ld [$c000], a
    ld [$c004], a
    call WaitLY145
    call $ff80
StatusInputLoop::  ; status/inventory cursor loop: Up/Down = -/+8
    call WaitLY145
    call PlayQueuedMusic
    call ReadJoypad
    ldh a, [hJoyEdge]
    ld b, a
    ldh a, [hBitBuffer]
    rl b
    jr nc, .L_00_10ec
    add a, $08
    jr SetStatusCursor
.L_00_10ec:
    rl b
    jr nc, .L_00_10f4
    sub a, $08
    jr SetStatusCursor
.L_00_10f4:
    rl b
    jr nc, .L_00_10fb
    dec a
    jr SetStatusCursor
.L_00_10fb:
    rl b
    jr nc, .L_00_1102
    inc a
    jr SetStatusCursor
.L_00_1102:
    rl b
    jr nc, StatusUseOrDropItem
CloseStatusScreen::  ; LCD off
    call LcdOff
    ld a, $03
    ld [rROMB], a
    call LoadGameScreenTiles
    ld a, $01
    ld [rROMB], a
    ld de, $c900
    ld hl, $8c00
    ld b, $04
    call Copy64Blocks
    jp RestoreGameScreen
StatusUseOrDropItem::  ; Select drops the cursor item on the floor; B/A use or equip it (cross-lane B4)
    rl b
    jp nc, .L_00_11b4
    ld e, a
    ld d, $d1
.L_00_112c:
    ldh a, [hPlayerCell]
    ld l, a
    ld h, $c6
    ld a, [hl]
    and a, $bf
    cp a, $0a
    jr z, .L_00_113b
    or a, a
    jr nz, .L_00_1149
.L_00_113b:
    ld bc, wFloorItems
.L_00_113e:
    ld a, [bc]
    cp a, $ff
    jr z, .L_00_114c
    inc c
    ld a, c
    cp a, $bf
    jr nz, .L_00_113e
.L_00_1149:
    jp StatusInputLoop
.L_00_114c:
    ld a, [de]
    cp a, $ff
    jr z, .L_00_1149
    cp a, $36
    jr z, .L_00_1149
    push de
    cp a, $2f
    jr nz, .L_00_115c
    ld a, $35
.L_00_115c:
    ld [bc], a
    ld [$c547], a
    push af
    ld a, $ff
    ld [de], a
    ld a, c
    sub a, $b0
    ld b, a
    ld c, a
    ld a, [hl]
    and a, $40
    or a, c
    or a, $80
    ld [hl], a
    call CellToBgAddress
    ld a, b
    add a, $10
    rlca
    rlca
    ld c, a
    push hl
    call PutMetatile
    pop hl
    ld a, h
    sub a, $29
    ld h, a
    call WaitLY145
    ld a, c
    call PutMetatile
    pop af
    call ItemIconAddress
    ld a, b
    rrca
    rrca
    ld l, a
    and a, $3f
    ld h, a
    ld a, l
    and a, $c0
    ld l, a
    ld a, h
    add a, $dc
    ld h, a
    ld c, $40
    call WaitLY145
    ld a, $03
    ld [rROMB], a
.L_00_11a6:
    ld a, [de]
    ld [hl+], a
    inc de
    dec c
    jr nz, .L_00_11a6
    ld a, $01
    ld [rROMB], a
    jp .L_00_1201
.L_00_11b4:
    ld hl, wBItem
    rl b
    jr nc, .L_00_121e
.L_00_11bb:
    ld e, a
    ld d, $d1
    ld a, [de]
    cp a, $36
    jp z, UseReturnItem
    cp a, $2f
    jp z, .L_00_112c
    cp a, $22
    jr nz, .L_00_11db
    push de
    ld a, [wHpMax]
    ld [wHp], a
    call UpdateHpDisplay
    ld a, $1d
    jr .L_00_11eb
.L_00_11db:
    cp a, $23
    jr nz, .L_00_11f7
    push de
    ld a, [wMpMax]
    ld [wMp], a
    call DrawMpBar
    ld a, $1e
.L_00_11eb:
    call PlayMusicPreserveAf
    call CopyWindowMapStrip
    pop de
    ld a, $ff
    ld [de], a
    jr .L_00_1202
.L_00_11f7:
    ld a, [hl]
    ld c, a
    ld a, [de]
    ld [hl], a
    ld a, c
    ld [de], a
    push de
    call RefreshHudItemIcons
.L_00_1201:
    pop de
.L_00_1202:
    ld a, e
    add a, $03
    rrca
    rrca
    ld h, a
    and a, $c0
    ld l, a
    ld a, h
    and a, $3f
    add a, $90
    cp a, $98
    jr c, .L_00_1216
    sub a, $10
.L_00_1216:
    ld h, a
    ld a, [de]
    call LoadItemIcon
.L_00_121b:
    jp StatusInputLoop
.L_00_121e:
    ld hl, wAItem
    rl b
    jr nc, .L_00_121b
    jr .L_00_11bb
TalkToAdjacentPerson::  ; $c528 slot: if a person (byte10 bit7) ShowTalkRecord(byte10&$7f); 2P queues it
    ld a, [wAdjacentPersonSlot]
    or a, a
    ret z
    ld d, a
    add a, $09
    ld l, a
    xor a, a
    ld [wAdjacentPersonSlot], a
    ld h, $d0
    ld a, [hl]
    cp a, $ff
    ret z
    bit 7, a
    ret z
    ld b, a
    ld l, d
    ld a, [hl-]
    swap a
    ld c, a
    ld a, [hl]
    or a, c
    ldh [hBitBuffer], a
    ld a, b
    push af
    ld a, [wTwoPlayer]
    or a, a
    jr z, .L_00_126d
    ld a, [wRecordsSwapped]
    or a, a
    jr z, .L_00_1263
    ld a, $cf
    call QueueEventByte
    pop af
    call QueueEventByte
    ldh a, [hBitBuffer]
    jp QueueEventByte
.L_00_1263:
    call LinkPauseAndShowPartner
    pop af
    call ShowTalkRecord
    jp LinkResumeSerial
.L_00_126d:
    pop af
ShowTalkRecord::  ; show talk record A: portrait
    and a, $7f
    ld [wTalkCell], a
    ld b, a
    rlca
    add a, $f9
    ld e, a
    ld a, $69
    adc a, $00
    ld d, a
    ld c, $04
    ld a, b
    cp a, $12
    jr c, .L_00_1286
    ld c, $06
.L_00_1286:
    ld a, c
    ld [$c7e7], a
    ld a, $04
    ld [rROMB], a
    ld a, [de]
    ld l, a
    inc de
    ld a, [de]
    ld h, a
    ld a, [$c7e7]
    ld [rROMB], a
    ld a, [hl+]
    ld d, a
    push hl
.L_00_129d:
    ld a, [hl+]
    or a, a
    jr nz, .L_00_129d
    ldh a, [hBitBuffer]
    ld c, a
.FindKeyedString:  ; local in ShowTalkRecord: skip zero-terminated strings until one whose key is $FF or equals C (the speaker's cell)
    ld a, [hl+]
    cp a, $ff
    jr z, .L_00_12b2
    cp a, c
    jr z, .L_00_12b2
.L_00_12ac:
    ld a, [hl+]
    or a, a
    jr nz, .L_00_12ac
    jr .FindKeyedString
.L_00_12b2:
    ld a, $01
    ld [rROMB], a
    pop bc
    push de
    push hl
    push bc
    ld e, $33
    ld a, d
    add a, $66
    ld d, a
    ld hl, $9c46
    call LoadFontLower
    ld a, $01
    ld [rROMB], a
    ld c, $08
    ld hl, D_01_7e1b
    ld a, [wRuneFlags]
    ld b, a
.L_00_12d5:
    ld a, [hl+]
    and a, b
    jr nz, .L_00_12dc
    dec c
    jr nz, .L_00_12d5
.L_00_12dc:
    ld a, c
    cp a, $08
    jr nz, .L_00_12f2
    ld a, b
    cp a, $ff
    jr z, .L_00_12f2
    ld hl, D_01_7e22
    ld c, $00
.L_00_12eb:
    ld a, [hl-]
    and a, b
    jr z, .L_00_12f2
    inc c
    jr nz, .L_00_12eb
.L_00_12f2:
    ld a, c
    inc a
    ldh [hBitBuffer], a
    ld a, [$c7e7]
    ld [rROMB], a
    pop hl
    ld bc, $6a35
    ld de, $c000
    call ExpandDictionaryString
    ld de, $9c6c
    call PrintString
    pop hl
    ld bc, $6a35
    ld de, $c000
    call ExpandDictionaryString
    ld de, $9d05
    call PrintString
    ld a, $01
    ld [rROMB], a
    ld a, $8f
    ldh [rLCDC], a
    call WaitJoyRelease
    ld a, [wTalkCell]
    or a, a
    jr nz, .L_00_1369
    ld a, [wTwoPlayer]
    or a, a
    jr nz, .L_00_1369
    ld hl, $d208
.L_00_1337:
    ld [hl], a
    inc l
    jr nz, .L_00_1337
.L_00_133b:
    ld hl, $9de5
.L_00_133e:
    call WaitLY145
    ld a, $0a
    ld [hl], a
    push hl
    call WaitForButtonPress
    pop hl
    and a, $08
    jr nz, .L_00_135f
    call WaitJoyRelease
    call WaitLY145
    xor a, a
    ld [hl], a
    ld a, l
    cp a, $e5
    jr nz, .L_00_133b
    ld hl, $9e05
    jr .L_00_133e
.L_00_135f:
    ld a, l
    cp a, $e5
    jr z, .L_00_136c
    ld [wDeathFlag], a
    jr .L_00_136c
.L_00_1369:
    call WaitForButtonPress
.L_00_136c:
    call WaitJoyRelease
    call RestoreGameScreen
    pop de
    ld a, d
    cp a, $09
    ret nz
    ld a, $22
    jp ApplyTriggers
WaitForButtonPress::  ; loop WaitLY145 + ReadJoypad until $FF8C (a fresh button press) is nonzero
    call WaitLY145
    call PlayQueuedMusic
    call ReadJoypad
    ldh a, [hJoyHeld]
    or a, a
    ret nz
    jr WaitForButtonPress
UpdateHpDisplay::  ; WaitLY145 then draw the HP hearts at $9D00 from $D127/$D128; in 2P queue HP to the partner instead
    call WaitLY145
UpdateHpHud::  ; records swapped: queue $F0+HP to the partner; else draw the HP hearts at $9d00 from wHp/wHpMax
    ld a, [wRecordsSwapped]
    or a, a
    jr z, .L_00_139f
    ld a, $f0
    call QueueEventByte
    ld a, [wHp]
    jp QueueEventByte
.L_00_139f:
    ld hl, $9d00
    ld a, [wHpMax]
    add a, $07
    rrca
    rrca
    rrca
    and a, $0f
    ld b, a
    inc b
    ld c, $0a
    ld d, a
    ld a, $0a
    sub a, d
    jr z, .L_00_13c6
    ld d, a
.L_00_13b7:
    ld a, $e6
    ld [hl], a
    ld a, l
    add a, $20
    ld l, a
    ld a, $00
    adc a, h
    ld h, a
    dec c
    dec d
    jr nz, .L_00_13b7
.L_00_13c6:
    ld a, [wHp]
    add a, $07
    rrca
    rrca
    rrca
    and a, $0f
    ld d, a
    ld e, $e5
.L_00_13d3:
    inc d
    ld a, d
    cp a, b
    jr c, .L_00_13da
    ld e, $f4
.L_00_13da:
    ld a, e
    ld [hl], a
    ld a, l
    add a, $20
    ld l, a
    ld a, $00
    adc a, h
    ld h, a
    dec c
    jr nz, .L_00_13d3
    ret
DrawMpBar::  ; wait LY145 then draw the MP bar ($d129/$d12a); 2P queues the MP
    call WaitLY145
UpdateMpHud::  ; records swapped: queue $F2+MP to the partner; else draw the MP bar at $9d01 from wMp/wMpMax
    ld a, [wRecordsSwapped]
    or a, a
    jr z, .L_00_13fc
    ld a, $f2
    call QueueEventByte
    ld a, [wMp]
    jp QueueEventByte
.L_00_13fc:
    ld hl, $9d01
    ld a, [wMpMax]
    add a, $07
    rrca
    rrca
    rrca
    and a, $0f
    ld b, a
    inc b
    ld c, $0a
    ld d, a
    ld a, $0a
    sub a, d
    jr z, .L_00_1423
    ld d, a
.L_00_1414:
    ld a, $e6
    ld [hl], a
    ld a, l
    add a, $20
    ld l, a
    ld a, $00
    adc a, h
    ld h, a
    dec c
    dec d
    jr nz, .L_00_1414
.L_00_1423:
    ld a, [wMp]
    add a, $07
    rrca
    rrca
    rrca
    and a, $0f
    ld d, a
    ld e, $e7
.L_00_1430:
    inc d
    ld a, d
    cp a, b
    jr c, .L_00_1437
    ld e, $e4
.L_00_1437:
    ld a, e
    ld [hl], a
    ld a, l
    add a, $20
    ld l, a
    ld a, $00
    adc a, h
    ld h, a
    dec c
    jr nz, .L_00_1430
    ret
PlaceFloorItem::  ; B=item: store in a free $c5b0 slot
    ld h, $c6
    ld a, [hl]
    and a, $bf
    cp a, $0a
    jr z, .L_00_1450
    or a, a
    ret nz
.L_00_1450:
    ld de, wFloorItems
.L_00_1453:
    ld a, [de]
    inc a
    jr z, .L_00_145e
    inc e
    ld a, e
    cp a, $bf
    jr nz, .L_00_1453
    ret
.L_00_145e:
    ld a, b
    ld [de], a
    push af
    cp a, $35
    jr nz, .L_00_1469
    ld a, l
    ld [wForcedTargetCell], a
.L_00_1469:
    ld a, e
    sub a, $b0
    ld b, a
    ld c, a
    ld a, [hl]
    and a, $40
    or a, c
    or a, $80
    ld [hl], a
    call CellToBgAddress
    ld a, [hl]
    push af
    ld a, b
    add a, $10
    rlca
    rlca
    ld c, a
    push hl
    call PutMetatile
    pop hl
    ld a, h
    sub a, $29
    ld h, a
    call WaitLY145
    pop af
    cp a, [hl]
    jr nz, .L_00_1494
    ld a, c
    call PutMetatile
.L_00_1494:
    pop af
    call ItemIconAddress
    ld a, b
    rrca
    rrca
    ld l, a
    and a, $3f
    ld h, a
    ld a, l
    and a, $c0
    ld l, a
    ld a, h
    add a, $94
    ld h, a
    ld c, $40
    call WaitLY145
    ld a, $03
    ld [rROMB], a
.L_00_14b1:
    ld a, [de]
    ld [hl+], a
    inc de
    dec c
    jr nz, .L_00_14b1
    ld a, $01
    ld [rROMB], a
    ret
LinkShowWaitForPartnerScreen::  ; draw "Please wait for the <champion> [who has fallen!]" + partner initials; 2P only
    ld d, $fe
    call LoadFontLower
    ld a, $01
    ld [rROMB], a
    ld a, [$d173]
    inc a
    ldh [hBitBuffer], a
    ld hl, WaitForPartnerText
    call PrintString
    ld a, [wLinkRole]
    cp a, $80
    jr z, .L_00_14e9
    ld a, [wTransitionState]
    and a, $02
    jr z, .L_00_14ef
.L_00_14e1:
    ld hl, PartnerFallenText
    call PrintString
    jr .L_00_14f4
.L_00_14e9:
    ld a, [wPartnerFallen]
    or a, a
    jr nz, .L_00_14e1
.L_00_14ef:
    ld a, $2e
    call PutCharTile
.L_00_14f4:
    ld de, $9d25
    ld hl, $d189
    call PrintInitials
    ld a, $8f
    ldh [rLCDC], a
    jp .L_00_1504
.L_00_1504:
    ld c, $10
.L_00_1506:
    call WaitLY145
    push bc
    call PlayQueuedMusic
    pop bc
    dec c
    jr nz, .L_00_1506
    ret
RestoreMapAfterDialog::  ; restore the map screen after a full-screen overlay (intro
    ldh a, [rLCDC]
    or a, a
    jr nz, .L_00_1523
    ld hl, $c100
    ld de, $9800
    ld bc, $0400
    call CopyBytes
.L_00_1523:
    ld a, $02
    ld [$c50c], a
    ld [$c506], a
    ld [$c513], a
    ld [$c516], a
    call UpdateScrollStrips
    jp AnimateWater
LoadAreaSprites::  ; reset wNextOamIndex; for each of the $c71f entries in wOamSpriteGfx load its sprite frames; EnterArea and the 2P loop
    xor a, a
    ld [wNextOamIndex], a
    ld a, [$c71f]
    ld b, a
    ld hl, wOamSpriteGfx
    or a, a
    ret z
.L_00_1544:
    ld a, [hl+]
    cp a, $ff
    jr z, .L_00_1553
    push hl
    push bc
    ld hl, hBitBuffer
    call LoadCreatureSprite
    pop bc
    pop hl
.L_00_1553:
    dec b
    jr nz, .L_00_1544
    ret
DrawFloorItems::  ; for each of the 15 wFloorItems slots: draw its item icon (ItemIconAddress) into the cell's VRAM
    ld hl, wFloorItems
    ld c, $0f
.L_00_155c:
    push bc
    ld a, [hl]
    cp a, $ff
    jr z, .L_00_158f
    and a, $7f
    call ItemIconAddress
    push hl
    ld a, l
    sub a, $b0
    rrca
    rrca
    ld l, a
    and a, $3f
    ld h, a
    ld a, l
    and a, $c0
    ld l, a
    ld a, h
    add a, $94
    ld h, a
    ld c, $40
    call WaitLY145
    ld a, $03
    ld [rROMB], a
.L_00_1583:
    ld a, [de]
    ld [hl+], a
    inc de
    dec c
    jr nz, .L_00_1583
    ld a, $01
    ld [rROMB], a
    pop hl
.L_00_158f:
    inc l
    pop bc
    dec c
    jr nz, .L_00_155c
    ret
ClearSprites::  ; zero shadow OAM $c008-$c09f and byte 3 of every used creature slot ($d003 + 16k)
    ld hl, $c008
    xor a, a
    ld c, $98
.L_00_159b:
    ld [hl+], a
    dec c
    jr nz, .L_00_159b
    ld hl, $d003
    ld c, $10
.L_00_15a4:
    ld a, [hl]
    cp a, $ff
    jr z, .L_00_15ab
    xor a, a
    ld [hl], a
.L_00_15ab:
    ld a, l
    add a, $10
    ld l, a
    dec c
    jr nz, .L_00_15a4
    ret
FarUpdateCreatureMotion::  ; map bank 2
    ld a, $02
    ld [rROMB], a
    call UpdateCreatureMotion
    ld a, $01
    ld [rROMB], a
    ret
FirePlayerCellTriggers::  ; A = [$ff96] (the cell under the player)
    ldh a, [$ff96]
ApplyTriggers::  ; apply every area record keyed A (FORMATS.md 5): replace cell values or place objects
    ld hl, wAreaRecords
    ld c, $0f
    bit 7, a
    jr z, .L_00_15ce
    and a, $40
.L_00_15ce:
    ld b, a
.L_00_15cf:
    ld e, $02
    ld a, [hl+]
    cp a, b
    jr z, .L_00_15dd
    inc l
    inc l
    inc l
    inc l
    dec c
    jr nz, .L_00_15cf
    ret
.L_00_15dd:
    push bc
    ld a, $0d
    call PlayMusicLinked
    xor a, a
    ld [wJoyHoldMask], a
    ld [$c52c], a
.L_00_15ea:
    push de
    ld a, [hl+]
    ld b, a
    ld a, [hl+]
    push hl
    cp a, $7f
    jr z, .L_00_15fa
    bit 7, a
    jr z, .L_00_15fd
    call PlaceObject
.L_00_15fa:
    jp .L_00_1672
.L_00_15fd:
    ldh [$ff90], a
    and a, $3f
    ld d, a
    ld c, $a0
    ld e, $10
.L_00_1606:
    ldh a, [c]
    and a, $3f
    cp a, d
    jr z, .L_00_1613
    inc c
    dec e
    jr nz, .L_00_1606
    call AllocGraphicSlot
.L_00_1613:
    ld a, c
    and a, $0f
    rlca
    rlca
    ldh [hBitBuffer], a
    ld c, d
    ld hl, wAreaMap
    ld d, $00
.L_00_1620:
    ld a, [hl+]
    bit 7, a
    jr z, .L_00_1627
    and a, $40
.L_00_1627:
    cp a, b
    jr nz, .L_00_166c
    ldh a, [$ff90]
    push hl
    dec l
    ld [hl], a
    ld e, a
    ld a, [wTwoPlayer]
    or a, a
    jr z, .L_00_1645
    ld a, $f9
    call QueueEventByte
    ld a, l
    call QueueEventByte
    ld a, e
    or a, $80
    call QueueEventByte
.L_00_1645:
    call CellToBgAddress
    ld a, [hl]
    ld e, a
    ldh a, [hBitBuffer]
    push hl
    call PutMetatile
    pop hl
    ld a, h
    sub a, $29
    ld h, a
    ldh a, [rLY]
    cp a, $90
    jr c, .L_00_165f
    cp a, $98
    jr c, .L_00_1662
.L_00_165f:
    call WaitLY145
.L_00_1662:
    ld a, [hl]
    cp a, e
    jr nz, .L_00_166b
    ldh a, [hBitBuffer]
    call PutMetatile
.L_00_166b:
    pop hl
.L_00_166c:
    dec d
    jr nz, .L_00_1620
    call FindBombableCells
.L_00_1672:
    pop hl
    pop de
    dec e
    jp nz, .L_00_15ea
    pop bc
    jp .L_00_15cf
AnimateWater::  ; advance frame counters and copy the next water frame (bank 3 $5B00-$5E00) into the VRAM slots of graphics 0B/0D/24/36
    ld a, $03
    ld [rROMB], a
    ld a, [wWater0BSlot]
    ld c, a
    inc a
    jr z, .L_00_169a
    ld a, [wWater0BFrame]
    inc a
    and a, $03
    ld [wWater0BFrame], a
    ld de, WaterFrames
    call AnimFrameAddress
    call WaitVBlankCopy64
.L_00_169a:
    ld a, [wWater0DSlot]
    ld c, a
    inc a
    jr z, .L_00_16b3
    ld a, [wWater0DFrame]
    inc a
    and a, $03
    ld [wWater0DFrame], a
    ld de, D_03_5c00
    call AnimFrameAddress
    call WaitVBlankCopy64
.L_00_16b3:
    ld a, [wAnim24Slot]
    ld c, a
    inc a
    jr z, .L_00_16cc
    ld a, [wAnim24Frame]
    inc a
    and a, $03
    ld [wAnim24Frame], a
    ld de, D_03_5d00
    call AnimFrameAddress
    call WaitVBlankCopy64
.L_00_16cc:
    ld a, [wAnim36Slot]
    ld c, a
    inc a
    jr z, .L_00_16e9
    ld a, [wAnim36Frame]
.L_00_16d6:
    inc a
    and a, $03
    ld [wAnim36Frame], a
    cp a, $03
    jr z, .L_00_16d6
    ld de, D_03_5e00
    call AnimFrameAddress
    call WaitVBlankCopy64
.L_00_16e9:
    ld a, $01
    ld [rROMB], a
    ret
AnimFrameAddress::  ; DE = bank-3 frame base + A*64; HL = $9000 + slot C*64; address math for the water/arrow animation copies
    rrca
    rrca
    add a, e
    ld e, a
    ld a, d
    adc a, $00
    ld d, a
    ld a, c
    rrca
    rrca
    ld h, a
    and a, $c0
    ld l, a
    ld a, h
    and a, $03
    add a, $90
    ld h, a
    ret
FindFreeOamSlot::  ; scan shadow OAM Y bytes ($c008+ step 8 = one 16x16 sprite pair) for a free slot; A=0/Z if found (HL=slot) else $ff
    ld hl, $c008
.L_00_1708:
    ld a, [hl]
    or a, a
    jr z, .L_00_1716
    ld a, l
    add a, $08
    ld l, a
    cp a, $a0
    jr nz, .L_00_1708
    or a, $ff
.L_00_1716:
    ret
AnimateArrowFloors::  ; at frames 5/15/20/30 of $C503 copy the next arrow-floor frame (bank 3 $5EC0-$6040) into graphics 25-28 VRAM slots
    ld hl, wArrow25Slot
    ld a, [wFrameCounter]
    cp a, $05
    jr z, .L_00_173c
    ld de, $5f40
    inc l
    cp a, $0f
    jr z, .L_00_1747
    ld de, $5fc0
    inc l
    cp a, $14
    jr z, .L_00_1747
    ld de, $6040
    inc l
    cp a, $1e
    jr z, .L_00_1747
.L_00_1739:
    or a, $ff
    ret
.L_00_173c:
    ld a, [$c7d7]
    xor a, $01
    ld [$c7d7], a
    ld de, $5ec0
.L_00_1747:
    ld a, [hl]
    ld c, a
    inc a
    jr z, .L_00_1739
    ld a, [$c7d7]
    call AnimFrameAddress
    ld a, d
    ld d, h
    ld h, a
    ld a, e
    ld e, l
    ld l, a
    ld c, $40
    call WaitLY145
    ld a, [wLinkRole]
    cp a, $81
    call z, $ff80
    ld a, $03
    ld [rROMB], a
.L_00_176a:
    ld a, [hl+]
    ld [de], a
    inc e
    dec c
    jr nz, .L_00_176a
    ld a, $01
    ld [rROMB], a
    xor a, a
    ret
PrintInitials::  ; print 3 characters from HL
    ld c, $03
.L_00_1779:
    ld a, [hl+]
    or a, a
    jr nz, .L_00_177f
    ld a, $41
.L_00_177f:
    call PutCharTile
    dec c
    jr nz, .L_00_1779
    ret
SpawnCellEffect::  ; clear movement latches
    xor a, a
    ld [wJoyHoldMask], a
    ld [$c52c], a
    push hl
    push bc
    ld a, [bc]
    and a, $40
    ld [bc], a
    ld l, c
    ld h, $00
    ld a, [wAbyssFlag]
    or a, a
    jr z, .L_00_17a0
    ld a, $0a
    ld [bc], a
    ld h, a
.L_00_17a0:
    call DrawGraphicAtCell
    call FindFreeSlotD300
    pop bc
    jr nz, .L_00_17c9
    ld h, d
    ld l, e
    ld a, $31
    ld [hl+], a
    ld a, c
    and a, $0f
    ld [hl+], a
    ld a, c
    swap a
    and a, $0f
    ld [hl+], a
    xor a, a
    ld [hl+], a
    ld [hl+], a
    ld a, $04
    ld [hl+], a
    xor a, a
    ld a, $17
    ld [hl+], a
    xor a, a
    ld [hl+], a
    push bc
    call LinkQueueCreatureSpawn
    pop bc
.L_00_17c9:
    pop hl
    ret
ShowDungeonTitleCard::  ; cross-lane B5: setup LCD/font then 1:$4602 title card
    ld a, $01
    push af
    push de
    call LcdOnFontBank7
    pop de
    call L_01_4602
    jr RestoreAfterScreen
ShowDeathTrampoline::  ; bank 7
    push af
    ld a, $07
    ld [rROMB], a
    call ShowDeathScreen
    ld a, $e4
    ldh [rBGP], a
    ldh [rOBP0], a
RestoreAfterScreen::  ; cross-lane B5: bank1
    ld a, $01
    ld [rROMB], a
    call RefreshHudItemIcons
    ld a, $03
    ld [rROMB], a
    ld de, D_03_5700
    ld hl, $97c0
    call WaitVBlankCopy64
    pop af
    ld [rROMB], a
    ret
LcdOnFontBank7::  ; LCD on ($8f)
    ld a, $8f
    ldh [rLCDC], a
    ld d, $fe
    call LoadFontLower
    ld a, $07
    ld [rROMB], a
    ret
Copy128Banked::  ; A = bank; copy 64 bytes DE->HL twice (128 total) with the bank mapped
    push af
    ld [rROMB], a
    call WaitVBlankCopy64
    call PlayQueuedMusic
    pop af
    ld [rROMB], a
    call WaitVBlankCopy64
    call PlayQueuedMusic
    ld a, $07
    ld [rROMB], a
    ret
LoadHudFontOrScores::  ; reload FontHud into $8e40; if A = 0 on entry also show the high scores (3:$6e89); returns with bank 7
    push af
    ld a, $03
    ld [rROMB], a
    call LcdOff
    ld hl, FontHud
    ld de, $8e40
    ld bc, $0140
    call CopyBytes
    pop af
    call z, ShowHighScoresBoth
    ld a, $07
    ld [rROMB], a
    ret
WaitFramesOrButton::  ; wait C frames (WaitFrameBank7 + ReadJoypad); return early with A = $ff8c if any button is held
    push bc
    push hl
    push de
    call WaitFrameBank7
    call ReadJoypad
    pop de
    pop hl
    pop bc
    ldh a, [hJoyHeld]
    or a, a
    ret nz
    dec c
    jr nz, WaitFramesOrButton
    ret
WaitFramesOrButtonMusic::  ; like WaitFramesOrButton but pumps the music driver each frame
    push bc
    ld a, $02
    ld [rROMB], a
    call PlayQueuedMusic
    call WaitLY145
    ld a, $03
    ld [rROMB], a
    call ReadJoypad
    pop bc
    ldh a, [hJoyHeld]
    or a, a
    ret nz
    dec c
    jr nz, WaitFramesOrButtonMusic
    ret
LoadChampionSelectGfx::  ; copy the champion-select portrait tiles (2:$6833/$6b33) and the cursor graphic into VRAM
    ld hl, D_03_4e00
    ld de, wCreatureSlots
    ld bc, $0040
    call CopyBytes
    ld a, $02
    ld [rROMB], a
    ld hl, D_02_6833
    ld de, $9100
    ld bc, $0300
    call CopyBytes
    ld hl, D_02_6b33
    ld de, $8800
    ld bc, $0100
    call CopyBytes
    ld a, $07
    ld [rROMB], a
    ld hl, $8900
    ld de, wCreatureSlots
    call CopySprite4Rows
    ld a, $03
    ld [rROMB], a
    ret
LoadEndingTiles::  ; copy 3:$64c9 -> $9000 and 3:$6cc9 -> $8800 (ending/scene tiles)
    ld a, $03
    ld [rROMB], a
    ld hl, D_03_64c9
    ld de, $9000
    ld bc, $0800
    call CopyBytes
    ld hl, D_03_6cc9
    ld de, $8800
    ld bc, $0400
    call CopyBytes
    ld a, $07
    ld [rROMB], a
    ret
ExpandDictionaryString::  ; expand the talk-format string at HL into DE
    push de
    push bc
    dec e
.L_00_18de:
    inc e
.L_00_18df:
    ld a, [hl+]
    call SelectTwoPlayerString
    call SelectProgressString
    ld [de], a
    or a, a
    jr nz, .L_00_18ed
    pop bc
    pop hl
    ret
.L_00_18ed:
    bit 7, a
    jr z, .L_00_18f6
    inc e
    ld a, [hl+]
    ld [de], a
    jr .L_00_18de
.L_00_18f6:
    cp a, $20
    jr nc, .L_00_18de
    cp a, $05
    jr c, .L_00_18de
    sub a, $04
    pop bc
    push bc
    push hl
    ld h, b
    ld l, c
    ld c, a
    ld a, [$c7e8]
    ld [rROMB], a
.L_00_190c:
    dec c
    jr z, .L_00_1915
.L_00_190f:
    ld a, [hl+]
    or a, a
    jr nz, .L_00_190f
    jr .L_00_190c
.L_00_1915:
    ld a, [hl+]
    or a, a
    jr z, .L_00_191d
    ld [de], a
    inc e
    jr .L_00_1915
.L_00_191d:
    pop hl
    ld a, [$c7e7]
    ld [rROMB], a
    jr .L_00_18df
UpdatePlayerSpriteFrame::  ; champion ($d133) + facing ($c533) -> load VRAM frame (3:$4000+champion*$c0) and set player OAM tiles; save blink tiles $d13a/$d13b
    ld hl, $c002
    ld de, $8e00
    ld a, [wRecordsSwapped]
    or a, a
    jr z, .L_00_193d
    ld a, [$d003]
    or a, a
    ret z
    add a, $02
    ld l, a
    ld de, $8bc0
.L_00_193d:
    ld a, [hl+]
    ld b, a
    and a, $f0
    cp a, $e0
    jr z, .L_00_1951
    cp a, $b0
    jr z, .L_00_1951
    ld a, b
    ld [wPlayerBlinkAttr], a
    ld a, [hl]
    ld [wPlayerBlinkTile], a
.L_00_1951:
    push hl
    ld l, e
    ld h, d
    ld de, TwoPlayerMainLoop
    ld a, [wChampion]
    ld b, a
    inc b
.L_00_195c:
    dec b
    jr z, .L_00_1969
    ld a, e
    add a, $c0
    ld e, a
    ld a, $00
    adc a, d
    ld d, a
    jr .L_00_195c
.L_00_1969:
    ld a, [wActivePlayer]
    rlca
    jr nc, .L_00_1979
    ld a, e
    add a, $40
    ld e, a
    ld a, $00
    adc a, d
    ld d, a
    jr .L_00_1984
.L_00_1979:
    rlca
    jr nc, .L_00_1984
    ld a, e
    add a, $80
    ld e, a
    ld a, $00
    adc a, d
    ld d, a
.L_00_1984:
    ld a, $03
    ld [rROMB], a
    call WaitVBlankCopy64
    ld a, $01
    ld [rROMB], a
    ld de, $e0e2
    ld a, [wRecordsSwapped]
    or a, a
    jr z, .L_00_199d
    ld de, $bcbe
.L_00_199d:
    ld a, [wActivePlayer]
    and a, $20
    ld b, a
    jr z, .L_00_19a8
    ld a, d
    ld d, e
    ld e, a
.L_00_19a8:
    ld a, b
    pop hl
    ld c, l
    ld [hl+], a
    inc l
    inc l
    inc l
    ld [hl], a
    ld l, c
    dec l
    ld a, d
    ld [hl+], a
    inc l
    inc l
    inc l
    ld a, e
    ld [hl], a
    ld a, $20
    ld [wPlayerBlinkTimer], a
    ld a, [wRecordsSwapped]
    or a, a
    jr nz, .L_00_19c8
    ld [wJoyHoldMask], a
    ret
.L_00_19c8:
    xor a, a
    ld [$c52c], a
    ret
ShowEndingTrampoline::  ; play sfx $23
    ld a, $23
    call PlaySfx
    ld a, $07
    ld [rROMB], a
    call ShowEnding
    ld a, $01
    ld [rROMB], a
    call RefreshHudItemIcons
    ld a, $03
    ld [rROMB], a
    ret
RestoreHpMp::  ; HP = max HP ($d128 -> $d127)
    ld a, [wMpMax]
    ld [wMp], a
    ld a, [wHpMax]
    ld [wHp], a
    ret
WaitFrameBank7::  ; pump the music driver
    ld a, $02
    ld [rROMB], a
    call PlayQueuedMusic
    call WaitLY145
    ld a, $07
    ld [rROMB], a
    ret
PlayQueuedSfx::  ; if $d1f5 is non-zero play it as an effect id (falls into PlaySfx)
    ld a, [wSfxQueuedId]
    or a, a
    ret z
    jr PlaySfx
PlaySfx20::  ; A = $20
    ld a, $20
    jr PlaySfx
PlaySfx25::  ; A = $25
    ld a, $25
PlaySfx::  ; A = effect id; call the bank-2 sfx driver at 2:$40d3 with bank 2 mapped
    push bc
    push af
    ld a, $02
    ld [rROMB], a
    pop af
    call StartSfx
    ld a, $01
    ld [rROMB], a
    pop bc
    ret
LongDelay::  ; busy-wait 255 x Delay256 (0:0739); also used at boot and death
    ld b, $ff
.L_00_1a27:
    call Delay256
    dec b
    jr nz, .L_00_1a27
    ret
LinkBootSerialHandler::  ; boot serial RX (vector $c550): SB->wLinkRxByte
    push af
    ldh a, [rSB]
    ld [wLinkRxByte], a
    ld a, $01
    ld [wLinkRxFlag], a
    ld a, [wLinkRxRearm]
    or a, a
    jr nz, .L_00_1a45
    ldh [rSB], a
    ld a, $80
    ldh [rSC], a
.L_00_1a45:
    pop af
    reti
LinkMasterSerialHandler::  ; master RX (LYC-clocked): SB->wLinkRxByte and wLinkCmdByte
    push af
    xor a, a
    ldh [rSC], a
    ldh a, [rSB]
    ld [wLinkRxByte], a
    or a, a
    jr z, .L_00_1a5a
    cp a, $cf
    jr z, .L_00_1a66
    ld [wLinkCmdByte], a
.L_00_1a5a:
    ldh a, [rLYC]
    add a, $10
    cp a, $99
    jr c, .L_00_1a64
    sub a, $99
.L_00_1a64:
    ldh [rLYC], a
.L_00_1a66:
    pop af
    reti
LinkSlaveSerialHandler::  ; slave RX+TX: enqueue received byte unless wLinkInhibit
    push af
    push hl
    ld a, [wLinkInhibit]
    or a, a
    jr nz, .L_00_1a8f
    ld a, [wLinkBulkRx]
    or a, a
    jr nz, .L_00_1a81
    ldh a, [rSB]
    or a, a
    jr nz, .L_00_1a81
    ld a, [wLinkRxByte]
    or a, a
    jr z, .L_00_1a8f
.L_00_1a81:
    ld hl, wEventQueueWrite
    ld a, [hl]
    inc [hl]
    ld l, a
    ld h, $cc
    ldh a, [rSB]
    ld [hl], a
    ld [wLinkRxByte], a
.L_00_1a8f:
    ld a, [wJoyTx]
    ldh [rSB], a
    ld a, $80
    ldh [rSC], a
    xor a, a
    ld [wJoyTx], a
    pop hl
    pop af
    reti
StatHandler::  ; STAT interrupt (two-player link pump): send the next ring-buffer byte ($cc00
    push af
    push hl
    ld a, [wLinkInhibit]
    or a, a
    jr nz, .L_00_1ac1
    ld hl, wEventQueueRead
    ld a, [hl-]
    cp a, [hl]
    jr z, .L_00_1ab6
    inc l
    inc [hl]
    ld l, a
    ld h, $cc
    ld a, [hl]
    jr .L_00_1ac2
.L_00_1ab6:
    ld a, [$c7ec]
    inc a
    ld [$c7ec], a
    ld a, $f7
    jr z, .L_00_1ac2
.L_00_1ac1:
    xor a, a
.L_00_1ac2:
    ldh [rSB], a
    ld a, $81
    ldh [rSC], a
    pop hl
    pop af
    reti
VBlankHandler::  ; OAM DMA through $ff80 unless wDmaInhibit is 1; sets hVBlankFlag
    push af
    ld a, [wDmaInhibit]
    cp a, $01
    jr z, .L_00_1ad8
    call $ff80
    ld a, $01
.L_00_1ad8:
    ldh [hVBlankFlag], a
    pop af
    reti
FireProjectileFar::  ; jp FireProjectile (0:$2dd8); far-call entry reached from bank 2 with ld de
    jp FireProjectile
EnterAreaFar::  ; jp EnterArea; far-call entry used by SailBoat (1:$528b)
    jp EnterArea
Start::  ; di; SP=$cfff; bank 3 init
    xor a, a
    ld [wTwoPlayer], a
BootGame::  ; di
    di
    ld sp, $cfff
    ld a, $03
    ld [rROMB], a
    call InitGame
    ld a, $01
    ld [rROMB], a
    call PlayMusic83
    call RefreshHudItemIcons
    call EnterArea
    call RestoreMapAfterDialog
    call UpdatePlayerCell
    call DrawGoldHud
    call UpdateDefenseFromArmor
    call UpdateHpHud
    call UpdateMpHud
    call UpdateCreatureOamPositions
    ld a, $e7
    ldh [rLCDC], a
    ld a, [wTwoPlayer]
    or a, a
    jr z, .L_00_1b78
    di
    ld a, $ff
    ld [wTwoPlayer], a
    ld a, [wLinkRole]
    cp a, $80
    jr z, .L_00_1b3f
    xor a, a
    ldh [rLYC], a
    ld a, $40
    ldh [rSTAT], a
    ld a, $0b
    ldh [rIE], a
    ld de, LinkMasterSerialHandler
    call LongDelay
    jr .L_00_1b47
.L_00_1b3f:
    ldh [rSC], a
    xor a, a
    ldh [rSB], a
    ld de, LinkSlaveSerialHandler
.L_00_1b47:
    ld hl, $c551
    ld a, e
    ld [hl+], a
    ld a, d
    ld [hl], a
    ei
    call LinkDelay
    xor a, a
    ld [wLinkCmdByte], a
    ldh [hJoyHeld], a
    ld [wJoyTx], a
    ld a, $03
    ld [rROMB], a
    call LoadPartnerSprite
    ld a, $01
    ld [rROMB], a
    ld a, [wLinkRole]
    cp a, $81
    jr z, MainLoop
    ld [wDmaInhibit], a
    ld [wLinkRxByte], a
    jp TwoPlayerMainLoop
.L_00_1b78:
    call PlayQueuedSfx
MainLoop::  ; one-player and 2P-master main loop: joypad
    call ReadJoypad
    ldh a, [hJoyHeld]
    ld c, a
    ld hl, rSCY
    ld a, [hl+]
    or a, [hl]
    and a, $0f
    jr nz, .L_00_1b94
    ld a, [wJoyBtnLatch]
    and a, $03
    or a, c
    ld c, a
    xor a, a
    jr .L_00_1b9c
.L_00_1b94:
    ld a, c
    and a, $fc
    ld c, a
    ld a, [wJoyBtnLatch]
    or a, c
.L_00_1b9c:
    ld [wJoyBtnLatch], a
    ld a, c
    ldh [hJoyHeld], a
    ld a, [wTransitionState]
    rrca
    jr nc, .L_00_1bcc
    xor a, a
    ldh [hJoyHeld], a
    ldh [hJoyEdge], a
    ld a, [$d003]
    or a, a
    jr nz, .L_00_1bcc
    ld a, [wCreatureSlots]
    ld b, a
    ld a, [$d001]
    swap a
    or a, b
    call CenterScrollOnCell
    call RefreshOamAndProjectiles
    call UpdateCreatureOamPositions
    call ScrollCreatureSprites
    call UpdateScrollStrips
.L_00_1bcc:
    ld a, [wTwoPlayer]
    or a, a
    jr z, .L_00_1bec
    ld a, [wLinkCmdByte]
    cp a, $ce
    jr nz, .L_00_1bef
    xor a, a
    ldh [rSTAT], a
    call WaitVBlank
    call WaitVBlank
    call WaitVBlank
    call WaitVBlank
    ld a, $40
    ldh [rSTAT], a
.L_00_1bec:
    jp .L_00_1dde
.L_00_1bef:
    cp a, $cc
    jp nz, .L_00_1c97
    ld a, [$c50a]
    rrca
    jr nc, .L_00_1bff
    ld a, $02
    ld [$c50a], a
.L_00_1bff:
    ld a, $ad
    call QueueEventByte
    ld hl, $d186
    ld c, $03
.L_00_1c09:
    ld a, [hl+]
    cpl
    call QueueEventByte
    dec c
    jr nz, .L_00_1c09
    call LinkShowWaitForPartnerScreen
    ld a, $a9
    call QueueEventByte
    call WaitEventQueueEmpty
    ld a, $01
    ld [wLinkInhibit], a
    xor a, a
    ld [wLinkCmdByte], a
.L_00_1c25:
    ld a, [wLinkCmdByte]
    cp a, $cc
    jr nz, .L_00_1c25
    call RestoreGameScreen
    xor a, a
    ld [wLinkInhibit], a
.L_00_1c33:
    call LinkWaitSerialByte
    cp a, $aa
    jr nz, .L_00_1c33
    call LinkReadRecordByte
    ld [$d166], a
    call LinkReadRecordByte
    ld [$d165], a
    ld hl, wPartnerRecord
    ld c, $20
.L_00_1c4b:
    call LinkReadRecordByte
    ld [hl+], a
    dec c
    jr nz, .L_00_1c4b
    call LinkReadRecordByte
    ld [$d169], a
    call LinkReadRecordByte
    ld [$d167], a
    call LinkReadRecordByte
    cp a, $ff
    jr z, .L_00_1c85
    cp a, $36
    jr nz, .L_00_1c77
    ld [wGameCompleted], a
    call PlaySfx25
    ld a, $03
    ld [rROMB], a
    jp SendRecordToPartner
.L_00_1c77:
    ld b, a
    ld hl, wCreatureSlots
    ld a, [hl+]
    ld c, a
    ld a, [hl]
    swap a
    or a, c
    ld l, a
    call PlaceFloorItem
.L_00_1c85:
    ld b, $07
    call LinkDelayB
    call WaitLY145
    xor a, a
    ld [wLinkCmdByte], a
    ld [$c51e], a
    jp .L_00_1dde
.L_00_1c97:
    ld a, [wAreaSyncPending]
    or a, a
    jp z, .L_00_1dde
    xor a, a
    ld [wAreaSyncPending], a
    ldh [rBGP], a
    ldh [rOBP0], a
    ld a, [wTransitionState]
    cp a, $06
    jr nz, .L_00_1d15
    ld a, [wCreatureSlots]
    ld b, a
    ld a, [$d001]
    swap a
    or a, b
    ld b, a
    ld hl, D_01_6812
.L_00_1cbb:
    ld d, $c6
    ld a, [hl+]
    cp a, $ef
    jr z, .L_00_1d15
    add a, b
    ld e, a
    ld a, [de]
    call CheckCellForSpawn
    jr z, .L_00_1cbb
    ld a, e
    and a, $0f
    ld d, a
    ld a, e
    swap a
    and a, $0f
    ld e, a
    ld a, b
    and a, $0f
    xor a, $0f
    cp a, d
    jr z, .L_00_1cbb
    ld a, b
    swap a
    and a, $0f
    xor a, $0f
    cp a, e
    jr z, .L_00_1cbb
    ld a, [$c7e1]
    or a, a
    jr z, .L_00_1d04
    ldh a, [hPlayerCell]
    push af
    ld a, e
    swap a
    or a, d
    call SetPlayerCellAndCenter
    call UpdateScrollStrips
    pop af
    ld b, a
    and a, $0f
    ld d, a
    ld a, b
    and a, $f0
    swap a
    ld e, a
.L_00_1d04:
    ld a, d
    ld [wCreatureSlots], a
    ld a, e
    ld [$d001], a
    xor a, a
    ld [wTransitionState], a
    ld a, $cd
    call QueueEventByte
.L_00_1d15:
    ld c, $0a
.L_00_1d17:
    call WaitVBlank
    push bc
    call PlayQueuedMusic
    pop bc
    dec c
    jr nz, .L_00_1d17
.L_00_1d22:
    call LinkDelay
    ld a, $fb
    call QueueEventByte
    call WaitEventQueueEmpty
    ld hl, wCreatureSlots
    ld a, [hl]
    push af
    ldh a, [hPlayerCell]
    ld b, a
    and a, $0f
    ld [hl+], a
    ld a, [hl]
    push af
    ld a, b
    swap a
    and a, $0f
    ld [hl-], a
    ld c, $00
    ld d, $00
    call LinkQueueBlock
    call WaitEventQueueEmpty
    ld hl, $d001
    pop af
    ld [hl-], a
    swap a
    ld b, a
    pop af
    ld [hl], a
    or a, b
    ldh [hBitBuffer], a
    ld h, $c6
    call LinkQueueBlock
    call WaitEventQueueEmpty
    ld hl, wFloorItems
    ld c, $10
    call LinkQueueBlock
    ld hl, hSlotGfx
    ld c, $10
    call LinkQueueBlock
    ld hl, wScrollFillTile
    ld c, $01
    call LinkQueueBlock
    ld hl, wOamSpriteGfx
    ld c, $10
    call LinkQueueBlock
    ld hl, wNextOamIndex
    ld c, $01
    call LinkQueueBlock
    ld hl, hBitBuffer
    ld c, $01
    call LinkQueueBlock
    ld hl, wAreaId
    ld c, $01
    call LinkQueueBlock
    ld hl, wObjTableByHeader
    ld c, $01
    call LinkQueueBlock
    call WaitEventQueueEmpty
    ld a, d
    call QueueEventByte
.L_00_1da6:
    call LinkWaitSerialByte
    ld b, a
    and a, $f0
    cp a, $f0
    jr nz, .L_00_1da6
    ld a, b
    cp a, $f0
    jp z, .L_00_1d22
    xor a, a
    ldh [rSTAT], a
    ld c, $20
.L_00_1dbb:
    call WaitVBlank
    dec c
    jr nz, .L_00_1dbb
    ld hl, wEventQueue
    xor a, a
.L_00_1dc5:
    ld [hl], a
    inc l
    jr nz, .L_00_1dc5
    ld a, $40
    ldh [rSTAT], a
    xor a, a
    ld [wLinkCmdByte], a
.L_00_1dd1:
    ld a, [wLinkCmdByte]
    cp a, $08
    jr nz, .L_00_1dd1
    ld a, $e4
    ldh [rBGP], a
    ldh [rOBP0], a
.L_00_1dde:
    ld a, [$c50a]
    and a, $02
    jr z, .L_00_1df0
    xor a, a
    ld [$c50a], a
    ld d, a
    ld a, [$c524]
    jp WarpToArea
.L_00_1df0:
    ldh a, [hJoyHeld]
    bit 0, a
    jr z, .L_00_1dfe
    ld hl, wAItem
    ld b, $04
    call UseEquippedItem
.L_00_1dfe:
    ldh a, [hJoyEdge]
    bit 3, a
    jr z, .L_00_1e3b
    call LinkPauseAndShowPartner
    ld a, $ff
    ld [$c547], a
    call ShowStatusScreen
    call LinkResumeSerial
    ld a, [$c547]
    cp a, $35
    jr nz, .L_00_1e1e
    ldh a, [hPlayerCell]
    ld [wForcedTargetCell], a
.L_00_1e1e:
    ld a, [wTwoPlayer]
    or a, a
    jr z, .L_00_1e39
    ld a, [$c547]
    ld b, a
    inc a
    jr z, .L_00_1e39
    ld a, $f6
    call QueueEventByte
    ldh a, [hPlayerCell]
    call QueueEventByte
    ld a, b
    call QueueEventByte
.L_00_1e39:
    jr RunPerFrameUpdates
.L_00_1e3b:
    bit 2, a
    jr HandleBButton
L_00_1e3f::
    jr z, HandleBButton
    ld a, [wTwoPlayer]
    or a, a
    jr nz, HandleBButton
    ld a, [wSfxMute]
    xor a, $01
    push af
    ld a, $25
    jr nz, .L_00_1e54
    ld a, [wSfxQueuedId]
.L_00_1e54:
    push af
    xor a, a
    ld [wSfxMute], a
    pop af
    call PlaySfx
    pop af
    ld [wSfxMute], a
HandleBButton::  ; if the B button is held use the B item (wBItem
    ldh a, [hJoyHeld]
    bit 1, a
    jr z, RunPerFrameUpdates
    ld hl, wBItem
    ld b, $04
    call UseEquippedItem
RunPerFrameUpdates::  ; per-frame: water/current timer ($c532)
    ld a, [$c538]
    or a, a
    jr nz, .L_00_1e7b
    ldh a, [$ff96]
    cp a, $0d
    jr nz, .L_00_1e86
.L_00_1e7b:
    ld a, [$c532]
    inc a
    ld [$c532], a
    and a, $01
    jr nz, .L_00_1e89
.L_00_1e86:
    call UpdatePlayerMovement
.L_00_1e89:
    call TalkToAdjacentPerson
    call UpdatePartnerMovement
    ld a, [wRecordsSwapped]
    or a, a
    call nz, SwapPlayerAndPartner
    call UpdateProjectiles
    call ResolveCombatHits
    xor a, a
    ld [$c0a0], a
    call ExpireProjectileRefs
    ld a, $02
    ld [rROMB], a
    call UpdateCreatureAi
    ld a, $01
    ld [rROMB], a
    call UpdateCreatureOamPositions
    call ScrollCreatureSprites
    call ExpireProjectileRefs
    call UpdateBombs
    call UpdateSpriteFlashes
    call PlayQueuedMusic
    ld a, [$c55f]
    ld h, a
    ld l, a
.L_00_1ec7:
    dec l
    jr nz, .L_00_1ec7
    dec h
    jr nz, .L_00_1ec7
    ld a, [wBombTimer]
    or a, a
    jr z, .L_00_1ee2
    ld c, a
    ld a, [$c7d1]
    dec a
    ld [$c7d1], a
    jr nz, .L_00_1ee2
    dec c
    ld a, c
    ld [wBombTimer], a
.L_00_1ee2:
    call AnimateArrowFloors
    jr z, .L_00_1ef6
    xor a, a
    ldh [hVBlankFlag], a
.L_00_1eea:
    halt
    ldh a, [hVBlankFlag]
    or a, a
    jr z, .L_00_1eea
    xor a, a
    ldh [hVBlankFlag], a
    call $ff80
.L_00_1ef6:
    call UpdateFrameCounters
    ld a, [wInvincibilityTimer]
    or a, a
    jr z, .L_00_1f03
    dec a
    ld [wInvincibilityTimer], a
.L_00_1f03:
    ld a, [wPartnerInvincibility]
    or a, a
    jr z, .L_00_1f0d
    dec a
    ld [wPartnerInvincibility], a
.L_00_1f0d:
    ld a, [wRuneFlags]
    inc a
    jr nz, .L_00_1f5c
    ld a, [wTwoPlayer]
    or a, a
    jr nz, .L_00_1f4a
    ld a, [$d1f4]
    or a, a
    jr nz, .L_00_1f5c
    ld [wAreaId], a
    inc a
    ld [$d1f4], a
    call ResetToOverworld
    ld a, $30
    ld [wSavedScx], a
    ld [wSavedScy], a
    call SaveGameIfOnePlayer
    ld a, [wChampion]
    ld [$c7eb], a
    ld a, $23
    call PlaySfx
    ld a, $07
    ld [rROMB], a
    call ShowEnding
    jp BootGame
.L_00_1f4a:
    ld a, [$d175]
    inc a
    jr nz, .L_00_1f5c
    dec a
    ld [wGameCompleted], a
    ld a, $03
    ld [rROMB], a
    jp SendRecordToPartner
.L_00_1f5c:
    jp MainLoop
HandlePlayerCellEffects::  ; push timer
    ld a, [wPushTimer]
    or a, a
    jr z, .ArrowFloorPush
    dec a
    ld [wPushTimer], a
    ret nz
    call RemoveCreaturesUnderPlayer
    call HandleSpecialCellUnderPlayer
    call FirePlayerCellTriggers
    call PickUpFloorItem
    call HandleWaterCurrent
.ArrowFloorPush:  ; local in L_00_1f5f: on graphic $25-$28 scroll the player 2 cells left/right/up/down if the destination is free and passable
    ldh a, [$ff96]
    and a, $bf
    cp a, $25
    ret c
    cp a, $29
    ret nc
    ld hl, $00e0
    sub a, $25
    jr z, .L_00_1f97
    ld l, $20
    dec a
    jr z, .L_00_1f97
    ld hl, $e000
    dec a
    jr z, .L_00_1f97
    ld h, $20
.L_00_1f97:
    ld a, l
    sra a
    sra a
    sra a
    sra a
    ld c, a
    ldh a, [hPlayerCell]
    ld b, a
    and a, $0f
    add a, c
    ld c, a
    cp a, $10
    ret nc
    ld a, b
    swap a
    and a, $0f
    ld b, a
    ld a, h
    sra a
    sra a
    sra a
    sra a
    add a, b
    cp a, $10
    ret nc
    swap a
    or a, c
    ld c, a
    call IsCellOccupied2P
    ret z
    ld b, $c6
    ld a, [bc]
    call CheckCellPassability
    ret z
    ld a, $10
    ld [wPushTimer], a
    ld a, [wRecordsSwapped]
    or a, a
    jr nz, PlayPushSfx
    ldh a, [rSCX]
    add a, l
    ldh [rSCX], a
    ldh a, [rSCY]
    add a, h
    ldh [rSCY], a
    ld a, $1c
    call PlayMusicLinked
RefreshAfterMove::  ; redraw scroll strips (1:$4956) + clear sprites (1:$506a) after the player is put on a new cell; 2P queues $40+cell
    xor a, a
    ldh [rBGP], a
    ldh [rOBP0], a
    call UpdatePlayerCell
    ldh a, [hPlayerCell]
    ld l, a
    ld h, $c6
    ld a, [hl]
    ldh [$ff96], a
    call UpdateScrollStrips
    call RefreshOamAndProjectiles
    ld a, $e4
    ldh [rBGP], a
    ldh [rOBP0], a
    ld a, [wTwoPlayer]
    or a, a
    ret z
    ld a, $40
    call QueueEventByte
    ldh a, [hPlayerCell]
    jp QueueEventByte
PlayPushSfx::  ; A=$1c then PlaySfxLink (the boulder-push sound)
    ld a, $1c
    call PlayMusicLinked
MovePlayerToCell::  ; C=cell: slot0 col/row ($d000/$d001)=C
    ld a, c
    and a, $0f
    ld [wCreatureSlots], a
    ld a, c
    swap a
    and a, $0f
    ld [$d001], a
    ld a, $fa
    call QueueEventByte
    ld a, c
    call QueueEventByte
    ld hl, $d003
    ld a, [hl]
    or a, a
    ret z
    ld d, $c0
    jp FreeCreatureOam
UpdatePlayerMovement::  ; per-frame player move: speed accumulator ($c546+=$d132)
    ld a, [wPushTimer]
    or a, a
    jp nz, HandlePlayerCellEffects
    ld a, [wTransitionState]
    rrca
    ret c
    ld b, $00
    ld a, [wMoveSpeed]
    ld c, a
    ld a, [wSpeedAccum]
    add a, c
    ld [wSpeedAccum], a
    jr nc, .L_00_2056
    ld b, $01
.L_00_2056:
    ld a, b
    ld [wScrollStepFlag], a
    ldh a, [hJoyHeld]
    and a, $f0
    jr z, .L_00_2063
    ld [wActivePlayer], a
.L_00_2063:
    ldh a, [hPlayerCell]
    ld [wMoveStartCell], a
    ld hl, rSCY
    ld d, [hl]
    inc l
    ld e, [hl]
    dec l
    ld a, [$c505]
    ld c, a
    ldh a, [hJoyHeld]
    and a, $f0
    ld b, a
    ld a, [hl+]
    and a, $0f
    jr z, .L_00_208a
    ld a, b
    and a, $cf
    ld b, a
    and a, $c0
    jr nz, .L_00_208a
    ld a, c
    and a, $c0
    or a, b
    ld b, a
.L_00_208a:
    ld a, [hl-]
    and a, $0f
    jr z, .L_00_209c
    ld a, b
    and a, $3f
    ld b, a
    and a, $30
    jr nz, .L_00_209c
    ld a, c
    and a, $30
    or a, b
    ld b, a
.L_00_209c:
    ld a, b
    ld [$c505], a
    and a, $c0
    jr z, .L_00_20a8
    ld a, b
    and a, $cf
    ld b, a
.L_00_20a8:
    ld a, [wBItemProjectile]
    call IsProjectileActive
    jr z, .L_00_20b8
    ld a, [wAItemProjectile]
    call IsProjectileActive
    jr nz, .L_00_20be
.L_00_20b8:
    ld a, $01
    ld [wPlayerBlinkTimer], a
    ret
.L_00_20be:
    push de
    set 0, b
.ScrollStep:  ; scroll one pixel in direction B ($c505 bits 7/6/5/4 = down/up/left/right); map edge -> LeaveByEdge
    ld a, b
    ld c, $00
    ld d, c
    ld [wScrollDir], a
    rla
    jr nc, .L_00_20da
    ldh a, [rSCY]
    cp a, $b0
    jp z, .LeaveByEdge
    inc a
    ldh [rSCY], a
    ld de, $686a
    jr .L_00_2136
.L_00_20da:
    rla
    jr nc, .L_00_20ec
    ldh a, [rSCY]
    cp a, $c0
    jp z, .LeaveByEdge
    dec a
    ldh [rSCY], a
    ld de, $7072
    jr .L_00_2136
.L_00_20ec:
    rla
    jr nc, .L_00_2100
    ldh a, [rSCX]
    cp a, $c0
    jp z, .LeaveByEdge
    dec a
    ldh [rSCX], a
    ld c, $20
    ld de, $7a78
    jr .L_00_2136
.L_00_2100:
    rla
    jr nc, .L_00_2112
    ldh a, [rSCX]
    cp a, $b0
    jp z, .LeaveByEdge
    inc a
    ldh [rSCX], a
    ld de, $787a
    jr .L_00_2136
.L_00_2112:
    ld a, [$c002]
    and a, $f0
    cp a, $e0
    jr nz, .L_00_218c
    ld a, [wPlayerBlinkTimer]
    or a, a
    jr z, .L_00_218c
    dec a
    ld [wPlayerBlinkTimer], a
    jr nz, .L_00_218c
    ld a, [wPlayerBlinkTile]
    and a, $ef
    ld c, a
    ld a, [wPlayerBlinkAttr]
    ld d, a
    xor a, $02
    ld e, a
    jr .L_00_217d
.L_00_2136:
    xor a, a
    ld [wPlayerBlinkTimer], a
    bit 0, b
    jr z, .L_00_2157
    res 0, b
    ldh a, [rSCX]
    and a, $0f
    jr nz, .L_00_214c
    ldh a, [rSCY]
    and a, $0f
    jr z, .L_00_2153
.L_00_214c:
    ld a, [wScrollStepFlag]
    or a, a
    jp nz, .ScrollStep
.L_00_2153:
    xor a, a
    ld [wScrollStepFlag], a
.L_00_2157:
    ld a, d
    or a, a
    jr z, .L_00_218c
    ld a, [$c002]
    cp a, d
    jr z, .L_00_216e
    xor a, $04
    cp a, d
    jr nz, .L_00_216e
    ld a, [$c002]
    ld d, a
    ld a, [$c006]
    ld e, a
.L_00_216e:
    ld a, [wFrameCounter]
    and a, $07
    jr nz, .L_00_217d
    ld a, d
    xor a, $04
    ld d, a
    ld a, e
    xor a, $04
    ld e, a
.L_00_217d:
    ld a, d
    ld [$c002], a
    ld a, e
    ld [$c006], a
    ld a, c
    ld [$c003], a
    ld [$c007], a
.L_00_218c:
    pop de
    ld a, d
    or a, e
    and a, $0f
    jr nz, .L_00_21a3
    ldh a, [hJoyHeld]
    and a, $03
    jr z, .L_00_21a3
    ld a, d
    ldh [rSCY], a
    ld a, e
    ldh [rSCX], a
    xor a, a
    ld [wScrollDir], a
.L_00_21a3:
    call UpdatePlayerCell
    ld c, a
    xor a, a
    ld [$c538], a
    ld b, $c6
    ld a, [bc]
    call HandleSpecialCellStep
    jr nz, .BumpBlocked
.StepOnCell:  ; passable cell: HandleSpecialCell + ApplyTriggers
    call RestorePlayerCellSave
    ld a, [bc]
    push de
    push af
    push bc
    call HandleSpecialCell
    pop bc
    pop af
    call ApplyTriggers
    pop de
    ld a, d
    ldh [rSCY], a
    ld a, e
    ldh [rSCX], a
    call RestorePlayerCellSave
.L_00_21cc:
    ld a, $04
    call PlayMusicPreserveAf
    ldh a, [hJoyHeld]
    and a, $f0
    ld [wJoyHoldMask], a
.L_00_21d8:
    ret
.LeaveByEdge:  ; walked off the map edge: return to door area $d130/cell $d131 (WarpToArea D=1)
    pop de
    ld a, [wReturnArea]
    inc a
    jr z, .L_00_21cc
    dec a
    ld c, a
    ld a, $ff
    ld [wReturnArea], a
    ld a, [wReturnCell]
    call SetPlayerCellAndCenter
    call PlaySfx20
    ld a, c
    ld d, $01
    jp WarpToArea
.BumpBlocked:  ; move blocked: BumpAttack once (twice if $c548)
    ldh a, [rSCY]
    add a, $4f
    and a, $f0
    ld c, a
    ldh a, [rSCX]
    add a, $4f
    swap a
    and a, $0f
    or a, c
    ld c, a
    ldh [$ff97], a
    ld b, $c6
    ld a, [bc]
    ldh [$ff96], a
    call HandleSpecialCellStep
    jr z, .StepOnCell
    call LinkQueueCreatureMove
    ld a, [wScrollStepFlag]
    or a, a
    jr z, .L_00_221f
    call LinkQueueCreatureMove
.L_00_221f:
    ld a, [$c505]
    and a, $f0
    jr z, .L_00_21d8
    ldh a, [rSCX]
    and a, $0f
    jr nz, .L_00_21d8
    ldh a, [rSCY]
    and a, $0f
    jr nz, .L_00_21d8
    ld a, [wTwoPlayer]
    or a, a
    jr z, .L_00_2242
    ld a, $40
    call QueueEventByte
    ldh a, [hPlayerCell]
    call QueueEventByte
.L_00_2242:
    call UpdateScrollStrips
    ld a, [wTwoPlayer]
    or a, a
    jr z, .L_00_225b
    ld a, [wTransitionState]
    cp a, $06
    jr nz, .L_00_225b
    xor a, a
    ld [wTransitionState], a
    ld a, $f3
    call QueueEventByte
.L_00_225b:
    call FindWarpAtPlayerCell
    jr z, .L_00_2278
    call HandleDamageCell
.L_00_2263:
    call UpdateFishingBobber
    call UpdateSummon
    call HandleWaterCurrent
    call HandleSpecialCellUnderPlayer
    call FirePlayerCellTriggers
    call PickUpFloorItem
    jp HandlePlayerCellEffects
.L_00_2278:
    ld l, a
    ld d, $00
    ld a, [wTwoPlayer]
    or a, a
    ld a, l
    jr z, .L_00_229e
    ld a, [$c524]
    cp a, l
    jr z, .L_00_229e
    ld a, [wTransitionState]
    cp a, $82
    ld a, l
    jr z, .L_00_229e
    ld a, l
    ld [$c524], a
    ld a, $01
    call SetLinkStateSaveScroll
    call PlayWarpSfx
    jr .L_00_2263
.L_00_229e:
    push af
    call PlayWarpSfx
    pop af
WarpToArea::  ; A=destination area D=door flag: save map
    push de
    ld c, a
    call EncodeAreaId
    ld [wCurAreaEncoded], a
    push bc
    call UpdatePlayerCell
    ld h, $c6
    ldh a, [hPlayerCell]
    ld l, a
    ld a, [hl]
    ldh [$ff96], a
    pop bc
    ld a, [wTwoPlayer]
    or a, a
    jr z, .L_00_22ca
    ld a, [wTransitionState]
    rrca
    jr nc, .L_00_22c7
    call RestoreScrollFromSave
.L_00_22c7:
    jp .CheckSetSwitch
.L_00_22ca:
    ld a, [wDeathFlag]
    or a, a
    jp nz, .LoadTargetArea
    ldh a, [$ff96]
    cp a, $3a
    jr z, .DungeonEntrance
    cp a, $18
    jr nz, .SaveDoorReturn
.DungeonEntrance:  ; cell $3a/$18: SFX $24
    ld a, $24
    call PlaySfx
    ld a, [wAreaId]
    ld [wDungeonArea], a
    ldh a, [rSCX]
    and a, $f0
    swap a
    ld e, a
    ldh a, [rSCY]
    and a, $f0
    or a, e
    ld [wDungeonCell], a
    ld a, [wAreaSet]
    ld [wDungeonSet], a
    ld hl, $d18c
    ld de, wScoreEntry
    ld b, $06
.L_00_2303:
    ld a, [de]
    ld [hl+], a
    inc e
    dec b
    jr nz, .L_00_2303
    ld hl, DungeonEntrances
    ld a, [wAreaId]
    ld b, a
    ld d, $00
    ld a, [wAreaSet]
    or a, a
    jr z, .L_00_231a
    set 7, b
.L_00_231a:
    ld a, [hl+]
    or a, a
    jr z, .SaveDoorReturn
    cp a, b
    jr nz, .L_00_232d
    ldh a, [hPlayerCell]
    cp a, [hl]
    jr nz, .L_00_232d
    push bc
    call ShowDungeonTitleCard
    pop bc
    jr .SaveDoorReturn
.L_00_232d:
    inc l
    inc d
    jr .L_00_231a
.SaveDoorReturn:  ; cell graphic $2e/$13 (door): SFX $22
    ldh a, [$ff96]
    cp a, $2e
    jr z, .L_00_233b
    cp a, $13
    jr nz, .CheckSetSwitch
.L_00_233b:
    ld a, $22
    call PlaySfx
    ldh a, [hPlayerCell]
    ld [wReturnCell], a
    ld a, $f7
    call SetPlayerCellAndCenter
    pop de
    ld d, $01
    push de
    ld a, [wAreaId]
    ld [wReturnArea], a
.CheckSetSwitch:  ; scan the 8 (area
    push bc
    ld a, [wTwoPlayer]
    or a, a
    jr nz, .L_00_2386
    ld hl, SetSwitchTo1Areas
    ld de, SetSwitchTo1Cells
    ld c, $00
    ldh a, [hPlayerCell]
    ld b, a
.L_00_2366:
    ld a, [wAreaId]
    cp a, [hl]
    jr nz, .L_00_237e
    ld a, [de]
    cp a, b
    jr nz, .L_00_237e
    ld b, $01
    ld a, c
    cp a, $04
    jr c, .L_00_2378
    dec b
.L_00_2378:
    ld a, b
    ld [wAreaSet], a
    jr .L_00_2386
.L_00_237e:
    inc hl
    inc de
    inc c
    ld a, c
    cp a, $08
    jr nz, .L_00_2366
.L_00_2386:
    pop bc
.LoadTargetArea:  ; wAreaId=C
    ld a, c
    ld [wAreaId], a
    ld a, [wAbyssFlag]
    or a, a
    jr z, .L_00_23a2
    ldh a, [$ff96]
    cp a, $2b
    jr nz, .L_00_23a2
    ld a, [wDeathFlag]
    or a, a
    jr nz, .L_00_23a2
    call SailBoat
    jr .L_00_23d7
.L_00_23a2:
    call LcdOffClearPalette
    pop de
    ld a, d
    or a, a
    jr nz, .L_00_23ad
    call ShiftScrollForWarp
.L_00_23ad:
    ld a, [wTwoPlayer]
    or a, a
    jr z, .L_00_23d1
    ld a, [wPartnerStartX]
    or a, a
    jr z, .L_00_23bd
    cp a, $0f
    jr nz, .L_00_23c2
.L_00_23bd:
    xor a, $0f
    ld [wPartnerStartX], a
.L_00_23c2:
    ld a, [wPartnerStartY]
    or a, a
    jr z, .L_00_23cc
    cp a, $0f
    jr nz, .L_00_23d1
.L_00_23cc:
    xor a, $0f
    ld [wPartnerStartY], a
.L_00_23d1:
    call ClearSprites
    call EnterArea
.L_00_23d7:
    call RestoreMapAfterDialog
    ld a, $e4
    ldh [rBGP], a
    ldh [rOBP0], a
    ld a, $e7
    ldh [rLCDC], a
    ld a, $06
    ld [wWarpCooldown], a
    ldh a, [rSCX]
    ld [wSavedScx], a
    ldh a, [rSCY]
    ld [wSavedScy], a
    call SaveGameIfOnePlayer
    call RemoveCreaturesUnderPlayer
    ld a, [wDeathFlag]
    or a, a
    jr z, .L_00_2411
    ld b, a
    xor a, a
    ld [wDeathFlag], a
    dec a
    ld [wPrevAreaEncoded], a
    ld [wCurAreaEncoded], a
    dec b
    jr z, .L_00_2411
    jp BootGame
.L_00_2411:
    ld a, [wAbyssFlag]
    or a, a
    jr z, .L_00_241f
    ld a, [wSfxQueuedId]
    cp a, $24
    call z, PlaySfx20
.L_00_241f:
    ld sp, $cfff
    jp MainLoop
SaveGameIfOnePlayer::  ; call SaveGameToRam only in a one-player game
    ld a, [wTwoPlayer]
    or a, a
    call z, SaveGameToRam
    ret
StoreNibblePair::  ; write A as two nibbles (low first) to [HL+]
    ld b, a
    and a, $0f
    ld [hl+], a
    ld a, b
    swap a
    and a, $0f
    ld [hl+], a
    ret
SplitAreaPairs::  ; copy A (cell; value) pairs from HL: bit 7 of the value clear -> warp list at DE; set -> object list at $c5(B)
    ld c, a
.L_00_2439:
    inc hl
    ld a, [hl-]
    bit 7, a
    ld a, [hl+]
    jr nz, .L_00_2447
    ld [de], a
    inc e
    ld a, [hl+]
    ld [de], a
    inc e
    jr .L_00_2450
.L_00_2447:
    push de
    ld e, b
    ld [de], a
    inc e
    ld a, [hl+]
    ld [de], a
    inc e
    ld b, e
    pop de
.L_00_2450:
    dec c
    jr nz, .L_00_2439
    ret
EnterArea::  ; load the area wAreaId of set wAreaSet (or the two-player set) and set up its map
    call MarkAreaEntered
    call UpdatePlayerCell
    call Random
    ld [wSpawnHpAccum], a
    ld a, [wTwoPlayer]
    or a, a
    jr z, .L_00_246b
    xor a, a
    ldh [rBGP], a
    ldh [rOBP0], a
.L_00_246b:
    ld a, $ff
    ld [$c524], a
    ld [wAreaSyncPending], a
    ld hl, wProjectileRecords
    xor a, a
    ld c, a
.L_00_2478:
    ld [hl+], a
    dec c
    jr nz, .L_00_2478
    ld a, $04
    ld [wScrollFillTile], a
    xor a, a
    ld [wCreatureCount], a
    ld [$c501], a
    ld [wWaterWalkTimer], a
    ld [wForcedTargetCell], a
    ld [wBoulderContactFlag], a
    ld [wCreatureOnlyGraphic], a
    ld [wCreaturePassGraphic], a
    ld [wDeathCount], a
    dec a
    ld c, $50
    ld hl, wAreaRecords
.L_00_24a0:
    ld [hl+], a
    dec c
    jr nz, .L_00_24a0
    call UpdateFishingBobber
    call EncodeAreaId
    ld a, [wPrevAreaEncoded]
    cp a, b
    jp nz, .L_00_2515
    ld a, $ff
    ld [$c501], a
    ld hl, wAreaMap
    ld de, wSavedAreaMap
.L_00_24bc:
    ld a, [hl]
    ld b, a
    ld a, [de]
    ld [hl+], a
    ld a, b
    ld [de], a
    inc e
    jr nz, .L_00_24bc
    ld bc, $10a0
    ld hl, $c720
.L_00_24cb:
    ldh a, [c]
    ld d, a
    ld a, [hl]
    ldh [c], a
    ld a, d
    ld [hl+], a
    inc c
    dec b
    jr nz, .L_00_24cb
    ld hl, wFloorItems
    ld de, $c730
    ld c, $10
.L_00_24dd:
    ld a, [hl]
    ld b, a
    ld a, [de]
    ld [hl+], a
    ld a, b
    ld [de], a
    inc e
    dec c
    jr nz, .L_00_24dd
    ld hl, wCreatureSlots
    ld de, $cb00
.L_00_24ed:
    ld a, [hl]
    ld b, a
    ld a, [de]
    ld [hl+], a
    ld a, b
    ld [de], a
    inc e
    jr nz, .L_00_24ed
    ld hl, wOamSpriteGfx
    ld de, $c740
    ld c, $10
.L_00_24fe:
    ld a, [hl]
    ld b, a
    ld a, [de]
    ld [hl+], a
    ld a, b
    ld [de], a
    inc e
    dec c
    jr nz, .L_00_24fe
    ld a, [wNextOamIndex]
    push af
    call LoadAreaSprites
    pop af
    ld [$c71f], a
    jr .L_00_2563
.L_00_2515:
    ld hl, wAreaMap
    ld de, wSavedAreaMap
.L_00_251b:
    ld a, [hl+]
    ld [de], a
    inc e
    jr nz, .L_00_251b
    ld bc, $10a0
    ld hl, $c720
.L_00_2526:
    ldh a, [c]
    ld [hl+], a
    inc c
    dec b
    jr nz, .L_00_2526
    ld hl, wFloorItems
    ld de, $c730
    ld c, $10
.L_00_2534:
    ld a, [hl]
    ld [de], a
    ld a, $ff
    ld [hl+], a
    inc e
    dec c
    jr nz, .L_00_2534
    ld hl, wCreatureSlots
    ld de, $cb00
.L_00_2543:
    ld a, [hl]
    ld [de], a
    ld a, $ff
    ld [hl+], a
    inc e
    jr nz, .L_00_2543
    ld hl, wOamSpriteGfx
    ld de, $c740
    ld c, $10
.L_00_2553:
    ld a, [hl+]
    ld [de], a
    inc e
    dec c
    jr nz, .L_00_2553
    ld a, [wNextOamIndex]
    ld [$c71f], a
    xor a, a
    ld [wNextOamIndex], a
.L_00_2563:
    ld a, [wCurAreaEncoded]
    ld [wPrevAreaEncoded], a
    ld hl, wWarps
    ld c, $20
    xor a, a
.L_00_256f:
    ld [hl+], a
    dec c
    jr nz, .L_00_256f
    ld a, [wTwoPlayer]
    or a, a
    jp z, .L_00_2607
    ld a, $01
    ld [wCreatureCount], a
    xor a, a
    ld [$c7e1], a
    ld hl, wCreatureSlots
    ld a, [wPartnerStartX]
    ld d, a
    ld a, [wPartnerStartY]
    ld e, a
    ld a, [wTransitionState]
    or a, a
    jr z, .L_00_25e6
    cp a, $82
    jr nz, .L_00_25ac
    ld [$c7e1], a
    call UpdatePlayerCell
    ldh a, [hPlayerCell]
    ld e, a
    and a, $0f
    ld d, a
    ld a, e
    swap a
    and a, $0f
    ld e, a
    jr .L_00_25be
.L_00_25ac:
    cp a, $81
    jr nz, .L_00_25be
    ld a, d
    swap a
    sub a, $40
    ldh [rSCX], a
    ld a, e
    swap a
    sub a, $40
    ldh [rSCY], a
.L_00_25be:
    ld a, [wTransitionState]
    cp a, $01
    jr nz, .L_00_25c8
    ld [$c7e1], a
.L_00_25c8:
    ld a, e
    swap a
    or a, d
    ld b, a
    ld a, $06
    ld [wTransitionState], a
    call UpdatePlayerCell
    ldh a, [hPlayerCell]
    cp a, b
    jr z, .L_00_25e6
    xor a, a
    ld [wTransitionState], a
    ld [$c7e1], a
    ld a, $f3
    call QueueEventByte
.L_00_25e6:
    ld a, d
    ld [hl+], a
    ld a, e
    ld [hl+], a
    ld a, $c0
    ld [hl+], a
    xor a, a
    ld [hl+], a
    ld [hl+], a
    ld [hl+], a
    ld [hl+], a
    dec a
    ld [hl+], a
    ld [hl+], a
    ld [hl+], a
    ld [hl+], a
    ld [hl+], a
    ld a, $80
    ld [hl+], a
    xor a, a
    ld [hl+], a
    ld [hl+], a
    ld [hl+], a
    ld a, $50
    ld [$c000], a
    ld [$c004], a
.L_00_2607:
    ld a, $04
    ld [rROMB], a
    ld hl, AreaLengthsSet0
    ld a, [wTwoPlayer]
    or a, a
    jr z, .L_00_261f
    ld a, $06
    ld [rROMB], a
    ld hl, AreaLengthsTwoPlayer
    jr .L_00_262d
.L_00_261f:
    ld a, [wAreaSet]
    or a, a
    jr z, .L_00_262d
    ld a, $05
    ld [rROMB], a
    ld hl, AreaLengthsSet1
.L_00_262d:
    ld a, [wAreaId]
    ld d, a
    inc d
    ld bc, $4000
.L_00_2635:
    ld a, [hl+]
    dec d
    jr z, .L_00_2641
    add a, c
    ld c, a
    ld a, b
    adc a, $00
    ld b, a
    jr .L_00_2635
.L_00_2641:
    ld h, b
    ld l, c
    ld d, $a0
    ld a, [$c501]
    or a, a
    jr z, .L_00_264d
    ld d, $b0
.L_00_264d:
    ld b, $10
    ld c, d
    ld a, $ff
.L_00_2652:
    ldh [c], a
    inc c
    dec b
    jr nz, .L_00_2652
    ld c, d
    ld a, [hl+]
    ld b, a
    and a, $08
    ld [wObjTableByHeader], a
    ld a, [hl+]
    push af
    ld a, b
    push af
    and a, $07
    add a, $09
    ld b, a
.L_00_2668:
    ld a, [hl+]
    bit 7, a
    jr z, .L_00_2679
    and a, $7f
    ld d, a
    ld a, c
    and a, $0f
    rlca
    rlca
    ld [wScrollFillTile], a
    ld a, d
.L_00_2679:
    ldh [c], a
    inc c
    dec b
    jr nz, .L_00_2668
    pop af
    swap a
    and a, $0f
    ld b, a
    ld de, wAreaRecords
    inc b
.L_00_2688:
    dec b
    jr z, .L_00_269c
    ld a, [hl+]
    ld [de], a
    inc e
    ld a, [hl+]
    ld [de], a
    inc e
    ld a, [hl+]
    ld [de], a
    inc e
    ld a, [hl+]
    ld [de], a
    inc e
    ld a, [hl+]
    ld [de], a
    inc e
    jr .L_00_2688
.L_00_269c:
    pop af
    push af
    and a, $0f
    inc a
    ld de, wWarps
    ld b, $c0
    call SplitAreaPairs
    ld a, b
    ld [$c508], a
    pop af
    swap a
    and a, $0f
    jr z, .L_00_26b7
    call SplitAreaPairs
.L_00_26b7:
    ld e, b
    xor a, a
    ld [de], a
    ld a, [$c501]
    or a, a
    jr nz, .L_00_2719
    ld a, $08
    ld [wBitsLeft], a
    ld a, [hl+]
    ldh [hBitBuffer], a
    ld de, wAreaMap
.L_00_26cb:
    ld b, $02
    call ReadMapBits
    cp a, $03
    jr nz, .L_00_26d9
    ld b, $04
    call ReadMapBits
.L_00_26d9:
    or a, $a0
    ld c, a
    ldh a, [c]
    ld [de], a
    inc e
    jr nz, .L_00_26cb
    ld a, [wTwoPlayer]
    or a, a
    jr nz, .L_00_2719
    ld a, [wAreaSet]
    or a, a
    jr nz, .L_00_2702
    ld a, [wAreaId]
    cp a, $04
    jr nz, .L_00_2719
    ld a, [$d158]
    rrca
    rrca
    jr nc, .L_00_2719
    ld a, $2b
    ld [$c64f], a
    jr .L_00_2719
.L_00_2702:
    ld a, [wAreaId]
    cp a, $46
    jr nz, .L_00_2719
    ld a, $0b
    ld [$c6ff], a
    ld a, [$d158]
    rrca
    jr nc, .L_00_2719
    ld a, $3a
    ld [$c62b], a
.L_00_2719:
    ld a, $01
    ld [rROMB], a
    call DrawAreaMap
    ld hl, wFloorItems
    push hl
    ld hl, wObjects
    xor a, a
    ld [wObjectTableSel], a
.L_00_272c:
    ld a, [$c508]
    cp a, l
    jr nz, .L_00_2735
    ld [wObjectTableSel], a
.L_00_2735:
    ld a, [hl+]
    or a, a
    jp z, .L_00_27dd
    cp a, $ff
    jr nz, .L_00_274b
.L_00_273e:
    call Random
    ld e, a
    ld d, $c6
    ld a, [de]
    call CheckCellForSpawn
    jr z, .L_00_273e
    ld a, e
.L_00_274b:
    ld e, a
    ld a, [$c501]
    ld d, a
    ld a, [hl+]
    and a, $7f
    cp a, $68
    jr nc, .L_00_27b4
    bit 7, d
    jr nz, .L_00_272c
    cp a, $48
    jr c, .L_00_27ac
    dec l
    ld d, $c6
    ld a, [de]
    and a, $bf
    jr z, .L_00_276b
    cp a, $0a
    jr nz, .L_00_273e
.L_00_276b:
    ld bc, $5533
    ld a, [wObjectTableSel]
    or a, a
    jr z, .L_00_2777
    ld bc, $5553
.L_00_2777:
    ld a, [hl+]
    and a, $7f
    sub a, $48
    ld d, a
    add a, c
    ld c, a
    ld a, b
    adc a, $00
    ld b, a
    call IsRuneCollected
    jr z, .L_00_272c
    ld a, [bc]
    pop bc
    ld [bc], a
    ld a, c
    inc c
    push bc
    ld d, $c6
    sub a, $b0
    ld c, a
    ld a, [de]
    and a, $40
    or a, c
    or a, $80
    ld [de], a
    and a, $0f
    add a, $10
    ld d, a
    push hl
    call CellToBgAddressFromE
    ld a, d
    rlca
    rlca
    call PutMetatile
    pop hl
    jr .L_00_272c
.L_00_27ac:
    push hl
    call SpawnCreatures
    pop hl
.L_00_27b1:
    jp .L_00_272c
.L_00_27b4:
    push hl
    sub a, $68
    add a, $a1
    ld l, a
    ld a, $55
    adc a, $00
    ld h, a
    ld a, [hl]
    ld d, a
    call CellToBgAddressFromE
    ld a, l
    add a, $20
    ld l, a
    ld a, $00
    adc a, h
    ld h, a
    ld a, d
    swap a
    and a, $0f
    add a, $e8
    ld [hl+], a
    ld a, d
    and a, $0f
    add a, $e8
    ld [hl], a
    pop hl
    jr .L_00_27b1
.L_00_27dd:
    pop hl
    call DrawFloorItems
    jp FindBombableCells
CellToBgAddressFromE::  ; HL = $C100 + row*64 + col*2 for cell E; same as CellToBgAddress (0:0680) but cell in E instead of L
    ld a, e
    and a, $0f
    rlca
    ld c, a
    ld a, e
    and a, $f0
    rlca
    rlca
    ld l, a
    and a, $03
    add a, $c1
    ld h, a
    ld a, l
    and a, $c0
    add a, c
    ld l, a
    ret
ReadMapBits::  ; read B bits MSB first from the area data at HL (buffer hBitBuffer; bits left in wBitsLeft)
    push hl
    ld a, [wBitsLeft]
    ld h, a
    ldh a, [hBitBuffer]
    ld l, a
    xor a, a
.L_00_2803:
    rl l
    rla
    dec h
    jr nz, .L_00_2813
    pop hl
    ldh [hBitBuffer], a
    ld a, [hl+]
    push hl
    ld l, a
    ld h, $08
    ldh a, [hBitBuffer]
.L_00_2813:
    dec b
    jr nz, .L_00_2803
    ld b, a
    ld a, h
    ld [wBitsLeft], a
    ld a, l
    ldh [hBitBuffer], a
    pop hl
    ld a, b
    ret
SpawnCreatures::  ; spawn the area's creatures from its object list (FORMATS.md 4)
    ld c, e
    ld e, a
    rlca
    rlca
    rlca
    push af
    and a, $07
    ld d, a
    pop af
    and a, $f8
    add a, e
    ld e, a
    ld a, d
    adc a, $00
    ld d, a
    ld a, [wObjectTableSel]
    or a, a
    jr z, .L_00_2842
    ld a, e
    add a, $0a
    ld e, a
    ld a, $58
    adc a, d
    jr .L_00_2849
.L_00_2842:
    ld a, e
    add a, $af
    ld e, a
    ld a, $55
    adc a, d
.L_00_2849:
    ld d, a
    ld a, [wCreatureCount]
    cp a, $10
    ret z
    ld a, [de]
    inc de
    push af
    ld a, [de]
    ld [wBitsLeft], a
    pop af
.L_00_2858:
    ldh [hBitBuffer], a
    push de
    push bc
    ld hl, D_01_6812
.L_00_285f:
    ld e, c
    ld d, $c6
    ld a, [wBitsLeft]
    cp a, $29
    jr z, .L_00_2871
    cp a, $2f
    jr z, .L_00_2871
    cp a, $2a
    jr nz, .L_00_287c
.L_00_2871:
    ld a, [de]
    cp a, $0b
    ld a, $00
    jr z, .L_00_287d
    ld a, $0b
    jr .L_00_287d
.L_00_287c:
    ld a, [de]
.L_00_287d:
    call CheckCellForSpawn
    jr nz, .L_00_288f
    ld a, [hl+]
    or a, a
    jr nz, .L_00_2889
    pop bc
    pop de
    ret
.L_00_2889:
    pop bc
    push bc
    add a, c
    ld c, a
    jr .L_00_285f
.L_00_288f:
    push bc
    ld a, $02
    ld [rROMB], a
    call FindFreeCreatureSlot
    ld a, $01
    ld [rROMB], a
    ld l, c
    ld h, b
    pop bc
    ld a, c
    ld b, a
    and a, $0f
    ld [hl+], a
    ld a, b
    swap a
    and a, $0f
    ld [hl+], a
    pop bc
    pop de
    push bc
    push de
    ld a, [de]
    inc de
    ld [hl+], a
    xor a, a
    ld [hl+], a
    ld [hl+], a
    ld [hl+], a
    ld a, [wSpawnHpAccum]
    ld [hl+], a
    ld c, a
    ld a, [de]
    add a, c
    ld [wSpawnHpAccum], a
    ld c, $07
.L_00_28c2:
    ld a, [de]
    inc de
    ld [hl+], a
    dec c
    jr nz, .L_00_28c2
    xor a, a
    ld [hl+], a
    ld [hl], a
    call LoadCreatureSpriteFromSlot
    pop de
    pop bc
    ld a, [wCreatureCount]
    inc a
    ld [wCreatureCount], a
    cp a, $10
    ret z
    ldh a, [hBitBuffer]
    dec a
    jp nz, .L_00_2858
    ret
LoadCreatureSpriteFromSlot::  ; HL=creature slot: read its graphic byte (slot+2) and fall into LoadCreatureSprite (0:$28e8)
    ld a, l
    and a, $f0
    or a, $02
    ld l, a
    ld a, [hl]
LoadCreatureSprite::  ; load a creature's sprite frames into VRAM $8800+n*128 (dedup via $C580); bit6=PeopleGfx else CreatureGfx; bit7=large (6 frames). A=sprite byte HL=slot
    ld c, a
    push hl
    and a, $81
    ld d, a
    res 0, c
    ld a, [wNextOamIndex]
    or a, a
    jr z, .L_00_291b
    ld b, a
    ld hl, wOamSpriteGfx
    cp a, $10
    jr z, .L_00_290c
    cp a, $0e
    jr nz, .L_00_2907
    ld a, [wTwoPlayer]
    or a, a
    jr nz, .L_00_290c
.L_00_2907:
    ld a, [hl+]
    cp a, c
    jr nz, .L_00_2918
    dec l
.L_00_290c:
    ld a, l
    and a, $0f
    rlca
    add a, $20
    rlca
    rlca
    pop hl
    xor a, d
    ld [hl], a
    ret
.L_00_2918:
    dec b
    jr nz, .L_00_2907
.L_00_291b:
    ld a, [wNextOamIndex]
    ld b, a
    inc a
    ld [wNextOamIndex], a
    dec a
    add a, $80
    ld l, a
    ld h, $c5
    ld a, c
    ld [hl], a
    ld a, b
    rlca
    add a, $20
    rlca
    rlca
    ld e, l
    pop hl
    push de
    xor a, d
    ld [hl], a
    ld a, b
    rrca
    ld b, a
    and a, $80
    ld l, a
    ld a, b
    and a, $07
    add a, $88
    ld h, a
    ld a, $06
    ld [rROMB], a
    ld de, CreatureGfx
    bit 6, c
    jr z, .L_00_2956
    ld de, PeopleGfx
    ld a, $01
    ld [rROMB], a
.L_00_2956:
    ld a, c
    and a, $3f
    rrca
    rrca
    ld c, a
    and a, $0f
    add a, d
    ld d, a
    ld a, c
    and a, $c0
    add a, e
    ld e, a
    ld a, d
    adc a, $00
    ld d, a
    call WaitVBlankCopy64
    call WaitVBlankCopy64
    pop bc
    bit 7, b
    jr z, .L_00_2990
    ld b, $c5
    ld a, $ff
    inc c
    ld [bc], a
    inc c
    ld [bc], a
    ld a, [wNextOamIndex]
    inc a
    inc a
    ld [wNextOamIndex], a
    call WaitVBlankCopy64
    call WaitVBlankCopy64
    call WaitVBlankCopy64
    call WaitVBlankCopy64
.L_00_2990:
    ld a, $01
    ld [rROMB], a
    ret
HandleSpecialCellStep::  ; react to a special cell graphic: pick up items ($03/$10/$11) / push boulders ($12/$05) / open screens ($3F). cross-lane B4
    and a, $bf
    cp a, $3f
    jr nz, .L_00_29c3
    push af
    ld a, [wAbyssFlag]
    or a, a
    jr z, .L_00_29c2
    push bc
    push hl
    push de
    ld a, $03
    ld [rROMB], a
    ld de, D_03_5900
    ld hl, $dc00
    call WaitVBlankCopy64
    ld a, $01
    ld [rROMB], a
    call LoadSurfaceAtlas
    pop de
    pop hl
    pop bc
    pop af
    xor a, a
    ret
.L_00_29c2:
    pop af
.L_00_29c3:
    cp a, $14
    jr z, .L_00_29f9
    cp a, $03
    jr z, .L_00_29db
    cp a, $10
    jr z, .L_00_29d7
    cp a, $11
    jr nz, .L_00_2a1e
    ld a, $1f
    jr .L_00_29dd
.L_00_29d7:
    ld a, $1e
    jr .L_00_29dd
.L_00_29db:
    ld a, $1d
.L_00_29dd:
    push hl
    push de
    ld e, $20
    ld hl, wPlayerRecord
.L_00_29e4:
    cp a, [hl]
    jr z, .L_00_2a00
    inc l
    dec e
    jr nz, .L_00_29e4
    ld hl, wBItem
    cp a, [hl]
    jr z, .L_00_2a00
    inc l
    cp a, [hl]
    jr z, .L_00_2a00
    xor a, a
.L_00_29f6:
    pop de
    pop hl
    ret
.L_00_29f9:
    push hl
    push de
    push bc
    ld a, $1b
    jr .L_00_2a0d
.L_00_2a00:
    ld a, [hl]
    call LinkQueueRemoveItem
    ld a, $ff
    ld [hl], a
    push bc
    call RefreshHudItemIcons
    ld a, $1a
.L_00_2a0d:
    call PlayMusicLinked
    pop bc
    push bc
    ld l, c
    ld h, $02
    call DrawGraphicAtCell
    pop bc
    ld a, $02
    ld [bc], a
    jr .L_00_29f6
.L_00_2a1e:
    cp a, $1e
    jp z, .L_00_2af9
    cp a, $33
    jp z, .L_00_2af9
    cp a, $12
    jr z, .L_00_2a31
    cp a, $05
    jp nz, .L_00_2ae8
.L_00_2a31:
    ld [$c7d0], a
    ld a, [$c540]
    cp a, $01
    ret z
    push bc
    ld a, [bc]
    and a, $bf
    ldh [hBitBuffer], a
    ldh a, [hPlayerCell]
    ld c, a
.L_00_2a43:
    ld a, [wMoveStartCell]
    sub a, c
    jp z, .L_00_2ad1
    cpl
    inc a
    add a, c
    ld b, c
    ld c, a
    ld a, $01
    ld [$c540], a
    ld a, b
    and a, $f0
    jr nz, .L_00_2a62
    ld a, c
    and a, $f0
    cp a, $f0
    jr z, .L_00_2a89
    jr .L_00_2a6b
.L_00_2a62:
    cp a, $f0
    jr nz, .L_00_2a6b
    ld a, c
    and a, $f0
    jr z, .L_00_2a89
.L_00_2a6b:
    ld a, c
    and a, $0f
    jr nz, .L_00_2a79
    ld a, b
    and a, $0f
    cp a, $0f
    jr z, .L_00_2a89
    jr .L_00_2a82
.L_00_2a79:
    cp a, $0f
    jr nz, .L_00_2a82
    ld a, b
    and a, $0f
    jr z, .L_00_2a89
.L_00_2a82:
    ld b, $c6
    ld a, [bc]
    and a, $bf
    jr z, .L_00_2a8e
.L_00_2a89:
    ld b, $c6
    xor a, a
    jr .L_00_2a91
.L_00_2a8e:
    call HandleSpecialCellStep
.L_00_2a91:
    push af
    xor a, a
    ld [$c538], a
    ld [$c540], a
    pop af
    jr z, .L_00_2ae6
    ld a, $12
    call PlayMusicLinked
    ld a, c
    ld [$c541], a
    ld a, [bc]
    and a, $40
    ld b, a
    ldh a, [hBitBuffer]
    or a, b
    ld b, $c6
    ld [bc], a
    pop bc
    ld a, [bc]
    and a, $40
    ld [bc], a
    push hl
    push bc
    push de
    ld h, $00
    ld l, c
    call DrawGraphicAtCell
    ld a, [$c541]
    ld l, a
    ld a, [$c7d0]
    ld h, a
    call DrawGraphicAtCell
    call MarkProjectileHits
    pop de
    pop bc
    pop hl
    or a, $ff
    ret
.L_00_2ad1:
    ldh a, [$ff97]
    ld b, a
    ldh a, [hPlayerCell]
    cp a, b
    jr nz, .L_00_2add
    pop bc
    or a, $ff
    ret
.L_00_2add:
    cp a, c
    jr nz, .L_00_2ae6
    ld c, b
    ld b, $c6
    jp .L_00_2a43
.L_00_2ae6:
    pop bc
    ret
.L_00_2ae8:
    push af
    call CheckCellPassability
    jr nz, .L_00_2af8
    pop af
    cp a, $0b
    ret z
    ld a, [wWaterWalkTimer]
    or a, a
    ret z
    push af
.L_00_2af8:
    pop af
.L_00_2af9:
    push hl
    push bc
    push de
    xor a, a
IsCreatureAtCell::  ; C=cell A=mode: scan slots' cell and facing-adjacent cell; A=0 if found ($c528/$c538 for AI 6) else $ff
    push af
    ld a, [wRecordsSwapped]
    or a, a
    jr z, .L_00_2b16
    ld a, [wTransitionState]
    rrca
    jr c, .L_00_2b16
    ld a, [$c529]
    cp a, c
    jr z, .L_00_2b78
    ld a, [$c52a]
    cp a, c
    jr z, .L_00_2b78
.L_00_2b16:
    ld hl, $d001
    ld a, [wTransitionState]
    bit 1, a
    jr z, .L_00_2b22
    ld l, $11
.L_00_2b22:
    ld d, l
    ld a, [hl-]
    cp a, $ff
    jr z, .L_00_2b55
    swap a
    or a, [hl]
    cp a, c
    jr z, .L_00_2b62
    ld e, a
    inc l
    inc l
    inc l
    inc l
    ld a, [hl+]
    or a, a
    jr z, .L_00_2b3f
    bit 7, a
    jr nz, .L_00_2b3e
    inc e
    jr .L_00_2b3f
.L_00_2b3e:
    dec e
.L_00_2b3f:
    ld a, [hl+]
    or a, a
    jr z, .L_00_2b51
    bit 7, a
    jr nz, .L_00_2b4d
    ld a, e
    add a, $10
    ld e, a
    jr .L_00_2b51
.L_00_2b4d:
    ld a, e
    sub a, $10
    ld e, a
.L_00_2b51:
    ld a, e
    cp a, c
    jr z, .L_00_2b62
.L_00_2b55:
    ld a, d
    add a, $10
    ld l, a
    jr nc, .L_00_2b22
    pop af
    pop de
    pop bc
    pop hl
    or a, $ff
    ret
.L_00_2b62:
    pop af
    push af
    or a, a
    jr nz, .L_00_2b78
    ld a, d
    ld [wAdjacentPersonSlot], a
    ld l, d
    set 3, l
    ld a, [hl]
    cp a, $06
    jr nz, .L_00_2b78
    ld [$c538], a
    jr .L_00_2b55
.L_00_2b78:
    pop af
    pop de
    pop bc
    pop hl
    xor a, a
    ret
CopyWindowMapStrip::  ; copy 18 tile pairs from $9c00 to $9c16 walking the window map rows (HUD box refresh)
    ld hl, $9c00
    ld de, $9c16
    ld c, $12
    call WaitLY145
.L_00_2b89:
    ld a, [hl+]
    ld [de], a
    ld a, [hl]
    inc de
    ld [de], a
    ld a, l
    add a, $1f
    ld l, a
    ld a, $00
    adc a, h
    ld h, a
    ld a, e
    add a, $1f
    ld e, a
    ld a, $00
    adc a, d
    ld d, a
    dec c
    jr nz, .L_00_2b89
    ret
BlankHudWindow::  ; fill 9 rows x 2 tiles of the HUD window from $9c04 with tile $e6 (blank)
    ld d, $12
    jr nz, .L_00_2ba8
    ld d, $14
.L_00_2ba8:
    ld hl, $9c04
    ld c, $09
.L_00_2bad:
    ld b, $02
.L_00_2baf:
    ld a, $e6
    ld e, d
    push hl
.L_00_2bb3:
    ld [hl+], a
    dec e
    jr nz, .L_00_2bb3
    pop hl
    ld a, l
    add a, $20
    ld l, a
    ld a, $00
    adc a, h
    ld h, a
    dec b
    jr nz, .L_00_2baf
    dec c
    jr nz, .L_00_2bad
    ret
Copy64Blocks32::  ; B=$20 then Copy64Blocks: 32 blocks of 64 bytes
    ld b, $20
Copy64Blocks::  ; copy B blocks of 64 bytes from DE to HL
    ld c, $40
.L_00_2bcb:
    ld a, [de]
    ld [hl+], a
    inc de
    dec c
    jr nz, .L_00_2bcb
    dec b
    jr nz, Copy64Blocks
    ret
OpenTextBox::  ; save shadow OAM to wTileOut
    push hl
    push de
    ld a, d
    ldh [hBitBuffer], a
    call SaveAndClearOam
    xor a, a
    ldh [rBGP], a
    ldh [rOBP0], a
    call WaitLY145
    call $ff80
    call LongDelay
    call LcdOff
    ld a, $e4
    ldh [rBGP], a
    ldh [rOBP0], a
    ldh a, [hBitBuffer]
    inc a
    push af
    call nz, CopyWindowMapStrip
    pop af
    call BlankHudWindow
    call SaveScrollSet20
    ld hl, $d800
    ld de, $9000
    call Copy64Blocks32
    ld hl, $d700
    ld de, $8800
    ld b, $04
    call Copy64Blocks
    ld hl, $d500
    ld de, $8a00
    ld b, $08
    call Copy64Blocks
    ld hl, $d400
    ld de, $8d40
    ld b, $04
    call Copy64Blocks
    ld hl, $9000
    ld de, $4900
    ld b, $03
    ld a, $03
    ld [rROMB], a
    call Copy64Blocks
    ld a, $01
    ld [rROMB], a
    ld hl, $9c15
    ldh a, [hBitBuffer]
    ld b, a
    inc a
    jr nz, .L_00_2c4c
    inc l
    inc l
.L_00_2c4c:
    ld a, $04
    ld [$9c04], a
    inc a
    ld [$9e24], a
    inc a
    ld [hl], a
    ld hl, $9e35
    inc b
    jr nz, .L_00_2c5f
    inc l
    inc l
.L_00_2c5f:
    dec b
    inc a
    ld [hl], a
    ld hl, $9c05
    ld de, $9e25
    ld c, $10
    inc b
    jr nz, .L_00_2c6f
    inc c
    inc c
.L_00_2c6f:
    dec b
    ld a, $08
.L_00_2c72:
    ld [hl+], a
    ld [de], a
    inc e
    dec c
    jr nz, .L_00_2c72
    ld hl, $9c24
    ld de, $9c35
    ld c, $10
    inc b
    jr nz, .L_00_2c85
    inc e
    inc e
.L_00_2c85:
    ld a, $09
    ld [hl], a
    ld [de], a
    ld a, l
    add a, $20
    ld l, a
    ld a, $00
    adc a, h
    ld h, a
    ld a, e
    add a, $20
    ld e, a
    ld a, $00
    adc a, d
    ld d, a
    dec c
    jr nz, .L_00_2c85
    ld a, $02
    ld [rROMB], a
    ld de, $8d40
    pop hl
    ld a, h
    inc a
    jr z, .L_00_2ce2
    inc a
    jr z, .L_00_2ce2
    ld c, $04
.L_00_2cae:
    ld b, $40
.L_00_2cb0:
    ld a, [hl+]
    ld [de], a
    inc de
    dec b
    jr nz, .L_00_2cb0
    dec c
    jr nz, .L_00_2cae
    ld a, $d4
    pop hl
    push hl
    ld [hl+], a
    inc a
    ld [hl+], a
    inc a
    ld [hl+], a
    inc a
    ld [hl], a
    inc a
    ld l, $66
    ld [hl+], a
    inc a
    ld [hl+], a
    inc a
    ld [hl+], a
    inc a
    ld [hl], a
    inc a
    ld l, $86
    ld [hl+], a
    inc a
    ld [hl+], a
    inc a
    ld [hl+], a
    inc a
    ld [hl], a
    inc a
    ld l, $a6
    ld [hl+], a
    inc a
    ld [hl+], a
    inc a
    ld [hl+], a
    inc a
    ld [hl], a
.L_00_2ce2:
    pop hl
    ld a, $03
    ld [rROMB], a
    ld hl, FontUpper
    ld de, $8a00
    ld bc, $01c0
    call CopyBytes
    ld a, $01
    ld [rROMB], a
    ret
ItemIconAddress::  ; DE = InventoryIcons (3:$4b00) + A*64: the item picture frame
    rrca
    rrca
    ld d, a
    and a, $c0
    add a, $00
    ld e, a
    ld a, d
    adc a, $00
    and a, $1f
    add a, $4b
    ld d, a
    ret
UseItem2P::  ; 2P: set player cell to slot0
    push de
    ld hl, wCreatureSlots
    ld a, [hl+]
    ld c, a
    ld a, [hl]
    swap a
    or a, c
    ldh [$ff97], a
    ldh [hPlayerCell], a
    call SwapPlayerAndPartner
    pop hl
    call UseItemPartnerDir
    jp SwapPlayerAndPartner
UseItemPartnerDir::  ; 2P: $c533=$c559 (partner facing)
    ld b, $00
    ld a, [wActivePlayer]
    push af
    ld a, [$c559]
    ld [wActivePlayer], a
    call UseEquippedItem
    pop af
    ld [wActivePlayer], a
    ret
UseEquippedItem::  ; HL=$d125/$d126 (B/A item): check cooldowns $d136-$d139
    ld a, [hl]
    cp a, $ff
    ret z
    ld c, a
    ld a, l
    ldh [hBitBuffer], a
    sub a, $25
    ld e, a
    add a, $36
    ld [wSpriteAnimIdx], a
    ld l, a
    ld h, $d1
    ld a, [hl]
    or a, a
    ret nz
    ld a, e
    add a, $38
    ld l, a
    ld a, [hl]
    or a, a
    ret nz
    ld a, $20
    ld [hl], a
    ld a, c
    cp a, $2d
    jp z, UseFishingRod
    cp a, $31
    jp z, UseSummonItem
    cp a, $32
    jp z, UseHealingPotion
    cp a, $2e
    jp z, UseWaterWalkItem
    cp a, $33
    jp z, UsePickaxe
    cp a, $34
    jp z, UseBombItem
    cp a, $37
    jp z, UseBombItem
    cp a, $17
    jr z, .L_00_2d83
    cp a, $06
    jr nz, .L_00_2daa
.L_00_2d83:
    ld hl, wPlayerRecord
    ld d, $20
.L_00_2d88:
    ld a, [hl]
    cp a, c
    jr z, .L_00_2da3
    inc l
    dec d
    jr nz, .L_00_2d88
    ldh a, [hBitBuffer]
    ld l, a
    ld h, $d1
    ld a, c
    call LinkQueueRemoveItem
    ld a, $ff
    ld [hl], a
    push bc
    call RefreshHudItemIcons
    pop bc
    jr .L_00_2daa
.L_00_2da3:
    ld a, c
    call LinkQueueRemoveItem
    ld a, $ff
    ld [hl], a
.L_00_2daa:
    ld a, [wActivePlayer]
    ld e, a
    ld a, $80
    bit 7, e
    jr nz, .L_00_2dc4
    rrca
    bit 6, e
    jr nz, .L_00_2dc4
    rrca
    bit 5, e
    jr nz, .L_00_2dc4
    rrca
    bit 6, e
    jr nz, .L_00_2dc4
    ld a, e
.L_00_2dc4:
    ld [wActivePlayer], a
    ld a, [wSummonTimer]
    or a, a
    jr z, .L_00_2dd7
    ld a, $01
    ld [wSummonTimer], a
    push bc
    call UpdateSummon
    pop bc
.L_00_2dd7:
    ld a, c
FireProjectile::  ; A=projectile/spell type ($c545): direction $c533
    ld [wProjectileType], a
    cp a, $7b
    jr nz, .L_00_2de5
    ldh a, [hPlayerCell]
    ld c, a
    jp SpawnBurst
.L_00_2de5:
    ld c, $00
    ld hl, RstReset
    cp a, $07
    jr nz, .L_00_2df7
    ld hl, PartnerMoveCell
    ld de, $8001
    inc c
    jr .L_00_2e65
.L_00_2df7:
    cp a, $01
    jr nz, .L_00_2e05
    ld hl, $0020
    ld de, $5000
    ld a, $05
    jr .L_00_2e65
.L_00_2e05:
    cp a, $05
    jr nz, .L_00_2e13
    ld hl, $48e0
    ld de, TwoPlayerMainLoop
    ld a, $08
    jr .L_00_2e65
.L_00_2e13:
    cp a, $06
    jr nz, .L_00_2e21
    ld hl, $d028
    ld de, $3000
    ld a, $0b
    jr .L_00_2e65
.L_00_2e21:
    ld e, $00
    cp a, $f2
    jr z, .L_00_2e2d
    cp a, $f0
    jr nz, .L_00_2e3c
    ld e, $05
.L_00_2e2d:
    ld hl, PartnerMoveCell
    call Random
    and a, $30
    add a, $10
    ld d, a
    ld a, $02
    jr .L_00_2e65
.L_00_2e3c:
    cp a, $02
    jr nz, .L_00_2e4a
    ld hl, $0800
    ld de, $7001
    ld a, $05
    jr .L_00_2e65
.L_00_2e4a:
    cp a, $13
    jr nz, .L_00_2e59
    ld hl, $1820
    ld de, $8002
    inc c
    ld a, $09
    jr .L_00_2ed8
.L_00_2e59:
    cp a, $11
    jr nz, .L_00_2e67
    ld hl, $2020
    ld de, $3001
    ld a, $0a
.L_00_2e65:
    jr .L_00_2ed8
.L_00_2e67:
    cp a, $f1
    jr nz, .L_00_2e75
    ld hl, $2020
    ld de, $2001
    ld a, $ff
    jr .L_00_2ed8
.L_00_2e75:
    cp a, $0f
    jr nz, .L_00_2e83
    ld hl, $5880
    ld de, $5000
    ld a, $18
    jr .L_00_2ed8
.L_00_2e83:
    cp a, $78
    jr nz, .L_00_2e90
    ld hl, $2800
    ld de, $f001
    xor a, a
    jr .L_00_2ed8
.L_00_2e90:
    cp a, $79
    jr nz, .L_00_2e9f
    ld hl, $1820
    ld de, $8000
    inc c
    ld a, $09
    jr .L_00_2ed8
.L_00_2e9f:
    cp a, $7a
    jr nz, .L_00_2eae
    ld hl, $38a0
    ld de, $8001
    inc c
    ld a, $07
    jr .L_00_2ed8
.L_00_2eae:
    cp a, $17
    jr nz, .L_00_2ebe
    ld hl, $d400
    ld de, rSC
    ld b, $f0
    ld a, $19
    jr .L_00_2e65
.L_00_2ebe:
    ld e, $00
    cp a, $19
    jr z, .L_00_2ecf
    inc e
    cp a, $1a
    jr z, .L_00_2ecf
    inc e
    inc e
    cp a, $1b
    jr nz, .L_00_2ed8
.L_00_2ecf:
    ld hl, $1000
    ld d, $20
    ld a, $06
    jr .L_00_2e65
.L_00_2ed8:
    ld [wProjectileSprite], a
    ld a, c
    ld [wProjectileMpCost], a
    or a, a
    jr z, .L_00_2ef2
    ld a, [wRecordsSwapped]
    or a, a
    jr nz, .L_00_2eed
    ld a, b
    cp a, $04
    jr nz, .L_00_2ef2
.L_00_2eed:
    ld a, [wMp]
    or a, a
    ret z
.L_00_2ef2:
    ld a, h
    or a, l
    ret z
    ld a, b
    and a, $04
    or a, l
    ld l, a
    ld a, h
    ldh [hBitBuffer], a
    ld a, l
    ldh [$ff90], a
    ld a, d
    ld [wBitsLeft], a
    ld a, b
    and a, $f0
    or a, e
    ld [$c534], a
    ld b, h
    xor a, a
    ld h, a
    ld l, a
    ldh a, [hPlayerCell]
    ld e, a
    swap a
    and a, $0f
    ld d, a
    ld a, e
    and a, $0f
    ld e, a
    ld a, [wActivePlayer]
    ld c, a
    and a, $f0
    ret z
    rla
    jr nc, .L_00_2f2a
    ld a, d
    cp a, $0f
    ret z
    inc h
.L_00_2f2a:
    bit 6, c
    jr z, .L_00_2f32
    ld a, d
    or a, a
    ret z
    dec h
.L_00_2f32:
    bit 5, c
    jr z, .L_00_2f3c
    ld a, e
    or a, a
    ret z
    dec l
    set 2, b
.L_00_2f3c:
    bit 4, c
    jr z, .L_00_2f47
    ld a, e
    cp a, $0f
    ret z
    inc l
    set 2, b
.L_00_2f47:
    ldh a, [$ff90]
    rla
    jr c, .L_00_2f54
    ldh a, [hBitBuffer]
    and a, $f8
    cp a, $d0
    jr nz, .L_00_2f57
.L_00_2f54:
    ldh a, [hBitBuffer]
    ld b, a
.L_00_2f57:
    ld a, [wProjectileSprite]
    cp a, $06
    jr nz, .L_00_2f65
    ld a, c
    and a, $90
    jr z, .L_00_2f65
    inc b
    inc b
.L_00_2f65:
    ldh a, [hPlayerCell]
    ld c, a
    ld a, l
    add a, e
    ld e, a
    ld a, h
    add a, d
    swap a
    add a, e
    ld e, a
    ld a, [wProjectileSprite]
    cp a, $ff
    jr z, .L_00_2f84
    cp a, $19
    jr z, .L_00_2f84
    cp a, $0a
    jr z, .L_00_2f84
    cp a, $06
    jr nz, .L_00_2f88
.L_00_2f84:
    ld hl, RstReset
    ld c, e
.L_00_2f88:
    ld d, $c6
    ld a, [de]
    cp a, $1d
    jr z, .L_00_2f9c
    cp a, $38
    jr nz, .L_00_2fa1
    ld a, [wProjectileSprite]
    cp a, $07
    ld a, $38
    jr nz, .L_00_2fa1
.L_00_2f9c:
    ld b, d
    ld c, e
    jp SpawnCellEffect
.L_00_2fa1:
    call IsCellProjectilePassable
    jr z, .L_00_2faa
    call CheckCellPassability
    ret z
.L_00_2faa:
    call FindFreeSlotD300
    ret nz
    push de
    ld d, $c7
    ld a, e
    rrca
    rrca
    rrca
    and a, $1f
    or a, $a0
    ld e, a
    ld a, [wProjectileType]
    ld [de], a
    pop de
    push de
    ld a, b
    inc a
    ld [de], a
    inc e
    ld a, c
    and a, $0f
    ld [de], a
    inc e
    ld a, c
    swap a
    and a, $0f
    ld [de], a
    inc e
    ld a, l
    swap a
    and a, $f0
    sra a
    ld [de], a
    ld a, h
    inc e
    swap a
    and a, $f0
    sra a
    ld [de], a
    inc e
    ldh a, [$ff90]
    ld [de], a
    inc e
    ld a, [wBitsLeft]
    or a, $08
    ld [de], a
    inc e
    ld a, [$c534]
    ld [de], a
    pop de
    call LinkQueueCreatureSpawn
    ld l, e
    ld a, [wSpriteAnimIdx]
    ld b, a
    and a, $f0
    cp a, $e0
    jp z, .L_00_3088
    cp a, $f0
    jp z, .L_00_3050
    ld e, b
    ld d, $d1
    ld a, [wProjectileMpCost]
    ld c, a
    ld a, [wMp]
    sub a, c
    ld [wMp], a
    push hl
    push de
    ld a, [wProjectileSprite]
    cp a, $ff
    call nz, PlayMusicLinked
    call DrawMpBar
    call UpdatePlayerSpriteFrame
    ld a, [wTwoPlayer]
    or a, a
    jr z, .L_00_3042
    ld b, $ff
    ld a, [wActivePlayer]
    or a, $08
.L_00_3031:
    inc b
    rlca
    jr nc, .L_00_3031
    res 2, b
    ld a, [wRecordsSwapped]
    and a, $04
    or a, $a0
    or a, b
    call QueueEventByte
.L_00_3042:
    pop de
    pop hl
    ld a, [wProjectileType]
    cp a, $17
    jr z, .L_00_3058
.L_00_304b:
    ld a, l
    inc a
    ld [de], a
    jr .L_00_3058
.L_00_3050:
    ld a, [wProjectileSprite]
    cp a, $ff
    call nz, PlayMusicPreserveAf
.L_00_3058:
    ld a, [wProjectileSprite]
    cp a, $0a
    jr nz, .L_00_3087
    ldh a, [hPlayerCell]
    push af
    ld h, $d3
    inc l
    ld a, [hl+]
    ld c, a
    ld a, [hl+]
    swap a
    or a, c
    ldh [hPlayerCell], a
    xor a, a
    ld [hl+], a
    ld [hl+], a
    ld a, $f0
    ld [wSpriteAnimIdx], a
    ld a, [hl+]
    and a, $04
    jr nz, .L_00_307e
    inc l
    ld a, [hl]
    and a, $f0
.L_00_307e:
    ld b, a
    ld a, $f1
    call FireProjectile
    pop af
    ldh [hPlayerCell], a
.L_00_3087:
    ret
.L_00_3088:
    ld d, $d0
    ld a, b
    swap a
    and a, $f0
    or a, $03
    ld e, a
    ld a, [wProjectileSprite]
    inc a
    jr z, .L_00_30b6
    ld a, [de]
    or a, a
    jr z, .L_00_30a2
    ld a, [wProjectileSprite]
    call PlayMusicPreserveAf
.L_00_30a2:
    ld a, [wTwoPlayer]
    or a, a
    jr z, .L_00_30b6
    ld a, b
    and a, $0f
    or a, $80
    call QueueEventByte
    ld a, [wProjectileSprite]
    call QueueEventByte
.L_00_30b6:
    ld a, e
    or a, $0f
    ld e, a
    jp .L_00_304b
FindFreeSlotD300::  ; DE = the first zero 8-byte slot in $d300-$d3ff
    ld de, wProjectileRecords
.L_00_30c0:
    ld a, [de]
    or a, a
    jr z, .L_00_30cb
    ld a, e
    add a, $08
    ld e, a
    jr nz, .L_00_30c0
    inc e
.L_00_30cb:
    ret
ResolveCombatHits::  ; build creature facing-cell list $cd00 and projectile list $cd20
    ld hl, wCreatureSlots
    ld de, $d800
    ld c, $10
.L_00_30d4:
    ld a, [hl+]
    ld [de], a
    inc e
    dec c
    jr nz, .L_00_30d4
    ld hl, wCreatureSlots
    ld de, wCreatureTargets
.L_00_30e0:
    ld bc, rIE
    ld a, [hl+]
    cp a, $ff
    jr z, .L_00_311a
    swap a
    ld b, a
    ld a, [hl+]
    swap a
    ld c, a
    inc l
    inc l
    ld a, [hl+]
    or a, a
    jr z, .L_00_3104
    cpl
    inc a
    bit 7, a
    jr z, .L_00_3100
    add a, $10
    or a, b
    jr .L_00_3103
.L_00_3100:
    add a, $f0
    add a, b
.L_00_3103:
    ld b, a
.L_00_3104:
    ld a, [hl-]
    dec l
    dec l
    dec l
    or a, a
    jr z, .L_00_311a
    cpl
    inc a
    bit 7, a
    jr z, .L_00_3116
    add a, $10
    or a, c
    jr .L_00_3119
.L_00_3116:
    add a, $f0
    add a, c
.L_00_3119:
    ld c, a
.L_00_311a:
    ld a, b
    ld [de], a
    inc e
    ld a, c
    ld [de], a
    inc e
    ld a, l
    add a, $0f
    ld l, a
    jr nc, .L_00_30e0
    ld hl, wProjectileRecords
.L_00_3129:
    ld bc, rIE
    ld a, [hl+]
    or a, a
    jp z, .L_00_31d9
    ld a, [hl+]
    swap a
    ld b, a
    ld a, [hl+]
    swap a
    ld c, a
    ld a, [hl+]
    or a, a
    jr z, .L_00_314c
    cpl
    inc a
    bit 7, a
    jr z, .L_00_3148
    add a, $10
    or a, b
    jr .L_00_314b
.L_00_3148:
    add a, $f0
    add a, b
.L_00_314b:
    ld b, a
.L_00_314c:
    ld a, [hl+]
    or a, a
    jr z, .L_00_315f
    cpl
    inc a
    bit 7, a
    jr z, .L_00_315b
    add a, $10
    or a, c
    jr .L_00_315e
.L_00_315b:
    add a, $f0
    add a, c
.L_00_315e:
    ld c, a
.L_00_315f:
    ld a, [hl]
    bit 4, a
    jp z, .L_00_31d5
    push hl
    push de
    ldh a, [rSCY]
    add a, $40
    ld e, a
    ldh a, [rSCX]
    add a, $40
    ld d, a
    sub a, b
    add a, $0a
    cp a, $14
    jr nc, .L_00_3188
    ld a, e
    sub a, c
    add a, $0a
    cp a, $14
    jr nc, .L_00_3188
    res 4, [hl]
    res 6, [hl]
    set 1, [hl]
    jr .L_00_31d0
.L_00_3188:
    dec l
    ld a, [hl]
    or a, a
    jr z, .L_00_3195
    cp a, $10
    jr z, .L_00_3195
    cp a, $f0
    jr nz, .L_00_31ab
.L_00_3195:
    ld a, e
    sub a, c
    add a, $08
    cp a, $10
    jr nc, .L_00_31a1
    xor a, a
    ld [hl], a
    jr .L_00_31ab
.L_00_31a1:
    ld a, e
    ld e, $10
    cp a, c
    jr nc, .L_00_31a9
    ld e, $f0
.L_00_31a9:
    ld a, e
    ld [hl], a
.L_00_31ab:
    dec l
    ld a, [hl]
    or a, a
    jr z, .L_00_31b8
    cp a, $10
    jr z, .L_00_31b8
    cp a, $f0
    jr nz, .L_00_31d0
.L_00_31b8:
    ld a, d
    sub a, b
    add a, $08
    cp a, $10
    jr nc, .L_00_31c4
    xor a, a
    ld [hl], a
    jr .L_00_31d0
.L_00_31c4:
    ld a, d
    ld d, $10
    cp a, b
    jr nc, .L_00_31cc
    ld d, $f0
.L_00_31cc:
    ld a, d
    ld [hl], a
    jr .L_00_31d0
.L_00_31d0:
    dec l
    pop de
    pop hl
    jr .L_00_31d9
.L_00_31d5:
    dec l
    dec l
    dec l
    dec l
.L_00_31d9:
    ld a, b
    ld [de], a
    inc e
    ld a, c
    ld [de], a
    inc e
    ld a, l
    add a, $07
    ld l, a
    jp nc, .L_00_3129
    ld de, wProjectileTargets
.L_00_31e9:
    ld a, [de]
    inc e
    cp a, $ff
    jr nz, .L_00_31f6
.L_00_31ef:
    inc e
    ld a, e
    cp a, $60
    jr nz, .L_00_31e9
    ret
.L_00_31f6:
    ld hl, wCreatureTargets
    ld c, $10
    ld b, a
.L_00_31fc:
    ld a, [hl+]
    sub a, b
    add a, $05
    cp a, $0a
    jr nc, .L_00_320c
    ld a, [de]
    sub a, [hl]
    add a, $05
    cp a, $0a
    jr c, .L_00_3243
.L_00_320c:
    inc l
    dec c
    jr nz, .L_00_31fc
    ld a, [wTwoPlayer]
    or a, a
    jr z, .L_00_321c
    ld a, [wTransitionState]
    rrca
    jr c, .L_00_31ef
.L_00_321c:
    ld a, b
    ld hl, rSCX
    sub a, [hl]
    sub a, $3b
    cp a, $0a
    jr nc, .L_00_31ef
    dec l
    ld a, [de]
    sub a, [hl]
    sub a, $3b
    cp a, $0a
    jr nc, .L_00_31ef
    push de
    ld a, e
    sub a, $21
    rlca
    rlca
    add a, $05
    ld l, a
    ld h, $d3
    bit 2, [hl]
    jp z, .L_00_33df
    pop de
    jr .L_00_31ef
.L_00_3243:
    push de
    push hl
    ld a, e
    sub a, $21
    rlca
    rlca
    ld l, a
    ld h, $d3
    ld a, [hl]
    bit 0, a
    jr nz, .L_00_3258
    add a, $02
    ld e, a
    ld d, $c0
    ld a, [de]
.L_00_3258:
    and a, $fe
    cp a, $30
    jr z, .L_00_3262
    cp a, $34
    jr nz, .L_00_3266
.L_00_3262:
    pop hl
.L_00_3263:
    pop de
    jr .L_00_31ef
.L_00_3266:
    pop de
    ld a, e
    dec a
    rlca
    rlca
    rlca
    ld e, a
    ld d, $d0
    ld a, [wTwoPlayer]
    or a, a
    jr z, .L_00_3280
    ld a, [wTransitionState]
    and a, $02
    jr z, .L_00_3280
    ld a, e
    or a, a
    jr z, .L_00_3263
.L_00_3280:
    push hl
    ld h, $c7
    ld a, l
    rrca
    rrca
    rrca
    and a, $1f
    or a, $a0
    ld l, a
    ld a, [hl]
    ld [wProjectileType], a
    pop hl
    push hl
    ld a, l
    add a, $07
    ld l, a
    ld a, [hl]
    and a, $f0
    ld b, a
    ld a, e
    and a, $f0
    cp a, b
    push af
    ld a, [hl-]
    and a, $07
    inc a
    rlca
    rlca
    rlca
    ld b, a
    dec l
    ld a, [hl]
    bit 2, a
    jr nz, .L_00_32b1
    pop af
    jr z, .L_00_3262
    push af
.L_00_32b1:
    pop af
    call CheckProjectileImmunity
    jr nz, .L_00_32bb
    set 1, [hl]
    jr .L_00_3262
.L_00_32bb:
    bit 0, [hl]
    jr nz, .L_00_3262
    push de
    inc e
    inc e
    inc e
    ld a, [de]
    pop de
    or a, a
    jr z, .L_00_32cd
    ld a, $01
    call PlayMusicPreserveAf
.L_00_32cd:
    ld a, [wTwoPlayer]
    or a, a
    jr z, .L_00_32ec
    ld a, e
    or a, a
    jr nz, .L_00_32e0
    ld a, $af
    call QueueEventByte
    ld a, $0c
    jr .L_00_32e9
.L_00_32e0:
    swap a
    or a, $80
    call QueueEventByte
    ld a, $01
.L_00_32e9:
    call QueueEventByte
.L_00_32ec:
    set 1, [hl]
    ld a, e
    ld c, e
    add a, $08
    ld e, a
    ld a, [de]
    sub a, b
    ld [de], a
    jr c, .L_00_32fb
    jp nz, .L_00_3374
.L_00_32fb:
    ld a, [wTwoPlayer]
    or a, a
    jr z, .L_00_330b
    ld a, c
    and a, $f0
    swap a
    or a, $90
    call QueueEventByte
.L_00_330b:
    call AwardKillScore
    call KillCreature
    ldh a, [hBitBuffer]
    ld c, a
    and a, $f0
    cp a, $90
    jr nz, .L_00_3328
    ldh a, [$ff90]
    ld l, a
    ld h, $c6
    ld a, $05
    ld [hl], a
    ld h, a
    call DrawGraphicAtCell
    jr .L_00_3371
.L_00_3328:
    cp a, $a0
    jr nz, .L_00_3334
    ldh a, [$ff90]
    ld c, a
    call SpawnBurst
    jr .L_00_3371
.L_00_3334:
    ld a, c
    and a, $c0
    cp a, $80
    jr z, .L_00_3371
    swap a
    ld b, a
    call Random
    and a, b
    jr nz, .L_00_3371
    ld b, $09
    ld a, c
    and a, $30
    jr z, .L_00_3358
    ld b, $10
    cp a, $20
    jr z, .L_00_3358
    ld b, $15
    cp a, $10
    jr z, .L_00_3358
    dec b
.L_00_3358:
    ldh a, [$ff90]
    ld l, a
    ld a, [wTwoPlayer]
    or a, a
    jr z, .L_00_336e
    ld a, $f6
    call QueueEventByte
    ld a, l
    call QueueEventByte
    ld a, b
    call QueueEventByte
.L_00_336e:
    call PlaceFloorItem
.L_00_3371:
    jp .L_00_3262
.L_00_3374:
    ld a, e
    and a, $f0
    or a, $03
    ld e, a
    cp a, $03
    jr nz, .L_00_3395
    ld a, [wTwoPlayer]
    or a, a
    jr z, .L_00_3395
    ld a, [wPartnerInvincibility]
    or a, a
    jr nz, .L_00_3371
    ld a, $24
    ld [wPartnerInvincibility], a
    push de
    ld c, b
    call ApplyDamageToPlayerRecord
    pop de
.L_00_3395:
    ld a, e
    and a, $f0
    call LinkSendFlash
    ld a, [de]
    or a, a
    jr z, .L_00_3371
    inc a
    jr z, .L_00_3371
    add a, $02
    push de
    call RegisterSpriteFlash
    pop hl
    ld a, l
    add a, $06
    ld l, a
    ld a, [hl]
    ld b, a
    and a, $7f
    cp a, $0f
    jr nz, .L_00_3371
    ld de, $d009
    inc b
.L_00_33b9:
    ld a, [de]
    cp a, b
    jr nz, .L_00_33d4
    push de
    push bc
    ld a, e
    sub a, $06
    ld e, a
    ld a, e
    and a, $f0
    call LinkSendFlash
    ld a, [de]
    or a, a
    jr z, .L_00_33d2
    add a, $03
    call RegisterSpriteFlash
.L_00_33d2:
    pop bc
    pop de
.L_00_33d4:
    ld a, e
    add a, $10
    ld e, a
    cp a, $09
    jr nz, .L_00_33b9
    jp .L_00_3262
.L_00_33df:
    set 1, [hl]
    pop de
    ld a, [wInvincibilityTimer]
    or a, a
    jp nz, .L_00_31ef
    push de
    ld a, $24
    ld [wInvincibilityTimer], a
    inc l
    inc l
    ld a, [hl]
    and a, $07
    inc a
    rlca
    rlca
    rlca
    ld c, a
    call ReduceDamageByDefense
    ld a, [wHp]
    sub a, c
    ld [wHp], a
    push af
    ld a, $03
    call LinkSendFlash
    call RegisterSpriteFlash
    call UpdateHpDisplay
    ld a, $0c
    call PlayMusicPreserveAf
    ld a, [wTwoPlayer]
    or a, a
    jr z, .L_00_3424
    ld a, $80
    call QueueEventByte
    ld a, $01
    call QueueEventByte
.L_00_3424:
    pop af
    pop de
    jr z, PlayerDeath
    jp nc, .L_00_31ef
PlayerDeath::  ; 2P: death talk + death count ($c7dc); 1P: death screen
    ld a, [wTwoPlayer]
    or a, a
    jr z, .L_00_3460
    ld a, [wTransitionState]
    and a, $02
    ld [$c50a], a
    ld a, $81
    call SetLinkStateSaveScroll
    call LinkPauseAndShowPartner
    xor a, a
    call ShowTalkRecord
    call LinkResumeSerial
    call ResetPlayerForRespawn
    ld a, [wDeathCount]
    inc a
    ld [wDeathCount], a
    cp a, $02
    ret nz
    call PlaySfx25
    ld a, $03
    ld [rROMB], a
    jp SendRecordToPartner
.L_00_3460:
    ld a, $01
    ld [wDeathFlag], a
    call PlaySfx25
    ld a, $27
    call PlayMusicPreserveAf
    call ShowDeathTrampoline
    xor a, a
    call ShowTalkRecord
    call PlayQueuedSfx
    ld hl, $d18c
    ld de, wScoreEntry
    ld b, $06
.L_00_347f:
    ld a, [hl+]
    ld [de], a
    inc e
    dec b
    jr nz, .L_00_347f
    ld a, [wDifficulty]
    ld e, a
    cp a, $02
    jr nz, .L_00_34a9
    xor a, a
    ld [wGold], a
    ld hl, wPlayerRecord
    ld c, $20
.L_00_3496:
    ld a, [hl]
    cp a, $22
    jr z, .L_00_349f
    cp a, $23
    jr nz, .L_00_34a2
.L_00_349f:
    ld a, $ff
    ld [hl], a
.L_00_34a2:
    inc l
    dec c
    jr nz, .L_00_3496
    call DrawGoldHud
.L_00_34a9:
    ld a, [wAbyssFlag]
    or a, a
    jr z, .L_00_34b7
    call RestoreHpMp
    call ResetToOverworld
    jr .L_00_34e7
.L_00_34b7:
    ld a, e
    or a, a
    jr nz, .L_00_34da
    ld a, $03
    ld [rROMB], a
    call LoadSaveOrClear
    ld a, $01
    ld [rROMB], a
    ld a, [wAreaId]
    ld b, a
    ld a, [wSavedScx]
    swap a
    ld c, a
    ld a, [wSavedScy]
    or a, c
    ld d, $01
    jr .L_00_34e9
.L_00_34da:
    ld a, [wDungeonArea]
    ld b, a
    ld a, [wDungeonSet]
    ld [wAreaSet], a
    ld a, [wDungeonCell]
.L_00_34e7:
    ld d, $00
.L_00_34e9:
    push de
    push bc
    ld b, a
    and a, $f0
    ldh [rSCY], a
    ld a, b
    and a, $0f
    swap a
    ldh [rSCX], a
    ld a, [wDifficulty]
    or a, a
    call nz, RestoreHpMp
    call InitPlayerOnRespawn
    ld hl, wSpriteFlashTable
    ld b, $10
.L_00_3506:
    ld a, [hl]
    or a, a
    jr z, .L_00_350d
    ld a, $01
    ld [hl], a
.L_00_350d:
    inc l
    inc l
    dec b
    jr nz, .L_00_3506
    pop bc
    ld a, b
    pop de
    jp WarpToArea
ApplyDamageToPlayerRecord::  ; damage C to the player record (swap for 2P)
    ld a, [wRecordsSwapped]
    or a, a
    push af
    push bc
    call z, SwapPlayerAndPartner
    call UpdateDefenseFromArmor
    pop bc
    call ReduceDamageByDefense
    ld a, $7f
    ld [$d008], a
    ld a, [wHp]
    sub a, c
    ld [wHp], a
    push af
    ld b, a
    ld a, $f0
    call QueueEventByte
    ld a, b
    call QueueEventByte
    pop af
    jr c, .L_00_3544
    jr nz, .L_00_3572
.L_00_3544:
    ld a, $aa
    call QueueEventByte
    call SavePartnerPos
    ld a, [wDeathCount]
    inc a
    ld [wDeathCount], a
    cp a, $02
    jr nz, .L_00_3562
    call PlaySfx25
    ld a, $03
    ld [rROMB], a
    jp SendRecordToPartner
.L_00_3562:
    ld a, [wTransitionState]
    and a, $01
    ld [$c50a], a
    call nz, RestoreScrollFromSave
    ld a, $82
    call SetLinkState
.L_00_3572:
    pop af
    jp z, SwapPlayerAndPartner
    ret
LinkSendFlash::  ; 2P: queue $a8 then A (sprite-flash event); 1P: no-op (A preserved)
    push af
    ld a, [wTwoPlayer]
    or a, a
    jr z, .L_00_3587
    ld a, $a8
    call QueueEventByte
    pop af
    jp QueueEventByte
.L_00_3587:
    pop af
    ret
ExpireProjectileRefs::  ; clear $d136/$d137 (player) and slot byte15 / $d176/$d177 (partner) when their $d300 projectile is freed
    ld a, [wBItemProjectile]
    dec a
    ld l, a
    ld h, $d3
    ld a, [hl]
    or a, a
    jr nz, .L_00_3597
    ld [wBItemProjectile], a
.L_00_3597:
    ld a, [wAItemProjectile]
    dec a
    ld l, a
    ld a, [hl]
    or a, a
    jr nz, .L_00_35a3
    ld [wAItemProjectile], a
.L_00_35a3:
    ld de, $d00f
.L_00_35a6:
    ld a, [de]
    or a, a
    jr z, .L_00_35b1
    dec a
    ld l, a
    ld a, [hl]
    or a, a
    jr nz, .L_00_35b1
    ld [de], a
.L_00_35b1:
    ld a, e
    add a, $10
    ld e, a
    cp a, $0f
    jr nz, .L_00_35a6
    ld a, [wTwoPlayer]
    or a, a
    ret z
    ld a, [$d176]
    dec a
    ld l, a
    ld h, $d3
    ld a, [hl]
    or a, a
    jr nz, .L_00_35cc
    ld [$d176], a
.L_00_35cc:
    ld a, [$d177]
    dec a
    ld l, a
    ld a, [hl]
    or a, a
    ret nz
    ld [$d177], a
    ret
SaveAndClearOam::  ; copy $c000-$c09f to wTileOut and zero it (save the sprites before a full-screen box)
    ld hl, $c000
    ld de, wTileOut
    ld c, $a0
.L_00_35e0:
    ld a, [hl]
    ld [de], a
    xor a, a
    ld [hl+], a
    inc e
    dec c
    jr nz, .L_00_35e0
    ret
UpdateDefenseFromArmor::  ; $d124 = defense value of equipped armor $d134 (ArmorDefenseValue)
    ld b, $00
    ld a, [wArmor]
    call ArmorDefenseValue
    ld a, b
    ld [wDefense], a
    ret
ArmorDefenseValue::  ; A=armor item: B=max(B
    ld d, $00
    or a, a
    jr nz, .L_00_35fd
    ld d, $30
.L_00_35fd:
    cp a, $0a
    jr nz, .L_00_3603
    ld d, $40
.L_00_3603:
    cp a, $0b
    jr nz, .L_00_3609
    ld d, $20
.L_00_3609:
    cp a, $20
    jr nz, .L_00_360f
    ld d, $50
.L_00_360f:
    ld a, d
    cp a, b
    jr c, .L_00_3614
    ld b, a
.L_00_3614:
    ret
ReduceDamageByDefense::  ; C=damage: C -= (C>>3)*(high nibble of $d124)
    push de
    ld a, [wDefense]
    swap a
    and a, $0f
    jr z, .L_00_3639
    ld e, a
    ld a, c
    rra
    rra
    rra
    and a, $1f
    ld d, a
.L_00_3627:
    dec e
    jr z, .L_00_362d
    add a, d
    jr .L_00_3627
.L_00_362d:
    or a, a
    jr nz, .L_00_3631
    inc a
.L_00_3631:
    ld d, a
    ld a, c
    sub a, d
    or a, a
    jr nz, .L_00_3638
    inc a
.L_00_3638:
    ld c, a
.L_00_3639:
    pop de
    ret
SetPlayerCellAndCenter::  ; hPlayerCell = A
    ldh [hPlayerCell], a
CenterScrollOnCell::  ; SCY = row*16 - $40
    ld b, a
    and a, $f0
    sub a, $40
    ldh [rSCY], a
    ld a, b
    swap a
    and a, $f0
    sub a, $40
    ldh [rSCX], a
    ret
SpawnDeathEffect::  ; fill a free $d300 record at DE (death animation
    ld a, l
    ld [de], a
    inc l
    inc l
    ld a, $30
    ld [hl+], a
    xor a, a
    ld [hl+], a
    inc l
    inc l
    ld a, $32
    ld [hl+], a
    xor a, a
    ld [hl-], a
    inc e
    ld a, b
    and a, $0f
    ld [de], a
    inc e
    ld a, b
    swap a
    and a, $0f
    ld [de], a
    inc e
    xor a, a
    ld [de], a
    inc e
    ld [de], a
    inc e
    ld a, $04
    ld [de], a
    inc e
    ld a, $17
    ld [de], a
    inc e
    xor a, a
    ld [de], a
    ret
WaitVBlankDmaSafe::  ; WaitLY145; on the link slave inhibit the OAM DMA around it
    ld a, [wLinkRole]
    cp a, $81
    jr z, .L_00_3693
    ld a, [wDmaInhibit]
    push af
    ld a, $01
    ld [wDmaInhibit], a
    call WaitLY145
    pop af
    ld [wDmaInhibit], a
    ret
.L_00_3693:
    jp WaitLY145
AllocGraphicSlot::  ; find a free hSlotGfx slot (or reclaim via 1:5210) and load graphic D's metatile into VRAM $9000+slot*64
    ld e, $0f
.L_00_3698:
    dec c
    ldh a, [c]
    inc a
    jr z, .L_00_36b2
    dec e
    jr nz, .L_00_3698
    call ReclaimGraphicSlot
    jr z, .L_00_36b2
    ld e, $10
    ld c, $a0
.L_00_36a9:
    ldh a, [c]
    and a, $bf
    ret z
    inc c
    dec e
    jr nz, .L_00_36a9
    ret
.L_00_36b2:
    ld a, d
    ldh [c], a
    push bc
    push de
    rrca
    rrca
    ld d, a
    and a, $c0
    add a, $9b
    ld e, a
    ld a, d
    adc a, $00
    and a, $3f
    add a, $68
    ld d, a
    ld a, c
    and a, $0f
    rrca
    rrca
    ld h, a
    and a, $c0
    ld l, a
    ld a, h
    and a, $3f
    add a, $90
    ld h, a
    call WaitVBlankCopy64
    pop de
    pop bc
    ret
IsProjectileActive::  ; A=projectile ref ($d136 etc): check the $d300 record's OAM tile ($20/$10) -> Z if still active
    push hl
    or a, a
    jr z, .L_00_36f8
    dec a
    ld l, a
    ld h, $d3
    ld a, [hl]
    bit 0, a
    jr nz, .L_00_36ee
    add a, $02
    ld l, a
    ld h, $c0
    ld a, [hl]
.L_00_36ee:
    and a, $f8
    cp a, $20
    jr z, .L_00_36fa
    cp a, $10
    jr z, .L_00_36fa
.L_00_36f8:
    or a, $ff
.L_00_36fa:
    pop hl
    ret
CheckProjectileImmunity::  ; A=$ff if the creature (slot bytes12/13) is immune to projectile type $c545 (ProjectileImmunityTable) else 0
    push hl
    push de
    push bc
    ld a, [wProjectileType]
    ld c, a
    ld hl, ProjectileImmunityTable
.L_00_3706:
    inc hl
    inc hl
    ld a, [hl+]
    or a, a
    jr nz, .L_00_3711
.L_00_370c:
    xor a, a
.L_00_370d:
    pop bc
    pop de
    pop hl
    ret
.L_00_3711:
    cp a, c
    jr nz, .L_00_3706
    ld a, [hl+]
    ld b, a
    ld a, [hl]
    ld c, a
    ld a, e
    and a, $f0
    or a, $0c
    ld e, a
    ld a, [de]
    and a, b
    jr nz, .L_00_370c
    inc e
    ld a, [de]
    and a, c
    jr nz, .L_00_370c
    or a, $ff
    jr .L_00_370d
RemoveCreaturesUnderPlayer::  ; kill creatures standing on the player cell or its facing-adjacent cell (on area arrival)
    ld hl, wCreatureSlots
    ld a, [wTwoPlayer]
    or a, a
    jr z, .L_00_3736
    ld l, $10
.L_00_3736:
    ldh a, [hPlayerCell]
    ld b, a
.L_00_3739:
    ld a, [hl]
    cp a, $ff
    jr z, .L_00_374c
    ld c, a
    inc l
    ld a, [hl-]
    swap a
    or a, c
    cp a, b
    jr nz, .L_00_3753
.L_00_3747:
    push hl
    call KillCreatureSlot
    pop hl
.L_00_374c:
    ld a, l
    add a, $10
    ld l, a
    jr nz, .L_00_3739
    ret
.L_00_3753:
    push hl
    inc l
    inc l
    inc l
    inc l
    ld c, a
    ld a, [hl+]
    or a, a
    jr z, .L_00_3763
    rlca
    jr c, .L_00_3762
    inc c
    inc c
.L_00_3762:
    dec c
.L_00_3763:
    swap c
    ld a, [hl]
    or a, a
    jr z, .L_00_376f
    rlca
    jr c, .L_00_376e
    inc c
    inc c
.L_00_376e:
    dec c
.L_00_376f:
    swap c
    ld a, c
    pop hl
    cp a, b
    jr z, .L_00_3747
    jr .L_00_374c
MarkProjectileHits::  ; scan $d300 projectiles against cell $c541; set record byte5 bit1 on a hit
    ld hl, wProjectileRecords
    ld d, $c0
.L_00_377d:
    ld a, [hl]
    or a, a
    jr z, .L_00_37a4
    cp a, $ff
    jr z, .L_00_37a4
    ld e, a
    ld c, $00
    call ProjectileTargetCell
    ld a, [$c541]
    cp a, b
    jr z, .L_00_379c
    ld c, $0f
    call ProjectileTargetCell
    ld a, [$c541]
    cp a, b
    jr nz, .L_00_37a4
.L_00_379c:
    push hl
    ld a, l
    add a, $05
    ld l, a
    set 1, [hl]
    pop hl
.L_00_37a4:
    ld a, l
    add a, $08
    ld l, a
    jr nz, .L_00_377d
    ret
ProjectileTargetCell::  ; DE=$d300 record C=offset: B=the cell at its screen position
    ldh a, [rSCY]
    ld b, a
    ld a, [de]
    sub a, $10
    add a, b
    add a, c
    and a, $f0
    ld b, a
    ldh a, [rSCX]
    add a, c
    ld c, a
    inc e
    ld a, [de]
    dec e
    sub a, $08
    add a, c
    and a, $f0
    swap a
    or a, b
    ld b, a
    ret
UpdatePartnerMovement::  ; cross-lane B6: 2P partner speed accumulator ($c586+=$d172) and projectile blink
    ld a, [wTwoPlayer]
    inc a
    ret nz
    ld a, [wTransitionState]
    bit 1, a
    ret nz
    ld a, $7f
    ld [$d008], a
    ld a, [$d17d]
    or a, a
    jr nz, .L_00_37f3
    ld a, [$d176]
    call IsProjectileActive
    jr z, .L_00_37ed
    ld a, [$d177]
    call IsProjectileActive
    jr nz, .L_00_37f3
.L_00_37ed:
    ld a, $01
    ld [$d17c], a
    ret
.L_00_37f3:
    ld b, $00
    ld a, [$d172]
    ld c, a
    ld a, [$c586]
    add a, c
    ld [$c586], a
    jr nc, PartnerScrollStep
    ld b, $01
PartnerScrollStep::  ; cross-lane B6: partner movement step from received joypad $c518 (mirror of UpdatePlayerMovement)
    ld a, b
    ld [wScrollStepFlag], a
    ldh a, [hPlayerCell]
    ld [$c529], a
    push af
    ldh a, [$ff97]
    ld [$c52a], a
    push af
    ld a, [$d17d]
    or a, a
    jr z, .L_00_383f
    call SwapPlayerAndPartner
    ldh a, [$ff96]
    push af
    ld hl, wCreatureSlots
    ld a, [hl+]
    ld c, a
    ld a, [hl]
    swap a
    or a, c
    ldh [hPlayerCell], a
    ldh [$ff97], a
    ld l, a
    ld h, $c6
    ld a, [hl]
    ldh [$ff96], a
    call HandlePlayerCellEffects
    pop af
    ldh [$ff96], a
    call SwapPlayerAndPartner
    jp RestorePlayerCellRegs
.L_00_383f:
    ld hl, wCreatureSlots
    ld a, [hl+]
    ld e, a
    ld a, [hl+]
    ld d, a
    inc l
    inc l
    ld a, [hl+]
    ld b, a
    ld a, [hl]
    ld c, a
    push bc
    push de
    or a, b
    ld b, a
    ld a, [wLinkCmdByte]
    ld c, a
    and a, $f0
    cp a, $c0
    jr nz, .L_00_385c
    ld c, $00
.L_00_385c:
    ld a, [$c52c]
    cpl
    and a, c
    push af
    ld a, [$c52c]
    and a, c
    jr nz, .L_00_386b
    ld [$c52c], a
.L_00_386b:
    pop af
    ld c, a
    ld a, [$c51e]
    or a, a
    jr z, .L_00_3875
    ld c, $00
.L_00_3875:
    ld a, c
    ld [$c7e9], a
    and a, $f0
    jr z, PartnerMoveCell
    ld [$c559], a
PartnerMoveCell::  ; cross-lane B6: partner cell move
    ld a, b
    or a, a
    jr nz, .L_00_3889
    ld a, c
    and a, $03
    jr nz, .L_00_38f6
.L_00_3889:
    dec l
    ld a, [hl+]
    or a, a
    jr z, .L_00_3894
    rl c
    rl c
    jr .L_00_38de
.L_00_3894:
    ld a, [hl]
    rl c
    jr nc, .L_00_38ba
    bit 7, a
    jr nz, .L_00_38a9
    or a, a
    jr nz, .L_00_38f6
    ld a, d
    cp a, $0f
    jr z, .L_00_38f6
    ld a, $10
    jr .L_00_38f5
.L_00_38a9:
    cpl
    inc a
    ld b, a
    ld a, $10
    sub a, b
    dec l
    dec l
    dec l
    dec l
    dec [hl]
    inc l
    inc l
    inc l
    inc l
    jr .L_00_38f5
.L_00_38ba:
    rl c
    jr nc, .L_00_38de
    or a, a
    jr nz, .L_00_38c9
    ld a, d
    or a, a
    jr z, .L_00_38f6
    ld a, $f0
    jr .L_00_38f5
.L_00_38c9:
    bit 7, a
    jr nz, .L_00_38f6
    ld b, a
    ld a, $10
    sub a, b
    cpl
    inc a
    dec l
    dec l
    dec l
    dec l
    inc [hl]
    inc l
    inc l
    inc l
    inc l
    jr .L_00_38f5
.L_00_38de:
    ld a, [hl]
    or a, a
    jr nz, .L_00_38f6
    pop de
    push de
    ld d, e
    xor a, a
    rl c
    rra
    rl c
    rra
    ld c, a
    dec l
    ld a, l
    cp a, $04
    jr z, .L_00_3894
    jr .L_00_38f6
.L_00_38f5:
    ld [hl], a
.L_00_38f6:
    pop de
    ld l, $04
    ld a, [hl+]
    or a, [hl]
    jp z, .L_00_3a28
    xor a, a
    ld [$d17c], a
    ld hl, wCreatureSlots
    ld a, [hl+]
    ld d, a
    ld a, [hl+]
    ld e, a
    swap a
    or a, d
    ld c, a
    ld a, [wTransitionState]
    rrca
    jr c, .L_00_391f
    ldh a, [hPlayerCell]
    cp a, c
    jp z, .L_00_3a77
    ldh a, [$ff97]
    cp a, c
    jp z, .L_00_3a77
.L_00_391f:
    inc l
    inc l
    ld a, [hl+]
    or a, a
    jr z, .L_00_392c
    inc d
    bit 7, a
    jr z, .L_00_392c
    dec d
    dec d
.L_00_392c:
    ld a, [hl]
    or a, a
    jr z, .L_00_3937
    inc e
    bit 7, a
    jr z, .L_00_3937
    dec e
    dec e
.L_00_3937:
    ld a, e
    swap a
    or a, d
    ld d, a
    ld a, [wTransitionState]
    rrca
    jr c, .L_00_394e
    ldh a, [hPlayerCell]
    cp a, d
    jp z, .L_00_3a77
    ldh a, [$ff97]
    cp a, d
    jp z, .L_00_3a77
.L_00_394e:
    ld a, d
    ldh [$ff97], a
    ld a, c
    ldh [hPlayerCell], a
    ld [wMoveStartCell], a
    push bc
    call SwapPlayerAndPartner
    pop bc
    ld hl, wCreatureSlots
    ld a, [hl]
    xor a, $08
    ld [hl], a
    ld b, $c6
    ld a, [bc]
    call HandleSpecialCellStep
    jr z, .L_00_3972
    ldh a, [$ff97]
    ld c, a
    ld a, [bc]
    call HandleSpecialCellStep
.L_00_3972:
    push af
    ld a, [hl]
    xor a, $08
    ld [hl], a
    pop af
    jp z, .L_00_3a5a
    call PlayCreatureSfx
    jp z, .L_00_3a23
    ld l, $04
    ld a, [hl+]
    or a, [hl]
    jr z, .L_00_3993
    call UpdateCreatureOam
    ld a, [wScrollStepFlag]
    or a, a
    jr z, .L_00_3993
    call PlayCreatureSfx
.L_00_3993:
    ld l, $04
    ld a, [hl+]
    or a, [hl]
    jp nz, .L_00_3a23
    ld a, $fa
    call QueueEventByte
    ld l, $00
    ld a, [hl+]
    ld b, a
    ld a, [hl]
    swap a
    or a, b
    call QueueEventByte
    ldh a, [$ff96]
    push af
    ldh a, [$ff97]
    ldh [hPlayerCell], a
    ld c, a
    ld b, $c6
    ld a, [bc]
    ldh [$ff96], a
    call FindWarpAtPlayerCell
    jr nz, .L_00_39f5
    ld l, a
    call SavePartnerPos
    ld a, [wTransitionState]
    cp a, $81
    ld a, l
    jr z, .L_00_39ce
    ld a, [$c524]
    cp a, l
    jr nz, .L_00_39e7
.L_00_39ce:
    ld d, a
    call PlayWarpSfx
    pop af
    ldh [$ff96], a
    pop hl
    pop af
    ldh [$ff97], a
    pop af
    ldh [hPlayerCell], a
    push de
    call SwapPlayerAndPartner
    pop de
    ld a, d
    ld d, $00
    jp WarpToArea
.L_00_39e7:
    ld a, l
    ld [$c524], a
    call PlayWarpSfx
    ld a, $02
    call SetLinkState
    jr .L_00_3a20
.L_00_39f5:
    call HandleDamageCell
    call HandleSpecialCellUnderPlayer
    call FirePlayerCellTriggers
    call PickUpFloorItem
    call HandleWaterCurrent
    call HandlePlayerCellEffects
    ld a, [$c7e9]
    rrca
    jr nc, .L_00_3a13
    ld hl, wAItem
    call UseItemPartnerDir
.L_00_3a13:
    ld a, [$c7e9]
    and a, $02
    jr z, .L_00_3a20
    ld hl, wBItem
    call UseItemPartnerDir
.L_00_3a20:
    pop af
    ldh [$ff96], a
.L_00_3a23:
    call SwapPlayerAndPartner
    jr .L_00_3a88
.L_00_3a28:
    ld a, [$c7e9]
    and a, $f0
    jr z, .L_00_3a3c
    ld [$c52c], a
    ld a, $af
    call QueueEventByte
    ld a, $04
    call QueueEventByte
.L_00_3a3c:
    call L_00_09b3
    ld a, [$c7e9]
    rrca
    jr nc, .L_00_3a4b
    ld de, wAItem
    call UseItem2P
.L_00_3a4b:
    ld a, [$c7e9]
    and a, $02
    jr z, .L_00_3a88
    ld de, wBItem
    call UseItem2P
    jr .L_00_3a88
.L_00_3a5a:
    ld a, $af
    call QueueEventByte
    ld a, $04
    call QueueEventByte
    push bc
    call TalkToAdjacentPerson
    call SwapPlayerAndPartner
    pop bc
    ld a, [bc]
    push af
    push bc
    call HandleSpecialCell
    pop bc
    pop af
    call ApplyTriggers
.L_00_3a77:
    pop de
    push de
    ld hl, $d004
    ld a, d
    ld [hl+], a
    ld a, e
    ld [hl], a
    ld a, [$c7e9]
    and a, $f0
    ld [$c52c], a
.L_00_3a88:
    pop de
RestorePlayerCellRegs::  ; pop AF -> $ff97 then $ff91 (restore saved cells)
    pop af
    ldh [$ff97], a
    pop af
    ldh [hPlayerCell], a
    ret
SavePartnerPos::  ; $d12d=$d000 (col) $d12e=$d001 (row) (two-player)
    ld a, [wCreatureSlots]
    ld [wSavedScx], a
    ld a, [$d001]
    ld [wSavedScy], a
    ret
SetLinkState::  ; $c537=A
    ld [wTransitionState], a
    call ClearCreatureSlot0
    ld a, $f4
    jp QueueEventByte
SetLinkStateSaveScroll::  ; $c537=A
    ld [wTransitionState], a
    push af
    ldh a, [rSCX]
    ld [$c7dd], a
    ldh a, [rSCY]
    ld [$c7de], a
    ld a, $f0
    ld [$c000], a
    ld [$c004], a
    ld a, $f5
    call QueueEventByte
    pop af
    jp QueueEventByte
PlayCreatureSfx::  ; creature facing (slot bytes4/5) -> direction code
    ld l, $04
    ld a, [hl+]
    or a, a
    jr z, .L_00_3ad5
    dec l
    rlca
    and a, $01
    or a, $fc
    jr .L_00_3add
.L_00_3ad5:
    ld a, [hl-]
    or a, a
    ret z
    rlca
    and a, $01
    or a, $fe
.L_00_3add:
    call QueueEventByte
    ld a, $02
    ld [rROMB], a
    call ApplyCreatureVelocity
    ld a, $01
    ld [rROMB], a
    or a, $ff
    ret
WaitEventQueueEmpty::  ; spin until the event queue is drained ($c51a == $c519); returns at once if $c53e is non-zero
    ld hl, wEventQueueRead
.L_00_3af3:
    ld a, [wLinkInhibit]
    or a, a
    ret nz
    dec l
    ld a, [hl+]
    cp a, [hl]
    jr nz, .L_00_3af3
    ret
LinkQueueBlock::  ; queue C bytes from [HL] with rolling checksum D (TX side of LinkReceiveBlock)
    ld a, [hl+]
    call QueueEventByte
    rlc d
    add a, d
    ld d, a
    dec c
    jr nz, LinkQueueBlock
    ret
LinkReadRecordByte::  ; LinkWaitSerialByte then xor $80 (decode a record byte)
    call LinkWaitSerialByte
    xor a, $80
    ret
LinkWaitSerialByte::  ; master: poll rLYC change / wLinkRxByte!=$ff
    ldh a, [rLYC]
    ld b, a
    ld a, $ff
    ld [wLinkRxByte], a
.L_00_3b18:
    ldh a, [rLYC]
    cp a, b
    jr nz, .L_00_3b23
    ld a, [wLinkRxByte]
    inc a
    jr z, .L_00_3b18
.L_00_3b23:
    ld a, [wLinkRxByte]
    ret
LinkPauseAndShowPartner::  ; 2P master: queue $F8 twice
    ld a, [wTwoPlayer]
    or a, a
    jr z, .L_00_3b48
    ld a, [wLinkRole]
    cp a, $81
    jr nz, .L_00_3b48
    ld a, $f8
    call QueueEventByte
    call QueueEventByte
    call WaitEventQueueEmpty
    xor a, a
    ldh [rSTAT], a
    call Delay256
    call Delay256
.L_00_3b48:
    jp WaitJoyRelease
LinkResumeSerial::  ; 2P master: restore STAT=$40 and send two $F7 idle bytes to release the partner
    ld a, [wTwoPlayer]
    or a, a
    ret z
    ld a, [wLinkRole]
    cp a, $81
    ret nz
    ld a, $40
    ldh [rSTAT], a
    call LinkDelay
    ld a, $f7
    call QueueEventByte
    call WaitEventQueueEmpty
    call LinkDelay16
    ld a, $f7
    call QueueEventByte
    call WaitEventQueueEmpty
LinkDelay16::  ; B=$10 then LinkDelayB
    ld b, $10
LinkDelayB::  ; B x LinkDelay busy-wait
    call LinkDelay
    dec b
    jr nz, LinkDelayB
    ret
FindWarpAtPlayerCell::  ; scan wWarps for hPlayerCell; A=destination area
    ld a, [wWarpCooldown]
    or a, a
    jr z, .L_00_3b8f
    dec a
    ld [wWarpCooldown], a
    ld a, [wTwoPlayer]
    or a, a
    jr z, .L_00_3b8f
    ldh a, [$ff96]
    cp a, $06
    jr z, .L_00_3ba2
.L_00_3b8f:
    ldh a, [hPlayerCell]
    ld e, a
    ld hl, wWarps
    ld c, $10
.L_00_3b97:
    ld a, [hl+]
    or a, a
    jr z, .L_00_3b9e
    cp a, e
    jr z, .L_00_3ba5
.L_00_3b9e:
    inc l
    dec c
    jr nz, .L_00_3b97
.L_00_3ba2:
    or a, $ff
    ret
.L_00_3ba5:
    ld a, [wTwoPlayer]
    or a, a
    jr z, .L_00_3bb5
    ld a, [$c524]
    cp a, $ff
    jr z, .L_00_3bb5
    cp a, [hl]
    jr z, .L_00_3bb5
.L_00_3bb5:
    ld a, [hl]
    ret
PlayWarpSfx::  ; SFX $14/$15/$16 for cell graphic $06/$04/$07
    ld e, $14
    ldh a, [$ff96]
    cp a, $06
    jr z, .L_00_3bc8
    inc e
    cp a, $04
    jr z, .L_00_3bc8
    inc e
    cp a, $07
    ret nz
.L_00_3bc8:
    ld a, e
    jp PlayMusicLinked
LinkQueueCreatureSpawn::  ; encode a $d3xx creature slot into a $B0|flags command + type/cell/flags bytes
    ld a, [wTwoPlayer]
    or a, a
    ret z
    push de
    ld h, d
    ld l, e
    ld a, [hl+]
    ld d, a
    ld a, [hl+]
    ld e, a
    ld a, [hl+]
    swap a
    or a, e
    ld e, a
    ld b, $b0
    ld a, [hl+]
    or a, a
    jr nz, .L_00_3be7
    set 3, b
    jr .L_00_3bec
.L_00_3be7:
    rlca
    jr nc, .L_00_3bec
    set 2, b
.L_00_3bec:
    ld a, [hl+]
    or a, a
    jr nz, .L_00_3bf4
    set 1, b
    jr .L_00_3bf9
.L_00_3bf4:
    rlca
    jr nc, .L_00_3bf9
    set 0, b
.L_00_3bf9:
    ld a, b
    call QueueEventByte
    ld a, d
    call QueueEventByte
    ld a, e
    call QueueEventByte
    ld a, [hl]
    and a, $a0
    ld b, a
    ld a, [wProjectileType]
    cp a, $f1
    jr nz, .L_00_3c12
    set 6, b
.L_00_3c12:
    ld a, l
    rrca
    rrca
    rrca
    and a, $1f
    or a, b
    call QueueEventByte
    pop de
    ret
HandleWaterCurrent::  ; player on graphic $36: pull toward the nearest other $36 cell (SFX $21)
    ldh a, [$ff96]
    and a, $bf
    cp a, $36
    ret nz
    ldh a, [hPlayerCell]
    ld e, a
    and a, $0f
    ld b, a
    ld a, e
    swap a
    and a, $0f
    ld c, a
    ld hl, wAreaMap
    ld a, $ff
    ldh [hBitBuffer], a
    ld d, a
.L_00_3c39:
    ld a, l
    cp a, e
    jr z, .L_00_3c65
    ld a, [hl]
    and a, $bf
    cp a, $36
    jr nz, .L_00_3c65
    ld a, l
    and a, $0f
    sub a, b
    bit 7, a
    jr z, .L_00_3c4e
    cpl
    inc a
.L_00_3c4e:
    push bc
    ld b, a
    ld a, l
    swap a
    and a, $0f
    sub a, c
    bit 7, a
    jr z, .L_00_3c5c
    cpl
    inc a
.L_00_3c5c:
    add a, b
    pop bc
    cp a, d
    jr nc, .L_00_3c65
    ld d, a
    ld a, l
    ldh [hBitBuffer], a
.L_00_3c65:
    inc l
    jr nz, .L_00_3c39
    ldh a, [hBitBuffer]
    ld c, a
    call IsCellOccupied2P
    ret z
    ld a, $21
    call PlayMusicLinked
    ldh a, [hJoyHeld]
    ld b, a
    ld a, [wJoyHoldMask]
    or a, b
    ld [wJoyHoldMask], a
    ld a, [wRecordsSwapped]
    or a, a
    jr z, .L_00_3c87
    jp MovePlayerToCell
.L_00_3c87:
    ld a, c
    call SetScrollFromCell
    jp RefreshAfterMove
HandleSpecialCellUnderPlayer::  ; C = player cell
    ldh a, [hPlayerCell]
    ld c, a
    ldh a, [$ff96]
HandleSpecialCell::  ; dispatch on the cell value A with C = cell: the step-on effects of special graphics
    ld d, a
    and a, $bf
    cp a, $20
    jr z, .ToggleGate
    cp a, $21
    jr z, .ToggleGate
    cp a, $31
    jr z, .ClearSpecialCell
    cp a, $32
    jr z, .ClearSpecialCell
    cp a, $34
    ret nz
.ClearSpecialCell:  ; local of HandleSpecialCell: graphic $31/$32/$34 -> set the cell to 0
    ld d, $00
.RedrawSpecialCell:  ; local of HandleSpecialCell: write the new cell value and redraw (RedrawCellGraphic)
    ld l, c
    ld h, $c6
    ld a, d
    ld [hl], d
    ld h, a
    jp DrawGraphicAtCell
.ToggleGate:  ; local of HandleSpecialCell: graphic $20/$21 -> xor 1 (toggle the gate cell)
    ld a, d
    xor a, $01
    ld d, a
    jr .RedrawSpecialCell
UseFishingRod::  ; item $2d: hook the adjacent water cell $0b (GetFacingAdjacentCell) -> bobber $15
    ld a, [wFishingCell]
    or a, a
    jr nz, .L_00_3ccc
    call GetFacingAdjacentCell
    jr z, .L_00_3ccc
    ld a, [hl]
    and a, $bf
    cp a, $0b
    jr z, .L_00_3cd1
.L_00_3ccc:
    ld a, $04
    jp PlayMusicLinked
.L_00_3cd1:
    call SpendMp8
    jr z, .L_00_3ccc
    ld a, l
    ld [wFishingCell], a
    ld a, $15
    ld [hl], a
    xor a, a
    ld [wJoyHoldMask], a
    call ReadJoypad
    ldh a, [hJoyHeld]
    and a, $f0
    ldh [hJoyHeld], a
    ld a, $1f
    call RedrawCellFromShadow
    jp DrawMpBar
UseWaterWalkItem::  ; item $2e (likely): consume it
    call SpendMp8
    jr nz, .L_00_3cfc
    ld a, $04
    jp PlayMusicLinked
.L_00_3cfc:
    call ConsumeEquippedItem
    call DrawMpBar
    ld a, $17
    ld [wWaterWalkTimer], a
    jp PlayMusicLinked
UpdateBombs::  ; scan the $c7c0 bomb cells; StepLfsr==$a4 chance -> SpawnBurst explosion
    ld hl, wBombCells
.L_00_3d0d:
    ld a, [hl+]
    or a, a
    ret z
    ld c, a
    call Random
    cp a, $a4
    jr nz, .L_00_3d0d
    push hl
    call SpawnBurst
    pop hl
    jr .L_00_3d0d
UseSummonItem::  ; item $31: spend MP (1:$51b1 B=$20)
    ld a, [wSummonTimer]
    or a, a
    jr nz, .L_00_3d30
    ld a, [wMp]
    ld c, a
    ld b, $20
    call SpendMp
    jr nz, .L_00_3d35
.L_00_3d30:
    ld a, $04
    jp PlayMusicLinked
.L_00_3d35:
    ld a, c
    ld [wSummonTimer], a
    ld a, $06
    ld [rROMB], a
    ld de, CreatureGfx + $0880
    call CopyCreatureGfx
    call DrawMpBar
    ld a, $17
    jp PlayMusicLinked
UpdateSummon::  ; decrement $c55e; on expiry restore the graphics (bank3 $6fc7 -> CopyCreatureGfx)
    ld a, [wSummonTimer]
    or a, a
    ret z
    dec a
    ld [wSummonTimer], a
    ret nz
    ld a, $03
    ld [rROMB], a
    call ChampionSpriteAddress
    ld d, h
    ld e, l
CopyCreatureGfx::  ; copy 6 blocks of 64 bytes from DE to VRAM $8680
    ld hl, $8680
    ld b, $06
.L_00_3d65:
    call WaitVBlankCopy64
    dec b
    jr nz, .L_00_3d65
    ld a, $01
    ld [rROMB], a
    ret
UseHealingPotion::  ; item $32: HP += 8 (cap maxHP)
    call SpendMp8
    jr nz, .L_00_3d7b
    ld a, $04
    jp PlayMusicLinked
.L_00_3d7b:
    ld a, [wHpMax]
    ld c, a
    ld a, [wHp]
    add a, $08
    cp a, c
    jr c, .L_00_3d88
    ld a, c
.L_00_3d88:
    ld [wHp], a
    call UpdateHpDisplay
    call DrawMpBar
    ld a, $17
    jp PlayMusicLinked
UsePickaxe::  ; item $33 (likely): break the adjacent rock cell $12 (SpawnCellEffect)
    call GetFacingAdjacentCell
    jr z, .L_00_3da2
    ld a, [hl]
    and a, $bf
    cp a, $12
    jr z, .L_00_3da7
.L_00_3da2:
    ld a, $04
    jp PlayMusicLinked
.L_00_3da7:
    ld b, h
    ld c, l
    call SpawnCellEffect
ConsumeEquippedItem::  ; remove the B/A item (hBitBuffer=slot)
    ldh a, [hBitBuffer]
    ld l, a
    ld h, $d1
    ld a, [hl]
    call LinkQueueRemoveItem
    ld a, $ff
    ld [hl], a
    jp RefreshHudItemIcons
GetFacingAdjacentCell::  ; HL=$c600+the cell in facing direction $c533; A=$ff
    ldh a, [hPlayerCell]
    ld c, a
    and a, $0f
    ld b, a
    ld a, c
    swap a
    and a, $0f
    ld c, a
    ld d, $10
    ld a, [wActivePlayer]
    rlca
    jr nc, .L_00_3dd5
    ld a, c
    cp a, $0f
    ret z
    jr .L_00_3df2
.L_00_3dd5:
    rlca
    jr nc, .L_00_3ddf
    ld a, c
    or a, a
    ret z
    ld d, $f0
    jr .L_00_3df2
.L_00_3ddf:
    rlca
    jr nc, .L_00_3de9
    ld a, b
    or a, a
    ret z
    ld d, $ff
    jr .L_00_3df2
.L_00_3de9:
    rlca
    jr nc, .L_00_3dfb
    ld a, b
    cp a, $0f
    ret z
    ld d, $01
.L_00_3df2:
    ldh a, [hPlayerCell]
    add a, d
    ld l, a
    ld h, $c6
    or a, $ff
    ret
.L_00_3dfb:
    xor a, a
    ret
UseBombItem::  ; item $34/$37: spend MP (B=8/$18)
    ld a, [wBombTimer]
    or a, a
    jr nz, .L_00_3e11
    ld b, $08
    ld a, c
    cp a, $34
    jr z, .L_00_3e0c
    ld b, $18
.L_00_3e0c:
    call SpendMp
    jr nz, .L_00_3e16
.L_00_3e11:
    ld a, $04
    jp PlayMusicLinked
.L_00_3e16:
    ld a, $02
    ld [wBombTimer], a
    ld a, c
    cp a, $34
    call z, ConsumeEquippedItem
    call DrawMpBar
    ld a, $17
    jp PlayMusicLinked
UpdateFishingBobber::  ; $c53c set and player not on $15: restore the bobber cell to water $0b
    ld a, [wFishingCell]
    ld l, a
    or a, a
    ret z
    ldh a, [$ff96]
    cp a, $15
    ret z
    xor a, a
    ld [wFishingCell], a
    ld a, $0b
    ld h, $c6
    ld [hl], a
    ld h, a
    jp DrawGraphicAtCell
AddScore::  ; A=swapped flag: add D:E (BCD) to the score $d182 (or $d188 partner)
    ld a, [wRecordsSwapped]
AddScoreDE::  ; add D:E (BCD
    ld d, $00
AddScoreBcd::  ; add D:E to the 3-byte BCD score at $d182 (or $d188 if A!=0)
    push hl
    ld hl, wAreasEntered
    or a, a
    jr z, .L_00_3e4f
    ld l, $88
.L_00_3e4f:
    xor a, a
    call BcdAddByte
    ld e, d
    call BcdAddByte
    ld e, $00
    call BcdAddByte
    jr nc, .L_00_3e64
    inc l
    ld a, $99
    ld [hl+], a
    ld [hl+], a
    ld [hl], a
.L_00_3e64:
    pop hl
    ret
BcdAddByte::  ; [HL] += E + carry (BCD)
    ld a, [hl]
    adc a, e
    daa
    ld [hl-], a
    ret
AwardKillScore::  ; C=creature slot: add CreatureScoreTable[sprite graphic] to the score (player-owned kills only)
    push bc
    ld b, $00
    bit 2, [hl]
    jr nz, .L_00_3e81
    ld a, [wTwoPlayer]
    or a, a
    jr z, .L_00_3eb4
    inc l
    inc l
    ld a, [hl-]
    dec l
    and a, $f0
    jr nz, .L_00_3eb4
    inc b
.L_00_3e81:
    push de
    ld e, c
    inc e
    inc e
    ld a, [de]
    or a, $80
    rrca
    rrca
    and a, $3f
    sub a, $20
    srl a
    add a, $80
    ld e, a
    ld d, $c5
.L_00_3e95:
    ld a, [de]
    cp a, $ff
    jr nz, .L_00_3ea2
    ld a, e
    cp a, $80
    jr z, .L_00_3eb3
    dec e
    jr .L_00_3e95
.L_00_3ea2:
    rrca
    and a, $1f
    add a, $9b
    ld e, a
    ld a, $7e
    adc a, $00
    ld d, a
    ld a, [de]
    ld e, a
    ld a, b
    call AddScoreDE
.L_00_3eb3:
    pop de
.L_00_3eb4:
    pop bc
    ret
MarkAreaEntered::  ; on first entry set the area's bit in the visited bitmap (2P $cd60
    ld a, [wAreaId]
    ld c, a
    ld a, [wTwoPlayer]
    or a, a
    jr nz, .L_00_3ec8
    ld a, [wAreaSet]
    or a, a
    jr z, .L_00_3ec8
    set 7, c
.L_00_3ec8:
    ld a, c
    rrca
    rrca
    rrca
    and a, $1f
    ld l, a
    ld h, $d1
    ld a, [wTwoPlayer]
    or a, a
    ld a, l
    jr z, .L_00_3ede
    add a, $60
    ld h, $cd
    jr .L_00_3ee0
.L_00_3ede:
    add a, $40
.L_00_3ee0:
    ld l, a
    ld a, [hl]
    ld b, a
    ld a, c
    and a, $07
    add a, $e9
    ld e, a
    ld a, $7e
    adc a, $00
    ld d, a
    ld a, [de]
    and a, b
    ret nz
    ld a, [de]
    or a, b
    ld [hl], a
    ld de, Entry
    xor a, a
    call AddScoreBcd
    ld a, [wTwoPlayer]
    or a, a
    ret z
    ld de, Entry
    jp AddScoreBcd
UseReturnItem::  ; use inventory item $36: one-player warps to Lord British's castle; two-player sends it to the partner (cross-lane B4/B6)
    ld a, [wLinkRole]
    cp a, $80
    jr nz, .L_00_3f15
    ld a, $36
    ld [$c547], a
    jp CloseStatusScreen
.L_00_3f15:
    call CloseStatusScreen
    ld a, [wTwoPlayer]
    or a, a
    jr z, ReturnToCastle
    ld a, $36
    ld [wGameCompleted], a
    call LinkResumeSerial
    call PlaySfx25
    ld a, $03
    ld [rROMB], a
    jp SendRecordToPartner
ReturnToCastle::  ; set the return point to area 02 cell $86 and warp to area 02 cell $77 (set 0)
    call ResetPlayerForRespawn
    ld a, $22
    call PlaySfx
    ld a, $17
    call PlayMusicLinked
    ld d, $00
    ld a, $77
    call SetPlayerCellAndCenter
    ld a, $86
    ld [wReturnCell], a
    ld a, $02
    ld [wReturnArea], a
    xor a, a
    ld [wAreaSet], a
    jp WarpToArea
LinkQueueRemoveItem::  ; when records swapped queue $AC + item id so the partner removes it too
    push af
    ld a, [wRecordsSwapped]
    or a, a
    jr z, .L_00_3f67
    ld a, $ac
    call QueueEventByte
    pop af
    push af
    call QueueEventByte
.L_00_3f67:
    pop af
    ret
HandleDamageCell::  ; cell under player == $24: DamagePlayer(8) ($c51f=$c51c)
    ldh a, [$ff96]
    cp a, $24
    ret nz
    ld a, [wRecordsSwapped]
    ld [wDamageCellFlag], a
    ld a, $08
    jp DamagePlayer
IsRuneCollected::  ; D=rune index: A=0 if the wRunes bit is set (list B only)
    ld a, [wTwoPlayer]
    or a, a
    ret nz
    ld a, [wObjectTableSel]
    or a, a
    jr z, .L_00_3f99
    ld a, d
    ld d, $01
    cp a, $08
    jr nc, .L_00_3f99
    inc a
.L_00_3f8c:
    rrc d
    dec a
    jr nz, .L_00_3f8c
    ld a, [wRuneFlags]
    and a, d
    jr z, .L_00_3f99
    xor a, a
    ret
.L_00_3f99:
    or a, $ff
    ret
ShowShrineTrampoline::  ; B = shrine index; load its 64-byte graphic from 3:$5400+B*$40
    ld a, $03
    ld [rROMB], a
    ld hl, ShrineGfx
    ld de, VBlankVector
.L_00_3fa7:
    dec b
    jr z, .L_00_3fad
    add hl, de
    jr .L_00_3fa7
.L_00_3fad:
    ld d, h
    ld e, l
    ld hl, $8f80
    call WaitVBlankCopy64
    call PlaySfx25
    ld a, $07
    ld [rROMB], a
    call ShowShrine
    ld a, $01
    ld [rROMB], a
    call PlayQueuedSfx
    ld a, [$c71f]
    push af
    ld a, [wNextOamIndex]
    ld [$c71f], a
    call LoadAreaSprites
    pop af
    ld [$c71f], a
    jp RefreshHudItemIcons
RestoreScrollFromSave::  ; SCX=$c7dd SCY=$c7de (two-player warp restore)
    ld a, [$c7dd]
    ldh [rSCX], a
    ld a, [$c7de]
    ldh [rSCY], a
    ret
RestorePlayerCellSave::  ; hPlayerCell=$ff97=$c523 (the cell saved at move start)
    ld a, [wMoveStartCell]
    ldh [hPlayerCell], a
    ldh [$ff97], a
    ret
EncodeAreaId::  ; A = wAreaId | $80 when set 1; the encoded form compared against $C500 and stored in $C50F
    ld a, [wAreaId]
    ld b, a
    ld a, [wAreaSet]
    or a, a
    jr z, .L_00_3ffb
    set 7, b
.L_00_3ffb:
    ld a, b
    ret
    INCBIN "assets/bank_00/3ffd.bin"
