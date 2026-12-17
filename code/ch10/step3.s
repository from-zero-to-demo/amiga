; From Zero to Demo - Chapter 10, step 3
; The scroller under the logo, in its own bitplane, coloured by the copper.

	INCLUDE	"ZERO:common/startup.s"

LINE	= 42		; every plane: 20 words on screen, 1 hidden
PLANE	= LINE*256
NCHARS	= 59		; ASCII 32 (space) to 90 (Z)
LOGOTOP	= 88
LOGOROWS = 10
SCROLLY	= 184		; the scroller's top line
SPEED	= 2
LASTMASK = $3fff

main:
	move.w	#$8240,$dff096	; blitter DMA on, for the clear
	bsr	waitblit
	move.w	#$0100,$dff040	; clear all three planes
	move.w	#$0000,$dff042
	move.l	#planes,$dff054
	move.w	#0,$dff066
	move.w	#(768<<6)+LINE/2,$dff058
	bsr	makebig
	bsr	waitblit
	lea	logo,a0		; the logo, as in Chapter 5, on LINE-byte lines
	lea	planes+LOGOTOP*LINE,a1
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
	add.w	#LINE,a2
	dbf	d5,block
next:
	addq.l	#1,a1
	dbf	d6,char
	add.w	#8*LINE-40,a1	; the start of the next row of blocks
	dbf	d7,row
	move.l	#planes,d0	; point the copper list at the three planes
	lea	bplptr,a0
	moveq	#3-1,d7
setptr:
	move.w	d0,6(a0)
	swap	d0
	move.w	d0,2(a0)
	swap	d0
	add.l	#PLANE,d0
	addq.l	#8,a0
	dbf	d7,setptr
	move.l	#copper,$dff080
	move.w	#0,$dff088
	move.w	#$83c0,$dff096	; DMACON: DMAEN + BPLEN + COPEN + BLTEN

frame:
	bsr	waitframe
	bsr	scroll
	btst	#6,$bfe001
	bne.s	frame
	rts

; scroll: move the scroll area left by SPEED pixels with the blitter, and
; every 16 pixels put the next character into the hidden word on the right.
scroll:
	bsr	waitblit
	move.w	#(SPEED<<12)+$09f0,$dff040	; A and D, D = A, shifted
	move.w	#$0002,$dff042	; BLTCON1: descending, so the shift goes left
	move.w	#$ffff,$dff044	; BLTAFWM
	move.w	#LASTMASK,$dff046	; BLTALWM: drop the pixels that leave on the left
	move.l	#planes+2*PLANE+(SCROLLY+16)*LINE-2,$dff050	; A: the last word of the area...
	move.l	#planes+2*PLANE+(SCROLLY+16)*LINE-2,$dff054	; D: ...and the same word
	move.w	#0,$dff064
	move.w	#0,$dff066
	move.w	#(16<<6)+LINE/2,$dff058	; 16 lines, the whole width
	subq.w	#1,count	; time for a new character?
	bne.s	scdone
	move.w	#16/SPEED,count	; again in 16 pixels' time
	move.l	textptr,a0
	moveq	#0,d0
	move.b	(a0)+,d0	; the next character...
	bne.s	scchar
	lea	message,a0	; ...or 0: back to the start
	move.b	(a0)+,d0
scchar:
	move.l	a0,textptr
	sub.w	#32,d0		; the font starts at space
	lsl.w	#5,d0		; 32 bytes per character
	lea	bigfont,a1
	add.w	d0,a1
	lea	planes+2*PLANE+SCROLLY*LINE+40,a2	; the hidden word at the right
	bsr	waitblit	; (the blitter mustn't be using it)
	moveq	#16-1,d7
sccopy:
	move.w	(a1)+,(a2)
	add.w	#LINE,a2
	dbf	d7,sccopy
scdone:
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
	dc.w	$0108,LINE-40	; BPL1MOD: planes 1 and 3 skip the hidden word
	dc.w	$010a,LINE-40	; BPL2MOD: plane 2 too
	dc.w	$01fc,$0000
	dc.w	$0180,$0000	; colour 0: black
	dc.w	$0182,$0fa0	; colours 1-3: the logo
	dc.w	$0184,$0520
	dc.w	$0186,$0ff8
bplptr:
	dc.w	$00e0,$0000	; BPL1PTH
	dc.w	$00e2,$0000	; BPL1PTL
	dc.w	$00e4,$0000	; BPL2PTH
	dc.w	$00e6,$0000	; BPL2PTL
	dc.w	$00e8,$0000	; BPL3PTH
	dc.w	$00ea,$0000	; BPL3PTL
	dc.w	$e407,$fffe
	dc.w	$0188,$0fff	; colour 4, line 184
	dc.w	$e507,$fffe
	dc.w	$0188,$0ffe	; colour 4, line 185
	dc.w	$e607,$fffe
	dc.w	$0188,$0ffc	; colour 4, line 186
	dc.w	$e707,$fffe
	dc.w	$0188,$0ffa	; colour 4, line 187
	dc.w	$e807,$fffe
	dc.w	$0188,$0fe8	; colour 4, line 188
	dc.w	$e907,$fffe
	dc.w	$0188,$0fd6	; colour 4, line 189
	dc.w	$ea07,$fffe
	dc.w	$0188,$0fc4	; colour 4, line 190
	dc.w	$eb07,$fffe
	dc.w	$0188,$0fb3	; colour 4, line 191
	dc.w	$ec07,$fffe
	dc.w	$0188,$0fa2	; colour 4, line 192
	dc.w	$ed07,$fffe
	dc.w	$0188,$0f92	; colour 4, line 193
	dc.w	$ee07,$fffe
	dc.w	$0188,$0f81	; colour 4, line 194
	dc.w	$ef07,$fffe
	dc.w	$0188,$0f71	; colour 4, line 195
	dc.w	$f007,$fffe
	dc.w	$0188,$0e60	; colour 4, line 196
	dc.w	$f107,$fffe
	dc.w	$0188,$0d50	; colour 4, line 197
	dc.w	$f207,$fffe
	dc.w	$0188,$0c40	; colour 4, line 198
	dc.w	$f307,$fffe
	dc.w	$0188,$0b30	; colour 4, line 199
	dc.w	$ffff,$fffe

	SECTION	chipdata,BSS_C
planes:
	ds.b	PLANE*3
bigfont:
	ds.b	NCHARS*32
