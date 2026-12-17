; From Zero to Demo - Chapter 18, p3-glenz.s
; Part 3: the glenz cube (Chapter 15, exercise 2).
; Every label here starts with "p3", so nothing clashes with the other parts.
; Changed for the demo: the mouse test is now partdone.

	SECTION	p3code,CODE

p3PLANES	= 3
p3SPINX	= 1		; how fast it turns round each axis
p3SPINY	= 2
p3SPINZ	= 1
p3MAXPOINTS = 26
p3ZOOM	= 512		; perspective: x * ZOOM / (z + DIST)
p3DIST	= 300

p3main:
	move.w	#$8240,$dff096	; blitter on
	lea	p3screen1,a0
	bsr	p3clearscreen
	lea	p3screen2,a0
	bsr	p3clearscreen
	bsr	p3makesine
	move.l	#p3screen1,d0
	bsr	p3show
	move.l	#p3copper,$dff080
	move.w	#0,$dff088
	move.w	#$83c0,$dff096	; DMACON: DMAEN + BPLEN + COPEN + BLTEN

p3frame:
	move.l	p3drawing,a0	; clear the screen we draw on
	bsr	p3clearscreen
	bsr	p3setangles	; meanwhile: turn the object
	bsr	p3transform
	bsr	p3initline
	bsr	p3drawfaces	; the edges of the faces facing us...
	bsr	p3fill		; ...filled
	bsr	p3waitblit
	jsr	waitframe	; show it, and swap
	move.l	p3drawing,d0
	bsr	p3show
	move.l	p3showing,d1
	move.l	p3drawing,p3showing
	move.l	d1,p3drawing
	lea	p3angles,a0	; next frame: a little further round
	add.w	#p3SPINX,(a0)+
	add.w	#p3SPINY,(a0)+
	add.w	#p3SPINZ,(a0)+
	jsr	partdone	; (demo) time for the next part, or a click?
	beq	p3frame
	rts

p3showing:	dc.l	p3screen1
p3drawing:	dc.l	p3screen2

; drawfaces: draw the edges of every face, front or back, into the planes
; its kind and direction need. Changes d0-d7, a0-a4.
p3drawfaces:
	lea	p3faces,a2
	move.w	(a2)+,d7	; the number of faces
	subq.w	#1,d7
p3dfface:
	move.w	(a2)+,p3facecol	; the face's colour
	move.w	(a2)+,d6	; how many corners it has
	lea	p3proj,a3		; is it facing us? Take its first three corners:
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
	move.w	p3facecol,d0	; the kind: 1 or 0
	tst.l	d2
	ble.s	p3dfback
	or.w	#4,d0		; facing us: plane 2, and plane 0 if kind 1
	bra.s	p3dfcol
p3dfback:
	add.w	d0,d0		; facing away: plane 1 if kind 1, else nothing
p3dfcol:
	move.w	d0,p3facecol
	moveq	#0,d0		; plane 0 first
p3dfplane:
	move.w	d0,p3planeno
	move.w	p3facecol,d1
	btst	d0,d1		; does the colour use this plane?
	beq.s	p3dfskip
	move.l	p3drawing,a0
	mulu.w	#40*256,d0
	add.l	d0,a0		; yes: draw the edges into it
	bsr	p3outline
p3dfskip:
	move.w	p3planeno,d0
	addq.w	#1,d0
	cmp.w	#p3PLANES,d0
	bne.s	p3dfplane
p3dfnext:
	add.w	d6,a2		; on to the next face
	add.w	d6,a2
	dbf	d7,p3dfface
	rts

p3facecol:	dc.w	0
p3planeno:	dc.w	0

; outline: draw the edges of the face at a2 (d6 corners) into the plane at a0,
; with fline. Changes d0-d5, a1, a3.
p3outline:
	movem.l	d6-d7/a2,-(sp)
	lea	p3proj,a3
	move.w	(a2),d7		; the first corner, to close the shape
	subq.w	#1,d6
p3olloop:
	move.w	(a2)+,d4	; this corner...
	move.w	(a2),d5		; ...to the next one
	tst.w	d6
	bne.s	p3oldraw
	move.w	d7,d5		; the last edge goes back to the first corner
