; From Zero to Demo - Chapter 11, exercise 1 (one possible answer)
; Eight sprite balls following each other round a Lissajous curve:
; x and y both from the sine table, at different speeds.

	INCLUDE	"ZERO:common/startup.s"

PLANE	= 40*256
LOGOTOP	= 88
LOGOROWS = 10
BALLDATA = 2+16*2
XMID	= 152		; the middle of the screen, for a 16-pixel ball
XAMP	= 140
YMID	= 120
YAMP	= 100
SPACING	= 12		; steps round the circle between balls

main:
	bsr	makesine
	lea	planes,a0	; clear both bitplanes
	move.w	#PLANE*2/4-1,d7
clear:
	clr.l	(a0)+
	dbf	d7,clear
	lea	logo,a0		; draw the logo (Chapter 5)
	lea	planes+LOGOTOP*40,a1
	moveq	#LOGOROWS-1,d7
row:
	moveq	#40-1,d6
char:
	move.b	(a0)+,d0
	sub.b	#'0',d0
	ble.s	next
	move.l	a1,a2
	moveq	#8-1,d5
block:
	btst	#0,d0
	beq.s	no1
	move.b	#$ff,(a2)
no1:
	btst	#1,d0
	beq.s	no2
	move.b	#$ff,PLANE(a2)
no2:
	add.w	#40,a2
	dbf	d5,block
next:
	addq.l	#1,a1
	dbf	d6,char
	add.w	#7*40,a1
	dbf	d7,row
	move.l	#planes,d0
	move.w	d0,bplptr+6
	swap	d0
	move.w	d0,bplptr+2
	move.l	#planes+PLANE,d0
	move.w	d0,bplptr+14
	swap	d0
	move.w	d0,bplptr+10
	lea	sprites,a3	; eight ball sprites
	moveq	#8-1,d7
build:
	lea	ball,a0
	lea	4(a3),a1
	bsr	makesprite
	clr.l	(a1)
	add.w	#(BALLDATA+2)*2,a3
	dbf	d7,build
	move.l	#sprites+0*(BALLDATA+2)*2,d0
	move.w	d0,sprptr+6
	swap	d0
	move.w	d0,sprptr+2
	move.l	#sprites+1*(BALLDATA+2)*2,d0
	move.w	d0,sprptr+14
	swap	d0
	move.w	d0,sprptr+10
	move.l	#sprites+2*(BALLDATA+2)*2,d0
	move.w	d0,sprptr+22
	swap	d0
	move.w	d0,sprptr+18
	move.l	#sprites+3*(BALLDATA+2)*2,d0
	move.w	d0,sprptr+30
	swap	d0
	move.w	d0,sprptr+26
	move.l	#sprites+4*(BALLDATA+2)*2,d0
	move.w	d0,sprptr+38
	swap	d0
	move.w	d0,sprptr+34
	move.l	#sprites+5*(BALLDATA+2)*2,d0
	move.w	d0,sprptr+46
	swap	d0
	move.w	d0,sprptr+42
	move.l	#sprites+6*(BALLDATA+2)*2,d0
	move.w	d0,sprptr+54
	swap	d0
	move.w	d0,sprptr+50
	move.l	#sprites+7*(BALLDATA+2)*2,d0
	move.w	d0,sprptr+62
	swap	d0
	move.w	d0,sprptr+58
	move.l	#copper,$dff080
	move.w	#0,$dff088
	move.w	#$83a0,$dff096	; DMACON: DMAEN + BPLEN + COPEN + SPREN

frame:
	bsr	waitframe
	lea	sine,a1
	lea	sprites,a0
	move.w	xphase,d5	; d5, d6: the first ball's steps round the circle
	move.w	yphase,d6
	moveq	#8-1,d7
