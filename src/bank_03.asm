INCLUDE "src/hardware.inc"
INCLUDE "src/constants.inc"

SECTION "bank03", ROMX[$4000], BANK[3]

D_03_4000::
    INCBIN "assets/bank_03/4000.bin"
D_03_4030::
    INCBIN "assets/bank_03/4030.bin"
ChampionGfx::  ; player sprite frames: 3:$4300 + champion*$180 (rov-dx)
    INCBIN "assets/bank_03/4300_ChampionGfx.bin"
FontHud::  ; 20 tiles copied to VRAM tile $e4 (L_00_182b and a copy in bank 3): HUD icons
    INCBIN "assets/bank_03/49c0_FontHud.bin"
InventoryIcons::  ; 16x16 item pictures (64 bytes each): the first 3 of about 40 that run to $5500 in separately loaded pieces
    INCBIN "assets/bank_03/4b00_InventoryIcons.bin"
D_03_4bc0::
    INCBIN "assets/bank_03/4bc0.bin"
D_03_4c00::
    INCBIN "assets/bank_03/4c00.bin"
D_03_4c40::
    INCBIN "assets/bank_03/4c40.bin"
D_03_4c80::
    INCBIN "assets/bank_03/4c80.bin"
D_03_4d00::
    INCBIN "assets/bank_03/4d00.bin"
D_03_4e00::
    INCBIN "assets/bank_03/4e00.bin"
D_03_4e40::
    INCBIN "assets/bank_03/4e40.bin"
D_03_4ec0::
    INCBIN "assets/bank_03/4ec0.bin"
D_03_4f80::
    INCBIN "assets/bank_03/4f80.bin"
D_03_5080::
    INCBIN "assets/bank_03/5080.bin"
D_03_5100::
    INCBIN "assets/bank_03/5100.bin"
D_03_5200::
    INCBIN "assets/bank_03/5200.bin"
ShrineGfx::  ; 64-byte shrine graphics per rune: 3:$5400 + B*$40 (B5)
    INCBIN "assets/bank_03/5400_ShrineGfx.bin"
D_03_5600::
    INCBIN "assets/bank_03/5600.bin"
D_03_5700::
    INCBIN "assets/bank_03/5700.bin"
D_03_5900::
    INCBIN "assets/bank_03/5900.bin"
WaterFrames::  ; animated water metatile frames (rov-dx; AnimateWater copies from here)
    INCBIN "assets/bank_03/5b00_WaterFrames.bin"
D_03_5c00::
    INCBIN "assets/bank_03/5c00.bin"
D_03_5d00::
    INCBIN "assets/bank_03/5d00.bin"
D_03_5e00::
    INCBIN "assets/bank_03/5e00.bin"
FontUpper::  ; 28 tiles copied to VRAM tile $a0 (0:$2ce2): C-Z
    INCBIN "assets/bank_03/60c0_FontUpper.bin"
FontLower::  ; 28 tiles copied to VRAM tile $40 (0:$034a): a-z
    INCBIN "assets/bank_03/6280_FontLower.bin"
Unk_03_6440::  ; 9 bytes between FontLower and the wave table at $6449; use unknown
    INCBIN "assets/bank_03/6440_Unk_03_6440.bin"
SoundWaveTable::  ; wave/rotation-coefficient table shared by the sound driver and GenerateRotatedTile (B3/B5)
    INCBIN "assets/bank_03/6449_SoundWaveTable.bin"
D_03_64c9::
    INCBIN "assets/bank_03/64c9.bin"
D_03_6cc9::
    INCBIN "assets/bank_03/6cc9.bin"
ShowHighScoresBoth::  ; show the one-player high scores; if no button was pressed show the two-player table too
    xor a, a
    call ShowHighScores
    ret nz
    or a, $ff
ShowHighScores::  ; A = 0 -> 'One Player High Scores' from $d192 (current entry merged in); A != 0 -> 'Two Player High Scores' from $d1c2; sort then print 8 entries
    push af
    ld a, $8f
    ldh [rLCDC], a
    ld d, $ff
    call LoadFontLower
    ld hl, D_03_7b7f
    pop af
    push af
    jr z, .L_03_6ea4
    ld hl, D_03_7b9a
.L_03_6ea4:
    call PrintString
    ld hl, wHighScores2P
    pop af
    jr nz, .L_03_6eb3
    call CopyCurrentScoreTo1P
    ld hl, wHighScores1P
.L_03_6eb3:
    ld de, $d800
    ld c, $30
.L_03_6eb8:
    ld a, [hl+]
    ld [de], a
    inc e
    dec c
    jr nz, .L_03_6eb8
    ld hl, $d800
    call SortHighScores
    ld hl, $d82a
    ld de, $9cc6
.L_03_6eca:
    push de
    call PrintScoreAndInitials
    pop de
    ld a, e
    add a, $20
    ld e, a
    ld a, $00
    adc a, d
    ld d, a
    ld a, l
    sub a, $0c
    ld l, a
    cp a, $fa
    jr nz, .L_03_6eca
    ld a, $8f
    ldh [rLCDC], a
    call WaitJoyRelease
    ld c, $ff
    call WaitFramesOrButtonMusic
    push af
    call RestoreGameScreen
    pop af
    ret
SendRecordToPartner::  ; queue $ae then the complement of the 12 bytes at $d180 and $c7e3 over the link (cross-lane B6)
    ld a, $ae
    call QueueEventByte
    ld c, $0c
    ld hl, wScoreEntry
.L_03_6efb:
    ld a, [hl+]
    cpl
    call QueueEventByte
    dec c
    jr nz, .L_03_6efb
    ld a, [wGameCompleted]
    call QueueEventByte
GameOverSaveScore::  ; death screen
    xor a, a
    ldh [rNR52], a
    ld a, $03
    call ShowDeathTrampoline
    xor a, a
    ldh [rNR52], a
    ld a, [$d173]
    ldh [$ff96], a
    ld a, [wChampion]
    ld [$c7eb], a
    ld hl, wPlayerRecord
    ld de, $d800
.L_03_6f25:
    ld a, [hl+]
    ld [de], a
    inc e
    jr nz, .L_03_6f25
    ld de, wObjects
    ld hl, wScoreEntry
    ld b, $0c
.L_03_6f32:
    ld a, [hl+]
    ld [de], a
    inc e
    dec b
    jr nz, .L_03_6f32
    call LoadSaveOrClear
    ld c, $03
    ld hl, $d880
    ld de, $d886
