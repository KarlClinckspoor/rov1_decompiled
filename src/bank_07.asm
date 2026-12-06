INCLUDE "src/hardware.inc"
INCLUDE "src/constants.inc"

SECTION "bank07", ROMX[$4000], BANK[7]

L_07_4000::
    call L_07_41e3
    ld hl, $9800
    ld de, $da00
    ld bc, $0400
    call CopyBytes
    ld hl, $8c00
    ld de, $df00
    ld bc, $0100
    call CopyBytes
    ld hl, $c000
    ld de, $d200
    ld bc, $0100
    call CopyBytes
    ld hl, $9c04
    ld c, $12
.L_07_402c:
    ld b, $02
.L_07_402e:
    ld a, $e6
    ld e, $14
.L_07_4032:
    ld [hl+], a
    dec e
    jr nz, .L_07_4032
    ld a, l
    add a, $0c
    ld l, a
    ld a, $00
    adc a, h
    ld h, a
    dec b
    jr nz, .L_07_402e
    dec c
    jr nz, .L_07_402c
    ld de, $8700
    ld hl, $8800
    call L_07_4761
    ld de, $8740
    ld hl, $8900
    call L_07_4761
    ld a, [$d133]
    rrca
    rrca
    add a, $40
    ld e, a
    ld a, $77
    adc a, $01
    ld d, a
    ld hl, $8c00
    call L_07_4761
    ld de, $8680
    ld hl, $8a00
    call L_07_4761
    ld de, $86c0
    ld hl, $8b00
    call L_07_4761
    ld hl, $9000
    ld de, $d400
    ld bc, $0600
    call CopyBytes
    ld de, D_07_7940
    ld hl, D_07_79f4
    ld bc, $9330
    call L_07_41f6
    ld hl, D_07_6d58
    ld de, $c000
    ld bc, $0020
    call CopyBytes
    ld hl, $8f80
    ld de, $92e0
    ld c, $10
.L_07_40a7:
    ld a, [hl+]
    ld [de], a
    inc e
    ld a, [hl+]
    ld [de], a
    inc e
    inc l
    inc l
    dec c
    jr nz, .L_07_40a7
    ld hl, $9969
    ld a, $2e
    ld [hl+], a
    inc a
    ld [hl], a
    call L_00_01b5
    ld a, $87
    ldh [rLCDC], a
    call L_00_19f5
    call $ff80
.L_07_40c7:
    ld c, $00
    call L_00_19f5
    ld a, [$c000]
    and a, $08
    ld b, a
    call L_07_41ae
    ld a, [$c000]
    and a, $08
    cp a, b
    call nz, L_07_4751
    inc c
    ld a, [$c000]
    cp a, $6f
    jr nz, .L_07_40f2
    call L_00_19f5
    ld hl, $9969
    ld a, $0a
    ld [hl+], a
    ld [hl], a
    jr .L_07_40c7
.L_07_40f2:
    cp a, $50
    jr nz, .L_07_40c7
    ld c, $3c
    call L_00_184a
    ld hl, D_07_6d78
    ld de, $c020
    ld bc, $0008
    call CopyBytes
    ld a, $c0
    call L_07_4b79
    ld d, $e4
    ld c, $38
.L_07_4110:
    ld b, $02
.L_07_4112:
    call L_00_19f5
    bit 2, c
    jr nz, .L_07_412a
    ldh a, [rLCDC]
    xor a, $08
    ldh [rLCDC], a
    ld e, $00
    and a, $08
    jr z, .L_07_4127
    ld e, $10
.L_07_4127:
    ld a, e
    ldh [rSCX], a
.L_07_412a:
    dec b
    jr nz, .L_07_4112
    ld a, d
    ldh [rOBP0], a
    ld d, $9c
    cp a, $e4
    jr z, .L_07_413e
    ld d, $78
    cp a, $9c
    jr z, .L_07_413e
    ld d, $e4
.L_07_413e:
    dec c
    jr nz, .L_07_4110
    ld a, $e4
    ldh [rOBP0], a
    ld c, $3c
    call L_00_184a
    ld hl, $c020
    ld c, $20
    xor a, a
.L_07_4150:
    ld [hl+], a
    dec c
    jr nz, .L_07_4150
    ld a, $a0
    call L_07_4b79
.L_07_4159:
    ld c, $00
    call L_00_19f5
    ld a, [$c000]
    and a, $08
    ld b, a
    call L_07_41c8
    ld a, [$c000]
    and a, $08
    cp a, b
    call nz, L_07_4751
    inc c
    ld a, [$c000]
    cp a, $a0
    jr nz, .L_07_4159
    call LcdOff
    ld de, $9800
    ld hl, $da00
    ld bc, $0400
    call CopyBytes
    ld de, $8c00
    ld hl, $df00
    ld bc, $0100
    call CopyBytes
    ld de, $c000
    ld hl, $d200
    ld bc, $0100
    call CopyBytes
    ld de, $9000
    ld hl, $d400
    ld bc, $0600
    call CopyBytes
    jp L_07_437b
L_07_41ae::
    ld a, c
    and a, $03
    jp nz, L_00_19f5
    ld hl, $c000
    ld d, $10
.L_07_41b9:
    ld a, [hl]
    dec a
    ld [hl+], a
    inc l
    inc l
    inc l
    dec d
    jr nz, .L_07_41b9
    call L_00_19f5
    jp $ff80
