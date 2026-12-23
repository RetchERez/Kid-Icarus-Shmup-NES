; Fixed bank $F900: stage loading and order. $A0 = area (2, 4, 6 worlds 1-3; 3, 5, 7 fortresses; 8 the final stage), $0130 = stage 0-2.
        jmp LoadStage           ; $F900
        jmp StageNext           ; $F903
        jmp StageWorld          ; $F906
        jmp PauseWorld          ; $F909
        jmp PauseDigit          ; $F90C
        jmp RoomFly             ; $F90F
        jmp FortStart           ; $F912
        jmp PitStart            ; $F915

StageWorld:                     ; A = world 0-3 of the area ($A0 2,3 -> 0; 4,5 -> 1; 6,7 -> 2; 8 -> 3)
        lda $A0
        lsr a
        sec
        sbc #1
        rts

PauseWorld:                     ; pause map: Y = world + 1
        jsr StageWorld
        tay
        iny
        rts
PauseDigit:                     ; pause map digits: Y = 0 world, 1 stage (fortress = the fourth)
        cpy #0
        beq StageWorld
        lda $A0
        lsr a
        bcs @f
        lda $0130
        rts
@f:     lda #3
        rts

LoadStage:                      ; the stage's data block -> cartridge RAM $6100-$6DFF (the game itself never uses $6100-$6FF9)
        lda $0100
        and #$7F
        sta $2000
        jsr StageWorld
        sta $00
        asl a
        clc
        adc $00
        adc $0130               ; stage number 0-8, four to a bank
        pha
        lsr a
        lsr a
        tax
        lda Banks,x
        jsr $C17F
        pla
        and #3
        asl a
        asl a
        asl a
        asl a
        ora #$80
        sta $01
        lda #$61
        sta $03
        lda #0
        sta $00
        sta $02
        tay
        ldx #13
@copy:  lda ($00),y
        sta ($02),y
        iny
        bne @copy
        inc $01
        inc $03
        dex
        bne @copy
        lda #0
@clr:   sta $6E00,y
        cpy #$F0
        bcs @no
        sta $6F00,y
@no:    iny
        bne @clr
        jsr Full
        lda #10
        jsr $C17F
        lda $0100
        sta $2000
        lda #$0A                ; the two instructions this call replaced
        sta $A5
        rts
Banks:  .byte 8, 13, 14

Full:   lda #4                  ; end-game Pit: the full health bar
        sta $AA
        lda #$27
        sta $A6
        rts

FortStart:
        jsr $C453
        jmp Full

StageNext:                      ; after the exit door: the next stage, or the world's fortress
        inc $0130
        lda $0130
        cmp #3
        bcc @s
        inc $A0
        lda #0
        sta $0130
@s:     lda #0
        sta $38
        jmp $C06D

RoomFly:                        ; Pit in a bonus room: probes, fire, the flying move, hot spring and spikes
        jsr $DFB8
        jsr $CF48
        jsr $CD72
        jmp $CF66

PitStart:
        ldx #$20
        lda $6108
        sta $0720
        lda #0
        sta $0722
        lda $6107
        sta $0723
        jmp $C3BF