p3oldraw:
	lsl.w	#2,d4
	lsl.w	#2,d5
	movem.w	(a3,d4.w),d0-d1
	movem.w	(a3,d5.w),d2-d3
	bsr	p3fline
	dbf	d6,p3olloop
	movem.l	(sp)+,d6-d7/a2
	rts

; fill: fill every plane of the drawing screen in one blit. The blitter works
; backwards (descending) from the last word, and turns the fill on and off
; at each pixel set in a line.
p3fill:
	move.l	p3drawing,a0
	add.l	#40*256*p3PLANES-2,a0	; the last word of the last plane
	bsr	p3waitblit
	move.w	#$09f0,$dff040	; BLTCON0: A to D
	move.w	#$0012,$dff042	; BLTCON1: exclusive fill + descending
	move.l	a0,$dff050	; BLTAPT
	move.l	a0,$dff054	; BLTDPT
	move.w	#0,$dff064	; BLTAMOD
	move.w	#0,$dff066	; BLTDMOD
	move.w	#((256*p3PLANES)<<6)+20,$dff058	; BLTSIZE: go!
	rts

; fline: draw an edge from (d0,d1) to (d2,d3) in the plane at a0, ready for
; the fill: one pixel per screen line, flipped (XOR), and the top pixel left
; out. Flat edges are left out altogether. Changes d0-d5, a1.
p3fline:
	cmp.w	d1,d3
	beq	p3flskip		; flat: the fill doesn't need it
	bgt.s	p3florder		; draw downwards: swap the ends if needed
	exg	d0,d2
	exg	d1,d3
p3florder:
	move.w	d1,d4
	mulu.w	#40,d4
	move.w	d0,d5
	lsr.w	#3,d5
	add.w	d5,d4		; the byte holding the first pixel
	bsr	p3waitblit	; (the last line may still be drawing)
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
	bpl.s	p3lnright
	neg.w	d2		; dx = |dx|
	moveq	#1,d5		; remember: going left
p3lnright:
	cmp.w	d3,d2		; which is longer, dx or dy?
	bge.s	p3lnxmajor
	exg	d2,d3		; y-major: d2 = dmax = dy, d3 = dmin = dx
	lsl.w	#3,d5		; SUL: "sometimes left" if going left
	bra.s	p3lnoct
p3lnxmajor:			; x-major: d2 = dmax = dx, d3 = dmin = dy
	lsl.w	#2,d5		; AUL: "always left" if going left
	or.w	#$10,d5		; SUD: the y step is the "sometimes" one
p3lnoct:
	add.w	d3,d3		; 2 * dmin
	add.w	d3,d3		; 4 * dmin
	add.w	d2,d2		; 2 * dmax
	move.w	d3,d4
	sub.w	d2,d4		; d4 = 4 * dmin - 2 * dmax
	bpl.s	p3lnsign
	or.w	#$40,d5		; SIGN: it's negative
p3lnsign:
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

p3flskip:
	rts

; initline: the blitter registers that stay the same for every line.
p3initline:
	bsr	p3waitblit
	move.w	#$8000,$dff074	; BLTADAT: one pixel, which the blitter moves along
	move.w	#$ffff,$dff072	; BLTBDAT: the pattern: a solid line
	move.w	#$ffff,$dff044	; BLTAFWM
	move.w	#$ffff,$dff046	; BLTALWM
	move.w	#40,$dff060	; BLTCMOD: the screen's width in bytes
	move.w	#40,$dff066	; BLTDMOD
	rts

; waitblit: wait until the blitter has finished. Changes no registers.
p3waitblit:
	tst.w	$dff002
p3wbloop:
	btst	#6,$dff002
	bne.s	p3wbloop
	rts

; show: point the copper list at the planes of the screen d0. Changes d0-d2, a0.
p3show:
	lea	p3bplptr+2,a0
	moveq	#p3PLANES-1,d2
p3shplane:
	move.l	d0,d1
	swap	d1
	move.w	d1,(a0)		; the high word...
	move.w	d0,4(a0)	; ...and the low word
	addq.l	#8,a0
	add.l	#40*256,d0	; the next plane
	dbf	d2,p3shplane
	rts

