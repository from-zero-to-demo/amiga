; From Zero to Demo - Chapter 13, exercise 2 (one possible answer)
; Chapter 11's screen with the theme playing: on every kick drum the copper
; bars jump forward on their wave.

	INCLUDE	"ZERO:common/startup.s"

PLANE	= 40*256
LOGOTOP	= 40
LOGOROWS = 10
SLINE	= 42		; the strip: 20 words, plus the hidden one
SPEED	= 2
LASTMASK = $3fff
NCHARS	= 59
WAVEAMP	= 32		; the wave goes 32 lines up and down
WAVESTEP = 2		; steps round the circle from one column to the next
WAVESPEED = 4		; steps per frame
WAVEMID	= 180
NBARS	= 4
BARH	= 15		; each bar is 15 lines tall
BARMID	= 120
BARAMP	= 100
BARGAP	= 20
BARSPEED = 2
BEATJUMP = 24		; how far the bars jump on a kick drum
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
	move.w	#$8240,$dff096	; blitter on, for the clears
	bsr	waitblit
	move.w	#$0100,$dff040	; clear the logo's planes and both scroller planes
	move.w	#$0000,$dff042
	move.l	#logoplanes,$dff054
	move.w	#0,$dff066
	move.w	#(512<<6)+20,$dff058	; the logo's two planes...
	bsr	waitblit
	move.l	#screen1,$dff054
	move.w	#(512<<6)+20,$dff058	; ...and the scroller's two
	bsr	waitblit
	move.l	#strip,$dff054
	move.w	#(16<<6)+SLINE/2,$dff058
	bsr	waitblit
	bsr	makesine
	bsr	makebig
	bsr	makebarlist
	bsr	makewaves
	bsr	initplayer
	lea	logo,a0		; the logo (Chapter 5) in planes 1 and 2
	lea	logoplanes+LOGOTOP*40,a1
	moveq	#LOGOROWS-1,d7
row:
	moveq	#40-1,d6
char:
	move.b	(a0)+,d0
	sub.b	#'0',d0
	ble.s	next
	move.l	a1,a2
	moveq	#8-1,d5
block:
	btst	#0,d0
	beq.s	no1
	move.b	#$ff,(a2)
no1:
	btst	#1,d0
	beq.s	no2
	move.b	#$ff,PLANE(a2)
no2:
	add.w	#40,a2
	dbf	d5,block
next:
	addq.l	#1,a1
	dbf	d6,char
	add.w	#7*40,a1
	dbf	d7,row
	move.l	#logoplanes,d0
	move.w	d0,bplptr+6
	swap	d0
	move.w	d0,bplptr+2
	move.l	#logoplanes+PLANE,d0
	move.w	d0,bplptr+14
	swap	d0
	move.w	d0,bplptr+10
	move.l	#screen1,d0
	bsr	show
	move.l	#copper,$dff080
	move.w	#0,$dff088
	move.w	#$83c0,$dff096	; DMACON: DMAEN + BPLEN + COPEN + BLTEN
	bsr	startirq		; and the music

frame:
	bsr	waitframe
	move.l	drawing,d0	; show what we drew last frame
	bsr	show
	move.l	showing,d1
	move.l	d0,showing
	move.l	d1,drawing
	tst.w	beat		; a kick drum since last frame?
	beq.s	nobeat
	clr.w	beat
	move.w	barphase,d0	; yes: the bars jump
	add.w	#BEATJUMP,d0
	and.w	#255,d0
	move.w	d0,barphase
nobeat:
	bsr	drawbars	; the copper bars, before the copper reaches them
	bsr	scrollstrip
	move.l	drawing,a0
	bsr	clearband
	move.l	drawing,a0
	bsr	sinecols
	btst	#6,$bfe001
	bne	frame
	bsr	waitblit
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

showing:	dc.l	screen1
drawing:	dc.l	screen2

; show: point plane 3 at the scroller plane d0. Changes d1.
show:
	move.l	d0,d1
	move.w	d1,bplptr+22
	swap	d1
	move.w	d1,bplptr+18
	rts

; drawbars: work out where the bars are and fill in barlist's colours.
; Changes d0-d7, a0-a3.
drawbars:
	lea	lines,a0	; clear the colour of every line
	move.w	#256/2-1,d7
