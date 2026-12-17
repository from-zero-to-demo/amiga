; From Zero to Demo - Chapter 9, step 3
; Re-using sprites: each sprite shows four balls, one below the other.
; 8 sprites, 32 balls.

	INCLUDE	"ZERO:common/startup.s"

PLANE	= 40*256
LOGOTOP	= 88
LOGOROWS = 10
NBALLS	= 32
PERSPR	= 4		; balls in one sprite
BAND	= 64		; each of a sprite's balls stays in its own band of 64 lines
BALLDATA = 2+16*2	; words in one ball: control words, 16 lines
SPRDATA	= PERSPR*BALLDATA+2	; words in one sprite: 4 balls, then the end
MAXX	= 320-16
MAXY	= BAND-16-2	; a ball stops 2 lines short of the next band
B_X	= 0		; one ball: x, y, speed in x and y
B_Y	= 2
B_DX	= 4
B_DY	= 6
BSIZE	= 8

main:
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
	lea	sprites,a3	; build 32 balls: 8 sprites of 4
	moveq	#NBALLS-1,d7
build:
	lea	ball,a0
	lea	4(a3),a1
	bsr	makesprite
	add.w	#BALLDATA*2,a3	; the next ball follows straight on...
	move.w	d7,d0
	and.w	#PERSPR-1,d0
	bne.s	same
	clr.l	(a3)+		; ...but after every 4th: the end of the sprite
same:
	dbf	d7,build
	move.l	#sprites+0*SPRDATA*2,d0
	move.w	d0,sprptr+6
	swap	d0
	move.w	d0,sprptr+2
	move.l	#sprites+1*SPRDATA*2,d0
	move.w	d0,sprptr+14
	swap	d0
	move.w	d0,sprptr+10
	move.l	#sprites+2*SPRDATA*2,d0
	move.w	d0,sprptr+22
	swap	d0
	move.w	d0,sprptr+18
	move.l	#sprites+3*SPRDATA*2,d0
	move.w	d0,sprptr+30
	swap	d0
	move.w	d0,sprptr+26
	move.l	#sprites+4*SPRDATA*2,d0
	move.w	d0,sprptr+38
	swap	d0
	move.w	d0,sprptr+34
	move.l	#sprites+5*SPRDATA*2,d0
	move.w	d0,sprptr+46
	swap	d0
	move.w	d0,sprptr+42
	move.l	#sprites+6*SPRDATA*2,d0
	move.w	d0,sprptr+54
	swap	d0
	move.w	d0,sprptr+50
	move.l	#sprites+7*SPRDATA*2,d0
	move.w	d0,sprptr+62
	swap	d0
	move.w	d0,sprptr+58
	move.l	#copper,$dff080
	move.w	#0,$dff088
	move.w	#$83a0,$dff096	; DMACON: DMAEN + BPLEN + COPEN + SPREN

frame:
	bsr	waitframe
	lea	balls,a2	; move every ball, bouncing off the edges
	moveq	#NBALLS-1,d7
move:
	move.w	B_X(a2),d0
	add.w	B_DX(a2),d0
	bmi.s	bouncex
	cmp.w	#MAXX,d0
	ble.s	okx
bouncex:
	neg.w	B_DX(a2)
	move.w	B_X(a2),d0
okx:
	move.w	d0,B_X(a2)
	move.w	B_Y(a2),d1
	add.w	B_DY(a2),d1
	bmi.s	bouncey
	cmp.w	#MAXY,d1
	ble.s	oky
bouncey:
	neg.w	B_DY(a2)
	move.w	B_Y(a2),d1
oky:
	move.w	d1,B_Y(a2)
	add.w	#BSIZE,a2
	dbf	d7,move
	lea	balls,a2	; write the positions into the sprites
	lea	sprites,a0
	moveq	#0,d7		; d7 = the ball number: 0-31
place:
	move.w	B_X(a2),d0
	move.w	d7,d1
	and.w	#PERSPR-1,d1	; which of the sprite's 4 balls...
	mulu.w	#BAND,d1	; ...gives its band
	add.w	B_Y(a2),d1
	moveq	#16,d2
	bsr	setsprite
	add.w	#BSIZE,a2
	add.w	#BALLDATA*2,a0
	addq.w	#1,d7
	move.w	d7,d0
	and.w	#PERSPR-1,d0
	bne.s	nextball
	addq.l	#4,a0		; skip the end words
nextball:
	cmp.w	#NBALLS,d7
	bne.s	place
	btst	#6,$bfe001
	bne	frame
	rts

balls:			; x, y (inside its band), dx, dy
	dc.w	237,39,-1,1
	dc.w	70,11,3,-1
	dc.w	173,32,1,-1
	dc.w	171,35,2,-1
	dc.w	194,10,3,1
	dc.w	216,10,-2,-1
	dc.w	26,7,-2,-1
	dc.w	196,6,-1,-1
	dc.w	114,26,-3,1
	dc.w	107,25,-1,1
	dc.w	22,12,3,-1
	dc.w	210,3,1,1
	dc.w	71,1,-2,1
	dc.w	57,38,-3,-1
	dc.w	296,12,-2,1
	dc.w	4,5,-2,-1
	dc.w	256,5,2,1
	dc.w	275,12,1,-1
	dc.w	203,12,3,-1
	dc.w	296,9,-2,-1
	dc.w	27,17,2,-1
	dc.w	137,36,-3,-1
	dc.w	206,15,-2,-1
	dc.w	187,43,2,-1
	dc.w	177,7,2,1
	dc.w	231,13,1,-1
	dc.w	294,1,1,1
	dc.w	0,27,-3,-1
	dc.w	113,28,-1,1
	dc.w	45,19,3,1
	dc.w	52,33,-3,-1
	dc.w	195,35,1,1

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
	ds.w	8*SPRDATA