.L_03_6f43:
    ld a, [de]
    cp a, [hl]
    jr z, .L_03_6f57
    jr nc, .L_03_6f5c
    ld hl, $d886
    call InsertAndSortScore
    ld hl, $d880
    call InsertAndSortScore
    jr .L_03_6f68
.L_03_6f57:
    inc e
    inc l
    dec c
    jr nz, .L_03_6f43
.L_03_6f5c:
    ld hl, $d880
    call InsertAndSortScore
    ld hl, $d886
    call InsertAndSortScore
.L_03_6f68:
    call SaveGameToRam
    xor a, a
    ld [wSfxMute], a
    ld a, [wGameCompleted]
    inc a
    call z, ShowEndingTrampoline
    ld a, $8f
    ldh [rLCDC], a
    ld d, $fe
    call LoadFontLower
    ld hl, D_03_7bb5
    call PrintString
    ld de, $9d06
    ld hl, $c5c6
    push hl
    ld hl, wObjects
    ld a, [wLinkRole]
    cp a, $80
    jr nz, .L_03_6f9a
    pop bc
    push hl
    ld h, b
    ld l, c
.L_03_6f9a:
    call PrintScoreAndInitials
    ld hl, D_03_7bb5
    call PrintString
    pop hl
    ld de, $9da6
    call PrintScoreAndInitials
    ld a, $8f
    ldh [rLCDC], a
    call WaitJoyRelease
    call WaitJoyPress
    ld a, $80
    ldh [rNR52], a
    jp BootGame
InsertAndSortScore::  ; copy the 6-byte entry at HL into the two-player table $d1c2 and sort it
    ld de, wHighScores2P
    call CopySixBytes
    ld hl, wHighScores2P
    jp SortHighScores
ChampionSpriteAddress::  ; HL = 3:$4300 + (wChampion+1)*$180: the champion's six 16x16 sprite frames
    ld hl, ChampionGfx
    ld a, [wChampion]
    ld b, a
    inc b
.L_03_6fcf:
    dec b
    ret z
    ld a, l
    add a, $80
    ld l, a
    ld a, h
    adc a, $01
    ld h, a
    jr .L_03_6fcf
LoadPartnerSprite::  ; DE = 3:$4300 + ($d173+1)*$180; copy the six frames to $8c00 (4 blocks) and $8d80 (2 blocks)
    ld de, ChampionGfx
    ld a, [$d173]
    ld b, a
    inc b
.L_03_6fe3:
    dec b
    jr z, .L_03_6ff0
    ld a, e
    add a, $80
    ld e, a
    ld a, d
    adc a, $01
    ld d, a
    jr .L_03_6fe3
.L_03_6ff0:
    ld hl, $8c00
    call WaitVBlankCopy64
    call WaitVBlankCopy64
    call WaitVBlankCopy64
    call WaitVBlankCopy64
    ld hl, $8d80
    call WaitVBlankCopy64
    jp WaitVBlankCopy64
InitGame::  ; boot init: LCD off
    ldh a, [rLCDC]
    or a, a
    jr z, .L_03_7019
    xor a, a
    ldh [rIE], a
.L_03_7010:
    ldh a, [rLY]
    cp a, $91
    jr nz, .L_03_7010
    xor a, a
    ldh [rLCDC], a
.L_03_7019:
    ld a, [wTwoPlayer]
    or a, a
    jr nz, .L_03_702e
    call LoadSaveRam
    jr nz, .L_03_702e
    ld a, [wBootCount]
    cp a, $64
    ld a, [wBootCount]
    cp a, $c8
.L_03_702e:
    ld a, [wTwoPlayer]
    ld c, a
    ld a, [wLinkRole]
    ld d, a
    ld hl, $c000
    ld b, $1f
.L_03_703b:
    xor a, a
.L_03_703c:
    ld [hl], a
    inc l
    jr nz, .L_03_703c
.L_03_7040:
    inc h
    ld a, h
    cp a, $cf
    jr z, .L_03_7040
    dec b
    jr nz, .L_03_703b
    ld a, c
    ld [wTwoPlayer], a
    ld a, d
    ld [wLinkRole], a
    ld hl, $c550
    ld a, $c3
    ld [$c554], a
    ld [hl+], a
    ld a, $2e
    ld [hl+], a
    ld a, $1a
    ld [hl], a
    ld a, $ff
    ld [wPrevAreaEncoded], a
    ld [wCurAreaEncoded], a
    ld [$c524], a
    ld [$c547], a
    ld bc, $0c80
    ld hl, OamDmaRoutine
.L_03_7074:
    ld a, [hl+]
    ldh [c], a
    inc c
    dec b
    jr nz, .L_03_7074
    ld hl, hLfsr0
    ld a, $93
    ld [hl+], a
    ld a, $b7
    ld [hl+], a
    ld a, $0d
    ld [hl+], a
    ld a, $d4
    ld [hl], a
    xor a, a
    ldh [rIF], a
    inc a
    ld [wDmaInhibit], a
    ld [$c55f], a
    ei
    ld a, $09
    ldh [rIE], a
    ld a, $18
    ld [wTextWidth], a
    call LinkBootHandshake
    xor a, a
    ld [wSfxMute], a
    call LoadSaveOrClear
    push af
    ld hl, wBootCount
    ld a, [hl]
    ld [wScrollStepFlag], a
    inc a
    ld [hl], a
    call SaveGameToRam
    ld a, $e4
    ldh [rBGP], a
    ldh [rOBP0], a
    xor a, a
    ldh [rOBP1], a
    call RunTitleAttract
    ld a, [wTwoPlayer]
    ld [wSfxMute], a
    call LcdOff
    di
    ld hl, $9800
    ld b, $08
    xor a, a
.L_03_70d0:
    ld [hl], a
    inc l
    jr nz, .L_03_70d0
    inc h
    dec b
    jr nz, .L_03_70d0
    ld hl, FontHud
    ld de, $8e40
    ld bc, $0140
    call CopyBytes
    ld b, $a0
    xor a, a
    ld hl, $c000
