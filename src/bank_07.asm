INCLUDE "src/hardware.inc"
INCLUDE "src/constants.inc"

SECTION "bank07", ROMX[$4000], BANK[7]

ShowShrine::  ; B = shrine index; save the screen
    call SaveScrollLcdOff
    ld hl, $9800
    ld de, $da00
    ld bc, $0400
    call CopyBytes
    ld hl, $8c00
    ld de, $df00
    ld bc, $0100
    call CopyBytes
    ld hl, $c000
    ld de, wTileOut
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
    call CopySprite4Rows
    ld de, $8740
    ld hl, $8900
    call CopySprite4Rows
    ld a, [wChampion]
    rrca
    rrca
    add a, $40
    ld e, a
    ld a, $77
    adc a, $01
    ld d, a
    ld hl, $8c00
    call CopySprite4Rows
    ld de, $8680
    ld hl, $8a00
    call CopySprite4Rows
    ld de, $86c0
    ld hl, $8b00
    call CopySprite4Rows
    ld hl, $9000
    ld de, $d400
    ld bc, $0600
    call CopyBytes
    ld de, D_07_7940
    ld hl, D_07_79f4
    ld bc, $9330
    call ExpandPackedScreen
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
    call WaitJoyRelease
    ld a, $87
    ldh [rLCDC], a
    call WaitFrameBank7
    call $ff80
.L_07_40c7:
    ld c, $00
    call WaitFrameBank7
    ld a, [$c000]
    and a, $08
    ld b, a
    call MoveSpritesUp
    ld a, [$c000]
    and a, $08
    cp a, b
    call nz, FlipSpritePalette
    inc c
    ld a, [$c000]
    cp a, $6f
    jr nz, .L_07_40f2
    call WaitFrameBank7
    ld hl, $9969
    ld a, $0a
    ld [hl+], a
    ld [hl], a
    jr .L_07_40c7
.L_07_40f2:
    cp a, $50
    jr nz, .L_07_40c7
    ld c, $3c
    call WaitFramesOrButton
    ld hl, D_07_6d78
    ld de, $c020
    ld bc, $0008
    call CopyBytes
    ld a, $c0
    call SetSpritePaletteAll
    ld d, $e4
    ld c, $38
.L_07_4110:
    ld b, $02
.L_07_4112:
    call WaitFrameBank7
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
    call WaitFramesOrButton
    ld hl, $c020
    ld c, $20
    xor a, a
.L_07_4150:
    ld [hl+], a
    dec c
    jr nz, .L_07_4150
    ld a, $a0
    call SetSpritePaletteAll
.L_07_4159:
    ld c, $00
    call WaitFrameBank7
    ld a, [$c000]
    and a, $08
    ld b, a
    call MoveSpritesUp2
    ld a, [$c000]
    and a, $08
    cp a, b
    call nz, FlipSpritePalette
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
    ld hl, wTileOut
    ld bc, $0100
    call CopyBytes
    ld de, $9000
    ld hl, $d400
    ld bc, $0600
    call CopyBytes
    jp RestoreScrollLcdOn
MoveSpritesUp::  ; subtract 1 from the Y of 16 sprites at $c000 every 4 frames (shrine ascent)
    ld a, c
    and a, $03
    jp nz, WaitFrameBank7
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
    call WaitFrameBank7
    jp $ff80
MoveSpritesUp2::  ; add 2 to the Y of 16 sprites at $c000 every 4 frames
    ld a, c
    and a, $03
    jp nz, WaitFrameBank7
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
    call WaitFrameBank7
    jp $ff80
SaveScrollLcdOff::  ; save SCX/SCY to $c521/$c520
    ldh a, [rSCX]
    ld [wScrollSaveX], a
    ldh a, [rSCY]
    ld [wScrollSaveY], a
    call LcdOff
    xor a, a
    ldh [rSCX], a
    ldh [rSCY], a
    ret
ExpandPackedScreen::  ; expand the packed 1bpp picture at HL into VRAM $9000 (tiles from DE) and lay out its $9800 BG map; used by shrine/death/dungeon-card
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
    jp ClearShadowOam
