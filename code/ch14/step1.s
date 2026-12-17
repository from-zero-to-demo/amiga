; From Zero to Demo - Chapter 14, step 1
; Lines with the blitter: 32 lines from the middle of the screen out to a
; circle, one in every direction.

	INCLUDE	"ZERO:common/startup.s"

main:
	move.w	#$8240,$dff096	; blitter on
	bsr	waitblit
	move.w	#$0100,$dff040	; clear the screen
	move.w	#$0000,$dff042
	move.l	#screen,$dff054
	move.w	#0,$dff066
	move.w	#(256<<6)+20,$dff058
	bsr	makesine
	move.l	#screen,d0
	move.w	d0,bplptr+6
	swap	d0
	move.w	d0,bplptr+2
	bsr	initline
	lea	sine,a2
	moveq	#0,d7		; d7 = the step round the circle
spoke:
	move.w	d7,d0
	add.w	#64,d0		; cos = sin a quarter turn on
	and.w	#255,d0
	add.w	d0,d0
	move.w	(a2,d0.w),d2
	muls.w	#110,d2
	moveq	#14,d0
	asr.l	d0,d2
	add.w	#160,d2		; x2 = 160 + cos * 110
	move.w	d7,d0
	add.w	d0,d0
	move.w	(a2,d0.w),d3
	muls.w	#110,d3
	moveq	#14,d0
	asr.l	d0,d3
	add.w	#128,d3		; y2 = 128 + sin * 110
	move.w	#160,d0		; from the middle
	move.w	#128,d1
	lea	screen,a0
	bsr	line
	addq.w	#8,d7		; 32 spokes
	cmp.w	#256,d7
	bne.s	spoke
	move.l	#copper,$dff080
	move.w	#0,$dff088
	move.w	#$83c0,$dff096	; DMACON: DMAEN + BPLEN + COPEN + BLTEN
wait:
	btst	#6,$bfe001
	bne.s	wait
	bsr	waitblit
	rts

; line: draw a line from (d0,d1) to (d2,d3) in the plane at a0 (40 bytes a
; line) with the blitter's line mode. Changes d0-d5, a1.
line:
	cmp.w	d1,d3		; draw downwards: swap the ends if needed
	bge.s	lnorder		; (not required, but it keeps things simple)
	exg	d0,d2
	exg	d1,d3
lnorder:
	move.w	d1,d4
	mulu.w	#40,d4
	move.w	d0,d5
	lsr.w	#3,d5
	and.w	#$fffe,d5	; the word holding the first pixel...
	add.w	d5,d4
	lea	(a0,d4.l),a1	; ...on the screen
	sub.w	d0,d2		; d2 = dx
	sub.w	d1,d3		; d3 = dy (never negative now)
	and.w	#15,d0
	ror.w	#4,d0		; the first pixel's place in its word, at the top
	or.w	#$0bca,d0	; BLTCON0: A, C, D; D = A ? B : C
	moveq	#0,d5		; d5 = BLTCON1's octant bits
	tst.w	d2
	bpl.s	lnright
	neg.w	d2		; dx = |dx|
	moveq	#1,d5		; remember: going left
lnright:
	cmp.w	d3,d2		; which is longer, dx or dy?
	bge.s	lnxmajor
	exg	d2,d3		; y-major: d2 = dmax = dy, d3 = dmin = dx
	lsl.w	#3,d5		; SUL: "sometimes left" if going left
	bra.s	lnoct
lnxmajor:			; x-major: d2 = dmax = dx, d3 = dmin = dy
	lsl.w	#2,d5		; AUL: "always left" if going left
	or.w	#$10,d5		; SUD: the y step is the "sometimes" one
lnoct:
	add.w	d3,d3		; 2 * dmin
	add.w	d3,d3		; 4 * dmin
	add.w	d2,d2		; 2 * dmax
	move.w	d3,d4
	sub.w	d2,d4		; d4 = 4 * dmin - 2 * dmax
	bpl.s	lnsign
	or.w	#$40,d5		; SIGN: it's negative
lnsign:
	or.w	#$01,d5		; LINE mode
	lsr.w	#1,d2		; dmax again
	bsr	waitblit
	move.w	d0,$dff040	; BLTCON0
	move.w	d5,$dff042	; BLTCON1
	ext.l	d4
	move.l	d4,$dff050	; BLTAPT: 4 * dmin - 2 * dmax
	move.w	d3,$dff062	; BLTBMOD: 4 * dmin
	sub.w	d2,d3
	sub.w	d2,d3
	sub.w	d2,d3
	sub.w	d2,d3		; 4 * dmin - 4 * dmax
	move.w	d3,$dff064	; BLTAMOD: 4 * (dmin - dmax)
	move.l	a1,$dff048	; BLTCPT: the first pixel's word
	move.l	a1,$dff054	; BLTDPT: the same
	addq.w	#1,d2		; dmax + 1 pixels
	lsl.w	#6,d2
	addq.w	#2,d2		; width 2: line mode always says 2
	move.w	d2,$dff058	; BLTSIZE: go!
	rts

; initline: the blitter registers that stay the same for every line.
initline:
	bsr	waitblit
	move.w	#$8000,$dff074	; BLTADAT: one pixel, which the blitter moves along
	move.w	#$ffff,$dff072	; BLTBDAT: the pattern: a solid line
	move.w	#$ffff,$dff044	; BLTAFWM
	move.w	#$ffff,$dff046	; BLTALWM
	move.w	#40,$dff060	; BLTCMOD: the screen's width in bytes
	move.w	#40,$dff066	; BLTDMOD
	rts

; waitblit: wait until the blitter has finished. Changes no registers.
waitblit:
	tst.w	$dff002
wbloop:
	btst	#6,$dff002
	bne.s	wbloop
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
	dc.w	$01fc,$0000
	dc.w	$0180,$0013	; colour 0: navy
	dc.w	$0182,$0fc4	; colour 1: the lines
bplptr:
	dc.w	$00e0,$0000	; BPL1PTH
	dc.w	$00e2,$0000	; BPL1PTL
	dc.w	$ffff,$fffe

	SECTION	chipdata,BSS_C
screen:
	ds.b	40*256

	SECTION	tables,BSS
sine:	ds.w	256