dbclear:
	clr.l	(a0)+
	dbf	d7,dbclear
	lea	sine,a1
	lea	barcolours,a2
	move.w	barphase,d6	; d6 = this bar's step round the circle
	moveq	#NBARS-1,d7
dbbar:
	move.w	d6,d0
	add.w	d0,d0
	move.w	(a1,d0.w),d1	; sin, 16384 = 1.0...
	muls.w	#BARAMP,d1	; ...times the swing...
	moveq	#14,d0
	asr.l	d0,d1		; ...divided by 16384
	add.w	#BARMID,d1	; d1 = the bar's top line
	lea	lines,a3
	add.w	d1,d1
	add.w	d1,a3
	moveq	#BARH-1,d5
dbline:
	move.w	(a2)+,(a3)+	; this bar's colours, line by line
	dbf	d5,dbline
	add.w	#BARGAP,d6	; the next bar is further round the circle
	and.w	#255,d6
	dbf	d7,dbbar
	lea	lines,a0	; copy the colours into the copper list
	lea	barlist+6,a1	; (the colour word of the first MOVE)
	move.w	#256-1,d7
dbcopy:
	move.w	(a0)+,(a1)
	addq.l	#8,a1
	cmp.w	#256-212,d7	; just past line 211: skip the extra WAIT
	bne.s	dbnext
	addq.l	#4,a1
dbnext:
	dbf	d7,dbcopy
	move.w	barphase,d0	; next frame, start a little further round
	addq.w	#BARSPEED,d0
	and.w	#255,d0
	move.w	d0,barphase
	rts

barphase:	dc.w	0
barcolours:		; 15 lines per bar: dark, bright, dark
	dc.w	$0200,$0410,$0611,$0821,$0921,$0b22,$0d32,$0f32,$0d32,$0b22,$0921,$0821,$0611,$0410,$0200
	dc.w	$0020,$0141,$0162,$0282,$0292,$02b3,$03d4,$03f4,$03d4,$02b3,$0292,$0282,$0162,$0141,$0020
	dc.w	$0012,$0124,$0126,$0238,$0249,$024b,$035d,$036f,$035d,$024b,$0249,$0238,$0126,$0124,$0012
	dc.w	$0220,$0430,$0641,$0861,$0981,$0b92,$0da2,$0fc2,$0da2,$0b92,$0981,$0861,$0641,$0430,$0220

; makebarlist: write a WAIT and a COLOR00 move for each of the 256 lines
; into barlist. Line 212 is the 256th line of the frame: the copper needs a
; WAIT for the end of line 255 first. Changes d0, d7, a0.
makebarlist:
	lea	barlist,a0
	move.w	#$2c07,d0	; the first line's WAIT: line $2c, at the left
	move.w	#256-1,d7
mbl:
	cmp.w	#$0007,d0	; has the line number gone past 255?
	bne.s	mblwait
	move.l	#$ffdffffe,(a0)+	; yes: wait for the end of line 255
mblwait:
	move.w	d0,(a0)+	; WAIT for this line
	move.w	#$fffe,(a0)+
	move.w	#$0180,(a0)+	; MOVE to COLOR00...
	move.w	#$0000,(a0)+	; ...the colour, filled in every frame
	add.w	#$0100,d0	; the next line
	dbf	d7,mbl
	move.l	#$fffffffe,(a0)+	; the end of the copper list
	rts

; sinecols: copy the strip to the plane at a0 in 160 columns, 2 pixels
; wide, each at its own height on the wave. Changes d0-d7, a1-a4.
sinecols:
	move.l	a0,a4
	add.l	#WAVEMID*40,a4	; a4 = the wave's middle line, x = 0
	bsr	waitblit
	move.w	#$0bfa,$dff040	; A, C and D: D = A or C, so the columns add up
	move.w	#$0000,$dff042
	move.w	#SLINE-2,$dff064	; BLTAMOD: one word of each strip line
	move.w	#40-2,$dff060	; BLTCMOD
	move.w	#40-2,$dff066	; BLTDMOD
	lea	sine,a1
	lea	strip,a2	; a2 = the strip's word for this column
	move.w	wavephase,d6	; d6 = this column's step round the circle
	moveq	#0,d5		; d5 = the column: 0-159
