; From Zero to Demo - Chapter 7, exercise 2 (one possible answer)
; The logo drops in from the top and bounces to a stop. Double buffered,
; and the blitter does all the drawing: clear the screen, copy the logo.

	INCLUDE	"ZERO:common/startup.s"

PLANE	= 40*256
REST	= 88		; where the logo comes to rest
LOGOROWS = 10
LOGOLINES = LOGOROWS*8
LOGOPLANE = 40*LOGOLINES

main:
	move.w	#$8240,$dff096	; DMACON: blitter DMA on
	lea	screen1,a0	; clear both screens...
	bsr	clearscreen
	lea	screen2,a0
	bsr	clearscreen
	bsr	waitblit
	move.w	#$0100,$dff040	; ...and the logo buffer
	move.l	#logobuf,$dff054
	move.w	#((LOGOLINES*2)<<6)+20,$dff058
	bsr	waitblit

	lea	logo,a0		; a0 = the next character of art
	lea	logobuf,a1	; a1 = where its block starts in plane 1 of the buffer
	moveq	#LOGOROWS-1,d7
row:
	moveq	#40-1,d6	; 40 characters per row
char:
	move.b	(a0)+,d0
	sub.b	#'0',d0		; '1','2','3' become 1, 2, 3; '.' goes negative
	ble.s	next		; 0 or less: nothing to draw
	move.l	a1,a2
	moveq	#8-1,d5		; the block is 8 lines tall
block:
	btst	#0,d0		; bit 0 of the colour...
	beq.s	no1
	move.b	#$ff,(a2)	; ...goes into plane 1
no1:
	btst	#1,d0		; bit 1...
	beq.s	no2
	move.b	#$ff,LOGOPLANE(a2)	; ...into the buffer's plane 2
no2:
	add.w	#40,a2		; next line down
	dbf	d5,block
next:
	addq.l	#1,a1		; next block to the right
	dbf	d6,char
	add.w	#7*40,a1	; a1 is one line down: skip 7 more
	dbf	d7,row

	move.l	#screen1,d0
	bsr	show
	move.l	#copper,$dff080
	move.w	#0,$dff088
	move.w	#$83c0,$dff096	; DMACON: DMAEN + BPLEN + COPEN + BLTEN

	moveq	#0,d6		; d6 = y of the logo's top line
	moveq	#0,d5		; d5 = its speed, in lines per frame (down is +)
frame:
	addq.w	#1,d5		; gravity: a little faster every frame
	add.w	d5,d6
	cmp.w	#REST,d6
	blt.s	falling
	move.w	#REST,d6	; hit the floor:
	neg.w	d5		; bounce back up...
	asr.w	#1,d5		; ...at half the speed
falling:
	move.l	drawing,a0
	bsr	clearscreen
	move.w	d6,d0
	mulu.w	#40,d0
	move.l	drawing,a1
	add.l	d0,a1		; to: line d6 of the drawing screen
	lea	logobuf,a0	; from: the logo buffer
	bsr	copylogo	; plane 1
	add.l	#LOGOPLANE,a0
	add.l	#PLANE,a1
	bsr	copylogo	; plane 2

	bsr	waitframe
	move.l	drawing,d0
	bsr	show
	move.l	showing,d1
	move.l	d0,showing
	move.l	d1,drawing
	btst	#6,$bfe001
	bne.s	frame
	rts

; clearscreen: clear both planes of the screen at a0 with the blitter
clearscreen:
	bsr	waitblit
	move.w	#$0100,$dff040	; D only, D = 0
	move.w	#$0000,$dff042
	move.l	a0,$dff054
	move.w	#0,$dff066
	move.w	#(512<<6)+20,$dff058
	rts

; copylogo: copy one plane of the logo (80 lines, full width) from a0 to a1
copylogo:
	bsr	waitblit
	move.w	#$09f0,$dff040	; A and D, D = A
	move.w	#$0000,$dff042
	move.w	#$ffff,$dff044
	move.w	#$ffff,$dff046
	move.l	a0,$dff050
	move.l	a1,$dff054
	move.w	#0,$dff064
	move.w	#0,$dff066
	move.w	#(LOGOLINES<<6)+20,$dff058
	rts

; show: put the screen at d0 (two planes) into the copper list. Changes d1.
show:
	move.l	d0,d1
	move.w	d1,bplptr+6
	swap	d1
	move.w	d1,bplptr+2
	move.l	d0,d1
	add.l	#PLANE,d1
	move.w	d1,bplptr+14
	swap	d1
	move.w	d1,bplptr+10
	rts

showing:	dc.l	screen1
drawing:	dc.l	screen2

; waitblit: wait until the blitter has finished. Changes no registers.
waitblit:
	tst.w	$dff002
wbloop:
	btst	#6,$dff002
	bne.s	wbloop
	rts

; the logo: '.' = colour 0, '1' to '3' = colours 1 to 3. 40 x 10 characters.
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
	dc.w	$0104,$0000
	dc.w	$0108,$0000
	dc.w	$010a,$0000
	dc.w	$01fc,$0000
	dc.w	$0180,$0000	; colour 0: black
	dc.w	$0182,$0fa0	; colour 1: gold, the letters
	dc.w	$0184,$0520	; colour 2: dark brown, the shadow
	dc.w	$0186,$0ff8	; colour 3: pale yellow, the top edge
bplptr:
	dc.w	$00e0,$0000	; BPL1PTH
	dc.w	$00e2,$0000	; BPL1PTL
	dc.w	$00e4,$0000	; BPL2PTH
	dc.w	$00e6,$0000	; BPL2PTL
	dc.w	$ffff,$fffe

	SECTION	screens,BSS_C
screen1:
	ds.b	PLANE*2
screen2:
	ds.b	PLANE*2
logobuf:
	ds.b	LOGOPLANE*2
