; From Zero to Demo - Chapter 9, exercise 1 (one possible answer)
; The sprite starfield behind the logo: BPLCON2 puts the bitplanes in front.

	INCLUDE	"ZERO:common/startup.s"

PLANE	= 40*256
LOGOTOP	= 88
LOGOROWS = 10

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
	lea	stars,a0	; build the stars: 8 sprites, 32 one-line stars each
	lea	speeds,a2	; and a table of their speeds
	moveq	#0,d6		; d6 = the sprite: 0-7
sprite:
	moveq	#0,d5		; d5 = the star in this sprite: 0-31
star:
	bsr	random		; a random HSTART, 0-511...
	and.w	#$1ff,d0
	sub.w	#$80,d0		; ...as an x for setsprite
	move.w	d5,d1
	lsl.w	#3,d1		; y = star * 8...
	add.w	d6,d1		; ...+ sprite: every line has one star
	moveq	#1,d2		; one line tall
	bsr	setsprite	; (changes d0-d4)
	move.w	d5,d0		; three layers: star number mod 3...
	divu.w	#3,d0
	swap	d0		; ...is the remainder: 0, 1 or 2
	addq.w	#1,d0		; colour 1, 2 or 3...
	move.b	d0,(a2)+	; ...and speed 1, 2 or 3
	moveq	#0,d1
	moveq	#0,d2
	btst	#0,d0
	beq.s	sb1
	move.w	#$8000,d1	; the pixel: the leftmost bit
sb1:
	btst	#1,d0
	beq.s	sb2
	move.w	#$8000,d2
sb2:
	move.w	d1,4(a0)	; the star's one line of data
	move.w	d2,6(a0)
	addq.l	#8,a0		; the next star
	addq.w	#1,d5
	cmp.w	#32,d5
	bne.s	star
	clr.l	(a0)+		; the end of this sprite
	addq.w	#1,d6
	cmp.w	#8,d6
	bne.s	sprite
	move.l	#stars+0*(32*4+2)*2,d0
	move.w	d0,sprptr+6
	swap	d0
	move.w	d0,sprptr+2
	move.l	#stars+1*(32*4+2)*2,d0
	move.w	d0,sprptr+14
	swap	d0
	move.w	d0,sprptr+10
	move.l	#stars+2*(32*4+2)*2,d0
	move.w	d0,sprptr+22
	swap	d0
	move.w	d0,sprptr+18
	move.l	#stars+3*(32*4+2)*2,d0
	move.w	d0,sprptr+30
	swap	d0
	move.w	d0,sprptr+26
	move.l	#stars+4*(32*4+2)*2,d0
	move.w	d0,sprptr+38
	swap	d0
	move.w	d0,sprptr+34
	move.l	#stars+5*(32*4+2)*2,d0
	move.w	d0,sprptr+46
	swap	d0
	move.w	d0,sprptr+42
	move.l	#stars+6*(32*4+2)*2,d0
	move.w	d0,sprptr+54
	swap	d0
	move.w	d0,sprptr+50
	move.l	#stars+7*(32*4+2)*2,d0
	move.w	d0,sprptr+62
	swap	d0
	move.w	d0,sprptr+58
	move.l	#copper,$dff080
	move.w	#0,$dff088
	move.w	#$83a0,$dff096	; DMACON: DMAEN + BPLEN + COPEN + SPREN

frame:
	bsr	waitframe
	lea	stars+1,a0	; move every star: add its speed to the top 8 bits
	lea	speeds,a1	; of HSTART (the low byte of its first word)
	move.w	#8*32-1,d7
	moveq	#0,d6		; d6 = the star in this sprite: 0-31
mvstar:
	move.b	(a1)+,d0	; 1, 2 or 3: 2, 4 or 6 pixels
	add.b	d0,(a0)
	addq.l	#8,a0		; the next star
	addq.w	#1,d6
	and.w	#31,d6
	bne.s	mvsame
	addq.l	#4,a0		; skip a sprite's end words
mvsame:
	dbf	d7,mvstar
	btst	#6,$bfe001
	bne	frame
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

; random: d0 = a new random word (the LFSR from Chapter 6). Changes d1.
random:
	move.w	seed,d0
	moveq	#16-1,d1
rnloop:
	lsr.w	#1,d0
	bcc.s	rnskip
	eor.w	#$b400,d0
rnskip:
	dbf	d1,rnloop
	move.w	d0,seed
	rts

seed:	dc.w	$ace1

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
	dc.w	$0104,$0000	; BPLCON2: the bitplanes in front of all sprites
	dc.w	$010c,$0011	; BPLCON4: sprites use colours 16-31
	dc.w	$0108,$0000
	dc.w	$010a,$0000
	dc.w	$01fc,$0000	; FMODE: 16-pixel sprites, like an A500
	dc.w	$0180,$0000	; colours 0-3: the logo
	dc.w	$0182,$0fa0
	dc.w	$0184,$0520
	dc.w	$0186,$0ff8
	dc.w	$01a2,$0555	; colours 17-19, 21-23...: three greys for three speeds
	dc.w	$01a4,$0aaa
	dc.w	$01a6,$0fff
	dc.w	$01aa,$0555
	dc.w	$01ac,$0aaa
	dc.w	$01ae,$0fff
	dc.w	$01b2,$0555
	dc.w	$01b4,$0aaa
	dc.w	$01b6,$0fff
	dc.w	$01ba,$0555
	dc.w	$01bc,$0aaa
	dc.w	$01be,$0fff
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
stars:
	ds.w	8*(32*4+2)	; 8 sprites: 32 stars of 4 words, then the end
speeds:
	ds.b	8*32
