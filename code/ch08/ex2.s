; From Zero to Demo - Chapter 8, exercise 2 (one possible answer)
; The bouncing letters over Chapter 7's 3D starfield. The stars live in
; plane 3, so the letters' hole in plane 3 puts them behind the letters.

	INCLUDE	"ZERO:common/startup.s"

PLANE	= 40*256
SCREEN	= PLANE*3	; three bitplanes
LOGOROWS = 10
BOBH	= 80		; a letter is 80 lines tall...
BOBBYTES = 8		; ...and 8 bytes (64 pixels, 4 words) wide
BOBPLANE = BOBBYTES*BOBH	; one plane of one letter: 640 bytes
LETTER	= BOBPLANE*3	; plane 1, plane 2, mask

; one letter: x, y, its speed in x and y
B_X	= 0
B_Y	= 2
B_DX	= 4
B_DY	= 6
BSIZE	= 8
MAXX	= 320-64
MAXY	= 256-BOBH
NSTARS	= 150
SPEED	= 2		; how far the stars come towards us each frame

; one star in the table: three words. x and y are -512 to 511, z is 1 to 256
STAR_X	= 0
STAR_Y	= 2
STAR_Z	= 4
STARSIZE = 6

main:
	move.w	#$8240,$dff096	; blitter DMA on, for the set-up
	lea	bobdata,a0
	move.w	#4*LETTER/40,d0
	bsr	clearmem
	bsr	waitblit
	bsr	makebobs
	lea	screen1,a0	; both screens start empty
	move.w	#768,d0
	bsr	clearmem
	lea	screen2,a0
	move.w	#768,d0
	bsr	clearmem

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
	move.w	#$83c0,$dff096	; DMACON: DMAEN + BPLEN + COPEN + BLTEN

frame:
	move.l	drawing,a0	; the blitter clears the screen...
	move.w	#768,d0
	bsr	clearmem
	lea	ptab,a4		; ...while the CPU moves the stars
	lea	stars,a2
	lea	points,a5	; and keeps the ones to draw in a list
	move.w	#NSTARS-1,d7
star:
	move.w	STAR_Z(a2),d5
	subq.w	#SPEED,d5	; closer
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
	muls.w	d6,d0
	asr.l	#8,d0
	add.w	#160,d0
	cmp.w	#320,d0
	bhs.s	offscreen
	move.w	STAR_Y(a2),d1
	muls.w	d6,d1
	asr.l	#8,d1
	add.w	#128,d1
	cmp.w	#256,d1
	bhs.s	offscreen
	moveq	#3,d4
	cmp.w	#86*2,d5
	blo.s	near
	moveq	#2,d4
	cmp.w	#171*2,d5
	blo.s	near
	moveq	#1,d4
near:
	move.w	d0,(a5)+	; into the list: x, y, colour
	move.w	d1,(a5)+
	move.w	d4,(a5)+
	bra.s	nextstar
offscreen:
	bsr	newstar
	move.w	#256,STAR_Z(a2)
nextstar:
	add.w	#STARSIZE,a2
	dbf	d7,star
	move.w	#-1,(a5)	; end of the list

	bsr	waitblit	; the screen is clear: draw the stars...
	move.l	drawing,a0
	add.l	#PLANE*2,a0	; ...in plane 3
	lea	ytab,a3
	lea	points,a5
draw:
	move.w	(a5)+,d0
	bmi.s	drawn
	move.w	(a5)+,d1
	addq.l	#2,a5		; (the colour isn't used here)
	bsr	plot
	bra.s	draw
drawn:
	lea	letters,a2	; move the letters
	moveq	#4-1,d7
movel:
	move.w	B_X(a2),d0
	add.w	B_DX(a2),d0
	bmi.s	bouncex		; off the left edge...
	cmp.w	#MAXX,d0
	ble.s	okx		; ...or the right edge?
bouncex:
	neg.w	B_DX(a2)	; turn round
	move.w	B_X(a2),d0
