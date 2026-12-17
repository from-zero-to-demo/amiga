; From Zero to Demo - Chapter 7, step 1
; The blitter fills a whole bitplane with a pattern, while the CPU does nothing.

	INCLUDE	"ZERO:common/startup.s"

PLANE	= 40*256

main:
	move.l	#plane,d0
	move.w	d0,bplptr+6
	swap	d0
	move.w	d0,bplptr+2
	move.l	#copper,$dff080
	move.w	#0,$dff088
	move.w	#$83c0,$dff096	; DMACON: DMAEN + BPLEN + COPEN + BLTEN

	bsr	waitblit	; never touch the blitter while it's busy
	move.w	#$01f0,$dff040	; BLTCON0: use D only; minterm $f0: D = A
	move.w	#$0000,$dff042	; BLTCON1: nothing special
	move.w	#$ffff,$dff044	; BLTAFWM: first-word mask for A: all bits
	move.w	#$ffff,$dff046	; BLTALWM: last-word mask for A: all bits
	move.w	#$ff00,$dff074	; BLTADAT: A isn't read from memory: it's this
	move.l	#plane,$dff054	; BLTDPT: where D writes
	move.w	#0,$dff066	; BLTDMOD: nothing to skip at the end of a line
	move.w	#(256<<6)+20,$dff058	; BLTSIZE: 256 lines of 20 words. Go!
wait:
	btst	#6,$bfe001
	bne.s	wait
	rts

; waitblit: wait until the blitter has finished. Changes no registers.
waitblit:
	tst.w	$dff002		; one read first: some old chips need it
wbloop:
	btst	#6,$dff002	; DMACONR bit 14: blitter busy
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
	dc.w	$0182,$00c8	; COLOR01: teal
bplptr:
	dc.w	$00e0,$0000	; BPL1PTH
	dc.w	$00e2,$0000	; BPL1PTL
	dc.w	$ffff,$fffe

	SECTION	bitplane,BSS_C
plane:
	ds.b	PLANE
