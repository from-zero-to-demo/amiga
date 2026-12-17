; From Zero to Demo - Chapter 6, exercise 1 (one possible answer)
; The starfield behind the ZERO logo: the stars swap screens, the logo stays put.

	INCLUDE	"ZERO:common/startup.s"

PLANE	= 40*256
NSTARS	= 100
LOGOTOP	= 88		; as in Chapter 5
LOGOROWS = 10

; one star in the table: three words
STAR_X	= 0
STAR_Y	= 2
STAR_SPEED = 4
STARSIZE = 6

main:
	lea	ytab,a0		; ytab: y*40 for every line, worked out once
	moveq	#0,d0
	move.w	#256-1,d7
mkytab:
	move.w	d0,(a0)+
	add.w	#40,d0
	dbf	d7,mkytab

	lea	stars,a2	; give every star a random place and speed
	move.w	#NSTARS-1,d7
mkstar:
	bsr	random
	mulu.w	#320,d0
	swap	d0
	move.w	d0,STAR_X(a2)	; x: 0-319
	bsr	random
	and.w	#255,d0
	move.w	d0,STAR_Y(a2)	; y: 0-255
	bsr	random
	mulu.w	#3,d0
	swap	d0
	addq.w	#1,d0
	move.w	d0,STAR_SPEED(a2)	; speed: 1-3
	add.w	#STARSIZE,a2	; the next star
	dbf	d7,mkstar

	lea	logo,a0		; draw the logo into its own plane, once
	lea	logoplane+LOGOTOP*40,a1
	moveq	#LOGOROWS-1,d7
lrow:
	moveq	#40-1,d6
lchar:
	cmp.b	#'.',(a0)+	; anything but '.' is part of the logo
	beq.s	lnext
	move.l	a1,a2
	moveq	#8-1,d5
lblock:
	move.b	#$ff,(a2)
	add.w	#40,a2
	dbf	d5,lblock
lnext:
	addq.l	#1,a1
	dbf	d6,lchar
	add.w	#7*40,a1
	dbf	d7,lrow

	move.l	#logoplane,d0	; plane 3 always shows the logo
	move.w	d0,bplptr+22
	swap	d0
	move.w	d0,bplptr+18

	move.l	#screen1,d0	; show screen 1 to start with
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
	lea	stars,a2
	move.w	#NSTARS-1,d7
star:
	move.w	STAR_X(a2),d0
	sub.w	STAR_SPEED(a2),d0	; move left by its speed
	bpl.s	onscreen
	add.w	#320,d0		; off the left edge: back in on the right
onscreen:
	move.w	d0,STAR_X(a2)
	move.w	STAR_Y(a2),d1
	move.w	STAR_SPEED(a2),d4	; the speed is the colour, too
	bsr	plot
	add.w	#STARSIZE,a2
	dbf	d7,star

	bsr	waitframe	; the frame is drawn: wait for the bottom
	move.l	drawing,d0
	bsr	show		; show it from the next frame on
	move.l	showing,d1	; and swap: draw on the other one next
	move.l	d0,showing
	move.l	d1,drawing

	btst	#6,$bfe001
	bne.s	frame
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

stars:	ds.b	NSTARS*STARSIZE

	SECTION	copperlist,DATA_C
copper:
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
	dc.w	$0180,$0000	; colour 0: black
	dc.w	$0182,$0555	; colour 1: slow stars, dark grey
	dc.w	$0184,$0aaa	; colour 2: light grey
	dc.w	$0186,$0fff	; colour 3: fast stars, white
	dc.w	$0188,$0fa0	; colours 4-7: plane 3 is on, so it's the logo,
	dc.w	$018a,$0fa0	; whatever star is behind it
	dc.w	$018c,$0fa0
	dc.w	$018e,$0fa0
bplptr:
	dc.w	$00e0,$0000	; BPL1PTH
	dc.w	$00e2,$0000	; BPL1PTL
	dc.w	$00e4,$0000	; BPL2PTH
	dc.w	$00e6,$0000	; BPL2PTL
	dc.w	$00e8,$0000	; BPL3PTH: the logo
	dc.w	$00ea,$0000	; BPL3PTL
	dc.w	$ffff,$fffe

	SECTION	screens,BSS_C
screen1:
	ds.b	PLANE*2
screen2:
	ds.b	PLANE*2
logoplane:
	ds.b	PLANE
