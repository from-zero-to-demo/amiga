; From Zero to Demo - Chapter 11, step 4
; Everything on a wave: the logo, a sine scroller in its own plane, and
; copper bars swinging behind them.

	INCLUDE	"ZERO:common/startup.s"

PLANE	= 40*256
LOGOTOP	= 40
LOGOROWS = 10
SLINE	= 42		; the strip: 20 words, plus the hidden one
SPEED	= 2
LASTMASK = $3fff
NCHARS	= 59
WAVEAMP	= 32		; the wave goes 32 lines up and down
WAVESTEP = 2		; steps round the circle from one column to the next
WAVESPEED = 4		; steps per frame
WAVEMID	= 180
NBARS	= 4
BARH	= 15		; each bar is 15 lines tall
BARMID	= 120
BARAMP	= 100
BARGAP	= 20
BARSPEED = 2

main:
	move.w	#$8240,$dff096	; blitter on, for the clears
	bsr	waitblit
	move.w	#$0100,$dff040	; clear the logo's planes and both scroller planes
	move.w	#$0000,$dff042
	move.l	#logoplanes,$dff054
	move.w	#0,$dff066
	move.w	#(512<<6)+20,$dff058	; the logo's two planes...
	bsr	waitblit
	move.l	#screen1,$dff054
	move.w	#(512<<6)+20,$dff058	; ...and the scroller's two
	bsr	waitblit
	move.l	#strip,$dff054
	move.w	#(16<<6)+SLINE/2,$dff058
	bsr	waitblit
	bsr	makesine
	bsr	makebig
	bsr	makebarlist
	lea	logo,a0		; the logo (Chapter 5) in planes 1 and 2
	lea	logoplanes+LOGOTOP*40,a1
	moveq	#LOGOROWS-1,d7
row:
	moveq	#40-1,d6
char:
	move.b	(a0)+,d0
	sub.b	#'0',d0
	ble.s	next
	move.l	a1,a2
	moveq	#8-1,d5
block:
	btst	#0,d0
	beq.s	no1
	move.b	#$ff,(a2)
no1:
	btst	#1,d0
	beq.s	no2
	move.b	#$ff,PLANE(a2)
no2:
	add.w	#40,a2
	dbf	d5,block
next:
	addq.l	#1,a1
	dbf	d6,char
	add.w	#7*40,a1
	dbf	d7,row
	move.l	#logoplanes,d0
	move.w	d0,bplptr+6
	swap	d0
	move.w	d0,bplptr+2
	move.l	#logoplanes+PLANE,d0
	move.w	d0,bplptr+14
	swap	d0
	move.w	d0,bplptr+10
	move.l	#screen1,d0
	bsr	show
	move.l	#copper,$dff080
	move.w	#0,$dff088
	move.w	#$83c0,$dff096	; DMACON: DMAEN + BPLEN + COPEN + BLTEN

frame:
	bsr	waitframe
	move.l	drawing,d0	; show what we drew last frame
	bsr	show
	move.l	showing,d1
	move.l	d0,showing
	move.l	d1,drawing
	bsr	drawbars	; the copper bars, before the copper reaches them
	bsr	scrollstrip
	move.l	drawing,a0
	bsr	clearband
	move.l	drawing,a0
	bsr	sinecols
	btst	#6,$bfe001
	bne.s	frame
	bsr	waitblit
	rts

showing:	dc.l	screen1
drawing:	dc.l	screen2

; show: point plane 3 at the scroller plane d0. Changes d1.
show:
	move.l	d0,d1
	move.w	d1,bplptr+22
	swap	d1
	move.w	d1,bplptr+18
	rts

; drawbars: work out where the bars are and fill in barlist's colours.
; Changes d0-d7, a0-a3.
drawbars:
	lea	lines,a0	; clear the colour of every line
	move.w	#256/2-1,d7
dbclear:
	clr.l	(a0)+
	dbf	d7,dbclear
	lea	sine,a1
	lea	barcolours,a2
	move.w	barphase,d6	; d6 = this bar's step round the circle
	moveq	#NBARS-1,d7