L_07_41c8::
    ld a, c
    and a, $03
    jp nz, L_00_19f5
    ld hl, $c000
    ld d, $10
.L_07_41d3:
    ld a, [hl]
    inc a
    inc a
    ld [hl+], a
    inc l
    inc l
    inc l
    dec d
    jr nz, .L_07_41d3
    call L_00_19f5
    jp $ff80
L_07_41e3::
    ldh a, [rSCX]
    ld [$c521], a
    ldh a, [rSCY]
    ld [$c520], a
    call LcdOff
    xor a, a
    ldh [rSCX], a
    ldh [rSCY], a
    ret
L_07_41f6::
    push de
    push hl
    push bc
    ld a, c
    ldh [hBitBuffer], a
    ld de, $9000
    ld bc, $0500
    call CopyBytes
    pop de
    ld e, $00
    pop hl
.L_07_4209:
    ld a, [hl+]
    ld bc, $0008
.L_07_420d:
    rlca
    rr b
    dec c
    jr nz, .L_07_420d
    ld a, b
    ld [de], a
    inc e
    jr nz, .L_07_4209
    inc d
    ldh a, [hBitBuffer]
    cp a, $30
    jr nz, .L_07_4226
    ld a, d
    cp a, $96
    jr z, .L_07_4233
    jr .L_07_4209
.L_07_4226:
    ld a, d
    cp a, $8a
    jr z, .L_07_4233
    cp a, $98
    jr nz, .L_07_4209
    ld d, $88
    jr .L_07_4209
.L_07_4233:
    pop hl
    push hl
    ld de, $9800
    ld b, $12
.L_07_423a:
    ld c, $0a
.L_07_423c:
    ld a, [hl+]
    ld [de], a
    inc e
    dec c
    jr nz, .L_07_423c
    ld a, e
    add a, $16
    ld e, a
    ld a, $00
    adc a, d
    ld d, a
    dec b
    jr nz, .L_07_423a
    pop hl
    ld de, $9813
    ld b, $12
.L_07_4253:
    ld c, $0a
.L_07_4255:
    ldh a, [hBitBuffer]
    add a, [hl]
    inc hl
    ld [de], a
    dec e
    dec c
    jr nz, .L_07_4255
    ld a, e
    add a, $2a
    ld e, a
    ld a, $00
    adc a, d
    ld d, a
    dec b
    jr nz, .L_07_4253
    ld hl, $8ff0
    ld c, $10
    xor a, a
.L_07_426f:
    ld [hl+], a
    dec c
    jr nz, .L_07_426f
    jp L_07_43a6
L_07_4276::
    ld a, [$c7e3]
    or a, a
    ret nz
    call L_07_41e3
    ld hl, $8000
    ld de, $d800
    ld bc, $0500
    call CopyBytes
    ld hl, $c000
    ld de, $df00
    ld bc, $0100
    call CopyBytes
    ld de, D_07_59ec
    ld hl, D_07_54ec
    ld bc, $9550
    call L_07_41f6
    ld hl, D_07_5aa0
    ld de, $8a00
    ld bc, $0020
    call CopyBytes
    ld hl, D_07_5ac0
    ld de, $8000
    ld bc, $0100
    call CopyBytes
    ld hl, D_07_5c20
    ld de, $8100
    ld bc, $0100
    call CopyBytes
    ld a, $a0
    ld [$99ca], a
    inc a
    ld [$99cb], a
    ld hl, D_07_5b80
    ld de, $c000
    ld bc, $0020
    call CopyBytes
    xor a, a
    ld [$c504], a
    ld hl, $c020
    call L_07_43fd
    ld hl, $c044
    call L_07_43fd
    ld hl, $c068
    call L_07_43fd
    ld hl, $c022
    xor a, a
    call L_07_442c
    ld hl, $c046
    ld a, $01
    call L_07_442c
    ld hl, $c06a
    ld a, $02
    call L_07_442c
    ld hl, $c700
    ld a, $04
    ld [hl+], a
    ld a, $18
    ld [hl+], a
    ld a, $2c
    ld [hl], a
    call L_00_01b5
    ld a, $83
    ldh [rLCDC], a
    ld a, $1b
    ldh [rOBP0], a
    call L_00_19f5
    call $ff80
    call LongDelay
    ld bc, $fc08
.L_07_432b:
    ld d, $10
.L_07_432d:
    push bc
    push de
    call ReadJoypad
    pop de
    pop bc
    ldh a, [$ff8d]
    or a, a
    jr nz, .L_07_435d
    call L_07_43af
    dec d
    jr nz, .L_07_432d
    ld hl, $c002
    ld e, $08
.L_07_4344:
    ld a, [hl]
    add a, b
    ld [hl+], a
    inc l
    inc l
    inc l
    dec e
    jr nz, .L_07_4344
    ld a, b
    add a, c
    bit 2, c
    ld c, a
    jr z, .L_07_4358
    ld a, b
    cpl
    inc a
    ld b, a
.L_07_4358:
    call $ff80
    jr .L_07_432b
.L_07_435d:
    call L_00_0796
    ld de, $8000
    ld hl, $d800
    ld bc, $0500
    call CopyBytes
    ld de, $c000
    ld hl, $df00
    ld bc, $0100
    call CopyBytes
    call L_07_438e
L_07_437b::
    ld a, [$c521]
    ldh [rSCX], a
    ld a, [$c520]
    ldh [rSCY], a
    ld a, $e4
    ldh [rOBP0], a
    ld a, $80
    ldh [rLCDC], a
    ret