place:
	move.w	d5,d0		; x = XMID + sin(xphase) * XAMP
	add.w	d0,d0
	move.w	(a1,d0.w),d0
	muls.w	#XAMP,d0
	moveq	#14,d1
	asr.l	d1,d0
	add.w	#XMID,d0
	move.w	d6,d1		; y = YMID + sin(yphase) * YAMP
	add.w	d1,d1
	move.w	(a1,d1.w),d1
	muls.w	#YAMP,d1
	moveq	#14,d2
	asr.l	d2,d1
	add.w	#YMID,d1
	moveq	#16,d2
	bsr	setsprite	; (changes d0-d4 only)
	add.w	#(BALLDATA+2)*2,a0
	sub.w	#SPACING,d5	; each ball is a little behind the one before
	and.w	#255,d5
	sub.w	#SPACING,d6
	and.w	#255,d6
	dbf	d7,place
	move.w	xphase,d0	; the x wave turns 2 steps a frame...
	addq.w	#2,d0
	and.w	#255,d0
	move.w	d0,xphase
	move.w	yphase,d0	; ...and the y wave 3: that makes the curve
	addq.w	#3,d0
	and.w	#255,d0
	move.w	d0,yphase
	btst	#6,$bfe001
	bne	frame
	rts

xphase:	dc.w	0
yphase:	dc.w	64

; makesprite: turn 16 x 16 ASCII art at a0 into sprite data lines at a1:
; for each line, two words: bit 0 of each pixel's colour, then bit 1.
; Changes d0-d5, a0, a1.
makesprite:
	moveq	#16-1,d5	; 16 lines
msline:
	moveq	#0,d2		; d2 = the line's low word (bit 0 of each colour)
	moveq	#0,d3		; d3 = the line's high word (bit 1)
	moveq	#16-1,d4	; 16 pixels, left to right
mspixel:
	add.w	d2,d2		; make room for the next pixel on the right
	add.w	d3,d3
	move.b	(a0)+,d0
	sub.b	#'0',d0		; '.' is negative: colour 0
	ble.s	msnext
	btst	#0,d0
	beq.s	msno0
	addq.w	#1,d2
msno0:
	btst	#1,d0
	beq.s	msnext
	addq.w	#1,d3
msnext:
	dbf	d4,mspixel
	move.w	d2,(a1)+
	move.w	d3,(a1)+
	dbf	d5,msline
	rts

; setsprite: write the two control words at a0 for a sprite d2 lines tall
; with its top-left pixel at x = d0, y = d1 on our screen. Changes d0-d4.
setsprite:
	add.w	#$80,d0		; HSTART: the sprite's x counts from $80
	add.w	#$2c,d1		; VSTART: the first line of our screen is $2c
	move.w	d1,d3
	add.w	d2,d3		; VSTOP: the line after the sprite
	move.w	d1,d4
	lsl.w	#8,d4		; first word: VSTART's low 8 bits...
	move.w	d0,d2
	lsr.w	#1,d2
	move.b	d2,d4		; ...and HSTART's top 8 bits
	move.w	d4,(a0)
	move.w	d3,d4
	lsl.w	#8,d4		; second word: VSTOP's low 8 bits,
	btst	#8,d1
	beq.s	ssv1
	or.w	#4,d4		; VSTART bit 8,
ssv1:
	btst	#8,d3
	beq.s	ssv2
	or.w	#2,d4		; VSTOP bit 8,
ssv2:
	btst	#0,d0
	beq.s	ssh
	or.w	#1,d4		; and HSTART bit 0
ssh:
	move.w	d4,2(a0)
	rts

; makesine: fill the sine table: 256 steps round the circle, 16384 = 1.0.
; A point (x, y) starts at (1, 0) and is turned a little at a time:
;   x = x - y * e,  then  y = y + x * e,  with e = 2 * pi / 256.
; Changes d0, d1, d2, d7, a0.
E	= 1608		; 2 * pi / 256 = 0.0245, times 65536
makesine:
	lea	sine,a0
	move.w	#16384,d0	; x = 1.0
	moveq	#0,d1		; y = 0
	move.w	#256-1,d7
msloop:
	move.w	d1,(a0)+	; y is the sine
	move.w	d1,d2
	muls.w	#E,d2		; y * e, as a 16.16 number...
	add.l	#$8000,d2	; ...rounded...
	swap	d2		; ...to a whole number
	sub.w	d2,d0		; x = x - y * e
	move.w	d0,d2
	muls.w	#E,d2
	add.l	#$8000,d2
	swap	d2
	add.w	d2,d1		; y = y + x * e
	dbf	d7,msloop
	rts

