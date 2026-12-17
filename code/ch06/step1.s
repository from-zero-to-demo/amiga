; From Zero to Demo - Chapter 6, step 1
; Random numbers from an LFSR: 500 dots scattered over the screen.

	INCLUDE	"ZERO:common/startup.s"

PLANE	= 40*256

main:
	lea	plane,a0	; clear the bitplane
	move.w	#PLANE/4-1,d7
clear:
	clr.l	(a0)+
	dbf	d7,clear

	lea	plane,a0
	move.w	#500-1,d7	; 500 dots
dots:
	bsr	random
	mulu.w	#320,d0		; a random word times 320...
	swap	d0		; ...the top word is 0-319
	move.w	d0,d4		; d4 = x
	bsr	random
	and.w	#255,d0		; the low 8 bits: 0-255
	move.w	d0,d1		; d1 = y
	move.w	d4,d0		; d0 = x
	bsr	plot
	dbf	d7,dots

	move.l	#plane,d0
	move.w	d0,bplptr+6
	swap	d0
	move.w	d0,bplptr+2
	move.l	#copper,$dff080
	move.w	#0,$dff088
	move.w	#$8380,$dff096
wait:
	btst	#6,$bfe001
	bne.s	wait
	rts

; random: d0 = a new random word. Changes d1.
; A 16-bit LFSR makes one new bit per step, so we step it 16 times.
random:
	move.w	seed,d0
	moveq	#16-1,d1
rstep:
	lsr.w	#1,d0		; shift right; the bit that falls out goes to carry
	bcc.s	rnext		; it was 0: nothing more to do
	eor.w	#$b400,d0	; it was 1: flip the "tap" bits
rnext:
	dbf	d1,rstep
	move.w	d0,seed
	rts

seed:	dc.w	$ace1		; any number except 0

; plot: set the pixel at x = d0, y = d1 in the bitplane at a0
; changes d2, d3 and a1
plot:
	move.w	d1,d2
	mulu.w	#40,d2
	move.w	d0,d3
	lsr.w	#3,d3
	add.w	d3,d2
	move.l	a0,a1
	add.w	d2,a1
	move.w	d0,d3
	not.w	d3
	bset	d3,(a1)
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
	dc.w	$0182,$0fff	; COLOR01: white
bplptr:
	dc.w	$00e0,$0000	; BPL1PTH
	dc.w	$00e2,$0000	; BPL1PTL
	dc.w	$ffff,$fffe

	SECTION	bitplane,BSS_C
plane:
	ds.b	PLANE
