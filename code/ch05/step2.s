; From Zero to Demo - Chapter 5, step 2
; Plot single pixels: a frame round the screen and a diagonal line.

	INCLUDE	"ZERO:common/startup.s"

PLANE	= 40*256

main:
	lea	plane,a0	; clear the bitplane: all pixels 0
	move.w	#PLANE/4-1,d7
clear:
	clr.l	(a0)+
	dbf	d7,clear

	lea	plane,a0	; a0 = the bitplane, for plot
	move.w	#319,d6		; top and bottom edges
hline:
	move.w	d6,d0
	moveq	#0,d1
	bsr	plot		; (x, 0)
	move.w	#255,d1
	bsr	plot		; (x, 255)
	dbf	d6,hline

	move.w	#255,d6		; left and right edges
vline:
	moveq	#0,d0
	move.w	d6,d1
	bsr	plot		; (0, y)
	move.w	#319,d0
	bsr	plot		; (319, y)
	dbf	d6,vline

	move.w	#255,d6		; a diagonal: x = y
diag:
	move.w	d6,d0
	move.w	d6,d1
	bsr	plot
	dbf	d6,diag

	move.l	#plane,d0
	move.w	d0,bplptr+6
	swap	d0
	move.w	d0,bplptr+2
	move.l	#copper,$dff080
	move.w	#0,$dff088
	move.w	#$8380,$dff096	; DMACON: bitplanes and copper on
wait:
	btst	#6,$bfe001
	bne.s	wait
	rts

; plot: set the pixel at x = d0, y = d1 in the bitplane at a0
; changes d2, d3 and a1
plot:
	move.w	d1,d2
	mulu.w	#40,d2		; y * 40: the first byte of line y
	move.w	d0,d3
	lsr.w	#3,d3		; x / 8: which byte along the line
	add.w	d3,d2		; d2 = the byte's offset in the bitplane
	move.l	a0,a1
	add.w	d2,a1		; a1 = the byte's address
	move.w	d0,d3
	not.w	d3		; the bit: 7 - (x and 7)
	bset	d3,(a1)		; set it
	rts

	SECTION	copperlist,DATA_C
copper:
	dc.w	$008e,$2c81	; DIWSTRT
	dc.w	$0090,$2cc1	; DIWSTOP
	dc.w	$0092,$0038	; DDFSTRT
	dc.w	$0094,$00d0	; DDFSTOP
	dc.w	$0100,$1200	; BPLCON0: 1 bitplane
	dc.w	$0102,$0000
	dc.w	$0104,$0000
	dc.w	$0108,$0000
	dc.w	$010a,$0000
	dc.w	$01fc,$0000
	dc.w	$0180,$0000	; COLOR00: black
	dc.w	$0182,$0fe0	; COLOR01: yellow
bplptr:
	dc.w	$00e0,$0000	; BPL1PTH
	dc.w	$00e2,$0000	; BPL1PTL
	dc.w	$ffff,$fffe

	SECTION	bitplane,BSS_C
plane:
	ds.b	PLANE
