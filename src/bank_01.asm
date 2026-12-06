INCLUDE "src/hardware.inc"
INCLUDE "src/constants.inc"

SECTION "bank01", ROMX[$4000], BANK[1]

L_01_4000::
    xor a, a
    ldh [$ff8c], a
    ldh [$ff8d], a
    ld a, [$c7e4]
    or a, a
    call z, ReadJoypad
    ld a, [$c537]
    or a, a
    jr z, .L_01_402d
    xor a, a
    ldh [$ff8c], a
    ldh [$ff8d], a
    ld a, [$d003]
    or a, a
    jr nz, .L_01_402d
    ld a, [$d000]
    ld b, a
    ld a, [$d001]
    swap a
    or a, b
    call L_01_46e7
    call L_01_4956
.L_01_402d:
    ldh a, [$ff8d]
    bit 3, a
    jr z, .L_01_4037
    xor a, a
    call L_01_46c8
.L_01_4037:
    ld a, [wEventQueueRead]
    ld b, a
    ld a, [wEventQueueWrite]
    sub a, b
    bit 7, a
    jr z, .L_01_4047
    ld a, $ce
    ldh [$ff8c], a
.L_01_4047:
    call L_01_4683
    jp z, .L_01_45b7
    or a, a
    jr z, .L_01_4037
    cp a, $fb
    jp nz, .L_01_4160
    ld a, $01
    ld [wDmaInhibit], a
    ld [$c553], a
    xor a, a
    ldh [rBGP], a
    ldh [rOBP0], a
    ld [$c7e6], a
    dec a
    ld [$c507], a
.L_01_4069:
    ld hl, $d000
    ld c, $00
    ld d, $00
    call L_01_4692
    ld h, $c6
    call L_01_4692
    ld hl, $c5b0
    ld c, $10
    call L_01_4692
    ld hl, hSlotGfx
    ld c, $10
    call L_01_4692
    ld hl, $c53b
    ld c, $01
    call L_01_4692
    ld hl, $c580
    ld c, $10
    call L_01_4692
    ld hl, $c71f
    ld c, $01
    call L_01_4692
    ld hl, hBitBuffer
    ld c, $01
    call L_01_4692
    ld hl, wAreaId
    ld c, $01
    call L_01_4692
    ld hl, $c55c
    ld c, $01
    call L_01_4692
    call L_01_467b
    cp a, d
    jr z, .L_01_40d2
    call L_01_4ffa
    ld a, $f0
    ld [wJoyTx], a
    call L_01_46aa
.L_01_40c9:
    call L_01_467b
    cp a, $fb
    jr nz, .L_01_40c9
    jr .L_01_4069
.L_01_40d2:
    call L_01_4ffa
    call L_01_4ffa
    ld a, $f1
    ld [wJoyTx], a
    call L_01_46aa
    ld a, $f1
    ld [wJoyTx], a
    call L_01_46aa
    xor a, a
    ld [wJoyTx], a
    ld [$c553], a
    ldh a, [hBitBuffer]
    call L_01_46e7
    call LcdOff
    ld hl, $d300
    ld c, a
.L_01_40fb:
    ld [hl+], a
    dec c
    jr nz, .L_01_40fb
    di
    ld a, [$c71f]
    and a, $0f
    ld [$c71f], a
    call ClearSprites
    call DrawAreaMap
    call L_00_1557
    call L_00_1537
    call RestoreMapAfterDialog
    ei
    xor a, a
    ldh [rSB], a
    ld a, $80
    ldh [rSC], a
    ld a, $02
    ld [wDmaInhibit], a
    ld a, $e7
    ldh [rLCDC], a
    ld hl, wEventQueue
    xor a, a
.L_01_412c:
    ld [hl], a
    inc l
    jr nz, .L_01_412c
    di
    ld a, [wEventQueueWrite]
    ld [wEventQueueRead], a
    ei
    ld c, $10
.L_01_413a:
    ld a, $08
    ld [wJoyTx], a
    call L_01_46aa
    call L_01_4ffa
    dec c
    jr nz, .L_01_413a
    call L_01_4ffa
    ld a, $e4
    ldh [rBGP], a
    ldh [rOBP0], a
    ld hl, $c000
    ld a, $50
    ld [hl+], a
    ld [hl], $48
    inc l
    inc l
    inc l
    ld [hl+], a
    ld [hl], a
    jr .L_01_41ae
.L_01_4160:
    cp a, $fa
    jr nz, .L_01_417d
    call L_01_467b
    call L_01_46e7
    call UpdatePlayerCell
    call L_01_4956
    ldh a, [hPlayerCell]
    ld l, a
    ld h, $c6
    ld a, [hl]
    ldh [$ff96], a
    call L_00_0b16
    jr .L_01_41ae
.L_01_417d:
    cp a, $f9
    jr nz, .L_01_419d
    call L_01_467b
    ld l, a
    ld h, $c6
    call L_01_467b
    and a, $7f
    ld [hl], a
    ld h, a
    ld a, $01
    ld [wDmaInhibit], a
    call L_00_046f
    ld a, $02
    ld [wDmaInhibit], a
    jr .L_01_41ae
.L_01_419d:
    cp a, $f8
    jr nz, .L_01_41b1
    call L_00_14bd
.L_01_41a4:
    call L_01_467b
    cp a, $f7
    jr nz, .L_01_41a4
    call L_00_035e
.L_01_41ae:
    jp .L_01_448f
.L_01_41b1:
    cp a, $f6
    jr nz, .L_01_41cc
    call L_01_467b
    ld l, a
    call L_01_467b
    ld b, a
    ld a, $01
    ld [wDmaInhibit], a
    call L_00_1445
    ld a, $02
    ld [wDmaInhibit], a
    jr .L_01_41ae
.L_01_41cc:
    cp a, $f5
    jr nz, .L_01_41dd
    call L_01_467b
    and a, $80
    ld [$c7e6], a
    call L_01_514a
    jr .L_01_41ae
.L_01_41dd:
    cp a, $f4
    jr nz, .L_01_41ee
    ld a, $f0
    ld [$c000], a
    ld [$c004], a
    ld [$c537], a
    jr .L_01_41ae
.L_01_41ee:
    cp a, $f3
    jr nz, .L_01_4200
.L_01_41f2:
    ld a, $50
    ld [$c000], a
    ld [$c004], a
    xor a, a
    ld [$c537], a
    jr .L_01_41ae
.L_01_4200:
    cp a, $cd
    jr nz, .L_01_420b
    xor a, a
    ldh [rBGP], a
    ldh [rOBP0], a
    jr .L_01_41f2
.L_01_420b:
    cp a, $f2
    jr nz, .L_01_421a
    call L_01_467b
    ld [wMp], a
    call L_00_13e8
    jr .L_01_41ae
.L_01_421a:
    cp a, $f1
    jr nz, .L_01_422a
    call L_01_467b
    ld l, a
    ld h, $d3
    call L_01_4e46
.L_01_4227:
    jp .L_01_4037
.L_01_422a:
    cp a, $f0
    jr nz, .L_01_4239
    call L_01_467b
    ld [wHp], a
    call L_00_138b
    jr .L_01_4227
.L_01_4239:
    cp a, $a8
    jr nz, .L_01_4259
    call L_01_467b
    or a, a
    jr z, .L_01_4252
    and a, $f0
    add a, $03
    ld l, a
    ld h, $d0
    ld a, [hl]
    or a, a
    jr z, .L_01_4227
    cp a, $ff
    jr z, .L_01_4227
.L_01_4252:
    add a, $03
    call L_00_07a4
    jr .L_01_4227
.L_01_4259:
    cp a, $a9
    jp nz, .L_01_42f0
    ld a, $01
    ld [$c53e], a
    ld [wDmaInhibit], a
    xor a, a
    ld [$c7e4], a
    ld a, [$c507]
    cp a, $ff
    jr z, .L_01_429d
    or a, a
    jr z, .L_01_429a
    dec a
    jr nz, .L_01_427f
    ld a, [$c50b]
    call L_00_0a14
    jr .L_01_429d
.L_01_427f:
    dec a
    jr nz, .L_01_428a
    call ShowTalkRecord
    call L_01_50c3
    jr .L_01_429d
.L_01_428a:
    dec a
    jr nz, .L_01_429d
    ld a, [$c535]
    ldh [hBitBuffer], a
    ld a, [$c50b]
    call ShowTalkRecord
    jr .L_01_429d
.L_01_429a:
    call L_00_0f3a
.L_01_429d:
    ld de, wJoyTx
    ld a, $cc
    ld [de], a
    call L_01_46aa
    ld c, $06
.L_01_42a8:
    call WaitVBlank
    dec c
    jr nz, .L_01_42a8
    xor a, a
    ld [$c53e], a
    ld a, $aa
    ld [de], a
    call L_01_46aa
    ld a, [$d126]
    call L_01_46a2
    ld a, [$d125]
    call L_01_46a2
    ld hl, wPlayerRecord
    ld c, $20
.L_01_42c9:
    ld a, [hl+]
    call L_01_46a2
    dec c
    jr nz, .L_01_42c9
    ld a, [wMp]
    call L_01_46a2
    ld a, [wHp]
    call L_01_46a2
    ld a, [$c547]
    call L_01_46a2
    ld a, $ff
    ld [$c547], a
    ld [wDmaInhibit], a
    ld [$c507], a
    jp L_01_4000
.L_01_42f0:
    cp a, $aa
    jr nz, .L_01_4306
    xor a, a
    ld [$c7ea], a
    call PlaySfx25
    ld a, $02
    ld [$c7ea], a
    call L_01_46c8
.L_01_4303:
    jp .L_01_4037
.L_01_4306:
    cp a, $ab
    jr nz, .L_01_4316
    call L_01_467b
    ld e, a
    call L_01_467b
    call L_00_0d6b
    jr .L_01_4303
.L_01_4316:
    cp a, $ac
    jr nz, .L_01_433b
    call L_01_467b
    ld e, $20
    ld hl, wPlayerRecord
