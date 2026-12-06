INCLUDE "src/hardware.inc"
INCLUDE "src/constants.inc"

SECTION "bank02", ROMX[$4000], BANK[2]

LcdBlinkLoop::  ; NOT sound: toggle LCDC bit0 then Delay256 x256
    ldh a, [rLCDC]
    xor a, $01
    ldh [rLCDC], a
    ld c, $ff
.L_02_4008:
    call Delay256
    dec c
    jr nz, .L_02_4008
    jr z, LcdBlinkLoop
PlayMusicSaveRegs::  ; A = song id; push hl/bc/de then call StartMusic (2:4151) and restore; target of bank-0 PlayMusic trampoline 0:042e
    push hl
    push bc
    push de
    call StartMusic
    pop de
    pop bc
    pop hl
    ret
UpdateSound::  ; per-frame sound update (hooked via 0:0720); reset if wSoundStatus bit7; two-player plays sfx $25; start queued sfx/music; tick channels; jump UpdateSoundHardware
    ld a, [wSoundStatus]
    bit 7, a
    jp nz, .resetAll
    ld a, [wTwoPlayer]
    or a, a
    jr z, .L_02_403f
    ld a, [wSfxCurrentId]
    cp a, $25
    jr z, .L_02_403f
    ld a, $25
    call StartSfx
    ld a, $c8
.L_02_4036:
    push af
    call UpdateSound
    pop af
    dec a
    jr nz, .L_02_4036
    ret
.L_02_403f:
    ld hl, wSoundChannelFlags
    ld b, $08
.L_02_4044:
    ld a, [hl]
    and a, $fd
    ld [hl+], a
    dec b
    jr nz, .L_02_4044
    ld a, [wSfxCurrentId]
    cp a, $ff
    jr z, .L_02_405e
    bit 7, a
    call nz, StartSfx
    ld a, [wSoundStatus]
    bit 0, a
    jr nz, .L_02_4066
.L_02_405e:
    ld a, [wSoundActiveChannels]
    and a, $f0
    ld [wSoundActiveChannels], a
.L_02_4066:
    ld a, [wMusicCurrentId]
    bit 7, a
    call nz, StartMusic
    ld a, [wSoundStatus]
    bit 1, a
    jr nz, .L_02_407d
    ld a, [wSoundActiveChannels]
    and a, $0f
    ld [wSoundActiveChannels], a
.L_02_407d:
    ld c, $08
    ld a, [wSoundActiveChannels]
.L_02_4082:
    rra
    push bc
    push af
    jr nc, .L_02_408a
    call TickChannelTimers
.L_02_408a:
    pop af
    pop bc
    dec c
    jr nz, .L_02_4082
    jp UpdateSoundHardware
.resetAll:  ; local in UpdateSound: silence NR14/24/30/44; clear channel state; NR50=$77 NR51=$bb NR52=$8b; clear sfx id; reset request acknowledged
    di
    xor a, a
    ld [wNoiseMode], a
    ldh [rNR14], a
    ldh [rNR24], a
    ldh [rNR30], a
    ldh [rNR44], a
    ldh [hMusicPriority], a
    ldh [$ffe4], a
    ldh [$ffe5], a
    ldh [$ffe6], a
    ldh [hSoundPanning], a
    ld [wSoundActiveChannels], a
    dec a
    ld [wSfxCurrentId], a
    ld a, $77
    ldh [rNR50], a
    ld [wSoundMasterVolume], a
    ld a, $bb
    ldh [rNR51], a
    ld a, $8b
    ldh [rNR52], a
    ld hl, wSoundTranspose
    ld b, $10
    xor a, a
.L_02_40c5:
    ld [hl+], a
    dec b
    jr nz, .L_02_40c5
    ei
    ld a, [wSoundStatus]
    res 7, a
    ld [wSoundStatus], a
    ret
StartSfx::  ; A = sfx id; look up SoundIdTable; queue id at $d1f5; ids $23/$25/$27 bypass queue; $c7ea != 0 mutes; load sfx channel pointers; probed a=01
    ld b, a
    cp a, $25
    jr z, .L_02_40e8
    cp a, $27
    jr z, .L_02_40e3
    cp a, $23
    jr z, .L_02_40e3
    ld [wSfxQueuedId], a
.L_02_40e3:
    ld a, [wSfxMute]
    or a, a
    ret nz
.L_02_40e8:
    ld a, b
    and a, $7f
    ld [wSfxCurrentId], a
    ld l, a
    ld h, $00
    ld c, a
    ld b, h
    add hl, hl
    add hl, hl
    add hl, hl
    add hl, bc
    ld bc, $4d25
    add hl, bc
    ld de, wSfxChannels
    ld b, $04
    ld c, $00
.L_02_4102:
    ld a, [hl+]
    ld [de], a
    inc de
    ld a, [hl+]
    ld [de], a
    inc de
    cp a, $ff
    rl c
    inc de
    inc de
    dec b
    jr nz, .L_02_4102
    ld b, $04
    ld hl, $ffcf
    ld de, $ffd7
    ld a, $00
.L_02_411b:
    ld [hl], $01
    inc hl
    ld [de], a
    inc de
    dec b
    jr nz, .L_02_411b
    ld hl, $ffdf
    xor a, a
    ld [hl+], a
    ld [hl+], a
    ld [hl+], a
    ld [hl+], a
    ld a, [wSoundActiveChannels]
    and a, $f0
    or a, c
    ld [wSoundActiveChannels], a
    ld c, $08
    ld b, $04
.L_02_4138:
    rra
    jr nc, .L_02_4142
    push af
    push bc
    call FetchSoundPointer
    pop bc
    pop af
.L_02_4142:
    dec c
    dec b
    jr nz, .L_02_4138
    ld hl, $ce80
    ld b, $08
    xor a, a
.L_02_414c:
    ld [hl+], a
    dec b
    jr nz, .L_02_414c
    ret
StartMusic::  ; A = song id (masked $7f); look up SoundIdTable; per-channel priority check vs $ffe3-$ffe6; load music channel pointers and start them; probed a=00
    and a, $7f
    ld [wMusicCurrentId], a
    ld l, a
    ld h, $00
    ld c, a
    ld b, h
    add hl, hl
    add hl, hl
    add hl, hl
    add hl, bc
    ld bc, $4d24
    add hl, bc
    ld a, [hl+]
    ldh [$ffc0], a
    ld de, wMusicChannels
    ld b, $04
    ld c, $00
.L_02_416d:
    push hl
    ld a, b
    add a, $e2
    ld l, a
    ld a, $ff
    adc a, $00
    ld h, a
    ldh a, [$ffc0]
    cp a, [hl]
    jr nc, .L_02_4185
    pop hl
.L_02_417d:
    inc de
    inc de
    inc hl
    inc hl
    sla c
    jr .L_02_41a2
.L_02_4185:
    pop hl
    inc hl
    ld a, [hl-]
    cp a, $ff
    jr nc, .L_02_417d
    rl c
    ld a, [hl+]
    ld [de], a
    inc de
    ld a, [hl+]
    ld [de], a
    inc de
    push hl
    ld a, b
    add a, $e2
    ld l, a
    ld a, $ff
    adc a, $00
    ld h, a
    ldh a, [$ffc0]
    ld [hl], a
    pop hl
.L_02_41a2:
    inc de
    inc de
    dec b
    jr nz, .L_02_416d
    ld a, c
    ldh [$ffc0], a
    ld b, $04
    ld hl, $ffce
    ld de, $ffd6
    ld a, $00
.L_02_41b4:
    srl c
    jr nc, .L_02_41bb
    ld [hl], $01
    ld [de], a
.L_02_41bb:
    dec hl
    dec de
    dec b
    jr nz, .L_02_41b4
    ld hl, $ffde
    ld b, $04
    ldh a, [$ffc0]
.L_02_41c7:
    rra
    jr nc, .L_02_41cc
    ld [hl], $00
.L_02_41cc:
    dec hl
    dec b
    jr nz, .L_02_41c7
    ldh a, [$ffc0]
    swap a
    ld c, a
    ld a, [wSoundActiveChannels]
    or a, c
    ld [wSoundActiveChannels], a
    ld c, $04
    ldh a, [$ffc0]
.L_02_41e0:
    rra
    jr nc, .L_02_41ea
    push af
    push bc
    call FetchSoundPointer
    pop bc
    pop af
.L_02_41ea:
    dec c
    jr nz, .L_02_41e0
    ret
FetchSoundPointer::  ; c = channel 1-8; fetch next opcode-stream pointer from the channel's pointer array; carry = loaded; clear = end marker ($ffXX: $80 loop / $00-$7f chain id / else stop)
    ld a, c
    add a, a
    add a, $6e
    ld l, a
    ld a, $c8
    adc a, $00
    ld h, a
    xor a, a
    ld [hl+], a
    ld [hl+], a
    ld a, c
    add a, a
    add a, a
    add a, $fc
    ld l, a
    ld a, $c7
    adc a, $00
    ld h, a
    push hl
    ld a, [hl+]
    ld e, a
    ld a, [hl+]
    ld d, a
    ld a, [de]
    inc de
    ld b, a
    ld a, [de]
    inc de
    pop hl
    ld [hl], e
    inc hl
    ld [hl], d
    inc hl
    ld d, a
    cp a, $ff
    jr z, .L_02_421f
    ld [hl], b
    inc hl
    ld [hl], a
    scf
    ret
.L_02_421f:
    ld a, c
    cp a, $05
    jr c, .L_02_4242
    ld a, b
    cp a, $80
    jr nz, .L_02_4233
    ld a, [wSfxCurrentId]
    or a, $80
    ld [wSfxCurrentId], a
    jr .L_02_427c
.L_02_4233:
    jr nc, .L_02_423c
    or a, $80
    ld [wSfxCurrentId], a
    jr .L_02_427c
.L_02_423c:
    ld a, d
    ld [wSfxCurrentId], a
    jr .L_02_427c
.L_02_4242:
    push bc
    ld a, c
    add a, $94
    ld l, a
    ld a, $42
    adc a, $00
    ld h, a
    xor a, a
    ld c, [hl]
    ldh [c], a
    inc c
    inc c
    ld a, $80
    ldh [c], a
    pop bc
    ld a, b
    cp a, $80
    jr nz, .L_02_4264
    ld a, [wMusicCurrentId]
    or a, $80
    ld [wMusicCurrentId], a
    jr .L_02_427c
.L_02_4264:
    jr nc, .L_02_426d
    or a, $80
    ld [wMusicCurrentId], a
    jr .L_02_427c
.L_02_426d:
    ld a, c
    sub a, $01
    xor a, $03
    add a, $e3
    ld l, a
    ld a, $ff
    adc a, $00
    ld h, a
    ld [hl], $00
.L_02_427c:
    ld a, c
    add a, $8c
    ld l, a
    ld a, $42
    adc a, $00
    ld h, a
    ld a, [wSoundActiveChannels]
    and a, [hl]
    ld [wSoundActiveChannels], a
    ret
SoundChannelBitMasks::  ; data 8 bytes $428d-$4294: 7f bf df ef f7 fb fd fe; AND to clear a channel's bit in wSoundActiveChannels
    INCBIN "assets/bank_02/428d_SoundChannelBitMasks.bin"
SoundChannelEnvelopeRegs::  ; data 4 bytes $4295-$4298: 12 17 1c 21 = NR12/NR22/NR32/NR42; used to silence a channel at music end (+2 = trigger reg)
    INCBIN "assets/bank_02/4295_SoundChannelEnvelopeRegs.bin"
SetChannelNote::  ; c = channel; $ffc8 = duration; $ffc9/$ffca = freq; add transpose ($c870) and instrument ($c860); store pitch block+4/+5; duration to $ffca+c; load instrument duty byte if flags bit1
    ld a, c
    add a, a
    add a, a
    add a, a
    add a, $1c
    ld l, a
    ld a, $c8
    adc a, $00
    ld h, a
    ld a, c
    add a, a
    add a, $6e
    ld e, a
    ld a, $c8
    adc a, $00
    ld d, a
    ld a, [de]
    ld b, a
    ldh a, [$ffc9]
    add a, b
    inc de
    ld [hl+], a
    ld a, [de]
    ld b, a
    ldh a, [$ffca]
    adc a, b
    and a, $0f
    ld b, a
    ld a, c
    add a, $5f
    ld e, a
    ld a, $c8
    adc a, $00
    ld d, a
    ld a, [de]
    swap a
    or a, b
    ld b, a
    ld [hl], a
    ld a, c
    add a, $ca
    ld l, a
    ld a, $ff
    adc a, $00
    ld h, a
    ldh a, [$ffc8]
    ld [hl], a
    ld a, c
    add a, $7f
    ld l, a
    ld a, $c8
    adc a, $00
    ld h, a
    bit 1, [hl]
    ret z
    ld a, c
    add a, a
    add a, a
    add a, a
    add a, $1e
    ld l, a
    ld a, $c8
    adc a, $00
    ld h, a
    ld a, b
    and a, $f0
    add a, $00
    ld e, a
    ld a, $ce
    adc a, $00
    ld d, a
    ld a, [de]
    ld [hl+], a
    xor a, a
    ld [hl], a
    ret