L_07_438e::
    ld c, $10
    xor a, a
    ld hl, $9000
.L_07_4394:
    ld [hl+], a
    dec c
    jr nz, .L_07_4394
    ld hl, $9800
    ld c, $04
.L_07_439d:
    ld [hl], a
    inc l
    jr nz, .L_07_439d
    inc h
    dec c
    jr nz, .L_07_439d
    ret
L_07_43a6::
    ld hl, $c000
    xor a, a
.L_07_43aa:
    ld [hl], a
    inc l
    jr nz, .L_07_43aa
    ret
L_07_43af::
    push de
    push bc
    ld hl, $c020
.L_07_43b4:
    call Random
    ld b, a
    and a, $03
    jr z, .L_07_43b4
    dec a
    jr z, .L_07_43c6
    ld l, $44
    dec a
    jr z, .L_07_43c6
    ld l, $68
.L_07_43c6:
    ld a, b
    and a, $f0
    call z, L_07_43fd
    ld hl, $c700
.L_07_43cf:
    ld a, [hl]
    inc a
    cp a, $40
    jr nz, .L_07_43d6
    xor a, a
.L_07_43d6:
    ld [hl+], a
    push hl
    swap a
    and a, $03
    ld c, a
    ld a, l
    ld hl, $c022
    dec a
    jr z, .L_07_43eb
    ld l, $46
    dec a
    jr z, .L_07_43eb
    ld l, $6a
.L_07_43eb:
    ld a, c
    call L_07_442c
    pop hl
    ld a, l
    cp a, $03
    jr nz, .L_07_43cf
    call L_00_19f5
    pop bc
    pop de
    jp $ff80
L_07_43fd::
    ld a, [$c504]
.L_07_4400:
    push af
    add a, $37
    ld c, a
    ld a, $5d
    adc a, $00
    ld b, a
    ld a, [bc]
    or a, a
    jr nz, .L_07_4411
    pop af
    xor a, a
    jr .L_07_4400
.L_07_4411:
    inc bc
    ld d, a
    ld a, [bc]
    ld e, a
    pop af
    inc a
    inc a
    ld [$c504], a
    ld bc, $5d00
.L_07_441e:
    ld a, [bc]
    or a, a
    ret z
    inc bc
    add a, d
    ld [hl+], a
    ld a, [bc]
    inc bc
    add a, e
    ld [hl+], a
    inc l
    inc l
    jr .L_07_441e
L_07_442c::
    ld c, a
    rlca
    rlca
    rlca
    add a, c
    add a, $13
    ld e, a
    ld a, $5d
    adc a, $00
    ld d, a
    ld c, $09
.L_07_443b:
    ld a, [de]
    inc de
    ld [hl+], a
    inc l
    inc l
    inc l
    dec c
    jr nz, .L_07_443b
    ret
L_07_4445::
    call L_07_4c07
    call L_07_41e3
    call L_00_0766
    call L_00_19f5
    ld hl, D_07_4ca6
    ld de, $8800
    ld bc, $0800
    call CopyBytes
    call L_00_19f5
    ld hl, D_07_522e
    ld de, $8000
    ld bc, $0300
    call CopyBytes
    ld hl, D_07_5ba0
    ld de, $8f00
    ld bc, $0080
    call CopyBytes
    ld hl, D_07_50c6
    call L_07_45b4
    ld hl, $9c00
    ld b, $04
    ld a, $ff
.L_07_4485:
    ld [hl], a
    inc l
    jr nz, .L_07_4485
    inc h
    dec b
    jr nz, .L_07_4485
    call L_00_19f5
    ld hl, $8ff0
    ld c, $10
    xor a, a
.L_07_4496:
    ld [hl+], a
    dec c
    jr nz, .L_07_4496
    ld hl, $d800
    xor a, a
.L_07_449e:
    ld [hl], a
    inc l
    jr nz, .L_07_449e
    ld de, D_07_549e
    ld bc, $100c
.L_07_44a8:
    ld a, [de]
    inc de
    or a, a
    jr z, .L_07_44b9
    cp a, $ff
    jr z, .L_07_44c9
    push af
    ld a, b
    ld [hl+], a
    ld a, c
    ld [hl+], a
    pop af
    ld [hl+], a
    inc l
.L_07_44b9:
    ld a, c
    add a, $08
    ld c, a
    cp a, $34
    jr nz, .L_07_44a8
    ld c, $0c
    ld a, b
    add a, $08
    ld b, a
    jr .L_07_44a8
.L_07_44c9:
    ld hl, $d800
    ld de, $d900
    ld c, $28
.L_07_44d1:
    ld a, [hl+]
    ld [de], a
    inc e
    ld a, $aa
    sub a, [hl]
    inc l
    ld [de], a
    inc e
    ld a, [hl+]
    ld [de], a
    inc e
    inc l
    ld a, $20
    ld [de], a
    inc e
    dec c
    jr nz, .L_07_44d1
    call L_00_01b5
    ld a, $e4
    ldh [rBGP], a
    ld a, $1b
    ldh [rOBP0], a
    ld a, $81
    ldh [rLCDC], a
    ld a, $f0
    ld [$c504], a
    ld a, $10
    ld [$c534], a
    ld a, $08
    ld [wTalkCell], a