ShowDeathScreen::  ; skull and crossbones with LFSR sparkles; only when $c7e3 = 0; any press restores the screen
    ld a, [wGameCompleted]
    or a, a
    ret nz
    call SaveScrollLcdOff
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
    call ExpandPackedScreen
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
    ld [wSpriteAnimIdx], a
    ld hl, $c020
    call AddDeathSprite
    ld hl, $c044
    call AddDeathSprite
    ld hl, $c068
    call AddDeathSprite
    ld hl, $c022
    xor a, a
    call SetSkullSprite
    ld hl, $c046
    ld a, $01
    call SetSkullSprite
    ld hl, $c06a
    ld a, $02
    call SetSkullSprite
    ld hl, $c700
    ld a, $04
    ld [hl+], a
    ld a, $18
    ld [hl+], a
    ld a, $2c
    ld [hl], a
    call WaitJoyRelease
    ld a, $83
    ldh [rLCDC], a
    ld a, $1b
    ldh [rOBP0], a
    call WaitFrameBank7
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
    ldh a, [hJoyEdge]
    or a, a
    jr nz, .L_07_435d
    call DeathSparkle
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
    call LcdOffClearPalette
    ld de, $8000
    ld hl, $d800
    ld bc, $0500
    call CopyBytes
    ld de, $c000
    ld hl, $df00
    ld bc, $0100
    call CopyBytes
    call ClearVramTiles
RestoreScrollLcdOn::  ; restore SCX/SCY from $c521/$c520
    ld a, [wScrollSaveX]
    ldh [rSCX], a
    ld a, [wScrollSaveY]
    ldh [rSCY], a
    ld a, $e4
    ldh [rOBP0], a
    ld a, $80
    ldh [rLCDC], a
    ret
ClearVramTiles::  ; zero 16 bytes at $9000 and 4 pages at $9800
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
ClearShadowOam::  ; zero $c000-$c0ff (the shadow OAM / text buffer page)
    ld hl, $c000
    xor a, a
.L_07_43aa:
    ld [hl], a
    inc l
    jr nz, .L_07_43aa
    ret
DeathSparkle::  ; advance the death-screen sparkles: pick a random skull sprite and row via StepLfsr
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
    call z, AddDeathSprite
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
    call SetSkullSprite
    pop hl
    ld a, l
    cp a, $03
    jr nz, .L_07_43cf
    call WaitFrameBank7
    pop bc
    pop de
    jp $ff80
AddDeathSprite::  ; append a sprite row from the $5d37 table indexed by $c504 to the OAM at HL
    ld a, [wSpriteAnimIdx]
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
    ld [wSpriteAnimIdx], a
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
SetSkullSprite::  ; A = frame; copy 9 bytes of sprite data from $5d13 + A*9 to the OAM at HL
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
TitleAttractLoop::  ; title logo + castle background + random sparkles; on timeout cycle castle/copyright/high scores/credits then repeat
    call ShowTitleLogo
    call SaveScrollLcdOff
    call LoadTitleMapTiles
    call WaitFrameBank7
    ld hl, D_07_4ca6
    ld de, $8800
    ld bc, $0800
    call CopyBytes
    call WaitFrameBank7
    ld hl, D_07_522e
    ld de, $8000
    ld bc, $0300
    call CopyBytes
    ld hl, D_07_5ba0
    ld de, $8f00
    ld bc, $0080
    call CopyBytes
    ld hl, D_07_50c6
    call DrawTileBlock20x18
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
    call WaitFrameBank7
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
    call WaitJoyRelease
    ld a, $e4
    ldh [rBGP], a
    ld a, $1b
    ldh [rOBP0], a
    ld a, $81
    ldh [rLCDC], a
    ld a, $f0
    ld [wSpriteAnimIdx], a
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
    call AttractSparkleTick
    push bc
    call ReadJoypad
    pop bc
    ldh a, [hJoyEdge]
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
    call CopyOamPage
    call Random
    and a, $07
    or a, $02
    ld c, a
    ld b, $02
