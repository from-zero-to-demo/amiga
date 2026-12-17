; From Zero to Demo - Chapter 8, exercise 1 (one possible answer)
; The four letters fly in from the corners and land in place: ZERO.

	INCLUDE	"ZERO:common/startup.s"

PLANE	= 40*256
SCREEN	= PLANE*3	; three bitplanes
LOGOROWS = 10
BOBH	= 80		; a letter is 80 lines tall...
BOBBYTES = 8		; ...and 8 bytes (64 pixels, 4 words) wide
BOBPLANE = BOBBYTES*BOBH	; one plane of one letter: 640 bytes
LETTER	= BOBPLANE*3	; plane 1, plane 2, mask

; one letter: where it is now, where it starts, where it lands
B_X	= 0
B_Y	= 2
L_SX	= 4
L_SY	= 6
L_EX	= 8
L_EY	= 10
BSIZE	= 12

main:
	move.w	#$8240,$dff096	; blitter DMA on, for the set-up
	lea	bobdata,a0
	move.w	#4*LETTER/40,d0	; four letters, counted in 40-byte lines
	bsr	clearmem
	lea	backdrop,a0
	move.w	#768,d0		; three planes
	bsr	clearmem
	bsr	waitblit
	bsr	makebobs
	bsr	makeback
	lea	screen1,a0
	bsr	copyscreen
	lea	screen2,a0
	bsr	copyscreen
	move.l	#screen1,d0
	bsr	show
	move.l	#copper,$dff080
	move.w	#0,$dff088
	move.w	#$83c0,$dff096	; DMACON: DMAEN + BPLEN + COPEN + BLTEN

frame:
	move.l	drawing,a0	; 1. put the background back where the letters
	move.l	drawold,a4	;    were the last time we drew on this screen
	moveq	#4-1,d7
undraw:
	move.w	(a4)+,d0
	move.w	(a4)+,d1
	bsr	restore
	dbf	d7,undraw

	lea	letters,a2	; 2. move the letters: start + (end - start) * t / 64
	moveq	#4-1,d7
movel:
	move.w	L_EX(a2),d0
	sub.w	L_SX(a2),d0	; d0 = the whole distance in x
	muls.w	time,d0		; times t...
	asr.l	#6,d0		; ...divided by 64
	add.w	L_SX(a2),d0
	move.w	d0,B_X(a2)
	move.w	L_EY(a2),d1	; the same for y
	sub.w	L_SY(a2),d1
	muls.w	time,d1
	asr.l	#6,d1
	add.w	L_SY(a2),d1
	move.w	d1,B_Y(a2)
	add.w	#BSIZE,a2
	dbf	d7,movel
	cmp.w	#64,time	; t goes from 0 to 64, then stays there
	beq.s	landed
	addq.w	#1,time
landed:

	lea	letters,a5	; 3. draw them, and remember where
	move.l	drawold,a4
	moveq	#0,d6
drawl:
	move.w	B_X(a5),d0
	move.w	B_Y(a5),d1
	move.w	d0,(a4)+
	move.w	d1,(a4)+
	move.w	d6,d2
	bsr	drawbob
	add.w	#BSIZE,a5
	addq.w	#1,d6
	cmp.w	#4,d6
	bne.s	drawl

	bsr	waitframe	; 4. show it, and swap everything
	move.l	drawing,d0
	bsr	show
	move.l	showing,d1
	move.l	d0,showing
	move.l	d1,drawing
	move.l	showold,d1
	move.l	drawold,showold
	move.l	d1,drawold
	btst	#6,$bfe001
	bne	frame
	rts

letters:		; x, y (filled in), start x, y, end x, y
	dc.w	0,0, 0,0, 16,88		; Z from the top left
	dc.w	0,0, 256,0, 88,88	; E from the top right
	dc.w	0,0, 0,176, 160,88	; R from the bottom left
	dc.w	0,0, 256,176, 232,88	; O from the bottom right

time:	dc.w	0		; t: 0 to 64 frames

showing:	dc.l	screen1
drawing:	dc.l	screen2
showold:	dc.l	old1	; where the letters are on the shown screen
drawold:	dc.l	old2	; where they are on the one we draw on
old1:	dc.w	0,0, 256,0, 0,176, 256,176	; (the start: the background
old2:	dc.w	0,0, 256,0, 0,176, 256,176	;  is clean there anyway)

; restore: copy the backdrop back over a bob's place: x = d0, y = d1 on
; the screen at a0, all three planes. Changes d3, d4, d5, a1, a2.
restore:
	move.w	d1,d3
	mulu.w	#40,d3
	move.w	d0,d4
	lsr.w	#4,d4
	add.w	d4,d4
	add.w	d4,d3		; d3 = the same offset drawbob used
	lea	(a0,d3.l),a1
	lea	backdrop,a2
	add.l	d3,a2
	moveq	#3-1,d5
rsplane:
	bsr	waitblit
	move.w	#$09f0,$dff040	; A and D, D = A
	move.w	#$0000,$dff042
	move.w	#$ffff,$dff044
	move.w	#$ffff,$dff046
	move.l	a2,$dff050
	move.l	a1,$dff054
	move.w	#40-10,$dff064
	move.w	#40-10,$dff066
	move.w	#(BOBH<<6)+5,$dff058
	add.l	#PLANE,a1
	add.l	#PLANE,a2
	dbf	d5,rsplane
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

; makeback: the background. Plane 3 is all ones, plane 1 is a checkerboard
; of 16 x 16 squares, plane 2 is empty: colours 4 and 5.
makeback:
	lea	backdrop,a0
	move.w	#256-1,d7
mkline:
	move.w	#$ffff,d0	; this line's pattern...
	btst	#4,d7		; ...flips every 16 lines
	beq.s	mkpat
	move.w	#$0000,d0
mkpat:
	moveq	#10-1,d6	; 20 words: 10 pairs
mkword:
	move.w	d0,(a0)		; plane 1
	not.w	d0
	move.w	d0,2(a0)
	not.w	d0
	move.l	#$ffffffff,PLANE*2(a0)	; plane 3
	addq.l	#4,a0
	dbf	d6,mkword
	dbf	d7,mkline
	rts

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

; copyscreen: copy the backdrop (all three planes) to the screen at a0
copyscreen:
	bsr	waitblit
	move.w	#$09f0,$dff040	; A and D, D = A
	move.w	#$0000,$dff042
	move.w	#$ffff,$dff044
	move.w	#$ffff,$dff046
	move.l	#backdrop,$dff050
	move.l	a0,$dff054
	move.w	#0,$dff064
	move.w	#0,$dff066
	move.w	#(768<<6)+20,$dff058	; 3 planes = 768 lines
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
	dc.w	$0188,$0124	; colours 4-5: the background squares
	dc.w	$018a,$0236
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
backdrop:
	ds.b	SCREEN		; the clean background
bobdata:
	ds.b	LETTER*4	; Z, E, R, O
