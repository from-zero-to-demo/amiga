; From Zero to Demo - Chapter 11, step 1
; A sine table, made with whole numbers only, drawn on the screen.

	INCLUDE	"ZERO:common/startup.s"

PLANE	= 40*256

main:
	lea	screen,a0
	move.w	#PLANE*2/4-1,d7
clear:
	clr.l	(a0)+
	dbf	d7,clear
	bsr	makesine
	lea	screen+128*40+4,a0	; the axis: a line across the middle
	moveq	#32-1,d7
axis:
	move.b	#$ff,(a0)+
	dbf	d7,axis
	lea	sine,a1
	moveq	#0,d6		; d6 = the step round the circle: 0-255
plot:
	move.w	d6,d0
	add.w	d0,d0
	move.w	(a1,d0.w),d1	; sin
	asr.w	#8,d1		; 16384 becomes 64: 64 lines up and down
	neg.w	d1		; up the screen is minus
	add.w	#128,d1
	move.w	d6,d0
	add.w	#32,d0		; x = 32 + step
	lea	screen,a0	; plane 1: the sine
	bsr	plotdot
	move.w	d6,d0		; and the cosine: the sine a quarter turn on
	add.w	#64,d0
	and.w	#255,d0		; round the circle: 256 is 0 again
	add.w	d0,d0
	move.w	(a1,d0.w),d1
	asr.w	#8,d1
	neg.w	d1
	add.w	#128,d1
	move.w	d6,d0
	add.w	#32,d0
	lea	screen+PLANE,a0	; plane 2: the cosine
	bsr	plotdot
	addq.w	#1,d6
	cmp.w	#256,d6
	bne.s	plot
	move.l	#screen,d0
	move.w	d0,bplptr+6
	swap	d0
	move.w	d0,bplptr+2
	move.l	#screen+PLANE,d0
	move.w	d0,bplptr+14
	swap	d0
	move.w	d0,bplptr+10
	move.l	#copper,$dff080
	move.w	#0,$dff088
	move.w	#$83c0,$dff096	; DMACON: DMAEN + BPLEN + COPEN + BLTEN
wait:
	btst	#6,$bfe001
	bne.s	wait
	rts

; plotdot: set the pixel x = d0, y = d1 in the plane at a0. Changes d0-d2.
plotdot:
	mulu.w	#40,d1
	move.w	d0,d2
	lsr.w	#3,d2
	add.w	d2,d1
	not.w	d0
	bset	d0,(a0,d1.l)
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
	dc.w	$0180,$0013	; colour 0: navy
	dc.w	$0182,$0fc4	; colour 1: the sine
	dc.w	$0184,$04cf	; colour 2: the cosine
	dc.w	$0186,$0fff	; colour 3: both
bplptr:
	dc.w	$00e0,$0000	; BPL1PTH
	dc.w	$00e2,$0000	; BPL1PTL
	dc.w	$00e4,$0000	; BPL2PTH
	dc.w	$00e6,$0000	; BPL2PTL
	dc.w	$ffff,$fffe

	SECTION	chipdata,BSS_C
screen:
	ds.b	PLANE*2

	SECTION	tables,BSS
sine:	ds.w	256		; sin(0) to sin(255/256 of a turn), 16384 = 1.0
