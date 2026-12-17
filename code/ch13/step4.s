; From Zero to Demo - Chapter 13, step 4
; The theme with something to watch: the screen flashes on every kick drum,
; and four VU meters show the channels' volumes.

	INCLUDE	"ZERO:common/startup.s"

TICKS	= 6		; frames per row: a row is a sixteenth note
ROWS	= 16		; rows per pattern: one bar
; an instrument:
I_WAVE	= 0		; its wave...
I_LEN	= 4		; ...and length in words
I_VOL	= 6		; starting volume
I_DECAY	= 8		; volume lost per frame
I_SLIDE	= 10		; period change per frame (a falling kick drum)
I_FIXPER = 12		; a fixed period, or 0 to use the note's
I_ARP	= 14		; an arpeggio table, or 0
I_VIB	= 18		; vibrato depth, or 0
ISIZE	= 20
; a channel:
C_HW	= 0		; Paula's registers for it: $dff0a0, $dff0b0...
C_ORDER	= 4		; its order list
C_OPOS	= 8		; where we are in the order list
C_ROW	= 12		; the next row of its pattern
C_INS	= 16		; the instrument playing
C_NOTE	= 20		; the note playing, 0-33
C_PER	= 22		; its period
C_VOL	= 24		; its volume now
C_VIB	= 26		; its vibrato's step round the circle
CSIZE	= 28
; note names for the patterns: C_4 is C in octave 4, Cs4 is C sharp
___	= 0		; no new note on this row
C_3	= 1
Cs3	= 2
D_3	= 3
Ds3	= 4
E_3	= 5
F_3	= 6
Fs3	= 7
G_3	= 8
Gs3	= 9
A_3	= 10
As3	= 11
B_3	= 12
C_4	= 13
Cs4	= 14
D_4	= 15
Ds4	= 16
E_4	= 17
F_4	= 18
Fs4	= 19
G_4	= 20
Gs4	= 21
A_4	= 22
As4	= 23
B_4	= 24
C_5	= 25
Cs5	= 26
D_5	= 27
Ds5	= 28
E_5	= 29
F_5	= 30
Fs5	= 31
G_5	= 32
Gs5	= 33
A_5	= 34

main:
	bsr	makewaves
	bsr	makesine
	lea	screen,a0	; clear the screen
	move.w	#40*256/4-1,d7
clear:
	clr.l	(a0)+
	dbf	d7,clear
	move.l	#screen,d0
	move.w	d0,bplptr+6
	swap	d0
	move.w	d0,bplptr+2
	bsr	initplayer
	move.l	#copper,$dff080
	move.w	#0,$dff088
	move.w	#$8380,$dff096	; DMACON: DMAEN + BPLEN + COPEN
	bsr	startirq
frame:
	bsr	waitframe
	tst.w	beat		; did the player play a kick drum?
	beq.s	nobeat
	clr.w	beat
	move.w	#15,flash	; yes: flash
nobeat:
	move.w	flash,$dff180	; COLOR00: blue, as bright as the flash
	beq.s	dark
	subq.w	#1,flash	; fading a step a frame
dark:
	lea	vu,a1		; four VU meters: one bar per channel
	lea	screen+60*40,a0
	moveq	#4-1,d7
meter:
	move.w	(a1)+,d0	; the channel's volume, 0-64...
	mulu.w	#10,d0
	lsr.w	#6,d0		; ...as 0-10 longwords: up to 320 pixels
	moveq	#24-1,d6	; each bar is 24 lines tall
mline:
	move.l	a0,a2
	moveq	#10-1,d5
	move.w	d0,d4
mlong:
	moveq	#0,d3
	subq.w	#1,d4		; on for the first d0 longwords, then off
	bmi.s	moff
	moveq	#-1,d3
moff:
	move.l	d3,(a2)+
	dbf	d5,mlong
	add.w	#40,a0
	dbf	d6,mline
	add.w	#16*40,a0	; a gap of 16 lines to the next bar
	dbf	d7,meter
	btst	#6,$bfe001
	bne	frame
	bsr	stopirq
	move.w	#$000f,$dff096	; all sound off
	rts

vblank:
	bsr	player
	rts

; ---- the interrupt ----
; getvbr: d0 = the 68020's vector base register (0 on a 68000). Changes a5, a6.
getvbr:
	moveq	#0,d0
	move.l	4.w,a6
	btst	#0,297(a6)	; AttnFlags: a 68010 or better?
	beq.s	gvdone
	lea	readvbr(pc),a5
	jsr	-30(a6)		; Supervisor(): run readvbr in supervisor mode
gvdone:
	rts