scol:
	move.w	d6,d0
	add.w	d0,d0
	move.w	(a1,d0.w),d1	; sin...
	muls.w	#WAVEAMP,d1
	moveq	#14,d0
	asr.l	d0,d1		; ...times the height of the wave
	muls.w	#40,d1		; as a line offset
	move.w	d5,d0
	lsr.w	#3,d0		; 8 columns in a word
	add.w	d0,d0
	add.w	d0,d1
	lea	(a4,d1.l),a3	; a3 = where this column goes
	move.w	d5,d0
	and.w	#7,d0		; which 2 pixels of the word
	add.w	d0,d0
	move.w	#$c000,d2
	lsr.w	d0,d2		; the mask: 2 bits
	bsr	waitblit
	move.w	d2,$dff044	; BLTAFWM and BLTALWM: a one-word blit uses both
	move.w	d2,$dff046
	move.l	a2,$dff050	; A: the strip
	move.l	a3,$dff048	; C: the screen...
	move.l	a3,$dff054	; D: ...and back to it
	move.w	#(16<<6)+1,$dff058	; 16 lines, 1 word
	addq.w	#WAVESTEP,d6	; the next column, further round the circle
	and.w	#255,d6
	addq.w	#1,d5
	move.w	d5,d0
	and.w	#7,d0
	bne.s	scsame
	addq.l	#2,a2		; every 8 columns, the strip's next word
scsame:
	cmp.w	#160,d5
	bne.s	scol
	move.w	wavephase,d0	; next frame, the wave moves on
	addq.w	#WAVESPEED,d0
	and.w	#255,d0
	move.w	d0,wavephase
	rts

wavephase:	dc.w	0

; clearband: clear the lines the wave can reach, in the plane at a0.
; (One line more at each end: our sine goes a hair past 1.0.)
clearband:
	bsr	waitblit
	move.w	#$0100,$dff040	; D only: D = 0
	move.w	#$0000,$dff042
	move.l	a0,d0
	add.l	#(WAVEMID-WAVEAMP-1)*40,d0
	move.l	d0,$dff054
	move.w	#0,$dff066
	move.w	#((WAVEAMP*2+18)<<6)+20,$dff058
	rts

; scrollstrip: the Chapter 10 scroller, on a strip that isn't shown:
; shift it left SPEED pixels; every 16 pixels, a new letter in the hidden word.
scrollstrip:
	bsr	waitblit
	move.w	#(SPEED<<12)+$09f0,$dff040
	move.w	#$0002,$dff042	; descending
	move.w	#$ffff,$dff044
	move.w	#LASTMASK,$dff046
	move.l	#strip+16*SLINE-2,$dff050
	move.l	#strip+16*SLINE-2,$dff054
	move.w	#0,$dff064
	move.w	#0,$dff066
	move.w	#(16<<6)+SLINE/2,$dff058
	subq.w	#1,count
	bne.s	ssdone
	move.w	#16/SPEED,count
	move.l	textptr,a0
	moveq	#0,d0
	move.b	(a0)+,d0
	bne.s	sschar
	lea	message,a0
	move.b	(a0)+,d0
sschar:
	move.l	a0,textptr
	sub.w	#32,d0
	lsl.w	#5,d0
	lea	bigfont,a1
	add.w	d0,a1
	lea	strip+40,a2
	bsr	waitblit
	moveq	#16-1,d7
sscopy:
	move.w	(a1)+,(a2)
	add.w	#SLINE,a2
	dbf	d7,sscopy
ssdone:
	rts

count:		dc.w	1
textptr:	dc.l	message

; makebig: make the 16 x 16 font from the 8 x 8 one: every pixel becomes
; two pixels across, and every line is used twice. Changes d0, d1, d6, d7, a0, a1.
makebig:
	lea	font,a0
	lea	bigfont,a1
	move.w	#NCHARS*8-1,d7	; every line of every character
mkline:
	move.b	(a0)+,d0	; 8 pixels...
	moveq	#0,d1
	moveq	#8-1,d6
mkbit:
	lsl.w	#2,d1		; make room for two pixels
	add.b	d0,d0		; the leftmost pixel falls out into the carry
	bcc.s	mkoff
	addq.w	#3,d1		; it was on: two pixels on
mkoff:
	dbf	d6,mkbit
	move.w	d1,(a1)+	; ...become 16, on two lines
	move.w	d1,(a1)+
	dbf	d7,mkline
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

; waitblit: wait until the blitter has finished. Changes no registers.
waitblit:
	tst.w	$dff002