.L_01_4322:
    cp a, [hl]
    jr z, .L_01_4333
    inc l
    dec e
    jr nz, .L_01_4322
    ld hl, $d125
    cp a, [hl]
    jr z, .L_01_4333
    inc l
    cp a, [hl]
    jr nz, .L_01_4303
.L_01_4333:
    ld a, $ff
    ld [hl], a
    call L_00_04c1
    jr .L_01_4303
.L_01_433b:
    cp a, $ad
    jr nz, .L_01_434e
    ld hl, $d180
    ld c, $03
.L_01_4344:
    call L_01_467b
    cpl
    ld [hl+], a
    dec c
    jr nz, .L_01_4344
    jr .L_01_4303
.L_01_434e:
    cp a, $ae
    jr nz, .L_01_4374
    ld hl, $d180
    ld c, $0c
.L_01_4357:
    call L_01_467b
    cpl
    ld [hl+], a
    dec c
    jr nz, .L_01_4357
    call L_01_467b
    ld [$c7e3], a
    xor a, a
    ld [$c7ea], a
    call PlaySfx25
    ld a, $01
    ld [$c7ea], a
    jp L_00_0708
.L_01_4374:
    cp a, $af
    jr nz, .L_01_4380
    call L_01_467b
    call PlayMusicPreserveAf
    jr .L_01_4303
.L_01_4380:
    cp a, $cf
    jr nz, .L_01_4397
    call L_01_467b
    ld [$c50b], a
    call L_01_467b
    ld [$c535], a
    ld a, $03
    call L_01_46c8
    jr .L_01_43a1
.L_01_4397:
    cp a, $ce
    jr nz, .L_01_43a4
    ld de, $5cd7
    call L_00_0630
.L_01_43a1:
    jp .L_01_4037
.L_01_43a4:
    ld b, a
    and a, $f0
    cp a, $b0
    jr nz, .L_01_4423
    call L_01_467b
    ld e, a
    call L_01_467b
    ld c, a
    call L_01_467b
    ld d, a
    and a, $1f
    rlca
    rlca
    rlca
    ld l, a
    ld h, $d3
    ld a, [hl]
    or a, a
    jr z, .L_01_43cc
    push hl
    push de
    push bc
    call L_01_4e46
    pop bc
    pop de
    pop hl
.L_01_43cc:
    ld a, e
    ld [hl+], a
    ld a, c
    and a, $0f
    ld [hl+], a
    ld a, c
    and a, $f0
    swap a
    ld [hl+], a
    xor a, a
    bit 3, b
    jr nz, .L_01_43e5
    ld a, $10
    bit 2, b
    jr z, .L_01_43e5
    ld a, $f0
.L_01_43e5:
    ld [hl+], a
    xor a, a
    bit 1, b
    jr nz, .L_01_43f3
    ld a, $10
    bit 0, b
    jr z, .L_01_43f3
    ld a, $f0
.L_01_43f3:
    ld [hl+], a
    ld a, d
    and a, $a0
    ld [hl+], a
    ld a, e
    cp a, $d5
    jr nz, .L_01_4401
    ld a, $ff
    jr .L_01_440b
.L_01_4401:
    cp a, $31
    jr nz, .L_01_4409
    ld a, $17
    jr .L_01_440b
.L_01_4409:
    ld a, $f8
.L_01_440b:
    ld [hl+], a
    xor a, a
    ld [hl], a
    ld a, l
    rrca
    rrca
    rrca
    and a, $1f
    or a, $a0
    ld l, a
    ld h, $c7
    xor a, a
    bit 6, d
    jr z, .L_01_4420
    ld a, $f1
.L_01_4420:
    ld [hl], a
    jr .L_01_448f
.L_01_4423:
    ld a, b
    and a, $fc
    cp a, $fc
    jr nz, .L_01_4492
    ld hl, rSCX
    ld a, b
    and a, $03
    ld bc, $1000
    ld de, $787a
    or a, a
    jr z, .L_01_4453
    ld de, $7a78
    ld bc, $2020
    cp a, $01
    jr z, .L_01_4456
    ld de, $7072
    ld bc, $4000
    dec l
    cp a, $03
    jr z, .L_01_4456
    ld de, $686a
    ld b, $80
.L_01_4453:
    inc [hl]
    jr .L_01_4457
.L_01_4456:
    dec [hl]
.L_01_4457:
    ld a, c
    ld [$c003], a
    ld [$c007], a
    ld a, [$c002]
    cp a, d
    jr z, .L_01_4471
    xor a, $04
    cp a, d
    jr nz, .L_01_4471
    ld a, [$c002]
    ld d, a
    ld a, [$c006]
    ld e, a
.L_01_4471:
    ld a, [$c503]
    and a, $03
    jr nz, .L_01_4480
    ld a, d
    xor a, $04
    ld d, a
    ld a, e
    xor a, $04
    ld e, a
.L_01_4480:
    ld a, d
    ld [$c002], a
    ld a, e
    ld [$c006], a
    ld a, b
    ld [$c51d], a
    call L_00_08d5
.L_01_448f:
    jp .L_01_4037
.L_01_4492:
    ld a, b
    and a, $c0
    cp a, $40
    jr nz, .L_01_44ce
    ld h, $d0
    ld a, b
    and a, $0f
    ld d, a
    swap a
    ld l, a
    call L_01_467b
    ld c, a
    and a, $0f
    ld [hl+], a
    ld a, c
    and a, $f0
    swap a
    ld [hl+], a
    ld a, d
    ld de, RstReset
    or a, a
    jr z, .L_01_44c5
    ld d, $f0
    bit 4, b
    jr z, .L_01_44be
    ld d, $10
.L_01_44be:
    bit 5, b
    jr z, .L_01_44c5
    ld e, d
    ld d, $00
.L_01_44c5:
    inc l
    inc l
    ld a, d
    ld [hl+], a
    ld a, e
    ld [hl], a
    jp .L_01_448f
.L_01_44ce:
    ld a, b
    and a, $f0
    cp a, $e0
    jr nz, .L_01_4531
    ld hl, $d005
    ld a, b
    swap a
    rlca
    jr nc, .L_01_450a
.L_01_44de:
    ld a, [hl]
    or a, a
    jr nz, .L_01_44e6
    ld a, $0f
    jr .L_01_44ff
.L_01_44e6:
    bit 7, a
    jr nz, .L_01_44f9
    dec a
    jr nz, .L_01_44ff
    ld b, $01
.L_01_44ef:
    ld [hl], a
    ld a, b
    dec l
    dec l
    dec l
    dec l
    add a, [hl]
    ld [hl], a
    jr .L_01_4507
.L_01_44f9:
    cpl
    inc a
    ld b, a
    ld a, $10
    sub a, b
.L_01_44ff:
    ld [hl], a
    ld l, $04
    ld a, [hl+]
    or a, [hl]
    call nz, L_01_5005
.L_01_4507:
    jp .L_01_4037
.L_01_450a:
    rlca
    jr nc, .L_01_4528
.L_01_450d:
    ld a, [hl]
    or a, a
    jr nz, .L_01_4515
    ld a, $f1
    jr .L_01_44ff
.L_01_4515:
    bit 7, a
    jr z, .L_01_4520
    inc a
    jr nz, .L_01_44ff
    ld b, $ff
    jr .L_01_44ef
.L_01_4520:
    ld b, a
    ld a, $10
    sub a, b
    cpl
    inc a
    jr .L_01_44ff
.L_01_4528:
    dec l
    rlca
    jr c, .L_01_450d
    rlca
    jr c, .L_01_44de
    jr .L_01_4507
.L_01_4531:
    cp a, $d0
    jr nz, .L_01_454c
    call L_01_467b
    ldh [hPlayerCell], a
    ld a, b
    and a, $0f
    ld hl, $c5b0
    add a, l
    ld l, a
    ld e, $00
    call L_00_0c76
    call UpdatePlayerCell
    jr .L_01_4507
.L_01_454c:
    cp a, $a0
    jr nz, .L_01_4575
    ld a, b
    push af
    and a, $04
    push bc
    call z, SwapPlayerAndPartner
    pop bc
    ld a, b
    ld b, $80
    and a, $03
    inc a
.L_01_455f:
    dec a
    jr z, .L_01_4566
    rrc b
    jr .L_01_455f
.L_01_4566:
    ld a, b
    ld [$c533], a
    call L_00_1926
    pop af
    and a, $04
    call z, SwapPlayerAndPartner
    jr .L_01_4507
.L_01_4575:
    cp a, $90
    jr nz, .L_01_4589
    ld a, b
    swap a
    and a, $f0
    ld c, a
    ld d, $d0
    ld e, a
    ld a, [de]
    inc a
    call nz, L_00_0922
    jr .L_01_45a6
.L_01_4589:
    cp a, $80
    jr nz, .L_01_45a9
    call L_01_467b
    ld c, a
    ld a, b
    swap a
    and a, $f0
    or a, $03
    ld l, a
    ld h, $d0
    ld a, [hl]
    or a, a
    jr z, .L_01_45a6
    inc a
    jr z, .L_01_45a6
    ld a, c
    call PlayMusicPreserveAf
.L_01_45a6:
    jp .L_01_4037
.L_01_45a9:
    ld a, b
    or a, a
    jr z, .L_01_45b7
    cp a, $f7
    jr z, .L_01_45b7
.L_01_45b1:
    call L_01_467b
    or a, a
    jr nz, .L_01_45b1
.L_01_45b7:
    ldh a, [hVBlankFlag]
    or a, a
    jp z, .L_01_4037
    xor a, a
    ldh [hVBlankFlag], a
    ld a, [$c7e4]
    or a, a
    jr z, .L_01_45ca
    dec a
    ld [$c7e4], a
.L_01_45ca:
    call L_00_1717
    call L_00_0720
    ld hl, $c000
    ld de, $d800
    ld bc, $00a0
    call CopyBytes
    ld hl, $d000
    ld de, $d900
    ld bc, $0100
    call CopyBytes
    ld a, $01
    ld [wDmaInhibit], a
    call L_01_506a
    call L_01_482c
    call L_01_46f9
    ld hl, $d003
    ld d, $d8
