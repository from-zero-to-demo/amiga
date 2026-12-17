; From Zero to Demo - Chapter 6, exercise 2 (one possible answer)
; Warp: the 3D starfield starts still and speeds up to full speed.

	INCLUDE	"ZERO:common/startup.s"

PLANE	= 40*256
NSTARS	= 150
MAXSPEED = 8		; top speed

; one star in the table: three words. x and y are -512 to 511, z is 1 to 256
STAR_X	= 0
STAR_Y	= 2
STAR_Z	= 4
STARSIZE = 6

main:
	lea	ytab,a0		; ytab: y*40 for every line
	moveq	#0,d0
	move.w	#256-1,d7
mkytab:
	move.w	d0,(a0)+
	add.w	#40,d0
	dbf	d7,mkytab

	lea	ptab,a0		; ptab: 16384/z for z = 0-255
	clr.w	(a0)+		; (z = 0 is never used)
	moveq	#1,d1
mkptab:
	move.l	#16384,d0
	divu.w	d1,d0		; the only divisions in the program
	move.w	d0,(a0)+
	addq.w	#1,d1
	cmp.w	#256,d1
	bne.s	mkptab

	lea	stars,a2	; every star starts somewhere random in the box
	move.w	#NSTARS-1,d7
mkstar:
	bsr	newstar
	bsr	random
	and.w	#255,d0
	addq.w	#1,d0
	move.w	d0,STAR_Z(a2)	; at a random depth, 1-256, to begin with
	add.w	#STARSIZE,a2
	dbf	d7,mkstar

	move.l	#screen1,d0
	bsr	show
	move.l	#copper,$dff080
	move.w	#0,$dff088
	move.w	#$8380,$dff096

frame:
	move.l	drawing,a0	; clear the screen we're drawing on
	move.w	#PLANE*2/4-1,d7
clear:
	clr.l	(a0)+
	dbf	d7,clear

	move.l	drawing,a0	; a0 = the screen, for plot
	lea	ytab,a3		; a3 = the y table, for plot
	lea	ptab,a4		; a4 = the perspective table
	lea	stars,a2
	move.w	#NSTARS-1,d7
star:
	move.w	STAR_Z(a2),d5
	sub.w	speed,d5	; closer, by the current speed
	bgt.s	notpast
	bsr	newstar		; it went past us: a new one, far away
	move.w	#256,d5
notpast:
	move.w	d5,STAR_Z(a2)
	cmp.w	#256,d5
	beq.s	nextstar	; z = 256 is past the end of ptab: skip a frame
	add.w	d5,d5
	move.w	(a4,d5.w),d6	; d6 = 16384/z, from the table
	move.w	STAR_X(a2),d0
	muls.w	d6,d0		; x * 16384/z...
	asr.l	#8,d0		; ...divided by 256 = x * 64/z
	add.w	#160,d0		; from the middle of the screen
	cmp.w	#320,d0
	bhs.s	offscreen	; unsigned: catches below 0 too
	move.w	STAR_Y(a2),d1
	muls.w	d6,d1
	asr.l	#8,d1
	add.w	#128,d1
	cmp.w	#256,d1
	bhs.s	offscreen
	moveq	#3,d4		; near: colour 3, white
	cmp.w	#86*2,d5
	blo.s	near
	moveq	#2,d4		; middle: colour 2
	cmp.w	#171*2,d5
	blo.s	near
	moveq	#1,d4		; far: colour 1
near:
	bsr	plot
	bra.s	nextstar
offscreen:
	bsr	newstar		; it flew off the edge: a new one, far away
	move.w	#256,STAR_Z(a2)
nextstar:
	add.w	#STARSIZE,a2
	dbf	d7,star

	addq.w	#1,frames	; one more frame
	move.w	frames,d0
	lsr.w	#4,d0		; frames/16: one step faster every 16 frames
	cmp.w	#MAXSPEED,d0
	bls.s	notmax
	moveq	#MAXSPEED,d0
notmax:
	move.w	d0,speed

	bsr	waitframe	; the frame is drawn: wait for the bottom
	move.l	drawing,d0
	bsr	show		; show it from the next frame on
	move.l	showing,d1	; and swap: draw on the other one next
	move.l	d0,showing
	move.l	d1,drawing

	btst	#6,$bfe001
	bne	frame		; no .s: the loop is too long for a short hop
	rts

; show: put the screen at d0 (two planes) into the copper list. Changes d1.
show:
	move.l	d0,d1
	move.w	d1,bplptr+6	; plane 1
	swap	d1
	move.w	d1,bplptr+2
	move.l	d0,d1
	add.l	#PLANE,d1	; plane 2 starts PLANE bytes later
	move.w	d1,bplptr+14
	swap	d1
	move.w	d1,bplptr+10
	rts

speed:		dc.w	0	; starts still
frames:		dc.w	0
showing:	dc.l	screen1	; the screen the copper shows
drawing:	dc.l	screen2	; the screen the CPU draws on

; random: d0 = a new random word. Changes d1.
random:
	move.w	seed,d0
	moveq	#16-1,d1
rstep:
	lsr.w	#1,d0
	bcc.s	rnext
	eor.w	#$b400,d0
rnext:
	dbf	d1,rstep
	move.w	d0,seed
	rts

seed:	dc.w	$ace1

; newstar: a random x and y for the star at a2. Changes d0 and d1.
newstar:
	bsr	random
	and.w	#1023,d0
	sub.w	#512,d0
	move.w	d0,STAR_X(a2)	; x: -512 to 511
	bsr	random
	and.w	#1023,d0
	sub.w	#512,d0
	move.w	d0,STAR_Y(a2)	; y: -512 to 511
	rts

; plot: set pixel x = d0, y = d1 to colour d4 (1-3), in the two planes at a0
; a3 = ytab. Changes d2, d3 and a1
plot:
	move.w	d1,d2
	add.w	d2,d2		; y*2: ytab has one word per line
	move.w	(a3,d2.w),d2	; d2 = y*40, from the table
	move.w	d0,d3
	lsr.w	#3,d3
	add.w	d3,d2		; d2 = y*40 + x/8
	lea	(a0,d2.w),a1	; a1 = the byte in plane 1
	move.w	d0,d3
	not.w	d3
	btst	#0,d4
	beq.s	noplane1
	bset	d3,(a1)		; colour bit 0: plane 1
noplane1:
	btst	#1,d4
	beq.s	noplane2
	bset	d3,PLANE(a1)	; colour bit 1: plane 2
noplane2:
	rts

ytab:	ds.w	256
ptab:	ds.w	256

stars:	ds.b	NSTARS*STARSIZE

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
	dc.w	$0182,$0555	; colour 1: far stars, dark grey
	dc.w	$0184,$0aaa	; colour 2: light grey
	dc.w	$0186,$0fff	; colour 3: near stars, white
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
