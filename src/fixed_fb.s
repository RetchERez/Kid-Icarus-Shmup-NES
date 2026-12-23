; Fixed bank $FB00: new game
        jmp NewGame             ; $FB00
        jmp FlyFrame            ; $FB03
        jmp FlyWalk             ; $FB06
        jmp HeadProbe           ; $FB09
        jmp Thin                ; $FB0C

NewGame:                        ; a game starts: A = its area, $0130 its stage. The treasures scene is due only at the very beginning (1-1), never
        sta $A0                 ; after a password for a later stage
        dey
        ldx #0
        cmp #2
        bne @s
        lda $0130
        bne @s
        inx
@s:     stx $6FF9
        lda #0
        sta $6FFC               ; no checkpoint from an older game
        rts

FlyFrame:                       ; in place of the walking / climbing frames (A) of Pit: the winged ones, facing $1C, flapping
        cpx #$20
        bne @o
        pha
        lda $A0
        cmp #9                  ; the ending keeps its own pictures
        bcs @p
        cmp #2
        bcc @p
        pla
        lda $14
        and #8
        lsr a
        lsr a                   ; 0 / 2
        ora #$28
        bit $1C
        bmi @l
        ora #1
        jmp $CF1B               ; draw it and set the wings
@l:     jmp $CF1B
@p:     pla
@o:     ora #0                  ; (the game's routine starts with a test of A's sign)
        jmp $C4CD

FlyWalk:                        ; as FlyFrame, called at $D2F7 in place of the walk: the walk's own 1-pixel leg shifts, chosen by the
        tay                     ; frame number the caller has on the stack, are turned off
        lda $A0
        cmp #9
        bcs @p
        cmp #2
        bcc @p
        tsx
        lda #1
        sta $0103,x
        ldx #$20
@p:     tya
        jmp FlyFrame

HeadProbe:                      ; A = x of a sideways head probe -> tile. In the fortresses the head is tested 7 pixels up, not 16: flying
        tay                     ; through the passages one block high, where the original Pit ducks
        lda $A0
        lsr a
        lda #16
        bcc @n
        lda #7
@n:     sta $00
        lda $0700,x
        sec
        sbc $00
        jmp $7F12

Thin:                           ; the original's thin platforms. Fortresses: as there, $70+ is open from below and the sides, $40-$4F lets
        lda $A0                 ; Pit down when Down is held. Flying stages: $40-$4F is solid from every side
        lsr a
        bcc @w
        ldy #6
@a:     lda $04D3,y
        cpy #2
        bcs @s
        cmp #$40
        bcc @k
        cmp #$50
        bcc @z
        bcs @k
@s:     cmp #$70
        bcc @k
@z:     lda #0
        sta $04D3,y
@k:     dey
        bpl @a
@x:     rts
@w:     lda $012F
        cmp #3
        bne @x
        ldy #4
@b:     lda $04D5,y
        cmp #$40
        bcc @n
        ora #$10                ; $4x -> $5x
        sta $04D5,y
@n:     dey
        bpl @b
        rts