.L_03_70ea:
    ld [hl+], a
    dec b
    jr nz, .L_03_70ea
    ld a, $e4
    ldh [rBGP], a
    ldh [rOBP0], a
    xor a, a
    ldh [rOBP1], a
    ld a, $97
    ldh [rWX], a
    xor a, a
    ldh [rWY], a
    call LoadGameScreenTiles
    ld hl, D_03_4e40
    ld de, $8300
    ld bc, $0080
    call CopyBytes
    ld de, D_03_4c80
    ld hl, $8d00
    call WaitVBlankCopy64
    ld a, $20
    ld hl, D_03_4bc0
    ld de, $8040
    call StageRotatedTile
    ld a, $20
    ld hl, D_03_4d00
    ld de, $80c0
    call StageRotatedTile
    ld a, $20
    ld hl, D_03_4f80
    ld de, $81c0
    call StageRotatedTile
    ld a, $20
    ld hl, D_03_5600
    ld de, $8200
    call StageRotatedTile
    ld a, $20
    ld hl, D_03_5080
    ld de, $82c0
    call StageRotatedTile
    ld a, $20
    ld hl, D_03_5200
    ld de, $8140
    call StageRotatedTile
    ld de, D_03_5100
    ld hl, $8d40
    call WaitVBlankCopy64
    ld de, D_03_4c00
    ld hl, $8380
    call LoadTileWithRotations
    ld de, D_03_4c40
    ld hl, $8480
    call LoadTileWithRotations
    ld de, D_03_4ec0
    ld hl, $8580
    call LoadTileWithRotations
    ld hl, $9c00
    ld c, $12
.L_03_7181:
    xor a, a
    ld [hl+], a
    ld [hl], a
    ld a, l
    add a, $1f
    ld l, a
    ld a, $00
    adc a, h
    ld h, a
    dec c
    jr nz, .L_03_7181
    ei
    call LinkAcceptBootPartner
    jr nz, .L_03_719b
    call LinkBootHandshake
    call z, LinkAcceptBootPartner
.L_03_719b:
    pop af
    jr nz, .L_03_71a8
    call TitleContinueMenu
    push af
    call InitTwoPlayerRecord
    pop af
    jr z, .L_03_71ab
.L_03_71a8:
    call StartNewGame
.L_03_71ab:
    call LcdOff
    call ChampionSpriteAddress
    ld de, $8680
    ld bc, $0180
    call CopyBytes
    ld a, $16
    ld [wTextWidth], a
    ld a, $f2
    ld [$9c00], a
    inc a
    ld [$9c60], a
    ld a, $f5
    ld [$9cc0], a
    inc a
    ld [$9c01], a
    ld [$9c61], a
    inc a
    ld [$9cc1], a
    ld a, $f8
    ld hl, $9c20
    ld [hl+], a
    add a, $02
    ld [hl], a
    dec a
    ld l, $40
    ld [hl+], a
    add a, $02
    ld [hl], a
    inc a
    ld l, $80
    ld [hl+], a
    add a, $02
    ld [hl], a
    dec a
    ld l, $a0
    ld [hl+], a
    add a, $02
    ld [hl], a
    ld a, [wTwoPlayer]
    or a, a
    jp z, .L_03_72ff
    ld a, $89
    ldh [rLCDC], a
    ld d, $ff
    call LoadFontLower
    ld hl, TitleCreditsText
    call PrintString
    ld a, $89
    ldh [rLCDC], a
.NegotiateTwoPlayer:  ; 2P start: send $F0
    xor a, a
    ld [wLinkRxByte], a
    ld a, $10
    ld [$cd60], a
    ld a, $03
    ld [wAreaId], a
    xor a, a
    ld hl, $cd61
    ld c, $0f
.L_03_7224:
    ld [hl+], a
    dec c
    jr nz, .L_03_7224
    ld hl, wScoreEntry
    ld [hl+], a
    ld [hl+], a
    ld [hl+], a
    inc l
    inc l
    inc l
    ld [hl+], a
    ld [hl+], a
    ld [hl+], a
    di
    ld a, $f0
    ld [wLinkRxRearm], a
    ldh [rSB], a
    ld a, [wLinkRole]
    ldh [rSC], a
    ei
    ld hl, rIE
.L_03_7245:
    ld a, [wLinkRxByte]
    cp a, $f1
    jr z, .NegotiateAck
    cp a, $f0
    jr z, .NegotiateAck
    dec l
    jr nz, .L_03_7245
    dec h
    jr nz, .L_03_7245
    di
    ld a, [wLinkRole]
    xor a, $01
    ld [wLinkRole], a
    ei
    jr .NegotiateTwoPlayer
.NegotiateAck:  ; send $F1 and wait for the partner's $F1 before the record swap
    ld hl, rIE
.L_03_7265:
    di
    ld a, $f1
    ldh [rSB], a
    ld a, [wLinkRole]
    ldh [rSC], a
    ei
    xor a, a
    ld [wLinkRxFlag], a
.L_03_7274:
    ld a, [wLinkRxFlag]
    or a, a
    jr nz, .NegotiateSwapRecords
    dec l
    jr nz, .L_03_7274
    dec h
    jr nz, .L_03_7274
.L_03_7280:
    jr .NegotiateTwoPlayer
.NegotiateSwapRecords:  ; exchange the 64-byte record ($d100<->$d140) and 3 initials ($d183<->$d189) via LinkExchangeRecordBytes
    ld a, [wLinkRxByte]
    cp a, $f1
    jr nz, .L_03_7265
    ldh [rLY], a
    ld hl, wPlayerRecord
    ld de, wPartnerRecord
    ld c, $40
    call LinkExchangeRecordBytes
    jr nz, .L_03_7280
    ld hl, $d183
    ld de, $d189
    ld c, $03
    call LinkExchangeRecordBytes
    jr nz, .L_03_7280
    ld hl, rIE
.L_03_72a8:
    di
    ld a, $f1
    ldh [rSB], a
    ld a, [wLinkRole]
    ldh [rSC], a
    ei
    xor a, a
    ld [wLinkRxFlag], a
.L_03_72b7:
    ld a, [wLinkRxFlag]
    or a, a
    jr nz, .NegotiateSetPositions
    dec l
    jr nz, .L_03_72b7
    dec h
    jr nz, .L_03_72b7
    jr .L_03_7280
.NegotiateSetPositions:  ; final $F1 ack
    ld a, [wLinkRxByte]
    cp a, $f1
    jr nz, .L_03_72a8
    ld a, $30
    ld [wSavedScx], a
    ld [wSavedScy], a
    ld a, $08
    ld [wPartnerStartX], a
    dec a
    ld [wPartnerStartY], a
    ld a, [wLinkRole]
    cp a, $80
    jr nz, .L_03_72f5
    ld a, $08
    ld [wSavedScx], a
    dec a
    ld [wSavedScy], a
    ld a, $30
    ld [wPartnerStartX], a
    ld [wPartnerStartY], a
.L_03_72f5:
    ld a, $e4
    ldh [rBGP], a
    call RestoreGameScreen
    call LcdOff