dbbar:
	move.w	d6,d0
	add.w	d0,d0
	move.w	(a1,d0.w),d1	; sin, 16384 = 1.0...
	muls.w	#BARAMP,d1	; ...times the swing...
	moveq	#14,d0
	asr.l	d0,d1		; ...divided by 16384
	add.w	#BARMID,d1	; d1 = the bar's top line
	lea	lines,a3
	add.w	d1,d1
	add.w	d1,a3
	moveq	#BARH-1,d5
dbline:
	move.w	(a2)+,(a3)+	; this bar's colours, line by line
	dbf	d5,dbline
	add.w	#BARGAP,d6	; the next bar is further round the circle
	and.w	#255,d6
	dbf	d7,dbbar
	lea	lines,a0	; copy the colours into the copper list
	lea	barlist+6,a1	; (the colour word of the first MOVE)
	move.w	#256-1,d7
dbcopy:
	move.w	(a0)+,(a1)
	addq.l	#8,a1
	cmp.w	#256-212,d7	; just past line 211: skip the extra WAIT
	bne.s	dbnext
	addq.l	#4,a1
dbnext:
	dbf	d7,dbcopy
	move.w	barphase,d0	; next frame, start a little further round
	addq.w	#BARSPEED,d0
	and.w	#255,d0
	move.w	d0,barphase
	rts

barphase:	dc.w	0
barcolours:		; 15 lines per bar: dark, bright, dark
	dc.w	$0200,$0410,$0611,$0821,$0921,$0b22,$0d32,$0f32,$0d32,$0b22,$0921,$0821,$0611,$0410,$0200
	dc.w	$0020,$0141,$0162,$0282,$0292,$02b3,$03d4,$03f4,$03d4,$02b3,$0292,$0282,$0162,$0141,$0020
	dc.w	$0012,$0124,$0126,$0238,$0249,$024b,$035d,$036f,$035d,$024b,$0249,$0238,$0126,$0124,$0012
	dc.w	$0220,$0430,$0641,$0861,$0981,$0b92,$0da2,$0fc2,$0da2,$0b92,$0981,$0861,$0641,$0430,$0220

; makebarlist: write a WAIT and a COLOR00 move for each of the 256 lines
; into barlist. Line 212 is the 256th line of the frame: the copper needs a
; WAIT for the end of line 255 first. Changes d0, d7, a0.
makebarlist:
	lea	barlist,a0
	move.w	#$2c07,d0	; the first line's WAIT: line $2c, at the left
	move.w	#256-1,d7
mbl:
	cmp.w	#$0007,d0	; has the line number gone past 255?
	bne.s	mblwait
	move.l	#$ffdffffe,(a0)+	; yes: wait for the end of line 255
mblwait:
	move.w	d0,(a0)+	; WAIT for this line
	move.w	#$fffe,(a0)+
	move.w	#$0180,(a0)+	; MOVE to COLOR00...
	move.w	#$0000,(a0)+	; ...the colour, filled in every frame
	add.w	#$0100,d0	; the next line
	dbf	d7,mbl
	move.l	#$fffffffe,(a0)+	; the end of the copper list
	rts

; sinecols: copy the strip to the plane at a0 in 160 columns, 2 pixels
; wide, each at its own height on the wave. Changes d0-d7, a1-a4.
sinecols:
	move.l	a0,a4
	add.l	#WAVEMID*40,a4	; a4 = the wave's middle line, x = 0
	bsr	waitblit
	move.w	#$0bfa,$dff040	; A, C and D: D = A or C, so the columns add up
	move.w	#$0000,$dff042
	move.w	#SLINE-2,$dff064	; BLTAMOD: one word of each strip line
	move.w	#40-2,$dff060	; BLTCMOD
	move.w	#40-2,$dff066	; BLTDMOD
	lea	sine,a1
	lea	strip,a2	; a2 = the strip's word for this column
	move.w	wavephase,d6	; d6 = this column's step round the circle
	moveq	#0,d5		; d5 = the column: 0-159