L_01_45fb::
    ld a, [hl]
    or a, a
    jr z, L_01_4644
    cp a, $ff
    INCBIN "assets/bank_01/4601.bin"
L_01_4602::
    ld b, c
    push hl
    ld b, a
    ld h, $d9
    ld a, [hl]
    or a, a
    jr z, .L_01_4643
    cp a, $ff
    jr z, .L_01_4643
    ld e, a
    ld l, b
    ld h, $c0
    inc l
    inc l
    inc e
    inc e
    push hl
    ld hl, $c590
    ld c, $10
.L_01_461d:
    ld a, [hl+]
    or a, a
    jr z, .L_01_462b
    ld a, [hl]
    sub a, $03
    cp a, b
    jr nz, .L_01_462b
    ld b, $ff
    jr .L_01_4631
.L_01_462b:
    inc l
    dec c
    jr nz, .L_01_461d
    ld b, $ef
.L_01_4631:
    pop hl
    ld a, [de]
    ld [hl+], a
    inc e
    ld a, [de]
    and a, b
    ld [hl+], a
    inc e
    inc l
    inc l
    inc e
    inc e
    ld a, [de]
    ld [hl+], a
    inc e
    ld a, [de]
    and a, b
    ld [hl], a
.L_01_4643:
    pop hl
L_01_4644::
    ld a, l
    add a, $10
    ld l, a
    cp a, $03
    jr nz, L_01_45fb
    ld a, $02
    ld [wDmaInhibit], a
    call L_00_083d
    call L_01_4bab
    call L_00_0980
    call L_00_07ca
    call L_00_15b3
    ld hl, $c002
    ld c, $14
.L_01_4665:
    ld a, [hl]
    cp a, $fe
    jr nz, .L_01_4671
    ld d, h
    ld e, l
    dec e
    dec e
    call Clear8Bytes
.L_01_4671:
    ld a, l
    add a, $08
    ld l, a
    dec c
    jr nz, .L_01_4665
    jp L_01_4000
L_01_467b::
    push hl
.L_01_467c:
    call L_01_4683
    jr z, .L_01_467c
    pop hl
    ret
L_01_4683::
    ld hl, wEventQueueRead
    ld a, [hl-]
    cp a, [hl]
    ret z
    inc l
    inc [hl]
    ld l, a
    ld h, $cc
    ld a, [hl]
    bit 7, h
    ret
L_01_4692::
    push hl
    call L_01_4683
    pop hl
    jr z, L_01_4692
    rlc d
    ld [hl+], a
    add a, d
    ld d, a
    dec c
    jr nz, L_01_4692
    ret
L_01_46a2::
    cp a, $4f
    jr nz, .L_01_46a7
    dec a
.L_01_46a7:
    xor a, $80
    ld [de], a
L_01_46aa::
    push bc
    push hl
    ld b, a
.L_01_46ad:
    ld hl, RstReset
.L_01_46b0:
    ld a, [wJoyTx]
    or a, a
    jr z, .L_01_46c5
    inc hl
    ld a, h
    cp a, $20
    jr nz, .L_01_46b0
    ld a, b
    ldh [rSB], a
    ld a, $80
    ldh [rSC], a
    jr .L_01_46ad
.L_01_46c5:
    pop hl
    pop bc
    ret
L_01_46c8::
    push bc
    ld b, a
    ld a, [$c507]
    cp a, $ff
    jr z, .L_01_46d6
    cp a, b
    jr z, .L_01_46d6
    pop bc
    ret
.L_01_46d6:
    ld a, b
    pop bc
    ld [$c507], a
    ld a, $1e
    ld [$c7e4], a
    ld a, $cc
    ld [wJoyTx], a
    jr L_01_46aa
L_01_46e7::
    ld b, a
    ld hl, rSCY
    and a, $f0
    sub a, $40
    ld [hl+], a
    ld a, b
    swap a
    and a, $f0
    sub a, $40
    ld [hl], a
    ret
L_01_46f9::
    ldh a, [rSCX]
    add a, $40
    ld c, a
    ldh a, [rSCY]
    add a, $40
    ld b, a
    ld hl, $d300
.L_01_4706:
    push hl
    ld a, [hl+]
    or a, a
    jp z, .L_01_47ff
    inc l
    inc l
    ld a, [hl+]
    ld d, a
    or a, a
    jr z, .L_01_471c
    ld a, $10
    bit 7, d
    jr z, .L_01_471b
    ld a, $f0
.L_01_471b:
    sub a, d
.L_01_471c:
    ld d, a
    ld a, [hl-]
    ld e, a
    or a, a
    jr z, .L_01_472b
    ld a, $10
    bit 7, e
    jr z, .L_01_472a
    ld a, $f0
.L_01_472a:
    sub a, e
.L_01_472b:
    ld e, a
    dec l
    dec l
    ld a, [hl+]
    swap a
    add a, d
    ld d, a
    cp a, $50
    jr nc, .L_01_473e
    ld a, c
    cp a, $b0
    jr nc, .L_01_4752
    jr .L_01_4747
.L_01_473e:
    cp a, $b0
    jr c, .L_01_4747
    ld a, c
    cp a, $50
    jr c, .L_01_4752
.L_01_4747:
    ld a, d
    sub a, c
    ld d, a
    cp a, $41
    jr c, .L_01_4755
    cp a, $b9
    jr nc, .L_01_4755
.L_01_4752:
    jp .L_01_4808
.L_01_4755:
    ld a, [hl-]
    swap a
    add a, e
    ld e, a
    cp a, $50
    jr nc, .L_01_4765
    ld a, b
    cp a, $b0
    jr nc, .L_01_4752
    jr .L_01_476e
.L_01_4765:
    cp a, $b0
    jr c, .L_01_476e
    ld a, b
    cp a, $50
    jr c, .L_01_4752
.L_01_476e:
    ld a, e
    sub a, b
    cp a, $50
    jr c, .L_01_4778
    cp a, $b9
    jr c, .L_01_4752
.L_01_4778:
    add a, $50
    push af
    dec l
    ld a, [hl+]
    bit 0, a
    jr z, .L_01_47fe
    and a, $fe
    push bc
    ld b, a
    ld e, $00
    and a, $f8
    cp a, $d0
    jr z, .L_01_47ab
    inc l
    inc l
    inc l
    inc l
    ld a, [hl-]
    rla
    jr c, .L_01_47ab
    ld a, [hl-]
    or a, a
    jr z, .L_01_479e
    rla
    jr c, .L_01_479e
    ld e, $40
.L_01_479e:
    ld a, [hl]
    or a, a
    jr z, .L_01_47ab
    rla
    jr c, .L_01_47ab
    set 5, e
    ld a, b
    xor a, $02
    ld b, a
.L_01_47ab:
    ld a, b
    cp a, $12
    jr nz, .L_01_47b4
    ld a, $10
    ld e, $40
.L_01_47b4:
    cp a, $16
    jr nz, .L_01_47ba
    ld e, $20
.L_01_47ba:
    ldh [$ff90], a
    ld a, l
    rrca
    rrca
    rrca
    and a, $1f
    or a, $a0
    ld b, $c7
    ld c, a
    ld a, [bc]
    cp a, $f1
    jr nz, .L_01_47ce
    set 4, e
.L_01_47ce:
    pop bc
    call L_00_1705
    jr nz, .L_01_47fe
    pop af
    ld [hl+], a
    push hl
    inc l
    inc l
    inc l
    ld [hl], a
    pop hl
    ld a, d
    add a, $48
    ld [hl+], a
    push hl
    inc l
    inc l
    inc l
    add a, $08
    ld [hl], a
    pop hl
    ldh a, [$ff90]
    ld [hl+], a
    xor a, $02
    inc l
    inc l
    inc l
    ld [hl+], a
    ld a, e
    ld [hl-], a
    dec l
    dec l
    dec l
    ld [hl], a
    ld a, l
    sub a, $03
    pop hl
    ld [hl], a
    jr .L_01_4800
.L_01_47fe:
    pop af
.L_01_47ff:
    pop hl
.L_01_4800:
    ld a, l
    add a, $08
    ld l, a
    jp nc, .L_01_4706
    ret
.L_01_4808:
    pop hl
    ld a, [hl]
    bit 0, a
    jr nz, .L_01_4800
    push hl
    ld h, $c0
    ld l, a
    inc l
    inc l
    ld a, [hl+]
    ld e, a
    ld a, [hl-]
    bit 5, a
    jr z, .L_01_481d
    dec e
    dec e
.L_01_481d:
    dec l
    dec l
    xor a, a
    ld d, $08
.L_01_4822:
    ld [hl+], a
    dec d
    jr nz, .L_01_4822
    pop hl
    ld a, e
    inc a
    ld [hl], a
    jr .L_01_4800
L_01_482c::
    ldh a, [rSCX]
    add a, $40
    ld c, a
    ldh a, [rSCY]
    add a, $40
    ld b, a
    ld hl, $d000
    ld a, [$c537]
    cp a, $06
    jr nz, .L_01_4842
    ld l, $10
.L_01_4842:
    push hl
    ld a, [hl+]
    cp a, $ff
    jp z, .L_01_4916
    inc l
    inc l
    inc l
    ld a, [hl+]
    ld d, a
    or a, a
    jr z, .L_01_485a
    ld a, $10
    bit 7, d
    jr z, .L_01_4859
    ld a, $f0
.L_01_4859:
    sub a, d
.L_01_485a:
    ld d, a
    ld a, [hl-]
    ld e, a
    or a, a
    jr z, .L_01_4869
    ld a, $10
    bit 7, e
    jr z, .L_01_4868
    ld a, $f0
.L_01_4868:
    sub a, e
.L_01_4869:
    ld e, a
    dec l
    dec l
    dec l
    dec l
    ld a, [hl+]
    swap a
    add a, d
    ld d, a
    cp a, $50
    jr nc, .L_01_487e
    ld a, c
    cp a, $b0
    jr nc, .L_01_4892
    jr .L_01_4887
