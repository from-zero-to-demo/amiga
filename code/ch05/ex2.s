; From Zero to Demo - Chapter 5, exercise 2 (one possible answer)
; The fire logo over Chapter 4's sky: two copper gradients at once.

	INCLUDE	"ZERO:common/startup.s"

PLANE	= 40*256
LOGOTOP	= 88		; the logo's first line on the screen
LOGOROWS = 10		; rows of art, each 8 lines tall

main:
	lea	planes,a0	; clear both bitplanes
	move.w	#PLANE*2/4-1,d7
clear:
	clr.l	(a0)+
	dbf	d7,clear

	lea	logo,a0		; a0 = the next character of art
	lea	planes+LOGOTOP*40,a1	; a1 = where its block starts in plane 1
	moveq	#LOGOROWS-1,d7
row:
	moveq	#40-1,d6	; 40 characters per row
char:
	move.b	(a0)+,d0
	sub.b	#'0',d0		; '1','2','3' become 1, 2, 3; '.' goes negative
	ble.s	next		; 0 or less: nothing to draw
	move.l	a1,a2
	moveq	#8-1,d5		; the block is 8 lines tall
block:
	btst	#0,d0		; bit 0 of the colour...
	beq.s	no1
	move.b	#$ff,(a2)	; ...goes into plane 1
no1:
	btst	#1,d0		; bit 1...
	beq.s	no2
	move.b	#$ff,PLANE(a2)	; ...into plane 2, PLANE bytes further on
no2:
	add.w	#40,a2		; next line down
	dbf	d5,block
next:
	addq.l	#1,a1		; next block to the right
	dbf	d6,char
	add.w	#7*40,a1	; a1 is one line down: skip 7 more
	dbf	d7,row

	move.l	#planes,d0
	move.w	d0,bplptr+6
	swap	d0
	move.w	d0,bplptr+2
	move.l	#planes+PLANE,d0
	move.w	d0,bplptr+14
	swap	d0
	move.w	d0,bplptr+10

	lea	gradient,a0
	move.w	#$2c,d1		; d1 = screen line, from the first visible one
	move.w	#256-1,d7
line:
	cmp.w	#$100,d1
	bne.s	same
	move.l	#$ffdffffe,(a0)+	; past line 255: the extra WAIT
same:
	move.b	d1,(a0)+	; WAIT for line d1
	move.b	#$07,(a0)+
	move.w	#$fffe,(a0)+
	move.w	d1,d0		; the sky, as in Chapter 4
	sub.w	#$2c,d0
	lsr.w	#4,d0
	move.w	d0,d2
	lsr.w	#1,d0
	lsl.w	#4,d0
	or.w	d0,d2
	lsr.w	#5,d0
	lsl.w	#8,d0
	or.w	d0,d2
	move.w	#$0180,(a0)+	; MOVE the sky colour to COLOR00
	move.w	d2,(a0)+
	move.w	d1,d0
	sub.w	#$2c+LOGOTOP,d0	; d0 = line within the logo
	bmi.s	nologo		; above it
	cmp.w	#LOGOROWS*8,d0
	bge.s	nologo		; below it
	and.l	#$ffff,d0	; clear the top 16 bits: divu divides a long
	divu.w	#5,d0
	moveq	#15,d3
	sub.w	d0,d3
	lsl.w	#4,d3
	or.w	#$0f00,d3
	move.w	#$0182,(a0)+	; MOVE the fire colour to COLOR01
	move.w	d3,(a0)+
nologo:
	addq.w	#1,d1
	dbf	d7,line
	move.l	#$fffffffe,(a0)+

	move.l	#copper,$dff080
	move.w	#0,$dff088
	move.w	#$8380,$dff096
wait:
	btst	#6,$bfe001
	bne.s	wait
	rts

; the logo: '.' = colour 0, '1' to '3' = colours 1 to 3. 40 x 10 characters.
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
	dc.w	$0100,$2200	; BPLCON0: 2 bitplanes
	dc.w	$0102,$0000
	dc.w	$0104,$0000
	dc.w	$0108,$0000
	dc.w	$010a,$0000
	dc.w	$01fc,$0000
	dc.w	$0180,$0000	; colour 0: black
	dc.w	$0182,$0fa0	; colour 1: gold, the letters
	dc.w	$0184,$0520	; colour 2: dark brown, the shadow
	dc.w	$0186,$0ff8	; colour 3: pale yellow, the top edge
bplptr:
	dc.w	$00e0,$0000	; BPL1PTH
	dc.w	$00e2,$0000	; BPL1PTL
	dc.w	$00e4,$0000	; BPL2PTH
	dc.w	$00e6,$0000	; BPL2PTL
gradient:
	ds.l	1+256*2+LOGOROWS*8+1	; the extra WAIT, 2 per line, 1 more per logo line, end

	SECTION	bitplanes,BSS_C
planes:
	ds.b	PLANE*2
