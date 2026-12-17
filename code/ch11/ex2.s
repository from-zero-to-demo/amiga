; From Zero to Demo - Chapter 11, exercise 2 (one possible answer)
; The wobbling logo: the copper changes BPLCON1 on every line of the logo,
; so each line is pushed right by a different amount, on a sine wave.

	INCLUDE	"ZERO:common/startup.s"

PLANE	= 40*256
LOGOTOP	= 88
LOGOROWS = 10
LOGOH	= LOGOROWS*8	; 80 lines
WOBSTEP	= 6		; steps round the circle from one line to the next
WOBSPEED = 3		; steps per frame

main:
	lea	logoplanes,a0
	move.w	#PLANE*2/4-1,d7
clear:
	clr.l	(a0)+
	dbf	d7,clear
	bsr	makesine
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
	lea	woblist,a0	; a WAIT and a BPLCON1 move for each line of the logo
	move.w	#(($2c+LOGOTOP)<<8)+$07,d0
	move.w	#LOGOH-1,d7
mkwob:
	move.w	d0,(a0)+
	move.w	#$fffe,(a0)+
	move.w	#$0102,(a0)+
	move.w	#$0000,(a0)+	; the delay, filled in every frame
	add.w	#$0100,d0
	dbf	d7,mkwob
	move.w	d0,(a0)+	; after the logo: BPLCON1 back to 0
	move.w	#$fffe,(a0)+
	move.l	#$01020000,(a0)+
	move.l	#$fffffffe,(a0)+
	move.l	#copper,$dff080
	move.w	#0,$dff088
	move.w	#$83c0,$dff096	; DMACON: DMAEN + BPLEN + COPEN + BLTEN

frame:
	bsr	waitframe
	lea	sine,a1
	lea	woblist+6,a0	; the first delay word
	move.w	wobphase,d6
	move.w	#LOGOH-1,d7
wob:
	move.w	d6,d0
	add.w	d0,d0
	move.w	(a1,d0.w),d0	; sin...
	muls.w	#7,d0		; ...times 7...
	moveq	#14,d1
	asr.l	d1,d0
	addq.w	#8,d0		; ...plus 8: a delay of 1 to 15
	move.w	d0,d1
	lsl.w	#4,d1
	or.w	d1,d0		; the same delay for both playfields
	move.w	d0,(a0)
	addq.l	#8,a0
	add.w	#WOBSTEP,d6
	and.w	#255,d6
	dbf	d7,wob
	move.w	wobphase,d0
	add.w	#WOBSPEED,d0
	and.w	#255,d0
	move.w	d0,wobphase
	btst	#6,$bfe001
	bne.s	frame
	rts

wobphase:	dc.w	0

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
	dc.w	$0180,$0000
	dc.w	$0182,$0fa0
	dc.w	$0184,$0520
	dc.w	$0186,$0ff8
bplptr:
	dc.w	$00e0,$0000	; BPL1PTH
	dc.w	$00e2,$0000	; BPL1PTL
	dc.w	$00e4,$0000	; BPL2PTH
	dc.w	$00e6,$0000	; BPL2PTL
woblist:
	ds.l	2*LOGOH+2+1	; per line: WAIT, MOVE; then the reset and the end

	SECTION	chipdata,BSS_C
logoplanes:
	ds.b	PLANE*2

	SECTION	tables,BSS
sine:	ds.w	256		; sin(0) to sin(255/256 of a turn), 16384 = 1.0