.L_01_487e:
    cp a, $b0
    jr c, .L_01_4887
    ld a, c
    cp a, $50
    jr c, .L_01_4892
.L_01_4887:
    ld a, d
    sub a, c
    ld d, a
    cp a, $41
    jr c, .L_01_4897
    cp a, $b9
    jr nc, .L_01_4897
.L_01_4892:
    inc l
    inc l
    jp .L_01_4920
.L_01_4897:
    ld a, [hl+]
    swap a
    add a, e
    ld e, a
    cp a, $50
    jr nc, .L_01_48a7
    ld a, b
    cp a, $b0
    jr nc, .L_01_48ba
    jr .L_01_48b0
.L_01_48a7:
    cp a, $b0
    jr c, .L_01_48b0
    ld a, b
    cp a, $50
    jr c, .L_01_48ba
.L_01_48b0:
    ld a, e
    sub a, b
    cp a, $50
    jr c, .L_01_48bd
    cp a, $b9
    jr nc, .L_01_48bd
.L_01_48ba:
    inc l
    jr .L_01_4920
.L_01_48bd:
    push af
    ld a, [hl+]
    ldh [$ff90], a
    ld a, [hl]
    or a, a
    jr nz, .L_01_4933
    pop af
    add a, $50
    push hl
    push af
    call L_00_1705
    pop af
    ld [hl+], a
    push hl
    inc l
    inc l
    inc l
    ld [hl], a
    pop hl
    ld a, d
    add a, $48
    ld [hl+], a
    push hl
    inc l
    inc l
    inc l
    add a, $08
    ld [hl], a
    pop hl
    ldh a, [$ff90]
    cp a, $68
    jr c, .L_01_48eb
    cp a, $80
    jr c, .L_01_48ed
.L_01_48eb:
    or a, $80
.L_01_48ed:
    and a, $fe
    ld [hl+], a
    add a, $02
    inc l
    inc l
    inc l
    ld [hl+], a
    ld a, l
    sub a, $07
    pop hl
    ld [hl+], a
    rrca
    rrca
    rrca
    and a, $1f
    ld e, a
    ld d, $c7
    ld a, l
    and a, $f0
    or a, $0b
    ld l, a
    ld a, [hl]
    ld l, a
    ld a, [de]
    and a, $f0
    cp a, l
    jr z, .L_01_4916
    ld a, l
    swap a
    or a, l
    ld [de], a
.L_01_4916:
    pop hl
    ld a, l
    add a, $10
    ld l, a
    jp nc, .L_01_4842
    jr .L_01_4936
.L_01_4920:
    ld a, [hl]
    or a, a
    jr z, .L_01_4916
    push hl
    ld l, a
    ld h, $c0
    xor a, a
    ld d, $08
.L_01_492b:
    ld [hl+], a
    dec d
    jr nz, .L_01_492b
    pop hl
    ld [hl], a
    jr .L_01_4916
.L_01_4933:
    pop af
    jr .L_01_4916
.L_01_4936:
    ld a, [wTwoPlayer]
    or a, a
    jr z, .L_01_4955
    ld hl, $c002
    ld a, [hl]
    cp a, $68
    jr c, .L_01_4948
    cp a, $e4
    jr c, .L_01_4955
.L_01_4948:
    ld [hl], $68
    inc l
    res 5, [hl]
    inc l
    inc l
    inc l
    ld [hl], $6a
    inc l
    res 5, [hl]
.L_01_4955:
    ret
L_01_4956::
    ldh a, [rSCX]
    add a, $40
    swap a
    and a, $0f
    push af
    cp a, $05
    jr nc, .L_01_4971
    ld a, [$c506]
    cp a, $01
    jr z, .L_01_499c
    ld a, $01
    ld [$c506], a
    jr .L_01_497d
.L_01_4971:
    ld a, [$c506]
    or a, a
    jr z, .L_01_499c
    xor a, a
    ld [$c506], a
    ld a, $02
.L_01_497d:
    ld l, a
    ld de, $9820
    ld c, $20
    ld a, [$c513]
    cp a, $01
    jr nz, .L_01_498d
    inc d
    ld c, $18
.L_01_498d:
    ld a, [$c516]
    cp a, $01
    jr nz, .L_01_4998
    ld a, c
    sub a, $08
    ld c, a
.L_01_4998:
    ld a, l
    call L_01_4a61
.L_01_499c:
    pop af
    cp a, $09
    jr c, .L_01_49af
    ld a, [$c50c]
    cp a, $01
    jr z, .L_01_49da
    ld a, $01
    ld [$c50c], a
    jr .L_01_49bb
.L_01_49af:
    ld a, [$c50c]
    or a, a
    jr z, .L_01_49da
    xor a, a
    ld [$c50c], a
    ld a, $02
.L_01_49bb:
    ld l, a
    ld de, $9808
    ld c, $20
    ld a, [$c513]
    cp a, $01
    jr nz, .L_01_49cb
    inc d
    ld c, $18
.L_01_49cb:
    ld a, [$c516]
    cp a, $01
    jr nz, .L_01_49d6
    ld a, c
    sub a, $08
    ld c, a
.L_01_49d6:
    ld a, l
    call L_01_4a61
.L_01_49da:
    ldh a, [rSCY]
    add a, $40
    swap a
    and a, $0f
    push af
    cp a, $09
    jr c, .L_01_49f7
    ld a, [$c513]
    cp a, $01
    jr z, .L_01_4a21
    ld a, $01
    ld [$c513], a
    ld a, $03
    jr .L_01_4a03
.L_01_49f7:
    ld a, [$c513]
    or a, a
    jr z, .L_01_4a21
    xor a, a
    ld [$c513], a
    ld a, $04
.L_01_4a03:
    ld c, a
    ld de, $9820
    ld b, $10
    ld a, [$c50c]
    or a, a
    jr z, .L_01_4a11
    ld b, $0c
.L_01_4a11:
    ld a, [$c506]
    or a, a
    jr z, .L_01_4a1d
    ld a, b
    sub a, $04
    ld b, a
    ld e, $18
.L_01_4a1d:
    ld a, c
    call L_01_4a61
.L_01_4a21:
    pop af
    cp a, $06
    jr nc, .L_01_4a36
    ld a, [$c516]
    cp a, $01
    jr z, .L_01_4a60
    ld a, $01
    ld [$c516], a
    ld a, $03
    jr .L_01_4a42
.L_01_4a36:
    ld a, [$c516]
    or a, a
    jr z, .L_01_4a60
    xor a, a
    ld [$c516], a
    ld a, $04
.L_01_4a42:
    ld c, a
    ld de, $9b20
    ld b, $10
    ld a, [$c50c]
    or a, a
    jr z, .L_01_4a50
    ld b, $0c
.L_01_4a50:
    ld a, [$c506]
    or a, a
    jr z, .L_01_4a5c
    ld a, b
    sub a, $04
    ld b, a
    ld e, $18
.L_01_4a5c:
    ld a, c
    jp L_01_4a61
.L_01_4a60:
    ret
L_01_4a61::
    ld hl, $d800
    cp a, $01
    jp z, .L_01_4b18
    cp a, $02
    jp z, .L_01_4adb
    cp a, $03
    jr z, .L_01_4ab6
    ld a, b
    ldh [$ff90], a
    ld a, d
    add a, $29
    ld b, a
    ld c, e
    dec c
    dec c
    ld a, $08
.L_01_4a7e:
    ldh [hBitBuffer], a
    ld a, $31
    ld [hl+], a
    ld a, e
    ld [hl+], a
    add a, $20
    ld e, a
    ld a, d
    ld [hl+], a
    adc a, $00
    ld d, a
    push de
    ldh a, [$ff90]
    ld e, a
    ld d, a
.L_01_4a92:
    ld a, $01
    ld [hl+], a
    ld a, [bc]
    ld [hl+], a
    inc c
    ld a, [bc]
    ld [hl+], a
    ld a, $c5
    ld [hl+], a
    dec c
    dec c
    dec c
    dec e
    jr nz, .L_01_4a92
    ld a, c
    add a, d
    add a, d
    add a, $20
    ld c, a
    ld a, b
    adc a, $00
    ld b, a
    pop de
    ldh a, [hBitBuffer]
    dec a
    jr nz, .L_01_4a7e
    jp .L_01_4b3c
.L_01_4ab6:
    ld a, $08
    ld c, $c5
.L_01_4aba:
    ldh [hBitBuffer], a
    ld a, $31
    ld [hl+], a
    ld a, e
    ld [hl+], a
    add a, $20
    ld e, a
    ld a, d
    ld [hl+], a
    adc a, $00
    ld d, a
    ld a, c
    push bc
.L_01_4acb:
    ld [hl+], a
    dec b
    jr nz, .L_01_4acb
    pop bc
    xor a, $10
    ld c, a
    ldh a, [hBitBuffer]
    dec a
    jr nz, .L_01_4aba
    jp .L_01_4b32
.L_01_4adb:
    ld a, d
    add a, $29
    ld b, a
    ld a, c
    ld c, e
    dec bc
    dec c
.L_01_4ae3:
    ldh [hBitBuffer], a
    ld a, $31
    ld [hl+], a
    ld a, e
    ld [hl+], a
    add a, $20
    ld e, a
    ld a, d
    ld [hl+], a
    adc a, $00
    ld d, a
    push de
    ld e, $04
.L_01_4af5:
    ld a, $01
    ld [hl+], a
    ld a, [bc]
    ld [hl+], a
    inc c
    ld a, [bc]
    ld [hl+], a
    ld a, $c5
    ld [hl+], a
    dec c
    dec c
    dec c
    dec e
    jr nz, .L_01_4af5
    pop de
    inc c
    inc c
    ld a, c
    add a, $26
    ld c, a
    ld a, b
    adc a, $00
    ld b, a
    ldh a, [hBitBuffer]
    dec a
    jr nz, .L_01_4ae3
    jr .L_01_4b3c
.L_01_4b18:
    ld b, $c5