.L_07_4503:
    ld a, [wTalkCell]
    dec a
    ld [wTalkCell], a
    jp z, .L_07_4594
    call Random
    and a, $7f
    or a, $20
    ld c, a
    ld a, $81
    ldh [rLCDC], a
.L_07_4519:
    call L_07_45cd
    push bc
    call ReadJoypad
    pop bc
    ldh a, [$ff8d]
    or a, a
    ret nz
    dec c
    jr nz, .L_07_4519
    call Random
    and a, $03
    jr z, .L_07_455e
    call Random
    and a, $01
    add a, $d8
    ld d, a
    ld e, $00
    call L_07_45f4
    call Random
    and a, $07
    or a, $02
    ld c, a
    ld b, $02
.L_07_4546:
    ld a, $81
    or a, b
    ldh [rLCDC], a
    call L_07_45cd
    ld a, $89
    or a, b
    ldh [rLCDC], a
    call L_07_45cd
    dec c
    jr nz, .L_07_4546
    call L_07_45ac
    jr .L_07_4503
.L_07_455e:
    call Random
    and a, $10
    jr z, .L_07_4571
    call Random
    and a, $07
    or a, $02
    ld c, a
    ld b, $00
    jr .L_07_4546
.L_07_4571:
    call Random
    and a, $07
    or a, $02
    ld c, a
    ld de, $d800
.L_07_457c:
    ld a, $83
    ldh [rLCDC], a
    call L_07_45f4
    ld a, d
    xor a, $01
    ld d, a
    ld a, $8b
    ldh [rLCDC], a
    call L_07_45cd
    dec c
    jr nz, .L_07_457c
    jp .L_07_4503
.L_07_4594:
    call L_07_4bab
    ret nz
    call L_07_4c54
    ret nz
    xor a, a
    call L_00_182b
    ret nz
    call L_07_47d6
    ret nz
    ld hl, $c548
    inc [hl]
    jp L_07_4445
L_07_45ac::
    ld a, [wSoundStatus]
    or a, a
    ret nz
    jp L_00_0752
L_07_45b4::
    ld de, $9800
    ld b, $12
.L_07_45b9:
    ld c, $14
.L_07_45bb:
    ld a, [hl+]
    ld [de], a
    inc e
    dec c
    jr nz, .L_07_45bb
    ld a, e
    add a, $0c
    ld e, a
    ld a, $00
    adc a, d
    ld d, a
    dec b
    jr nz, .L_07_45b9
    ret
L_07_45cd::
    ld a, [$c534]
    dec a
    ld [$c534], a
    jp nz, L_00_19f5
    call L_00_19f5
    ld a, $10
    ld [$c534], a
    ld a, [$c504]
    ld [$984a], a
    inc a
    ld [$984b], a
    inc a
    cp a, $f8
    jr nz, .L_07_45f0
    ld a, $f0
.L_07_45f0:
    ld [$c504], a
    ret
L_07_45f4::
    ld hl, $c000
.L_07_45f7:
    ld a, [de]
    ld [hl+], a
    inc e
    jr nz, .L_07_45f7
    call L_07_45cd
    jp $ff80
L_07_4602::
    ld a, d
    cp a, $07
    jr z, .L_07_4608
    inc a
.L_07_4608:
    ldh [hBitBuffer], a
    ld hl, D_07_7c24
    cp a, $09
    jr nz, .L_07_4614
    ld hl, D_07_7c89
.L_07_4614:
    call PrintString
    ld a, $8f
    ldh [rLCDC], a
    call L_00_01b5
    ld c, $5a
    call L_00_184a
    push af
    call L_00_035e
    call L_07_41e3
    ld hl, $8000
    ld de, $d800
    ld bc, $0400
    call CopyBytes
    ld hl, $8c00
    ld de, $dc00
    ld bc, $0400
    call CopyBytes
    ld hl, $c000
    ld de, $d700
    ld bc, $0100
    call CopyBytes
    pop af
    jp nz, .L_07_46bc
    ld hl, D_07_5d50
    ld de, $9000
    ld bc, $0800
    call CopyBytes
    ld hl, D_07_6550
    ld de, $8800
    ld bc, $0800
    call CopyBytes
    ld hl, $8ff0
    ld c, $10
    xor a, a
.L_07_4670:
    ld [hl+], a
    dec c
    jr nz, .L_07_4670
    ld hl, D_07_6b90
    call L_07_45b4
    xor a, a
    call L_07_46ee
    call L_07_43a6
    ld hl, D_07_6cf8
    ld de, $c000
    ld bc, $0020
    call CopyBytes
    call L_00_01b5
    ld a, $87
    ldh [rLCDC], a
    call L_00_19f5
    call $ff80
.L_07_469a:
    ld c, $0c
    ld e, $01
.L_07_469e:
    ld a, [$c001]
    and a, $08
    ld b, a
    call L_07_4721
    ld a, [$c001]
    and a, $08
    cp a, b
    call nz, L_07_4751
    call L_07_48bb
    dec c
    jr nz, .L_07_469e
    ld a, [$c000]
    or a, a
    jr nz, .L_07_469a
.L_07_46bc:
    ld c, $1e
    call L_00_184a
    call LcdOff
    ld de, $8000
    ld hl, $d800
    ld bc, $0400
    call CopyBytes
    ld de, $8c00
    ld hl, $dc00
    ld bc, $0400
    call CopyBytes
    ld de, $c000
    ld hl, $d700
    ld bc, $0100
    call CopyBytes
    call L_07_438e
    jp L_07_437b
