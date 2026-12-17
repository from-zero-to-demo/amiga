; From Zero to Demo - Chapter 7, step 2
; Raster-time bars: the CPU clears two planes (red), then the blitter does (green).

	INCLUDE	"ZERO:common/startup.s"

PLANE	= 40*256

main:
	move.l	#planes,d0
	move.w	d0,bplptr+6
	swap	d0
	move.w	d0,bplptr+2
	move.l	#planes+PLANE,d0
	move.w	d0,bplptr+14
	swap	d0
	move.w	d0,bplptr+10
	move.l	#copper,$dff080
	move.w	#0,$dff088
	move.w	#$83c0,$dff096	; DMACON: DMAEN + BPLEN + COPEN + BLTEN

frame:
	bsr	waitframe

	move.w	#$0f00,$dff180	; red: the CPU is clearing
	lea	planes,a0
	move.w	#PLANE*2/4-1,d7
clear:
	clr.l	(a0)+
	dbf	d7,clear

	move.w	#$00f0,$dff180	; green: the blitter is clearing
	bsr	waitblit
	move.w	#$0100,$dff040	; BLTCON0: use D only; minterm 0: D = 0
	move.w	#$0000,$dff042	; BLTCON1
	move.l	#planes,$dff054	; BLTDPT
	move.w	#0,$dff066	; BLTDMOD
	move.w	#(512<<6)+20,$dff058	; BLTSIZE: both planes, 512 lines of 20 words
	bsr	waitblit	; (the CPU just waits here)

	move.w	#$0000,$dff180	; black: done
	btst	#6,$bfe001
	bne.s	frame
	rts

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
	dc.w	$0100,$2200	; BPLCON0: 2 bitplanes
	dc.w	$0102,$0000
	dc.w	$0104,$0000
	dc.w	$0108,$0000
	dc.w	$010a,$0000
	dc.w	$01fc,$0000
				; no COLOR00 here: the CPU owns it now
bplptr:
	dc.w	$00e0,$0000	; BPL1PTH
	dc.w	$00e2,$0000	; BPL1PTL
	dc.w	$00e4,$0000	; BPL2PTH
	dc.w	$00e6,$0000	; BPL2PTL
	dc.w	$ffff,$fffe

	SECTION	screen,BSS_C
planes:
	ds.b	PLANE*2
