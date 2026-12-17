; From Zero to Demo - Chapter 12, step 3
; Notes: a scale, up and down, from a table of periods. Each note starts
; at full volume and fades: a volume envelope, one step a frame.

	INCLUDE	"ZERO:common/startup.s"

NOTELEN	= 15		; frames per note
DECAY	= 3		; volume lost per frame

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
	lea	triangle,a0
	bsr	drawwave
	move.l	#triangle,$dff0a0	; AUD0LC
	move.w	#16,$dff0a4	; AUD0LEN
	move.w	#0,$dff0a8	; AUD0VOL: silent until the first note
	move.l	#copper,$dff080
	move.w	#0,$dff088
	move.w	#$8380,$dff096	; DMACON: DMAEN + BPLEN + COPEN
	move.w	#$8201,$dff096	; AUD0EN on
	lea	scale,a2
	moveq	#1,d6		; d6 = frames left of this note
	moveq	#0,d5		; d5 = the volume
frame:
	bsr	waitframe
	subq.w	#1,d6		; time for the next note?
	bne.s	fade
	move.b	(a2)+,d0	; the next note of the scale
	bpl.s	play
	lea	scale,a2	; -1: start again
	move.b	(a2)+,d0
play:
	ext.w	d0
	add.w	d0,d0
	lea	periods,a0
	move.w	(a0,d0.w),$dff0a6	; AUD0PER: the note's period
	moveq	#64,d5		; full volume
	moveq	#NOTELEN,d6
fade:
	move.w	d5,$dff0a8	; AUD0VOL
	move.w	d5,d0		; the screen glows with the volume
	lsr.w	#2,d0		; 0-16...
	cmp.w	#15,d0
	ble.s	glow
	moveq	#15,d0		; ...at most 15
glow:
	move.w	d0,$dff180	; COLOR00: a shade of blue
	sub.w	#DECAY,d5
	bpl.s	loud
	moveq	#0,d5
loud:
	btst	#6,$bfe001
	bne.s	frame
	move.w	#$0001,$dff096
	rts

scale:			; C major, up and down: semitones from C4
	dc.b	0,2,4,5,7,9,11,12,11,9,7,5,4,2,-1
	even

periods:		; C4 to A5, for a 32-byte wave: 3546895 / (frequency * 32)
	dc.w	424,400,377,356,336,317	; C4 C#4 D4 D#4 E4 F4
	dc.w	300,283,267,252,238,224	; F#4 G4 G#4 A4 A#4 B4
	dc.w	212,200,189,178,168,159	; C5 C#5 D5 D#5 E5 F5
	dc.w	150,141,133,126	; F#5 G5 G#5 A5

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
