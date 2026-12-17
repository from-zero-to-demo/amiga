; From Zero to Demo - Chapter 10, exercise 2 (one possible answer)
; The scroller again, but moved by the display hardware: BPLCON1 for the
; pixels, the bitplane pointer for the words. No blits at all.

	INCLUDE	"ZERO:common/startup.s"

LINE	= 42		; DDFSTRT $30 fetches 21 words a line
PLANE	= LINE*256
NCHARS	= 59		; ASCII 32 (space) to 90 (Z)
SCROLLY	= 120
SPEED	= 2
COLS	= 22		; the text strip: 22 columns...
BUFW	= COLS*2*2	; ...stored twice: 44 words, 88 bytes a line

main:
	lea	screen,a0	; clear the screen and the strip
	move.w	#(PLANE+BUFW*16)/4-1,d7
clear:
	clr.l	(a0)+
	dbf	d7,clear
	bsr	makebig
	move.l	#screen,d0	; the screen above the strip
	move.w	d0,bplptr+6
	swap	d0
	move.w	d0,bplptr+2
	move.l	#screen+(SCROLLY+16)*LINE,d0	; and below it
	move.w	d0,afterptr+6
	swap	d0
	move.w	d0,afterptr+2
	move.l	#copper,$dff080
	move.w	#0,$dff088
	move.w	#$83c0,$dff096	; DMACON: DMAEN + BPLEN + COPEN + BLTEN

frame:
	bsr	waitframe
	move.w	pos,d0		; pos: how far the strip has scrolled, in pixels
	add.w	#SPEED,d0
	cmp.w	#COLS*16,d0	; past the end of the first copy?
	blo.s	nowrap
	sub.w	#COLS*16,d0	; jump back: the second copy is the same
nowrap:
	move.w	d0,pos
	move.w	d0,d1
	lsr.w	#4,d1		; d1 = the first word on screen
	move.w	d1,d2
	add.w	d2,d2
	move.l	#strip,d3
	add.l	d2,d3		; the bitplane pointer: the strip + 2 bytes a word
	move.w	d3,stripptr+6
	swap	d3
	move.w	d3,stripptr+2
	and.w	#15,d0		; the pixels within the word...
	moveq	#15,d3
	sub.w	d0,d3		; ...become a delay of 15 - pixels
	move.w	d3,stripcon+2	; BPLCON1
	tst.w	d0		; at the start of a word: a new character
	bne.s	nochar
	add.w	#COLS-1,d1	; the column just past the right edge
	cmp.w	#COLS,d1
	blo.s	colok
	sub.w	#COLS,d1
colok:
	bsr	newchar
nochar:
	btst	#6,$bfe001
	bne.s	frame
	rts

; newchar: draw the next character of the message into column d1 of the
; strip, and into the same column of the second copy. Changes d0, d1, d7, a0-a2.
newchar:
	move.l	textptr,a0
	moveq	#0,d0
	move.b	(a0)+,d0
	bne.s	ncok
	lea	message,a0
	move.b	(a0)+,d0
ncok:
	move.l	a0,textptr
	sub.w	#32,d0
	lsl.w	#5,d0
	lea	bigfont,a1
	add.w	d0,a1
	add.w	d1,d1
	lea	strip,a2
	add.w	d1,a2
	moveq	#16-1,d7
ncline:
	move.w	(a1)+,d0
	move.w	d0,(a2)		; the first copy...
	move.w	d0,COLS*2(a2)	; ...and the second
	add.w	#BUFW,a2
	dbf	d7,ncline
	rts

pos:		dc.w	0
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

message:
	dc.b	"HELLO AMIGA!   THIS IS FROM ZERO TO DEMO, CHAPTER 10.   "
	dc.b	"EVERY LETTER YOU SEE WAS DRAWN IN THE BOOK, ONE BYTE AT A TIME...   "
	dc.b	"GREETINGS TO EVERYONE WHO TYPED THIS IN!          ",0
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
	dc.w	$0092,$0030	; DDFSTRT: one word earlier, for the scroll
	dc.w	$0094,$00d0	; DDFSTOP
	dc.w	$0100,$1200	; BPLCON0: 1 bitplane
	dc.w	$0102,$0000
	dc.w	$0104,$0000
	dc.w	$0108,$0000
	dc.w	$01fc,$0000
	dc.w	$0180,$0013	; colour 0: navy
	dc.w	$0182,$0fc4	; colour 1: the text
bplptr:
	dc.w	$00e0,$0000	; BPL1PTH
	dc.w	$00e2,$0000	; BPL1PTL
	dc.w	$a407,$fffe	; the strip's first line:
stripptr:
	dc.w	$00e0,$0000	;   the pointer into the strip
	dc.w	$00e2,$0000
stripcon:
	dc.w	$0102,$0000	;   BPLCON1: the delay
	dc.w	$0108,BUFW-LINE	;   BPL1MOD: skip the rest of the strip's line
	dc.w	$b407,$fffe	; the line after the strip:
afterptr:
	dc.w	$00e0,$0000	;   back to the screen
	dc.w	$00e2,$0000
	dc.w	$0102,$0000
	dc.w	$0108,$0000
	dc.w	$ffff,$fffe

	SECTION	chipdata,BSS_C
screen:
	ds.b	PLANE
strip:
	ds.b	BUFW*16
bigfont:
	ds.b	NCHARS*32