readvbr:
	movec	vbr,d0		; only allowed in supervisor mode
	rte

; startirq: put our handler in the level 3 vector and switch on the vertical
; blank interrupt. Changes d0, a0, a5, a6.
startirq:
	bsr	getvbr
	move.l	d0,a0
	move.l	$6c(a0),oldirq	; remember the old level 3 handler
	move.l	#level3,$6c(a0)	; ours instead
	move.w	#$c020,$dff09a	; INTENA: SET + INTEN + VERTB
	rts

; stopirq: switch the interrupt off and put the old handler back.
stopirq:
	move.w	#$0020,$dff09a	; INTENA: VERTB off
	bsr	getvbr
	move.l	d0,a0
	move.l	oldirq,$6c(a0)
	rts

oldirq:	dc.l	0

; level3: runs at the start of every frame, whatever main is doing.
level3:
	movem.l	d0-d7/a0-a6,-(sp)	; an interrupt must change nothing
	move.w	$dff01e,d0	; INTREQR: why are we here?
	btst	#5,d0		; VERTB: the vertical blank?
	beq.s	l3done
	bsr	vblank
	move.w	#$0020,$dff09c	; INTREQ: done with it (twice: some
	move.w	#$0020,$dff09c	;   fast CPUs need that)
l3done:
	movem.l	(sp)+,d0-d7/a0-a6
	rte

; ---- the player ----
; initplayer: set up the four channels and start Paula. Changes d0, d7, a0, a2.
initplayer:
	lea	chans,a2
	moveq	#4-1,d7
ipchan:
	move.l	C_ORDER(a2),a0
	move.l	a0,C_OPOS(a2)	; the start of the order list...
	move.l	(a0),C_ROW(a2)	; ...and of its first pattern
	clr.w	C_VOL(a2)
	move.l	#instruments,C_INS(a2)	; any instrument, until the first note
	move.l	C_HW(a2),a0
	move.l	#square,(a0)	; something harmless to play, silently
	move.w	#16,4(a0)
	move.w	#0,8(a0)
	add.w	#CSIZE,a2
	dbf	d7,ipchan
	move.w	#1,tick
	move.w	#$820f,$dff096	; all four channels on
	rts

; player: call once a frame. Every TICKS frames, read a row; every frame,
; update the envelopes and effects. Changes d0-d7, a0-a3.
player:
	subq.w	#1,tick
	bne.s	plupdate
	move.w	#TICKS,tick
	bsr	readrow
plupdate:
	addq.w	#1,arpstep	; the arpeggio steps through 0, 1, 2
	cmp.w	#3,arpstep
	bne.s	plarp
	clr.w	arpstep
plarp:
	lea	chans,a2
	lea	vu,a3
	moveq	#4-1,d7
plchan:
	bsr	update
	add.w	#CSIZE,a2
	dbf	d7,plchan
	rts

; readrow: read the next row of every channel's pattern, start any notes,
; and move on to the next patterns at the end of a bar.
readrow:
	lea	chans,a2
	moveq	#4-1,d7
rrchan:
	move.l	C_ROW(a2),a0
	moveq	#0,d0
	move.b	(a0)+,d0	; the note: 0 = nothing new
	moveq	#0,d1
	move.b	(a0)+,d1	; the instrument
	move.l	a0,C_ROW(a2)
	tst.b	d0
	beq.s	rrnext
	bsr	trigger
rrnext:
	add.w	#CSIZE,a2
	dbf	d7,rrchan
	addq.w	#1,rownum
	cmp.w	#ROWS,rownum	; the end of the bar?
	bne.s	rrdone
	clr.w	rownum
	lea	chans,a2	; every channel: its next pattern
	moveq	#4-1,d7
rrorder:
	move.l	C_OPOS(a2),a0
	addq.l	#4,a0
	tst.l	(a0)		; 0: the end of the song...
	bne.s	rrpat
	move.l	C_ORDER(a2),a0	; ...so from the top
rrpat:
	move.l	a0,C_OPOS(a2)
	move.l	(a0),C_ROW(a2)
	add.w	#CSIZE,a2
	dbf	d7,rrorder
rrdone:
	rts

; trigger: start note d0 (1-34) with instrument d1 (1-...) on channel a2.
trigger:
	subq.w	#1,d0
	move.w	d0,C_NOTE(a2)
	cmp.w	#KICK,d1	; a kick drum: tell the effects
	bne.s	trnokick
	move.w	#1,beat