.L_07_4546:
    ld a, $81
    or a, b
    ldh [rLCDC], a
    call AttractSparkleTick
    ld a, $89
    or a, b
    ldh [rLCDC], a
    call AttractSparkleTick
    dec c
    jr nz, .L_07_4546
    call PlayTitleMusicIfIdle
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
    call CopyOamPage
    ld a, d
    xor a, $01
    ld d, a
    ld a, $8b
    ldh [rLCDC], a
    call AttractSparkleTick
    dec c
    jr nz, .L_07_457c
    jp .L_07_4503
.L_07_4594:
    call AttractPictureScene
    ret nz
    call ShowCopyright
    ret nz
    xor a, a
    call LoadHudFontOrScores
    ret nz
    call ShowCredits
    ret nz
    ld hl, wScrollStepFlag
    inc [hl]
    jp TitleAttractLoop
PlayTitleMusicIfIdle::  ; if no music is queued ($c88b = 0) start the title music via 0:$0752
    ld a, [wSoundStatus]
    or a, a
    ret nz
    jp PlayTitleMusic
DrawTileBlock20x18::  ; copy a 20x18 tile block from HL into the BG map at $9800 (row stride $20)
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
AttractSparkleTick::  ; every 16 frames advance the title sparkle metatile at $984a/$984b ($c504 = frame)
    ld a, [$c534]
    dec a
    ld [$c534], a
    jp nz, WaitFrameBank7
    call WaitFrameBank7
    ld a, $10
    ld [$c534], a
    ld a, [wSpriteAnimIdx]
    ld [$984a], a
    inc a
    ld [$984b], a
    inc a
    cp a, $f8
    jr nz, .L_07_45f0
    ld a, $f0
.L_07_45f0:
    ld [wSpriteAnimIdx], a
    ret
CopyOamPage::  ; copy 256 bytes DE->$c000 then run the OAM DMA
    ld hl, $c000
.L_07_45f7:
    ld a, [de]
    ld [hl+], a
    inc e
    jr nz, .L_07_45f7
    call AttractSparkleTick
    jp $ff80
ShowDungeonNameCard::  ; print 'The Cavern of <name>' (D_07_7c24) or the Abyss (D_07_7c89) for dungeon D
    ld a, d
    cp a, $07
    jr z, .L_07_4608
    inc a
.L_07_4608:
    ldh [hBitBuffer], a
    ld hl, DungeonNames
    cp a, $09
    jr nz, .L_07_4614
    ld hl, D_07_7c89
.L_07_4614:
    call PrintString
    ld a, $8f
    ldh [rLCDC], a
    call WaitJoyRelease
    ld c, $5a
    call WaitFramesOrButton
    push af
    call RestoreGameScreen
    call SaveScrollLcdOff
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
    call DrawTileBlock20x18
    xor a, a
    call LoadShrineChampion
    call ClearShadowOam
    ld hl, D_07_6cf8
    ld de, $c000
    ld bc, $0020
    call CopyBytes
    call WaitJoyRelease
    ld a, $87
    ldh [rLCDC], a
    call WaitFrameBank7
    call $ff80
.L_07_469a:
    ld c, $0c
    ld e, $01
.L_07_469e:
    ld a, [$c001]
    and a, $08
    ld b, a
    call ShrineSpriteStep
    ld a, [$c001]
    and a, $08
    cp a, b
    call nz, FlipSpritePalette
    call ReadJoypadPreserve
    dec c
    jr nz, .L_07_469e
    ld a, [$c000]
    or a, a
    jr nz, .L_07_469a
.L_07_46bc:
    ld c, $1e
    call WaitFramesOrButton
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
    call ClearVramTiles
    jp RestoreScrollLcdOn
LoadShrineChampion::  ; copy the champion sprite (or shrine graphic D_07_6d80) into $8780/$87c0 via CopySprite4Rows
    ld de, $8780
    ld hl, $87c0
    or a, a
    jr nz, .L_07_4713
    ld a, [wChampion]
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
    call CopySprite4Rows
    pop de
    ld hl, $8100
    jp CopySprite4Rows
ShrineSpriteStep::  ; move the shrine champion sprite up by E until it reaches the top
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
    jp nz, WaitFrameBank7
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
    call WaitFrameBank7
    jp $ff80
FlipSpritePalette::  ; toggle OAM byte 3 bit 4 (palette) for 16 sprites at $c002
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
CopySprite4Rows::  ; copy 4 rows of 64 bytes HL->DE (stride $40 source / $10 dest) through ExpandSpriteTile
    ld c, $04