.L_01_4b1a:
    ld a, $31
    ld [hl+], a
    ld a, e
    ld [hl+], a
    add a, $20
    ld e, a
    ld a, d
    ld [hl+], a
    adc a, $00
    ld d, a
    ld a, b
    ld [hl+], a
    ld [hl+], a
    ld [hl+], a
    ld [hl+], a
    xor a, $10
    ld b, a
    dec c
    jr nz, .L_01_4b1a
.L_01_4b32:
    ld a, [$c53b]
    ld c, a
    inc a
    ld e, a
    inc a
    ld b, a
    inc a
    ld d, a
.L_01_4b3c:
    ld a, $c3
    ld [hl+], a
    ld a, $8f
    ld [hl+], a
    ld a, $4b
    ld [hl], a
    ld [$c54e], sp
    ldh a, [rLCDC]
    or a, a
    jr z, .L_01_4b8c
.L_01_4b4d:
    ldh a, [rSTAT]
    and a, $03
    cp a, $01
    jr z, .L_01_4b4d
    ld a, [$c510]
    cp a, $81
    jr z, .L_01_4b82
    ld a, $01
    ld [wDmaInhibit], a
.L_01_4b61:
    ldh a, [rLY]
    cp a, $70
    jr c, .L_01_4b61
    ld a, $cf
    ld [wJoyTx], a
.L_01_4b6c:
    ldh a, [rSTAT]
    and a, $03
    cp a, $01
    jr nz, .L_01_4b6c
    di
    ld a, [wJoyTx]
    or a, a
    jr z, .L_01_4b8b
    xor a, a
    ld [wJoyTx], a
    ei
    jr .L_01_4b4d
.L_01_4b82:
    di
    ldh a, [rSTAT]
    and a, $03
    cp a, $01
    jr nz, .L_01_4b82
.L_01_4b8b:
    di
.L_01_4b8c:
    jp $d800
L_01_4b8f::
    ld a, [$c54e]
    ld l, a
    ld a, [$c54f]
    ld h, a
    ld sp, hl
    ldh a, [rLCDC]
    or a, a
    jr z, .L_01_4baa
    ei
    ld a, [$c510]
    cp a, $81
    jr z, .L_01_4baa
    ld a, $02
    ld [wDmaInhibit], a
.L_01_4baa:
    ret
L_01_4bab::
    ld hl, $d300
.L_01_4bae:
    ld a, [hl]
    or a, a
    jr nz, .L_01_4bb9
.L_01_4bb2:
    ld a, l
    add a, $08
    ld l, a
    jr nz, .L_01_4bae
    ret
.L_01_4bb9:
    bit 0, a
    jr z, .L_01_4bbe
    xor a, a
.L_01_4bbe:
    ld e, a
    ld d, $c0
    push hl
    ld a, l
    add a, $05
    ld l, a
    ld a, [wTwoPlayer]
    or a, a
    jr z, .L_01_4bd3
    bit 6, [hl]
    jr z, .L_01_4bd3
    pop hl
    jr .L_01_4bb2
.L_01_4bd3:
    ld a, [hl-]
    ld b, a
    ldh [hBitBuffer], a
    bit 4, b
    jr nz, .L_01_4be0
    bit 1, b
    jp nz, .L_01_4cd3
.L_01_4be0:
    ld c, $01
    bit 5, b
    jr z, .L_01_4be7
    inc c
.L_01_4be7:
    push hl
    call L_01_4df4
    dec l
    inc e
    call L_01_4df4
    inc l
    dec e
    pop hl
    dec c
    jr nz, .L_01_4be7
    inc l
    inc l
    ld a, [hl]
    cp a, $ff
    jr z, .L_01_4c15
    ld c, a
    and a, $f0
    ld b, a
    ldh a, [hBitBuffer]
    bit 5, a
    jr nz, .L_01_4c0d
    ld a, [$c503]
    rra
    jr c, .L_01_4c15
.L_01_4c0d:
    ld a, c
    and a, $0f
    dec a
    jr z, .L_01_4c19
    or a, b
    ld [hl], a
.L_01_4c15:
    pop hl
    jp .L_01_4cca
.L_01_4c19:
    ld a, b
    sub a, $10
    jp z, .L_01_4cd3
    or a, $08
    ld [hl-], a
    dec l
    ld a, [hl-]
    or a, [hl]
    jr nz, .L_01_4c59
    push hl
    dec l
    dec l
    dec l
    ld a, [hl]
    bit 0, a
    jr nz, .L_01_4c58
    and a, $fe
    add a, $03
    ld l, a
    ld h, $c0
    ld a, [hl]
    and a, $ef
    ld [hl+], a
    inc l
    inc l
    inc l
    ld a, [hl]
    and a, $ef
    ld [hl], a
    ld a, [$c510]
    cp a, $80
    jr nz, .L_01_4c58
    pop hl
    push hl
    ld a, l
    rrca
    rrca
    rrca
    and a, $1f
    or a, $a0
    ld l, a
    ld h, $c7
    xor a, a
    ld [hl], a
.L_01_4c58:
    pop hl
.L_01_4c59:
    ld a, [$c510]
    cp a, $80
    jr z, .L_01_4c15
    dec l
    ld a, [hl-]
    ld c, a
    ld a, [hl+]
    ld b, a
    or a, c
    cp a, $10
    jr nc, .L_01_4cd3
    inc l
    inc l
    inc l
    res 1, [hl]
    dec l
    ld e, c
    ld a, [hl-]
    or a, a
    jr z, .L_01_4c83
    ld d, $ff
    rla
    jr c, .L_01_4c7c
    ld d, $01
.L_01_4c7c:
    ld a, c
    add a, d
    cp a, $10
    jr nc, .L_01_4cd3
    ld e, a
.L_01_4c83:
    ld d, b
    ld a, [hl]
    or a, a
    jr z, .L_01_4c96
    ld d, $ff
    rla
    jr c, .L_01_4c8f
    ld d, $01
.L_01_4c8f:
    ld a, b
    add a, d
    cp a, $10
    jr nc, .L_01_4cd3
    ld d, a
.L_01_4c96:
    ld a, e
    swap a
    or a, d
    ld c, a
    ld b, $c6
    ld a, [bc]
    pop hl
    and a, $bf
    cp a, $1d
    jr z, .L_01_4cbb
    cp a, $38
    jr nz, .L_01_4cc0
    push hl
    ld a, l
    rrca
    rrca
    rrca
    and a, $1f
    or a, $a0
    ld l, a
    ld h, $c7
    ld a, [hl]
    pop hl
    cp a, $07
    jr nz, .L_01_4cc0
.L_01_4cbb:
    call L_00_1786
    jr .L_01_4cd4
.L_01_4cc0:
    call L_01_516a
    jr z, .L_01_4cca
    call L_00_04ef
    jr z, .L_01_4cd4
.L_01_4cca:
    ldh a, [hBitBuffer]
    rla
    jp c, .L_01_4d98
    jp .L_01_4bb2
.L_01_4cd3:
    pop hl
.L_01_4cd4:
    ldh a, [hBitBuffer]
    bit 6, a
    jr z, .L_01_4cfa
    bit 4, a
    jr nz, .L_01_4cfa
    push hl
    inc l
    inc l
    inc l
    call L_01_4e25
    inc l
    call L_01_4e25
    inc l
    set 4, [hl]
    bit 1, [hl]
    jr z, .L_01_4cf2
    set 0, [hl]
.L_01_4cf2:
    inc l
    ld a, $f9
    ld [hl], a
    pop hl
    jp .L_01_4bae
.L_01_4cfa:
    ld d, $c0
    ld a, [hl]
    bit 0, a
    jr z, .L_01_4d07
    and a, $fe
    ld e, $00
    jr .L_01_4d0b
.L_01_4d07:
    ld e, a
    inc e
    inc e
    ld a, [de]
.L_01_4d0b:
    cp a, $30
    jr nz, .L_01_4d4a
    ld a, e
    or a, a
    jr nz, .L_01_4d18
    ld a, $35
    ld [hl], a
    jr .L_01_4d22
.L_01_4d18:
    ld a, $34
    ld [de], a
    inc e
    inc e
    inc e
    inc e
    ld a, $36
    ld [de], a
.L_01_4d22:
    push hl
    ld a, l
    add a, $06
    ld l, a
    ld a, $27
    ld [hl], a
    pop hl
    ld a, $02
    call PlayMusicPreserveAf
    ld a, [wTwoPlayer]
    or a, a
    jr z, .L_01_4d47
    ld a, [$c510]
    cp a, $80
    jr z, .L_01_4d47
    ld a, $af
    call QueueEventByte
    ld a, $02
    call QueueEventByte
.L_01_4d47:
    jp .L_01_4bae
.L_01_4d4a:
    ld a, [wTwoPlayer]
    or a, a
    jr z, .L_01_4d60
    ld a, [$c510]
    cp a, $80
    jr z, .L_01_4d60
    ld a, $f1
    call QueueEventByte
    ld a, l
    call QueueEventByte
.L_01_4d60:
    xor a, a
    ld [hl], a
    ld a, e
    or a, a
    jr z, .L_01_4d70
    dec e
    dec e
    xor a, a
    ld b, $08
.L_01_4d6b:
    ld [de], a
    inc e
    dec b
    jr nz, .L_01_4d6b
.L_01_4d70:
    ldh a, [hBitBuffer]
    bit 3, a
    jr z, .L_01_4d95
    and a, $04
    ld b, a
    push hl
    ld a, l
    add a, $07
    ld l, a
    ld a, [hl]
    pop hl
    push hl
    and a, $f0
    or a, b
    ld [$c530], a
    inc l
    ld a, [hl+]
    ld c, a
    ld a, [hl]
    swap a
    or a, c
    ld c, a
    ld a, $f0
    call L_00_0809
    pop hl
.L_01_4d95:
    jp .L_01_4bb2
.L_01_4d98:
    ld a, [$c503]
    rra
    jr nc, .L_01_4d95
    ld a, [hl]
    bit 0, a
    jr nz, .L_01_4d95
    push hl
    add a, $03
    ld l, a
    ld h, $c0
    ld a, [hl-]
    ld b, a
    ld a, [hl+]
    inc l
    inc l
    inc l
    add a, $04
    ld d, a
    ld a, [hl-]
    dec l
    dec l
    add a, $04
    ld e, a
    cp a, $4a
    jr z, .L_01_4dc4
    cp a, $5a
    jr z, .L_01_4dc4
    cp a, $6a
    jr nz, .L_01_4dce
