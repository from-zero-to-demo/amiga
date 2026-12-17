; From Zero to Demo - Chapter 12, step 1
; Our first sound: a square wave, 440 times a second (the note A),
; played by Paula's channel 0. The wave is drawn on the screen too.

	INCLUDE	"ZERO:common/startup.s"

main:
	lea	screen,a0	; clear the screen
	move.w	#40*256/4-1,d7
clear:
	clr.l	(a0)+
	dbf	d7,clear
	move.l	#screen,d0
	move.w	d0,bplptr+6
	swap	d0
	move.w	d0,bplptr+2
	lea	wave,a0		; make the wave: 16 bytes high, 16 bytes low
	moveq	#16-1,d7
high:
	move.b	#100,(a0)+
	dbf	d7,high
	moveq	#16-1,d7
low:
	move.b	#-100,(a0)+
	dbf	d7,low
	lea	wave,a0
	bsr	drawwave
	move.w	#$0013,$dff180	; colour 0: navy
	move.l	#wave,$dff0a0	; AUD0LC: where the wave is
	move.w	#16,$dff0a4	; AUD0LEN: its length in words
	move.w	#252,$dff0a6	; AUD0PER: 3546895 / (252 * 32) = 440 times a second
	move.w	#64,$dff0a8	; AUD0VOL: full volume (0-64)
	move.l	#copper,$dff080
	move.w	#0,$dff088
	move.w	#$8380,$dff096	; DMACON: DMAEN + BPLEN + COPEN
	move.w	#$8201,$dff096	; DMACON: DMAEN + AUD0EN: play!
wait:
	btst	#6,$bfe001
	bne.s	wait
	move.w	#$0001,$dff096	; AUD0EN off: silence
	rts

; drawwave: clear the screen and draw the 32-byte wave at a0 as a graph, twice
; round: 4 pixels per sample, 1 pixel up for every 2 of the sample.
; Changes d0-d3, d7, a1.
drawwave:
	lea	screen+(128-66)*40,a1	; clear the graph's lines
	move.w	#132*40/4-1,d7
dwclear:
	clr.l	(a1)+
	dbf	d7,dwclear
	moveq	#0,d3		; d3 = x on the graph: 0-255
dwdot:
	move.w	d3,d0
	lsr.w	#2,d0		; 4 pixels per sample...
	and.w	#31,d0		; ...and round the 32 bytes again
	move.b	(a0,d0.w),d1	; the sample: -128 to 127
	ext.w	d1		; as a word, keeping the sign
	asr.w	#1,d1		; half size: -64 to 63
	neg.w	d1		; up is minus on the screen
	add.w	#128,d1		; y
	move.w	d3,d0
	add.w	#32,d0		; x
	mulu.w	#40,d1
	move.w	d0,d2
	lsr.w	#3,d2
	add.w	d2,d1
	not.w	d0
	lea	screen,a1
	bset	d0,(a1,d1.l)
	addq.w	#1,d3
	cmp.w	#256,d3
	bne.s	dwdot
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
	dc.w	$01fc,$0000
	dc.w	$0182,$04cf	; colour 1: the wave
bplptr:
	dc.w	$00e0,$0000	; BPL1PTH
	dc.w	$00e2,$0000	; BPL1PTL
	dc.w	$ffff,$fffe

	SECTION	chipdata,BSS_C
screen:
	ds.b	40*256
wave:
	ds.b	32		; Paula reads sounds from chip RAM, like everything else
