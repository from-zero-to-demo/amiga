; From Zero to Demo - Chapter 12, exercise 1 (one possible answer)
; Step 4 plus drums: a kick drum on channel 2 (a square whose pitch falls)
; and a hi-hat on channel 3 (noise that dies away fast).

	INCLUDE	"ZERO:common/startup.s"

EIGHTH	= 12		; frames per eighth note
REST	= -2
END	= -1
; one voice:
V_CHAN	= 0		; its Paula channel's registers
V_START	= 4		; the start of its tune
V_PTR	= 8		; the next note
V_COUNT	= 12		; frames left of this note
V_VOL	= 14		; its volume now
V_DECAY	= 16		; volume lost per frame
V_OCTAVE = 18		; 0, or 1 for an octave lower
KICK	= 1		; drum pattern bits
HAT	= 2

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
	move.w	#$0013,$dff180
	move.l	#triangle,$dff0a0	; channel 0: the melody, a triangle
	move.w	#16,$dff0a4
	move.w	#0,$dff0a8
	move.l	#square,$dff0b0	; channel 1: the bass, a square
	move.w	#16,$dff0b4
	move.w	#0,$dff0b8
	move.l	#square,$dff0c0	; channel 2: the kick drum
	move.w	#16,$dff0c4
	move.w	#0,$dff0c8
	move.l	#noise,$dff0d0	; channel 3: the hi-hat
	move.w	#512,$dff0d4
	move.w	#124,$dff0d6	; noise as fast as Paula goes
	move.w	#0,$dff0d8
	move.l	#copper,$dff080
	move.w	#0,$dff088
	move.w	#$8380,$dff096	; DMACON: DMAEN + BPLEN + COPEN
	move.w	#$820f,$dff096	; all four channels on
frame:
	bsr	waitframe
	lea	voice0,a3
	bsr	voice
	lea	voice1,a3
	bsr	voice
	bsr	drums
	btst	#6,$bfe001
	bne.s	frame
	move.w	#$000f,$dff096	; all channels off
	rts

; drums: every eighth, read the pattern and start the drums it asks for;
; every frame, bend the kick's pitch down and fade both. Changes d0, a0.
drums:
	subq.w	#1,drumcount
	bne.s	drplay
	move.w	#EIGHTH,drumcount
	move.l	drumptr,a0
	move.b	(a0)+,d0
	bpl.s	drstep
	lea	pattern,a0	; -1: the pattern again
	move.b	(a0)+,d0
drstep:
	move.l	a0,drumptr
	btst	#0,d0		; KICK?
	beq.s	drnokick
	move.w	#KICKPER,kickper	; start high...
	move.w	#64,kickvol
drnokick:
	btst	#1,d0		; HAT?
	beq.s	drplay
	move.w	#40,hatvol
drplay:
	move.w	kickper,$dff0c6	; AUD2PER
	move.w	kickvol,$dff0c8	; AUD2VOL
	move.w	hatvol,$dff0d8	; AUD3VOL
	add.w	#KICKBEND,kickper	; ...and fall: a longer period is a lower note
	subq.w	#6,kickvol
	bpl.s	drkick
	clr.w	kickvol
drkick:
	sub.w	#10,hatvol
	bpl.s	drhat
	clr.w	hatvol
drhat:
	rts

KICKPER	= 250
KICKBEND = 60
drumcount:	dc.w	1
drumptr:	dc.l	pattern
kickper:	dc.w	KICKPER
kickvol:	dc.w	0
hatvol:		dc.w	0
pattern:		; one bar of eighths
	dc.b	KICK+HAT, HAT, HAT, HAT, KICK+HAT, HAT, KICK+HAT, HAT, -1
	even

voice0:	dc.l	$dff0a0,melody,melody
	dc.w	1,0,2,0		; count, volume, decay, octave
voice1:	dc.l	$dff0b0,bass,bass
	dc.w	1,0,4,1		; the bass fades faster, an octave down

; voice: run one voice for one frame. a3 = its V_ structure.
; Changes d0, d1, a0, a1.
voice:
	move.l	V_CHAN(a3),a1	; a1 = its Paula channel: $dff0a0, $dff0b0...
	subq.w	#1,V_COUNT(a3)	; time for the next note?
	bne.s	vfade
	move.l	V_PTR(a3),a0
	move.b	(a0)+,d0	; the note...
	cmp.b	#END,d0
	bne.s	vnote
	move.l	V_START(a3),a0	; END: back to the start of the tune
	move.b	(a0)+,d0
vnote:
	moveq	#0,d1
	move.b	(a0)+,d1	; ...and how many eighths it lasts
	move.l	a0,V_PTR(a3)
	mulu.w	#EIGHTH,d1
	move.w	d1,V_COUNT(a3)
	cmp.b	#REST,d0
	bne.s	vplay
	clr.w	V_VOL(a3)	; a rest: silence
	bra.s	vfade
vplay:
	ext.w	d0
	add.w	d0,d0
	lea	periods,a0
	move.w	(a0,d0.w),d0
	move.w	V_OCTAVE(a3),d1
	lsl.w	d1,d0		; a longer period for a lower octave
	move.w	d0,6(a1)	; AUDxPER
	move.w	#64,V_VOL(a3)	; full volume
vfade:
	move.w	V_VOL(a3),d0
	move.w	d0,8(a1)	; AUDxVOL
	sub.w	V_DECAY(a3),d0
	bpl.s	vloud
	moveq	#0,d0
vloud:
	move.w	d0,V_VOL(a3)
	rts

melody:			; note (semitones from C4), length in eighths: 8 bars
	dc.b	4,2, 7,2, 9,2, 7,2
	dc.b	4,2, 2,2, 0,4
	dc.b	2,2, 4,2, 7,2, 4,2
	dc.b	2,6, REST,2
	dc.b	4,2, 7,2, 12,2, 11,2
	dc.b	9,2, 7,2, 4,4
	dc.b	2,2, 4,2, 7,2, 2,2
	dc.b	0,6, REST,2
	dc.b	END
bass:			; the root of each bar, four times, an octave down
	dc.b	0,2, 0,2, 0,2, 0,2
	dc.b	5,2, 5,2, 5,2, 5,2
	dc.b	7,2, 7,2, 7,2, 7,2
	dc.b	7,2, 7,2, 7,2, 7,2
	dc.b	0,2, 0,2, 0,2, 0,2
	dc.b	9,2, 9,2, 9,2, 9,2
	dc.b	7,2, 7,2, 7,2, 7,2
	dc.b	0,2, 0,2, 0,2, 0,2
	dc.b	END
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