.L_07_4763:
    push bc
    push de
    push hl
    call ExpandSpriteTile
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
ExpandSpriteTile::  ; bit-expand one 16-byte 1bpp tile at DE into 32 bytes at $d400 then interleave to HL
    push hl
    ld hl, $d400
    ld c, $10
.L_07_4786:
    ld a, [de]
    inc de
    ld b, a
    push bc
    call ReverseBits3
    ld a, c
    ld [hl+], a
    call ReverseBits3
    ld a, c
    ld [hl+], a
    pop bc
    dec c
    jr nz, .L_07_4786
    ld de, $d400
    pop hl
    call InterleaveSpriteRow
    ld de, $d410
    call InterleaveSpriteRow
    ld de, $d401
    call InterleaveSpriteRow
    ld de, $d411
InterleaveSpriteRow::  ; interleave 4 pairs of bytes from DE into 16 bytes at HL (2bpp row)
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
ReverseBits3::  ; C = bit-reversal of B over 3 bits (calls ReverseBits1 three times)
    ld c, $00
    call ReverseBits1
    call ReverseBits1
    call ReverseBits1
ReverseBits1::  ; rotate B left into C twice (one bit of the reversal)
    rl b
    push af
    rl c
    pop af
    rl c
    ret
ShowCredits::  ; scroll the ending/attract credits: 'YOUR FRIENDS' and 'YOUR FOES' pages with creature sprites
    call LcdOnFontBank7
    call SaveScrollLcdOff
    ld [wFrameCounter], a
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
    call LoadSpriteList
    call ClearShadowOam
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
    call ClearBgMap
    ld hl, D_07_7cbf
    call PrintString
    ld a, $e7
    ldh [rLCDC], a
    call WaitFrameBank7
    call $ff80
    call CreditsWait
    ret nz
    xor a, a
    call ScrollCredits
    ret nz
    ld de, D_07_7cab
    ld hl, D_07_7cf7
    call CreditsPage
    call CreditsWait
    ret nz
    ld a, $01
    call ScrollCredits
    ret nz
    ld de, D_07_7cb0
    ld hl, D_07_7d19
    call CreditsPage
    call CreditsWait
    ret nz
    xor a, a
    call ScrollCredits
    ret nz
    ld de, D_07_7cb5
    ld hl, D_07_7d4b
    call CreditsPage
    call CreditsWait
    ret nz
    xor a, a
    call ScrollCredits
    ret nz
    ld de, D_07_7cba
    ld hl, D_07_7d6e
    call CreditsPage
    call CreditsWait
    ret nz
    ld a, $01
    call ScrollCredits
    ret nz
    call WaitFrameBank7
    call LcdOff
    call ClearBgMap
    xor a, a
    ldh [rSCY], a
    ret
ReadJoypadPreserve::  ; ReadJoypad preserving HL/DE/BC; returns A = $ff8c (held buttons)
    push hl
    push de
    push bc
    call ReadJoypad
    pop bc
    pop de
    pop hl
    ldh a, [hJoyHeld]
    or a, a
    ret
CreditsPage::  ; draw one credits page: clear rows
    push hl
    push de
    call WaitFrameBank7
    call ClearBgRows
    ld hl, $8800
    pop de
    call LoadSpriteList
    ld de, $c000
    ld hl, $d800
    ld bc, $0100
    call CopyBytes
    ld a, $20
    ldh [rWY], a
    pop hl
    call PrintString
    jp WaitFrameBank7
CreditsWait::  ; wait for a button or ~768 frames while ticking the credits animation
    ld de, $9b00
    ld hl, RstReset
.L_07_48f4:
    push hl
    call WaitFrameBank7
    call $ff80
    push de
    call UpdateFrameCounters
    pop de
    ld a, [wFrameCounter]
    and a, $07
    ld [wFrameCounter], a
    and a, $03
    call z, CreditsShift
    pop hl
    call ReadJoypadPreserve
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
ScrollCredits::  ; scroll SCY/WY by A and shift the credit sprites down 2 px per frame until WY=$90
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
    call WaitFrameBank7
    call $ff80
    call ReadJoypadPreserve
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
ClearBgRows::  ; zero 8 rows of 128 bytes at $9b00
    ld hl, $9b00
    ld b, $08