trnokick:
	subq.w	#1,d1
	mulu.w	#ISIZE,d1
	lea	instruments,a1
	add.w	d1,a1
	move.l	a1,C_INS(a2)
	move.l	C_HW(a2),a0
	move.l	I_WAVE(a1),(a0)	; AUDxLC
	move.w	I_LEN(a1),4(a0)	; AUDxLEN
	move.w	I_FIXPER(a1),d1	; a fixed period...
	bne.s	trper
	add.w	d0,d0		; ...or the note's
	lea	periods,a0
	move.w	(a0,d0.w),d1
trper:
	move.w	d1,C_PER(a2)
	move.w	I_VOL(a1),C_VOL(a2)
	clr.w	C_VIB(a2)
	rts

; update: one frame of channel a2: period (with slide, arpeggio and vibrato)
; and volume. Writes the volume to (a3)+ for VU meters.
update:
	move.l	C_INS(a2),a1
	move.l	C_HW(a2),a0
	move.w	C_VOL(a2),d0
	move.w	d0,8(a0)	; AUDxVOL
	move.w	d0,(a3)+	; for the VU meters
	sub.w	I_DECAY(a1),d0	; the envelope
	bpl.s	upvol
	moveq	#0,d0
upvol:
	move.w	d0,C_VOL(a2)
	move.w	C_PER(a2),d1
	add.w	I_SLIDE(a1),d1	; slide: the kick's falling pitch
	move.w	d1,C_PER(a2)
	move.l	I_ARP(a1),d2	; an arpeggio?
	beq.s	upnoarp
	move.l	d2,a1
	move.w	arpstep,d2
	move.b	(a1,d2.w),d2	; 0, then 3 or 4, then 7 semitones up
	ext.w	d2
	add.w	C_NOTE(a2),d2
	add.w	d2,d2
	lea	periods,a1
	move.w	(a1,d2.w),d1
	move.l	C_INS(a2),a1
upnoarp:
	move.w	I_VIB(a1),d2	; vibrato?
	beq.s	upnovib
	move.w	C_VIB(a2),d3
	add.w	d3,d3
	lea	sine,a1
	move.w	(a1,d3.w),d3	; sin...
	muls.w	d2,d3		; ...times the depth
	moveq	#14,d2
	asr.l	d2,d3
	add.w	d3,d1
	move.w	C_VIB(a2),d3
	add.w	#VIBSPEED,d3
	and.w	#255,d3
	move.w	d3,C_VIB(a2)
upnovib:
	move.w	d1,6(a0)	; AUDxPER
	rts

tick:		dc.w	1
rownum:		dc.w	0	; the row in the bar: 0-15
arpstep:	dc.w	0
beat:		dc.w	0	; set to 1 by every kick drum
vu:		dc.w	0,0,0,0	; each channel's volume, every frame
flash:		dc.w	0

VIBSPEED = 20		; vibrato: steps round the circle per frame
; the instruments: wave, length, volume, decay, slide, fixed period, arpeggio, vibrato
LEAD	= 1
BASS	= 2
KICK	= 3
HAT	= 4
MAJOR	= 5
MINOR	= 6
VLEAD	= 7
instruments:
	dc.l	triangle
	dc.w	16,64,2,0,0
	dc.l	0
	dc.w	0		; 1 LEAD: a soft triangle
	dc.l	square
	dc.w	16,64,4,0,0
	dc.l	0
	dc.w	0		; 2 BASS: a square, fading fast
	dc.l	square
	dc.w	16,64,6,60,250
	dc.l	0
	dc.w	0		; 3 KICK: a square, falling from period 250
	dc.l	noise
	dc.w	512,40,10,0,124
	dc.l	0
	dc.w	0		; 4 HAT: noise, very short
	dc.l	saw
	dc.w	16,40,1,0,0
	dc.l	major
	dc.w	0		; 5 MAJOR: a saw chord, slow fade
	dc.l	saw
	dc.w	16,40,1,0,0
	dc.l	minor
	dc.w	0		; 6 MINOR: the same, minor
	dc.l	triangle
	dc.w	16,64,1,0,0
	dc.l	0
	dc.w	4		; 7 VLEAD: the lead with vibrato
major:	dc.b	0,4,7		; arpeggios: semitones above the note
minor:	dc.b	0,3,7
	even

; ---- the song: patterns of one bar for each channel, and their order ----
mel1:
	dc.b	E_4,LEAD,  ___,0,  ___,0,  ___,0
	dc.b	G_4,LEAD,  ___,0,  ___,0,  ___,0
	dc.b	A_4,LEAD,  ___,0,  ___,0,  ___,0
	dc.b	G_4,LEAD,  ___,0,  ___,0,  ___,0