; clearscreen: clear all the planes at a0 with the blitter
p3clearscreen:
	bsr	p3waitblit
	move.w	#$0100,$dff040
	move.w	#$0000,$dff042
	move.l	a0,$dff054
	move.w	#0,$dff066
	move.w	#((256*p3PLANES)<<6)+20,$dff058
	rts

; transform: rotate every point of the object and put it on the screen at
; proj: x, y for each point. Changes d0-d7, a2, a3.
p3transform:
	lea	p3object,a2
	move.w	(a2)+,d7	; the number of points
	subq.w	#1,d7
	lea	p3proj,a3
p3trpoint:
	movem.w	(a2)+,d0-d2	; x, y, z
	bsr	p3rotate
	add.w	#p3DIST,d2	; perspective: the further away, the smaller
	muls.w	#p3ZOOM,d0
	divs.w	d2,d0		; x * ZOOM / (z + DIST)
	add.w	#160,d0
	muls.w	#p3ZOOM,d1
	divs.w	d2,d1		; y * ZOOM / (z + DIST)
	add.w	#128,d1
	move.w	d0,(a3)+
	move.w	d1,(a3)+
	dbf	d7,p3trpoint
	rts


; setangles: work out sin and cos of the three angles. Changes d0, a0, a1.
p3setangles:
	lea	p3sine,a0
	lea	p3angles,a1
	move.w	(a1)+,d0	; the angle round x...
	bsr	p3sincos
	move.w	d0,p3sinx		; (sincos: d0 = sin, d1 = cos)
	move.w	d1,p3cosx
	move.w	(a1)+,d0	; ...round y...
	bsr	p3sincos
	move.w	d0,p3siny
	move.w	d1,p3cosy
	move.w	(a1)+,d0	; ...and round z
	bsr	p3sincos
	move.w	d0,p3sinz
	move.w	d1,p3cosz
	rts

; sincos: d0 = sin(d0), d1 = cos(d0), from the table at a0. Changes d1.
p3sincos:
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
p3rotate:
	moveq	#14,d6		; for "divide by 16384"
	move.w	d1,d3		; round x: y' = y cos - z sin
	muls.w	p3cosx,d3
	move.w	d2,d4
	muls.w	p3sinx,d4
	sub.l	d4,d3
	asr.l	d6,d3
	move.w	d1,d4		;          z' = y sin + z cos
	muls.w	p3sinx,d4
	move.w	d2,d5
	muls.w	p3cosx,d5
	add.l	d5,d4
	asr.l	d6,d4
	move.w	d3,d1
	move.w	d4,d2
	move.w	d0,d3		; round y: x' = x cos + z sin
	muls.w	p3cosy,d3
	move.w	d2,d4
	muls.w	p3siny,d4
	add.l	d4,d3
	asr.l	d6,d3
	move.w	d2,d4		;          z' = z cos - x sin
	muls.w	p3cosy,d4
	move.w	d0,d5
	muls.w	p3siny,d5
	sub.l	d5,d4
	asr.l	d6,d4
	move.w	d3,d0
	move.w	d4,d2
	move.w	d0,d3		; round z: x' = x cos - y sin
	muls.w	p3cosz,d3
	move.w	d1,d4
	muls.w	p3sinz,d4
	sub.l	d4,d3
	asr.l	d6,d3
	move.w	d0,d4		;          y' = x sin + y cos
	muls.w	p3sinz,d4
	move.w	d1,d5
	muls.w	p3cosz,d5
	add.l	d5,d4
	asr.l	d6,d4
	move.w	d3,d0
	move.w	d4,d1
	rts

p3angles:	dc.w	0,0,0		; round x, y and z: 0-255
p3sinx:	dc.w	0
p3cosx:	dc.w	0
p3siny:	dc.w	0
p3cosy:	dc.w	0
p3sinz:	dc.w	0
p3cosz:	dc.w	0

; makesine: fill the sine table: 256 steps round the circle, 16384 = 1.0.
; A point (x, y) starts at (1, 0) and is turned a little at a time:
;   x = x - y * e,  then  y = y + x * e,  with e = 2 * pi / 256.
; Changes d0, d1, d2, d7, a0.
p3E	= 1608		; 2 * pi / 256 = 0.0245, times 65536
p3makesine:
	lea	p3sine,a0
	move.w	#16384,d0	; x = 1.0
	moveq	#0,d1		; y = 0
	move.w	#256-1,d7