.L_07_4960:
    ld c, $80
    call WaitFrameBank7
    xor a, a
.L_07_4966:
    ld [hl+], a
    dec c
    jr nz, .L_07_4966
    dec b
    jr nz, .L_07_4960
    ret
CreditsShift::  ; shift the credits BG columns and sprites by one step (E = step)
    ld a, e
    cp a, $10
    ret z
    call WaitFrameBank7
    ldh a, [rSCY]
    or a, a
    jr z, .L_07_497e
    sub a, $02
    ldh [rSCY], a
.L_07_497e:
    ld b, e
    ld hl, $9c25
    call ShiftBgRowLeft
    ld hl, $9ce5
    ld a, b
    or a, $20
    ld e, a
    call ShiftBgRowLeft
    ld a, $0f
    sub a, b
    or a, $10
    ld e, a
    ld hl, $9c8e
    call ShiftBgRowRight
    ld hl, $9d4e
    set 5, e
    call ShiftBgRowRight
    ld e, b
    inc e
    ld a, e
    cp a, $10
    ret z
    ld hl, $c009
    call ShiftSpritePairUp
    ld hl, $c019
    call ShiftSpritePairUp
    ld hl, $c011
    call ShiftSpritePairDown
    ld hl, $c021
ShiftSpritePairDown::  ; add 8 to the Y of two adjacent OAM sprites at HL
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
ShiftSpritePairUp::  ; subtract 8 from the Y of two adjacent OAM sprites at HL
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
ShiftBgRowLeft::  ; shift 15 bytes of a BG row left and insert [DE] at the end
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
ShiftBgRowRight::  ; shift 15 bytes of a BG row right and insert [DE] at the start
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
LoadSpriteList::  ; DE = $ff-terminated list of sprite bytes; load each frame from bank 1 (PeopleGfx) or 6 (CreatureGfx) by bit 7 via Copy128Banked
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
    call Copy128Banked
    pop de
    jr LoadSpriteList
ClearBgMap::  ; zero $9800-$9fff (the whole BG map)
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
ShowEnding::  ; 'Congratulations! ... returned the eight Runes of Virtue' + the knighting scene; waits for a button
    call LcdOnFontBank7
    call SaveScrollLcdOff
    call ClearBgMap
    ld a, $13
    ld [wTextWidth], a
    ld hl, D_07_7f5d
    call PrintString
    ld a, $81
    ldh [rLCDC], a
    call WaitJoyRelease
    call WaitButtonForever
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
    call DrawTileBlock20x18
    ld a, $01
    call LoadShrineChampion
    ld a, [$c7eb]
    ld hl, $8200
    call ChampionSpriteToVRAM
    ld a, [wTwoPlayer]
    or a, a
    jr z, .L_07_4ac7
    ldh a, [$ff96]
    ld hl, $8300
    call ChampionSpriteToVRAM
    ld de, $8d80
    ld hl, $8400
    call CopySprite4Rows
    ld de, $8dc0
    ld hl, $8500
    call CopySprite4Rows
.L_07_4ac7:
    call ClearShadowOam
    ld hl, D_07_6d18
    ld de, $c000
    ld bc, $0020
    ld a, [wTwoPlayer]
    or a, a
    jr z, .L_07_4adb
    ld c, $40
.L_07_4adb:
    call CopyBytes
    call WaitJoyRelease
    ld a, $87
    ldh [rLCDC], a
    call WaitFrameBank7
    call $ff80
.L_07_4aeb:
    ld c, $00
    call WaitFrameBank7
    ld a, [$c001]
    and a, $08
    ld b, a
    call MoveSpritesDown
    ld a, [$c001]
    and a, $08
    cp a, b
    call nz, FlipSpritePalette
    inc c
    ld a, [$c001]
    cp a, $3c
    jr nz, .L_07_4aeb
    ld a, $20
    call SetSpritePaletteAll
    ld a, [wTwoPlayer]
    or a, a
    jr z, .L_07_4b1d
    ld hl, $c022
    ld a, $30
    call SetSpritePaletteAt
