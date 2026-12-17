; From Zero to Demo - Chapter 18, p6-gem.s
; Part 6: the shaded gem (Chapter 15, exercise 1).
; Every label here starts with "p6", so nothing clashes with the other parts.
; Changed for the demo: the mouse test is now partdone.

	SECTION	p6code,CODE

p6PLANES	= 3
p6SPINX	= 1		; how fast it turns round each axis
p6SPINY	= 2
p6SPINZ	= 1
p6MAXPOINTS = 6
p6ZOOM	= 512		; perspective: x * ZOOM / (z + DIST)
p6DIST	= 300
p6SHADEDIV = 4153	; the cross product that's worth one shade

p6main:
	move.w	#$8240,$dff096	; blitter on
	lea	p6screen1,a0
	bsr	p6clearscreen
	lea	p6screen2,a0
	bsr	p6clearscreen
	bsr	p6makesine
	move.l	#p6screen1,d0
	bsr	p6show
	move.l	#p6copper,$dff080
	move.w	#0,$dff088
	move.w	#$83c0,$dff096	; DMACON: DMAEN + BPLEN + COPEN + BLTEN

p6frame:
	move.l	p6drawing,a0	; clear the screen we draw on
	bsr	p6clearscreen
	bsr	p6setangles	; meanwhile: turn the object
	bsr	p6transform
	bsr	p6initline
	bsr	p6drawfaces	; the edges of the faces facing us...
	bsr	p6fill		; ...filled
	bsr	p6waitblit
	jsr	waitframe	; show it, and swap
	move.l	p6drawing,d0
	bsr	p6show
	move.l	p6showing,d1
	move.l	p6drawing,p6showing
	move.l	d1,p6drawing
	lea	p6angles,a0	; next frame: a little further round
	add.w	#p6SPINX,(a0)+
	add.w	#p6SPINY,(a0)+
	add.w	#p6SPINZ,(a0)+
	jsr	partdone	; (demo) time for the next part, or a click?
	beq	p6frame
	rts

p6showing:	dc.l	p6screen1
p6drawing:	dc.l	p6screen2

; drawfaces: for every face that faces us, draw its edges into each plane
; its colour needs. Changes d0-d7, a0-a4.
p6drawfaces:
	lea	p6faces,a2
	move.w	(a2)+,d7	; the number of faces
	subq.w	#1,d7
p6dfface:
	move.w	(a2)+,p6facecol	; the face's colour
	move.w	(a2)+,d6	; how many corners it has
	lea	p6proj,a3		; is it facing us? Take its first three corners:
	move.w	(a2),d0
	lsl.w	#2,d0
	movem.w	(a3,d0.w),d0-d1	; (x0, y0)
	move.w	2(a2),d2
	lsl.w	#2,d2
	movem.w	(a3,d2.w),d2-d3	; (x1, y1)
	move.w	4(a2),d4
	lsl.w	#2,d4
	movem.w	(a3,d4.w),d4-d5	; (x2, y2)
	sub.w	d0,d2		; x1 - x0
	sub.w	d1,d3		; y1 - y0
	sub.w	d0,d4		; x2 - x0
	sub.w	d1,d5		; y2 - y0
	muls.w	d5,d2
	muls.w	d4,d3
	sub.l	d3,d2		; the cross product: positive if clockwise
	ble.s	p6dfnext		; anticlockwise: it faces away. Skip it
	divs.w	#p6SHADEDIV,d2	; shading: the bigger the cross product, the more
	addq.w	#1,d2		; it faces us, and the brighter its colour
	cmp.w	#7,d2
	ble.s	p6dfbright
	moveq	#7,d2
p6dfbright:
	move.w	d2,p6facecol
	moveq	#0,d0		; plane 0 first
p6dfplane:
	move.w	d0,p6planeno
	move.w	p6facecol,d1
	btst	d0,d1		; does the colour use this plane?
	beq.s	p6dfskip
	move.l	p6drawing,a0
	mulu.w	#40*256,d0
	add.l	d0,a0		; yes: draw the edges into it
	bsr	p6outline
p6dfskip:
	move.w	p6planeno,d0
	addq.w	#1,d0
	cmp.w	#p6PLANES,d0
	bne.s	p6dfplane