L_07_46ee::
    ld de, $8780
    ld hl, $87c0
    or a, a
    jr nz, .L_07_4713
    ld a, [$d133]
    cp a, $03
    jr z, .L_07_4713
    ld hl, D_07_6d80
    ld bc, $0040
    inc a
.L_07_4705:
    dec a
    jr z, .L_07_470c
    add hl, bc
    add hl, bc
    jr .L_07_4705
.L_07_470c:
    ld e, l
    ld d, h
    add hl, bc
    ld a, $34
    ldh [rOBP0], a
.L_07_4713:
    push hl
    ld hl, $8000
    call L_07_4761
    pop de
    ld hl, $8100
    jp L_07_4761
L_07_4721::
    ld a, [$c001]
    cp a, $20
    jr nc, .L_07_4732
    ld hl, $c000
    xor a, a
.L_07_472c:
    ld [hl], a
    inc l
    jr nz, .L_07_472c
    jr .L_07_474b
.L_07_4732:
    ld a, c
    and a, $03
    jp nz, L_00_19f5
    ld hl, $c000
    ld d, $10
.L_07_473d:
    ld a, [hl]
    sub a, e
    ld [hl+], a
    ld a, [hl]
    sub a, $03
    ld [hl+], a
    inc l
    inc l
    dec d
    jr nz, .L_07_473d
    ld e, $00
.L_07_474b:
    call L_00_19f5
    jp $ff80
L_07_4751::
    ld hl, $c002
    ld d, $10
.L_07_4756:
    ld a, [hl]
    xor a, $10
    ld [hl+], a
    inc l
    inc l
    inc l
    dec d
    jr nz, .L_07_4756
    ret
L_07_4761::
    ld c, $04
.L_07_4763:
    push bc
    push de
    push hl
    call L_07_4780
    pop hl
    pop de
    pop bc
    ld a, e
    add a, $10
    ld e, a
    ld a, $00
    adc a, d
    ld d, a
    ld a, l
    add a, $40
    ld l, a
    ld a, $00
    adc a, h
    ld h, a
    dec c
    jr nz, .L_07_4763
    ret
L_07_4780::
    push hl
    ld hl, $d400
    ld c, $10
.L_07_4786:
    ld a, [de]
    inc de
    ld b, a
    push bc
    call L_07_47c2
    ld a, c
    ld [hl+], a
    call L_07_47c2
    ld a, c
    ld [hl+], a
    pop bc
    dec c
    jr nz, .L_07_4786
    ld de, $d400
    pop hl
    call L_07_47ae
    ld de, $d410
    call L_07_47ae
    ld de, $d401
    call L_07_47ae
    ld de, $d411
L_07_47ae::
    ld c, $04
.L_07_47b0:
    ld a, [de]
    ld [hl+], a
    ld b, a
    inc e
    inc e
    ld a, [de]
    ld [hl+], a
    push af
    ld a, b
    ld [hl+], a
    pop af
    ld [hl+], a
    inc e
    inc e
    dec c
    jr nz, .L_07_47b0
    ret
L_07_47c2::
    ld c, $00
    call L_07_47cd
    call L_07_47cd
    call L_07_47cd
L_07_47cd::
    rl b
    push af
    rl c
    pop af
    rl c
    ret
L_07_47d6::
    call L_00_1802
    call L_07_41e3
    ld [$c503], a
    ld a, $08
    ldh [rWX], a
    ld a, $20
    ldh [rSCY], a
    ld a, $e4
    ldh [rBGP], a
    ldh [rOBP0], a
    ld a, $20
    ldh [rWY], a
    ld hl, $8800
    ld de, D_07_7ca6
    call L_07_49ee
    call L_07_43a6
    ld hl, $8000
    ld c, $20
    xor a, a
.L_07_4803:
    ld [hl+], a
    dec c
    jr nz, .L_07_4803
    ld hl, $c008
    ld bc, $3804
    ld de, $8088
.L_07_4810:
    ld a, b
    ld [hl+], a
    ld a, e
    ld [hl+], a
    ld a, d
    ld [hl+], a
    inc l
    inc d
    inc d
    ld a, b
    ld [hl+], a
    ld a, e
    add a, $08
    ld [hl+], a
    ld a, d
    ld [hl+], a
    inc l
    ld a, e
    xor a, $88
    ld e, a
    ld a, d
    add a, $06
    ld d, a
    ld a, b
    add a, $18
    ld b, a
    dec c
    jr nz, .L_07_4810
    ld hl, $c000
    ld de, $d800
    ld bc, $0100
    call CopyBytes
    ld hl, $c701
    ld c, $04
    ld a, $10
.L_07_4844:
    ld [hl+], a
    dec c
    jr nz, .L_07_4844
    call L_07_4a1b
    ld hl, D_07_7cbf
    call PrintString
    ld a, $e7
    ldh [rLCDC], a
    call L_00_19f5
    call $ff80
    call L_07_48ee
    ret nz
    xor a, a
    call L_07_491f
    ret nz
    ld de, D_07_7cab
    ld hl, D_07_7cf7
    call L_07_48c8
    call L_07_48ee
    ret nz
    ld a, $01
    call L_07_491f
    ret nz
    ld de, D_07_7cb0
    ld hl, D_07_7d19
    call L_07_48c8
    call L_07_48ee
    ret nz
    xor a, a
    call L_07_491f
    ret nz
    ld de, D_07_7cb5
    ld hl, D_07_7d4b
    call L_07_48c8
    call L_07_48ee
    ret nz
    xor a, a
    call L_07_491f
    ret nz
    ld de, D_07_7cba
    ld hl, D_07_7d6e
    call L_07_48c8
    call L_07_48ee
    ret nz
    ld a, $01
    call L_07_491f
    ret nz
    call L_00_19f5
    call LcdOff
    call L_07_4a1b
    xor a, a
    ldh [rSCY], a
    ret