okx:
	move.w	d0,B_X(a2)
	move.w	B_Y(a2),d1
	add.w	B_DY(a2),d1
	bmi.s	bouncey
	cmp.w	#MAXY,d1
	ble.s	oky
bouncey:
	neg.w	B_DY(a2)
	move.w	B_Y(a2),d1
oky:
	move.w	d1,B_Y(a2)
	add.w	#BSIZE,a2
	dbf	d7,movel

	move.l	drawing,a0	; draw the letters on top
	lea	letters,a5
	moveq	#0,d6
drawl:
	move.w	B_X(a5),d0
	move.w	B_Y(a5),d1
	move.w	d6,d2
	bsr	drawbob
	add.w	#BSIZE,a5
	addq.w	#1,d6
	cmp.w	#4,d6
	bne.s	drawl

	bsr	waitframe
	move.l	drawing,d0
	bsr	show
	move.l	showing,d1
	move.l	d0,showing
	move.l	d1,drawing
	btst	#6,$bfe001
	bne	frame
	rts

letters:		; x, y, dx, dy
	dc.w	10,10,2,1
	dc.w	100,50,-1,2
	dc.w	180,120,3,-1
	dc.w	240,170,-2,-3

showing:	dc.l	screen1
drawing:	dc.l	screen2

; plot: set pixel x = d0, y = d1 in the plane at a0; a3 = ytab. Changes d2, d3, a1
plot:
	move.w	d1,d2
	add.w	d2,d2
	move.w	(a3,d2.w),d2
	move.w	d0,d3
	lsr.w	#3,d3
	add.w	d3,d2
	lea	(a0,d2.w),a1
	move.w	d0,d3
	not.w	d3
	bset	d3,(a1)
	rts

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

; drawbob: draw letter d2 (0-3) at x = d0, y = d1 on the screen at a0,
; cookie-cut: D = A ? B : C, with A = the mask, B = the letter, C = the screen.
; Changes d0-d5, a1-a3.
drawbob:
	move.w	d1,d3
	mulu.w	#40,d3		; y * 40
	move.w	d0,d4
	lsr.w	#4,d4		; x / 16: which word...
	add.w	d4,d4		; ...as a byte offset
	add.w	d4,d3
	lea	(a0,d3.l),a1	; a1 = where the bob goes, in plane 1
	and.w	#15,d0		; the shift: x and 15...
	ror.w	#4,d0		; ...in the top 4 bits
	move.w	d0,d4
	or.w	#$0fca,d4	; BLTCON0: shift, A B C D on, minterm $ca
	mulu.w	#LETTER,d2
	lea	bobdata,a2
	add.l	d2,a2		; a2 = the letter's plane 1
	lea	BOBPLANE*2(a2),a3	; a3 = its mask
	moveq	#2-1,d5		; planes 1 and 2
dbplane:
	bsr	waitblit
	move.w	d4,$dff040	; BLTCON0
	move.w	d0,$dff042	; BLTCON1: B shifts by the same amount
	move.w	#$ffff,$dff044	; BLTAFWM
	move.w	#$0000,$dff046	; BLTALWM: A's extra last word is all zeros
	move.l	a3,$dff050	; A: the mask
	move.l	a2,$dff04c	; B: the letter
	move.l	a1,$dff048	; C: the screen...
	move.l	a1,$dff054	; D: ...written back to the same place
	move.w	#-2,$dff064	; BLTAMOD: 5 words read from a 4-word line
	move.w	#-2,$dff062	; BLTBMOD
	move.w	#40-10,$dff060	; BLTCMOD: the screen around the 5 words
	move.w	#40-10,$dff066	; BLTDMOD
	move.w	#(BOBH<<6)+5,$dff058	; BLTSIZE: 80 lines of 5 words
	add.w	#BOBPLANE,a2	; the letter's next plane
	add.l	#PLANE,a1	; the screen's next plane
	dbf	d5,dbplane
	bsr	waitblit	; plane 3: the letter has nothing there,
	and.w	#$fbff,d4	; so switch B off...
	move.w	d4,$dff040
	move.w	#$0000,$dff072	; ...and make it 0: D = A ? 0 : C cuts a hole
	move.l	a3,$dff050
	move.l	a1,$dff048
	move.l	a1,$dff054
	move.w	#(BOBH<<6)+5,$dff058
	rts