wbloop:
	btst	#6,$dff002
	bne.s	wbloop
	rts

message:
	dc.b	"HELLO AMIGA!   THIS IS FROM ZERO TO DEMO, CHAPTER 10.   "
	dc.b	"EVERY LETTER YOU SEE WAS DRAWN IN THE BOOK, ONE BYTE AT A TIME...   "
	dc.b	"GREETINGS TO EVERYONE WHO TYPED THIS IN!          ",0
	even

logo:
	dc.b	"........................................"
	dc.b	"..3333333..3333333..333333....33333....."
	dc.b	"...2222112.11222222.1122211..1122211...."
	dc.b	"......1122.112......112..112.112..112..."
	dc.b	".....1122..111111...11111122.112..112..."
	dc.b	"....1122...1122222..1121122..112..112..."
	dc.b	"...1122....112......112.11...112..112..."
	dc.b	"..1111111..1111111..112..11...1111122..."
	dc.b	"...2222222..2222222..22...22...22222...."
	dc.b	"........................................"
	even

font:			; 8 x 8: one byte per line, ASCII 32 (space) to 90 (Z)
	dc.b	$00,$00,$00,$00,$00,$00,$00,$00	; space
	dc.b	$18,$18,$18,$18,$18,$00,$18,$00	; !
	dc.b	$6c,$6c,$24,$00,$00,$00,$00,$00	; "
	dc.b	$6c,$fe,$6c,$6c,$fe,$6c,$00,$00	; #
	dc.b	$18,$7e,$c0,$7c,$03,$fc,$18,$00	; $
	dc.b	$c6,$cc,$18,$30,$60,$cc,$8c,$00	; %
	dc.b	$38,$6c,$38,$76,$dc,$cc,$76,$00	; &
	dc.b	$18,$18,$30,$00,$00,$00,$00,$00	; '
	dc.b	$0c,$18,$30,$30,$30,$18,$0c,$00	; (
	dc.b	$30,$18,$0c,$0c,$0c,$18,$30,$00	; )
	dc.b	$00,$66,$3c,$ff,$3c,$66,$00,$00	; *
	dc.b	$00,$18,$18,$7e,$18,$18,$00,$00	; +
	dc.b	$00,$00,$00,$00,$00,$18,$18,$30	; ,
	dc.b	$00,$00,$00,$7e,$00,$00,$00,$00	; -
	dc.b	$00,$00,$00,$00,$00,$18,$18,$00	; .
	dc.b	$03,$06,$0c,$18,$30,$60,$c0,$00	; /
	dc.b	$7c,$c6,$ce,$de,$f6,$e6,$7c,$00	; 0
	dc.b	$18,$38,$18,$18,$18,$18,$7e,$00	; 1
	dc.b	$7c,$c6,$06,$1c,$70,$c0,$fe,$00	; 2
	dc.b	$7c,$c6,$06,$3c,$06,$c6,$7c,$00	; 3
	dc.b	$0e,$1e,$36,$66,$fe,$06,$06,$00	; 4
	dc.b	$fe,$c0,$fc,$06,$06,$c6,$7c,$00	; 5
	dc.b	$3c,$60,$c0,$fc,$c6,$c6,$7c,$00	; 6
	dc.b	$fe,$06,$0c,$18,$30,$30,$30,$00	; 7
	dc.b	$7c,$c6,$c6,$7c,$c6,$c6,$7c,$00	; 8
	dc.b	$7c,$c6,$c6,$7e,$06,$0c,$78,$00	; 9
	dc.b	$00,$18,$18,$00,$18,$18,$00,$00	; :
	dc.b	$00,$18,$18,$00,$18,$18,$30,$00	; ;
	dc.b	$0c,$18,$30,$60,$30,$18,$0c,$00	; <
	dc.b	$00,$00,$7e,$00,$7e,$00,$00,$00	; =
	dc.b	$60,$30,$18,$0c,$18,$30,$60,$00	; >
	dc.b	$7c,$c6,$06,$1c,$18,$00,$18,$00	; ?
	dc.b	$7c,$c6,$de,$de,$dc,$c0,$7c,$00	; @
	dc.b	$38,$6c,$c6,$c6,$fe,$c6,$c6,$00	; A
	dc.b	$fc,$c6,$c6,$fc,$c6,$c6,$fc,$00	; B
	dc.b	$7c,$c6,$c0,$c0,$c0,$c6,$7c,$00	; C
	dc.b	$f8,$cc,$c6,$c6,$c6,$cc,$f8,$00	; D
	dc.b	$fe,$c0,$c0,$f8,$c0,$c0,$fe,$00	; E
	dc.b	$fe,$c0,$c0,$f8,$c0,$c0,$c0,$00	; F
	dc.b	$7c,$c6,$c0,$de,$c6,$c6,$7e,$00	; G
	dc.b	$c6,$c6,$c6,$fe,$c6,$c6,$c6,$00	; H
	dc.b	$7e,$18,$18,$18,$18,$18,$7e,$00	; I
	dc.b	$0e,$06,$06,$06,$c6,$c6,$7c,$00	; J
	dc.b	$c6,$cc,$d8,$f0,$d8,$cc,$c6,$00	; K
	dc.b	$c0,$c0,$c0,$c0,$c0,$c0,$fe,$00	; L
	dc.b	$c6,$ee,$fe,$d6,$c6,$c6,$c6,$00	; M
	dc.b	$c6,$e6,$f6,$de,$ce,$c6,$c6,$00	; N
	dc.b	$7c,$c6,$c6,$c6,$c6,$c6,$7c,$00	; O
	dc.b	$fc,$c6,$c6,$fc,$c0,$c0,$c0,$00	; P
	dc.b	$7c,$c6,$c6,$c6,$d6,$cc,$76,$00	; Q
	dc.b	$fc,$c6,$c6,$fc,$d8,$cc,$c6,$00	; R
	dc.b	$7c,$c6,$c0,$7c,$06,$c6,$7c,$00	; S
	dc.b	$fc,$30,$30,$30,$30,$30,$30,$00	; T
	dc.b	$c6,$c6,$c6,$c6,$c6,$c6,$7c,$00	; U
	dc.b	$c6,$c6,$c6,$c6,$6c,$38,$10,$00	; V
	dc.b	$c6,$c6,$c6,$d6,$fe,$ee,$c6,$00	; W
	dc.b	$c6,$6c,$38,$38,$38,$6c,$c6,$00	; X
	dc.b	$cc,$cc,$cc,$78,$30,$30,$30,$00	; Y
	dc.b	$fe,$06,$0c,$18,$30,$60,$fe,$00	; Z
	even

	SECTION	copperlist,DATA_C
