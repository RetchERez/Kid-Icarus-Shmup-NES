; Kid Icarus Shmup - enemy engine, built once per world (WORLD = 1-3: banks 9, 11, 12), $8000. Called once a frame from the flight stage's frame handler
; (bank 3 $9DF5, inside NMI) through EnemyTramp in the fixed bank, in place of the flight stage's own three enemy
; groups. Returns to the trampoline, which maps bank 3 back in.
;
; Objects use the game's 16-byte object slots $0760-$07FF (X = $60, $70 ... $F0) with the game's field rules, so the
; fixed-bank services (Pit contact $DA4B, damage $DB16, hearts $DDCC, score $E2E1/$E2F0) work on them:
;   $0700,X y (screen)   $0701,X kind << 3 | state (1 alive, 3 dying)   $0702,X 0   $0703,X x (screen)
; The object's centre is (x + 4, y + CY[kind]). More fields live in cartridge RAM at $7500,X (E_ below).
; Ground enemies and hearts are "anchored": they keep a world x (E_WXL/E_WXH) and scroll with the terrain.
; Flyers keep screen x only. Speeds are signed 4.4 pixels per frame.

; ---- game addresses
OBJ_Y   = $0700
OBJ_K   = $0701
OBJ_F   = $0702
OBJ_X   = $0703
OAM     = $0200
PIT_Y   = $0720
PIT_X   = $0723
PIT_INV = $0728
CAMSEG  = $1B           ; scroll screen, 1 = the first
CAMFINE = $FE
SND_HIT = $0380
SND_FX  = $0381
MUSIC   = $0385
KILLS_G = $C9
MAP0    = $0500
MAP1    = $05F0

PIT_CONTACT = $DA4B     ; Y = $20, C = Pit is right of the object: knockback, flash, sound, damage ($DB16)
ADD_HEARTS  = $DDCC     ; A = hearts
ADD_SCORE   = $E2E1     ; A = value
ADD_SCORE2  = $E2F0

; ---- our RAM ($6FA0-$75FF, cleared by LoadDemo)
G_INIT  = $6FA0
CAML    = $6FA1
CAMH    = $6FA2
SPIDX   = $6FA3
KILLS   = $6FA4         ; results screen
HEARTS  = $6FA5
ROOMS   = $6FA6
OAMP    = $6FA7
ROT     = $6FA8
RNG     = $6FA9
NSCR    = $6106
TAB_A   = $6130
TAB_B   = $6158
SpawnTab = $6180
SHEM_END = $6FAA        ; generator: active while CAMH < end (0 = off)
MONO_END = $6FAB
KER_END  = $6FAC
SHEM_T  = $6FAD
MONO_T  = $6FAE
KER_T   = $6FAF
MONO_LEFT = $6FB0
MONO_Y  = $6FB1
MONO_SIDE = $6FB8       ; bit 0 set: Monoeye flight from behind. Kept 0: every enemy comes from the right or drops in
PANIC_T = $6FB2         ; frames left of the Reaper alarm (x4)
FRAME   = $6FB3
DOOR_REQ = $6FB4        ; door block to enter, read by EnemyTramp after bank 3 is back
DOOR_TOUCH = $6FB5      ; Pit is on a door block (no new entry until he leaves it)
DOOR_USED = $6FB6       ; one bit per chamber kind (block low nibble / 2)
EXIT_REQ = $6FBA        ; Pit touches the exit door: bank 3's exit check ($B58D) ends the stage
RESTORE = $6FCF         ; set by SaveObjs: restore the object slots from SAVE_A/SAVE_B
SAVE_A  = $6F00         ; slots $0760-$07BF while in a chamber (E_ fields start at $7560)
SAVE_B  = $6F60         ; slots $07C0-$07FF
HARP_T  = $6FB7         ; harp effect left (x4 frames): enemies that touch Pit become mallets
G_KIND  = $6FD0         ; enemy group A, B: kind, still to come, timer, height
G_LEFT  = $6FD2
G_T     = $6FD4
G_Y     = $6FD6
GI      = $6FD8
SCR     = $6FD9
T0      = $6FC0
T1      = $6FC1
T2      = $6FC2
T3      = $6FC3
T4      = $6FC4
T5      = $6FC5
T6      = $6FC6
T7      = $6FC7
CNT     = $6FC8

E_FLAGS = $6E00         ; bit 7 anchored, bit 6 faces right (flip), bit 0 visible
E_TIMER = $6E01
E_HP    = $6E02
E_FLASH = $6E03
E_VX    = $6E04
E_VY    = $6E05
E_XSUB  = $6E06
E_YSUB  = $6E07
E_WXL   = $6E08
E_WXH   = $6E09
E_P     = $6E0A         ; patrol position / heart value
E_RANGE = $6E0B
E_FRAME = $6E0C         ; 0 / 1
E_AUX   = $6E0D         ; per kind