TickChannelTimers::  ; c = channel; decrement note duration ($ffca+c); if 0 fetch next command; else decrement envelope timer ($c868) and advance envelope index (pitch block+7)
    ld a, c
    add a, $7f
    ld e, a
    ld a, $c8
    adc a, $00
    ld d, a
    ld a, c
    add a, $ca
    ld l, a
    ld a, $ff
    adc a, $00
    ld h, a
    dec [hl]
    jr z, .noteExpired
    ld a, c
    add a, $67
    ld l, a
    ld a, $c8
    adc a, $00
    ld h, a
    ld a, [hl]
    cp a, $ff
    ret z
    dec [hl]
    ret nz
    ld a, c
    add a, a
    add a, a
    add a, a
    add a, $1e
    ld l, a
    ld a, $c8
    adc a, $00
    ld h, a
    ld a, [hl]
    rra
    ld [hl], a
    inc hl
    ld a, [hl]
    inc a
    ld [hl], a
    cp a, $04
    jr c, .L_02_4341
    ld a, [de]
    and a, $fc
    ld [de], a
    ret
.L_02_4341:
    ld a, [de]
    or a, $02
    ld [de], a
    ret
.noteExpired:  ; local in TickChannelTimers: note duration hit 0; set flags bits0-1 and fall into ExecSoundCommands
    ld a, [de]
    or a, $03
    ld [de], a
ExecSoundCommands::  ; c = channel; opcode interpreter: <$80 note (2 bytes: index+duration); >=$80 command via $4432 table; $ff end/return; noise mode when $ce7f+c != 0
    ld a, c
    add a, a
    add a, a
    add a, $fe
    ld l, a
    ld a, $c7
    adc a, $00
    ld h, a
    push hl
    ld a, [hl+]
    ld e, a
    ld a, [hl+]
    ld d, a
    ld a, c
    add a, $7f
    ld l, a
    ld a, $ce
    adc a, $00
    ld h, a
    ld a, [hl]
    or a, a
    jr z, .streamEnd
    ld a, [de]
    inc de
    ld [wNoiseMode], a
    cp a, $f8
    jr nz, .L_02_4375
    xor a, a
    ld [hl], a
    jp AdvanceSoundStream
.L_02_4375:
    srl a
    srl a
    srl a
    cp a, $1c
    jr nz, .L_02_4383
    ld a, [de]
    inc de
    jr .decodeOpcode
.L_02_4383:
    add a, $91
    ld l, a
    ld a, $49
    adc a, $00
    ld h, a
    ld a, [hl]
    jr .decodeOpcode
.streamEnd:  ; local in ExecSoundCommands: opcode $ff; pop $C5 call return if depth>0 else fetch next pointer-array entry
    ld a, [de]
    inc de
    cp a, $ff
    jr nz, .decodeOpcode
    ld a, c
    add a, $d2
    ld l, a
    ld a, $ff
    adc a, $00
    ld h, a
    ld a, [hl]
    cp a, $00
    jr z, .L_02_43bb
    dec [hl]
    dec a
    add a, a
    ld b, a
    ld a, c
    add a, a
    add a, a
    add a, a
    add a, b
    add a, $8c
    ld e, a
    ld a, $c8
    adc a, $00
    ld d, a
    pop hl
    ld a, [de]
    inc de
    ld [hl+], a
    ld a, [de]
    ld [hl], a
    jr ExecSoundCommands
.L_02_43bb:
    pop hl
    call FetchSoundPointer
    ret nc
    ld a, c
    add a, a
    add a, a
    add a, $fe
    ld l, a
    ld a, $c7
    adc a, $00
    ld h, a
    jp ExecSoundCommands
.decodeOpcode:  ; local in ExecSoundCommands: split note (<$80) from command (>=$80); note -> frequency lookup; command -> dispatch
    cp a, $80
    jr nc, .dispatchCommand
    push af
    ld a, c
    cp a, $04
    jr z, .L_02_43dc
    cp a, $08
    jr nz, .L_02_43e4
.L_02_43dc:
    pop af
    ldh [$ffc9], a
    xor a, a
    ldh [$ffca], a
    jr .L_02_43f4
.L_02_43e4:
    pop af
    add a, a
    add a, $b1
    ld l, a
    ld a, $49
    adc a, $00
    ld h, a
    ld a, [hl+]
    ldh [$ffc9], a
    ld a, [hl]
    ldh [$ffca], a
.L_02_43f4:
    push de
    ld a, c
    add a, $7f
    ld e, a
    ld a, $ce
    adc a, $00
    ld d, a
    ld a, [de]
    pop de
    or a, a
    jr z, .L_02_4415
    ld a, [wNoiseMode]
    push de
    and a, $07
    add a, $8b
    ld e, a
    ld a, $ce
    adc a, $00
    ld d, a
    ld a, [de]
    pop de
    jr .L_02_4417
.L_02_4415:
    ld a, [de]
    inc de
.L_02_4417:
    ldh [$ffc8], a
    pop hl
    ld [hl], e
    inc hl
    ld [hl], d
    jp SetChannelNote
.dispatchCommand:  ; local in ExecSoundCommands: index = 2*(opcode>>4) into $4432 handler table
    ld b, a
    swap a
    add a, a
    and a, $0f
    add a, $32
    ld l, a
    ld a, $44
    adc a, $00
    ld h, a
    ld a, [hl+]
    ld h, [hl]
    ld l, a
    jp hl
    dw HandleSoundCmd8
    dw HandleSoundCmd9
    dw HandleSoundCmdA
    dw HandleSoundCmdB
    dw HandleSoundCmdC
    dw HandleSoundCmdD
    dw HandleSoundCmdD
HandleSoundCmdC::  ; $Cn subcommand dispatch via $4450 table (n=0 master volume / 1 bend idx / 2 loop / 3 loop-forever / 4 loop-end / 5 call / 6-7 nop)
    ld a, b
    and a, $0f
    add a, a
    add a, $50
    ld l, a
    ld a, $44
    adc a, $00
    ld h, a
    ld a, [hl+]
    ld h, [hl]
    ld l, a
    jp hl
    dw HandleSoundCmdB.cmdC0Volume
    dw HandleSoundCmdD
    dw HandleSoundCmdC2
    INCBIN "assets/bank_02/4456.bin"
HandleSoundCmd8::  ; $8n note control: n0 retrigger+new duration; n1 envelope retrigger; n2 exit noise mode; n3 define noise volume pattern ($ce8b)
    ld a, b
    and a, $0f
    cp a, $02
    jr nz, .L_02_4476
    push de
    ld a, c
    add a, $7f
    ld e, a
    ld a, $ce
    adc a, $00
    ld d, a
    ld [de], a
    pop de
    jp AdvanceSoundStream
.L_02_4476:
    cp a, $03
    jr nz, .L_02_449e
    ld a, [de]
    inc de
    ld hl, wNoisePattern
    ld [hl+], a
    srl a
    ld [hl+], a
    srl a
    ld [hl+], a
    srl a
    ld [hl+], a
    srl a
    ld [hl], a
    dec hl
    add a, [hl]
    inc hl
    inc hl
    sla a
    sla a
    ld [hl+], a
    srl a
    ld [hl+], a
    srl a
    ld [hl], a
    jp AdvanceSoundStream
.L_02_449e:
    ld a, c
    add a, $7f
    ld l, a
    ld a, $c8
    adc a, $00
    ld h, a
    ld a, b
    and a, $01
    jr nz, .L_02_44b0
    ld a, $fc
    jr z, SetNoteDuration
.L_02_44b0:
    push hl
    ld a, c
    add a, a
    add a, a
    add a, a
    add a, $1f
    ld l, a
    ld a, $c8
    adc a, $00
    ld h, a
    ld a, [hl]
    cp a, $04
    ld a, $fd
    jr c, .L_02_44c6
    ld a, $fc
.L_02_44c6:
    pop hl
    and a, [hl]
    ld [hl], a
AdvanceSoundStream::  ; shared tail: store advanced opcode-stream pointer into channel struct+2/+3 and continue ExecSoundCommands
    pop hl
    ld [hl], e
    inc hl
    ld [hl], d
    jp ExecSoundCommands
SetNoteDuration::  ; fetch duration byte (next stream byte or noise pattern $ce8b+($ce94&7)); mask flags; set $ffc8; apply note via SetChannelNote
    and a, [hl]
    ld [hl], a
    push de
    ld a, c
    add a, $7f
    ld e, a
    ld a, $ce
    adc a, $00
    ld d, a
    ld a, [de]
    pop de
    or a, a
    jr z, .L_02_44f3
    ld a, [wNoiseMode]
    push de
    and a, $07
    add a, $8b
    ld e, a
    ld a, $ce
    adc a, $00
    ld d, a
    ld a, [de]
    pop de
    jr .L_02_44f5
.L_02_44f3:
    ld a, [de]
    inc de
.L_02_44f5:
    ldh [$ffc8], a
    pop hl
    ld [hl], e
    inc hl
    ld [hl], d
    jp SetChannelNote
HandleSoundCmd9::  ; $9n set channel instrument n ($c860+c = n; clears noise mode $ce7f+c)
    push de
    ld a, c
    add a, $7f
    ld e, a
    ld a, $ce
    adc a, $00
    ld d, a
    xor a, a
    ld [de], a
    pop de
    ld a, c
    add a, $5f
    ld l, a
    ld a, $c8
    adc a, $00
    ld h, a
    ld a, b
    and a, $0f
    ld [hl], a
    pop hl
    ld [hl], e
    inc hl
    ld [hl], d
    jp ExecSoundCommands
HandleSoundCmdA::  ; $An define instrument n: copy 10 bytes from stream to instrument record $ce00+n*16
    ld a, b
    and a, $0f
    swap a
    add a, $00
    ld l, a
    ld a, $ce
    adc a, $00
    ld h, a
    ld b, $0a
.L_02_452e:
    ld a, [de]
    inc de
    ld [hl+], a
    dec b
    jr nz, .L_02_452e
    pop hl
    ld [hl], e
    inc hl
    ld [hl], d
    jp ExecSoundCommands
HandleSoundCmdB::  ; $Bn set frequency directly: n = freq hi bits; next byte freq lo ($ffc9); next byte duration ($ffc8); apply via SetChannelNote
    ld a, b
    and a, $07
    ldh [$ffca], a
    ld a, [de]
    inc de
    ldh [$ffc9], a
    ld a, [de]
    inc de
    ldh [$ffc8], a
    pop hl
    ld [hl], e
    inc hl
    ld [hl], d
    jp SetChannelNote
.cmdC0Volume:  ; local dispatch target (owner HandleSoundCmdB): $C0 read next byte -> wSoundMasterVolume ($c888 NR50 shadow)
    ld a, [de]
    inc de
    ld [wSoundMasterVolume], a
    pop hl
    ld [hl], e
    inc hl
    ld [hl], d
    jp ExecSoundCommands
HandleSoundCmdD::  ; $Dn/$En/$C1 set pitch-bend sequence index (pitch block+3 = next stream byte)
    ld a, c
    add a, a
    add a, a
    add a, a
    add a, $1b
    ld l, a
    ld a, $c8
    adc a, $00
    ld h, a
    ld a, [de]
    inc de
    ld [hl], a
    pop hl
    ld [hl], e
    inc hl
    ld [hl], d
    jp ExecSoundCommands