.L_07_4b1d:
    ld c, $5a
    call WaitFramesOrButton
    call WaitFrameBank7
    ld hl, $9990
    ld a, $60
    call PutMetatile
    ld c, $5a
    call WaitFramesOrButton
    call WaitFrameBank7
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
    call WaitFramesOrButton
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
    jp WaitButtonForever
WaitButtonForever::  ; wait (255-frame chunks) until any button is held
    ld c, $ff
    call WaitFramesOrButton
    jr z, WaitButtonForever
    ret
ChampionSpriteToVRAM::  ; A = champion; copy its frames from 3:$7740+champ*$40 to HL via CopySprite4Rows
    rrca
    rrca
    add a, $40
    ld e, a
    ld a, $77
    adc a, $00
    ld d, a
    jp CopySprite4Rows
SetSpritePaletteAll::  ; set the low nibble of OAM byte 3 to A for 8 sprites at $c002
    ld hl, $c002
SetSpritePaletteAt::  ; set the low nibble of OAM byte 3 to A for 8 sprites at HL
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
    call WaitFrameBank7
    jp $ff80
MoveSpritesDown::  ; add 1 to the Y of 16 sprites at $c001 every 4 frames (shrine/ending descent)
    ld a, c
    and a, $03
    jp nz, WaitFrameBank7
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
    call WaitFrameBank7
    jp $ff80
AttractPictureScene::  ; show a full-screen picture (D_07_75a8) with a diagonal wipe
    call LcdOff
    call ClearBgMap
    call LoadEndingTiles
    call WaitFrameBank7
    ld hl, D_07_75a8
    call DrawTileBlock20x18
    call WaitJoyRelease
    ld a, $89
    ldh [rLCDC], a
    ld c, $41
    ld hl, $990e
    ld de, $9d0e
.L_07_4bcc:
    ld b, $10
    call WaitFrameBank7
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
    call WaitFramesOrButton
    jr nz, .L_07_4bfe
    ld c, $ff
    call WaitFramesOrButton
    xor a, a
.L_07_4bfe:
    push af
    call LcdOff
    call ClearBgMap
    pop af
    ret
ShowTitleLogo::  ; 'A Lord British Game / Ultima: Runes of Virtue / LICENSED BY NINTENDO' title card
    call PrepareTitleScreen
    ld hl, D_07_7730
    ld de, $8bb0
    ld bc, $0010
    call CopyBytes
    ld hl, D_07_7d91
    call PrintExpanded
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
    call WaitFramesOrButton
    jr nz, .L_07_4c36
    push af
    call RestoreGameScreen
    pop af
    ret
PrepareTitleScreen::  ; set the text dictionary bank to 7
    ld a, $07
    ld [$c7e8], a
    ld [$c7e7], a
    call LcdOnFontBank7
    or a, $ff
    call LoadHudFontOrScores
    jp ClearBgMap
ShowCopyright::  ; 'Ultima: Runes of Virtue By ... 1991 FCI PONYCANYON Origin' copyright + credits pages
    call PrepareTitleScreen
    ld hl, D_07_7710
    ld de, $8b90
    ld bc, $0030
    call CopyBytes
    ld hl, D_07_7df0
    call PrintExpanded
    ld hl, D_07_7e12
    ld a, [wScrollStepFlag]
    rrca
    ld hl, D_07_7e19
    call PrintExpanded
    ld a, $81
    ldh [rLCDC], a
    ld c, $ff
    call WaitFramesOrButton
    call LcdOff
    call ClearBgMap
    ld hl, D_07_7ebd
    call PrintExpanded
    ld a, $81
    ldh [rLCDC], a
    ld c, $ff
    call WaitFramesOrButton
    push af
    call RestoreGameScreen
    pop af
    ret
PrintExpanded::  ; expand the string at HL through the bank-7 dictionary ($7e20) into $cc00 then PrintString
    ld bc, $7e20
    ld de, wEventQueue
    call ExpandDictionaryString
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
DungeonNames::  ; the eight dungeon names with $9c/$9d position controls (FORMATS 7)
    INCBIN "assets/bank_07/7c24_DungeonNames.bin"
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