mel2:
	dc.b	E_4,LEAD,  ___,0,  ___,0,  ___,0
	dc.b	D_4,LEAD,  ___,0,  ___,0,  ___,0
	dc.b	C_4,LEAD,  ___,0,  ___,0,  ___,0
	dc.b	___,0,  ___,0,  ___,0,  ___,0
mel3:
	dc.b	D_4,LEAD,  ___,0,  ___,0,  ___,0
	dc.b	E_4,LEAD,  ___,0,  ___,0,  ___,0
	dc.b	G_4,LEAD,  ___,0,  ___,0,  ___,0
	dc.b	E_4,LEAD,  ___,0,  ___,0,  ___,0
mel4:
	dc.b	D_4,LEAD,  ___,0,  ___,0,  ___,0
	dc.b	___,0,  ___,0,  ___,0,  ___,0
	dc.b	___,0,  ___,0,  ___,0,  ___,0
	dc.b	___,0,  ___,0,  ___,0,  ___,0
mel5:
	dc.b	E_4,LEAD,  ___,0,  ___,0,  ___,0
	dc.b	G_4,LEAD,  ___,0,  ___,0,  ___,0
	dc.b	C_5,LEAD,  ___,0,  ___,0,  ___,0
	dc.b	B_4,LEAD,  ___,0,  ___,0,  ___,0
mel6:
	dc.b	A_4,LEAD,  ___,0,  ___,0,  ___,0
	dc.b	G_4,LEAD,  ___,0,  ___,0,  ___,0
	dc.b	E_4,LEAD,  ___,0,  ___,0,  ___,0
	dc.b	___,0,  ___,0,  ___,0,  ___,0
mel7:
	dc.b	D_4,LEAD,  ___,0,  ___,0,  ___,0
	dc.b	E_4,LEAD,  ___,0,  ___,0,  ___,0
	dc.b	G_4,LEAD,  ___,0,  ___,0,  ___,0
	dc.b	D_4,LEAD,  ___,0,  ___,0,  ___,0
mel8:
	dc.b	C_4,LEAD,  ___,0,  ___,0,  ___,0
	dc.b	___,0,  ___,0,  ___,0,  ___,0
	dc.b	___,0,  ___,0,  ___,0,  ___,0
	dc.b	___,0,  ___,0,  ___,0,  ___,0
mel9:
	dc.b	A_4,VLEAD,  ___,0,  ___,0,  ___,0
	dc.b	___,0,  ___,0,  ___,0,  ___,0
	dc.b	C_5,VLEAD,  ___,0,  ___,0,  ___,0
	dc.b	B_4,VLEAD,  ___,0,  ___,0,  ___,0
mel10:
	dc.b	A_4,VLEAD,  ___,0,  ___,0,  ___,0
	dc.b	G_4,VLEAD,  ___,0,  ___,0,  ___,0
	dc.b	F_4,VLEAD,  ___,0,  ___,0,  ___,0
	dc.b	___,0,  ___,0,  ___,0,  ___,0
mel11:
	dc.b	E_4,VLEAD,  ___,0,  ___,0,  ___,0
	dc.b	G_4,VLEAD,  ___,0,  ___,0,  ___,0
	dc.b	C_5,VLEAD,  ___,0,  ___,0,  ___,0
	dc.b	___,0,  ___,0,  ___,0,  ___,0
mel12:
	dc.b	B_4,VLEAD,  ___,0,  ___,0,  ___,0
	dc.b	A_4,VLEAD,  ___,0,  ___,0,  ___,0
	dc.b	G_4,VLEAD,  ___,0,  ___,0,  ___,0
	dc.b	D_4,VLEAD,  ___,0,  ___,0,  ___,0
bassC:
	dc.b	C_3,BASS,  ___,0,  ___,0,  ___,0
	dc.b	C_3,BASS,  ___,0,  ___,0,  ___,0
	dc.b	C_3,BASS,  ___,0,  ___,0,  ___,0
	dc.b	C_3,BASS,  ___,0,  ___,0,  ___,0
bassF:
	dc.b	F_3,BASS,  ___,0,  ___,0,  ___,0
	dc.b	F_3,BASS,  ___,0,  ___,0,  ___,0
	dc.b	F_3,BASS,  ___,0,  ___,0,  ___,0
	dc.b	F_3,BASS,  ___,0,  ___,0,  ___,0
bassG:
	dc.b	G_3,BASS,  ___,0,  ___,0,  ___,0
	dc.b	G_3,BASS,  ___,0,  ___,0,  ___,0
	dc.b	G_3,BASS,  ___,0,  ___,0,  ___,0
	dc.b	G_3,BASS,  ___,0,  ___,0,  ___,0