L_07_48bb::
    push hl
    push de
    push bc
    call ReadJoypad
    pop bc
    pop de
    pop hl
    ldh a, [$ff8c]
    or a, a
    ret
L_07_48c8::
    push hl
    push de
    call L_00_19f5
    call L_07_495b
    ld hl, $8800
    pop de
    call L_07_49ee
    ld de, $c000
    ld hl, $d800
    ld bc, $0100
    call CopyBytes
    ld a, $20
    ldh [rWY], a
    pop hl
    call PrintString
    jp L_00_19f5
L_07_48ee::
    ld de, $9b00
    ld hl, RstReset
.L_07_48f4:
    push hl
    call L_00_19f5
    call $ff80
    push de
    call L_00_083d
    pop de
    ld a, [$c503]
    and a, $07
    ld [$c503], a
    and a, $03
    call z, L_07_496e
    pop hl
    call L_07_48bb
    ret nz
    inc hl
    inc hl
    ld a, l
    or a, a
    jr nz, .L_07_48f4
    ld a, h
    cp a, $03
    jr nz, .L_07_48f4
    xor a, a
    ret
L_07_491f::
    push af
.L_07_4920:
    pop af
    ld c, a
    ldh a, [rSCY]
    cp a, $20
    jr z, .L_07_492b
    add a, c
    ldh [rSCY], a
.L_07_492b:
    push af
    ld hl, $c008
    ld c, $08
.L_07_4931:
    ld a, [hl]
    or a, a
    jr z, .L_07_4938
    add a, $02
    ld [hl], a
.L_07_4938:
    inc l
    inc l
    inc l
    inc l
    dec c
    jr nz, .L_07_4931
    call L_00_19f5
    call $ff80
    call L_07_48bb
    jr z, .L_07_494e
    pop af
    or a, $ff
    ret
.L_07_494e:
    ldh a, [rWY]
    add a, $02
    ldh [rWY], a
    cp a, $90
    jr nz, .L_07_4920
    pop af
    xor a, a
    ret
L_07_495b::
    ld hl, $9b00
    ld b, $08
.L_07_4960:
    ld c, $80
    call L_00_19f5
    xor a, a
.L_07_4966:
    ld [hl+], a
    dec c
    jr nz, .L_07_4966
    dec b
    jr nz, .L_07_4960
    ret
L_07_496e::
    ld a, e
    cp a, $10
    ret z
    call L_00_19f5
    ldh a, [rSCY]
    or a, a
    jr z, .L_07_497e
    sub a, $02
    ldh [rSCY], a
.L_07_497e:
    ld b, e
    ld hl, $9c25
    call L_07_49d6
    ld hl, $9ce5
    ld a, b
    or a, $20
    ld e, a
    call L_07_49d6
    ld a, $0f
    sub a, b
    or a, $10
    ld e, a
    ld hl, $9c8e
    call L_07_49e2
    ld hl, $9d4e
    set 5, e
    call L_07_49e2
    ld e, b
    inc e
    ld a, e
    cp a, $10
    ret z
    ld hl, $c009
    call L_07_49ca
    ld hl, $c019
    call L_07_49ca
    ld hl, $c011
    call L_07_49be
    ld hl, $c021
L_07_49be::
    ld a, [hl]
    add a, $08
    ld [hl+], a
    inc l
    inc l
    inc l
    ld a, [hl]
    add a, $08
    ld [hl+], a
    ret
L_07_49ca::
    ld a, [hl]
    sub a, $08
    ld [hl+], a
    inc l
    inc l
    inc l
    ld a, [hl]
    sub a, $08
    ld [hl+], a
    ret
L_07_49d6::
    ld c, $0f
.L_07_49d8:
    ld a, [hl-]
    ld [hl+], a
    inc l
    dec c
    jr nz, .L_07_49d8
    dec l
    ld a, [de]
    ld [hl], a
    ret
L_07_49e2::
    ld c, $0f
.L_07_49e4:
    ld a, [hl+]
    ld [hl-], a
    dec l
    dec c
    jr nz, .L_07_49e4
    inc l
    ld a, [de]
    ld [hl], a
    ret
L_07_49ee::
    ld a, [de]
    inc de
    cp a, $ff
    ret z
    push de
    push af
    ld bc, $6ad9
    ld d, $06
    rlca
    jr nc, .L_07_4a02
    ld bc, $5a92
    ld d, $01
.L_07_4a02:
    pop af
    rrca
    rrca
    ld e, a
    ld a, d
    push af
    ld a, e
    and a, $1f
    ld d, a
    ld a, e
    and a, $c0
    add a, c
    ld e, a
    ld a, d
    adc a, b
    ld d, a
    pop af
    call L_00_1811
    pop de
    jr L_07_49ee
L_07_4a1b::
    ld hl, $9800
    xor a, a
    ld c, $08
.L_07_4a21:
    ld [hl], a
    inc l
    jr nz, .L_07_4a21
    inc h
    dec c
    jr nz, .L_07_4a21
    ret
