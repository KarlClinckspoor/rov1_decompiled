INCLUDE "src/hardware.inc"
INCLUDE "src/constants.inc"

SECTION "bank01", ROMX[$4000], BANK[1]

TwoPlayerMainLoop::  ; slave main loop: dequeue link commands and dispatch; on empty queue wait VBlank and run the per-frame sprite update
    xor a, a
    ldh [hJoyHeld], a
    ldh [hJoyEdge], a
    ld a, [wLinkCooldown]
    or a, a
    call z, ReadJoypad
    ld a, [wTransitionState]
    or a, a
    jr z, .L_01_402d
    xor a, a
    ldh [hJoyHeld], a
    ldh [hJoyEdge], a
    ld a, [$d003]
    or a, a
    jr nz, .L_01_402d
    ld a, [wCreatureSlots]
    ld b, a
    ld a, [$d001]
    swap a
    or a, b
    call SetScrollFromCell
    call UpdateScrollStrips
.L_01_402d:
    ldh a, [hJoyEdge]
    bit 3, a
    jr z, .DispatchLoop
    xor a, a
    call LinkRequestRecordExchange
.DispatchLoop:  ; dequeue head: poll a command byte and test it against the dispatch table
    ld a, [wEventQueueRead]
    ld b, a
    ld a, [wEventQueueWrite]
    sub a, b
    bit 7, a
    jr z, .L_01_4047
    ld a, $ce
    ldh [hJoyHeld], a
.L_01_4047:
    call LinkPollQueueByte
    jp z, .OnQueueEmpty
    or a, a
    jr z, .DispatchLoop
    cp a, $fb
    jp nz, .CheckFa
    ld a, $01
    ld [wDmaInhibit], a
    ld [wLinkBulkRx], a
    xor a, a
    ldh [rBGP], a
    ldh [rOBP0], a
    ld [wPartnerFallen], a
    dec a
    ld [wDialogState], a
.FbReceiveBlock:  ; $FB: receive the state blocks (retry head on checksum mismatch)
    ld hl, wCreatureSlots
    ld c, $00
    ld d, $00
    call LinkReceiveBlock
    ld h, $c6
    call LinkReceiveBlock
    ld hl, wFloorItems
    ld c, $10
    call LinkReceiveBlock
    ld hl, hSlotGfx
    ld c, $10
    call LinkReceiveBlock
    ld hl, wScrollFillTile
    ld c, $01
    call LinkReceiveBlock
    ld hl, wOamSpriteGfx
    ld c, $10
    call LinkReceiveBlock
    ld hl, $c71f
    ld c, $01
    call LinkReceiveBlock
    ld hl, hBitBuffer
    ld c, $01
    call LinkReceiveBlock
    ld hl, wAreaId
    ld c, $01
    call LinkReceiveBlock
    ld hl, wObjTableByHeader
    ld c, $01
    call LinkReceiveBlock
    call LinkWaitQueueByte
    cp a, d
    jr z, .FbChecksumOk
    call LinkDelay
    ld a, $f0
    ld [wJoyTx], a
    call LinkWaitJoyTxSent
.L_01_40c9:
    call LinkWaitQueueByte
    cp a, $fb
    jr nz, .L_01_40c9
    jr .FbReceiveBlock
.FbChecksumOk:  ; $FB checksum matched: ack $F1
    call LinkDelay
    call LinkDelay
    ld a, $f1
    ld [wJoyTx], a
    call LinkWaitJoyTxSent
    ld a, $f1
    ld [wJoyTx], a
    call LinkWaitJoyTxSent
    xor a, a
    ld [wJoyTx], a
    ld [wLinkBulkRx], a
    ldh a, [hBitBuffer]
    call SetScrollFromCell
    call LcdOff
    ld hl, wProjectileRecords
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
    call DrawFloorItems
    call LoadAreaSprites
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
    call LinkWaitJoyTxSent
    call LinkDelay
    dec c
    jr nz, .L_01_413a
    call LinkDelay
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
    jr .DispatchDone
.CheckFa:  ; command $FA: move player to cell
    cp a, $fa
    jr nz, .CheckF9
    call LinkWaitQueueByte
    call SetScrollFromCell
    call UpdatePlayerCell
    call UpdateScrollStrips
    ldh a, [hPlayerCell]
    ld l, a
    ld h, $c6
    ld a, [hl]
    ldh [$ff96], a
    call PickUpFloorItem
    jr .DispatchDone
