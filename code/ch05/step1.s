; From Zero to Demo - Chapter 5, step 1
; One bitplane: 320 x 256 pixels, one bit each. Fill it with a pattern.

	INCLUDE	"ZERO:common/startup.s"

PLANE	= 40*256		; bytes in one bitplane: 40 per line, 256 lines

main:
	lea	plane,a0
	move.w	#PLANE-1,d7
fill:
	move.b	#$f0,(a0)+	; %11110000: 4 pixels on, 4 off
	dbf	d7,fill

	move.l	#plane,d0	; tell the copper where the bitplane is:
	move.w	d0,bplptr+6	; the low word...
	swap	d0
	move.w	d0,bplptr+2	; ...and the high word

	move.l	#copper,$dff080	; COP1LC
	move.w	#0,$dff088	; COPJMP1
	move.w	#$8380,$dff096	; DMACON: set DMAEN + BPLEN + COPEN
wait:
	btst	#6,$bfe001
	bne.s	wait
	rts

	SECTION	copperlist,DATA_C
copper:
	dc.w	$008e,$2c81	; DIWSTRT: the picture starts at line $2c
	dc.w	$0090,$2cc1	; DIWSTOP: ...and ends at line $12c
	dc.w	$0092,$0038	; DDFSTRT: when to start fetching each line
	dc.w	$0094,$00d0	; DDFSTOP: ...and when to stop
	dc.w	$0100,$1200	; BPLCON0: 1 bitplane, colour on
	dc.w	$0102,$0000	; BPLCON1: no scrolling
	dc.w	$0104,$0000	; BPLCON2
	dc.w	$0108,$0000	; BPL1MOD: modulo 0
	dc.w	$010a,$0000	; BPL2MOD
	dc.w	$01fc,$0000	; FMODE: plain fetches, as on an A500
	dc.w	$0180,$0000	; COLOR00: bits that are 0 are black
	dc.w	$0182,$0fff	; COLOR01: bits that are 1 are white
bplptr:
	dc.w	$00e0,$0000	; BPL1PTH: high word of the bitplane's address
	dc.w	$00e2,$0000	; BPL1PTL: low word (main fills both in)
	dc.w	$ffff,$fffe

	SECTION	bitplane,BSS_C
plane:
	ds.b	PLANE