.L_03_72ff:
    ld a, [wSavedScx]
    ld d, a
    ld a, [wSavedScy]
    ld e, a
    ld a, [wLinkRole]
    cp a, $80
    jr nz, .L_03_7311
    ld de, D_03_4030
.L_03_7311:
    ld a, d
    ldh [rSCX], a
    ld a, e
    ldh [rSCY], a
    xor a, a
    ld [wAItemCooldown], a
    ld [wBItemCooldown], a
    ld [wBItemProjectile], a
    ld [wAItemProjectile], a
    ld [wPushTimer], a
    ld [wPlayerBlinkTimer], a
    ld [$d179], a
    ld [$d178], a
    ld [$d176], a
    ld [$d177], a
    ld [$d17c], a
    ld [$d17d], a
    ld a, $50
    ld [$c000], a
    ld [$c004], a
    ld [$c005], a
    ld a, $48
    ld [$c001], a
    ld a, $7c
    ld [$c002], a
    ld a, $7e
    ld [$c006], a
    ld a, $04
    ld [$c7e8], a
    ret
OamDmaRoutine::  ; copied to HRAM and run there: starts the OAM DMA from $C000 (di; ld a
    di
    ld a, $c0
    ldh [rDMA], a
    ld a, $28
.L_03_7363:
    dec a
    jr nz, .L_03_7363
    ei
    ret
LoadGameScreenTiles::  ; copy the 7 shared 64-byte tile blocks (3:$4bc0
    ld de, D_03_4bc0
    ld hl, $8000
    call WaitVBlankCopy64
    ld de, D_03_4d00
    ld hl, $8080
    call WaitVBlankCopy64
    ld de, D_03_4f80
    ld hl, $8180
    call WaitVBlankCopy64
    ld de, D_03_5600
    ld hl, $8240
    call WaitVBlankCopy64
    ld de, D_03_5080
    ld hl, $8280
    call WaitVBlankCopy64
    ld de, D_03_5700
    ld hl, $97c0
    call WaitVBlankCopy64
    ld de, D_03_5200
    ld hl, $8100
    jp WaitVBlankCopy64
StageRotatedTile::  ; copy 64 bytes HL->$d240 scratch
    push de
    push af
    ld c, $40
    ld de, wTileScratch
.L_03_73ae:
    ld a, [hl+]
    ld [de], a
    inc e
    dec c
    jr nz, .L_03_73ae
    ld c, $b0
    ld b, $08
    ld a, $80
.L_03_73ba:
    ldh [c], a
    rrca
    inc c
    dec b
    jr nz, .L_03_73ba
    pop af
    pop de
GenerateRotatedTile::  ; A = angle index into the wave table 3:$6449 ([A] and [A+$20] = rotation coefficients); rotate the 64-byte source at $d240 by signed multiply and write 64 bytes to DE
    push de
    and a, $7f
    ld b, a
    ld hl, SoundWaveTable
    add a, l
    ld l, a
    ld a, $00
    adc a, h
    ld h, a
    ld a, [hl]
    ld [$c530], a
    ld hl, SoundWaveTable
    ld a, b
    add a, $20
    and a, $7f
    add a, l
    ld l, a
    ld a, $00
    adc a, h
    ld h, a
    ld a, [hl]
    ld [$c531], a
    ld hl, wTileOut
    xor a, a
    ld c, $40
.L_03_73eb:
    ld [hl+], a
    dec c
    jr nz, .L_03_73eb
    ld bc, $0080
    ld a, $f1
    ld [$c52e], a
    ld [$c52d], a
.L_03_73fa:
    ld [$c52d], a
    push bc
    ld c, a
    ld a, [$c531]
    call MultiplySigned8
    ld e, l
    ld d, h
    ld a, [$c52e]
    ld c, a
    ld a, [$c530]
    call MultiplySigned8
    ld a, e
    sub a, l
    ld l, a
    ld a, d
    sbc a, h
    add a, $04
    ld h, a
    ld a, l
    rla
    ld a, h
    rla
    cp a, $10
    jr nc, .L_03_7477
    push af
    ld a, [$c52d]
    ld c, a
    ld a, [$c530]
    call MultiplySigned8
    ld e, l
    ld d, h
    ld a, [$c52e]
    ld c, a
    ld a, [$c531]
    call MultiplySigned8
    pop af
    or a, $b0
    ld c, a
    ld a, e
    add a, l
    ld l, a
    ld a, d
    adc a, h
    add a, $04
    ld h, a
    ld a, l
    rla
    ld a, h
    rla
    cp a, $10
    jr nc, .L_03_7477
    ld h, $d2
    rlca
    bit 3, c
    jr z, .L_03_7457
    res 3, c
    add a, $20
.L_03_7457:
    add a, $40
    ld l, a
    ldh a, [c]
    and a, [hl]
    ld d, a
    inc l
    ldh a, [c]
    and a, [hl]
    ld e, a
    or a, d
    jr z, .L_03_7477
    pop bc
    ld l, b
    ld a, d
    or a, a
    jr z, .L_03_746d
    ld a, [hl]
    or a, c
    ld [hl], a
.L_03_746d:
    ld a, e
    or a, a
    jr z, .L_03_7478
    inc l
    ld a, [hl]
    or a, c
    ld [hl], a
    jr .L_03_7478
.L_03_7477:
    pop bc
.L_03_7478:
    rrc c
    jr nc, .L_03_748a
    ld a, b
    xor a, $20
    bit 5, b
    jr z, .L_03_7489
    inc a
    inc a
    cp a, $20
    jr z, .L_03_74a1
.L_03_7489:
    ld b, a
.L_03_748a:
    ld a, [$c52d]
    add a, $02
    cp a, $11
    jp nz, .L_03_73fa
    ld a, [$c52e]
    add a, $02
    ld [$c52e], a
    ld a, $f1
    jp .L_03_73fa
.L_03_74a1:
    pop hl
    ld de, wTileOut
    jp WaitVBlankCopy64
LoadTileWithRotations::  ; copy 64 bytes HL->DE then three rotated variants (angles $10/$20/$30) at DE+$40/+$80/+$c0
    push de
    push hl
    call WaitVBlankCopy64
    pop de
    pop hl
    ld a, e
    add a, $40
    ld e, a
    ld a, $00
    adc a, d
    ld d, a
    ld a, $10
    push de
    call StageRotatedTile
    pop de
    ld a, e
    add a, $40
    ld e, a
    ld a, $00
    adc a, d
    ld d, a
    push de
    ld a, $20
    call GenerateRotatedTile
    pop de
    ld a, e
    add a, $40
    ld e, a
    ld a, $00
    adc a, d
    ld d, a
    ld a, $30
    jp GenerateRotatedTile
LoadSaveRam::  ; enable MBC2 RAM
    ld a, $0a
    ld de, RstReset
    ld [de], a
    ld c, e
    ld hl, $a000
.L_03_74e4:
    call ReadSaveNibblePair
    ld a, b
    xor a, d
    rlca
    ld d, a
    ld a, b
    add a, e
    ld e, a
    ld a, b
    ld b, $d1
    ld [bc], a
    inc c
    ld a, c
    cp a, $fe
    jr nz, .L_03_74e4
    call ReadSaveNibblePair
    cp a, d
    jr nz, .L_03_7502
    call ReadSaveNibblePair
    cp a, e
.L_03_7502:
    push af
    xor a, a
    ld [$0000], a
    pop af
    ret
ReadSaveNibblePair::  ; B = byte rebuilt from the two nibbles at [HL+] (low nibble first)
    ld a, [hl+]
    and a, $0f
    ld b, a
    ld a, [hl+]
    and a, $0f
    swap a
    or a, b
    ld b, a
    ret
TitleContinueMenu::  ; 'Journey Onward / Begin a New Game' cursor at $9c86/$9cc6; any press toggles
    ld a, $8f
    ldh [rLCDC], a
    ld d, $ff
    call LoadFontLower
    ld hl, D_03_7b1f
    call PrintString
    ld a, $8f
    ldh [rLCDC], a
    call WaitJoyRelease
    ld hl, $9c86
.L_03_752e:
    call WaitLY145
    ld a, $0a
    ld [hl], a
    push hl
.L_03_7535:
    call ReadJoypad
    ldh a, [hJoyEdge]
    or a, a
    jr z, .L_03_7535
    bit 3, a
    jr nz, .L_03_754d
    call WaitLY145
    pop hl
    xor a, a
    ld [hl], a
    ld a, l
    xor a, $40
    ld l, a
    jr .L_03_752e
.L_03_754d:
    call RestoreGameScreen
    pop hl
    ld a, l
    and a, $40
    ret
StartNewGame::  ; init the player record for a new game
    ld a, [wTwoPlayer]
    or a, a
    jr nz, .L_03_7568
    call CopyCurrentScoreTo1P
    ld hl, wHighScores1P
    call SortHighScores
    ld a, $30
    jr .L_03_7569
.L_03_7568:
    xor a, a
.L_03_7569:
    ld [wGold], a
    ld a, $02
    ld [wAreaId], a
    ld a, $20
    ld [wSfxQueuedId], a
    xor a, a
    ld [wRuneFlags], a
    ld [wAreaSet], a
    ld [$d1f4], a
    ld hl, wScoreEntry
    ld [hl+], a
    ld [hl+], a
    ld [hl+], a
    ld c, $20
    ld hl, wPartnerRecord
.L_03_758b:
    ld [hl+], a
    dec c
    jr nz, .L_03_758b
    ld hl, wPlayerRecord
    ld c, $1f
    dec a
.L_03_7595:
    ld [hl+], a
    dec c
    jr nz, .L_03_7595
    ld [wBItem], a
    ld [wReturnArea], a
    ld a, $36
    ld [$d11f], a
    ld a, $80
    ld [wPartnerRecord], a
    ld a, $02
    ld [wDungeonArea], a
    ld a, $52
    ld [wDungeonCell], a
    ld a, $50
    ld [wSavedScy], a
    ld a, $20
    ld [wSavedScx], a
    ld a, [wTwoPlayer]
    or a, a
    jr z, .L_03_75d5
    ld a, $03
    ld [wAreaId], a
    ld a, $ff
    ld [wReturnArea], a
    ld a, $30
    ld [wSavedScx], a
    ld [wSavedScy], a
.L_03_75d5:
    ld a, [wLinkRole]
    cp a, $80
    jr nz, .L_03_75e5
    ld a, $08
    ld [wSavedScx], a
    dec a
    ld [wSavedScy], a
.L_03_75e5:
    call SelectChampion
    ld a, [wChampion]
    or a, a
    jr nz, .L_03_7602
    ld a, $34
    ld [wBItem], a
    ld hl, rNR24
    push hl
    ld hl, $1515
    ld de, $1827
    ld bc, $2f40
    jr .L_03_7633
.L_03_7602:
    dec a
    jr nz, .L_03_7614
    ld hl, rSB
    push hl
    ld hl, $1218
    ld de, $151f
    ld bc, $2780
    jr .L_03_7633
.L_03_7614:
    dec a
    jr nz, .L_03_7626
    ld hl, $0b1a
    push hl
    ld hl, $1812
    ld de, $122f
    ld bc, $1f01
    jr .L_03_7633
.L_03_7626:
    ld hl, rIF
    push hl
    ld hl, $1515
    ld de, $1527
    ld bc, $2740
.L_03_7633:
    ld a, h
    ld [wStrength], a
    ld a, l
    ld [wDexterity], a
    pop hl
    ld a, d
    ld [wIntelligence], a
    ld a, e
    ld [wHpMax], a
    ld [wHp], a
    ld a, b
    ld [wMpMax], a
    ld [wMp], a
    ld a, c
    ld [wMoveSpeed], a
    ld a, h
    ld [wArmor], a
    ld a, l
    ld [wAItem], a
    ld de, D_03_4e00
    ld hl, $8800
    call WaitVBlankCopy64
    ld a, $8f
    ldh [rLCDC], a
    ld d, $ff
    call LoadFontLower
    ld hl, D_03_7b42
    call PrintString
    ld hl, $d183
    ld de, $9d0c
    ld c, $03
.L_03_767a:
    ld a, [hl]
    bit 7, a
    jr nz, .L_03_7682
    or a, a
    jr nz, .L_03_7685
.L_03_7682:
    ld a, $41
    ld [hl], a
.L_03_7685:
    push af
    call ClearInitialsCursor
    pop af
    call PutCharTile
    inc l
    dec c
    jr nz, .L_03_767a
    ld l, $83
    ld e, $0c
    ld a, $8f
    ldh [rLCDC], a
    call WaitJoyRelease
    xor a, a
    ldh [hBitBuffer], a
    ld c, $0a
.L_03_76a1:
    call BlinkInitialsCursor
    jr .L_03_76b4
.L_03_76a6:
    ldh a, [$ff90]
    cp a, $1f
    jr nz, .L_03_76a1
    dec a
    ldh [$ff90], a
    call BlinkCursorFrames
    jr .L_03_76a1
.L_03_76b4:
    push hl
    push de
    push bc
    call ReadJoypad
    pop bc
    pop de
    pop hl
    ldh a, [hJoyHeld]
    or a, a
    jr z, .L_03_76a6
    bit 3, a
    jp nz, .L_03_776d
    ld b, a
    and a, $03
    rrca
    rrca
    or a, b
    ldh [hJoyHeld], a
    and a, $c0
    jr z, .L_03_76f1
    ld b, a
    ldh a, [hBitBuffer]
    cp a, b
    jr z, .L_03_76e2
    ld a, b
    ldh [hBitBuffer], a
    ld a, $1f
    ldh [$ff90], a
    jr .L_03_76ee
.L_03_76e2:
    ldh a, [$ff90]
    sub a, $08
    jr z, .L_03_76ee
    bit 7, a
    jr nz, .L_03_76ee
    ldh [$ff90], a
.L_03_76ee:
    ld a, b
    jr .L_03_76f6
.L_03_76f1:
    xor a, a
    ldh [hBitBuffer], a
    ldh a, [hJoyEdge]
.L_03_76f6:
    rlca
    jr nc, .L_03_7713
    call ClearInitialsCursor
    ld a, [hl]
    inc a
    cp a, $5b
    jr nz, .L_03_7704
    ld a, $61
.L_03_7704:
    cp a, $7b
    jr nz, .L_03_770a
    ld a, $20
.L_03_770a:
    cp a, $21
    jr nz, .L_03_7710
    ld a, $41
.L_03_7710:
    ld [hl], a
    jr .L_03_7741
.L_03_7713:
    rlca
    jr nc, .L_03_772f
    call ClearInitialsCursor
    ld a, [hl]
    dec a
    cp a, $1f
    jr nz, .L_03_7721
    ld a, $7a
.L_03_7721:
    cp a, $40
    jr nz, .L_03_7727
    ld a, $20
.L_03_7727:
    cp a, $60
    jr nz, .L_03_772d
    ld a, $5a
.L_03_772d:
    jr .L_03_7710
.L_03_772f:
    rlca
    jr nc, .L_03_775a
    call ClearInitialsCursor
    ld a, e
    dec l
    dec a
    cp a, $0b
    jr nz, .L_03_7740
    ld l, $85
    ld a, $0e
.L_03_7740:
    ld e, a
.L_03_7741:
    call WaitLY145
    ld a, [hl]
    call PutCharTile
    dec e
.L_03_7749:
    ldh a, [hJoyHeld]
    and a, $c0
    jr z, .L_03_7757
    ldh a, [$ff90]
    or a, a
    jr z, .L_03_7757
    call BlinkCursorFrames
.L_03_7757:
    jp .L_03_76a1
.L_03_775a:
    rlca
    jr nc, .L_03_7749
    call ClearInitialsCursor
    ld a, e
    inc l
    inc a
    cp a, $0f
    jr nz, .L_03_7740
    ld l, $83
    ld a, $0c
    jr .L_03_7740
.L_03_776d:
    call RestoreGameScreen
    ld a, [wTwoPlayer]
    or a, a
    call z, SelectDifficulty
    ld a, $8f
    ldh [rLCDC], a
    ld d, $ff
    call LoadFontLower
    ld hl, D_03_7e53
    call PrintString
    ld a, $8d
    ldh [rLCDC], a
    call WaitJoyRelease
    call WaitJoyPress
    jp RestoreGameScreen
ClearInitialsCursor::  ; wait LY 145 then clear the cursor tile at DE+$20
    call WaitLY145
    set 5, e
    xor a, a
    ld [de], a
    res 5, e
    ret
MultiplySigned8::  ; HL = A * C signed 8x8->16 (negates operands
    ld h, a
    xor a, c
    push af
    bit 7, h
    jr z, .L_03_77a8
    ld a, h
    cpl
    inc a
    ld h, a
.L_03_77a8:
    bit 7, c
    jr z, .L_03_77b0
    ld a, c
    cpl
    inc a
    ld c, a
.L_03_77b0:
    xor a, a
    sla h
    sla h
    jr nc, .L_03_77bb
    add a, c
    jr nc, .L_03_77bb
    inc h
.L_03_77bb:
    add a, a
    rl h
    jr nc, .L_03_77c4
    add a, c
    jr nc, .L_03_77c4
    inc h
.L_03_77c4:
    add a, a
    rl h
    jr nc, .L_03_77cd
    add a, c
    jr nc, .L_03_77cd
    inc h
.L_03_77cd:
    add a, a
    rl h
    jr nc, .L_03_77d6
    add a, c
    jr nc, .L_03_77d6
    inc h
.L_03_77d6:
    add a, a
    rl h
    jr nc, .L_03_77df
    add a, c
    jr nc, .L_03_77df
    inc h
.L_03_77df:
    add a, a
    rl h
    jr nc, .L_03_77e8
    add a, c
    jr nc, .L_03_77e8
    inc h
.L_03_77e8:
    add a, a
    rl h
    jr nc, .L_03_77f1
    add a, c
    jr nc, .L_03_77f1
    inc h
.L_03_77f1:
    ld l, a
    pop af
    rla
    jr nc, .L_03_7800
    ld a, l
    cpl
    ld l, a
    ld a, h
    cpl
    ld h, a
    inc l
    jr nz, .L_03_7800
    inc h
.L_03_7800:
    ret
SortHighScores::  ; bubble-sort 8 entries of 6 bytes at HL descending by the first 3 bytes (the BCD score); restarts until no swap
    ld c, $00
    push hl
    ld d, h
    ld e, $07
.L_03_7807:
    push de
    ld a, l
    add a, $06
    ld e, a
    push hl
    push de
    ld b, $03
.L_03_7810:
    ld a, [de]
    cp a, [hl]
    jr c, .L_03_781f
    jr nz, .L_03_781b
    inc e
    inc l
    dec b
    jr nz, .L_03_7810
.L_03_781b:
    pop de
    pop hl
    jr .L_03_7831
.L_03_781f:
    pop de
    pop hl
    push hl
    ld b, $06
.L_03_7824:
    ld a, [de]
    ld c, a
    ld a, [hl]
    ld [de], a
    ld a, c
    ld [hl+], a
    inc e
    dec b
    jr nz, .L_03_7824
    pop hl
    ld c, $01
.L_03_7831:
    pop de
    ld a, l
    add a, $06
    ld l, a
    dec e
    jr nz, .L_03_7807
    pop hl
    ld a, c
    or a, a
    ret z
    jr SortHighScores
CopyCurrentScoreTo1P::  ; copy the 6-byte current score entry $d180 -> $d192
    ld hl, wScoreEntry
    ld de, wHighScores1P
CopySixBytes::  ; copy 6 bytes HL->DE
    ld c, $06
.L_03_7847:
    ld a, [hl+]
    ld [de], a
    inc e
    dec c
    jr nz, .L_03_7847
    ret
InitTwoPlayerRecord::  ; two-player only: reset inventory/HP/A-item/scroll/area for the partner record; returns Z in one-player
    ld a, [wTwoPlayer]
    or a, a
    ret z
    ld hl, wPlayerRecord
    ld c, $1f
    ld a, $ff
.L_03_785a:
    ld [hl+], a
    dec c
    jr nz, .L_03_785a
    ld [wBItem], a
    ld a, $36
    ld [$d11f], a
    call RestoreHpMp
    ld a, [wChampion]
    or a, a
    jr nz, .L_03_7878
    ld a, $34
    ld [wBItem], a
    ld a, $19
    jr .L_03_7888
.L_03_7878:
    dec a
    jr nz, .L_03_787f
    ld a, $01
    jr .L_03_7888
.L_03_787f:
    dec a
    jr nz, .L_03_7886
    ld a, $1a
    jr .L_03_7888
.L_03_7886:
    ld a, $0f
.L_03_7888:
    ld [wAItem], a
    ld a, $30
    ld [wSavedScx], a
    ld [wSavedScy], a
    ld a, $03
    ld [wAreaId], a
    ld a, $ff
    ld [wReturnArea], a
    ld a, [wLinkRole]
    cp a, $80
    ret nz
    ld a, $08
    ld [wSavedScx], a
    dec a
    ld [wSavedScy], a
    ret
LoadSaveOrClear::  ; load the save; if the checksum fails clear $d100-$d1ff; if valid but HP and $d121 are both 0 return A=$ff (dead save)
    call LoadSaveRam
    push af
    jr nz, .L_03_78c1
    ld a, [wHp]
    ld e, a
    ld a, [wStrength]
    or a, e
    jr nz, .L_03_78c9
    pop af
    or a, $ff
    ret
.L_03_78c1:
    ld hl, wPlayerRecord
    xor a, a
.L_03_78c5:
    ld [hl], a
    inc l
    jr nz, .L_03_78c5
.L_03_78c9:
    pop af
    ret
BlinkCursorFrames::  ; wait A frames while blinking the initials cursor (calls BlinkInitialsCursor each frame)
    push af
    call BlinkInitialsCursor
    pop af
    dec a
    jr nz, BlinkCursorFrames
    ret
BlinkInitialsCursor::  ; C = frame counter; every 10 frames toggle the cursor tile $0b at DE+$20 (one row below the initial at DE)
    call WaitLY145
    dec c
    ret nz
    set 5, e
    ld a, [de]
    xor a, $0b
    ld [de], a
    res 5, e
    ld c, $0a
    ret
PrintScoreAndInitials::  ; print the 4-digit BCD score + a trailing '0' then the 3 initials at DE (high-score row)
    call PrintBcd4
    ld a, $30
    call PutCharTile
    inc e
    inc e
    inc e
    jp PrintInitials
SelectChampion::  ; champion select: 4 portraits + description; A/Select/Right/Down = next
    ld a, $a8
    ldh [rOBP0], a
    ld a, $8f
    ldh [rLCDC], a
    ld d, $ff
    call LoadFontLower
    ld a, $04
    ldh [hBitBuffer], a
    ld de, $9ce5
    ld hl, D_03_7c06
    call PrintString
    call LoadChampionSelectGfx
    ld a, $10
    ld hl, $9c45
    call DrawPortraitBlock
    ld hl, $9c49
    call DrawPortraitBlock
    ld hl, $9c4e
    call DrawPortraitBlock
    ld a, $80
    ld hl, $9c53
    call DrawPortraitBlock
    ld hl, $9800
    ld de, $9c00
    ld c, $04
.L_03_7933:
    ld a, [de]
    ld [hl+], a
    inc e
    jr nz, .L_03_7933
    inc d
    dec c
    jr nz, .L_03_7933
    ld hl, D_03_7be6
    ld de, $c000
    ld c, $20
.L_03_7944:
    ld a, [hl+]
    ld [de], a
    inc e
    dec c
    jr nz, .L_03_7944
    ld a, $03
    ld [wChampion], a
    call SetChampionCursor
    ld a, $8f
    ldh [rLCDC], a
    call WaitJoyRelease
.L_03_7959:
    call WaitLY145
    call $ff80
.L_03_795f:
    call ReadJoypad
    ldh a, [hJoyEdge]
    or a, a
    jr z, .L_03_795f
    ld b, a
    and a, $95
    jr z, .L_03_7982
    ld a, [wChampion]
    inc a
.L_03_7970:
    and a, $03
    ld [wChampion], a
    push af
    call SetChampionCursor
    pop af
    inc a
    ldh [hBitBuffer], a
    call RedrawChampionText
    jr .L_03_7959
.L_03_7982:
    ld a, b
    and a, $62
    jr z, .L_03_798d
    ld a, [wChampion]
    dec a
    jr .L_03_7970
.L_03_798d:
    ld hl, $c000
    xor a, a
.L_03_7991:
    ld [hl], a
    inc l
    jr nz, .L_03_7991
    ld a, $e4
    ldh [rOBP0], a
    ret
RedrawChampionText::  ; clear the 5 description lines at $9ce5 and reprint D_03_7c06 for the highlighted champion
    call LcdOff
    ld hl, $9ce5
    ld c, $05
.L_03_79a2:
    ld e, $02
    call WaitLY145
.L_03_79a7:
    ld b, $12
    xor a, a
.L_03_79aa:
    ld [hl+], a
    dec b
    jr nz, .L_03_79aa
    ld a, l
    add a, $0e
    ld l, a
    ld a, $00
    adc a, h
    ld h, a
    dec e
    jr nz, .L_03_79a7
    dec c
    jr nz, .L_03_79a2
    ld hl, D_03_7c06
    ld de, $9ce5
    call PrintString
    ld a, $8f
    ldh [rLCDC], a
    ret
DrawPortraitBlock::  ; write a 4x4 block of tiles A..A+15 at HL
    ld c, $04
    ld de, $0020
.L_03_79cf:
    ld b, $04
    push hl
.L_03_79d2:
    ld [hl+], a
    inc a
    dec b
    jr nz, .L_03_79d2
    pop hl
    add hl, de
    dec c
    jr nz, .L_03_79cf
    ret
SetChampionCursor::  ; position the champion-select OAM sprites/cursor from D_03_7be2[wChampion] and the pattern at D_03_7be7
    ld hl, D_03_7be2
    ld d, $00
    ld e, a
    add hl, de
    ld a, [hl]
    ld b, a
    ld hl, $c001
    ld de, D_03_7be7
    ld c, $08
.L_03_79ee:
    ld a, [de]
    add a, b
    ld [hl+], a
    inc de
    inc de
    inc de
    inc de
    inc l
    inc l
    inc l
    dec c
    jr nz, .L_03_79ee
    ret
UnusedScrollUp::  ; unused: scroll SCY up 80 steps with delays then LCD off (no callers)
    ld a, $91
    ldh [rLCDC], a
    ld c, $50
.L_03_7a02:
    ldh a, [rSCY]
    inc a
    ldh [rSCY], a
    ld b, $14
.L_03_7a09:
    call Delay256
    dec b
    jr nz, .L_03_7a09
    dec c
    jr nz, .L_03_7a02
LcdOffLocal::  ; if the LCD is on wait for LY 145 then clear rLCDC (bank-3 copy of LcdOff)
    ldh a, [rLCDC]
    or a, a
    jr z, .L_03_7a20
.L_03_7a17:
    ldh a, [rLY]
    cp a, $91
    jr nz, .L_03_7a17
    xor a, a
    ldh [rLCDC], a
.L_03_7a20:
    ret
UnusedScrollLeft::  ; unused: scroll SCX left 112 steps with delays then LCD off (no callers)
    ld a, $91
    ldh [rLCDC], a
    ld c, $70
.L_03_7a27:
    ldh a, [rSCX]
    dec a
    ldh [rSCX], a
    ld b, $14
.L_03_7a2e:
    call Delay256
    dec b
    jr nz, .L_03_7a2e
    dec c
    jr nz, .L_03_7a27
    jp LcdOffLocal
LinkAcceptBootPartner::  ; if a boot byte arrived (wLinkRxFlag!=0) set wTwoPlayer=$80 and wSfxMute=$80; A=flag
    ld a, [wTwoPlayer]
    or a, a
    ret nz
    ld a, [wLinkRxFlag]
    or a, a
    ret z
    ld a, $80
    ld [wTwoPlayer], a
    ld [wSfxMute], a
    ret
LinkBootHandshake::  ; send $FF internal-clock
    ld a, [wTwoPlayer]
    or a, a
    ret nz
    di
    ld a, $ff
    ldh [rSB], a
    ld a, $81
    ldh [rSC], a
    ld [wLinkRole], a
    ei
    ld hl, $00c8
.L_03_7a62:
    ld a, [wLinkRxByte]
    cp a, $40
    jr z, .L_03_7a7f
    dec l
    jr nz, .L_03_7a62
    dec h
    jr nz, .L_03_7a62
    di
    xor a, a
    ld [wLinkRxFlag], a
    ld a, $40
    ldh [rSB], a
    ld a, $80
    ldh [rSC], a
    ei
    xor a, a
    ret
.L_03_7a7f:
    xor a, a
    di
    ld [wLinkRxFlag], a
    ld a, $80
    ld [wLinkRole], a
    ld [wTwoPlayer], a
    ld [wSfxMute], a
    ei
    ret
SelectDifficulty::  ; 'Select Difficulty' Easy/Medium/Hard cursor; Down/B/Select/Right = next
    ld a, $8f
    ldh [rLCDC], a
    ld d, $ff
    call LoadFontLower
    ld hl, D_03_7f31
    call PrintString
    ld a, $8d
    ldh [rLCDC], a
    call WaitJoyRelease
    ld hl, $9d2a
    ld c, $01
.L_03_7aac:
    call WaitLY145
    ld a, $0a
    ld [hl], a
    ld a, c
    ld [wDifficulty], a
    push bc
    push hl
.L_03_7ab8:
    call ReadJoypad
    ldh a, [hJoyEdge]
    or a, a
    jr z, .L_03_7ab8
    pop hl
    pop bc
    ld b, a
    and a, $08
    jp nz, RestoreGameScreen
    call WaitLY145
    xor a, a
    ld [hl], a
    ld a, b
    and a, $96
    jr nz, .L_03_7ae2
    ld a, c
    or a, a
    jr nz, .L_03_7adb
    ld c, $03
    ld hl, $9d6a
.L_03_7adb:
    dec c
    ld de, $ffe0
    add hl, de
    jr .L_03_7aac
.L_03_7ae2:
    inc c
    ld de, $0020
    add hl, de
    ld a, c
    cp a, $03
    jr nz, .L_03_7aac
    ld c, $00
    ld hl, $9d0a
    jr .L_03_7aac
LinkExchangeRecordBytes::  ; send C bytes from HL and receive C into DE one serial byte each (2000-poll timeout); A=$FF on timeout
    di
    ld a, [hl+]
    ldh [rSB], a
    ld a, [wLinkRole]
    ldh [rSC], a
    ei
    xor a, a
    ld [wLinkRxFlag], a
    push bc
    ld bc, $07d0
.L_03_7b05:
    ld a, [wLinkRxFlag]
    or a, a
    jr nz, .L_03_7b15
    dec c
    jr nz, .L_03_7b05
    dec b
    jr nz, .L_03_7b05
    pop bc
    or a, $ff
    ret
.L_03_7b15:
    pop bc
    ld a, [wLinkRxByte]
    ld [de], a
    inc e
    dec c
    jr nz, LinkExchangeRecordBytes
    ret
D_03_7b1f::
    INCBIN "assets/bank_03/7b1f.bin"
D_03_7b42::
    INCBIN "assets/bank_03/7b42.bin"
D_03_7b7f::
    INCBIN "assets/bank_03/7b7f.bin"
D_03_7b9a::
    INCBIN "assets/bank_03/7b9a.bin"
D_03_7bb5::
    INCBIN "assets/bank_03/7bb5.bin"
D_03_7be2::
    INCBIN "assets/bank_03/7be2.bin"
D_03_7be6::
    INCBIN "assets/bank_03/7be6.bin"
D_03_7be7::
    INCBIN "assets/bank_03/7be7.bin"
D_03_7c06::
    INCBIN "assets/bank_03/7c06.bin"
D_03_7e53::
    INCBIN "assets/bank_03/7e53.bin"
TitleCreditsText::  ; the FCI/Origin/Pony Canyon title credits string (screenshot at frame 300)
    INCBIN "assets/bank_03/7f22_TitleCreditsText.bin"
D_03_7f31::
    INCBIN "assets/bank_03/7f31.bin"
