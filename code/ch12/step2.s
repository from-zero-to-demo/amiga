; From Zero to Demo - Chapter 12, step 2
; Four sounds made in code: square, saw, triangle and noise. Each plays
; for a second, and is drawn while it plays.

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
	bsr	makewaves
	move.w	#$0013,$dff180
	move.w	#64,$dff0a8	; AUD0VOL: full volume
	move.l	#copper,$dff080
	move.w	#0,$dff088
	move.w	#$8380,$dff096	; DMACON: DMAEN + BPLEN + COPEN
	moveq	#0,d6		; d6 = which sound: 0-3
next:
	lea	sounds,a2
	move.w	d6,d0
	mulu.w	#8,d0		; 8 bytes for each sound in the table
	add.w	d0,a2
	move.l	(a2)+,a0	; the sound's address,
	move.l	a0,$dff0a0	; AUD0LC
	move.w	(a2)+,$dff0a4	; its length in words: AUD0LEN
	move.w	(a2)+,$dff0a6	; and the period to play it at: AUD0PER
	move.w	#$8201,$dff096	; AUD0EN on (it stays on if it already was)
	bsr	drawwave
	moveq	#50-1,d7	; a second: 50 frames
second:
	bsr	waitframe
	btst	#6,$bfe001
	beq.s	done
	dbf	d7,second
	addq.w	#1,d6
	and.w	#3,d6
	bra.s	next
done:
	move.w	#$0001,$dff096	; silence
	rts

sounds:			; address, length in words, period
	dc.l	square
	dc.w	16,252		; 440 times a second: the note A
	dc.l	saw
	dc.w	16,252
	dc.l	triangle
	dc.w	16,252
	dc.l	noise
	dc.w	512,160		; noise: 1024 random bytes, 22,000 a second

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

; makewaves: make four waves of 32 bytes (square, saw, triangle) and
; 1024 bytes of noise. Changes d0, d1, d7, a0.
makewaves:
	lea	square,a0
	moveq	#32-1,d7
mwsquare:
	moveq	#100,d0		; the first 16 bytes high...
	cmp.w	#16,d7
	bge.s	mwsq
	moveq	#-100,d0	; ...the last 16 low
mwsq:
	move.b	d0,(a0)+
	dbf	d7,mwsquare
	lea	saw,a0		; a saw: up in 32 even steps, then a drop
	moveq	#-128,d0
	moveq	#32-1,d7
mwsaw:
	move.b	d0,(a0)+
	addq.b	#8,d0
	dbf	d7,mwsaw
	lea	triangle,a0	; a triangle: up in 16 steps, down in 16
	moveq	#-128,d0
	moveq	#16-1,d7
mwup:
	move.b	d0,(a0)+
	add.b	#16,d0
	dbf	d7,mwup
	moveq	#16-1,d7
mwdown:
	sub.b	#16,d0
	move.b	d0,(a0)+
	dbf	d7,mwdown
	lea	noise,a0	; noise: random bytes from Chapter 6's LFSR
	move.w	#1024-1,d7
	move.w	#$ace1,d0
mwnoise:
	moveq	#8-1,d1		; 8 steps of the LFSR for each byte
mwstep:
	lsr.w	#1,d0
	bcc.s	mwskip
	eor.w	#$b400,d0
mwskip:
	dbf	d1,mwstep
	move.b	d0,(a0)+
	dbf	d7,mwnoise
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
square:
	ds.b	32
saw:
	ds.b	32
triangle:
	ds.b	32
noise:
	ds.b	1024
