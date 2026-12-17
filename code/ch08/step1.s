; From Zero to Demo - Chapter 8, step 1
; Minterms: three patterns A, B and C, combined seven different ways, one band each.

	INCLUDE	"ZERO:common/startup.s"

PLANE	= 40*256
BAND	= 32		; each band is 32 lines tall

main:
	move.l	#plane,d0
	move.w	d0,bplptr+6
	swap	d0
	move.w	d0,bplptr+2
	move.l	#copper,$dff080
	move.w	#0,$dff088
	move.w	#$83c0,$dff096	; DMACON: DMAEN + BPLEN + COPEN + BLTEN

	lea	plane,a0	; a0 = where the next band starts
	lea	minterms,a1
	moveq	#7-1,d7		; seven bands
band:
	bsr	waitblit
	move.w	#$0100,d0	; BLTCON0: only D is on, so A, B and C
	move.b	(a1)+,d0	;   come from their data registers
	move.w	d0,$dff040	; ...and the low byte is this band's minterm
	move.w	#$0000,$dff042	; BLTCON1
	move.w	#$ffff,$dff044	; BLTAFWM
	move.w	#$ffff,$dff046	; BLTALWM
	move.w	#$ff00,$dff074	; BLTADAT: A = 8 on, 8 off
	move.w	#$f0f0,$dff072	; BLTBDAT: B = 4 on, 4 off
	move.w	#$cccc,$dff070	; BLTCDAT: C = 2 on, 2 off
	move.l	a0,$dff054	; BLTDPT
	move.w	#0,$dff066	; BLTDMOD
	move.w	#(BAND<<6)+20,$dff058	; BLTSIZE: one band
	add.w	#BAND*40,a0	; the next band
	dbf	d7,band
wait:
	btst	#6,$bfe001
	bne.s	wait
	rts

minterms:
	dc.b	$f0		; D = A
	dc.b	$cc		; D = B
	dc.b	$aa		; D = C
	dc.b	$c0		; D = A and B
	dc.b	$fc		; D = A or B
	dc.b	$3c		; D = A xor B
	dc.b	$ca		; D = A ? B : C  (where A is 1, B; elsewhere C)
	even

; waitblit: wait until the blitter has finished. Changes no registers.
waitblit:
	tst.w	$dff002
wbloop:
	btst	#6,$dff002
	bne.s	wbloop
	rts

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
	dc.w	$010a,$0000
	dc.w	$01fc,$0000
	dc.w	$0180,$0000	; COLOR00: black
	dc.w	$0182,$0fff	; COLOR01: white
bplptr:
	dc.w	$00e0,$0000	; BPL1PTH
	dc.w	$00e2,$0000	; BPL1PTL
	dc.w	$ffff,$fffe

	SECTION	bitplane,BSS_C
plane:
	ds.b	PLANE