p6dfnext:
	add.w	d6,a2		; on to the next face
	add.w	d6,a2
	dbf	d7,p6dfface
	rts

p6facecol:	dc.w	0
p6planeno:	dc.w	0

; outline: draw the edges of the face at a2 (d6 corners) into the plane at a0,
; with fline. Changes d0-d5, a1, a3.
p6outline:
	movem.l	d6-d7/a2,-(sp)
	lea	p6proj,a3
	move.w	(a2),d7		; the first corner, to close the shape
	subq.w	#1,d6
p6olloop:
	move.w	(a2)+,d4	; this corner...
	move.w	(a2),d5		; ...to the next one
	tst.w	d6
	bne.s	p6oldraw
	move.w	d7,d5		; the last edge goes back to the first corner
p6oldraw:
	lsl.w	#2,d4
	lsl.w	#2,d5
	movem.w	(a3,d4.w),d0-d1
	movem.w	(a3,d5.w),d2-d3
	bsr	p6fline
	dbf	d6,p6olloop
	movem.l	(sp)+,d6-d7/a2
	rts

; fill: fill every plane of the drawing screen in one blit. The blitter works
; backwards (descending) from the last word, and turns the fill on and off
; at each pixel set in a line.
p6fill:
	move.l	p6drawing,a0
	add.l	#40*256*p6PLANES-2,a0	; the last word of the last plane
	bsr	p6waitblit
	move.w	#$09f0,$dff040	; BLTCON0: A to D
	move.w	#$0012,$dff042	; BLTCON1: exclusive fill + descending
	move.l	a0,$dff050	; BLTAPT
	move.l	a0,$dff054	; BLTDPT
	move.w	#0,$dff064	; BLTAMOD
	move.w	#0,$dff066	; BLTDMOD
	move.w	#((256*p6PLANES)<<6)+20,$dff058	; BLTSIZE: go!
	rts

; fline: draw an edge from (d0,d1) to (d2,d3) in the plane at a0, ready for
; the fill: one pixel per screen line, flipped (XOR), and the top pixel left
; out. Flat edges are left out altogether. Changes d0-d5, a1.
p6fline:
	cmp.w	d1,d3
	beq	p6flskip		; flat: the fill doesn't need it
	bgt.s	p6florder		; draw downwards: swap the ends if needed
	exg	d0,d2
	exg	d1,d3
p6florder:
	move.w	d1,d4
	mulu.w	#40,d4
	move.w	d0,d5
	lsr.w	#3,d5
	add.w	d5,d4		; the byte holding the first pixel
	bsr	p6waitblit	; (the last line may still be drawing)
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
	bpl.s	p6lnright
	neg.w	d2		; dx = |dx|
	moveq	#1,d5		; remember: going left
p6lnright:
	cmp.w	d3,d2		; which is longer, dx or dy?
	bge.s	p6lnxmajor
	exg	d2,d3		; y-major: d2 = dmax = dy, d3 = dmin = dx
	lsl.w	#3,d5		; SUL: "sometimes left" if going left
	bra.s	p6lnoct
p6lnxmajor:			; x-major: d2 = dmax = dx, d3 = dmin = dy
	lsl.w	#2,d5		; AUL: "always left" if going left
	or.w	#$10,d5		; SUD: the y step is the "sometimes" one
p6lnoct:
	add.w	d3,d3		; 2 * dmin
	add.w	d3,d3		; 4 * dmin
	add.w	d2,d2		; 2 * dmax
	move.w	d3,d4
	sub.w	d2,d4		; d4 = 4 * dmin - 2 * dmax
	bpl.s	p6lnsign
	or.w	#$40,d5		; SIGN: it's negative
p6lnsign:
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

p6flskip:
	rts

; initline: the blitter registers that stay the same for every line.
p6initline:
	bsr	p6waitblit
	move.w	#$8000,$dff074	; BLTADAT: one pixel, which the blitter moves along
	move.w	#$ffff,$dff072	; BLTBDAT: the pattern: a solid line
	move.w	#$ffff,$dff044	; BLTAFWM
	move.w	#$ffff,$dff046	; BLTALWM
	move.w	#40,$dff060	; BLTCMOD: the screen's width in bytes
	move.w	#40,$dff066	; BLTDMOD
	rts

