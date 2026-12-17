; From Zero to Demo - Chapter 10, exercise 1 (one possible answer)
; A typewriter: pages of text appear one letter at a time, stay for a
; while, then make way for the next page.

	INCLUDE	"ZERO:common/startup.s"

PLANE	= 40*256
NCHARS	= 59		; ASCII 32 (space) to 90 (Z)
LEFT	= 4		; the left column of the text
TOP	= 8		; the top row
DELAY	= 3		; frames per letter
HOLD	= 200		; frames a finished page stays

main:
	bsr	clearscreen
	move.l	#screen,d0
	move.w	d0,bplptr+6
	swap	d0
	move.w	d0,bplptr+2
	move.l	#copper,$dff080
	move.w	#0,$dff088
	move.w	#$83c0,$dff096	; DMACON: DMAEN + BPLEN + COPEN + BLTEN

frame:
	bsr	waitframe
	tst.w	hold		; is a finished page on show?
	beq.s	typing
	subq.w	#1,hold		; yes: count down...
	bne.s	done
	bsr	clearscreen	; ...then clear it and start the next one
	move.w	#LEFT,col
	move.w	#TOP,row
	bra.s	done
typing:
	subq.w	#1,delay	; time for the next letter?
	bne.s	done
	move.w	#DELAY,delay
	move.l	textptr,a0
	moveq	#0,d0
	move.b	(a0)+,d0
	cmp.b	#$ff,d0		; the end of all the pages: start again
	bne.s	notend
	lea	pages,a0
	move.b	(a0)+,d0
notend:
	move.l	a0,textptr
	tst.b	d0		; 0: the end of a page
	bne.s	notpage
	move.w	#HOLD,hold
	bra.s	done
notpage:
	cmp.b	#'|',d0		; '|': a new line
	bne.s	notline
	addq.w	#1,row
	move.w	#LEFT,col
	bra.s	done
notline:
	bsr	putchar
	addq.w	#1,col
done:
	btst	#6,$bfe001
	bne	frame		; no .s: the loop is too long for a short hop
	rts

; putchar: draw character d0 at col, row. Changes d0, d1, a1, a2.
putchar:
	sub.w	#32,d0
	lsl.w	#3,d0
	lea	font,a1
	add.w	d0,a1		; a1 = the character in the font
	move.w	row,d1
	mulu.w	#40*8,d1
	add.w	col,d1
	lea	screen,a2
	add.l	d1,a2		; a2 = its place on the screen
	moveq	#8-1,d1
pcbyte:
	move.b	(a1)+,(a2)
	add.w	#40,a2
	dbf	d1,pcbyte
	rts

; clearscreen: clear the screen with the CPU. Changes d7, a0.
clearscreen:
	lea	screen,a0
	move.w	#PLANE/4-1,d7
csloop:
	clr.l	(a0)+
	dbf	d7,csloop
	rts

col:		dc.w	LEFT
row:		dc.w	TOP
delay:		dc.w	DELAY
hold:		dc.w	0
textptr:	dc.l	pages

pages:
	dc.b	"FROM ZERO TO DEMO||"
	dc.b	"A DEMO FOR THE AMIGA 1200,|"
	dc.b	"WRITTEN IN 68000 ASSEMBLER,|"
	dc.b	"ONE CHAPTER AT A TIME.",0
	dc.b	"CODE:  YOU|"
	dc.b	"GRAPHICS:  YOU|"
	dc.b	"MUSIC:  YOU (SOON!)||"
	dc.b	"EVERY BYTE MADE IN THE BOOK.",0
	dc.b	$ff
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
	dc.w	$ffff,$fffe

	SECTION	chipdata,BSS_C
screen:
	ds.b	PLANE