copper:
	dc.w	$008e,$2c81	; DIWSTRT
	dc.w	$0090,$2cc1	; DIWSTOP
	dc.w	$0092,$0038	; DDFSTRT
	dc.w	$0094,$00d0	; DDFSTOP
	dc.w	$0100,$3200	; BPLCON0: 3 bitplanes
	dc.w	$0102,$0000
	dc.w	$0104,$0000
	dc.w	$0108,$0000
	dc.w	$010a,$0000
	dc.w	$01fc,$0000
	dc.w	$0182,$0fa0	; colours 1-3: the logo
	dc.w	$0184,$0520
	dc.w	$0186,$0ff8
	dc.w	$0188,$0fff	; colours 4-7: the scroller, in front of the logo
	dc.w	$018a,$0fff
	dc.w	$018c,$0fff
	dc.w	$018e,$0fff
bplptr:
	dc.w	$00e0,$0000	; BPL1PTH
	dc.w	$00e2,$0000	; BPL1PTL
	dc.w	$00e4,$0000	; BPL2PTH
	dc.w	$00e6,$0000	; BPL2PTL
	dc.w	$00e8,$0000	; BPL3PTH
	dc.w	$00ea,$0000	; BPL3PTL
barlist:
	ds.l	2*256+1+1	; 256 WAITs and MOVEs, the extra WAIT, the end

	SECTION	chipdata,BSS_C
square:
	ds.b	32
saw:
	ds.b	32
triangle:
	ds.b	32
noise:
	ds.b	1024
logoplanes:
	ds.b	PLANE*2
screen1:
	ds.b	PLANE
screen2:
	ds.b	PLANE
strip:
	ds.b	SLINE*16
bigfont:
	ds.b	NCHARS*32

	SECTION	tables,BSS
sine:	ds.w	256		; sin(0) to sin(255/256 of a turn), 16384 = 1.0
lines:	ds.w	256		; the colour of each line