; waitblit: wait until the blitter has finished. Changes no registers.
p6waitblit:
	tst.w	$dff002
p6wbloop:
	btst	#6,$dff002
	bne.s	p6wbloop
	rts

; show: point the copper list at the planes of the screen d0. Changes d0-d2, a0.
p6show:
	lea	p6bplptr+2,a0
	moveq	#p6PLANES-1,d2
p6shplane:
	move.l	d0,d1
	swap	d1
	move.w	d1,(a0)		; the high word...
	move.w	d0,4(a0)	; ...and the low word
	addq.l	#8,a0
	add.l	#40*256,d0	; the next plane
	dbf	d2,p6shplane
	rts

; clearscreen: clear all the planes at a0 with the blitter
p6clearscreen:
	bsr	p6waitblit
	move.w	#$0100,$dff040
	move.w	#$0000,$dff042
	move.l	a0,$dff054
	move.w	#0,$dff066
	move.w	#((256*p6PLANES)<<6)+20,$dff058
	rts

; transform: rotate every point of the object and put it on the screen at
; proj: x, y for each point. Changes d0-d7, a2, a3.
p6transform:
	lea	p6object,a2
	move.w	(a2)+,d7	; the number of points
	subq.w	#1,d7
	lea	p6proj,a3
p6trpoint:
	movem.w	(a2)+,d0-d2	; x, y, z
	bsr	p6rotate
	add.w	#p6DIST,d2	; perspective: the further away, the smaller
	muls.w	#p6ZOOM,d0
	divs.w	d2,d0		; x * ZOOM / (z + DIST)
	add.w	#160,d0
	muls.w	#p6ZOOM,d1
	divs.w	d2,d1		; y * ZOOM / (z + DIST)
	add.w	#128,d1
	move.w	d0,(a3)+
	move.w	d1,(a3)+
	dbf	d7,p6trpoint
	rts


; setangles: work out sin and cos of the three angles. Changes d0, a0, a1.
p6setangles:
	lea	p6sine,a0
	lea	p6angles,a1
	move.w	(a1)+,d0	; the angle round x...
	bsr	p6sincos
	move.w	d0,p6sinx		; (sincos: d0 = sin, d1 = cos)
	move.w	d1,p6cosx
	move.w	(a1)+,d0	; ...round y...
	bsr	p6sincos
	move.w	d0,p6siny
	move.w	d1,p6cosy
	move.w	(a1)+,d0	; ...and round z
	bsr	p6sincos
	move.w	d0,p6sinz
	move.w	d1,p6cosz
	rts

; sincos: d0 = sin(d0), d1 = cos(d0), from the table at a0. Changes d1.
p6sincos:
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
p6rotate:
	moveq	#14,d6		; for "divide by 16384"
	move.w	d1,d3		; round x: y' = y cos - z sin
	muls.w	p6cosx,d3
	move.w	d2,d4
	muls.w	p6sinx,d4
	sub.l	d4,d3
	asr.l	d6,d3
	move.w	d1,d4		;          z' = y sin + z cos
	muls.w	p6sinx,d4
	move.w	d2,d5
	muls.w	p6cosx,d5
	add.l	d5,d4
	asr.l	d6,d4
	move.w	d3,d1
	move.w	d4,d2
	move.w	d0,d3		; round y: x' = x cos + z sin
	muls.w	p6cosy,d3
	move.w	d2,d4
	muls.w	p6siny,d4
	add.l	d4,d3
	asr.l	d6,d3
	move.w	d2,d4		;          z' = z cos - x sin
	muls.w	p6cosy,d4
	move.w	d0,d5
	muls.w	p6siny,d5
	sub.l	d5,d4
	asr.l	d6,d4
	move.w	d3,d0
	move.w	d4,d2
	move.w	d0,d3		; round z: x' = x cos - y sin
	muls.w	p6cosz,d3
	move.w	d1,d4
	muls.w	p6sinz,d4
	sub.l	d4,d3
	asr.l	d6,d3
	move.w	d0,d4		;          y' = x sin + y cos
	muls.w	p6sinz,d4
	move.w	d1,d5
	muls.w	p6cosz,d5
	add.l	d5,d4
	asr.l	d6,d4
	move.w	d3,d0
	move.w	d4,d1
	rts