bassA:
	dc.b	A_3,BASS,  ___,0,  ___,0,  ___,0
	dc.b	A_3,BASS,  ___,0,  ___,0,  ___,0
	dc.b	A_3,BASS,  ___,0,  ___,0,  ___,0
	dc.b	A_3,BASS,  ___,0,  ___,0,  ___,0
chordC:
	dc.b	C_4,MAJOR,  ___,0,  ___,0,  ___,0
	dc.b	___,0,  ___,0,  ___,0,  ___,0
	dc.b	___,0,  ___,0,  ___,0,  ___,0
	dc.b	___,0,  ___,0,  ___,0,  ___,0
chordF:
	dc.b	F_4,MAJOR,  ___,0,  ___,0,  ___,0
	dc.b	___,0,  ___,0,  ___,0,  ___,0
	dc.b	___,0,  ___,0,  ___,0,  ___,0
	dc.b	___,0,  ___,0,  ___,0,  ___,0
chordG:
	dc.b	G_4,MAJOR,  ___,0,  ___,0,  ___,0
	dc.b	___,0,  ___,0,  ___,0,  ___,0
	dc.b	___,0,  ___,0,  ___,0,  ___,0
	dc.b	___,0,  ___,0,  ___,0,  ___,0
chordAm:
	dc.b	A_4,MINOR,  ___,0,  ___,0,  ___,0
	dc.b	___,0,  ___,0,  ___,0,  ___,0
	dc.b	___,0,  ___,0,  ___,0,  ___,0
	dc.b	___,0,  ___,0,  ___,0,  ___,0
drums:
	dc.b	C_4,KICK,  ___,0,  C_4,HAT,  ___,0
	dc.b	C_4,HAT,  ___,0,  C_4,HAT,  ___,0
	dc.b	C_4,KICK,  ___,0,  C_4,HAT,  ___,0
	dc.b	C_4,KICK,  ___,0,  C_4,HAT,  ___,0
drumfill:
	dc.b	C_4,KICK,  ___,0,  C_4,HAT,  ___,0
	dc.b	C_4,HAT,  ___,0,  C_4,HAT,  ___,0
	dc.b	C_4,KICK,  ___,0,  C_4,HAT,  ___,0
	dc.b	C_4,KICK,  C_4,HAT,  C_4,KICK,  C_4,HAT

; the order lists: one pattern per bar, 0 = back to the start
order0:	dc.l	mel1,mel2,mel3,mel4,mel5,mel6,mel7,mel8,mel9,mel10,mel11,mel12,0
order1:	dc.l	bassC,bassF,bassG,bassG,bassC,bassA,bassG,bassC,bassA,bassF,bassC,bassG,0
order2:	dc.l	chordC,chordF,chordG,chordG,chordC,chordAm,chordG,chordC,chordAm,chordF,chordC,chordG,0
order3:	dc.l	drums,drums,drums,drums,drums,drums,drums,drums,drums,drums,drums,drumfill,0

chans:			; the four channels: Paula's registers, order list
	dc.l	$dff0a0,order0
	ds.b	CSIZE-8
	dc.l	$dff0b0,order1
	ds.b	CSIZE-8
	dc.l	$dff0c0,order2
	ds.b	CSIZE-8
	dc.l	$dff0d0,order3
	ds.b	CSIZE-8

periods:		; C-3 to A-5, for a 32-byte wave: 3546895 / (frequency * 32)
	dc.w	847,800,755,713,673,635,599,566,534,504,476,449
	dc.w	424,400,377,356,336,317,300,283,267,252,238,224
	dc.w	212,200,189,178,168,159,150,141,133,126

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
	dc.w	$0100,$1200	; BPLCON0: 1 bitplane
	dc.w	$0102,$0000
	dc.w	$0104,$0000
	dc.w	$0108,$0000
	dc.w	$01fc,$0000
bplptr:
	dc.w	$00e0,$0000	; BPL1PTH
	dc.w	$00e2,$0000	; BPL1PTL
	dc.w	$6407,$fffe
	dc.w	$0182,$0fa0	; channel 0: melody
	dc.w	$8c07,$fffe
	dc.w	$0182,$0f42	; channel 1: bass
	dc.w	$b407,$fffe
	dc.w	$0182,$04cf	; channel 2: chords
	dc.w	$dc07,$fffe
	dc.w	$0182,$0fff	; channel 3: drums
	dc.w	$ffff,$fffe

	SECTION	chipdata,BSS_C
square:
	ds.b	32
saw:
	ds.b	32
triangle:
	ds.b	32
noise:
	ds.b	1024
screen:
	ds.b	40*256

	SECTION	tables,BSS
sine:	ds.w	256
