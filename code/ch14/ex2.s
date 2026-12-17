; From Zero to Demo - Chapter 14, exercise 2 (one possible answer)
; The 3D logo turning in front of a 3D starfield: 64 points flying at us,
; through the same perspective.

	INCLUDE	"ZERO:common/startup.s"

SPINX	= 1
SPINY	= 2
SPINZ	= 0
MAXPOINTS = 54
ZOOM	= 512
DIST	= 300
STARS	= 64

main:
	move.w	#$8240,$dff096	; blitter on
	move.l	#screen1,a0
	bsr	clearscreen
	move.l	#screen2,a0
	bsr	clearscreen
	bsr	makesine
	bsr	initstars
	move.l	#screen1,d0
	bsr	show
	move.l	#copper,$dff080
	move.w	#0,$dff088
	move.w	#$83c0,$dff096	; DMACON: DMAEN + BPLEN + COPEN + BLTEN

frame:
	move.l	drawing,a0	; clear the screen we draw on
	bsr	clearscreen
	bsr	setangles	; meanwhile: turn the object
	bsr	waitblit
	move.l	drawing,a0
	bsr	drawstars
	bsr	transform
	move.l	drawing,a0
	bsr	initline
	bsr	drawedges
	bsr	waitblit
	bsr	waitframe	; show it, and swap
	move.l	drawing,d0
	bsr	show
	move.l	showing,d1
	move.l	d0,showing
	move.l	d1,drawing
	lea	angles,a0	; next frame: a little further round
	add.w	#SPINX,(a0)+
	add.w	#SPINY,(a0)+
	add.w	#SPINZ,(a0)+
	btst	#6,$bfe001
	bne.s	frame
	rts

; initstars: give each star a random x and y (-512..511) and a depth
initstars:
	lea	stars,a0
	move.w	#STARS-1,d7
	move.w	#4321,d6	; a seed for our random numbers
isloop:
	bsr	random
	and.w	#1023,d0
	sub.w	#512,d0
	move.w	d0,(a0)+	; x
	bsr	random
	and.w	#1023,d0
	sub.w	#512,d0
	move.w	d0,(a0)+	; y
	bsr	random
	and.w	#1023,d0
	add.w	#64,d0
	move.w	d0,(a0)+	; z: 64-1087
	dbf	d7,isloop
	rts

; random: the next number from a simple generator: d6 = d6 * 75 + 74
random:
	mulu.w	#75,d6
	add.w	#74,d6
	move.w	d6,d0
	rts

; drawstars: move every star closer, and plot it in the plane at a0
drawstars:
	lea	stars,a1
	move.w	#STARS-1,d7
dsloop:
	movem.w	(a1),d0-d2	; x, y, z
	sub.w	#8,d2		; closer...
	cmp.w	#64,d2
	bge.s	dsnear
	add.w	#1024,d2	; ...too close: back to the far end
dsnear:
	move.w	d2,4(a1)
	ext.l	d0		; perspective, as for the logo, but
	asl.l	#7,d0		; x * 128 / z: stars are far away
	divs.w	d2,d0
	add.w	#160,d0
	ext.l	d1
	asl.l	#7,d1
	divs.w	d2,d1
	add.w	#128,d1
	cmp.w	#320,d0		; off the screen? (unsigned: negative is huge)
	bhs.s	dsnext
	cmp.w	#256,d1
	bhs.s	dsnext
	mulu.w	#40,d1		; plot: byte = y * 40 + x / 8
	move.w	d0,d3
	lsr.w	#3,d3
	add.w	d3,d1
	not.w	d0		; bit = 7 - x mod 8
	bset	d0,(a0,d1.w)
dsnext:
	addq.l	#6,a1
	dbf	d7,dsloop
	rts

showing:	dc.l	screen1
drawing:	dc.l	screen2

; show: point the copper list at the screen d0. Changes d1.
show:
	move.l	d0,d1
	move.w	d1,bplptr+6
	swap	d1
	move.w	d1,bplptr+2
	rts

; clearscreen: clear the plane at a0 with the blitter (it runs on while we turn)
clearscreen:
	bsr	waitblit
	move.w	#$0100,$dff040
	move.w	#$0000,$dff042
	move.l	a0,$dff054
	move.w	#0,$dff066
	move.w	#(256<<6)+20,$dff058
	rts

; transform: rotate every point of the object and put it on the screen at
; proj: x, y for each point. Changes d0-d7, a2, a3.
transform:
	lea	object,a2
	move.w	(a2)+,d7	; the number of points
	subq.w	#1,d7
	lea	proj,a3
trpoint:
	movem.w	(a2)+,d0-d2	; x, y, z
	bsr	rotate
	add.w	#DIST,d2	; perspective: the further away, the smaller
	muls.w	#ZOOM,d0
	divs.w	d2,d0		; x * ZOOM / (z + DIST)
	add.w	#160,d0
	muls.w	#ZOOM,d1
	divs.w	d2,d1		; y * ZOOM / (z + DIST)
	add.w	#128,d1
	move.w	d0,(a3)+
	move.w	d1,(a3)+
	dbf	d7,trpoint
	rts

; drawedges: draw every edge of the object between its projected points,
; in the plane at a0. Changes d0-d7, a1-a3.
drawedges:
	lea	edges,a2
	move.w	(a2)+,d7	; the number of edges
	subq.w	#1,d7
	lea	proj,a3
deedge:
	move.w	(a2)+,d4	; the first point's number...
	lsl.w	#2,d4		; ...times 4 bytes (x, y)
	movem.w	(a3,d4.w),d0-d1
	move.w	(a2)+,d4	; the second point
	lsl.w	#2,d4
	movem.w	(a3,d4.w),d2-d3
	bsr	line
	dbf	d7,deedge
	rts

