; From Zero to Demo - Chapter 9, exercise 2 (one possible answer)
; Attached sprites: four 15-colour balls, each made of two sprites,
; bouncing over the logo.

	INCLUDE	"ZERO:common/startup.s"

PLANE	= 40*256
LOGOTOP	= 88
LOGOROWS = 10
NBALLS	= 4
BALLDATA = 2+16*2
MAXX	= 320-16
MAXY	= 256-16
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
	lea	sprites,a3	; build four pairs of sprites
	moveq	#4-1,d7
build:
	lea	ball15,a0
	lea	4(a3),a1	; the even sprite's picture
	lea	(BALLDATA+2)*2+4(a3),a2	; the odd sprite's, right after it
	bsr	makeattached
	clr.l	(a1)		; the end of both sprites
	clr.l	(a2)
	add.w	#(BALLDATA+2)*2*2,a3	; the next pair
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
	lea	balls,a2	; both sprites of a pair go in the same place
	lea	sprites,a0
	moveq	#NBALLS-1,d7
place:
	move.w	B_X(a2),d0
	move.w	B_Y(a2),d1
	moveq	#16,d2
	bsr	setsprite	; the even sprite...
	move.l	(a0),(BALLDATA+2)*2(a0)	; ...and the same control words for the odd one,
	or.w	#$0080,(BALLDATA+2)*2+2(a0)	; with ATTACH set
	add.w	#BSIZE,a2
	add.w	#(BALLDATA+2)*2*2,a0
	dbf	d7,place
	btst	#6,$bfe001
	bne	frame
	rts

balls:			; x, y, dx, dy
	dc.w	10,20,1,2,	120,200,2,-1,	200,40,-2,3,	280,140,-3,1

; makeattached: turn 16 x 16 art at a0 (colours 0-f) into an attached pair:
; bits 0 and 1 of each colour go to the sprite at a1, bits 2 and 3 to the
; sprite at a2. Changes d0-d6, a0-a2.
makeattached:
	moveq	#16-1,d6
maline:
	moveq	#0,d2		; four words: one per bit of the colour
	moveq	#0,d3
	moveq	#0,d4
	moveq	#0,d5
	moveq	#16-1,d1
mapixel:
	add.w	d2,d2
	add.w	d3,d3
	add.w	d4,d4
	add.w	d5,d5
	move.b	(a0)+,d0
	sub.b	#'0',d0		; '0'-'9' become 0-9, '.' is negative
	bmi.s	manext
	cmp.b	#9,d0
	ble.s	madigit
	sub.b	#'a'-'0'-10,d0	; 'a'-'f' become 10-15
madigit:
	btst	#0,d0
	beq.s	ma1
	addq.w	#1,d2
ma1:
	btst	#1,d0
	beq.s	ma2
	addq.w	#1,d3
ma2:
	btst	#2,d0
	beq.s	ma3
	addq.w	#1,d4
ma3:
	btst	#3,d0
	beq.s	manext
	addq.w	#1,d5
manext:
	dbf	d1,mapixel
	move.w	d2,(a1)+	; the even sprite: bits 0 and 1
	move.w	d3,(a1)+
	move.w	d4,(a2)+	; the odd sprite: bits 2 and 3
	move.w	d5,(a2)+
	dbf	d6,maline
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

ball15:			; a 15-colour ball: 1 is the darkest, f the brightest
	dc.b	"......9887......"
	dc.b	"....aaa99876...."
	dc.b	"..abbbbba98654.."
	dc.b	"..bccdccb98764.."
	dc.b	".abceeecba97653."
	dc.b	".abdefedba97653."
	dc.b	"9abceeecba976532"
	dc.b	"89bccdccb9876432"
	dc.b	"89abbbbba9865431"
	dc.b	"7899aaa998765321"
	dc.b	".78899988765432."
	dc.b	".66777776654321."
	dc.b	"..566666554321.."
	dc.b	"..445554433211.."
	dc.b	"....33333221...."
	dc.b	"......2211......"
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
	dc.w	$01a2,$0102	; colour 17
	dc.w	$01a4,$0203	; colour 18
	dc.w	$01a6,$0315	; colour 19
	dc.w	$01a8,$0426	; colour 20
	dc.w	$01aa,$0537	; colour 21
	dc.w	$01ac,$0649	; colour 22
	dc.w	$01ae,$075a	; colour 23
	dc.w	$01b0,$086b	; colour 24
	dc.w	$01b2,$097c	; colour 25
	dc.w	$01b4,$0a8d	; colour 26
	dc.w	$01b6,$0b9e	; colour 27
	dc.w	$01b8,$0cae	; colour 28
	dc.w	$01ba,$0dcf	; colour 29
	dc.w	$01bc,$0edf	; colour 30
	dc.w	$01be,$0fff	; colour 31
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
	ds.w	8*(BALLDATA+2)	; eight sprites: control words, 16 lines, end
