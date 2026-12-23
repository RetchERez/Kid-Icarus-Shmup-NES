; Fixed bank $FE00: the calls between the flight bank (10), the enemy engines (9, 11, 12) and the bonus rooms (bank 6).
        jmp EnemyTramp          ; $FE00
        jmp MainTramp           ; $FE03
        jmp ChEnter             ; $FE06
        jmp ChExit              ; $FE09
SetBank = $C17F
StageWorld = $F906

Engine: jsr StageWorld          ; map this world's enemy engine
        tax
        lda EngBank,x
        jmp SetBank
EngBank: .byte 9, 11, 12

EnemyTramp:                     ; every flight frame, in place of the flight stage's three enemy groups
        jsr Engine
        jsr $8000
        lda #10
        jsr SetBank
        ldy $6FB4               ; a door touched: go in, as the game does ($CD24)
        beq @r
        lda #0
        sta $6FB4
        sty $04D5
        sty $04D6
        lda #$04
        jmp $CA90
@r:     rts

MainTramp:                      ; the flight's main loop, plus the game's bonus room step
        jsr $B5E6
        jmp $EAD7

ChEnter:                        ; a bonus room runs as its own world does: number, bank, routine table
        jsr Engine
        jsr $8003               ; keep the stage's objects
        jsr StageWorld
        sta $012F
        jsr $EB01               ; mirroring
        ldx $012F
        lda RoomLo,x
        sta $00
        lda RoomHi,x
        sta $01
        lda RoomBank,x
        jsr CopyTable
        jmp $8191
ChExit: lda #3
        sta $012F
        jsr $EB01
        lda #$30
        sta $00
        lda #$9C
        sta $01
        lda #10
        jsr CopyTable
        jmp $EEF0
CopyTable:                      ; $7F00-$7F59 <- the table at ($00) in bank A; bank 6 again
        sta $BE
        jsr SetBank
        ldy #$59
@l:     lda ($00),y
        sta $7F00,y
        dey
        bpl @l
        lda #6
        jmp SetBank
RoomBank: .byte 2, 2, 3
RoomLo: .byte $00, $A0, $00
RoomHi: .byte $80, $99, $80