p6angles:	dc.w	0,0,0		; round x, y and z: 0-255
p6sinx:	dc.w	0
p6cosx:	dc.w	0
p6siny:	dc.w	0
p6cosy:	dc.w	0
p6sinz:	dc.w	0
p6cosz:	dc.w	0

; makesine: fill the sine table: 256 steps round the circle, 16384 = 1.0.
; A point (x, y) starts at (1, 0) and is turned a little at a time:
;   x = x - y * e,  then  y = y + x * e,  with e = 2 * pi / 256.
; Changes d0, d1, d2, d7, a0.
p6E	= 1608		; 2 * pi / 256 = 0.0245, times 65536
p6makesine:
	lea	p6sine,a0
	move.w	#16384,d0	; x = 1.0
	moveq	#0,d1		; y = 0
	move.w	#256-1,d7
p6msloop:
	move.w	d1,(a0)+	; y is the sine
	move.w	d1,d2
	muls.w	#p6E,d2		; y * e, as a 16.16 number...
	add.l	#$8000,d2	; ...rounded...
	swap	d2		; ...to a whole number
	sub.w	d2,d0		; x = x - y * e
	move.w	d0,d2
	muls.w	#p6E,d2
	add.l	#$8000,d2
	swap	d2
	add.w	d2,d1		; y = y + x * e
	dbf	d7,p6msloop
	rts

; the gem: an octahedron, 6 corners and 8 triangles. (The colour
; is worked out each frame)
p6object:
	dc.w	6		; corners: x, y, z
	dc.w	70,0,0,  -70,0,0,  0,70,0,  0,-70,0
	dc.w	0,0,70,  0,0,-70
p6faces:
	dc.w	8		; faces: colour, corners, the corners' numbers
	dc.w	0, 3, 4,2,0
	dc.w	0, 3, 0,2,5
	dc.w	0, 3, 0,3,4
	dc.w	0, 3, 5,3,0
	dc.w	0, 3, 1,2,4
	dc.w	0, 3, 5,2,1
	dc.w	0, 3, 4,3,1
	dc.w	0, 3, 1,3,5

	SECTION	copperlist,DATA_C
p6copper:
	dc.w	$008e,$2c81	; DIWSTRT
	dc.w	$0090,$2cc1	; DIWSTOP
	dc.w	$0092,$0038	; DDFSTRT
	dc.w	$0094,$00d0	; DDFSTOP
	dc.w	$0100,$3200	; BPLCON0: 3 bitplanes
	dc.w	$0102,$0000
	dc.w	$0104,$0000
	dc.w	$0108,$0000
	dc.w	$010a,$0000
	dc.w	$01fc,$0000
	dc.w	$0180,$013	; colour 0: navy
	dc.w	$0182,$310	; colour 1: shade 1
	dc.w	$0184,$520	; colour 2: shade 2
	dc.w	$0186,$830	; colour 3: shade 3
	dc.w	$0188,$a50	; colour 4: shade 4
	dc.w	$018a,$c70	; colour 5: shade 5
	dc.w	$018c,$e92	; colour 6: shade 6
	dc.w	$018e,$fc6	; colour 7: shade 7
p6bplptr:
	dc.w	$00e0,$0000	; BPL1PTH
	dc.w	$00e2,$0000	; BPL1PTL
	dc.w	$00e4,$0000	; BPL2PTH
	dc.w	$00e6,$0000	; BPL2PTL
	dc.w	$00e8,$0000	; BPL3PTH
	dc.w	$00ea,$0000	; BPL3PTL
	dc.w	$ffff,$fffe

	SECTION	chipdata,BSS_C
p6screen1:
	ds.b	40*256*p6PLANES
p6screen2:
	ds.b	40*256*p6PLANES

	SECTION	tables,BSS
p6sine:	ds.w	256
p6proj:	ds.l	p6MAXPOINTS	; each corner on the screen: x, y