; makebobs: cut the four letters out of the logo art into bobdata.
; For each letter: plane 1, plane 2, then the mask (every pixel that isn't '.').
makebobs:
	lea	bobdata,a2	; a2 = this letter's plane 1
	lea	letterx,a3
	moveq	#4-1,d7
mbletter:
	lea	logo,a0
	add.w	(a3)+,a0	; a0 = the letter's top-left character
	move.l	a2,a1
	moveq	#LOGOROWS-1,d6
mbrow:
	moveq	#8-1,d5		; 8 characters across
mbchar:
	move.b	(a0)+,d0
	sub.b	#'0',d0
	ble.s	mbnext		; '.': nothing
	move.l	a1,a4
	moveq	#8-1,d4		; 8 lines down
mbblock:
	btst	#0,d0
	beq.s	mbno1
	move.b	#$ff,(a4)	; plane 1
mbno1:
	btst	#1,d0
	beq.s	mbno2
	move.b	#$ff,BOBPLANE(a4)	; plane 2
mbno2:
	move.b	#$ff,BOBPLANE*2(a4)	; the mask
	add.w	#BOBBYTES,a4
	dbf	d4,mbblock
mbnext:
	addq.l	#1,a1
	dbf	d5,mbchar
	add.w	#40-8,a0	; the next row of art
	add.w	#7*BOBBYTES,a1	; the next row of blocks
	dbf	d6,mbrow
	add.w	#LETTER,a2	; the next letter
	dbf	d7,mbletter
	rts

letterx:	dc.w	2,11,20,29	; where Z, E, R and O start in the art

; clearmem: clear d0 lines of 40 bytes at a0 with the blitter
clearmem:
	bsr	waitblit
	move.w	#$0100,$dff040	; D only, D = 0
	move.w	#$0000,$dff042
	move.l	a0,$dff054
	move.w	#0,$dff066
	lsl.w	#6,d0
	add.w	#20,d0
	move.w	d0,$dff058
	rts

; show: put the screen at d0 (three planes) into the copper list. Changes d1.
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
	move.l	d0,d1
	add.l	#PLANE*2,d1
	move.w	d1,bplptr+22
	swap	d1
	move.w	d1,bplptr+18
	rts

; waitblit: wait until the blitter has finished. Changes no registers.
waitblit:
	tst.w	$dff002
wbloop:
	btst	#6,$dff002
	bne.s	wbloop
	rts

; the logo art from Chapter 5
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

ytab:	ds.w	256
ptab:	ds.w	256
points:	ds.w	NSTARS*3+1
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
	dc.w	$0182,$0fa0	; colours 1-3: the letters
	dc.w	$0184,$0520
	dc.w	$0186,$0ff8
	dc.w	$0188,$0fff	; colour 4: the stars
	dc.w	$018a,$0fff
	dc.w	$018c,$0fa0	; colours 6-7: a letter with plane 3 still set
	dc.w	$018e,$0f0f	;   (only if something's wrong)
bplptr:
	dc.w	$00e0,$0000	; BPL1PTH
	dc.w	$00e2,$0000	; BPL1PTL
	dc.w	$00e4,$0000	; BPL2PTH
	dc.w	$00e6,$0000	; BPL2PTL
	dc.w	$00e8,$0000	; BPL3PTH
	dc.w	$00ea,$0000	; BPL3PTL
	dc.w	$ffff,$fffe

	SECTION	buffers,BSS_C
screen1:
	ds.b	SCREEN
screen2:
	ds.b	SCREEN
bobdata:
	ds.b	LETTER*4
