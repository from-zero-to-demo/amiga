; From Zero to Demo - Chapter 15, step 1
; Filled shapes: the blitter draws their edges, one pixel per line, then
; fills between them.

	INCLUDE	"ZERO:common/startup.s"

PLANES	= 1

main:
	move.w	#$8240,$dff096	; blitter on
	lea	screen,a0
	bsr	clearscreen
	move.l	#screen,d0
	bsr	show
	bsr	initline
	lea	shapes,a2	; draw every edge
	move.w	(a2)+,d7
	subq.w	#1,d7
edge:
	movem.w	(a2)+,d0-d3
	lea	screen,a0
	bsr	fline
	dbf	d7,edge
	bsr	fill		; and fill
	bsr	waitblit
	move.l	#copper,$dff080
	move.w	#0,$dff088
	move.w	#$83c0,$dff096	; DMACON: DMAEN + BPLEN + COPEN + BLTEN
wait:
	btst	#6,$bfe001
	bne.s	wait
	rts

drawing:	dc.l	screen	; (fill fills the screen named here)

; fill: fill every plane of the drawing screen in one blit. The blitter works
; backwards (descending) from the last word, and turns the fill on and off
; at each pixel set in a line.
fill:
	move.l	drawing,a0
	add.l	#40*256*PLANES-2,a0	; the last word of the last plane
	bsr	waitblit
	move.w	#$09f0,$dff040	; BLTCON0: A to D
	move.w	#$0012,$dff042	; BLTCON1: exclusive fill + descending
	move.l	a0,$dff050	; BLTAPT
	move.l	a0,$dff054	; BLTDPT
	move.w	#0,$dff064	; BLTAMOD
	move.w	#0,$dff066	; BLTDMOD
	move.w	#((256*PLANES)<<6)+20,$dff058	; BLTSIZE: go!
	rts

; fline: draw an edge from (d0,d1) to (d2,d3) in the plane at a0, ready for
; the fill: one pixel per screen line, flipped (XOR), and the top pixel left
; out. Flat edges are left out altogether. Changes d0-d5, a1.
fline:
	cmp.w	d1,d3
	beq	flskip		; flat: the fill doesn't need it
	bgt.s	florder		; draw downwards: swap the ends if needed
	exg	d0,d2
	exg	d1,d3
florder:
	move.w	d1,d4
	mulu.w	#40,d4
	move.w	d0,d5
	lsr.w	#3,d5
	add.w	d5,d4		; the byte holding the first pixel
	bsr	waitblit	; (the last line may still be drawing)
	move.w	d0,d5
	not.w	d5
	bchg	d5,(a0,d4.l)	; flip the first pixel: the line flips it back
	and.w	#$fffe,d4	; the word holding it...
	lea	(a0,d4.l),a1	; ...on the screen
	sub.w	d0,d2		; d2 = dx
	sub.w	d1,d3		; d3 = dy
	and.w	#15,d0
	ror.w	#4,d0		; the first pixel's place in its word, at the top
	or.w	#$0b4a,d0	; BLTCON0: A, C, D; D = A xor C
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
	or.w	#$03,d5		; LINE mode + SING: one pixel per screen line
	lsr.w	#1,d2		; dmax again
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

flskip:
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

; show: point the copper list at the planes of the screen d0. Changes d0-d2, a0.
show:
	lea	bplptr+2,a0
	moveq	#PLANES-1,d2
shplane:
	move.l	d0,d1
	swap	d1
	move.w	d1,(a0)		; the high word...
	move.w	d0,4(a0)	; ...and the low word
	addq.l	#8,a0
	add.l	#40*256,d0	; the next plane
	dbf	d2,shplane
	rts

; clearscreen: clear all the planes at a0 with the blitter
clearscreen:
	bsr	waitblit
	move.w	#$0100,$dff040
	move.w	#$0000,$dff042
	move.l	a0,$dff054
	move.w	#0,$dff066
	move.w	#((256*PLANES)<<6)+20,$dff058
	rts

shapes:
	dc.w	12		; edges: x0,y0, x1,y1
	; a triangle
	dc.w	40,60, 130,90
	dc.w	130,90, 60,200
	dc.w	60,200, 40,60
	; a square, tilted
	dc.w	150,120, 200,100
	dc.w	200,100, 220,150
	dc.w	220,150, 170,170
	dc.w	170,170, 150,120
	; a five-pointed star: its lines cross
	dc.w	250,75, 282,174
	dc.w	282,174, 198,113
	dc.w	198,113, 302,113
	dc.w	302,113, 218,174
	dc.w	218,174, 250,75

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
	dc.w	$0180,$013	; colour 0: navy
	dc.w	$0182,$fa0	; colour 1: the shapes
bplptr:
	dc.w	$00e0,$0000	; BPL1PTH
	dc.w	$00e2,$0000	; BPL1PTL
	dc.w	$ffff,$fffe

	SECTION	chipdata,BSS_C
screen:
	ds.b	40*256