; ---- kinds (the game's numbers, for the damage table)
K_REAPETTE = 1
K_SHEMUM   = 2
K_NETTLER  = 3
K_KERON    = 5
K_MONOEYE  = 8
K_HARP     = 11
K_CHALICE  = 12
K_REAPER   = 13
K_HEART    = 15

FL_ANCH = $80
FL_RIGHT = $40
FL_VIS  = $01

ARROW_DMG = 1

        .org $8000
        jmp EnemyFrame          ; $8000: every flight frame (EnemyTramp)
        jmp SaveObjs            ; $8003: a chamber is starting (ChEnter)

SaveObjs:                       ; keep the stage's objects (slots $0760-$07FF) while the room uses the slots
        inc ROOMS               ; chambers visited (results screen)
        lda #1                  ; EnemyFrame puts them back when it next runs (the first flight frame after the room)
        sta RESTORE
        ldy #95
@s1:    lda $0760,y
        sta SAVE_A,y
        dey
        bpl @s1
        ldy #63
@s2:    lda $07C0,y
        sta SAVE_B,y
        dey
        bpl @s2
        rts

EnemyFrame:
        lda $0100               ; NMI off while the engine runs (we are inside the NMI). A long frame would otherwise
        and #$7F                ; let the next NMI land in the game's NMI exit ($C878) halfway through its 5-write
        sta $2000               ; MMC1 bank switch: the mapper lost step, WRAM went off and the game crashed. The
                                ; SetBank back to bank 3 ($C17F) reads $2002 and turns NMI on again: at worst one
                                ; frame is dropped
        lda G_INIT
        bne @go
        jsr InitAll
@go:    lda RESTORE             ; back from a chamber: put our objects back (the room used the slots)
        beq @nr
        lda #0
        sta RESTORE
        ldy #95
@r1:    lda SAVE_A,y
        sta $0760,y
        dey
        bpl @r1
        ldy #63
@r2:    lda SAVE_B,y
        sta $07C0,y
        dey
        bpl @r2
@nr:    inc FRAME
        lda HARP_T
        beq @nh
        lda FRAME
        and #3
        bne @nh
        dec HARP_T
@nh:
        lda CAMSEG              ; camera x = (screen - 1) * 256 + fine
        sec
        sbc #1
        sta CAMH
        lda CAMFINE
        sta CAML
        jsr Rand
        jsr CheckPt
        jsr Spawns
        jsr Generators
        jsr Panic
        ldx #$60
@lp:    lda OBJ_K,x
        beq @nx
        jsr Update
@nx:    txa
        clc
        adc #$10
        tax
        bne @lp
        jsr DoorCheck
        jsr TerrainPush
        jmp Draw

CheckPt:                        ; screen reached (with the part a restart cut off) >= the next checkpoint's: remember it
        ldy $6FFD
        cpy #2
        bcs @r
        ldx #0
        cpy #0
        beq @x
        ldx #3
@x:     lda $6109,x
        beq @r
        lda CAMH
        clc
        adc $6FFE
        cmp $6109,x
        bcc @r
        inc $6FFD
@r:     rts

TerrainPush:                    ; the scroll brings walls in from the right: a solid block ($40+) at Pit's front
        lda $04D5               ; (the game's probes $04D5 / $04D7) pushes him back 1 px. Pinned at the screen's left
        cmp #$40                ; edge (x 16, the flight's limit) he is crushed: the danger of a scrolling stage
        bcs @push
        lda $04D7
        cmp #$40
        bcc @r
@push:  lda PIT_X
        cmp #$11                ; the flight keeps Pit at x 16 or more
        bcc @crush
        dec PIT_X
@r:     rts
@crush: lda OBJ_K+$20           ; already dying
        and #$40
        bne @r
        lda #0                  ; the bar is gone: the game's own death ($DA6D: a Water of Life saves him, else Pit
        sta $A6                 ; falls as from any hit), with Pit's slot in Y as $DA4B has it
        ldy #$20
        jmp $DA6D

; ======================================================================= doors: touch a door block to go in (as $CD24)
DoorCheck:
        lda PIT_X
        clc
        adc #4
        clc
        adc CAML
        sta T2
        lda CAMH
        adc #0
        sta T3
        lda PIT_Y
        jsr BlockAt
        jsr IsDoor
        bcs @found
        lda PIT_Y
        sec
        sbc #8
        jsr BlockAt
        jsr IsDoor
        bcs @found
        lda T2                  ; Pit's front (x + 14): the exit door is touched with the nose, as Pit can't fly
        clc                     ; further right than x 183
        adc #10
        sta T2
        lda T3
        adc #0
        sta T3
        lda PIT_Y
        jsr BlockAt
        cmp #$29
        beq @exit
        lda PIT_Y
        sec
        sbc #8
        jsr BlockAt
        cmp #$29
        beq @exit
        lda #0
        sta DOOR_TOUCH
        rts
@exit:  sta EXIT_REQ
        rts
@found: cmp #$29
        beq @exit
        ldy DOOR_TOUCH
        bne @r
        sta DOOR_TOUCH          ; touching the door goes in (a shmup: Up is for flying, so no Up press)
        lda DOOR_TOUCH
        sta DOOR_REQ
@r:     rts
IsDoor: tay                     ; C = 1 for blocks $20-$2F, A kept
        and #$F0
        cmp #$20
        beq @y
        tya
        clc
        rts
@y:     tya
        sec
        rts
Bits:   .byte 1, 2, 4, 8, 16, 32, 64, 128

InitAll:
        lda #1
        sta G_INIT
        lda #0
        sta EXIT_REQ
        lda #$5A
        sta RNG
        ldx #$60
@lp:    lda #0
        sta OBJ_K,x
        sta OBJ_F,x
        lda #$F8
        sta OBJ_Y,x
        txa
        clc
        adc #$10
        tax
        bne @lp
        rts

Rand:   lda RNG
        asl a
        bcc @n
        eor #$1D
@n:     bne @s
        lda #$5A
@s:     sta RNG
        rts

; ======================================================================= spawn table
; records: world x lo, hi, y, kind, p1, p2 ($FF hi ends). Kind bit 7 = generator (p1 = last segment).
Spawns:
        lda CAML
        clc
        adc #240
        sta T0
        lda CAMH
        adc #0
        sta T1
@lp:    ldy SPIDX
        lda SpawnTab+1,y
        cmp #$FF
        beq @done
        lda T0
        cmp SpawnTab,y
        lda T1
        sbc SpawnTab+1,y
        bcc @done               ; camera + 240 < record x: not yet
        jsr SpawnOne
        bcs @done               ; no free slot: try again next frame, an item must not get lost
        lda SPIDX
        clc
        adc #6
        sta SPIDX
        jmp @lp
@done:  rts

SpawnOne:                       ; Y = record; C = 1: no free slot
        jsr FindFree
        bcs @full
        lda SpawnTab+3,y
        jsr NewObj
        lda SpawnTab+2,y
        sta OBJ_Y,x
        lda SpawnTab,y
        sta E_WXL,x
        lda SpawnTab+1,y
        sta E_WXH,x
        lda SpawnTab+4,y
        sta E_RANGE,x
        lda #FL_ANCH | FL_RIGHT
        sta E_FLAGS,x
        lda #8                  ; walk right first, half a pixel a frame
        sta E_VX,x
        clc
@full:  rts

FindFree:                       ; -> X free slot, C = 0; C = 1 if none
        ldx #$60
@lp:    lda OBJ_K,x
        beq @ok
        txa
        clc
        adc #$10
        tax
        bne @lp
        sec
        rts
@ok:    clc
        rts

NewObj:                         ; A = kind, X = slot: alive, fields cleared, HP from the table
        sta T7
        asl a
        asl a
        asl a
        ora #1
        sta OBJ_K,x
        lda #0
        sta OBJ_F,x
        sta OBJ_X,x
        sta E_FLAGS,x
        sta E_TIMER,x
        sta E_FLASH,x
        sta E_VX,x
        sta E_VY,x
        sta E_XSUB,x
        sta E_YSUB,x
        sta E_P,x
        sta E_RANGE,x
        sta E_FRAME,x
        sta E_AUX,x
        sty T6
        ldy T7
        lda KindHP,y
        sta E_HP,x
        ldy T6
        rts

CountKind:                      ; A = kind -> CNT
        asl a
        asl a
        asl a
        sta T7
        lda #0
        sta CNT
        ldx #$60
@lp:    lda OBJ_K,x
        and #$F8
        cmp T7
        bne @n
        inc CNT
@n:     txa
        clc
        adc #$10
        tax
        bne @lp
        lda CNT
        rts

CountLive:                      ; -> A = slots in use (any kind, hearts too)
        lda #0
        sta CNT
        ldx #$60
@lp:    lda OBJ_K,x
        beq @n
        inc CNT
@n:     txa
        clc
        adc #$10
        tax
        bne @lp
        lda CNT
        rts

; ======================================================================= generators
MAX_LIVE = 5                    ; the generators wait while this many objects are out: the frame handler runs in the
                                ; NMI with the game's own flight code, and more than this slowed the scroll down
Generators:                     ; the game's own rule: a screen has a group A and a group B enemy; a new group comes when the
        lda CAML                ; last one is gone, while that screen fills most of the view
        asl a
        lda CAMH
        adc #0
        sta SCR
        lda #1
        sta GI
        jsr Group
        dec GI
Group:  ldy GI
        lda G_LEFT,y
        bne @out1
        ldx SCR
        cpx NSCR
        bcs @r
        lda TAB_A,x
        cpy #0
        beq @k
        lda TAB_B,x
@k:     sta G_KIND,y
        tax
        beq @r
        lda G_T,y
        beq @chk
        sec
        sbc #1
        sta G_T,y
@r:     rts
@chk:   lda G_KIND,y
        jsr CountKind
        bne @r
        ldy GI
        ldx G_KIND,y
        lda KindN,x
        sta G_LEFT,y
        lda RNG
        and #$7F
        clc
        adc #48
        sta G_Y,y
        lda #1
        sta G_T,y
        rts
@out1:  lda G_T,y
        sec
        sbc #1
        sta G_T,y
        bne @r
        jsr CountLive
        cmp #MAX_LIVE
        bcs @wait
        jsr FindFree
        bcs @wait
        ldy GI
        lda G_KIND,y
        jsr NewObj
        jsr Enter
        bcs @fail
        ldy GI
        lda G_KIND,y
        tax
        lda G_LEFT,y
        sec
        sbc #1
        sta G_LEFT,y
        beq @last
        lda KindGap,x
        bne @st
@last:  lda KindWait,x
@st:    sta G_T,y
        rts
@fail:  jsr Remove              ; no ground here: try again a little later
        ldy GI
        ldx SCR                 ; (and give up when that screen is behind)
        lda TAB_A,x
        cpy #0
        beq @f1
        lda TAB_B,x
@f1:    cmp G_KIND,y
        beq @wait
        lda #0
        sta G_LEFT,y
@wait:  ldy GI
        lda #12
        sta G_T,y
        rts

Enter:                          ; object X of kind G_KIND,GI comes in; C = 1 when it can not
        ldy GI
        lda G_KIND,y
        tay
        lda KindSpd,y
        eor #$FF
        clc
        adc #1
        sta E_VX,x              ; leftwards
        lda KindStyle,y
        cmp #2
        beq @drop
        cmp #3
        beq @floor
        cmp #4
        beq @rise
        cmp #5
        beq @rock
        cmp #1
        beq @rand
        ldy GI                  ; 0: the group in one line from the right edge
        lda G_Y,y
        jmp @sy
@rand:  lda RNG                 ; 1: each at its own height
        and #$7F
        clc
        adc #48
@sy:    sta OBJ_Y,x
        sta E_P,x
        lda #244
        sta OBJ_X,x
        clc
        rts
@drop:  lda RNG                 ; 2: falls in from the top, in front of Pit
        and #$7F
        clc
        adc #104
        jsr SetWorldX
        lda #40
        sta OBJ_Y,x
        jmp @anch
@rock:  lda RNG                 ; 5: hangs at the top, then drops
        and #$7F
        clc
        adc #72
        jsr SetWorldX
        lda #28
        sta OBJ_Y,x
        lda #40
        sta E_TIMER,x
        jmp @anch
@floor: lda #20
        sta E_TIMER,x
        lda #236                ; 3: on the ground at the right edge
        bne @g
@rise:  lda RNG                 ; 4: out of the ground ahead of Pit
        and #$7F
        clc
        adc #112
@g:     jsr SetWorldX
        jsr FindFloor
        bcs @no
        lda OBJ_Y,x
        sta E_P,x
@anch:  lda #FL_ANCH | FL_VIS
        sta E_FLAGS,x
        clc
@no:    rts

FindFloor:                      ; the lowest free ground under object X's middle -> OBJ_Y (standing), C = 1 none
        lda #0
        jsr Probe
        lda #216
        sta T5
@lp:    lda T5
        jsr BlockAt
        cmp #$40
        bcc @up
        lda T5
        sec
        sbc #16
        jsr BlockAt
        cmp #$30                ; (not out of a pool or a wall)
        bcs @up
        lda T5
        and #$F0
        sec
        sbc #8
        sta OBJ_Y,x
        clc
        rts
@up:    lda T5
        sec
        sbc #16
        sta T5
        cmp #80
        bcs @lp
        sec
        rts

SetWorldX:                      ; A = screen x -> world x of object X
        sta OBJ_X,x
        clc
        adc CAML
        sta E_WXL,x
        lda CAMH
        adc #0
        sta E_WXH,x
        rts

; ======================================================================= Reaper alarm
Panic:  lda PANIC_T
        beq @r
        lda FRAME
        and #3
        bne @r
        dec PANIC_T
        beq @end
        lda #K_REAPETTE
        jsr CountKind
        bne @r
        lda PANIC_T             ; all Reapettes gone: the alarm ends
        cmp #140
        bcs @r
@end:   lda #0
        sta PANIC_T
        lda #STAGE_MUSIC        ; back to the stage music
        sta MUSIC
@r:     rts

StartPanic:                     ; X = the Reaper (kept)
        lda PANIC_T
        bne @r
        lda #150                ; 600 frames at most
        sta PANIC_T
        lda #$80
        sta MUSIC               ; the alarm (bank 2 $9213)
        stx T5
        ldy #0
@lp:    sty T4
        jsr CountLive           ; no more than 8 objects out (the alarm over a Monoeye flight slowed the scroll)
        cmp #MAX_LIVE + 2
        bcs @out
        jsr FindFree
        bcs @out
        lda #K_REAPETTE
        jsr NewObj
        ldy T4
        lda RapX,y
        sta OBJ_X,x
        lda RapY,y
        sta OBJ_Y,x
        lda #150                ; chase about 5 s (150 x 2 frames), then fly off the top: the scroll always carries
        sta E_TIMER,x           ; Pit past a Reaper, so the alarm cannot be dodged as in 1-1 (was 255, 8.5 s)
        ldy T4
        iny
        cpy #4
        bne @lp
@out:   ldx T5
@r:     rts
RapX:   .byte 244, 244, 150, 200
RapY:   .byte 40, 200, 16, 16

; ======================================================================= one object
Update:
        lda OBJ_K,x
        and #7
        cmp #3
        bne @alive
        jmp Dying
@alive: lda E_FLAGS,x
        bpl @fly
        jsr Anchor
        bcc @in
        jmp Remove
@fly:   lda E_FLAGS,x
        ora #FL_VIS
        sta E_FLAGS,x
@in:    lda E_FLASH,x
        beq @k
        dec E_FLASH,x
@k:     lda OBJ_K,x
        lsr a
        lsr a
        lsr a
        tay
        lda KindLo,y
        sta $00
        lda KindHi,y
        sta $01
        jsr @call
        lda OBJ_K,x             ; removed or dying in its routine
        and #7
        cmp #1
        bne @r
        lda E_FLAGS,x
        and #FL_VIS
        beq @r
        lda OBJ_K,x
        lsr a
        lsr a
        lsr a
        tay
        lda KindPick,y
        bne @heart
        jsr ArrowHits
        lda OBJ_K,x
        and #7
        cmp #1
        bne @r
        jmp Contact
@heart: cpy #K_HEART
        bne @item
        jmp HeartPick
@item:  jmp ItemPick
@call:  jmp ($0000)
@r:     rts

Remove: lda #0
        sta OBJ_K,x
        sta E_FLAGS,x
        lda #$F8
        sta OBJ_Y,x
        rts

Anchor:                         ; screen x from world x; C = 1 when gone off the left
        lda E_WXL,x
        sec
        sbc CAML
        sta T0
        lda E_WXH,x
        sbc CAMH
        beq @on
        cmp #$FF
        bne @off
        lda T0
        cmp #$F0                ; more than 16 px off the left: gone
        bcc @gone
@off:   lda E_FLAGS,x
        and #$FE
        sta E_FLAGS,x
        clc
        rts
@on:    lda T0
        sta OBJ_X,x
        cmp #248
        bcs @off
        lda E_FLAGS,x
        ora #FL_VIS
        sta E_FLAGS,x
        clc
        rts
@gone:  sec
        rts

; ---- movement
MoveX:  lda E_VX,x              ; T0 = whole pixels (signed), sub-pixel kept
        jsr Whole
        sta T0
        lda E_VX,x
        jsr Frac
        clc
        adc E_XSUB,x
        sta E_XSUB,x
        lda E_FLAGS,x
        bmi @w
        lda OBJ_X,x
        adc T0
        sta OBJ_X,x
        rts
@w:     lda E_WXL,x
        adc T0
        sta E_WXL,x
        lda T0
        and #$80
        beq @p
        lda #$FF
@p:     adc E_WXH,x
        sta E_WXH,x
        jmp Anchor

MoveY:  lda E_VY,x
        jsr Whole
        sta T0
        lda E_VY,x
        jsr Frac
        clc
        adc E_YSUB,x
        sta E_YSUB,x
        lda OBJ_Y,x
        adc T0
        sta OBJ_Y,x
        rts

Whole:  cmp #$80                ; A / 16, signed
        ror a
        cmp #$80
        ror a
        cmp #$80
        ror a
        cmp #$80
        ror a
        rts
Frac:   asl a
        asl a
        asl a
        asl a
        rts

Gravity:                        ; vy += 3 up to 3.5 px
        lda E_VY,x
        bmi @add
        cmp #$38
        bcs @r
@add:   clc
        adc #3
        sta E_VY,x
@r:     rts

; ---- terrain: SolidAt: T2/T3 = world x, A = screen y -> C = 1 solid; BlockAt -> A = the block
SolidAt:
        jsr BlockAt
        cmp #$40
        rts
BlockAt:
        cmp #$F0
        bcs @no
        and #$F0
        sta T4
        lda T3
        sec
        sbc CAMH
        cmp #2
        bcs @no                 ; not loaded yet
        lda T2
        lsr a
        lsr a
        lsr a
        lsr a
        ora T4
        tay
        lda T3
        and #1
        bne @odd
        lda MAP0,y
        jmp @t
@odd:   lda MAP1,y
@t:     rts
@no:    lda #0
        rts

Probe:                          ; A = dx (signed) from the centre, sets T2/T3 = world x of object X + 4 + dx
        clc
        adc #4
        sta T2
        and #$80
        beq @p
        lda #$FF
@p:     sta T3
        lda E_WXL,x
        clc
        adc T2
        sta T2
        lda E_WXH,x
        adc T3
        sta T3
        rts

FeetSolid:                      ; C = 1 when the block under the object's middle is solid
        lda #0
        jsr Probe
        lda OBJ_Y,x
        clc
        adc #8
        jmp SolidAt

Land:   lda OBJ_Y,x             ; stand on the block below
        clc
        adc #8
        and #$F0
        sec
        sbc #8
        sta OBJ_Y,x
        lda #0
        sta E_VY,x
        sta E_YSUB,x
        rts

FaceVX: lda E_FLAGS,x           ; flip from the speed
        and #$BF
        ldy E_VX,x
        bmi @l
        beq @l
        ora #FL_RIGHT
@l:     sta E_FLAGS,x
        rts

TowardPit:                      ; A = speed (positive) -> A signed toward Pit
        sta T1
        lda PIT_X
        cmp OBJ_X,x
        lda T1
        bcs @r
        eor #$FF
        clc
        adc #1
@r:     rts

Anim:   lda FRAME               ; A = mask: frame toggles when FRAME & mask = 0
        and T1
        bne @r
        lda E_FRAME,x
        eor #1
        sta E_FRAME,x
@r:     rts

; ======================================================================= kinds
DoShemum:
        lda E_AUX,x
        bne @walk
        jsr Gravity             ; falling
        jsr MoveY
        lda OBJ_Y,x
        cmp #$E0
        bcs @gone
        lda E_VY,x
        bmi @r
        jsr FeetSolid
        bcc @r
        jsr Land
        lda #1
        sta E_AUX,x
        jsr KindOf
        lda KindSpd,y
        jsr TowardPit
        sta E_VX,x
        jmp FaceVX
@walk:  jsr Turn
        jsr MoveX
        lda #7
        sta T1
        jsr Anim
        jmp FaceVX
@gone:  jmp Remove
@r:     rts

Turn:                           ; walkers: turn at a wall or a ledge end
        lda E_VX,x
        bmi @l
        lda #7
        bne @p
@l:     lda #$F7
@p:     sta T6
        jsr Probe
        lda OBJ_Y,x
        jsr SolidAt             ; wall
        bcs @turn
        lda T6
        jsr Probe
        lda OBJ_Y,x
        clc
        adc #8
        jsr SolidAt             ; ground ahead
        bcs @r
@turn:  lda E_VX,x
        eor #$FF
        clc
        adc #1
        sta E_VX,x
@r:     rts

DoNettler:
        jsr Patrol
        jmp FaceVX

Patrol:                         ; E_P = 0..E_RANGE along the ledge, then back
        lda E_VX,x
        bmi @l
        lda E_P,x
        cmp E_RANGE,x
        bcc @mv
        lda #$F8
        bne @set
@l:     lda E_P,x
        bne @mv
        lda #8
@set:   ldy E_AUX,x             ; panic: 4x
        bpl @s
        asl a
        asl a
@s:     sta E_VX,x
@mv:    lda E_WXL,x
        pha
        jsr MoveX
        pla
        sta T0
        lda E_WXL,x
        sec
        sbc T0
        clc
        adc E_P,x
        sta E_P,x
        bpl @r                  ; went below 0: clamp
        lda #0
        sta E_P,x
@r:     rts

DoKeron:
        lda E_AUX,x
        beq @ground
        jsr Gravity
        jsr MoveX
        lda E_VY,x
        bpl @fall
        lda #0                  ; rising: stop at a ceiling
        jsr Probe
        lda OBJ_Y,x
        sec
        sbc #8
        jsr SolidAt
        bcc @mvy
        lda #0
        sta E_VY,x
@mvy:   jmp MoveY
@fall:  jsr MoveY
        lda OBJ_Y,x
        cmp #$E0
        bcs @gone
        jsr FeetSolid
        bcc @r
        jsr Land
        lda #0
        sta E_AUX,x
        sta E_VX,x
        sta E_FRAME,x
        lda RNG
        and #31
        adc #24
        sta E_TIMER,x
        rts
@ground:
        jsr FeetSolid
        bcc @drop
        dec E_TIMER,x
        bne @r
        lda #$C8                ; hop: up 3.5 px, 1.25 px toward Pit
        sta E_VY,x
        jsr KindOf
        lda KindSpd,y
        jsr TowardPit
        sta E_VX,x
        lda #1
        sta E_AUX,x
        sta E_FRAME,x
        jmp FaceVX
@drop:  lda #1
        sta E_AUX,x
        rts
@gone:  jmp Remove
@r:     rts

DoMonoeye:
        lda E_VX,x
        bmi @fr
        lda OBJ_X,x             ; from behind: straight across (no homing; change height to dodge), gone at the right edge
        cmp #248
        bcs @gone
        bcc @mv
@fr:    lda OBJ_X,x
        cmp #6
        bcc @gone
        lda PIT_X               ; steer to Pit's height until past him
        clc
        adc #8
        cmp OBJ_X,x
        bcs @mv
@st:    lda PIT_Y
        sec
        sbc #3
        jsr SteerY
@mv:    jsr MoveX
        jsr MoveY
        jsr ClampY
        lda #7
        sta T1
        jsr Anim
        lda E_FRAME,x           ; flaps by mirroring
        beq @f
        lda #FL_RIGHT
@f:     sta T0
        lda E_FLAGS,x
        and #$BF
        ora T0
        sta E_FLAGS,x
        rts
@gone:  jmp Remove

SteerY:                         ; A = target y: vy +/- 2 up to 1.25 px
        cmp OBJ_Y,x
        beq @r
        bcc @up
        lda E_VY,x
        bmi @dn
        cmp #$14
        bcs @r
@dn:    clc
        adc #2
        sta E_VY,x
        rts
@up:    lda E_VY,x
        bpl @u
        cmp #$EC
        bcc @r
@u:     sec
        sbc #2
        sta E_VY,x
@r:     rts

ClampY: lda OBJ_Y,x
        cmp #24
        bcs @a
        lda #24
        sta OBJ_Y,x
@a:     cmp #216
        bcc @r
        lda #216
        sta OBJ_Y,x
@r:     rts

DoReaper:
        lda E_AUX,x
        bmi @panic
        ; sees Pit: same height, in front, not too far
        lda PIT_Y
        clc
        adc #9
        sec
        sbc OBJ_Y,x
        clc
        adc #24
        cmp #48
        bcs @walk
        lda PIT_X
        sec
        sbc OBJ_X,x
        bcs @right
        eor #$FF
        cmp #160
        bcs @walk
        lda E_VX,x
        bmi @see
        bpl @walk
@right: cmp #160
        bcs @walk
        lda E_VX,x
        bmi @walk
@see:   lda #$80
        sta E_AUX,x
        lda E_VX,x              ; runs: 4x
        asl a
        asl a
        sta E_VX,x
        lda #120
        sta E_TIMER,x
        jsr StartPanic
        jmp @walk
@panic: dec E_TIMER,x
        bne @walk
        lda #0
        sta E_AUX,x
        lda E_VX,x              ; walk speed again
        bmi @nl
        lda #8
        bne @sv
@nl:    lda #$F8
@sv:    sta E_VX,x
@walk:  jsr Patrol
        jsr FaceVX
        lda #7
        ldy E_AUX,x
        bpl @a
        lda #3
@a:     sta T1
        jmp Anim

DoReapette:
        lda E_TIMER,x
        beq @leave
        lda FRAME
        and #1
        bne @s
        dec E_TIMER,x
@s:     lda PIT_Y
        sec
        sbc #3
        jsr SteerY
        lda PIT_X               ; steer x the same way
        cmp OBJ_X,x
        beq @mv
        bcc @lft
        lda E_VX,x
        bmi @rr
        cmp #$14
        bcs @mv
@rr:    clc
        adc #2
        sta E_VX,x
        jmp @mv
@lft:   lda E_VX,x
        bpl @ll
        cmp #$EC
        bcc @mv
@ll:    sec
        sbc #2
        sta E_VX,x
@mv:    jsr MoveX
        jsr MoveY
        jsr ClampY
        lda #5
        sta T1
        jsr Anim
        jmp FaceVX
@leave: lda #$E0                ; flies off the top
        sta E_VY,x
        jsr MoveY
        lda OBJ_Y,x
        cmp #12
        bcs @r
        jmp Remove
@r:     rts

KindOf: lda OBJ_K,x              ; Y = object X's kind
        lsr a
        lsr a
        lsr a
        tay
        rts

Anim8:  lda #7
        sta T1
        jmp Anim

GoneL:                          ; C = 1: flew off the left or right edge
        lda OBJ_X,x
        cmp #6
        bcc @y
        cmp #250
        rts
@y:     sec
        rts

DoWave:                         ; a train that swings up and down around its height
        jsr GoneL
        bcs WGone
        lda E_AUX,x
        bne @go
        inc E_AUX,x
        lda #$1C
        sta E_VY,x
@go:    lda OBJ_Y,x
        cmp E_P,x
        bcc @dn
        dec E_VY,x
        jmp WMove
@dn:    inc E_VY,x
WMove:  jsr MoveX
        jsr MoveY
        jsr ClampY
        jsr FaceVX
        jmp Anim8
WGone:  jmp Remove

DoSwoop:                        ; flies in level, then dives at Pit and carries on past him
        jsr GoneL
        bcs WGone
        lda E_AUX,x
        bne @dive
        lda OBJ_X,x
        sec
        sbc PIT_X
        bcc @start
        cmp #112
        bcs WMove
@start: inc E_AUX,x
        lda #$E4
        sta E_VX,x
@dive:  lda PIT_X
        clc
        adc #8
        cmp OBJ_X,x
        bcs @past
        lda PIT_Y
        sec
        sbc #3
        jsr SteerY
        jmp WMove
@past:  lda #$F0
        sta E_VY,x
        jmp WMove

DoFloat:                        ; drifts slowly toward Pit's height
        jsr GoneL
        bcs WGone
        lda FRAME
        and #3
        bne WMove
        lda PIT_Y
        sec
        sbc #3
        jsr SteerY
        jmp WMove

DoRock:                         ; shakes at the top, then falls through everything
        lda E_TIMER,x
        beq @fall
        dec E_TIMER,x
        rts
@fall:  jsr Gravity
        jsr MoveY
        lda OBJ_Y,x
        cmp #$E4
        bcs WGone
        rts

DoRise:                         ; half out of the ground, up, a shot at Pit, down again
        inc E_TIMER,x
        ldy #0
        lda E_TIMER,x
        cmp #40
        bcc @set
        cmp #150
        bcs @down
        iny
        cmp #80
        bne @set
        tya
        pha
        jsr Shoot
        pla
        tay
@set:   tya
        sta E_FRAME,x
        rts
@down:  cmp #180
        bcc @set
        jmp Remove

DoGiant:                        ; walks, turns at walls and edges, shoots at Pit
        jsr FeetSolid
        bcs @w
        jsr Gravity
        jsr MoveY
        lda OBJ_Y,x
        cmp #$E0
        bcc @r
        jmp Remove
@w:     lda E_VY,x
        beq @w2
        jsr Land
@w2:    jsr Turn
        jsr MoveX
        jsr FaceVX
        lda #15
        sta T1
        jsr Anim
        inc E_TIMER,x
        lda E_TIMER,x
        cmp #110
        bcc @r
        lda #0
        sta E_TIMER,x
        jmp Shoot
@r:     rts

DoSpawner:                      ; hovers high at the right and lets small ones go at Pit, then leaves upward
        lda E_AUX,x
        cmp #6
        bcs @leave
        lda OBJ_X,x
        cmp #200
        bcc @hold
        jsr MoveX
@hold:  lda #72
        jsr SteerY
        jsr MoveY
        jsr Anim8
        inc E_TIMER,x
        lda E_TIMER,x
        cmp #80
        bcc @r
        lda #0
        sta E_TIMER,x
        inc E_AUX,x
        jsr CountLive2
        cmp #MAX_LIVE
        bcs @r
        lda #4
        jsr Child
        bcs @r
        lda #110
        sta E_TIMER,y
@r:     rts
@leave: lda #$E8
        sta E_VY,x
        jsr MoveY
        lda OBJ_Y,x
        cmp #14
        bcs @r
        jmp Remove

CountLive2:                     ; CountLive that keeps X
        stx T5
        jsr CountLive
        ldx T5
        rts

Child:                          ; A = kind: a new object Y at object X's place; C = 1 no slot. X kept
        sta T3
        stx T5
        lda OBJ_X,x
        sta T1
        lda OBJ_Y,x
        sta T2
        jsr FindFree
        bcs @no
        lda T3
        jsr NewObj
        lda T1
        sta OBJ_X,x
        lda T2
        sta OBJ_Y,x
        txa
        tay
        ldx T5
        clc
        rts
@no:    ldx T5
        sec
        rts

Shoot:  lda E_FLAGS,x           ; a shot toward Pit: 1.5 px a frame across, slanted when he is higher or lower
        and #FL_VIS
        beq @r
        jsr CountLive2          ; the screen is full: no shot now
        cmp #MAX_LIVE
        bcs @r
        lda #14
        jsr Child
        bcs @r
        lda #$18
        sta T0
        lda PIT_X
        cmp OBJ_X,x
        bcs @sx
        lda #$E8
        sta T0
@sx:    lda T0
        sta E_VX,y
        lda #0
        sta T0
        lda PIT_Y
        sec
        sbc OBJ_Y,x
        bcs @below
        cmp #$E8
        bcs @sy
        lda #$F2
        bne @s2
@below: cmp #24
        bcc @sy
        lda #$0E
@s2:    sta T0
@sy:    lda T0
        sta E_VY,y
        lda #$01
        sta SND_FX
@r:     rts

DoBullet:
        jsr GoneL
        bcs @g
        lda OBJ_Y,x
        cmp #16
        bcc @g
        cmp #228
        bcs @g
        jsr MoveX
        jmp MoveY
@g:     jmp Remove

HEART_MAG = 24                  ; heart magnet reach (px, user); pull 1 px a frame = Pit's speed (was 72 / 2: too strong)
DoHeart:                        ; floats up slowly, blinks out; within HEART_MAG px of Pit it flies to him (a shmup pickup magnet)
        lda PIT_X
        sec
        sbc OBJ_X,x
        bcs @pr
        eor #$FF                ; Pit to the left
        clc
        adc #1
        cmp #HEART_MAG
        bcs @float
        lda #$FF
        bne @mx
@pr:    cmp #HEART_MAG
        bcs @float
        lda #1
@mx:    sta T1
        lda PIT_Y
        sec
        sbc OBJ_Y,x
        bcs @pd
        eor #$FF                ; Pit above
        clc
        adc #1
        cmp #HEART_MAG
        bcs @float
        lda OBJ_Y,x
        sec
        sbc #1
        jmp @sy
@pd:    cmp #HEART_MAG
        bcs @float
        lda OBJ_Y,x
        clc
        adc #1
@sy:    sta OBJ_Y,x
        lda T1                  ; world x += -1 / +1
        clc
        adc E_WXL,x
        sta E_WXL,x
        lda T1
        and #$80
        beq @hi
        lda #$FF
@hi:    adc E_WXH,x
        sta E_WXH,x
        jmp @t
@float: lda #$FC
        sta E_VY,x
        jsr MoveY
@t:     lda FRAME               ; the timer ticks every other frame (5 s does not fit a byte)
        and #1
        bne @r
        dec E_TIMER,x
        bne @r
        jmp Remove
@r:     rts

DoItem: lda E_FLAGS,x            ; items stay where they are, unmirrored
        and #$BF
        sta E_FLAGS,x
        rts

ItemPick:                       ; Y = kind
        jsr PitBox
        bcs @r
        lda #$10
        sta SND_FX
        cpy #K_HARP
        bne @chal
        lda #$FF                ; the harp, as world 1 ($8434): $3E set, and our effect timer
        sta $3E
        lda #150                ; 600 frames
        sta HARP_T
        jmp Remove
@chal:  lda #39                 ; the chalice: a full bar (its +7 filled 1-1's 7-health Pit)
        sta $A6
        jmp Remove
@r:     rts

DoNone: jmp Remove

; ======================================================================= hits
ArrowHits:
        lda OBJ_K,x
        lsr a
        lsr a
        lsr a
        tay
        lda KindHW,y
        clc
        adc #4
        sta T2                  ; x reach
        lda KindHH,y
        clc
        adc #4
        sta T3                  ; y reach
        lda OBJ_Y,x
        clc
        adc KindCY,y
        sta T4                  ; centre y
        lda OBJ_X,x
        clc
        adc #4
        sta T5                  ; centre x
        ldy #$38
@lp:    lda OBJ_K,y
        and #$F8
        beq @nx
        lda OBJ_X,y
        clc
        adc #4
        sec
        sbc T5
        bcs @px
        eor #$FF
        adc #1
@px:    cmp T2
        bcs @nx
        lda OBJ_Y,y
        clc
        adc #5
        sec
        sbc T4
        bcs @py
        eor #$FF
        adc #1
@py:    cmp T3
        bcs @nx
        lda #$F8                ; the arrow is spent
        sta OBJ_Y,y
        jmp Hurt
@nx:    iny
        iny
        iny
        iny
        cpy #$48
        bne @lp
        rts

Hurt:   lda #$80
        sta SND_HIT
        lda #8
        sta E_FLASH,x
        lda E_HP,x
        sec
        sbc #ARROW_DMG
        sta E_HP,x
        beq Kill
        bcc Kill
        rts
Kill:   lda OBJ_K,x
        and #$F8
        ora #3
        sta OBJ_K,x
        lda #16
        sta E_TIMER,x
        lda #$08
        sta SND_FX
        lda OBJ_K,x
        lsr a
        lsr a
        lsr a
        tay
        lda KindScore,y
        jsr ADD_SCORE
        lda OBJ_K,x
        lsr a
        lsr a
        lsr a
        tay
        lda KindScore,y
        jsr ADD_SCORE2
        inc KILLS
        bne @k
        dec KILLS
@k:     lda KILLS_G
        cmp #$F0
        bcs @r
        inc KILLS_G
@r:     rts

Dying:                          ; blink, then leave a heart where it was
        dec E_TIMER,x
        beq @heart
        lda E_FLAGS,x
        bpl @r
        jsr Anchor
@r:     rts
@heart: lda OBJ_K,x
        lsr a
        lsr a
        lsr a
        tay
        lda KindHeart,y
        beq @none
        sta E_P,x
        lda #K_HEART << 3 | 1
        sta OBJ_K,x
        lda E_FLAGS,x
        bmi @a
        lda OBJ_X,x             ; a flyer's heart stays with the terrain too
        jsr SetWorldX
@a:     lda #FL_ANCH
        sta E_FLAGS,x
        lda #150                ; HEART_LIFE x 2 frames: 4 s solid, then 1 s blinking (Draw: under 30), then gone (user)
        sta E_TIMER,x
        lda #0
        sta E_VX,x
        sta E_FLASH,x
        lda OBJ_Y,x
        sec
        sbc #4
        sta OBJ_Y,x
        rts
@none:  jmp Remove

Contact:                        ; Pit touches the object
        lda $A2
        bmi @r0
        lda PIT_INV
        bne @r0
        lda OBJ_K+$20
        and #$40
        bne @r0
        jsr PitBox
        bcc @in
@r0:    rts
@in:
        lda HARP_T
        bne @mallet
        lda OBJ_K,x             ; the Mirror Shield: a Monoeye or Reapette hitting Pit's front bounces off
        lsr a
        lsr a
        lsr a
        cmp #14
        beq @fly
.if WORLD = 1
        cmp #8
        beq @fly
.endif
        cmp #1
        bne @hit
@fly:   lda OBJ_Y,x             ; only head-on: from above or below it still hurts
        sec
        sbc PIT_Y
        bcs @dy
        eor #$FF
        adc #1
@dy:    cmp #10
        bcs @hit
        lda $16                 ; holding Left: Pit faces back, the shield with him
        and #$02
        bne @back
        lda OBJ_X,x
        cmp PIT_X
        bcc @hit
        lda OBJ_X,x             ; in front: push it 16 pixels on, no damage either way
        cmp #224
        bcs @clink
        adc #16
        sta OBJ_X,x
        jsr SetWorldX
        jmp @clink
@back:  lda OBJ_X,x
        cmp PIT_X
        bcs @hit
        cmp #24
        bcc @clink
        sbc #16
        sta OBJ_X,x
        jsr SetWorldX
@clink: lda #8
        sta E_FLASH,x
        lda #$80
        sta SND_HIT
        rts
@hit:
        lda PIT_X
        cmp OBJ_X,x
        ldy #$20
        jmp PIT_CONTACT
@mallet:                        ; the harp at work: the enemy turns into a mallet ($DA9F, $EAC6)
        lda #$10
        sta SND_FX
        inc $014F
        inc KILLS
        jmp Remove
@r:     rts

PitBox:                         ; C = 0 when Pit's box meets object X's
        lda OBJ_K,x
        lsr a
        lsr a
        lsr a
        tay
        lda PIT_X
        sec
        sbc OBJ_X,x
        bcs @px
        eor #$FF
        adc #1
@px:    sec
        sbc #5
        bcc @xin
        cmp KindHW,y
        bcs @out
@xin:   lda OBJ_Y,x
        clc
        adc KindCY,y
        sta T0
        lda PIT_Y
        sec
        sbc #3
        sec
        sbc T0
        bcs @py
        eor #$FF
        adc #1
@py:    sec
        sbc #9
        bcc @in
        cmp KindHH,y
        bcs @out
@in:    clc
        rts
@out:   sec
        rts

HeartPick:
        jsr PitBox
        bcs @r
        stx T5
        lda E_P,x
        jsr ADD_HEARTS
        ldx T5
        lda E_P,x
        clc
        adc HEARTS
        bcc @h
        lda #$FF
@h:     sta HEARTS
        lda #$10
        sta SND_FX
        jmp Remove
@r:     rts

; ======================================================================= drawing: OAM $80-$FF, rotated for flicker
Draw:   lda #$80
        sta OAMP
        inc ROT
        lda ROT
        cmp #10
        bcc @r0
        lda #0
        sta ROT
@r0:    asl a
        asl a
        asl a
        asl a
        clc
        adc #$60
        tax
        lda #10
        sta CNT
@lp:    lda OBJ_K,x
        beq @nx
        jsr DrawObj
@nx:    txa
        clc
        adc #$10
        tax
        bne @w
        ldx #$60
@w:     dec CNT
        bne @lp
        ldy OAMP                ; hide the rest
        beq @done
        lda #$F8
@cl:    sta OAM,y
        iny
        iny
        iny
        iny
        bne @cl
@done:  rts

DrawObj:
        lda E_FLAGS,x
        and #FL_VIS
        beq @r
        lda E_FLASH,x           ; hit: blink
        beq @nf
        lda FRAME
        and #2
        bne @r
@nf:    lda OBJ_K,x
        and #7
        cmp #3
        bne @nd
        lda FRAME
        and #2
        bne @r
@nd:    lda OBJ_K,x
        cmp #K_HEART << 3 | 1
        bne @nh
        lda E_TIMER,x
        cmp #30                 ; the last second (30 ticks of 2 frames): blink
        bcs @nh
        lda FRAME
        and #4
        bne @r
@nh:    lda OBJ_K,x
        lsr a
        lsr a
        lsr a
        asl a
        ora E_FRAME,x
        tay
        lda FrameLo,y
        sta $00
        lda FrameHi,y
        sta $01
        lda E_FLAGS,x
        and #FL_RIGHT
        sta T6                  ; flip
        ldy #0
        lda ($00),y
        sta T7                  ; count
        iny
@sp:    lda OAMP
        bne @room
@r:     rts
@room:  lda ($00),y             ; dy
        clc
        adc OBJ_Y,x
        sec
        sbc #1
        sta T0
        iny
        lda ($00),y             ; tile
        sta T1
        iny
        lda ($00),y             ; attr
        eor T6
        sta T2
        iny
        lda ($00),y             ; dx
        bit T6
        bvc @nofl
        eor #$FF
        clc
        adc #1
@nofl:  iny
        sty T4
        sta T3
        clc
        adc OBJ_X,x
        sta T5
        lda T3                  ; off the screen edge: skip this sprite
        bmi @neg
        bcs @skip
        bcc @ok
@neg:   bcc @skip
@ok:    lda T0
        cmp #$EF
        bcs @skip
        ldy OAMP
        sta OAM,y
        lda T1
        sta OAM+1,y
        lda T2
        sta OAM+2,y
        lda T5
        sta OAM+3,y
        tya
        clc
        adc #4
        sta OAMP
@skip:  ldy T4
        dec T7
        bne @sp
        rts

; ======================================================================= tables (index = kind 0-15)
.if WORLD = 1
STAGE_MUSIC = $01
        .include "kinds_w1.inc"
.elseif WORLD = 2
STAGE_MUSIC = $02
        .include "kinds_w2.inc"
.else
STAGE_MUSIC = $04
        .include "kinds_w3.inc"
.endif

; the flight stage's damage table pointer ($7F58) is $BF64 in whatever bank is mapped: Pit contact damage per kind
        .res $BF64 - *, $FF
        DamageTable
