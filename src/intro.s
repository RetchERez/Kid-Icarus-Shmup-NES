; Bank 10 $8000 (dead world 3 code there): the treasures scene, once per new game
SCENE   = $6FF9
        jmp Intro               ; $8000
        jmp LoadCut             ; $8003
Intro:  lda SCENE               ; start of a sideways stage
        cmp #1
        bne @no
        dec SCENE
        ldx #31                 ; the scene's own colours (the final stage's palettes)
@pal:   lda $BF24,x
        sta $6110,x
        dex
        bpl @pal
        jmp $AC3B               ; "Pit equipped himself with the 3 treasures", then into the stage
@no:    jmp $9C97

; ---- checkpoints. $6FFC = the stage they belong to ($A0 * 4 + $0130), $6FFD = reached (0 none, 1, 2), $6FFE = screens cut off
CP_KEY  = $6FFC
CP_NUM  = $6FFD
CP_CUT  = $6FFE
LoadCut:                        ; load the stage; after a death past a checkpoint it starts there
        jsr $F900
        lda #0
        sta CP_CUT
        lda $A0
        asl a
        asl a
        ora $0130
        cmp CP_KEY
        beq @same
        sta CP_KEY
        lda #0
        sta CP_NUM
@same:  lda CP_NUM
        beq @r
        ldx #0
        cmp #1
        beq @one
        ldx #3
@one:   lda $6109,x             ; first screen
        sta CP_CUT
        lda $610A,x
        sta $6107
        lda $610B,x
        sta $6108
        jsr Cut
@r:     lda #$0A                ; (as the code this replaces)
        sta $A5
        rts

Cut:    lda CP_CUT              ; the three list pointers move on by 2 bytes a screen
        asl a
        clc
        adc $6100
        sta $6100
        sta $6102
        sta $6104
        lda $6101
        adc #0
        sta $6101
        sta $6103
        sta $6105
        lda $6106
        sec
        sbc CP_CUT
        sta $6106
        ldx CP_CUT              ; enemy groups per screen
        ldy #0
@g:     lda $6130,x
        sta $6130,y
        lda $6158,x
        sta $6158,y
        inx
        iny
        cpx #40
        bcc @g
        ldx #0                  ; placed objects: drop those behind, renumber the rest
        ldy #0
@o:     lda $6181,x
        cmp #$FF
        beq @end
        cmp CP_CUT
        bcs @keep
        txa
        clc
        adc #6
        tax
        bne @o
@keep:  lda $6180,x
        sta $6180,y
        lda $6181,x
        sbc CP_CUT              ; (carry is set)
        sta $6181,y
        lda $6182,x
        sta $6182,y
        lda $6183,x
        sta $6183,y
        lda $6184,x
        sta $6184,y
        lda $6185,x
        sta $6185,y
        txa
        clc
        adc #6
        tax
        tya
        clc
        adc #6
        tay
        bne @o
@end:   sta $6181,y
        rts