HandleSoundCmdC2::  ; $C2 counted-loop command (sound
    xor a, a
    ldh [$ffc0], a
    ld a, [de]
    ld b, a
    inc de
    jr .loopPush
    INCBIN "assets/bank_02/4579.bin"
.loopPush:  ; local dispatch target (owner HandleSoundCmdD): $C2/$C3 push loop record {count flag ptr} to $cd80+16c+4*depth; depth at $ffdb+c
    push bc
    ld a, c
    add a, $da
    ld l, a
    ld a, $ff
    adc a, $00
    ld h, a
    ld a, [hl]
    inc [hl]
    add a, a
    add a, a
    ld b, a
    ld a, c
    swap a
    add a, b
    add a, $70
    ld l, a
    ld a, $cd
    adc a, $00
    ld h, a
    pop bc
    ld a, b
    ld [hl+], a
    ldh a, [$ffc0]
    ld [hl+], a
    ld a, e
    ld [hl+], a
    ld [hl], d
    pop hl
    ld [hl], e
    inc hl
    ld [hl], d
    jp ExecSoundCommands
.loopPop:  ; local dispatch target (owner HandleSoundCmdD): $C4 loop end; decrement count; jump back or pop depth
    ld a, c
    add a, $da
    ld l, a
    ld a, $ff
    adc a, $00
    ld h, a
    ld a, [hl]
    dec a
    add a, a
    add a, a
    ld b, a
    ld a, c
    swap a
    add a, b
    add a, $71
    ld l, a
    ld a, $cd
    adc a, $00
    ld h, a
    ld a, [hl-]
    cp a, $00
    jr nz, .L_02_45d7
    ld a, [hl]
    dec a
    jr nz, .L_02_45d7
    ld a, c
    add a, $da
    ld l, a
    ld a, $ff
    adc a, $00
    ld h, a
    dec [hl]
    jr .L_02_45dc
.L_02_45d7:
    ld [hl+], a
    inc hl
    ld a, [hl+]
    ld d, [hl]
    ld e, a
.L_02_45dc:
    pop hl
    ld [hl], e
    inc hl
    ld [hl], d
    jp ExecSoundCommands
HandleSoundCmdC5::  ; $C5 call sub-stream: push current opcode ptr to return stack $c890+4c; read 2-byte target ptr; jump there; $ff returns
    ld a, c
    add a, $d2
    ld l, a
    ld a, $ff
    adc a, $00
    ld h, a
    ld a, [hl]
    inc [hl]
    add a, a
    ld b, a
    ld a, c
    add a, a
    add a, a
    add a, a
    add a, b
    add a, $8c
    ld l, a
    ld a, $c8
    adc a, $00
    ld h, a
    ld a, [de]
    ld b, a
    inc de
    ld a, [de]
    inc de
    ld [hl], e
    inc hl
    ld [hl], d
    ld e, b
    ld d, a
    pop hl
    ld [hl], e
    inc hl
    ld [hl], d
    jp ExecSoundCommands
    INCBIN "assets/bank_02/460e.bin"
ApplyPitchBend::  ; hl = pitch block ptr; modulate base frequency (+4/+5) by bend delta sequence (block+0/+1 ptr; +2 counter; +3 index); returns hl = modulated frequency
    push hl
    ld c, $c0
    ld b, $07
.L_02_4614:
    ld a, [hl+]
    ldh [c], a
    inc c
    dec b
    jr nz, .L_02_4614
    ldh a, [$ffc4]
    ld l, a
    ldh a, [$ffc5]
    and a, $07
    ld h, a
    ldh a, [$ffc6]
    bit 0, a
    jr z, .L_02_467a
    ld a, h
    add a, $89
    ld e, a
    ld a, $49
    adc a, $00
    ld d, a
    ld a, [de]
    ld d, a
    ldh a, [$ffc0]
    ld c, a
    ldh a, [$ffc1]
    ld b, a
    ldh a, [$ffc2]
    dec a
    ldh [$ffc2], a
    jr nz, .L_02_465b
    ldh a, [$ffc3]
    add a, a
    add a, $00
    ld c, a
    ld a, $44
    adc a, $00
    ld b, a
    ld a, [bc]
    inc bc
    ld e, a
    ld a, [bc]
    ld b, a
    ld c, e
    ld a, [bc]
    ldh [$ffc2], a
    inc bc
    ld a, b
    ldh [$ffc1], a
    ld a, c
    ldh [$ffc0], a
.L_02_465b:
    ld a, [bc]
    ld e, a
    inc bc
    ld a, b
    ldh [$ffc1], a
    ld a, c
    ldh [$ffc0], a
    ld c, e
    ld b, $00
    bit 7, c
    jr z, .L_02_466d
    ld b, $ff
.L_02_466d:
    ld a, d
    cp a, $00
    jr z, .L_02_4679
.L_02_4672:
    rrc b
    rr c
    dec d
    jr nz, .L_02_4672
.L_02_4679:
    add hl, bc
.L_02_467a:
    pop de
    ld c, $c0
    ld b, $03
.L_02_467f:
    ldh a, [c]
    ld [de], a
    inc c
    inc de
    dec b
    jr nz, .L_02_467f
    ret
UpdateSoundHardware::  ; write NR10-NR52 from channel state; per-channel retrigger (NR10/11/12/14 etc) when flags bit1; build NR51 panning shadow $ffe7; probed forced ch1 -> NR13=$2c NR14=$80
    ld a, [wSoundActiveChannels]
    and a, a
    jr nz, .L_02_468e
    ret
.L_02_468e:
    ld a, [wSoundActiveChannels]
    bit 7, a
    jr nz, .L_02_470c
    bit 3, a
    jp z, .L_02_477a
    ld hl, $c840
    call ApplyPitchBend
    ld a, [$c884]
    bit 1, a
    jr nz, .L_02_46c5
    ld a, [$c845]
    and a, $f0
    add a, $01
    ld e, a
    ld a, $ce
    adc a, $00
    ld d, a
    ld a, [de]
    and a, $70
    jp nz, .L_02_477a
    ld a, l
    ldh [rNR13], a
    ld a, h
    and a, $07
    ldh [rNR14], a
    jp .L_02_477a
.L_02_46c5:
    ld a, l
    ldh [rNR13], a
    ld a, [$c845]
    ld b, h
    and a, $f0
    add a, $00
    ld l, a
    ld a, $ce
    adc a, $00
    ld h, a
    ld a, [hl+]
    ld c, a
    ld a, [hl+]
    ldh [rNR10], a
    ld a, [$c847]
    add a, a
    add a, l
    ld l, a
    ld a, h
    adc a, $00
    ld h, a
    ld a, [hl+]
    ldh [rNR12], a
    ld a, [hl+]
    ld [$c86c], a
    ld a, $01
    ld [$c842], a
    ld a, c
    and a, $c0
    ldh [rNR11], a
    ld a, b
    or a, $80
    ldh [rNR14], a
    ld a, c
    rra
    rra
    and a, $0c
    ld b, a
    ld a, [$c884]
    and a, $f3
    or a, b
    ld [$c884], a
    jr .L_02_477a
.L_02_470c:
    ld hl, wSoundPitchBlocks
    call ApplyPitchBend
    ld a, [wSoundChannelFlags]
    bit 1, a
    jr nz, .L_02_4735
    ld a, [$c825]
    and a, $f0
    add a, $01
    ld e, a
    ld a, $ce
    adc a, $00
    ld d, a
    ld a, [de]
    and a, $70
    jr nz, .L_02_477a
    ld a, l
    ldh [rNR13], a
    ld a, h
    and a, $07
    ldh [rNR14], a
    jr .L_02_477a
.L_02_4735:
    ld a, l
    ldh [rNR13], a
    ld a, [$c825]
    ld b, h
    and a, $f0
    add a, $00
    ld l, a
    ld a, $ce
    adc a, $00
    ld h, a
    ld a, [hl+]
    ld c, a
    ld a, [hl+]
    ldh [rNR10], a
    ld a, [$c827]
    add a, a
    add a, l
    ld l, a
    ld a, h
    adc a, $00
    ld h, a
    ld a, [hl+]
    ldh [rNR12], a
    ld a, [hl+]
    ld [wSoundEnvelopeTimer], a
    ld a, $01
    ld [$c822], a
    ld a, c
    and a, $c0
    ldh [rNR11], a
    ld a, b
    or a, $80
    ldh [rNR14], a
    ld a, c
    rra
    rra
    and a, $0c
    ld b, a
    ld a, [wSoundChannelFlags]
    and a, $f3
    or a, b
    ld [wSoundChannelFlags], a
.L_02_477a:
    ld a, [wSoundActiveChannels]
    bit 6, a
    jr nz, .L_02_47e0
    bit 2, a
    jp z, .L_02_4837
    ld hl, $c848
    call ApplyPitchBend
    ld a, l
    ldh [rNR23], a
    ld a, [$c885]
    bit 1, a
    jr nz, .L_02_479e
    ld a, h
    and a, $07
    ldh [rNR24], a
    jp .L_02_4837
.L_02_479e:
    ld a, [$c84d]
    ld b, h
    and a, $f0
    add a, $00
    ld l, a
    ld a, $ce
    adc a, $00
    ld h, a
    ld a, [hl+]
    ld c, a
    inc hl
    ld a, [$c84f]
    add a, a
    add a, l
    ld l, a
    ld a, h
    adc a, $00
    ld h, a
    ld a, [hl+]
    ldh [rNR22], a
    ld a, [hl+]
    ld [$c86d], a
    ld a, $01
    ld [$c84a], a
    ld a, c
    and a, $c0
    ldh [rNR21], a
    ld a, b
    or a, $80
    ldh [rNR24], a
    ld a, c
    rra
    rra
    and a, $0c
    ld b, a
    ld a, [$c885]
    and a, $f3
    or a, b
    ld [$c885], a
    jr .L_02_4837
.L_02_47e0:
    ld hl, $c828
    call ApplyPitchBend
    ld a, l
    ldh [rNR23], a
    ld a, [$c881]
    bit 1, a
    jr nz, .L_02_47f7
    ld a, h
    and a, $07
    ldh [rNR24], a
    jr .L_02_4837
.L_02_47f7:
    ld a, [$c82d]
    ld b, h
    and a, $f0
    add a, $00
    ld l, a
    ld a, $ce
    adc a, $00
    ld h, a
    ld a, [hl+]
    ld c, a
    inc hl
    ld a, [$c82f]
    add a, a
    add a, l
    ld l, a
    ld a, h
    adc a, $00
    ld h, a
    ld a, [hl+]
    ldh [rNR22], a
    ld a, [hl+]
    ld [$c869], a
    ld a, $01
    ld [$c82a], a
    ld a, c
    and a, $c0
    ldh [rNR21], a
    ld a, b
    or a, $80
    ldh [rNR24], a
    ld a, c
    rra
    rra
    and a, $0c
    ld b, a
    ld a, [$c881]
    and a, $f3
    or a, b
    ld [$c881], a
.L_02_4837:
    ld a, [wSoundActiveChannels]
    bit 4, a
    jr nz, .L_02_4888
    bit 0, a
    jp z, .L_02_48ca
    ld a, [$c85d]
    and a, $f0
    add a, $00
    ld l, a
    ld a, $ce
    adc a, $00
    ld h, a
    ld a, [hl+]
    ld c, a
    ld a, [hl+]
    ldh [rNR43], a
    ld a, [$c887]
    bit 1, a
    jp z, .L_02_48ca
    ld a, [$c85f]
    add a, a
    add a, l
    ld l, a
    ld a, h
    adc a, $00
    ld h, a
    ld a, [hl+]
    ldh [rNR42], a
    ld a, [hl+]
    ld [$c86f], a
    ld a, $01
    ld [$c85a], a
    ld a, $80
    ldh [rNR44], a
    ld a, c
    rra
    rra
    and a, $0c
    ld b, a
    ld a, [$c887]
    and a, $f3
    or a, b
    ld [$c887], a
    jr .L_02_48ca
.L_02_4888:
    ld a, [$c83d]
    and a, $f0
    add a, $00
    ld l, a
    ld a, $ce
    adc a, $00
    ld h, a
    ld a, [hl+]
    ld c, a
    ld a, [hl+]
    ldh [rNR43], a
    ld a, [$c883]
    bit 1, a
    jr z, .L_02_48ca
    ld a, [$c83f]
    add a, a
    add a, l
    ld l, a
    ld a, h
    adc a, $00
    ld h, a
    ld a, [hl+]
    ldh [rNR42], a
    ld a, [hl+]
    ld [$c86b], a
    ld a, $01
    ld [$c83a], a
    ld a, $80
    ldh [rNR44], a
    ld a, c
    rra
    rra
    and a, $0c
    ld b, a
    ld a, [$c883]
    and a, $f3
    or a, b
    ld [$c883], a
.L_02_48ca:
    ld b, $00
    ld a, [wSoundActiveChannels]
    ld d, a
    bit 7, d
    jr z, .L_02_48d9
    ld a, [wSoundChannelFlags]
    jr .L_02_48e0
.L_02_48d9:
    bit 3, d
    jr z, .L_02_48f0
    ld a, [$c884]
.L_02_48e0:
    bit 0, a
    jr z, .L_02_48f0
    bit 3, a
    jr z, .L_02_48ea
    set 0, b
.L_02_48ea:
    bit 2, a
    jr z, .L_02_48f0
    set 4, b
.L_02_48f0:
    bit 6, d
    jr z, .L_02_48f9
    ld a, [$c881]
    jr .L_02_4900
.L_02_48f9:
    bit 2, d
    jr z, .L_02_4910
    ld a, [$c885]
.L_02_4900:
    bit 0, a
    jr z, .L_02_4910
    bit 3, a
    jr z, .L_02_490a
    set 1, b
.L_02_490a:
    bit 2, a
    jr z, .L_02_4910
    set 5, b
.L_02_4910:
    bit 5, d
    jr z, .L_02_4919
    ld a, [$c882]
    jr .L_02_4920
.L_02_4919:
    bit 1, d
    jr z, .L_02_4930
    ld a, [$c886]
.L_02_4920:
    bit 0, a
    jr z, .L_02_4930
    bit 3, a
    jr z, .L_02_492a
    set 2, b
.L_02_492a:
    bit 2, a
    jr z, .L_02_4930
    set 6, b
.L_02_4930:
    bit 4, d
    jr z, .L_02_4939
    ld a, [$c883]
    jr .L_02_4940
.L_02_4939:
    bit 0, d
    jr z, .L_02_4950
    ld a, [$c887]
.L_02_4940:
    bit 0, a
    jr z, .L_02_4950
    bit 3, a
    jr z, .L_02_494a
    set 3, b
.L_02_494a:
    bit 2, a
    jr z, .L_02_4950
    set 7, b
.L_02_4950:
    ldh a, [hSoundPanning]
    ld d, a
    ld a, b
    swap a
    or a, b
    ldh [hSoundPanning], a
    cpl
    and a, d
    ld d, a
    ld b, $00
    ld c, $80
    bit 0, d
    jr z, .L_02_496a
    ld a, b
    ldh [rNR12], a
    ld a, c
    ldh [rNR14], a
.L_02_496a:
    bit 1, d
    jr z, .L_02_4974
    ld a, b
    ldh [rNR22], a
    ld a, c
    ldh [rNR24], a
.L_02_4974:
    bit 2, d
    jr z, .L_02_497e
    ld a, b
    ldh [rNR30], a
    ld a, c
    ldh [rNR34], a
.L_02_497e:
    bit 3, d
    jr z, .L_02_4988
    ld a, b
    ldh [rNR42], a
    ld a, c
    ldh [rNR44], a
.L_02_4988:
    ret
PitchBendShiftTable::  ; data 8 bytes $4989-$4990: 00 00 00 01 02 03 04 05; bend delta right-shift amount indexed by freq hi nibble (inside 4989 INCBIN)
    INCBIN "assets/bank_02/4989_PitchBendShiftTable.bin"
NoiseTimbreTable::  ; data 28 bytes $4991-$49ac: NR43 noise-frequency values indexed by (opcode>>3) in noise mode (inside 4989 INCBIN)
    INCBIN "assets/bank_02/4991_NoiseTimbreTable.bin"
NoteFrequencyTable::  ; data 77 words $49b1-$4a4a: idx0-11 = 0; idx12-76 = GB freq C2..E7; note opcode indexes this (inside 4989 INCBIN)
    INCBIN "assets/bank_02/49b1_NoteFrequencyTable.bin"
SoundIdTable::  ; data 41 records x9 bytes $4d24-$4e94: byte0 priority + 4 word pointers to pointer-arrays; music uses byte0; sfx skips it (table shared; inside 4989 INCBIN)
    INCBIN "assets/bank_02/4d24_SoundIdTable.bin"
UpdateCreatureAi::  ; cross-lane B4: ld hl=$d009 then fall into CreatureAiLoop; called from main loop 0:1e6f
    ld hl, $d009
CreatureAiLoop::  ; cross-lane B4: iterate creature slots $d000-$d0ff; dispatch by type byte (& $7f) via table $65bb; a = slot offset on handler entry
    push hl
    ld a, [hl-]
    cp a, $ff
    jr z, CreatureAiNext
    ld c, a
    dec l
    ld a, [wBombTimer]
    or a, a
    jr z, .L_02_582b
    ld a, c
    and a, $7f
    cp a, $10
    jr z, .L_02_582b
    push hl
    dec l
    dec l
    ld a, [hl-]
    or a, [hl]
    pop hl
    jr z, CreatureAiNext
.L_02_582b:
    ld a, [hl-]
    add a, [hl]
    ld [hl], a
    jr nc, CreatureAiNext
    ld a, c
    and a, $80
    ld [wCreatureTriggerFlag], a
    ld a, c
    and a, $7f
    ld b, l
    ld hl, CreatureAiNext
    push hl
    rlca
    add a, $bb
    ld e, a
    ld a, $65
    adc a, $00
    ld d, a
    ld a, [de]
    ld l, a
    inc de
    ld a, [de]
    ld h, a
    ld a, b
    jp hl
CreatureAiNext::  ; cross-lane B4: advance hl to next creature slot (+$10); loop until carry
    pop hl
    ld a, l
    add a, $10
    ld l, a
    jr nc, CreatureAiLoop
    ret
AiBat::  ; AI type 0 (bat
    call CheckCreatureActive
    jr z, .L_02_5866
    call MoveCreatureAndSync
    ld a, [hl+]
    or a, [hl]
    dec l
    or a, a
    ret z
    jp MoveCreatureAndSync
.L_02_5866:
    call CheckPlayerAdjacent
    jr nz, .L_02_5875
    call Random
    and a, $3c
    jr nz, .L_02_5875
    call CreatureMeleeAttack
.L_02_5875:
    ld a, $0b
    ld [wCreaturePassGraphic], a
    call CreatureRandomWalk
    xor a, a
    ld [wCreaturePassGraphic], a
    jp MoveCreatureAndSync
AiWanderShooter::  ; AI type $17 (bat $0a / hostile persons): random walk; fires CreatureFireProjectile mode 1 unless adjacent and 1/16 skip; unverified
    call CheckCreatureActive
    jr z, .L_02_588c
    jp MoveCreatureAndSync
.L_02_588c:
    call CheckPlayerAdjacent
    jr nz, .L_02_5898
    call Random
    and a, $3c
    jr z, .L_02_589d
.L_02_5898:
    ld a, $01
    call CreatureFireProjectile
.L_02_589d:
    call CreatureRandomWalk
    jp MoveCreatureAndSync
AiTeleporter::  ; AI type 2 (wisp
    call CheckCreatureActive
    jr z, .L_02_58ab
    jp MoveCreatureAndSync
.L_02_58ab:
    call Random
    and a, $03
    jr nz, .L_02_5902
    push hl
.L_02_58b3:
    call Random
    ld e, a
    ld d, $c6
    ld a, [de]
    call CheckCellPassable
    jr z, .L_02_58b3
    pop hl
    ld a, l
    and a, $f0
    or a, $03
    ld l, a
    ld a, [hl]
    or a, a
    jr z, .L_02_58f5
    ld c, a
    ld b, $c0
    ld d, $08
    xor a, a
    ld [hl], a
.L_02_58d1:
    ld [bc], a
    inc c
    dec d
    jr nz, .L_02_58d1
    ld a, $13
    push de
    ld de, PlayMusicPreserveAf
    call FarCallBank1
    pop de
    ld a, [wTwoPlayer]
    or a, a
    jr z, .L_02_58f5
    ld a, l
    and a, $f0
    swap a
    or a, $80
    call QueueEventByte
    ld a, $13
    call QueueEventByte
.L_02_58f5:
    dec l
    dec l
    ld a, e
    swap a
    and a, $0f
    ld [hl-], a
    ld a, e
    and a, $0f
    ld [hl], a
    ret
.L_02_5902:
    xor a, a
    call CreatureFireProjectile
    call CreatureRandomWalk
    jp MoveCreatureAndSync
AiBouncerShooter::  ; AI type 1 (imp/boulder/horse): patrol a persistent direction (byte14)
    call CheckCreatureActive
    jr z, .L_02_5914
    jp MoveCreatureAndSync
.L_02_5914:
    push hl
    ld a, l
    and a, $f0
    or a, $0c
    ld l, a
    ld a, [hl]
    and a, $f0
    cp a, $90
    jr nz, .L_02_5927
    ld a, $40
    ld [wCreatureOnlyGraphic], a
.L_02_5927:
    xor a, a
    call CreatureFireProjectile
    pop hl
    ld a, l
    and a, $f0
    ld d, a
    or a, $0e
    ld l, a
    ld a, [hl]
    ld e, a
    call CheckBoxedIn
    push af
    push hl
    ld a, e
    and a, $03
    ld b, a
    ld hl, D_02_65b7
.L_02_5941:
    ld a, [hl+]
    ld c, a
    and a, $03
    cp a, b
    jr nz, .L_02_5941
    pop hl
    pop af
    ld a, c
    jr nz, .L_02_5959
    res 6, [hl]
    res 7, [hl]
    bit 7, e
    jr nz, .L_02_5961
.L_02_5955:
    rrca
    rrca
    jr .L_02_5961
.L_02_5959:
    set 7, [hl]
    bit 6, [hl]
    set 6, [hl]
    jr z, .L_02_5955
.L_02_5961:
    ld c, a
    ld b, a
    push hl
    ld l, d
.L_02_5965:
    call TryMoveCreature
    or a, a
    jr nz, .L_02_5976
    dec l
    ld a, b
    rlca
    rlca
    ld b, a
    cp a, c
    jr nz, .L_02_5965
    pop hl
    jr .L_02_5980
.L_02_5976:
    pop hl
    ld a, b
    and a, $03
    ld b, a
    ld a, [hl]
    and a, $fc
    or a, b
    ld [hl], a
.L_02_5980:
    xor a, a
    ld [wCreatureOnlyGraphic], a
    ret
AiThief::  ; AI type 3 (imp $0e): when player adjacent steal rune item $22 else up to 4 gold (BCD
    call CheckCreatureActive
    jr z, .L_02_5995
    call MoveCreatureAndSync
    ld a, [hl+]
    or a, [hl]
    dec l
    or a, a
    ret z
    jp MoveCreatureAndSync
.L_02_5995:
    ld a, l
    and a, $f0
    ld d, l
    or a, $0e
    ld l, a
    ld a, [hl]
    or a, a
    jr z, .L_02_59a7
    inc a
    ld [hl], a
    ld l, d
    ld e, $02
    jr .L_02_59e9
.L_02_59a7:
    ld l, d
    call CheckPlayerAdjacent
    jr nz, .L_02_59e7
    ld a, l
    and a, $f0
    or a, $0e
    ld l, a
    ld a, $01
    ld [hl], a
    ld hl, wPlayerRecord
    ld c, $20
.L_02_59bb:
    ld a, [hl+]
    cp a, $22
    jr z, .L_02_59e1
    dec c
    jr nz, .L_02_59bb
    ld a, [wGold]
    or a, a
    ret z
    ld c, $04
.L_02_59ca:
    sub a, $01
    daa
    or a, a
    jr z, .L_02_59d3
    dec c
    jr nz, .L_02_59ca
.L_02_59d3:
    ld [wGold], a
.L_02_59d6:
    ld a, $03
    ld de, PlayMusicPreserveAf
    call FarCallBank1
    jp DrawGoldHud
.L_02_59e1:
    dec l
    ld a, $ff
    ld [hl], a
    jr .L_02_59d6
.L_02_59e7:
    ld e, $00
.L_02_59e9:
    call StepTowardTarget
    jr nz, .L_02_59f1
    call CreatureRandomWalk
.L_02_59f1:
    jp MoveCreatureAndSync
AiChaser::  ; AI type 4 (ghost $04): chase (StepTowardTarget e=Random&1
    call CheckCreatureActive
    jr z, .L_02_59fc
    jp MoveCreatureAndSync
.L_02_59fc:
    call CheckPlayerAdjacent
    jr nz, .L_02_5a0b
    call Random
    and a, $38
    jr nz, .L_02_5a0b
    jp CreatureMeleeAttack
.L_02_5a0b:
    ld a, $01
    ld [wCreaturePassGraphic], a
    call Random
    and a, $01
    ld e, a
    call StepTowardTarget
    jr nz, .L_02_5a1e
    call CreatureRandomWalk
.L_02_5a1e:
    xor a, a
    ld [wCreaturePassGraphic], a
    jp MoveCreatureAndSync
AiWanderChaser::  ; AI type $11: 1/8 unaimed shot mode 0
    call CheckCreatureActive
    jr z, .L_02_5a2d
    jp MoveCreatureAndSync
.L_02_5a2d:
    call Random
    and a, $38
    jr nz, .L_02_5a38
    xor a, a
    jp CreatureFireProjectile
.L_02_5a38:
    ld a, $01
    ld [wCreaturePassGraphic], a
    call Random
    and a, $01
    ld e, a
    call StepTowardTarget
    jr nz, .L_02_5a4b
    call CreatureRandomWalk
.L_02_5a4b:
    xor a, a
    ld [wCreaturePassGraphic], a
    jp MoveCreatureAndSync
AiSkirmisher::  ; AI type 5 (vampire $e4 / horse $a2): dodge player projectiles (CreatureDodgeProjectile)
    call CheckCreatureActive
    jr z, .L_02_5a5a
    jp MoveCreatureAndSync
.L_02_5a5a:
    ld a, l
    and a, $f0
    ld e, a
    or a, $0e
    ld c, a
    ld d, h
    set 3, e
    ld a, [de]
    ld e, $02
    cp a, $08
    jr c, .L_02_5a95
    ld e, c
    ld a, [de]
    or a, a
    jr z, .L_02_5a73
    dec a
    ld [de], a
    ret
.L_02_5a73:
    push de
    call CreatureDodgeProjectile
    pop de
    jr z, .L_02_5a7f
    ld a, $10
    ld [de], a
    jr .L_02_5a9d
.L_02_5a7f:
    call CheckTargetInLine
    jr nz, .L_02_5a93
    call CheckPlayerAdjacent
    jr nz, .L_02_5a8f
    ld a, [wFrameCounter]
    and a, $1f
    ret nz
.L_02_5a8f:
    xor a, a
    jp CreatureFireProjectile
.L_02_5a93:
    ld e, $01
.L_02_5a95:
    call StepTowardTarget
    jr nz, .L_02_5a9d
    call CreatureRandomWalk
.L_02_5a9d:
    call UpdateCreatureOamFacing
    jp MoveCreatureAndSync
AiSkirmisherAlt::  ; AI type $1c (vampire $e4): skirmisher variant - fire when target in line (32-frame cooldown when adjacent)
    call CheckCreatureActive
    jr z, .L_02_5aab
    jp MoveCreatureAndSync
.L_02_5aab:
    call CheckTargetInLine
    jr nz, .L_02_5ac0
    call CheckPlayerAdjacent
    jr nz, .L_02_5abc
    ld a, [wFrameCounter]
    and a, $1f
    jr nz, .L_02_5ac0
.L_02_5abc:
    xor a, a
    call CreatureFireProjectile
.L_02_5ac0:
    ld a, l
    and a, $f0
    ld e, a
    or a, $0e
    ld c, a
    ld d, h
    set 3, e
    ld a, [de]
    ld e, $02
    cp a, $08
    jr c, .L_02_5aee
    ld e, c
    ld a, [de]
    or a, a
    jr z, .L_02_5ad9
    dec a
    ld [de], a
    ret
.L_02_5ad9:
    push de
    call CreatureDodgeProjectile
    pop de
    jr z, .L_02_5ae5
    ld a, $10
    ld [de], a
    jr .L_02_5af6
.L_02_5ae5:
    call CheckPlayerAdjacent
    ld e, $01
    jr nz, .L_02_5aee
    ld e, $03
.L_02_5aee:
    call StepTowardTarget
    jr nz, .L_02_5af6
    call CreatureRandomWalk
.L_02_5af6:
    call UpdateCreatureOamFacing
    jp MoveCreatureAndSync
AiSlime::  ; AI type 6 (slime $0c
    call CheckCreatureActive
    jr z, .L_02_5b04
    jp MoveCreatureAndSync
.L_02_5b04:
    ld c, l
    ld a, l
    and a, $f0
    ld e, a
    ld b, a
    set 3, b
    or a, $0e
    ld d, a
    ld l, a
    ld a, [hl]
    or a, a
    jr nz, .L_02_5b1a
    ld l, b
    ld a, [hl]
    ld l, d
    ld [hl], a
    jr .L_02_5b71
.L_02_5b1a:
    ld l, b
    cp a, [hl]
    jr z, .L_02_5b71
    ld a, [hl]
    ld l, d
    ld [hl], a
    ld l, c
    push hl
    ld l, e
    ld a, [hl+]
    ld b, a
    ld a, [hl]
    swap a
    or a, b
    ld c, a
    ld hl, D_02_65ae
    push bc
.L_02_5b2f:
    ld e, c
    ld d, $c6
    ld a, [de]
    call CheckCellPassable
    jr nz, .L_02_5b46
    ld a, [hl+]
    or a, a
    jr nz, .L_02_5b40
    pop bc
.L_02_5b3d:
    pop hl
    jr .L_02_5b72
.L_02_5b40:
    pop bc
    push bc
    add a, c
    ld c, a
    jr .L_02_5b2f
.L_02_5b46:
    pop bc
    call FindFreeCreatureSlot
    jr nz, .L_02_5b3d
    pop hl
    push hl
    ld a, l
    and a, $f0
    ld l, a
    ld d, $0f
.L_02_5b54:
    ld a, [hl+]
    ld [bc], a
    inc c
    dec d
    jr nz, .L_02_5b54
    xor a, a
    ld [bc], a
    ld a, c
    and a, $f0
    ld c, a
    ld a, e
    and a, $0f
    ld [bc], a
    inc c
    ld a, e
    swap a
    and a, $0f
    ld [bc], a
    inc c
    inc c
    xor a, a
    ld [bc], a
    jr .L_02_5b3d
.L_02_5b71:
    ld l, c
.L_02_5b72:
    ld a, [$c538]
    or a, a
    jr z, .L_02_5b7b
    call CreatureMeleeAttack
.L_02_5b7b:
    ld a, $01
    ld [$c544], a
    call Random
    and a, $10
    jr z, .L_02_5b8c
    call CreatureRandomWalk
    jr .L_02_5b91
.L_02_5b8c:
    ld e, $00
    call StepTowardTarget
.L_02_5b91:
    xor a, a
    ld [$c544], a
    jp MoveCreatureAndSync
AiSentryShooter::  ; AI type 7 (imp/gargoyle $02 etc): stationary; fire aligned shot mode 0
    ld h, $d0
    sub a, $02
    ld l, a
    call CheckPlayerAdjacent
    jr nz, .L_02_5baa
    ld a, [wFrameCounter]
    and a, $1f
    jr z, .L_02_5baa
    ret
.L_02_5baa:
    xor a, a
    jp CreatureFireProjectile
AiSentryShooterFar::  ; AI type $12 (imp $02): like AiSentryShooter but CreatureFireProjectile mode 1 (fires at range
    ld h, $d0
    sub a, $02
    ld l, a
    call CheckPlayerAdjacent
    jr nz, .L_02_5bc0
    ld a, [wFrameCounter]
    and a, $1f
    jr z, .L_02_5bc0
    ret
.L_02_5bc0:
    ld a, $01
    jp CreatureFireProjectile
AiSpider::  ; AI type 8 (spider $16): spin web (graphic $1d) on its cell via DrawGraphicAtCell; 1/16 melee when adjacent; chase/walk ($c536=$1d); probed web placed
    call CheckCreatureActive
    jr z, .L_02_5bcd
    jp MoveCreatureAndSync
.L_02_5bcd:
    push hl
    ld a, l
    and a, $f0
    ld l, a
    ld a, [hl+]
    ld b, a
    ld a, [hl]
    swap a
    or a, b
    ld l, a
    ld h, $c6
    ld a, [hl]
    or a, a
    jr nz, .L_02_5bf3
    ldh a, [hPlayerCell]
    cp a, l
    jr z, .L_02_5bf3
    ldh a, [$ff97]
    cp a, l
    jr z, .L_02_5bf3
    ld a, $1d
    ld [hl], a
    ld h, a
    ld de, DrawGraphicAtCell
    call FarCallBank1
.L_02_5bf3:
    pop hl
    call CheckPlayerAdjacent
    jr nz, .L_02_5c03
    call Random
    and a, $30
    jr nz, .L_02_5c03
    jp CreatureMeleeAttack
.L_02_5c03:
    ld a, $1d
    ld [wCreaturePassGraphic], a
    call Random
    bit 4, a
    jr nz, .L_02_5c17
    and a, $01
    ld e, a
    call StepTowardTarget
    jr nz, .L_02_5c1a
.L_02_5c17:
    call CreatureRandomWalk
.L_02_5c1a:
    xor a, a
    ld [wCreaturePassGraphic], a
    jp MoveCreatureAndSync
AiRat::  ; AI type 9 (rat $15
    call CheckCreatureActive
    jr z, .L_02_5c29
    jp MoveCreatureAndSync
.L_02_5c29:
    call CheckPlayerAdjacent
    jr nz, .L_02_5c4e
    push hl
    ld a, l
    and a, $f0
    or a, $0e
    ld l, a
    ld a, [hl]
    or a, a
    jr z, .L_02_5c43
    call Random
    and a, $38
    jr z, .L_02_5c43
    pop hl
    jr .L_02_5c4a
.L_02_5c43:
    ld a, $01
    ld [hl], a
    pop hl
    call CreatureMeleeAttack
.L_02_5c4a:
    ld e, $02
    jr .L_02_5c67
.L_02_5c4e:
    ld a, l
    and a, $f0
    ld d, l
    or a, $0e
    ld l, a
    ld a, [hl]
    or a, a
    jr z, .L_02_5c64
    inc a
    cp a, $0a
    jr nz, .L_02_5c5f
    xor a, a
.L_02_5c5f:
    ld [hl], a
    ld e, $02
    jr .L_02_5c66
.L_02_5c64:
    ld e, $00
.L_02_5c66:
    ld l, d
.L_02_5c67:
    call StepTowardTarget
    jr nz, .L_02_5c6f
    call CreatureRandomWalk
.L_02_5c6f:
    call UpdateCreatureOamFacing
    jp MoveCreatureAndSync
AiBomb::  ; AI type $1b (bomb/blob $30
    call CheckCreatureActive
    jr z, .L_02_5c7d
    jp MoveCreatureAndSync
.L_02_5c7d:
    call CheckPlayerAdjacent
    jr nz, .L_02_5c9e
    ld de, wProjectileRecords
    ld c, $00
.L_02_5c87:
    ld a, [de]
    or a, a
    jr z, .L_02_5c8c
    inc c
.L_02_5c8c:
    ld a, e
    add a, $08
    ld e, a
    jr nz, .L_02_5c87
    ld a, c
    cp a, $14
    jr nc, .L_02_5c9e
    xor a, a
    call CreatureFireProjectile
    jp KillCreatureSlot
.L_02_5c9e:
    ld e, $01
    call StepTowardTarget
    jr nz, .L_02_5ca8
    call CreatureRandomWalk
.L_02_5ca8:
    jp MoveCreatureAndSync
AiMimic::  ; AI type $0a (chest $18): stay disguised until player adjacent
    ld h, $d0
    ld d, h
    sub a, $02
    ld l, a
    and a, $f0
    or a, $0e
    ld e, a
    ld a, [de]
    or a, a
    jr nz, AiMimicAttack
    push de
    call CheckPlayerAdjacent
    pop de
    jr nz, AiSkipTick
    ld a, $01
    ld [de], a
    dec e
    xor a, a
    ld [de], a
    dec e
    ld a, [de]
    and a, $f0
    ld [de], a
    ld a, [wTwoPlayer]
    or a, a
    jr z, LoadRevealIcon
    ld a, $ce
    call QueueEventByte
LoadRevealIcon::  ; AiMimic's reveal-icon load path; a shared entry jumped to from the mimic handler, not a local of it
    ld hl, wOamSpriteGfx
    ld a, [wNextOamIndex]
    ld b, a
    inc b
.L_02_5cdf:
    ld a, [hl+]
    cp a, $18
    jr z, .L_02_5ce8
    dec b
    jr nz, .L_02_5cdf
    ret
.L_02_5ce8:
    dec l
    ld a, l
    rrca
    ld b, a
    and a, $80
    ld l, a
    ld a, b
    and a, $07
    add a, $88
    ld h, a
    ld a, $21
    ld de, LoadItemIcon
    jp FarCallBank1
AiMimicAttack::  ; active mimic (from AiMimic): 1/4 chance per tick
    call Random
    and a, $30
    jr nz, AiSkipTick
    call CheckPlayerAdjacent
    jr nz, .L_02_5d10
    ld a, [wFrameCounter]
    and a, $1f
    jr z, AiSkipTick
.L_02_5d10:
    xor a, a
    jp CreatureFireProjectile
AiSkipTick::  ; shared bare ret: no-action exit jumped to by AiMimic/AiMimicAttack and the patrol shooters when they should not act this tick
    ret
AiSkeletonShooterAlt::  ; AI type $0c (skeleton $9a): entry stub a=2 -> AiPatrolShooter with axis bias 2 (wTalkCell=2); unverified
    push af
    ld a, $02
    jr AiPatrolShooter
AiSkeletonShooter::  ; AI type $0b (skeleton $9a): entry stub a=0 -> AiPatrolShooter with axis bias 0; projectile mechanism probed via CreatureFireProjectile
    push af
    xor a, a
AiPatrolShooter::  ; shared body for AiSkeletonShooter/Alt: fire when adjacent (1/32) or target in line
    ld [wTalkCell], a
    pop af
    call CheckCreatureActive
    jr z, .L_02_5d28
    jp MoveCreatureAndSync
.L_02_5d28:
    call CheckPlayerAdjacent
    jr nz, .L_02_5d37
    call Random
    and a, $7c
    ret nz
    xor a, a
    jp CreatureFireProjectile
.L_02_5d37:
    call CheckTargetInLine
    jr nz, .L_02_5d3f
    call CreatureFireProjectile
.L_02_5d3f:
    ld a, [wTalkCell]
    ld d, a
    push hl
    ld a, l
    and a, $f0
    ld c, a
    or a, $0e
    ld l, a
    ld a, [hl]
    or a, d
    ld b, a
    push hl
    ld l, c
    call TryMoveCreature
    jr nz, .L_02_5d62
    ld a, b
    xor a, $01
    ld b, a
    dec l
    call TryMoveCreature
    jr nz, .L_02_5d62
    pop hl
    pop hl
    ret
.L_02_5d62:
    pop hl
    ld a, b
    ld [hl], a
    pop hl
    call UpdateCreatureOamFacing
    jp MoveCreatureAndSync
AiChaseShooter::  ; AI type $0d (skeleton/ape/orc): chase (StepTowardTarget e=0); fire aligned shot mode 0 1/16 when player adjacent; unverified
    call CheckCreatureActive
    jr z, .L_02_5d74
    jp MoveCreatureAndSync
.L_02_5d74:
    call CheckPlayerAdjacent
    jr nz, .L_02_5d83
    call Random
    and a, $78
    ret nz
    xor a, a
    jp CreatureFireProjectile
.L_02_5d83:
    ld e, $00
    call StepTowardTarget
    jr nz, .L_02_5d8d
    call CreatureRandomWalk
.L_02_5d8d:
    call UpdateCreatureOamFacing
    jp MoveCreatureAndSync
AiWaterCobra::  ; AI type $15 (cobra $29): water-bound wrapper ($c50e=$c536=$0b
    push af
    ld a, $0b
    ld [wCreatureOnlyGraphic], a
    ld [wCreaturePassGraphic], a
    pop af
    call AiCobra
    xor a, a
    ld [wCreaturePassGraphic], a
    ld [wCreatureOnlyGraphic], a
    ret
AiCobra::  ; AI type $13 (cobra $29): chase (StepTowardTarget e=1); fire aligned shot mode 0 1/16 when player adjacent; unverified
    call CheckCreatureActive
    jr z, .L_02_5db0
    jp MoveCreatureAndSync
.L_02_5db0:
    call CheckPlayerAdjacent
    jr nz, .L_02_5dbd
    call Random
    and a, $78
    ret nz
    jr .L_02_5dc7
.L_02_5dbd:
    ld e, $01
    call StepTowardTarget
    jr z, .L_02_5dc7
    call UpdateCreatureOamFacing
.L_02_5dc7:
    xor a, a
    ld [wCreaturePassGraphic], a
    ld [wCreatureOnlyGraphic], a
    jp CreatureFireProjectile
AiWorm::  ; AI type $19 (worm $2d / persons): wander (mask $18) / chase 1/4; melee 1/16 when adjacent; shared body $5ddb with stubs $5dd5/$5dd9; unverified
    ld e, $18
    jr .L_02_5ddb
    INCBIN "assets/bank_02/5dd5.bin"
.L_02_5ddb:
    push af
    ld a, e
    ld [$c530], a
    pop af
    call CheckCreatureActive
    jr z, .L_02_5de9
    jp MoveCreatureAndSync
.L_02_5de9:
    call CheckPlayerAdjacent
    jr nz, .L_02_5df7
    call Random
    and a, $78
    ret nz
    jp CreatureMeleeAttack
.L_02_5df7:
    call Random
    ld b, a
    ld a, [$c530]
    and a, b
    jr z, .L_02_5e06
    call CreatureRandomWalk
    jr .L_02_5e0b
.L_02_5e06:
    ld e, $00
    call StepTowardTarget
.L_02_5e0b:
    call UpdateCreatureOamFacing
    jp MoveCreatureAndSync
AiSquid::  ; AI type $16 (squid $2a): water-bound ($c50e=$c536=$0b); chase; melee 1/8 when player adjacent; unverified
    call CheckCreatureActive
    jr z, .L_02_5e19
    jp MoveCreatureAndSync
.L_02_5e19:
    call CheckPlayerAdjacent
    jr nz, .L_02_5e27
    call Random
    and a, $38
    ret nz
    jp CreatureMeleeAttack
.L_02_5e27:
    ld a, $0b
    ld [wCreatureOnlyGraphic], a
    ld [wCreaturePassGraphic], a
    ld e, $00
    call StepTowardTarget
    jr nz, .L_02_5e39
    call CreatureRandomWalk
.L_02_5e39:
    call UpdateCreatureOamFacing
    xor a, a
    ld [wCreaturePassGraphic], a
    ld [wCreatureOnlyGraphic], a
    jp MoveCreatureAndSync
AiWaterLurker::  ; AI type $1d (fiend $2f): water-bound; when HP!=127 set byte7=$ff (fast AI) and shoot/chase
    call CheckCreatureActive
    jr z, .L_02_5e4e
    jp MoveCreatureAndSync
.L_02_5e4e:
    ld c, l
    ld a, l
    and a, $f0
    or a, $08
    ld l, a
    ld a, [hl-]
    ld b, l
    ld l, c
    cp a, $7f
    jr z, .L_02_5e83
    ld l, b
    ld a, $ff
    ld [hl], a
    ld l, c
    call CheckPlayerAdjacent
    jr nz, .L_02_5e70
    call Random
    and a, $38
    ret nz
    xor a, a
    jp CreatureFireProjectile
.L_02_5e70:
    xor a, a
    call CreatureFireProjectile
    ld a, $0b
    ld [wCreatureOnlyGraphic], a
    ld [wCreaturePassGraphic], a
    ld e, $00
    call StepTowardTarget
    jr nz, .L_02_5e8e
.L_02_5e83:
    ld a, $0b
    ld [wCreatureOnlyGraphic], a
    ld [wCreaturePassGraphic], a
    call CreatureRandomWalk
.L_02_5e8e:
    call UpdateCreatureOamFacing
    xor a, a
    ld [wCreaturePassGraphic], a
    ld [wCreatureOnlyGraphic], a
    jp MoveCreatureAndSync
AiChaseShooterFar::  ; AI type $0e (orc $a2): chase; fire aligned shot mode 0 1/16 when player within 2 cells (CheckPlayerWithinTwo); unverified
    call CheckCreatureActive
    jr z, .L_02_5ea3
    jp MoveCreatureAndSync
.L_02_5ea3:
    call CheckPlayerWithinTwo
    jr nz, .L_02_5eb4
    call Random
    and a, $78
    jr nz, .L_02_5eb3
    xor a, a
    jp CreatureFireProjectile
.L_02_5eb3:
    ret
.L_02_5eb4:
    ld e, $00
    call StepTowardTarget
    jr nz, .L_02_5ebe
    call CreatureRandomWalk
.L_02_5ebe:
    call UpdateCreatureOamFacing
    jp MoveCreatureAndSync
AiGuardShooter::  ; AI type $0f (hound $00 / dragon-head $06): byte-identical to AiSentryShooter (stationary aligned shooter mode 0); the leader AI-type-$10 followers depend on; unverified
    ld h, $d0
    sub a, $02
    ld l, a
    call CheckPlayerAdjacent
    jr nz, .L_02_5ed6
    ld a, [wFrameCounter]
    and a, $1f
    jr z, .L_02_5ed6
    ret
.L_02_5ed6:
    xor a, a
    jp CreatureFireProjectile
AiPackFollower::  ; AI type $10 (snake/dragon tail $10/$12/$3c/$3e): kill self when no AI-type-$0f creature remains (scan compares type+1); probed dies without leader
    ld h, $d0
    and a, $f0
    or a, $09
    ld l, a
    ld a, [hl+]
    ld c, a
    ld de, $d009
.L_02_5ee6:
    ld a, [de]
    inc a
    jr z, .L_02_5eed
    cp a, c
    jr z, .L_02_5eff
.L_02_5eed:
    ld a, e
    add a, $10
    ld e, a
    cp a, $09
    jr nz, .L_02_5ee6
    inc l
    inc l
    ld a, $10
    ld [hl+], a
    xor a, a
    ld [hl], a
    jp KillCreatureSlot
.L_02_5eff:
    ret
AiBoulder::  ; AI type $14 (boulder $20): roll only on graphic-$40 cells ($c50e=$40)
    call CheckCreatureActive
    jr z, .L_02_5f08
    jp MoveCreatureAndSync
.L_02_5f08:
    ld a, $40
    ld [wCreatureOnlyGraphic], a
    ld a, $ff
    ld [wBoulderContactFlag], a
    ld a, l
    and a, $f0
    ld d, a
    or a, $0e
    ld l, a
    ld a, [hl]
    ld e, a
    call CheckBoxedIn
    push af
    push hl
    ld a, e
    and a, $03
    ld b, a
    ld hl, D_02_65b7
.L_02_5f27:
    ld a, [hl+]
    ld c, a
    and a, $03
    cp a, b
    jr nz, .L_02_5f27
    pop hl
    pop af
    ld a, c
    jr nz, .L_02_5f3f
    res 6, [hl]
    res 7, [hl]
    bit 7, e
    jr nz, .L_02_5f47
.L_02_5f3b:
    rrca
    rrca
    jr .L_02_5f47
.L_02_5f3f:
    set 7, [hl]
    bit 6, [hl]
    set 6, [hl]
    jr z, .L_02_5f3b
.L_02_5f47:
    ld c, a
    ld b, a
    push hl
    ld l, d
.L_02_5f4b:
    call TryMoveCreature
    or a, a
    jr nz, .L_02_5f5c
    dec l
    ld a, b
    rlca
    rlca
    ld b, a
    cp a, c
    jr nz, .L_02_5f4b
    pop hl
    jr .L_02_5f66
.L_02_5f5c:
    pop hl
    ld a, b
    and a, $03
    ld b, a
    ld a, [hl]
    and a, $fc
    or a, b
    ld [hl], a
.L_02_5f66:
    ld a, [wBoulderContactFlag]
    inc a
    jr z, .L_02_5f72
    call CheckPlayerAdjacent
    call CreatureMeleeAttack
.L_02_5f72:
    xor a, a
    ld [wCreatureOnlyGraphic], a
    ld [wBoulderContactFlag], a
    ret
CheckBoxedIn::  ; hl=slot+4: scan the 4 orthogonal neighbours via IsCellBlockedOrOccupied; Z = any blocked/occupied or at map edge
    push de
    push hl
    ld a, l
    and a, $f0
    ld l, a
    ld a, [hl+]
    ld b, a
    ld a, [hl]
    swap a
    or a, b
    ld l, a
    ld b, a
    ld h, $c6
    and a, $0f
    jr z, .L_02_5fbc
    cp a, $0f
    jr z, .L_02_5fbc
    inc l
    ld a, [hl]
    call IsCellBlockedOrOccupied
    jr z, .L_02_5fbc
    dec l
    dec l
    ld a, [hl]
    call IsCellBlockedOrOccupied
    jr z, .L_02_5fbc
    ld a, l
    and a, $f0
    jr z, .L_02_5fbc
    cp a, $f0
    jr z, .L_02_5fbc
    ld a, l
    sub a, $0f
    ld l, a
    ld a, [hl]
    call IsCellBlockedOrOccupied
    jr z, .L_02_5fbc
    ld a, l
    add a, $20
    ld l, a
    ld a, [hl]
    call IsCellBlockedOrOccupied
.L_02_5fbc:
    pop hl
    pop de
    ret
IsCellBlockedOrOccupied::  ; A=cell graphic
    push de
    ld de, CheckCellPassability
    call FarCallBank1
    jr z, .L_02_5fd0
    ldh a, [hPlayerCell]
    cp a, l
    jr z, .L_02_5fd0
    ldh a, [$ff97]
    cp a, l
.L_02_5fd0:
    pop de
    ret
CreatureMeleeAttack::  ; hl=slot+4: call DamagePlayer (0:05c0) unless slot byte10 bit7 (person); the creature melee hit
    push hl
    ld a, l
    and a, $f0
    or a, $0a
    ld l, a
    ld a, [hl]
    bit 7, a
    jr nz, .L_02_5fe4
    ld de, DamagePlayer
    call FarCallBank1
.L_02_5fe4:
    pop hl
    ret
FindFreeCreatureSlot::  ; cross-lane B4: scan $d000 slots (step $10) for byte0 = $ff; two-player starts at $d010; returns free slot or $ff
    ld bc, wCreatureSlots
    ld a, [wTwoPlayer]
    or a, a
    jr z, .L_02_5ff1
    ld c, $10
.L_02_5ff1:
    ld a, [bc]
    cp a, $ff
    ret z
    ld a, c
    add a, $10
    ld c, a
    jr nz, .L_02_5ff1
    or a, $ff
    ret
CreatureDodgeProjectile::  ; hl=slot+4: scan projectile targets $cd20 for a near player-owned shot
    push hl
    ld a, l
    and a, $f0
    ld b, a
    swap a
    rlca
    or a, $00
    ld e, a
    ld d, $cd
    ld hl, wProjectileTargets
.L_02_600e:
    ld c, $02
    ld a, [de]
    sub a, [hl]
    inc l
    add a, $05
    cp a, $0a
    jr c, .L_02_602e
    ld c, $00
    inc e
    ld a, [de]
    dec e
    sub a, [hl]
    add a, $05
    cp a, $0a
    jr c, .L_02_602e
.L_02_6025:
    inc l
    ld a, l
    cp a, $60
    jr nz, .L_02_600e
.L_02_602b:
    pop hl
    xor a, a
    ret
.L_02_602e:
    push hl
    ld a, l
    sub a, $21
    rlca
    rlca
    add a, $05
    ld l, a
    ld h, $d3
    bit 2, [hl]
    jr nz, .L_02_6048
    inc l
    inc l
    ld a, [hl]
    and a, $f0
    cp a, b
    jr nz, .L_02_6048
    pop hl
    jr .L_02_6025
.L_02_6048:
    pop hl
    dec l
    bit 1, c
    jr z, .L_02_6050
    inc l
    inc e
.L_02_6050:
    ld a, [de]
    sub a, [hl]
    jr c, .L_02_6056
    set 0, c
.L_02_6056:
    ld a, c
    pop hl
    push hl
    ld l, b
    xor a, $02
    ld b, a
    call TryMoveCreature
    jr nz, .L_02_6076
    dec l
    ld a, b
    xor a, $01
    ld b, a
    call TryMoveCreature
    jr nz, .L_02_6076
    dec l
    ld a, b
    xor a, $02
    ld b, a
    call TryMoveCreature
    jr z, .L_02_602b
.L_02_6076:
    pop hl
    or a, $ff
    ret
CheckTargetInLine::  ; hl=slot+4: PickCreatureTarget then Z if target on same row/col and <5 cells away (line of fire)
    push hl
    ld a, l
    and a, $f0
    ld l, a
    call PickCreatureTarget
    ld a, [hl+]
    cp a, b
    jr z, .L_02_608d
    ld a, [hl-]
    cp a, c
    jr nz, .L_02_609c
    ld a, b
    jr .L_02_608e
.L_02_608d:
    ld a, c
.L_02_608e:
    sub a, [hl]
    bit 7, a
    jr z, .L_02_6095
    cpl
    inc a
.L_02_6095:
    cp a, $05
    jr nc, .L_02_609c
    xor a, a
    pop hl
    ret
.L_02_609c:
    or a, $ff
    pop hl
    ret
PickCreatureTarget::  ; hl=slot+4: b/c = target col/row; summon active -> random cell
    xor a, a
    ld [wDamageCellFlag], a
    ld a, [wSummonTimer]
    or a, a
    jr z, .L_02_60af
    call Random
    jr .L_02_60b1
.L_02_60af:
    ldh a, [hPlayerCell]
.L_02_60b1:
    ld c, a
    and a, $0f
    ld b, a
    ld a, c
    swap a
    and a, $0f
    ld c, a
    ld a, [wTwoPlayer]
    or a, a
    ret z
    ld a, [wTransitionState]
    bit 1, a
    ret nz
    push hl
    bit 0, a
    jr nz, .L_02_6118
    ld a, [wCreatureSlots]
    sub a, [hl]
    bit 7, a
    jr z, .L_02_60d5
    cpl
    inc a
.L_02_60d5:
    ld d, a
    inc l
    ld a, [$d001]
    sub a, [hl]
    dec l
    bit 7, a
    jr z, .L_02_60e2
    cpl
    inc a
.L_02_60e2:
    ld e, a
    push de
    ld a, b
    sub a, [hl]
    bit 7, a
    jr z, .L_02_60ec
    cpl
    inc a
.L_02_60ec:
    ld d, a
    ld a, c
    inc l
    sub a, [hl]
    bit 7, a
    jr z, .L_02_60f6
    cpl
    inc a
.L_02_60f6:
    ld e, a
    pop hl
    ld a, d
    cp a, e
    jr c, .L_02_60ff
    ld a, d
    ld d, e
    ld e, a
.L_02_60ff:
    ld a, h
    cp a, l
    jr c, .L_02_6106
    ld a, l
    ld l, h
    ld h, a
.L_02_6106:
    cp a, d
    jr c, .L_02_6118
    jr nz, .L_02_6125
    ld a, l
    cp a, e
    jr c, .L_02_6118
    jr nz, .L_02_6125
    call Random
    and a, $10
    jr nz, .L_02_6125
.L_02_6118:
    ld a, [wCreatureSlots]
    ld b, a
    ld a, [$d001]
    ld c, a
    ld a, $01
    ld [wDamageCellFlag], a
.L_02_6125:
    pop hl
    ret
CheckPlayerAdjacent::  ; hl=slot+4: Z if player (or 2P partner) on same cell or orthogonally adjacent; sets wDamageCellFlag $c51f when the partner is the target; A=$ff NZ otherwise
    push hl
    xor a, a
    ld [wDamageCellFlag], a
    ld a, l
    and a, $f0
    inc a
    ld l, a
    ld a, [hl-]
    swap a
    ld b, a
    ld a, [hl]
    pop hl
    or a, b
    ld b, a
    ld a, [wTransitionState]
    rrca
    jr c, .L_02_6159
    ldh a, [hPlayerCell]
    ld c, a
    sub a, b
    or a, a
    ret z
    ld e, $0f
    cp a, $01
    jr z, CheckTargetAligned
    cp a, $ff
    jr z, CheckTargetAligned
    swap e
    cp a, $10
    jr z, CheckTargetAligned
    cp a, $f0
    jr z, CheckTargetAligned
.L_02_6159:
    ld a, [wTwoPlayer]
    or a, a
    jr nz, .L_02_6162
    or a, $ff
    ret
.L_02_6162:
    ld a, [wTransitionState]
    and a, $02
    ret nz
    ld a, $01
    ld [wDamageCellFlag], a
    ld a, [wCreatureSlots]
    ld c, a
    ld a, [$d001]
    swap a
    or a, c
    ld c, a
    sub a, b
    or a, a
    ret z
    ld e, $0f
    cp a, $01
    jr z, CheckTargetAligned
    cp a, $ff
    jr z, CheckTargetAligned
    swap e
    cp a, $10
    jr z, CheckTargetAligned
    cp a, $f0
    ret nz
CheckTargetAligned::  ; Z if the creature shares the target's row or column: the alignment test shared by CheckPlayerAdjacent and CheckPlayerWithinTwo
    ld a, c
    and a, e
    bit 7, e
    jr z, .L_02_6198
    swap a
    jr .L_02_619c
.L_02_6198:
    swap e
    swap b
.L_02_619c:
    ld c, a
    ld a, b
    and a, e
    or a, c
    cp a, $f0
    jr z, .L_02_61aa
    cp a, $0f
    jr z, .L_02_61aa
    xor a, a
    ret
.L_02_61aa:
    or a, $ff
    ret
CheckPlayerWithinTwo::  ; hl=slot+4: like CheckPlayerAdjacent but accepts distance 1 or 2 (orthogonal); Z = player/partner within two cells
    push hl
    xor a, a
    ld [wDamageCellFlag], a
    ld a, l
    and a, $f0
    inc a
    ld l, a
    ld a, [hl-]
    swap a
    ld b, a
    ld a, [hl]
    pop hl
    or a, b
    ld b, a
    ld a, [wTransitionState]
    rrca
    jr c, .L_02_61ef
    ldh a, [hPlayerCell]
    ld c, a
    sub a, b
    or a, a
    ret z
    ld e, $0f
    cp a, $01
    jr z, .L_02_6236
    cp a, $ff
    jr z, .L_02_6236
    cp a, $02
    jr z, .L_02_6236
    cp a, $fe
    jr z, .L_02_6236
    swap e
    cp a, $10
    jr z, .L_02_6236
    cp a, $f0
    jr z, .L_02_6236
    cp a, $20
    jr z, .L_02_6236
    cp a, $e0
    jr z, .L_02_6236
.L_02_61ef:
    ld a, [wTwoPlayer]
    or a, a
    jr nz, .L_02_61f8
    or a, $ff
    ret
.L_02_61f8:
    ld a, [wTransitionState]
    and a, $02
    ret nz
    ld a, $01
    ld [wDamageCellFlag], a
    ld a, [wCreatureSlots]
    ld c, a
    ld a, [$d001]
    swap a
    or a, c
    ld c, a
    sub a, b
    or a, a
    ret z
    ld e, $0f
    cp a, $01
    jr z, .L_02_6236
    cp a, $ff
    jr z, .L_02_6236
    cp a, $02
    jr z, .L_02_6236
    cp a, $fe
    jr z, .L_02_6236
    swap e
    cp a, $10
    jr z, .L_02_6236
    cp a, $f0
    jr z, .L_02_6236
    cp a, $20
    jr z, .L_02_6236
    cp a, $e0
    jr z, .L_02_6236
    ret nz
.L_02_6236:
    jp CheckTargetAligned
StepTowardTarget::  ; hl=slot+4
    push hl
    ld a, l
    and a, $f0
    ld l, a
    push de
    call PickCreatureTarget
    pop de
    ld a, [wForcedTargetCell]
    or a, a
    jr z, .L_02_6253
    ld c, a
    and a, $0f
    ld b, a
    ld a, c
    swap a
    and a, $0f
    ld c, a
.L_02_6253:
    ld d, b
    ld a, c
    ld [$c530], a
    ld a, [hl+]
    ld b, a
    ld a, [hl-]
    ld c, a
    ld a, d
    sub a, b
    jr nz, .L_02_6262
    res 0, e
.L_02_6262:
    ld b, $0d
    bit 7, a
    jr z, .L_02_626c
    res 0, b
    cpl
    inc a
.L_02_626c:
    ld d, a
    ld a, [$c530]
    sub a, c
    jr nz, .L_02_6275
    res 0, e
.L_02_6275:
    bit 7, a
    jr z, .L_02_627d
    res 2, b
    cpl
    inc a
.L_02_627d:
    bit 1, e
    jr z, .L_02_6287
    push af
    ld a, b
    xor a, $05
    ld b, a
    pop af
.L_02_6287:
    bit 0, e
    jr nz, .L_02_628e
    cp a, d
    jr .L_02_6290
.L_02_628e:
    cp a, d
    ccf
.L_02_6290:
    jr c, .L_02_629f
    ld a, b
    rrca
    rrca
    and a, $03
    ld c, a
    ld a, b
    rlca
    rlca
    and a, $0c
    or a, c
    ld b, a
.L_02_629f:
    call TryMoveCreature
    jr nz, .L_02_62ac
    rrc b
    rrc b
    dec l
    call TryMoveCreature
.L_02_62ac:
    pop hl
    ret
CheckCreatureActive::  ; cross-lane B4: a = slot offset; hl=$d000+a-1; OR bytes [hl-1] and [hl]; Z = both zero (creature absent); 21 callers
    ld h, $d0
    ld l, a
    dec l
    ld a, [hl-]
    or a, [hl]
    ret
MoveCreatureAndSync::  ; cross-lane B4: two-player link sync (QueueEventByte) then ApplyCreatureVelocity; single-player falls into ApplyCreatureVelocity
    ld a, [wTwoPlayer]
    or a, a
    jr z, ApplyCreatureVelocity
    ld a, l
    swap a
    and a, $0f
    or a, $40
    ld b, a
    ld a, [hl+]
    ld d, a
    ld a, [hl-]
    ld e, a
    or a, a
    jr z, .L_02_62d4
    cp a, $10
    jr z, .L_02_62e4
    cp a, $f0
    jr z, .L_02_62e4
    jr ApplyCreatureVelocity
.L_02_62d4:
    ld a, d
    cp a, $10
    jr z, .L_02_62df
    cp a, $f0
    jr z, .L_02_62df
    jr ApplyCreatureVelocity
.L_02_62df:
    rlca
    jr c, .L_02_62eb
    jr .L_02_62e9
.L_02_62e4:
    set 5, b
    rlca
    jr c, .L_02_62eb
.L_02_62e9:
    set 4, b
.L_02_62eb:
    ld a, b
    call QueueEventByte
    dec l
    dec l
    dec l
    ld a, [hl-]
    swap a
    or a, [hl]
    inc l
    inc l
    inc l
    inc l
    call QueueEventByte
ApplyCreatureVelocity::  ; cross-lane B4: integrate slot velocity bytes into position; update OAM at $c0a0; send link packets; trigger ApplyTriggers on cell change
    push hl
    dec l
    ld a, [hl+]
    or a, a
    jr nz, .L_02_6305
    ld a, $a0
.L_02_6305:
    ld e, a
    ld d, $c0
    ld a, [hl]
    or a, a
    jr z, .L_02_6341
    inc e
    bit 7, a
    jr nz, .L_02_6329
    dec a
    ld [hl], a
    or a, a
    jr nz, .L_02_631d
    dec l
    dec l
    dec l
    dec l
    ld a, [hl]
    inc a
    ld [hl], a
.L_02_631d:
    ld a, [de]
    inc a
    ld [de], a
    inc e
    inc e
    inc e
    inc e
    ld a, [de]
    inc a
    ld [de], a
    jr .L_02_6378
.L_02_6329:
    inc a
    ld [hl], a
    or a, a
    jr nz, .L_02_6335
    dec l
    dec l
    dec l
    dec l
    ld a, [hl]
    dec a
    ld [hl], a
.L_02_6335:
    ld a, [de]
    dec a
    ld [de], a
    inc e
    inc e
    inc e
    inc e
    ld a, [de]
    dec a
    ld [de], a
    jr .L_02_6378
.L_02_6341:
    inc l
    ld a, [hl]
    or a, a
    jr z, .L_02_6378
    bit 7, a
    jr nz, .L_02_6362
    dec a
    ld [hl], a
    or a, a
    jr nz, .L_02_6356
    dec l
    dec l
    dec l
    dec l
    ld a, [hl]
    inc a
    ld [hl], a
.L_02_6356:
    ld a, [de]
    inc a
    ld [de], a
    inc e
    inc e
    inc e
    inc e
    ld a, [de]
    inc a
    ld [de], a
    jr .L_02_6378
.L_02_6362:
    inc a
    ld [hl], a
    or a, a
    jr nz, .L_02_636e
    dec l
    dec l
    dec l
    dec l
    ld a, [hl]
    dec a
    ld [hl+], a
.L_02_636e:
    ld a, [de]
    dec a
    ld [de], a
    inc e
    inc e
    inc e
    inc e
    ld a, [de]
    dec a
    ld [de], a
.L_02_6378:
    pop hl
    ld a, [wLinkRole]
    cp a, $80
    ret z
    ld a, [wRecordsSwapped]
    or a, a
    ret nz
    ld a, [hl+]
    or a, [hl]
    dec l
    or a, a
    ret nz
    ld a, [wCreatureTriggerFlag]
    or a, a
    ret z
    push hl
    push de
    push bc
    ld a, l
    and a, $f0
    ld l, a
    ld a, [hl+]
    ld c, a
    ld a, [hl]
    swap a
    or a, c
    ld l, a
    ld h, $c6
    ld a, [hl]
    ld de, ApplyTriggers
    call FarCallBank1
    pop bc
    pop de
    pop hl
    ret
CreatureRandomWalk::  ; cross-lane B4: pick random direction (StepLfsr & 3); try up to 4 directions via TryMoveCreature
    push hl
    ld a, l
    and a, $f0
    ld l, a
    call Random
    and a, $03
    ld c, a
    ld b, a
.L_02_63b5:
    call TryMoveCreature
    jr nz, .L_02_63c3
    dec l
    ld a, b
    inc a
    and a, $03
    ld b, a
    cp a, c
    jr nz, .L_02_63b5
.L_02_63c3:
    pop hl
    ret
TryMoveCreature::  ; cross-lane B4: hl = slot coord ptr; b = direction; compute adjacent cell; check $c6xx occupancy via CheckCellPassable; update coords on success
    ld a, [hl+]
    ld e, a
    bit 1, b
    jr nz, .L_02_63de
    bit 0, b
    jr nz, .L_02_63d5
    or a, a
    jr z, .L_02_63fa
    dec a
    jr .L_02_63da
.L_02_63d5:
    cp a, $0f
    jr z, .L_02_63fa
    inc a
.L_02_63da:
    ld e, a
    ld a, [hl]
    jr .L_02_63ee
.L_02_63de:
    ld a, [hl]
    bit 0, b
    jr nz, .L_02_63e9
    or a, a
    jr z, .L_02_63fa
    dec a
    jr .L_02_63ee
.L_02_63e9:
    cp a, $0f
    jr z, .L_02_63fa
    inc a
.L_02_63ee:
    swap a
    add a, e
    ld e, a
    ld d, $c6
    ld a, [de]
    call CheckCellPassable
    jr nz, .L_02_63fc
.L_02_63fa:
    xor a, a
    ret
.L_02_63fc:
    inc l
    inc l
    inc l
    bit 1, b
    jr nz, .L_02_6410
    bit 0, b
    jr nz, .L_02_640c
    ld a, $f0
.L_02_6409:
    ld [hl], a
    jr .L_02_6418
.L_02_640c:
    ld a, $10
    jr .L_02_6409
.L_02_6410:
    inc l
    bit 0, b
    jr nz, .L_02_641b
    ld a, $f0
.L_02_6417:
    ld [hl-], a
.L_02_6418:
    or a, $ff
    ret
.L_02_641b:
    ld a, $10
    jr .L_02_6417
UpdateCreatureOamFacing::  ; hl=slot+4: pick the OAM tile from graphic byte2 (+8 side frame) and flip attr from velocity bytes4/5
    push hl
    ld a, l
    and a, $f0
    or a, $03
    ld l, a
    ld a, [hl-]
    or a, a
    jr z, .L_02_6487
    ld e, a
    ld c, $00
    ld a, [hl+]
    bit 0, a
    jr nz, .L_02_6440
    bit 7, a
    jr nz, .L_02_6487
    cp a, $68
    jr c, .L_02_643e
    cp a, $80
    jr c, .L_02_6440
.L_02_643e:
    or a, $80
.L_02_6440:
    ld b, a
    inc l
    ld a, [hl+]
    or a, a
    jr z, .L_02_6457
    ld d, a
    bit 0, b
    jr nz, .L_02_644f
    ld a, b
    add a, $08
    ld b, a
.L_02_644f:
    bit 7, d
    jr z, .L_02_6460
    ld c, $20
    jr .L_02_6460
.L_02_6457:
    bit 0, b
    jr nz, .L_02_6487
    ld a, [hl]
    bit 7, a
    jr z, .L_02_6468
.L_02_6460:
    bit 0, b
    jr nz, .L_02_6468
    ld a, b
    add a, $08
    ld b, a
.L_02_6468:
    ld h, $c0
    ld l, e
    res 0, b
    ld d, b
    inc b
    inc b
    ld e, b
    bit 5, c
    jr z, .L_02_6478
    ld a, d
    ld d, e
    ld e, a
.L_02_6478:
    inc l
    inc l
    ld a, d
    cp a, [hl]
    jr z, .L_02_6487
    ld [hl+], a
    ld a, c
    ld [hl+], a
    inc l
    inc l
    ld a, e
    ld [hl+], a
    ld a, c
    ld [hl], a
.L_02_6487:
    pop hl
    ret
CreatureFireProjectile::  ; hl=slot+4
    ldh [hBitBuffer], a
    push hl
    ld a, l
    and a, $f0
    ld c, a
    or a, $0a
    ld l, a
    ld a, [hl+]
    rla
    jr nc, .L_02_6499
.L_02_6497:
    pop hl
    ret
.L_02_6499:
    inc l
    inc l
    inc l
    inc l
    ld a, [hl]
    or a, a
    jr nz, .L_02_6497
    ld l, c
    call PickCreatureTarget
    ld a, [hl+]
    cp a, b
    jr z, .L_02_6518
    ld a, [hl-]
    cp a, c
    jr z, .L_02_650e
    ld a, [wDamageCellFlag]
    or a, a
    jr z, .L_02_64d5
    ld a, [$d004]
    or a, a
    jr z, .L_02_64c3
    ld d, $ff
    rlca
    jr c, .L_02_64c0
    ld d, $01
.L_02_64c0:
    ld a, d
    add a, b
    ld b, a
.L_02_64c3:
    ld a, [$d005]
    or a, a
    jr z, .L_02_64ec
    ld d, $ff
    rlca
    jr c, .L_02_64d0
    ld d, $01
.L_02_64d0:
    ld a, d
    add a, c
    ld c, a
    jr .L_02_64ec
.L_02_64d5:
    ld a, [wSummonTimer]
    or a, a
    jr z, .L_02_64e0
    call Random
    jr .L_02_64e2
.L_02_64e0:
    ldh a, [$ff97]
.L_02_64e2:
    ld c, a
    and a, $0f
    ld b, a
    ld a, c
    swap a
    and a, $0f
    ld c, a
.L_02_64ec:
    ld a, [hl+]
    cp a, b
    jr z, .L_02_6518
    ld a, [hl-]
    cp a, c
    jr z, .L_02_650e
    ldh a, [hBitBuffer]
    or a, a
    jr z, .L_02_6497
    ld a, [hl+]
    sub a, b
    bit 7, a
    jr z, .L_02_6501
    cpl
    inc a
.L_02_6501:
    ld d, a
    ld a, [hl]
    sub a, c
    bit 7, a
    jr z, .L_02_650a
    cpl
    inc a
.L_02_650a:
    cp a, d
    jr c, .L_02_6518
    dec l
.L_02_650e:
    ld c, $10
    ld a, [hl]
    cp a, b
    jr c, .L_02_6521
    ld c, $20
    jr .L_02_6521
.L_02_6518:
    ld b, c
    ld c, $80
    ld a, [hl-]
    cp a, b
    jr c, .L_02_6521
    ld c, $40
.L_02_6521:
    ldh a, [hPlayerCell]
    push af
    ld a, [wActivePlayer]
    push af
    ld a, c
    ld [wActivePlayer], a
    ld a, [hl+]
    ld c, a
    ld a, [hl-]
    swap a
    or a, c
    ldh [hPlayerCell], a
    ld a, l
    add a, $0a
    ld l, a
    and a, $f0
    ld b, a
    swap a
    or a, $e0
    ld [wSpriteAnimIdx], a
    ld a, [hl]
    ld de, FireProjectileFar
    call FarCallBank1
    pop af
    ld [wActivePlayer], a
    pop af
    ldh [hPlayerCell], a
    pop hl
    ret
CheckCellPassable::  ; cross-lane B4: save de to $c557/$c558; call bank-1 $055c via 0:060e trampoline; Z = passable
    push af
    ld a, e
    ld [$c557], a
    ld a, d
    ld [$c558], a
    pop af
    ld de, CheckCellForSpawn
    jp FarCallBank1
UpdateCreatureMotion::  ; cross-lane B4: ld hl=$d009 then fall into CreatureMotionLoop; called from 0:15b3
    ld hl, $d009
CreatureMotionLoop::  ; cross-lane B4: iterate slots; dispatch via table $65f7 (mostly simple move helpers)
    push hl
    ld a, [hl-]
    cp a, $ff
    jr z, CreatureMotionNext
    ld c, a
    dec l
    ld a, [hl-]
    add a, [hl]
    ld [hl], a
    jr nc, CreatureMotionNext
    ld a, c
    and a, $80
    ld [wCreatureTriggerFlag], a
    ld a, c
    and a, $7f
    ld b, l
    ld hl, CreatureMotionNext
    push hl
    rlca
    add a, $f7
    ld e, a
    ld a, $65
    adc a, $00
    ld d, a
    ld a, [de]
    ld l, a
    inc de
    ld a, [de]
    ld h, a
    ld a, b
    jp hl
CreatureMotionNext::  ; cross-lane B4: advance hl to next slot (+$10); loop until carry
    pop hl
    ld a, l
    add a, $10
    ld l, a
    jr nc, CreatureMotionLoop
    ret
CreatureMoveStep::  ; cross-lane B4: if CheckCreatureActive then ApplyCreatureVelocity twice (motion handler)
    call CheckCreatureActive
    ret z
    call ApplyCreatureVelocity
    ld a, [hl+]
    or a, [hl]
    dec l
    or a, a
    ret z
    jp ApplyCreatureVelocity
CreatureMoveOnce::  ; cross-lane B4: if CheckCreatureActive then ApplyCreatureVelocity once (motion handler)
    call CheckCreatureActive
    ret z
    jp ApplyCreatureVelocity
D_02_65ae::
    INCBIN "assets/bank_02/65ae.bin"
D_02_65b7::
    INCBIN "assets/bank_02/65b7.bin"
    dw AiBat
    dw AiBouncerShooter
    dw AiTeleporter
    dw AiThief
    dw AiChaser
    dw AiSkirmisher
    dw AiSlime
    dw AiSentryShooter
    dw AiSpider
    dw AiRat
    dw AiMimic
    dw AiSkeletonShooter
    dw AiSkeletonShooterAlt
    dw AiChaseShooter
    dw AiChaseShooterFar
    dw AiGuardShooter
    dw AiPackFollower
    dw AiWanderChaser
    dw AiSentryShooterFar
    dw AiCobra
    dw AiBoulder
    dw AiWaterCobra
    dw AiSquid
    dw AiWanderShooter
    INCBIN "assets/bank_02/65eb.bin"
    dw AiBomb
    dw AiSkirmisherAlt
    dw AiWaterLurker
    dw CreatureMoveStep
    dw CreatureMoveOnce
    dw CreatureMoveOnce
    dw CreatureMoveStep
    dw CreatureMoveOnce
    dw CreatureMoveOnce
    dw CreatureMoveOnce
    INCBIN "assets/bank_02/6605.bin"
D_02_6833::
    INCBIN "assets/bank_02/6833.bin"
D_02_6b33::
    INCBIN "assets/bank_02/6b33.bin"
