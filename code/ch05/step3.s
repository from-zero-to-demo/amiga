; From Zero to Demo - Chapter 5, step 3
; Two bitplanes = 2 bits per pixel = 4 colours.

	INCLUDE	"ZERO:common/startup.s"

PLANE	= 40*256

main:
	lea	planes,a0	; plane 1: the left half of every line
	move.w	#256-1,d7
left:
	moveq	#20-1,d6
lbyte:
	move.b	#$ff,(a0)+	; 20 bytes = 160 pixels on
	dbf	d6,lbyte
	moveq	#20-1,d6
rbyte:
	clr.b	(a0)+		; 20 bytes off
	dbf	d6,rbyte
	dbf	d7,left

	lea	planes+PLANE,a0	; plane 2: the top half, all the way across
	move.w	#PLANE/2-1,d7
top:
	move.b	#$ff,(a0)+	; lines 0-127 on
	dbf	d7,top
	move.w	#PLANE/2-1,d7
bottom:
	clr.b	(a0)+		; lines 128-255 off
	dbf	d7,bottom

	move.l	#planes,d0	; plane 1's address into the copper list
	move.w	d0,bplptr+6
	swap	d0
	move.w	d0,bplptr+2
	move.l	#planes+PLANE,d0	; plane 2's address
	move.w	d0,bplptr+14
	swap	d0
	move.w	d0,bplptr+10

	move.l	#copper,$dff080
	move.w	#0,$dff088
	move.w	#$8380,$dff096
wait:
	btst	#6,$bfe001
	bne.s	wait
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
	dc.w	$0180,$0000	; COLOR00: plane 2 = 0, plane 1 = 0: black
	dc.w	$0182,$0f00	; COLOR01: plane 2 = 0, plane 1 = 1: red
	dc.w	$0184,$000f	; COLOR02: plane 2 = 1, plane 1 = 0: blue
	dc.w	$0186,$0fff	; COLOR03: plane 2 = 1, plane 1 = 1: white
bplptr:
	dc.w	$00e0,$0000	; BPL1PTH
	dc.w	$00e2,$0000	; BPL1PTL
	dc.w	$00e4,$0000	; BPL2PTH
	dc.w	$00e6,$0000	; BPL2PTL
	dc.w	$ffff,$fffe

	SECTION	bitplanes,BSS_C
planes:
	ds.b	PLANE*2