scol:
	move.w	d6,d0
	add.w	d0,d0
	move.w	(a1,d0.w),d1	; sin...
	muls.w	#WAVEAMP,d1
	moveq	#14,d0
	asr.l	d0,d1		; ...times the height of the wave
	muls.w	#40,d1		; as a line offset
	move.w	d5,d0
	lsr.w	#3,d0		; 8 columns in a word
	add.w	d0,d0
	add.w	d0,d1
	lea	(a4,d1.l),a3	; a3 = where this column goes
	move.w	d5,d0
	and.w	#7,d0		; which 2 pixels of the word
	add.w	d0,d0
	move.w	#$c000,d2
	lsr.w	d0,d2		; the mask: 2 bits
	bsr	waitblit
	move.w	d2,$dff044	; BLTAFWM and BLTALWM: a one-word blit uses both
	move.w	d2,$dff046
	move.l	a2,$dff050	; A: the strip
	move.l	a3,$dff048	; C: the screen...
	move.l	a3,$dff054	; D: ...and back to it
	move.w	#(16<<6)+1,$dff058	; 16 lines, 1 word
	addq.w	#WAVESTEP,d6	; the next column, further round the circle
	and.w	#255,d6
	addq.w	#1,d5
	move.w	d5,d0
	and.w	#7,d0
	bne.s	scsame
	addq.l	#2,a2		; every 8 columns, the strip's next word
scsame:
	cmp.w	#160,d5
	bne.s	scol
	move.w	wavephase,d0	; next frame, the wave moves on
	addq.w	#WAVESPEED,d0
	and.w	#255,d0
	move.w	d0,wavephase
	rts

wavephase:	dc.w	0

; clearband: clear the lines the wave can reach, in the plane at a0.
; (One line more at each end: our sine goes a hair past 1.0.)
clearband:
	bsr	waitblit
	move.w	#$0100,$dff040	; D only: D = 0
	move.w	#$0000,$dff042
	move.l	a0,d0
	add.l	#(WAVEMID-WAVEAMP-1)*40,d0
	move.l	d0,$dff054
	move.w	#0,$dff066
	move.w	#((WAVEAMP*2+18)<<6)+20,$dff058
	rts

; scrollstrip: the Chapter 10 scroller, on a strip that isn't shown:
; shift it left SPEED pixels; every 16 pixels, a new letter in the hidden word.
scrollstrip:
	bsr	waitblit
	move.w	#(SPEED<<12)+$09f0,$dff040
	move.w	#$0002,$dff042	; descending
	move.w	#$ffff,$dff044
	move.w	#LASTMASK,$dff046
	move.l	#strip+16*SLINE-2,$dff050
	move.l	#strip+16*SLINE-2,$dff054
	move.w	#0,$dff064
	move.w	#0,$dff066
	move.w	#(16<<6)+SLINE/2,$dff058
	subq.w	#1,count
	bne.s	ssdone
	move.w	#16/SPEED,count
	move.l	textptr,a0
	moveq	#0,d0
	move.b	(a0)+,d0
	bne.s	sschar
	lea	message,a0
	move.b	(a0)+,d0
sschar:
	move.l	a0,textptr
	sub.w	#32,d0
	lsl.w	#5,d0
	lea	bigfont,a1
	add.w	d0,a1
	lea	strip+40,a2
	bsr	waitblit
	moveq	#16-1,d7
sscopy:
	move.w	(a1)+,(a2)
	add.w	#SLINE,a2
	dbf	d7,sscopy
ssdone:
	rts

count:		dc.w	1
textptr:	dc.l	message

; makebig: make the 16 x 16 font from the 8 x 8 one: every pixel becomes
; two pixels across, and every line is used twice. Changes d0, d1, d6, d7, a0, a1.
makebig:
	lea	font,a0
	lea	bigfont,a1
	move.w	#NCHARS*8-1,d7	; every line of every character