L_07_4a2a::
    call L_00_1802
    call L_07_41e3
    call L_07_4a1b
    ld a, $13
    ld [$c50d], a
    ld hl, D_07_7f5d
    call PrintString
    ld a, $81
    ldh [rLCDC], a
    call L_00_01b5
    call L_07_4b64
    call LcdOff
    ld de, $9700
    ld hl, $8b10
    ld bc, $0010
    call CopyBytes
    ld hl, $8a50
    ld bc, $0010
    call CopyBytes
    ld hl, $8a20
    ld bc, $0010
    call CopyBytes
    ld hl, $8ab0
    ld bc, $0010
    call CopyBytes
    ld hl, $8a10
    ld bc, $0010
    call CopyBytes
    ld hl, D_07_6f00
    ld de, $9000
    ld bc, $0500
    call CopyBytes
    ld hl, D_07_7568
    ld de, $9600
    ld bc, $0040
    call CopyBytes
    ld hl, D_07_7400
    call L_07_45b4
    ld a, $01
    call L_07_46ee
    ld a, [$c7eb]
    ld hl, $8200
    call L_07_4b6c
    ld a, [wTwoPlayer]
    or a, a
    jr z, .L_07_4ac7
    ldh a, [$ff96]
    ld hl, $8300
    call L_07_4b6c
    ld de, $8d80
    ld hl, $8400
    call L_07_4761
    ld de, $8dc0
    ld hl, $8500
    call L_07_4761
.L_07_4ac7:
    call L_07_43a6
    ld hl, D_07_6d18
    ld de, $c000
    ld bc, $0020
    ld a, [wTwoPlayer]
    or a, a
    jr z, .L_07_4adb
    ld c, $40
.L_07_4adb:
    call CopyBytes
    call L_00_01b5
    ld a, $87
    ldh [rLCDC], a
    call L_00_19f5
    call $ff80
.L_07_4aeb:
    ld c, $00
    call L_00_19f5
    ld a, [$c001]
    and a, $08
    ld b, a
    call L_07_4b90
    ld a, [$c001]
    and a, $08
    cp a, b
    call nz, L_07_4751
    inc c
    ld a, [$c001]
    cp a, $3c
    jr nz, .L_07_4aeb
    ld a, $20
    call L_07_4b79
    ld a, [wTwoPlayer]
    or a, a
    jr z, .L_07_4b1d
    ld hl, $c022
    ld a, $30
    call L_07_4b7c
.L_07_4b1d:
    ld c, $5a
    call L_00_184a
    call L_00_19f5
    ld hl, $9990
    ld a, $60
    call PutMetatile
    ld c, $5a
    call L_00_184a
    call L_00_19f5
    ld hl, $9990
    ld a, $2a
    ld [hl+], a
    ld a, $38
    ld [hl+], a
    ld de, $001e
    add hl, de
    ld a, $3a
    ld [hl+], a
    ld a, $3b
    ld [hl], a
    ld c, $a0
    call L_00_184a
    call WaitLY145
    ld hl, $9902
    ld a, $70
    ld [hl+], a
    inc a
    ld [hl+], a
    inc a
    ld [hl], a
    ld l, $0e
    ld [hl+], a
    inc a
    ld [hl+], a
    inc a
    ld [hl], a
    jp L_07_4b64
L_07_4b64::
    ld c, $ff
    call L_00_184a
    jr z, L_07_4b64
    ret
L_07_4b6c::
    rrca
    rrca
    add a, $40
    ld e, a
    ld a, $77
    adc a, $00
    ld d, a
    jp L_07_4761
L_07_4b79::
    ld hl, $c002
L_07_4b7c::
    ld c, a
    ld d, $08
.L_07_4b7f:
    ld a, [hl]
    and a, $0f
    or a, c
    ld [hl+], a
    inc l
    inc l
    inc l
    dec d
    jr nz, .L_07_4b7f
    call L_00_19f5
    jp $ff80
L_07_4b90::
    ld a, c
    and a, $03
    jp nz, L_00_19f5
    ld hl, $c001
    ld d, $10
.L_07_4b9b:
    ld a, [hl]
    add a, $01
    ld [hl+], a
    inc l
    inc l
    inc l
    dec d
    jr nz, .L_07_4b9b
    call L_00_19f5
    jp $ff80
L_07_4bab::
    call LcdOff
    call L_07_4a1b
    call L_00_18b8
    call L_00_19f5
    ld hl, D_07_75a8
    call L_07_45b4
    call L_00_01b5
    ld a, $89
    ldh [rLCDC], a
    ld c, $41
    ld hl, $990e
    ld de, $9d0e
.L_07_4bcc:
    ld b, $10
    call L_00_19f5
.L_07_4bd1:
    ld a, [hl]
    ld [de], a
    ld a, l
    add a, $3b
    ld l, a
    ld a, h
    adc a, $02
    and a, $03
    or a, $98
    ld h, a
    ld a, e
    add a, $3b
    ld e, a
    ld a, d
    adc a, $02
    and a, $03
    or a, $9c
    ld d, a
    dec b
    jr nz, .L_07_4bd1
    dec c
    jr nz, .L_07_4bcc
    ld c, $ff
    call L_00_184a
    jr nz, .L_07_4bfe
    ld c, $ff
    call L_00_184a
    xor a, a
.L_07_4bfe:
    push af
    call LcdOff
    call L_07_4a1b
    pop af
    ret