.L_01_4dc4:
    sub a, $12
    ld e, a
    add a, $02
    ld d, a
    ld b, $60
    jr .L_01_4de3
.L_01_4dce:
    ld a, d
    cp a, $4a
    jr z, .L_01_4ddb
    cp a, $5a
    jr z, .L_01_4ddb
    cp a, $6a
    jr nz, .L_01_4de3
.L_01_4ddb:
    sub a, $12
    ld d, a
    add a, $02
    ld e, a
    ld b, $00
.L_01_4de3:
    ld a, b
    ld [hl+], a
    inc l
    inc l
    inc l
    ld [hl-], a
    ld a, e
    ld [hl-], a
    dec l
    dec l
    dec l
    ld a, d
    ld [hl], a
    pop hl
    jp .L_01_4bb2
L_01_4df4::
    ld a, [hl]
    or a, a
    ret z
    bit 7, a
    jr nz, .L_01_4e00
    dec a
    ld b, $01
    jr .L_01_4e03
.L_01_4e00:
    inc a
    ld b, $ff
.L_01_4e03:
    or a, a
    jr nz, .L_01_4e11
    dec l
    dec l
    ld a, b
    add a, [hl]
    ld [hl+], a
    inc l
    ld a, b
    swap a
    and a, $f0
.L_01_4e11:
    ld [hl], a
    ld a, e
    and a, $fe
    ret z
    ld a, [de]
    add a, b
    ld [de], a
    inc e
    inc e
    inc e
    inc e
    ld a, [de]
    add a, b
    ld [de], a
    dec e
    dec e
    dec e
    dec e
    ret
L_01_4e25::
    ld a, [hl]
    or a, a
    ret z
    bit 7, a
    jr z, .L_01_4e39
    cpl
    inc a
    ld b, a
    ld a, $10
    sub a, b
    dec l
    dec l
    dec [hl]
    inc l
    inc l
.L_01_4e37:
    ld [hl], a
    ret
.L_01_4e39:
    ld b, a
    ld a, $10
    sub a, b
    cpl
    inc a
    dec l
    dec l
    inc [hl]
    inc l
    inc l
    jr .L_01_4e37
L_01_4e46::
    ld a, [hl]
    or a, a
    ret z
    ld d, a
    ld c, $08
    xor a, a
.L_01_4e4d:
    ld [hl+], a
    dec c
    jr nz, .L_01_4e4d
    bit 0, d
    ret nz
    ld l, d
    ld h, $c0
    ld c, $08
.L_01_4e59:
    ld [hl+], a
    dec c
    jr nz, .L_01_4e59
    ret
DrawAreaMap::  ; draw wAreaMap into the BG map shadow $c100 and load the slot graphics into VRAM $9000
    ld a, $ff
    ld [$c53a], a
    ld [$c54a], a
    ld [$c54c], a
    ld [$c7d8], a
    ld [$c7d9], a
    ld [$c7da], a
    ld [$c7db], a
    ld [$c55b], a
    inc a
    ld [$c7d3], a
    ld hl, $c100
    ld e, $00
.L_01_4e81:
    ld d, $c6
    ld a, [de]
    bit 7, a
    jr z, .L_01_4e8e
    and a, $0f
    or a, $10
    jr .L_01_4eb0
.L_01_4e8e:
    ld b, a
    ld c, $a0
    ld d, $10
.L_01_4e93:
    ldh a, [c]
    cp a, b
    jr z, .L_01_4ead
    inc c
    dec d
    jr nz, .L_01_4e93
    ld a, b
    and a, $3f
    ld b, a
    ld c, $a0
    ld d, $10
.L_01_4ea3:
    ldh a, [c]
    and a, $3f
    cp a, b
    jr z, .L_01_4ead
    inc c
    dec d
    jr nz, .L_01_4ea3
.L_01_4ead:
    ld a, c
    and a, $0f
.L_01_4eb0:
    rlca
    rlca
    push hl
    call PutMetatile
    pop hl
    inc l
    inc l
    ld a, e
    and a, $0f
    cp a, $0f
    jr nz, .L_01_4ec4
    ld bc, $0020
    add hl, bc
.L_01_4ec4:
    inc e
    jr nz, .L_01_4e81
    ld bc, $10a0
    ld hl, $9000
.L_01_4ecd:
    ldh a, [c]
    cp a, $ff
    jp z, .L_01_4f72
    and a, $3f
    ld d, a
    ld a, c
    and a, $0f
    ld e, a
    ld a, d
    cp a, $0b
    jr nz, .L_01_4ee4
    ld a, e
    ld [$c53a], a
    xor a, a
.L_01_4ee4:
    cp a, $0d
    jr nz, .L_01_4eec
    ld a, e
    call L_01_4fc9
.L_01_4eec:
    cp a, $24
    jr nz, .L_01_4ef4
    ld a, e
    ld [$c54c], a
.L_01_4ef4:
    cp a, $36
    jr nz, .L_01_4efc
    ld a, e
    ld [$c55b], a
.L_01_4efc:
    cp a, $25
    jr nz, .L_01_4f04
    ld a, e
    ld [$c7d8], a
.L_01_4f04:
    cp a, $26
    jr nz, .L_01_4f0c
    ld a, e
    ld [$c7d9], a
.L_01_4f0c:
    cp a, $27
    jr nz, .L_01_4f14
    ld a, e
    ld [$c7da], a
.L_01_4f14:
    cp a, $28
    jr nz, .L_01_4f1c
    ld a, e
    ld [$c7db], a
.L_01_4f1c:
    push hl
    ld hl, MetatileGfx
    push hl
    ld hl, SurfaceAreas
    ld a, [wTwoPlayer]
    or a, a
    jr z, .L_01_4f2f
    ld hl, SurfaceAreasTwoPlayer
    jr .L_01_4f38
.L_01_4f2f:
    ld a, [wAreaSet]
    or a, a
    jr z, .L_01_4f38
    ld hl, SurfaceAreasSet1
.L_01_4f38:
    ld a, [wAreaId]
    ld e, a
.L_01_4f3c:
    ld a, [hl+]
    cp a, $ff
    jr z, .L_01_4f5b
    cp a, e
    jr nz, .L_01_4f3c
    inc a
    ld [$c7d3], a
    ld hl, SurfaceGfxRemap
    ld e, $ff
.L_01_4f4d:
    inc e
    ld a, [hl+]
    or a, a
    jr z, .L_01_4f5b
    cp a, d
    jr nz, .L_01_4f4d
    ld d, e
    pop hl
    ld hl, SurfaceMetatileGfx
    push hl
.L_01_4f5b:
    ld a, d
    rrca
    rrca
    ld d, a
    and a, $c0
    ld e, a
    ld a, d
    and a, $3f
    ld d, a
    pop hl
    add hl, de
    ld d, h
    ld e, l
    pop hl
    push bc
    call WaitVBlankCopy64
    pop bc
    jr .L_01_4f7a
.L_01_4f72:
    ld a, l
    add a, $40
    ld l, a
    ld a, $00
    adc a, h
    ld h, a
.L_01_4f7a:
    inc c
    dec b
    jp nz, .L_01_4ecd
    ld a, [$c7d3]
    or a, a
    ret z
    ld hl, wAreaMap
    ld a, [$c53a]
    rlca
    rlca
    ld c, a
.L_01_4f8d:
    push hl
    ld a, [hl]
    cp a, $19
    jr nz, .L_01_4f9a
    call CellToBgAddress
    ld a, c
    ld [hl], a
    jr .L_01_4fc4
.L_01_4f9a:
    cp a, $1b
    jr nz, .L_01_4fa8
    call CellToBgAddress
    set 5, l
    ld a, c
    inc a
    ld [hl], a
    jr .L_01_4fc4
.L_01_4fa8:
    cp a, $1a
    jr nz, .L_01_4fb6
    call CellToBgAddress
    ld a, c
    xor a, $02
    inc l
    ld [hl], a
    jr .L_01_4fc4
.L_01_4fb6:
    cp a, $1c
    jr nz, .L_01_4fc4
    call CellToBgAddress
    ld a, c
    xor a, $02
    inc l
    set 5, l
    ld [hl], a
.L_01_4fc4:
    pop hl
    inc l
    jr nz, .L_01_4f8d
    ret
L_01_4fc9::
    push hl
    push de
    push af
    push bc
    rlca
    rlca
    ld d, a
    ld a, [$c54a]
    cp a, $ff
    jr z, .L_01_4ff2
    ld hl, $c100
    rlca
    rlca
    ld e, a
    ld c, $04
.L_01_4fdf:
    ld a, [hl]
    ld b, a
    and a, $fc
    cp a, e
    jr nz, .L_01_4feb
    ld a, b
    and a, $03
    or a, d
    ld [hl], a
.L_01_4feb:
    inc l
    jr nz, .L_01_4fdf
    inc h
    dec c
    jr nz, .L_01_4fdf
.L_01_4ff2:
    pop bc
    pop af
    ld [$c54a], a
    pop de
    pop hl
    ret
L_01_4ffa::
    push bc
    ld c, $10
.L_01_4ffd:
    call Delay256
    dec c
    jr nz, .L_01_4ffd
    pop bc
    ret
L_01_5005::
    push hl
    ld a, l
    and a, $f0
    or a, $03
    ld l, a
    ld a, [hl-]
    or a, a
    jr z, .L_01_5068
    ld e, a
    ld c, $00
    inc l
    inc l
    ld a, [hl+]
    or a, a
    jr z, .L_01_5024
    ld d, a
    ld b, $d8
    bit 7, d
    jr z, .L_01_502d
    ld c, $20
    jr .L_01_502d
.L_01_5024:
    ld b, $c0
    ld a, [hl]
    bit 7, a
    jr z, .L_01_502d
    ld b, $c8