.CheckF9:  ; command $F9: place tile at cell + load its graphics
    cp a, $f9
    jr nz, .CheckF8
    call LinkWaitQueueByte
    ld l, a
    ld h, $c6
    call LinkWaitQueueByte
    and a, $7f
    ld [hl], a
    ld h, a
    ld a, $01
    ld [wDmaInhibit], a
    call DrawGraphicAtCell
    ld a, $02
    ld [wDmaInhibit], a
    jr .DispatchDone
.CheckF8:  ; command $F8: show wait-for-partner screen
    cp a, $f8
    jr nz, .CheckF6
    call LinkShowWaitForPartnerScreen
.L_01_41a4:
    call LinkWaitQueueByte
    cp a, $f7
    jr nz, .L_01_41a4
    call RestoreGameScreen
.DispatchDone:  ; jump to DispatchNext
    jp .DispatchNext
.CheckF6:  ; command $F6: place tile at cell
    cp a, $f6
    jr nz, .CheckF5
    call LinkWaitQueueByte
    ld l, a
    call LinkWaitQueueByte
    ld b, a
    ld a, $01
    ld [wDmaInhibit], a
    call PlaceFloorItem
    ld a, $02
    ld [wDmaInhibit], a
    jr .DispatchDone
.CheckF5:  ; command $F5: partner fallen (set wPartnerFallen
    cp a, $f5
    jr nz, .CheckF4
    call LinkWaitQueueByte
    and a, $80
    ld [wPartnerFallen], a
    call ClearCreatureSlot0
    jr .DispatchDone
.CheckF4:  ; command $F4: hide player+partner sprites
    cp a, $f4
    jr nz, .CheckF3
    ld a, $f0
    ld [$c000], a
    ld [$c004], a
    ld [wTransitionState], a
    jr .DispatchDone
.CheckF3:  ; command $F3: show sprites
    cp a, $f3
    jr nz, .CheckCd
.ShowSprites:  ; restore sprite Y=$50 and clear wTransitionState ($F3/$CD target)
    ld a, $50
    ld [$c000], a
    ld [$c004], a
    xor a, a
    ld [wTransitionState], a
    jr .DispatchDone
.CheckCd:  ; command $CD: blank palette then show sprites
    cp a, $cd
    jr nz, .CheckF2
    xor a, a
    ldh [rBGP], a
    ldh [rOBP0], a
    jr .ShowSprites
.CheckF2:  ; command $F2: set partner MP + redraw MP bar
    cp a, $f2
    jr nz, .CheckF1
    call LinkWaitQueueByte
    ld [wMp], a
    call DrawMpBar
    jr .DispatchDone
.CheckF1:  ; command $F1: refresh creature slot at $d3xx
    cp a, $f1
    jr nz, .CheckF0
    call LinkWaitQueueByte
    ld l, a
    ld h, $d3
    call FreeProjectile
.L_01_4227:
    jp .DispatchLoop
.CheckF0:  ; command $F0: set partner HP + redraw HP bar
    cp a, $f0
    jr nz, .CheckA8
    call LinkWaitQueueByte
    ld [wHp], a
    call UpdateHpDisplay
    jr .L_01_4227
.CheckA8:  ; command $A8: register an effect/item in the $c590 table
    cp a, $a8
    jr nz, .CheckA9
    call LinkWaitQueueByte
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
    call RegisterSpriteFlash
    jr .L_01_4227
.CheckA9:  ; command $A9: send own record to the master
    cp a, $a9
    jp nz, .CheckAa
    ld a, $01
    ld [wLinkInhibit], a
    ld [wDmaInhibit], a
    xor a, a
    ld [wLinkCooldown], a
    ld a, [wDialogState]
    cp a, $ff
    jr z, .A9SendRecord
    or a, a
    jr z, .L_01_429a
    dec a
    jr nz, .L_01_427f
    ld a, [wTalkRecord]
    call CollectRune
    jr .A9SendRecord
.L_01_427f:
    dec a
    jr nz, .L_01_428a
    call ShowTalkRecord
    call ResetPlayerForRespawn
    jr .A9SendRecord
.L_01_428a:
    dec a
    jr nz, .A9SendRecord
    ld a, [wTalkCell]
    ldh [hBitBuffer], a
    ld a, [wTalkRecord]
    call ShowTalkRecord
    jr .A9SendRecord
.L_01_429a:
    call ShowStatusScreen
.A9SendRecord:  ; $A9: send $CC
    ld de, wJoyTx
    ld a, $cc
    ld [de], a
    call LinkWaitJoyTxSent
    ld c, $06
.L_01_42a8:
    call WaitVBlank
    dec c
    jr nz, .L_01_42a8
    xor a, a
    ld [wLinkInhibit], a
    ld a, $aa
    ld [de], a
    call LinkWaitJoyTxSent
    ld a, [wAItem]
    call LinkSendRecordByte
    ld a, [wBItem]
    call LinkSendRecordByte
    ld hl, wPlayerRecord
    ld c, $20
.A9SendRecordLoop:  ; send the 32 record bytes via LinkSendRecordByte
    ld a, [hl+]
    call LinkSendRecordByte
    dec c
    jr nz, .A9SendRecordLoop
    ld a, [wMp]
    call LinkSendRecordByte
    ld a, [wHp]
    call LinkSendRecordByte
    ld a, [$c547]
    call LinkSendRecordByte
    ld a, $ff
    ld [$c547], a
    ld [wDmaInhibit], a
    ld [wDialogState], a
    jp TwoPlayerMainLoop
.CheckAa:  ; command $AA: play sfx $25 and request record exchange
    cp a, $aa
    jr nz, .CheckAb
    xor a, a
    ld [wSfxMute], a
    call PlaySfx25
    ld a, $02
    ld [wSfxMute], a
    call LinkRequestRecordExchange
.L_01_4303:
    jp .DispatchLoop
.CheckAb:  ; command $AB: spawn creature (cell
    cp a, $ab
    jr nz, .CheckAc
    call LinkWaitQueueByte
    ld e, a
    call LinkWaitQueueByte
    call SpawnCreatureAtCell
    jr .L_01_4303
.CheckAc:  ; command $AC: remove item from inventory
    cp a, $ac
    jr nz, .CheckAd
    call LinkWaitQueueByte
    ld e, $20
    ld hl, wPlayerRecord
.AcSearchLoop:  ; $AC: search inventory + A/B items for the id
    cp a, [hl]
    jr z, .AcRemoveItem
    inc l
    dec e
    jr nz, .AcSearchLoop
    ld hl, wBItem
    cp a, [hl]
    jr z, .AcRemoveItem
    inc l
    cp a, [hl]
    jr nz, .L_01_4303
.AcRemoveItem:  ; $AC: set the found slot to $FF
    ld a, $ff
    ld [hl], a
    call RefreshHudItemIcons
    jr .L_01_4303
.CheckAd:  ; command $AD: receive 3 complemented bytes into $d180
    cp a, $ad
    jr nz, .CheckAe
    ld hl, wScoreEntry
    ld c, $03
.AdReceiveLoop:  ; $AD: receive 3 complemented bytes
    call LinkWaitQueueByte
    cpl
    ld [hl+], a
    dec c
    jr nz, .AdReceiveLoop
    jr .L_01_4303
.CheckAe:  ; command $AE: receive 12 complemented bytes + sfx
    cp a, $ae
    jr nz, .CheckAf
    ld hl, wScoreEntry
    ld c, $0c
.AeReceiveLoop:  ; $AE: receive 12 complemented bytes
    call LinkWaitQueueByte
    cpl
    ld [hl+], a
    dec c
    jr nz, .AeReceiveLoop
    call LinkWaitQueueByte
    ld [wGameCompleted], a
    xor a, a
    ld [wSfxMute], a
    call PlaySfx25
    ld a, $01
    ld [wSfxMute], a
    jp RestartAfterGameOver
.CheckAf:  ; command $AF: play music id
    cp a, $af
    jr nz, .CheckCf
    call LinkWaitQueueByte
    call PlayMusicPreserveAf
    jr .L_01_4303
.CheckCf:  ; command $CF: set talk state and request record exchange
    cp a, $cf
    jr nz, .CheckCe
    call LinkWaitQueueByte
    ld [wTalkRecord], a
    call LinkWaitQueueByte
    ld [wTalkCell], a
    ld a, $03
    call LinkRequestRecordExchange
    jr .L_01_43a1
.CheckCe:  ; command $CE: invoke the bank-2 sound routine via 0:0630
    cp a, $ce
    jr nz, .CheckB0Range
    ld de, LoadRevealIcon
    call FarCallBank2
.L_01_43a1:
    jp .DispatchLoop
.CheckB0Range:  ; commands $B0-$BF: spawn creature with full parameters
    ld b, a
    and a, $f0
    cp a, $b0
    jr nz, .CheckFcRange
    call LinkWaitQueueByte
    ld e, a
    call LinkWaitQueueByte
    ld c, a
    call LinkWaitQueueByte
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
    call FreeProjectile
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
    jr .DispatchNext
.CheckFcRange:  ; commands $FC-$FF: scroll the map one cell by direction
    ld a, b
    and a, $fc
    cp a, $fc
    jr nz, .Check40Range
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
    ld a, [wFrameCounter]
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
    ld [wScrollDir], a
    call BumpSprites
.DispatchNext:  ; common return to the dispatch loop
    jp .DispatchLoop
.Check40Range:  ; commands $40-$7F: set creature slot cell + movement delta
    ld a, b
    and a, $c0
    cp a, $40
    jr nz, .CheckE0Range
    ld h, $d0
    ld a, b
    and a, $0f
    ld d, a
    swap a
    ld l, a
    call LinkWaitQueueByte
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
    jp .DispatchNext
.CheckE0Range:  ; commands $E0-$EF: creature movement tick by direction
    ld a, b
    and a, $f0
    cp a, $e0
    jr nz, .CheckD0Range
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
    call nz, UpdateCreatureOam
.L_01_4507:
    jp .DispatchLoop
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
.CheckD0Range:  ; commands $D0-$DF: update metatile slot at the player cell
    cp a, $d0
    jr nz, .CheckA0Range
    call LinkWaitQueueByte
    ldh [hPlayerCell], a
    ld a, b
    and a, $0f
    ld hl, wFloorItems
    add a, l
    ld l, a
    ld e, $00
    call ClearFloorItemCell
    call UpdatePlayerCell
    jr .L_01_4507
.CheckA0Range:  ; commands $A0-$AE: update player status with record-swap handling
    cp a, $a0
    jr nz, .Check90Range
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
    ld [wActivePlayer], a
    call UpdatePlayerSpriteFrame
    pop af
    and a, $04
    call z, SwapPlayerAndPartner
    jr .L_01_4507
.Check90Range:  ; commands $90-$9F: refresh creature slot
    cp a, $90
    jr nz, .Check80Range
    ld a, b
    swap a
    and a, $f0
    ld c, a
    ld d, $d0
    ld e, a
    ld a, [de]
    inc a
    call nz, KillCreature
    jr .L_01_45a6
.Check80Range:  ; commands $80-$8F: play music for slot if its byte 3 is set
    cp a, $80
    jr nz, .CheckIdleOrUnknown
    call LinkWaitQueueByte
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
    jp .DispatchLoop
.CheckIdleOrUnknown:  ; $00/$F7 idle; otherwise drain bytes until a 0 to resync
    ld a, b
    or a, a
    jr z, .OnQueueEmpty
    cp a, $f7
    jr z, .OnQueueEmpty
.DrainUnknown:  ; unknown command: consume bytes until a 0
    call LinkWaitQueueByte
    or a, a
    jr nz, .DrainUnknown
.OnQueueEmpty:  ; queue empty: wait VBlank
    ldh a, [hVBlankFlag]
    or a, a
    jp z, .DispatchLoop
    xor a, a
    ldh [hVBlankFlag], a
    ld a, [wLinkCooldown]
    or a, a
    jr z, .L_01_45ca
    dec a
    ld [wLinkCooldown], a
.L_01_45ca:
    call AnimateArrowFloors
    call PlayQueuedMusic
    ld hl, $c000
    ld de, $d800
    ld bc, $00a0
    call CopyBytes
    ld hl, wCreatureSlots
    ld de, $d900
    ld bc, $0100
    call CopyBytes
    ld a, $01
    ld [wDmaInhibit], a
    call RefreshOamAndProjectiles
    call UpdateCreatureOamPositions
    call ScrollCreatureSprites
    ld hl, $d003
    ld d, $d8
L_01_45fb::
    ld a, [hl]
    or a, a
    jr z, LinkFinishFrame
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
    ld hl, wSpriteFlashTable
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
LinkFinishFrame::  ; advance the creature-slot copy loop; when done run per-frame updates and restart TwoPlayerMainLoop
    ld a, l
    add a, $10
    ld l, a
    cp a, $03
    jr nz, L_01_45fb
    ld a, $02
    ld [wDmaInhibit], a
    call UpdateFrameCounters
    call UpdateProjectiles
    call UpdatePlayerBlink
    call UpdateSpriteFlashes
    call FarUpdateCreatureMotion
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
    jp TwoPlayerMainLoop
LinkWaitQueueByte::  ; block until a queue byte is available
    push hl
.L_01_467c:
    call LinkPollQueueByte
    jr z, .L_01_467c
    pop hl
    ret
LinkPollQueueByte::  ; non-blocking dequeue: A=byte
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
LinkReceiveBlock::  ; receive C bytes from the queue into [HL]
    push hl
    call LinkPollQueueByte
    pop hl
    jr z, LinkReceiveBlock
    rlc d
    ld [hl+], a
    add a, d
    ld d, a
    dec c
    jr nz, LinkReceiveBlock
    ret
LinkSendRecordByte::  ; encode A (xor $80
    cp a, $4f
    jr nz, .L_01_46a7
    dec a
.L_01_46a7:
    xor a, $80
    ld [de], a
LinkWaitJoyTxSent::  ; spin until wJoyTx is consumed by the slave RX; on ~$2000-loop timeout force-send A via SB/SC=$80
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
LinkRequestRecordExchange::  ; if dialog idle/matching set wDialogState=A
    push bc
    ld b, a
    ld a, [wDialogState]
    cp a, $ff
    jr z, .L_01_46d6
    cp a, b
    jr z, .L_01_46d6
    pop bc
    ret
.L_01_46d6:
    ld a, b
    pop bc
    ld [wDialogState], a
    ld a, $1e
    ld [wLinkCooldown], a
    ld a, $cc
    ld [wJoyTx], a
    jr LinkWaitJoyTxSent
SetScrollFromCell::  ; SCY=(A&$f0)-$40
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
ScrollCreatureSprites::  ; reposition the $d300 creature sprites for the current SCX/SCY; also used by the 1P loop
    ldh a, [rSCX]
    add a, $40
    ld c, a
    ldh a, [rSCY]
    add a, $40
    ld b, a
    ld hl, wProjectileRecords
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
    call FindFreeOamSlot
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
UpdateCreatureOamPositions::  ; per frame: place creature/player OAM sprites from the slots at the current scroll centre (transition state selects slot 1)
    ldh a, [rSCX]
    add a, $40
    ld c, a
    ldh a, [rSCY]
    add a, $40
    ld b, a
    ld hl, wCreatureSlots
    ld a, [wTransitionState]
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
    call FindFreeOamSlot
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
UpdateScrollStrips::  ; detect scroll half-boundary crossings from SCX/SCY and regenerate the affected VRAM edge strip via the tile program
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
    call BuildAndRunTileProgram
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
    call BuildAndRunTileProgram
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
    call BuildAndRunTileProgram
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
    jp BuildAndRunTileProgram
.L_01_4a60:
    ret
BuildAndRunTileProgram::  ; generate a LD SP/PUSH tile-blast program at $D800 for a scroll strip (A=1/3 fill with $C53B metatile; A=2/4 copy shadow) then run it in VBlank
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
    ld a, [wScrollFillTile]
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
.RunTileProgram:  ; local in 1:4a61: save SP to $C54E; wait for VBlank / safe STAT; jp $D800
    ld [$c54e], sp
    ldh a, [rLCDC]
    or a, a
    jr z, .L_01_4b8c
.L_01_4b4d:
    ldh a, [rSTAT]
    and a, $03
    cp a, $01
    jr z, .L_01_4b4d
    ld a, [wLinkRole]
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
FinishTileBlast::  ; restore SP from $C54E/$C54F; re-enable IRQ; set wDmaInhibit=2; ret. target of the generated program's final jp
    ld a, [$c54e]
    ld l, a
    ld a, [$c54f]
    ld h, a
    ld sp, hl
    ldh a, [rLCDC]
    or a, a
    jr z, .L_01_4baa
    ei
    ld a, [wLinkRole]
    cp a, $81
    jr z, .L_01_4baa
    ld a, $02
    ld [wDmaInhibit], a
.L_01_4baa:
    ret
UpdateProjectiles::  ; $d300 projectile engine: move by velocity
    ld hl, wProjectileRecords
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
    call MoveProjectileSprite
    dec l
    inc e
    call MoveProjectileSprite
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
    ld a, [wFrameCounter]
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
    ld a, [wLinkRole]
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
    ld a, [wLinkRole]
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
    call SpawnCellEffect
    jr .L_01_4cd4
.L_01_4cc0:
    call IsCellProjectilePassable
    jr z, .L_01_4cca
    call CheckCellPassability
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
    call AdjustProjectileDir
    inc l
    call AdjustProjectileDir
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
    ld a, [wLinkRole]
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
    ld a, [wLinkRole]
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
    call SpawnRadialBurst
    pop hl
.L_01_4d95:
    jp .L_01_4bb2
.L_01_4d98:
    ld a, [wFrameCounter]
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
MoveProjectileSprite::  ; decrement the velocity magnitude at HL and move the OAM Y/X by its sign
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
AdjustProjectileDir::  ; reflect a projectile direction byte (bit7 = sign) about the cell edge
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
FreeProjectile::  ; zero the 8-byte $d300 record at HL and clear its shadow OAM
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
    ld [wWater0BSlot], a
    ld [wWater0DSlot], a
    ld [wAnim24Slot], a
    ld [wArrow25Slot], a
    ld [wArrow26Slot], a
    ld [wArrow27Slot], a
    ld [wArrow28Slot], a
    ld [wAnim36Slot], a
    inc a
    ld [wAbyssFlag], a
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
    ld [wWater0BSlot], a
    xor a, a
.L_01_4ee4:
    cp a, $0d
    jr nz, .L_01_4eec
    ld a, e
    call DrawWaterCell
.L_01_4eec:
    cp a, $24
    jr nz, .L_01_4ef4
    ld a, e
    ld [wAnim24Slot], a
.L_01_4ef4:
    cp a, $36
    jr nz, .L_01_4efc
    ld a, e
    ld [wAnim36Slot], a
.L_01_4efc:
    cp a, $25
    jr nz, .L_01_4f04
    ld a, e
    ld [wArrow25Slot], a
.L_01_4f04:
    cp a, $26
    jr nz, .L_01_4f0c
    ld a, e
    ld [wArrow26Slot], a
.L_01_4f0c:
    cp a, $27
    jr nz, .L_01_4f14
    ld a, e
    ld [wArrow27Slot], a
.L_01_4f14:
    cp a, $28
    jr nz, .L_01_4f1c
    ld a, e
    ld [wArrow28Slot], a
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
    ld [wAbyssFlag], a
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
    ld a, [wAbyssFlag]
    or a, a
    ret z
    ld hl, wAreaMap
    ld a, [wWater0BSlot]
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
DrawWaterCell::  ; DrawAreaMap helper: draw a water cell using the animated water slot (wWater0DSlot) instead of the static metatile
    push hl
    push de
    push af
    push bc
    rlca
    rlca
    ld d, a
    ld a, [wWater0DSlot]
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
    ld [wWater0DSlot], a
    pop de
    pop hl
    ret
LinkDelay::  ; fixed busy-wait 16 x Delay256; also used at boot
    push bc
    ld c, $10
.L_01_4ffd:
    call Delay256
    dec c
    jr nz, .L_01_4ffd
    pop bc
    ret
UpdateCreatureOam::  ; build a creature's OAM sprite (position/tile/flip/animation) from its slot; HL=creature slot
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
    ld a, [wFrameCounter]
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
RefreshOamAndProjectiles::  ; per frame: clear creature OAM; animate $D300 projectiles; DMA OAM via $FF80. cross-lane B4
    ld hl, $d003
    ld d, $c0
.L_01_506f:
    ld a, [hl]
    cp a, $ff
    jr z, .L_01_507a
    or a, a
    jr z, .L_01_507a
    call FreeCreatureOam
.L_01_507a:
    ld a, l
    add a, $10
    ld l, a
    jr nc, .L_01_506f
    ld hl, wProjectileRecords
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
    ld a, [wLinkRole]
    cp a, $80
    ret z
    call WaitLY145
    jp $ff80
ResetPlayerForRespawn::  ; restore HP/MP; strip inventory to key items; update HP/MP HUD. cross-lane B4
    call RestoreHpMp
InitPlayerOnRespawn::  ; set player OAM tiles $7c/$7e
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
    call IsKeyDoorItem
    jr nz, .L_01_50e5
    ld a, $ff
    ld [hl], a
.L_01_50e5:
    inc l
    dec c
    jr nz, .L_01_50dc
    ld a, [wAItem]
    call IsKeyDoorItem
    jr nz, .L_01_50f6
    ld a, $ff
    ld [wAItem], a
.L_01_50f6:
    ld a, [wBItem]
    call IsKeyDoorItem
    jr nz, .L_01_5103
    ld a, $ff
    ld [wBItem], a
.L_01_5103:
    ld a, [wChampion]
    or a, a
    jr nz, .L_01_511b
    ld b, $34
    call HasItem
    jr z, .L_01_511b
    ld b, $ff
    call HasItem
    jr nz, .L_01_511b
    dec l
    ld a, $34
    ld [hl], a
.L_01_511b:
    call UpdateHpDisplay
    call DrawMpBar
    jp RefreshHudItemIcons
HasItem::  ; B=item id: Z if it is the B/A item or anywhere in the 32-byte inventory
    ld hl, wBItem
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
IsKeyDoorItem::  ; A in {$1d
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
ClearCreatureSlot0::  ; clear slot 0's OAM and fill $D000-$D00F with $FF (free the first creature slot). cross-lane B4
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
    ld hl, wCreatureSlots
    ld a, $ff
.L_01_5165:
    ld [hl+], a
    dec c
    jr nz, .L_01_5165
    ret
IsCellProjectilePassable::  ; A&$bf in {$3d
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
FindBombableCells::  ; scan the map for graphic $3c cells into the bomb list $c7c0 (0-terminated)
    ld de, wBombCells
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
ResetToOverworld::  ; wAreaSet=0
    xor a, a
    ld b, a
    ld [wAreaSet], a
    ld a, $02
    ld [wReturnArea], a
    ld a, $86
    ld [wReturnCell], a
    ld a, $33
    ret
SpendMp8::  ; B=8 then fall into SpendMp
    ld b, $08
SpendMp::  ; B=MP cost: if MP==0 return 0 (fail); MP-=B (floor 0); A=MP+1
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
IsCellOccupied2P::  ; C=cell: Z if the partner/player (slot0 + facing) occupies it; 1P always returns $ff (free)
    ld a, [wRecordsSwapped]
    or a, a
    jr z, .L_01_51d5
    ld a, [wTransitionState]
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
    ld a, [wTransitionState]
    and a, $02
    ret nz
    ld a, [wCreatureSlots]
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
ReclaimGraphicSlot::  ; fallback when all 16 graphic slots are used: reclaim one by bit-6 variant matching and cell redraw; mechanism partly open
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
SailBoat::  ; boat mode (step on graphic $2B in a surface area): boat sprite + joypad-driven overworld scroll; verified by screenshot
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
    call DrawGraphicAtCell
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
    call AnimateWater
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
    call DrawGraphicAtCell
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
    call PlayQueuedMusic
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
    call EnterAreaFar
    call AnimateWater
    call ShiftScrollForWarp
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
    call AnimateWater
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
    call PlayQueuedMusic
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
    call CopyCellTilePair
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
CopyCellTilePair::  ; copy 2 shadow tiles at HL to VRAM at DE (one row of a cell); the leaf used by RedrawCell
    ld a, [hl+]
    ld [de], a
    inc e
    ld a, [hl]
    ld [de], a
    ret
LoadSurfaceAtlas::  ; save VRAM $9000 to $d800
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
    call SaveScrollSet20
    ld hl, $9c04
    ld de, D_01_550f
    ld b, $09
.L_01_54c1:
    ld c, $04
    push hl
    xor a, a
    call PutMetatileNextCell
.L_01_54c8:
    ld a, [de]
    inc de
    push af
    swap a
    call PutMetatileNextCell
    pop af
    call PutMetatileNextCell
    dec c
    jr nz, .L_01_54c8
    xor a, a
    call PutMetatileNextCell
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
    call WaitJoyRelease
    call WaitForButtonPress
    call LcdOff
    ld de, $9000
    ld hl, $d800
    ld bc, $0400
    call CopyBytes
    jp RestoreScrollAndOam
PutMetatileNextCell::  ; A=tile: PutMetatile at HL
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
ShopBuyPrices::  ; BCD price charged when buying a floor item (indexed by item&$7f); $99 = not for sale
    INCBIN "assets/bank_01/5571_ShopBuyPrices.bin"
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
DirectionBurstTable::  ; 7 direction bytes (&$f0) for SpawnRadialBurst: up-left up-right down-right down-left down up left
    INCBIN "assets/bank_01/681f_DirectionBurstTable.bin"
ProjectileImmunityTable::  ; (type
    INCBIN "assets/bank_01/6826_ProjectileImmunityTable.bin"
ImpassableGraphics::  ; 0-terminated list of cell graphics that block movement (CheckCellPassability)
    INCBIN "assets/bank_01/685f_ImpassableGraphics.bin"
SetSwitchTo1Areas::  ; areas whose warp cells switch to set 1 (FORMATS 7)
    INCBIN "assets/bank_01/6878_SetSwitchTo1Areas.bin"
SetSwitchTo0Areas::  ; areas whose warp cells switch to set 0 (FORMATS 7)
    INCBIN "assets/bank_01/687c_SetSwitchTo0Areas.bin"
SetSwitchTo1Cells::  ; the cells for SetSwitchTo1Areas (FORMATS 7)
    INCBIN "assets/bank_01/6880_SetSwitchTo1Cells.bin"
SetSwitchTo0Cells::  ; the cells for SetSwitchTo0Areas (FORMATS 7)
    INCBIN "assets/bank_01/6884_SetSwitchTo0Cells.bin"
DungeonEntrances::  ; 9 x (area | set<<7
    INCBIN "assets/bank_01/6888_DungeonEntrances.bin"
MetatileGfx::  ; 64 graphics of 4 tiles (2bpp; top-left bottom-left top-right bottom-right)
    INCBIN "assets/bank_01/689b_MetatileGfx.bin"
SurfaceMetatileGfx::  ; graphics used instead of MetatileGfx in the surface areas (index = position in SurfaceGfxRemap)
    INCBIN "assets/bank_01/789b_SurfaceMetatileGfx.bin"
D_01_7e1b::
    INCBIN "assets/bank_01/7e1b.bin"
D_01_7e22::
    INCBIN "assets/bank_01/7e22.bin"
PriceTagLayoutA::  ; price-tag spawn program for shop objects
    INCBIN "assets/bank_01/7e23_PriceTagLayoutA.bin"
PriceTagLayoutB::  ; price-tag spawn program for shop objects
    INCBIN "assets/bank_01/7e3a_PriceTagLayoutB.bin"
CreatureSpawnTable::  ; creature type spawned by object $7f
    INCBIN "assets/bank_01/7e51_CreatureSpawnTable.bin"
SurfaceGfxRemap::  ; graphics drawn from SurfaceMetatileGfx in surface areas (0-terminated)
    INCBIN "assets/bank_01/7e74_SurfaceGfxRemap.bin"
SurfaceAreas::  ; areas that use SurfaceGfxRemap in set 0 ($ff-terminated)
    INCBIN "assets/bank_01/7e8b_SurfaceAreas.bin"
SurfaceAreasTwoPlayer::  ; same for the two-player set
    INCBIN "assets/bank_01/7e95_SurfaceAreasTwoPlayer.bin"
SurfaceAreasSet1::  ; same for set 1
    INCBIN "assets/bank_01/7e98_SurfaceAreasSet1.bin"
CreatureScoreTable::  ; score awarded per creature graphic (AwardKillScore)
    INCBIN "assets/bank_01/7e9b_CreatureScoreTable.bin"
ItemSfxTable::  ; SFX id per item (PlaceFloorItem / pickup)
    INCBIN "assets/bank_01/7eb1_ItemSfxTable.bin"
BitMasks::  ; bit masks $80 $40 $20 $10 $08 $04 $02 $01 (visited-area bitmap)
    INCBIN "assets/bank_01/7ee9_BitMasks.bin"
D_01_7ef1::
    INCBIN "assets/bank_01/7ef1.bin"
D_01_7f63::
    INCBIN "assets/bank_01/7f63.bin"
WaitForPartnerText::  ; Please wait for the <champion> string (B6)
    INCBIN "assets/bank_01/7f98_WaitForPartnerText.bin"
PartnerFallenText::  ; ...who has fallen! string (B6)
    INCBIN "assets/bank_01/7fca_PartnerFallenText.bin"
D_01_7fdc::
    INCBIN "assets/bank_01/7fdc.bin"