L_07_4c07::
    call L_07_4c41
    ld hl, D_07_7730
    ld de, $8bb0
    ld bc, $0010
    call CopyBytes
    ld hl, D_07_7d91
    call L_07_4c9a
    ld hl, D_07_7e7d
    ld de, $9100
    ld bc, $0040
    call CopyBytes
    ld hl, $980d
    ld a, $10
    call PutMetatile
    ld a, $81
    ldh [rLCDC], a
    ld c, $ff
.L_07_4c36:
    call L_00_184a
    jr nz, .L_07_4c36
    push af
    call L_00_035e
    pop af
    ret
L_07_4c41::
    ld a, $07
    ld [$c7e8], a
    ld [$c7e7], a
    call L_00_1802
    or a, $ff
    call L_00_182b
    jp L_07_4a1b
L_07_4c54::
    call L_07_4c41
    ld hl, D_07_7710
    ld de, $8b90
    ld bc, $0030
    call CopyBytes
    ld hl, D_07_7df0
    call L_07_4c9a
    ld hl, D_07_7e12
    ld a, [$c548]
    rrca
    ld hl, D_07_7e19
    call L_07_4c9a
    ld a, $81
    ldh [rLCDC], a
    ld c, $ff
    call L_00_184a
    call LcdOff
    call L_07_4a1b
    ld hl, D_07_7ebd
    call L_07_4c9a
    ld a, $81
    ldh [rLCDC], a
    ld c, $ff
    call L_00_184a
    push af
    call L_00_035e
    pop af
    ret
L_07_4c9a::
    ld bc, $7e20
    ld de, wEventQueue
    call L_00_18db
    jp PrintString
D_07_4ca6::
    INCBIN "assets/bank_07/4ca6.bin"
D_07_50c6::
    INCBIN "assets/bank_07/50c6.bin"
D_07_522e::
    INCBIN "assets/bank_07/522e.bin"
D_07_549e::
    INCBIN "assets/bank_07/549e.bin"
D_07_54ec::
    INCBIN "assets/bank_07/54ec.bin"
D_07_59ec::
    INCBIN "assets/bank_07/59ec.bin"
D_07_5aa0::
    INCBIN "assets/bank_07/5aa0.bin"
D_07_5ac0::
    INCBIN "assets/bank_07/5ac0.bin"
D_07_5b80::
    INCBIN "assets/bank_07/5b80.bin"
D_07_5ba0::
    INCBIN "assets/bank_07/5ba0.bin"
D_07_5c20::
    INCBIN "assets/bank_07/5c20.bin"
D_07_5d50::
    INCBIN "assets/bank_07/5d50.bin"
D_07_6550::
    INCBIN "assets/bank_07/6550.bin"
D_07_6b90::
    INCBIN "assets/bank_07/6b90.bin"
D_07_6cf8::
    INCBIN "assets/bank_07/6cf8.bin"
D_07_6d18::
    INCBIN "assets/bank_07/6d18.bin"
D_07_6d58::
    INCBIN "assets/bank_07/6d58.bin"
D_07_6d78::
    INCBIN "assets/bank_07/6d78.bin"
D_07_6d80::
    INCBIN "assets/bank_07/6d80.bin"
D_07_6f00::
    INCBIN "assets/bank_07/6f00.bin"
D_07_7400::
    INCBIN "assets/bank_07/7400.bin"
D_07_7568::
    INCBIN "assets/bank_07/7568.bin"
D_07_75a8::
    INCBIN "assets/bank_07/75a8.bin"
D_07_7710::
    INCBIN "assets/bank_07/7710.bin"
D_07_7730::
    INCBIN "assets/bank_07/7730.bin"
D_07_7940::
    INCBIN "assets/bank_07/7940.bin"
D_07_79f4::
    INCBIN "assets/bank_07/79f4.bin"
D_07_7c24::
    INCBIN "assets/bank_07/7c24.bin"
D_07_7c89::
    INCBIN "assets/bank_07/7c89.bin"
D_07_7ca6::
    INCBIN "assets/bank_07/7ca6.bin"
D_07_7cab::
    INCBIN "assets/bank_07/7cab.bin"
D_07_7cb0::
    INCBIN "assets/bank_07/7cb0.bin"
D_07_7cb5::
    INCBIN "assets/bank_07/7cb5.bin"
D_07_7cba::
    INCBIN "assets/bank_07/7cba.bin"
D_07_7cbf::
    INCBIN "assets/bank_07/7cbf.bin"
D_07_7cf7::
    INCBIN "assets/bank_07/7cf7.bin"
D_07_7d19::
    INCBIN "assets/bank_07/7d19.bin"
D_07_7d4b::
    INCBIN "assets/bank_07/7d4b.bin"
D_07_7d6e::
    INCBIN "assets/bank_07/7d6e.bin"
D_07_7d91::
    INCBIN "assets/bank_07/7d91.bin"
D_07_7df0::
    INCBIN "assets/bank_07/7df0.bin"
D_07_7e12::
    INCBIN "assets/bank_07/7e12.bin"
D_07_7e19::
    INCBIN "assets/bank_07/7e19.bin"
D_07_7e7d::
    INCBIN "assets/bank_07/7e7d.bin"
D_07_7ebd::
    INCBIN "assets/bank_07/7ebd.bin"
D_07_7f5d::
    INCBIN "assets/bank_07/7f5d.bin"