.L_01_502d:
    ld h, $c0
    ld l, e
    ld d, b
    inc b
    inc b
    ld e, b
    bit 5, c
    jr z, .L_01_503b
    ld a, d
    ld d, e
    ld e, a
.L_01_503b:
    inc l
    inc l
    ld a, d
    cp a, [hl]
    jr z, .L_01_504f
    xor a, $04
    cp a, [hl]
    jr nz, .L_01_504f
    ld d, a
    push hl
    inc l
    inc l
    inc l
    inc l
    ld a, [hl]
    ld e, a
    pop hl
.L_01_504f:
    ld a, [$c503]
    and a, $07
    jr nz, .L_01_505e
    ld a, d
    xor a, $04
    ld d, a
    ld a, e
    xor a, $04
    ld e, a
.L_01_505e:
    ld a, d
    ld [hl+], a
    ld a, c
    ld [hl+], a
    inc l
    inc l
    ld a, e
    ld [hl+], a
    ld a, c
    ld [hl], a
.L_01_5068:
    pop hl
    ret
L_01_506a::
    ld hl, $d003
    ld d, $c0
.L_01_506f:
    ld a, [hl]
    cp a, $ff
    jr z, .L_01_507a
    or a, a
    jr z, .L_01_507a
    call L_00_065f
.L_01_507a:
    ld a, l
    add a, $10
    ld l, a
    jr nc, .L_01_506f
    ld hl, $d300
.L_01_5083:
    ld a, [hl]
    or a, a
    jr z, .L_01_50b1
    bit 0, a
    jr nz, .L_01_50b1
    and a, $fe
    add a, $03
    ld e, a
    ld a, [de]
    ld b, a
    dec e
    ld a, [de]
    cp a, $10
    jr nz, .L_01_50a0
    bit 6, b
    jr z, .L_01_50a0
    ld a, $12
    jr .L_01_50aa
.L_01_50a0:
    cp a, $16
    jr z, .L_01_50aa
    bit 5, b
    jr z, .L_01_50aa
    sub a, $02
.L_01_50aa:
    inc a
    ld [hl], a
    dec e
    dec e
    call Clear8Bytes
.L_01_50b1:
    ld a, l
    add a, $08
    ld l, a
    jr nc, .L_01_5083
    ld a, [$c510]
    cp a, $80
    ret z
    call WaitLY145
    jp $ff80
L_01_50c3::
    call RestoreHpMp
L_01_50c6::
    ld a, $7c
    ld [$c002], a
    ld a, $7e
    ld [$c006], a
    xor a, a
    ld [$c003], a
    ld [$c007], a
    ld hl, wPlayerRecord
    ld c, $20
.L_01_50dc:
    ld a, [hl]
    call L_01_513b
    jr nz, .L_01_50e5
    ld a, $ff
    ld [hl], a
.L_01_50e5:
    inc l
    dec c
    jr nz, .L_01_50dc
    ld a, [$d126]
    call L_01_513b
    jr nz, .L_01_50f6
    ld a, $ff
    ld [$d126], a
.L_01_50f6:
    ld a, [$d125]
    call L_01_513b
    jr nz, .L_01_5103
    ld a, $ff
    ld [$d125], a
.L_01_5103:
    ld a, [$d133]
    or a, a
    jr nz, .L_01_511b
    ld b, $34
    call L_01_5124
    jr z, .L_01_511b
    ld b, $ff
    call L_01_5124
    jr nz, .L_01_511b
    dec l
    ld a, $34
    ld [hl], a
.L_01_511b:
    call L_00_138b
    call L_00_13e8
    jp L_00_04c1
L_01_5124::
    ld hl, $d125
    ld a, [hl+]
    cp a, b
    ret z
    ld a, [hl+]
    cp a, b
    ret z
    ld hl, wPlayerRecord
    ld c, $20
.L_01_5132:
    ld a, [hl+]
    cp a, b
    ret z
    dec c
    jr nz, .L_01_5132
    or a, $ff
    ret
L_01_513b::
    cp a, $1d
    ret z
    cp a, $1e
    ret z
    cp a, $1f
    ret z
    cp a, $33
    ret z
    cp a, $2e
    ret
L_01_514a::
    ld a, [$d003]
    or a, a
    jr z, .L_01_515e
    cp a, $ff
    jr z, .L_01_515e
    ld l, a
    xor a, a
    ld h, $c0
    ld c, $08
.L_01_515a:
    ld [hl+], a
    dec c
    jr nz, .L_01_515a
.L_01_515e:
    ld c, $10
    ld hl, $d000
    ld a, $ff
.L_01_5165:
    ld [hl+], a
    dec c
    jr nz, .L_01_5165
    ret
L_01_516a::
    and a, $bf
    cp a, $3d
    ret z
    cp a, $0b
    ret z
    cp a, $0c
    ret z
    cp a, $30
    ret z
    cp a, $13
    ret z
    cp a, $1a
    ret z
    cp a, $20
    ret z
    cp a, $21
    ret z
    cp a, $1d
    ret
L_01_5187::
    ld de, $c7c0
    ld hl, $c601
.L_01_518d:
    ld a, [hl]
    and a, $bf
    cp a, $3c
    jr nz, .L_01_5197
    ld a, l
    ld [de], a
    inc e
.L_01_5197:
    inc l
    jr nz, .L_01_518d
    xor a, a
    ld [de], a
    ret
L_01_519d::
    xor a, a
    ld b, a
    ld [wAreaSet], a
    ld a, $02
    ld [$d130], a
    ld a, $86
    ld [$d131], a
    ld a, $33
    ret
L_01_51af::
    ld b, $08
L_01_51b1::
    ld a, [wMp]
    or a, a
    ret z
    sub a, b
    jr nc, .L_01_51ba
    xor a, a
.L_01_51ba:
    ld [wMp], a
    inc a
    ret
L_01_51bf::
    ld a, [wRecordsSwapped]
    or a, a
    jr z, .L_01_51d5
    ld a, [$c537]
    and a, $01
    ret nz
    ld a, [$c529]
    cp a, c
    ret z
    ld a, [$c52a]
    cp a, c
    ret
.L_01_51d5:
    ld a, [wTwoPlayer]
    or a, a
    jr z, .L_01_520d
    ld a, [$c537]
    and a, $02
    ret nz
    ld a, [$d000]
    ld b, a
    ld a, [$d001]
    swap a
    or a, b
    cp a, c
    ret z
    ld b, a
    ld a, [$d004]
    or a, a
    jr z, .L_01_51fa
    inc b
    rlca
    jr nc, .L_01_51fa
    dec b
    dec b
.L_01_51fa:
    swap b
    ld a, [$d005]
    or a, a
    jr z, .L_01_5208
    inc b
    rlca
    jr nc, .L_01_5208
    dec b
    dec b
.L_01_5208:
    swap b
    ld a, b
    cp a, c
    ret z
.L_01_520d:
    or a, $ff
    ret
L_01_5210::
    push hl
    push bc
    push de
    ld bc, $1000
.L_01_5216:
    ld hl, $c100
    ld d, $04
.L_01_521b:
    ld a, [hl]
    srl a
    srl a
    cp a, c
    jr z, .L_01_5233
    inc l
    jr nz, .L_01_521b
    inc h
    dec d
    jr nz, .L_01_521b
.L_01_522a:
    ld a, c
    pop de
    pop bc
    pop hl
    or a, $a0
    ld c, a
    xor a, a
    ret
.L_01_5233:
    inc c
    dec b
    jr nz, .L_01_5216
    ld bc, $0fa0
    ld h, $ff
.L_01_523c:
    ldh a, [c]
    xor a, $40
    ld l, c
    ld d, b
    inc d
.L_01_5242:
    inc l
    dec d
    jr z, .L_01_524b
    cp a, [hl]
    jr nz, .L_01_5242
    jr .L_01_5255
.L_01_524b:
    inc c
    dec b
    jr nz, .L_01_523c
    pop de
    pop bc
    pop hl
    or a, $ff
    ret
.L_01_5255:
    ld a, l
    and a, $0f
    ld d, a
    ld a, c
    and a, $0f
    rlca
    rlca
    ld b, a
    ld c, d
    ld l, $00
.L_01_5262:
    push hl
    call CellToBgAddress
    ld a, [hl]
    srl a
    srl a
    cp a, d
    jr nz, .L_01_5285
    ld a, [hl]
    ld e, a
    ld a, b
    push hl
    call PutMetatile
    pop hl
    ld a, h
    sub a, $29
    ld h, a
    call WaitLY145
    ld a, [hl]
    cp a, e
    jr nz, .L_01_5285
    ld a, b
    call PutMetatile
.L_01_5285:
    pop hl
    inc l
    jr nz, .L_01_5262
    jr .L_01_522a
L_01_528b::
    call ClearSprites
    ld a, $f0
    ld [$c000], a
    ld [$c004], a
    ld de, SurfaceMetatileGfx + $0240
    ld hl, $8bc0
    call WaitVBlankCopy64
    ld a, $50
    ld [$c008], a
    ld [$c00c], a
    ld [$c00d], a
    ld a, $48
    ld [$c009], a
    xor a, a
    ld [$c00b], a
    ld [$c00f], a
    ld a, $bc
    ld [$c00a], a
    ld a, $be
    ld [$c00e], a
    call WaitLY145
    call $ff80
    ldh a, [hPlayerCell]
    ld l, a
    ld h, $0a
    call L_00_046f
    ldh a, [hPlayerCell]
    ld b, a
    ld hl, rP1
    and a, $0f
    jr z, .L_01_5302
    ld h, $01
    cp a, $0f
    jr nz, .L_01_52f8
    ld a, $20
    ld [$c00b], a
    ld [$c00f], a
    ld a, $48
    ld [$c00d], a
    ld a, $50
    ld [$c009], a
    call WaitLY145
    call $ff80
    jr .L_01_5302
.L_01_52f8:
    ld hl, $00ff
    ld a, b
    and a, $f0
    jr z, .L_01_5302
    ld l, $01
.L_01_5302:
    xor a, a