ball:
	dc.b	".....111111....."
	dc.b	"...1122222211..."
	dc.b	"..122222222221.."
	dc.b	".12233322222221."
	dc.b	".12333332222221."
	dc.b	"1223333322222221"
	dc.b	"1223333222222221"
	dc.b	"1222332222222221"
	dc.b	"1222222222222221"
	dc.b	"1222222222222221"
	dc.b	"1222222222222221"
	dc.b	".12222222222221."
	dc.b	".12222222222221."
	dc.b	"..122222222221.."
	dc.b	"...1122222211..."
	dc.b	".....111111....."
	even

logo:
	dc.b	"........................................"
	dc.b	"..3333333..3333333..333333....33333....."
	dc.b	"...2222112.11222222.1122211..1122211...."
	dc.b	"......1122.112......112..112.112..112..."
	dc.b	".....1122..111111...11111122.112..112..."
	dc.b	"....1122...1122222..1121122..112..112..."
	dc.b	"...1122....112......112.11...112..112..."
	dc.b	"..1111111..1111111..112..11...1111122..."
	dc.b	"...2222222..2222222..22...22...22222...."
	dc.b	"........................................"
	even

	SECTION	copperlist,DATA_C
copper:
	dc.w	$008e,$2c81	; DIWSTRT
	dc.w	$0090,$2cc1	; DIWSTOP
	dc.w	$0092,$0038	; DDFSTRT
	dc.w	$0094,$00d0	; DDFSTOP
	dc.w	$0100,$2200	; BPLCON0: 2 bitplanes
	dc.w	$0102,$0000
	dc.w	$0104,$0024	; BPLCON2: sprites in front of the bitplanes
	dc.w	$010c,$0011	; BPLCON4: sprites use colours 16-31
	dc.w	$0108,$0000
	dc.w	$010a,$0000
	dc.w	$01fc,$0000	; FMODE: 16-pixel sprites, like an A500
	dc.w	$0180,$0000	; colours 0-3: the logo
	dc.w	$0182,$0fa0
	dc.w	$0184,$0520
	dc.w	$0186,$0ff8
	dc.w	$01a2,$0700	; colours 17-19: sprites 0 and 1, red
	dc.w	$01a4,$0e20
	dc.w	$01a6,$0fca
	dc.w	$01aa,$0070	; colours 21-23: sprites 2 and 3, green
	dc.w	$01ac,$02e2
	dc.w	$01ae,$0cfc
	dc.w	$01b2,$0007	; colours 25-27: sprites 4 and 5, blue
	dc.w	$01b4,$022e
	dc.w	$01b6,$0ccf
	dc.w	$01ba,$0707	; colours 29-31: sprites 6 and 7, purple
	dc.w	$01bc,$0e2e
	dc.w	$01be,$0fcf
bplptr:
	dc.w	$00e0,$0000	; BPL1PTH
	dc.w	$00e2,$0000	; BPL1PTL
	dc.w	$00e4,$0000	; BPL2PTH
	dc.w	$00e6,$0000	; BPL2PTL
sprptr:
	dc.w	$0120,$0000	; SPR0PTH
	dc.w	$0122,$0000	; SPR0PTL
	dc.w	$0124,$0000	; SPR1PTH
	dc.w	$0126,$0000	; SPR1PTL
	dc.w	$0128,$0000	; SPR2PTH
	dc.w	$012a,$0000	; SPR2PTL
	dc.w	$012c,$0000	; SPR3PTH
	dc.w	$012e,$0000	; SPR3PTL
	dc.w	$0130,$0000	; SPR4PTH
	dc.w	$0132,$0000	; SPR4PTL
	dc.w	$0134,$0000	; SPR5PTH
	dc.w	$0136,$0000	; SPR5PTL
	dc.w	$0138,$0000	; SPR6PTH
	dc.w	$013a,$0000	; SPR6PTL
	dc.w	$013c,$0000	; SPR7PTH
	dc.w	$013e,$0000	; SPR7PTL
	dc.w	$ffff,$fffe

	SECTION	chipdata,BSS_C
planes:
	ds.b	PLANE*2
sprites:
	ds.w	8*(BALLDATA+2)

	SECTION	tables,BSS
sine:	ds.w	256		; sin(0) to sin(255/256 of a turn), 16384 = 1.0