p3msloop:
	move.w	d1,(a0)+	; y is the sine
	move.w	d1,d2
	muls.w	#p3E,d2		; y * e, as a 16.16 number...
	add.l	#$8000,d2	; ...rounded...
	swap	d2		; ...to a whole number
	sub.w	d2,d0		; x = x - y * e
	move.w	d0,d2
	muls.w	#p3E,d2
	add.l	#$8000,d2
	swap	d2
	add.w	d2,d1		; y = y + x * e
	dbf	d7,p3msloop
	rts

; the glenz cube: each side cut into 2 x 2 squares. The 'colour' is the
; square's kind: 1 or 0, like a chessboard
p3object:
	dc.w	26		; corners: x, y, z
	dc.w	-40,-40,-40,  -40,0,-40,  -40,0,0,  -40,-40,0
	dc.w	-40,0,40,  -40,-40,40,  -40,40,-40,  -40,40,0
	dc.w	-40,40,40,  40,-40,-40,  40,0,-40,  40,0,0
	dc.w	40,-40,0,  40,0,40,  40,-40,40,  40,40,-40
	dc.w	40,40,0,  40,40,40,  0,-40,0,  0,-40,-40
	dc.w	0,-40,40,  0,40,0,  0,40,-40,  0,40,40
	dc.w	0,0,-40,  0,0,40
p3faces:
	dc.w	24		; faces: colour, corners, the corners' numbers
	dc.w	0, 4, 0,1,2,3
	dc.w	1, 4, 3,2,4,5
	dc.w	1, 4, 1,6,7,2
	dc.w	0, 4, 2,7,8,4
	dc.w	1, 4, 12,11,10,9
	dc.w	0, 4, 14,13,11,12
	dc.w	0, 4, 11,16,15,10
	dc.w	1, 4, 13,17,16,11
	dc.w	1, 4, 0,3,18,19
	dc.w	0, 4, 19,18,12,9
	dc.w	0, 4, 3,5,20,18
	dc.w	1, 4, 18,20,14,12
	dc.w	0, 4, 22,21,7,6
	dc.w	1, 4, 15,16,21,22
	dc.w	1, 4, 21,23,8,7
	dc.w	0, 4, 16,17,23,21
	dc.w	0, 4, 0,19,24,1
	dc.w	1, 4, 1,24,22,6
	dc.w	1, 4, 19,9,10,24
	dc.w	0, 4, 24,10,15,22
	dc.w	1, 4, 4,25,20,5
	dc.w	0, 4, 8,23,25,4
	dc.w	0, 4, 25,13,14,20
	dc.w	1, 4, 23,17,13,25

	SECTION	copperlist,DATA_C
p3copper:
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
	dc.w	$0182,$013	; colour 1: (never seen)
	dc.w	$0184,$013	; colour 2: (never seen)
	dc.w	$0186,$013	; colour 3: (never seen)
	dc.w	$0188,$14a	; colour 4: front kind 0 over back kind 0
	dc.w	$018a,$7bf	; colour 5: front kind 1 over back kind 0
	dc.w	$018c,$36c	; colour 6: front kind 0 over back kind 1
	dc.w	$018e,$cef	; colour 7: front kind 1 over back kind 1
p3bplptr:
	dc.w	$00e0,$0000	; BPL1PTH
	dc.w	$00e2,$0000	; BPL1PTL
	dc.w	$00e4,$0000	; BPL2PTH
	dc.w	$00e6,$0000	; BPL2PTL
	dc.w	$00e8,$0000	; BPL3PTH
	dc.w	$00ea,$0000	; BPL3PTL
	dc.w	$ffff,$fffe

	SECTION	chipdata,BSS_C
p3screen1:
	ds.b	40*256*p3PLANES
p3screen2:
	ds.b	40*256*p3PLANES

	SECTION	tables,BSS
p3sine:	ds.w	256
p3proj:	ds.l	p3MAXPOINTS	; each corner on the screen: x, y