.L_01_5303:
    ldh [hBitBuffer], a
    and a, $0f
    jr z, .L_01_5318
    cp a, $08
    jr nz, .L_01_5352
    push bc
    push de
    push hl
    call L_00_167c
    pop hl
    pop de
    pop bc
    jr .L_01_536a
.L_01_5318:
    push hl
    ld d, h
    ld e, l
    sla h
    sla h
    sla l
    sla l
    ldh a, [rSCX]
    add a, $40
    and a, $f0
    swap a
    add a, h
    add a, d
    and a, $0f
    ld b, a
    ldh a, [rSCY]
    add a, $40
    and a, $f0
    swap a
    add a, l
    add a, e
    and a, $0f
    swap a
    or a, b
    ld l, a
    ld bc, $4010
    ld a, h
    or a, a
    jr nz, .L_01_534a
    ld bc, $0401
.L_01_534a:
    ld a, l
    sub a, b
    ld e, a
    ld b, $09
    ld d, $0b
    pop hl
.L_01_5352:
    ld a, b
    or a, a
    jr z, .L_01_5367
    push hl
    push bc
    push de
    ld h, d
    ld l, e
    call L_00_046f
    pop de
    pop bc
    pop hl
    ld a, e
    add a, c
    ld e, a
    dec b
    jr .L_01_536a
.L_01_5367:
    call WaitLY145
.L_01_536a:
    call L_00_0720
    ldh a, [rSCX]
    add a, h
    ldh [rSCX], a
    ldh a, [rSCY]
    add a, l
    ldh [rSCY], a
    ldh a, [hBitBuffer]
    inc a
    jr nz, .L_01_5303
    push hl
    call L_00_1adf
    call L_00_167c
    call L_00_0696
    call UpdatePlayerCell
    pop hl
    xor a, a
    ldh [$ff90], a
.L_01_538d:
    ldh [hBitBuffer], a
    and a, $0f
    jr z, .L_01_53a2
    cp a, $08
    jr nz, .L_01_53e2
    push bc
    push de
    push hl
    call L_00_167c
    pop hl
    pop de
    pop bc
    jr .L_01_53e2
.L_01_53a2:
    push hl
    ld d, h
    ld e, l
    sla h
    sla h
    sla l
    sla l
    ldh a, [rSCX]
    add a, $40
    and a, $f0
    swap a
    sub a, h
    sub a, d
    and a, $0f
    ld b, a
    ldh a, [rSCY]
    add a, $40
    and a, $f0
    swap a
    sub a, l
    sub a, e
    and a, $0f
    swap a
    or a, b
    ld e, a
    ld c, $10
    ld a, h
    or a, a
    jr nz, .L_01_53dd
    rlca
    ld a, e
    jr nc, .L_01_53d6
    sub a, $10
.L_01_53d6:
    and a, $f0
    ld e, a
    ld c, $01
    jr .L_01_53e1
.L_01_53dd:
    ld a, e
    and a, $0f
    ld e, a
.L_01_53e1:
    pop hl
.L_01_53e2:
    ldh a, [$ff90]
    or a, a
    jr nz, .L_01_53ed
    ldh a, [hBitBuffer]
    cp a, $50
    jr c, .L_01_540e
.L_01_53ed:
    push hl
    push bc
    push de
    ld l, e
    ldh a, [hPlayerCell]
    cp a, e
    jr nz, .L_01_5403
    call CellToBgAddress
    ld a, h
    sub a, $29
    ld h, a
    xor a, a
    call PutMetatile
    jr .L_01_5406
.L_01_5403:
    call RedrawCell
.L_01_5406:
    pop de
    pop bc
    pop hl
    ld a, e
    add a, c
    ld e, a
    jr .L_01_5411
.L_01_540e:
    call WaitLY145
.L_01_5411:
    call L_00_0720
    ldh a, [$ff90]
    or a, a
    jr nz, .L_01_5423
    ldh a, [rSCX]
    add a, h
    ldh [rSCX], a
    ldh a, [rSCY]
    add a, l
    ldh [rSCY], a
.L_01_5423:
    ldh a, [hBitBuffer]
    inc a
    jr nz, .L_01_542c
    dec a
    ldh [$ff90], a
    xor a, a
.L_01_542c:
    cp a, $10
    jp nz, .L_01_538d
    ldh a, [$ff90]
    or a, a
    ld a, $10
    jp z, .L_01_538d
    ldh a, [hPlayerCell]
    ld l, a
    call RedrawCell
    ld de, $c008
    call Clear8Bytes
    ld a, $50
    ld [$c000], a
    ld [$c004], a
    ret
RedrawCell::  ; redraw one map cell: CellToBgAddress then the tile copy at 1:$546c (rov-dx single-cell redraw)
    call CellToBgAddress
    ld e, l
    ld a, h
    sub a, $29
    ld d, a
    call WaitLY145
    call L_01_546c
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
L_01_546c::
    ld a, [hl+]
    ld [de], a
    inc e
    ld a, [hl]
    ld [de], a
    ret
L_01_5472::
    call LcdOff
    ld hl, $9000
    ld de, $d800
    ld bc, $0400
    call CopyBytes
    ld de, MetatileGfx + $02c0
    ld hl, $9000
    call WaitVBlankCopy64
    ld de, SurfaceMetatileGfx
    ld c, $00
.L_01_548f:
    push bc
    call WaitVBlankCopy64
    pop bc
.L_01_5494:
    inc c
    ld a, c
    cp a, $02
    jr z, .L_01_54a2
    cp a, $03
    jr z, .L_01_54a2
    cp a, $09
    jr nz, .L_01_54ac
.L_01_54a2:
    ld a, e
    add a, $40
    ld e, a
    ld a, $00
    adc a, d
    ld d, a
    jr .L_01_5494
.L_01_54ac:
    cp a, $0f
    jr nz, .L_01_548f
    ld de, $dc00
    call WaitVBlankCopy64
    call L_00_077d
    ld hl, $9c04
    ld de, D_01_550f
    ld b, $09
.L_01_54c1:
    ld c, $04
    push hl
    xor a, a
    call L_01_5503
.L_01_54c8:
    ld a, [de]
    inc de
    push af
    swap a
    call L_01_5503
    pop af
    call L_01_5503
    dec c
    jr nz, .L_01_54c8
    xor a, a
    call L_01_5503
    pop hl
    ld a, l
    add a, $40
    ld l, a
    ld a, $00
    adc a, h
    ld h, a
    dec b
    jr nz, .L_01_54c1
    ld a, $8d
    ldh [rLCDC], a
    call L_00_01b5
    call L_00_137c
    call LcdOff
    ld de, $9000
    ld hl, $d800
    ld bc, $0400
    call CopyBytes
    jp L_00_0397
L_01_5503::
    push hl
    and a, $0f
    rlca
    rlca
    call PutMetatile
    pop hl
    inc hl
    inc hl
    ret
D_01_550f::
    INCBIN "assets/bank_01/550f.bin"
PlacedTileGfxA::  ; metatile graphic of each placed tile $48-$67
    INCBIN "assets/bank_01/5533_PlacedTileGfxA.bin"
PlacedTileGfxB::  ; metatile graphic of each placed tile $48-$67
    INCBIN "assets/bank_01/5553_PlacedTileGfxB.bin"
ShopPrices::  ; BCD price of each object $68-$74 (FORMATS.md 4)
    INCBIN "assets/bank_01/55a1_ShopPrices.bin"
CreatureTemplatesA::  ; 9-byte creature templates
    INCBIN "assets/bank_01/55af_CreatureTemplatesA.bin"
CreatureTemplatesB::  ; 9-byte creature templates
    INCBIN "assets/bank_01/580a_CreatureTemplatesB.bin"
PeopleGfx::  ; 16x16 sprite frames (64 bytes each) for sprite bytes with bit 6 set
    INCBIN "assets/bank_01/5a92_PeopleGfx.bin"
D_01_6812::
    INCBIN "assets/bank_01/6812.bin"
D_01_681f::
    INCBIN "assets/bank_01/681f.bin"
D_01_6826::
    INCBIN "assets/bank_01/6826.bin"
D_01_685f::
    INCBIN "assets/bank_01/685f.bin"
D_01_6878::
    INCBIN "assets/bank_01/6878.bin"
D_01_6880::
    INCBIN "assets/bank_01/6880.bin"
D_01_6888::
    INCBIN "assets/bank_01/6888.bin"
MetatileGfx::  ; 64 graphics of 4 tiles (2bpp; top-left bottom-left top-right bottom-right)
    INCBIN "assets/bank_01/689b_MetatileGfx.bin"
SurfaceMetatileGfx::  ; graphics used instead of MetatileGfx in the surface areas (index = position in SurfaceGfxRemap)
    INCBIN "assets/bank_01/789b_SurfaceMetatileGfx.bin"
D_01_7e1b::
    INCBIN "assets/bank_01/7e1b.bin"
D_01_7e22::
    INCBIN "assets/bank_01/7e22.bin"
SurfaceGfxRemap::  ; graphics drawn from SurfaceMetatileGfx in surface areas (0-terminated)
    INCBIN "assets/bank_01/7e74_SurfaceGfxRemap.bin"
SurfaceAreas::  ; areas that use SurfaceGfxRemap in set 0 ($ff-terminated)
    INCBIN "assets/bank_01/7e8b_SurfaceAreas.bin"
SurfaceAreasTwoPlayer::  ; same for the two-player set
    INCBIN "assets/bank_01/7e95_SurfaceAreasTwoPlayer.bin"
SurfaceAreasSet1::  ; same for set 1
    INCBIN "assets/bank_01/7e98_SurfaceAreasSet1.bin"
D_01_7ef1::
    INCBIN "assets/bank_01/7ef1.bin"
D_01_7f63::
    INCBIN "assets/bank_01/7f63.bin"
D_01_7f98::
    INCBIN "assets/bank_01/7f98.bin"
D_01_7fca::
    INCBIN "assets/bank_01/7fca.bin"
D_01_7fdc::
    INCBIN "assets/bank_01/7fdc.bin"