; setangles: work out sin and cos of the three angles. Changes d0, a0, a1.
setangles:
	lea	sine,a0
	lea	angles,a1
	move.w	(a1)+,d0	; the angle round x...
	bsr	sincos
	move.w	d0,sinx		; (sincos: d0 = sin, d1 = cos)
	move.w	d1,cosx
	move.w	(a1)+,d0	; ...round y...
	bsr	sincos
	move.w	d0,siny
	move.w	d1,cosy
	move.w	(a1)+,d0	; ...and round z
	bsr	sincos
	move.w	d0,sinz
	move.w	d1,cosz
	rts

; sincos: d0 = sin(d0), d1 = cos(d0), from the table at a0. Changes d1.
sincos:
	move.w	d0,d1
	add.w	#64,d1		; cos is sin a quarter turn on
	and.w	#255,d1
	add.w	d1,d1
	move.w	(a0,d1.w),d1
	and.w	#255,d0
	add.w	d0,d0
	move.w	(a0,d0.w),d0
	rts

; rotate: turn the point (d0, d1, d2) = (x, y, z) round the x, y and z axes.
; Changes d3-d6.
rotate:
	moveq	#14,d6		; for "divide by 16384"
	move.w	d1,d3		; round x: y' = y cos - z sin
	muls.w	cosx,d3
	move.w	d2,d4
	muls.w	sinx,d4
	sub.l	d4,d3
	asr.l	d6,d3
	move.w	d1,d4		;          z' = y sin + z cos
	muls.w	sinx,d4
	move.w	d2,d5
	muls.w	cosx,d5
	add.l	d5,d4
	asr.l	d6,d4
	move.w	d3,d1
	move.w	d4,d2
	move.w	d0,d3		; round y: x' = x cos + z sin
	muls.w	cosy,d3
	move.w	d2,d4
	muls.w	siny,d4
	add.l	d4,d3
	asr.l	d6,d3
	move.w	d2,d4		;          z' = z cos - x sin
	muls.w	cosy,d4
	move.w	d0,d5
	muls.w	siny,d5
	sub.l	d5,d4
	asr.l	d6,d4
	move.w	d3,d0
	move.w	d4,d2
	move.w	d0,d3		; round z: x' = x cos - y sin
	muls.w	cosz,d3
	move.w	d1,d4
	muls.w	sinz,d4
	sub.l	d4,d3
	asr.l	d6,d3
	move.w	d0,d4		;          y' = x sin + y cos
	muls.w	sinz,d4
	move.w	d1,d5
	muls.w	cosz,d5
	add.l	d5,d4
	asr.l	d6,d4
	move.w	d3,d0
	move.w	d4,d1
	rts

angles:	dc.w	0,0,0		; round x, y and z: 0-255
sinx:	dc.w	0
cosx:	dc.w	0
siny:	dc.w	0
cosy:	dc.w	0
sinz:	dc.w	0
cosz:	dc.w	0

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

; the logo: each letter's strokes on a grid, at the front (z = -10) and the back (z = 10)
object:
	dc.w	54		; points
	; the front
	dc.w	-66,-16,-10,  -42,-16,-10,  -66,16,-10,  -42,16,-10,  -6,-16,-10,  -30,-16,-10
	dc.w	-30,16,-10,  -6,16,-10,  -30,0,-10,  -14,0,-10,  6,16,-10,  6,-16,-10
	dc.w	26,-16,-10,  30,-12,-10,  30,-4,-10,  26,0,-10,  6,0,-10,  14,0,-10
	dc.w	30,16,-10,  46,-16,-10,  62,-16,-10,  66,-12,-10,  66,12,-10,  62,16,-10
	dc.w	46,16,-10,  42,12,-10,  42,-12,-10
	; the back
	dc.w	-66,-16,10,  -42,-16,10,  -66,16,10,  -42,16,10,  -6,-16,10,  -30,-16,10
	dc.w	-30,16,10,  -6,16,10,  -30,0,10,  -14,0,10,  6,16,10,  6,-16,10
	dc.w	26,-16,10,  30,-12,10,  30,-4,10,  26,0,10,  6,0,10,  14,0,10
	dc.w	30,16,10,  46,-16,10,  62,-16,10,  66,-12,10,  66,12,10,  62,16,10
	dc.w	46,16,10,  42,12,10,  42,-12,10
edges:
	dc.w	71		; front strokes, back strokes, and front-to-back
	dc.w	0,1, 1,2, 2,3, 4,5, 5,6, 6,7, 8,9, 10,11
	dc.w	11,12, 12,13, 13,14, 14,15, 15,16, 17,18, 19,20, 20,21
	dc.w	21,22, 22,23, 23,24, 24,25, 25,26, 26,19, 27,28, 28,29
	dc.w	29,30, 31,32, 32,33, 33,34, 35,36, 37,38, 38,39, 39,40
	dc.w	40,41, 41,42, 42,43, 44,45, 46,47, 47,48, 48,49, 49,50
	dc.w	50,51, 51,52, 52,53, 53,46, 0,27, 1,28, 2,29, 3,30
	dc.w	4,31, 5,32, 6,33, 7,34, 8,35, 9,36, 10,37, 11,38
	dc.w	12,39, 13,40, 14,41, 15,42, 16,43, 17,44, 18,45, 19,46
	dc.w	20,47, 21,48, 22,49, 23,50, 24,51, 25,52, 26,53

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
screen1:
	ds.b	40*256
screen2:
	ds.b	40*256

	SECTION	tables,BSS
sine:	ds.w	256
proj:	ds.l	MAXPOINTS	; each point on the screen: x, y
stars:	ds.w	STARS*3		; each star: x, y, z