mkline:
	move.b	(a0)+,d0	; 8 pixels...
	moveq	#0,d1
	moveq	#8-1,d6
mkbit:
	lsl.w	#2,d1		; make room for two pixels
	add.b	d0,d0		; the leftmost pixel falls out into the carry
	bcc.s	mkoff
	addq.w	#3,d1		; it was on: two pixels on
mkoff:
	dbf	d6,mkbit
	move.w	d1,(a1)+	; ...become 16, on two lines
	move.w	d1,(a1)+
	dbf	d7,mkline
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

; waitblit: wait until the blitter has finished. Changes no registers.
waitblit:
	tst.w	$dff002
wbloop:
	btst	#6,$dff002
	bne.s	wbloop
	rts

message:
	dc.b	"HELLO AMIGA!   THIS IS FROM ZERO TO DEMO, CHAPTER 10.   "
	dc.b	"EVERY LETTER YOU SEE WAS DRAWN IN THE BOOK, ONE BYTE AT A TIME...   "
	dc.b	"GREETINGS TO EVERYONE WHO TYPED THIS IN!          ",0
	even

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

font:			; 8 x 8: one byte per line, ASCII 32 (space) to 90 (Z)
	dc.b	$00,$00,$00,$00,$00,$00,$00,$00	; space
	dc.b	$18,$18,$18,$18,$18,$00,$18,$00	; !
	dc.b	$6c,$6c,$24,$00,$00,$00,$00,$00	; "
	dc.b	$6c,$fe,$6c,$6c,$fe,$6c,$00,$00	; #
	dc.b	$18,$7e,$c0,$7c,$03,$fc,$18,$00	; $
	dc.b	$c6,$cc,$18,$30,$60,$cc,$8c,$00	; %
	dc.b	$38,$6c,$38,$76,$dc,$cc,$76,$00	; &
	dc.b	$18,$18,$30,$00,$00,$00,$00,$00	; '
	dc.b	$0c,$18,$30,$30,$30,$18,$0c,$00	; (
	dc.b	$30,$18,$0c,$0c,$0c,$18,$30,$00	; )
	dc.b	$00,$66,$3c,$ff,$3c,$66,$00,$00	; *
	dc.b	$00,$18,$18,$7e,$18,$18,$00,$00	; +
	dc.b	$00,$00,$00,$00,$00,$18,$18,$30	; ,
	dc.b	$00,$00,$00,$7e,$00,$00,$00,$00	; -
	dc.b	$00,$00,$00,$00,$00,$18,$18,$00	; .
	dc.b	$03,$06,$0c,$18,$30,$60,$c0,$00	; /
	dc.b	$7c,$c6,$ce,$de,$f6,$e6,$7c,$00	; 0
	dc.b	$18,$38,$18,$18,$18,$18,$7e,$00	; 1
	dc.b	$7c,$c6,$06,$1c,$70,$c0,$fe,$00	; 2
	dc.b	$7c,$c6,$06,$3c,$06,$c6,$7c,$00	; 3
	dc.b	$0e,$1e,$36,$66,$fe,$06,$06,$00	; 4
	dc.b	$fe,$c0,$fc,$06,$06,$c6,$7c,$00	; 5
	dc.b	$3c,$60,$c0,$fc,$c6,$c6,$7c,$00	; 6
	dc.b	$fe,$06,$0c,$18,$30,$30,$30,$00	; 7
	dc.b	$7c,$c6,$c6,$7c,$c6,$c6,$7c,$00	; 8
	dc.b	$7c,$c6,$c6,$7e,$06,$0c,$78,$00	; 9
	dc.b	$00,$18,$18,$00,$18,$18,$00,$00	; :
	dc.b	$00,$18,$18,$00,$18,$18,$30,$00	; ;
	dc.b	$0c,$18,$30,$60,$30,$18,$0c,$00	; <
	dc.b	$00,$00,$7e,$00,$7e,$00,$00,$00	; =
	dc.b	$60,$30,$18,$0c,$18,$30,$60,$00	; >
	dc.b	$7c,$c6,$06,$1c,$18,$00,$18,$00	; ?
	dc.b	$7c,$c6,$de,$de,$dc,$c0,$7c,$00	; @
	dc.b	$38,$6c,$c6,$c6,$fe,$c6,$c6,$00	; A
	dc.b	$fc,$c6,$c6,$fc,$c6,$c6,$fc,$00	; B
	dc.b	$7c,$c6,$c0,$c0,$c0,$c6,$7c,$00	; C
	dc.b	$f8,$cc,$c6,$c6,$c6,$cc,$f8,$00	; D
	dc.b	$fe,$c0,$c0,$f8,$c0,$c0,$fe,$00	; E
	dc.b	$fe,$c0,$c0,$f8,$c0,$c0,$c0,$00	; F
	dc.b	$7c,$c6,$c0,$de,$c6,$c6,$7e,$00	; G
	dc.b	$c6,$c6,$c6,$fe,$c6,$c6,$c6,$00	; H
	dc.b	$7e,$18,$18,$18,$18,$18,$7e,$00	; I
	dc.b	$0e,$06,$06,$06,$c6,$c6,$7c,$00	; J
	dc.b	$c6,$cc,$d8,$f0,$d8,$cc,$c6,$00	; K
	dc.b	$c0,$c0,$c0,$c0,$c0,$c0,$fe,$00	; L
	dc.b	$c6,$ee,$fe,$d6,$c6,$c6,$c6,$00	; M
	dc.b	$c6,$e6,$f6,$de,$ce,$c6,$c6,$00	; N
	dc.b	$7c,$c6,$c6,$c6,$c6,$c6,$7c,$00	; O
	dc.b	$fc,$c6,$c6,$fc,$c0,$c0,$c0,$00	; P
	dc.b	$7c,$c6,$c6,$c6,$d6,$cc,$76,$00	; Q
	dc.b	$fc,$c6,$c6,$fc,$d8,$cc,$c6,$00	; R
	dc.b	$7c,$c6,$c0,$7c,$06,$c6,$7c,$00	; S
	dc.b	$fc,$30,$30,$30,$30,$30,$30,$00	; T
	dc.b	$c6,$c6,$c6,$c6,$c6,$c6,$7c,$00	; U
	dc.b	$c6,$c6,$c6,$c6,$6c,$38,$10,$00	; V
	dc.b	$c6,$c6,$c6,$d6,$fe,$ee,$c6,$00	; W
	dc.b	$c6,$6c,$38,$38,$38,$6c,$c6,$00	; X
	dc.b	$cc,$cc,$cc,$78,$30,$30,$30,$00	; Y
	dc.b	$fe,$06,$0c,$18,$30,$60,$fe,$00	; Z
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
	dc.w	$0182,$0fa0	; colours 1-3: the logo
	dc.w	$0184,$0520
	dc.w	$0186,$0ff8
	dc.w	$0188,$0fff	; colours 4-7: the scroller, in front of the logo
	dc.w	$018a,$0fff
	dc.w	$018c,$0fff
	dc.w	$018e,$0fff
bplptr:
	dc.w	$00e0,$0000	; BPL1PTH
	dc.w	$00e2,$0000	; BPL1PTL
	dc.w	$00e4,$0000	; BPL2PTH
	dc.w	$00e6,$0000	; BPL2PTL
	dc.w	$00e8,$0000	; BPL3PTH
	dc.w	$00ea,$0000	; BPL3PTL
barlist:
	ds.l	2*256+1+1	; 256 WAITs and MOVEs, the extra WAIT, the end

	SECTION	chipdata,BSS_C
logoplanes:
	ds.b	PLANE*2
screen1:
	ds.b	PLANE
screen2:
	ds.b	PLANE
strip:
	ds.b	SLINE*16
bigfont:
	ds.b	NCHARS*32

	SECTION	tables,BSS
sine:	ds.w	256		; sin(0) to sin(255/256 of a turn), 16384 = 1.0
lines:	ds.w	256		; the colour of each line
