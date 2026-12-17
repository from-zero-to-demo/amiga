; From Zero to Demo - Chapter 18, music.s
; The theme from Chapter 13, step 3. Every label starts with "m".
; Changed for the demo: it counts the bars it has played, in mbars, and
; every volume is scaled by mvolume (64 = full).

	SECTION	mcode,CODE

mTICKS	= 6		; frames per row: a row is a sixteenth note
mROWS	= 16		; rows per pattern: one bar
; an instrument:
mI_WAVE	= 0		; its wave...
mI_LEN	= 4		; ...and length in words
mI_VOL	= 6		; starting volume
mI_DECAY	= 8		; volume lost per frame
mI_SLIDE	= 10		; period change per frame (a falling kick drum)
mI_FIXPER = 12		; a fixed period, or 0 to use the note's
mI_ARP	= 14		; an arpeggio table, or 0
mI_VIB	= 18		; vibrato depth, or 0
mISIZE	= 20
; a channel:
mC_HW	= 0		; Paula's registers for it: $dff0a0, $dff0b0...
mC_ORDER	= 4		; its order list
mC_OPOS	= 8		; where we are in the order list
mC_ROW	= 12		; the next row of its pattern
mC_INS	= 16		; the instrument playing
mC_NOTE	= 20		; the note playing, 0-33
mC_PER	= 22		; its period
mC_VOL	= 24		; its volume now
mC_VIB	= 26		; its vibrato's step round the circle
mCSIZE	= 28
; note names for the patterns: C_4 is C in octave 4, Cs4 is C sharp
m___	= 0		; no new note on this row
mC_3	= 1
mCs3	= 2
mD_3	= 3
mDs3	= 4
mE_3	= 5
mF_3	= 6
mFs3	= 7
mG_3	= 8
mGs3	= 9
mA_3	= 10
mAs3	= 11
mB_3	= 12
mC_4	= 13
mCs4	= 14
mD_4	= 15
mDs4	= 16
mE_4	= 17
mF_4	= 18
mFs4	= 19
mG_4	= 20
mGs4	= 21
mA_4	= 22
mAs4	= 23
mB_4	= 24
mC_5	= 25
mCs5	= 26
mD_5	= 27
mDs5	= 28
mE_5	= 29
mF_5	= 30
mFs5	= 31
mG_5	= 32
mGs5	= 33
mA_5	= 34

mmain:
	bsr	mmakewaves
	bsr	mmakesine
	bsr	minitplayer
	move.l	#mcopper,$dff080
	move.w	#0,$dff088
	move.w	#$8380,$dff096	; DMACON: DMAEN + BPLEN + COPEN
	move.w	#$0013,$dff180	; a navy screen
	bsr	mstartirq
mwait:
	btst	#6,$bfe001	; the music plays by itself: main just waits
	bne.s	mwait
	bsr	mstopirq
	move.w	#$000f,$dff096	; all sound off
	rts

mvblank:
	bsr	mplayer
	rts

; ---- the interrupt ----
; getvbr: d0 = the 68020's vector base register (0 on a 68000). Changes a5, a6.
mgetvbr:
	moveq	#0,d0
	move.l	4.w,a6
	btst	#0,297(a6)	; AttnFlags: a 68010 or better?
	beq.s	mgvdone
	lea	mreadvbr(pc),a5
	jsr	-30(a6)		; Supervisor(): run readvbr in supervisor mode
mgvdone:
	rts
mreadvbr:
	movec	vbr,d0		; only allowed in supervisor mode
	rte

; startirq: put our handler in the level 3 vector and switch on the vertical
; blank interrupt. Changes d0, a0, a5, a6.
mstartirq:
	bsr	mgetvbr
	move.l	d0,a0
	move.l	$6c(a0),moldirq	; remember the old level 3 handler
	move.l	#mlevel3,$6c(a0)	; ours instead
	move.w	#$c020,$dff09a	; INTENA: SET + INTEN + VERTB
	rts

; stopirq: switch the interrupt off and put the old handler back.
mstopirq:
	move.w	#$0020,$dff09a	; INTENA: VERTB off
	bsr	mgetvbr
	move.l	d0,a0
	move.l	moldirq,$6c(a0)
	rts

moldirq:	dc.l	0

; level3: runs at the start of every frame, whatever main is doing.
mlevel3:
	movem.l	d0-d7/a0-a6,-(sp)	; an interrupt must change nothing
	move.w	$dff01e,d0	; INTREQR: why are we here?
	btst	#5,d0		; VERTB: the vertical blank?
	beq.s	ml3done
	bsr	mvblank
	move.w	#$0020,$dff09c	; INTREQ: done with it (twice: some
	move.w	#$0020,$dff09c	;   fast CPUs need that)
ml3done:
	movem.l	(sp)+,d0-d7/a0-a6
	rte

; ---- the player ----
; initplayer: set up the four channels and start Paula. Changes d0, d7, a0, a2.
minitplayer:
	lea	mchans,a2
	moveq	#4-1,d7
mipchan:
	move.l	mC_ORDER(a2),a0
	move.l	a0,mC_OPOS(a2)	; the start of the order list...
	move.l	(a0),mC_ROW(a2)	; ...and of its first pattern
	clr.w	mC_VOL(a2)
	move.l	#minstruments,mC_INS(a2)	; any instrument, until the first note
	move.l	mC_HW(a2),a0
	move.l	#msquare,(a0)	; something harmless to play, silently
	move.w	#16,4(a0)
	move.w	#0,8(a0)
	add.w	#mCSIZE,a2
	dbf	d7,mipchan
	move.w	#1,mtick
	move.w	#$820f,$dff096	; all four channels on
	rts

; player: call once a frame. Every TICKS frames, read a row; every frame,
; update the envelopes and effects. Changes d0-d7, a0-a3.
mplayer:
	subq.w	#1,mtick
	bne.s	mplupdate
	move.w	#mTICKS,mtick
	bsr	mreadrow
mplupdate:
	addq.w	#1,marpstep	; the arpeggio steps through 0, 1, 2
	cmp.w	#3,marpstep
	bne.s	mplarp
	clr.w	marpstep
mplarp:
	lea	mchans,a2
	lea	mvu,a3
	moveq	#4-1,d7
mplchan:
	bsr	mupdate
	add.w	#mCSIZE,a2
	dbf	d7,mplchan
	rts

; readrow: read the next row of every channel's pattern, start any notes,
; and move on to the next patterns at the end of a bar.
mreadrow:
	lea	mchans,a2
	moveq	#4-1,d7
mrrchan:
	move.l	mC_ROW(a2),a0
	moveq	#0,d0
	move.b	(a0)+,d0	; the note: 0 = nothing new
	moveq	#0,d1
	move.b	(a0)+,d1	; the instrument
	move.l	a0,mC_ROW(a2)
	tst.b	d0
	beq.s	mrrnext
	bsr	mtrigger
mrrnext:
	add.w	#mCSIZE,a2
	dbf	d7,mrrchan
	addq.w	#1,mrownum
	cmp.w	#mROWS,mrownum	; the end of the bar?
	bne.s	mrrdone
	clr.w	mrownum
	addq.w	#1,mbars	; (demo) one more bar played
	lea	mchans,a2	; every channel: its next pattern
	moveq	#4-1,d7
mrrorder:
	move.l	mC_OPOS(a2),a0
	addq.l	#4,a0
	tst.l	(a0)		; 0: the end of the song...
	bne.s	mrrpat
	move.l	mC_ORDER(a2),a0	; ...so from the top
mrrpat:
	move.l	a0,mC_OPOS(a2)
	move.l	(a0),mC_ROW(a2)
	add.w	#mCSIZE,a2
	dbf	d7,mrrorder
mrrdone:
	rts

; trigger: start note d0 (1-34) with instrument d1 (1-...) on channel a2.
mtrigger:
	subq.w	#1,d0
	move.w	d0,mC_NOTE(a2)
	cmp.w	#mKICK,d1	; a kick drum: tell the effects
	bne.s	mtrnokick
	move.w	#1,mbeat
mtrnokick:
	subq.w	#1,d1
	mulu.w	#mISIZE,d1
	lea	minstruments,a1
	add.w	d1,a1
	move.l	a1,mC_INS(a2)
	move.l	mC_HW(a2),a0
	move.l	mI_WAVE(a1),(a0)	; AUDxLC
	move.w	mI_LEN(a1),4(a0)	; AUDxLEN
	move.w	mI_FIXPER(a1),d1	; a fixed period...
	bne.s	mtrper
	add.w	d0,d0		; ...or the note's
	lea	mperiods,a0
	move.w	(a0,d0.w),d1
mtrper:
	move.w	d1,mC_PER(a2)
	move.w	mI_VOL(a1),mC_VOL(a2)
	clr.w	mC_VIB(a2)
	rts

; update: one frame of channel a2: period (with slide, arpeggio and vibrato)
; and volume. Writes the volume to (a3)+ for VU meters.
mupdate:
	move.l	mC_INS(a2),a1
	move.l	mC_HW(a2),a0
	move.w	mC_VOL(a2),d0
	move.w	d0,d1
	mulu.w	mvolume,d1	; (demo) times the master volume...
	lsr.w	#6,d1		; ...out of 64
	move.w	d1,8(a0)	; AUDxVOL
	move.w	d0,(a3)+	; for the VU meters
	sub.w	mI_DECAY(a1),d0	; the envelope
	bpl.s	mupvol
	moveq	#0,d0
mupvol:
	move.w	d0,mC_VOL(a2)
	move.w	mC_PER(a2),d1
	add.w	mI_SLIDE(a1),d1	; slide: the kick's falling pitch
	move.w	d1,mC_PER(a2)
	move.l	mI_ARP(a1),d2	; an arpeggio?
	beq.s	mupnoarp
	move.l	d2,a1
	move.w	marpstep,d2
	move.b	(a1,d2.w),d2	; 0, then 3 or 4, then 7 semitones up
	ext.w	d2
	add.w	mC_NOTE(a2),d2
	add.w	d2,d2
	lea	mperiods,a1
	move.w	(a1,d2.w),d1
	move.l	mC_INS(a2),a1
mupnoarp:
	move.w	mI_VIB(a1),d2	; vibrato?
	beq.s	mupnovib
	move.w	mC_VIB(a2),d3
	add.w	d3,d3
	lea	msine,a1
	move.w	(a1,d3.w),d3	; sin...
	muls.w	d2,d3		; ...times the depth
	moveq	#14,d2
	asr.l	d2,d3
	add.w	d3,d1
	move.w	mC_VIB(a2),d3
	add.w	#mVIBSPEED,d3
	and.w	#255,d3
	move.w	d3,mC_VIB(a2)
mupnovib:
	move.w	d1,6(a0)	; AUDxPER
	rts

mtick:		dc.w	1
mrownum:		dc.w	0	; the row in the bar: 0-15
mbars:		dc.w	0	; (demo) bars played so far
mvolume:		dc.w	64	; (demo) the master volume: 0-64
marpstep:	dc.w	0
mbeat:		dc.w	0	; set to 1 by every kick drum
mvu:		dc.w	0,0,0,0	; each channel's volume, every frame

mVIBSPEED = 20		; vibrato: steps round the circle per frame
; the instruments: wave, length, volume, decay, slide, fixed period, arpeggio, vibrato
mLEAD	= 1
mBASS	= 2
mKICK	= 3
mHAT	= 4
mMAJOR	= 5
mMINOR	= 6
mVLEAD	= 7
minstruments:
	dc.l	mtriangle
	dc.w	16,64,2,0,0
	dc.l	0
	dc.w	0		; 1 LEAD: a soft triangle
	dc.l	msquare
	dc.w	16,64,4,0,0
	dc.l	0
	dc.w	0		; 2 BASS: a square, fading fast
	dc.l	msquare
	dc.w	16,64,6,60,250
	dc.l	0
	dc.w	0		; 3 KICK: a square, falling from period 250
	dc.l	mnoise
	dc.w	512,40,10,0,124
	dc.l	0
	dc.w	0		; 4 HAT: noise, very short
	dc.l	msaw
	dc.w	16,40,1,0,0
	dc.l	mmajor
	dc.w	0		; 5 MAJOR: a saw chord, slow fade
	dc.l	msaw
	dc.w	16,40,1,0,0
	dc.l	mminor
	dc.w	0		; 6 MINOR: the same, minor
	dc.l	mtriangle
	dc.w	16,64,1,0,0
	dc.l	0
	dc.w	4		; 7 VLEAD: the lead with vibrato
mmajor:	dc.b	0,4,7		; arpeggios: semitones above the note
mminor:	dc.b	0,3,7
	even

; ---- the song: patterns of one bar for each channel, and their order ----
mmel1:
	dc.b	mE_4,mLEAD,  m___,0,  m___,0,  m___,0
	dc.b	mG_4,mLEAD,  m___,0,  m___,0,  m___,0
	dc.b	mA_4,mLEAD,  m___,0,  m___,0,  m___,0
	dc.b	mG_4,mLEAD,  m___,0,  m___,0,  m___,0
mmel2:
	dc.b	mE_4,mLEAD,  m___,0,  m___,0,  m___,0
	dc.b	mD_4,mLEAD,  m___,0,  m___,0,  m___,0
	dc.b	mC_4,mLEAD,  m___,0,  m___,0,  m___,0
	dc.b	m___,0,  m___,0,  m___,0,  m___,0
mmel3:
	dc.b	mD_4,mLEAD,  m___,0,  m___,0,  m___,0
	dc.b	mE_4,mLEAD,  m___,0,  m___,0,  m___,0
	dc.b	mG_4,mLEAD,  m___,0,  m___,0,  m___,0
	dc.b	mE_4,mLEAD,  m___,0,  m___,0,  m___,0
mmel4:
	dc.b	mD_4,mLEAD,  m___,0,  m___,0,  m___,0
	dc.b	m___,0,  m___,0,  m___,0,  m___,0
	dc.b	m___,0,  m___,0,  m___,0,  m___,0
	dc.b	m___,0,  m___,0,  m___,0,  m___,0
mmel5:
	dc.b	mE_4,mLEAD,  m___,0,  m___,0,  m___,0
	dc.b	mG_4,mLEAD,  m___,0,  m___,0,  m___,0
	dc.b	mC_5,mLEAD,  m___,0,  m___,0,  m___,0
	dc.b	mB_4,mLEAD,  m___,0,  m___,0,  m___,0
mmel6:
	dc.b	mA_4,mLEAD,  m___,0,  m___,0,  m___,0
	dc.b	mG_4,mLEAD,  m___,0,  m___,0,  m___,0
	dc.b	mE_4,mLEAD,  m___,0,  m___,0,  m___,0
	dc.b	m___,0,  m___,0,  m___,0,  m___,0
mmel7:
	dc.b	mD_4,mLEAD,  m___,0,  m___,0,  m___,0
	dc.b	mE_4,mLEAD,  m___,0,  m___,0,  m___,0
	dc.b	mG_4,mLEAD,  m___,0,  m___,0,  m___,0
	dc.b	mD_4,mLEAD,  m___,0,  m___,0,  m___,0
mmel8:
	dc.b	mC_4,mLEAD,  m___,0,  m___,0,  m___,0
	dc.b	m___,0,  m___,0,  m___,0,  m___,0
	dc.b	m___,0,  m___,0,  m___,0,  m___,0
	dc.b	m___,0,  m___,0,  m___,0,  m___,0
mmel9:
	dc.b	mA_4,mVLEAD,  m___,0,  m___,0,  m___,0
	dc.b	m___,0,  m___,0,  m___,0,  m___,0
	dc.b	mC_5,mVLEAD,  m___,0,  m___,0,  m___,0
	dc.b	mB_4,mVLEAD,  m___,0,  m___,0,  m___,0
mmel10:
	dc.b	mA_4,mVLEAD,  m___,0,  m___,0,  m___,0
	dc.b	mG_4,mVLEAD,  m___,0,  m___,0,  m___,0
	dc.b	mF_4,mVLEAD,  m___,0,  m___,0,  m___,0
	dc.b	m___,0,  m___,0,  m___,0,  m___,0
mmel11:
	dc.b	mE_4,mVLEAD,  m___,0,  m___,0,  m___,0
	dc.b	mG_4,mVLEAD,  m___,0,  m___,0,  m___,0
	dc.b	mC_5,mVLEAD,  m___,0,  m___,0,  m___,0
	dc.b	m___,0,  m___,0,  m___,0,  m___,0
mmel12:
	dc.b	mB_4,mVLEAD,  m___,0,  m___,0,  m___,0
	dc.b	mA_4,mVLEAD,  m___,0,  m___,0,  m___,0
	dc.b	mG_4,mVLEAD,  m___,0,  m___,0,  m___,0
	dc.b	mD_4,mVLEAD,  m___,0,  m___,0,  m___,0
mbassC:
	dc.b	mC_3,mBASS,  m___,0,  m___,0,  m___,0
	dc.b	mC_3,mBASS,  m___,0,  m___,0,  m___,0
	dc.b	mC_3,mBASS,  m___,0,  m___,0,  m___,0
	dc.b	mC_3,mBASS,  m___,0,  m___,0,  m___,0
mbassF:
	dc.b	mF_3,mBASS,  m___,0,  m___,0,  m___,0
	dc.b	mF_3,mBASS,  m___,0,  m___,0,  m___,0
	dc.b	mF_3,mBASS,  m___,0,  m___,0,  m___,0
	dc.b	mF_3,mBASS,  m___,0,  m___,0,  m___,0
mbassG:
	dc.b	mG_3,mBASS,  m___,0,  m___,0,  m___,0
	dc.b	mG_3,mBASS,  m___,0,  m___,0,  m___,0
	dc.b	mG_3,mBASS,  m___,0,  m___,0,  m___,0
	dc.b	mG_3,mBASS,  m___,0,  m___,0,  m___,0
mbassA:
	dc.b	mA_3,mBASS,  m___,0,  m___,0,  m___,0
	dc.b	mA_3,mBASS,  m___,0,  m___,0,  m___,0
	dc.b	mA_3,mBASS,  m___,0,  m___,0,  m___,0
	dc.b	mA_3,mBASS,  m___,0,  m___,0,  m___,0
mchordC:
	dc.b	mC_4,mMAJOR,  m___,0,  m___,0,  m___,0
	dc.b	m___,0,  m___,0,  m___,0,  m___,0
	dc.b	m___,0,  m___,0,  m___,0,  m___,0
	dc.b	m___,0,  m___,0,  m___,0,  m___,0
mchordF:
	dc.b	mF_4,mMAJOR,  m___,0,  m___,0,  m___,0
	dc.b	m___,0,  m___,0,  m___,0,  m___,0
	dc.b	m___,0,  m___,0,  m___,0,  m___,0
	dc.b	m___,0,  m___,0,  m___,0,  m___,0
mchordG:
	dc.b	mG_4,mMAJOR,  m___,0,  m___,0,  m___,0
	dc.b	m___,0,  m___,0,  m___,0,  m___,0
	dc.b	m___,0,  m___,0,  m___,0,  m___,0
	dc.b	m___,0,  m___,0,  m___,0,  m___,0
mchordAm:
	dc.b	mA_4,mMINOR,  m___,0,  m___,0,  m___,0
	dc.b	m___,0,  m___,0,  m___,0,  m___,0
	dc.b	m___,0,  m___,0,  m___,0,  m___,0
	dc.b	m___,0,  m___,0,  m___,0,  m___,0
mdrums:
	dc.b	mC_4,mKICK,  m___,0,  mC_4,mHAT,  m___,0
	dc.b	mC_4,mHAT,  m___,0,  mC_4,mHAT,  m___,0
	dc.b	mC_4,mKICK,  m___,0,  mC_4,mHAT,  m___,0
	dc.b	mC_4,mKICK,  m___,0,  mC_4,mHAT,  m___,0
mdrumfill:
	dc.b	mC_4,mKICK,  m___,0,  mC_4,mHAT,  m___,0
	dc.b	mC_4,mHAT,  m___,0,  mC_4,mHAT,  m___,0
	dc.b	mC_4,mKICK,  m___,0,  mC_4,mHAT,  m___,0
	dc.b	mC_4,mKICK,  mC_4,mHAT,  mC_4,mKICK,  mC_4,mHAT

; the order lists: one pattern per bar, 0 = back to the start
morder0:	dc.l	mmel1,mmel2,mmel3,mmel4,mmel5,mmel6,mmel7,mmel8,mmel9,mmel10,mmel11,mmel12,0
morder1:	dc.l	mbassC,mbassF,mbassG,mbassG,mbassC,mbassA,mbassG,mbassC,mbassA,mbassF,mbassC,mbassG,0
morder2:	dc.l	mchordC,mchordF,mchordG,mchordG,mchordC,mchordAm,mchordG,mchordC,mchordAm,mchordF,mchordC,mchordG,0
morder3:	dc.l	mdrums,mdrums,mdrums,mdrums,mdrums,mdrums,mdrums,mdrums,mdrums,mdrums,mdrums,mdrumfill,0

mchans:			; the four channels: Paula's registers, order list
	dc.l	$dff0a0,morder0
	ds.b	mCSIZE-8
	dc.l	$dff0b0,morder1
	ds.b	mCSIZE-8
	dc.l	$dff0c0,morder2
	ds.b	mCSIZE-8
	dc.l	$dff0d0,morder3
	ds.b	mCSIZE-8

mperiods:		; C-3 to A-5, for a 32-byte wave: 3546895 / (frequency * 32)
	dc.w	847,800,755,713,673,635,599,566,534,504,476,449
	dc.w	424,400,377,356,336,317,300,283,267,252,238,224
	dc.w	212,200,189,178,168,159,150,141,133,126

; makewaves: make four waves of 32 bytes (square, saw, triangle) and
; 1024 bytes of noise. Changes d0, d1, d7, a0.
mmakewaves:
	lea	msquare,a0
	moveq	#32-1,d7
mmwsquare:
	moveq	#100,d0		; the first 16 bytes high...
	cmp.w	#16,d7
	bge.s	mmwsq
	moveq	#-100,d0	; ...the last 16 low
mmwsq:
	move.b	d0,(a0)+
	dbf	d7,mmwsquare
	lea	msaw,a0		; a saw: up in 32 even steps, then a drop
	moveq	#-128,d0
	moveq	#32-1,d7
mmwsaw:
	move.b	d0,(a0)+
	addq.b	#8,d0
	dbf	d7,mmwsaw
	lea	mtriangle,a0	; a triangle: up in 16 steps, down in 16
	moveq	#-128,d0
	moveq	#16-1,d7
mmwup:
	move.b	d0,(a0)+
	add.b	#16,d0
	dbf	d7,mmwup
	moveq	#16-1,d7
mmwdown:
	sub.b	#16,d0
	move.b	d0,(a0)+
	dbf	d7,mmwdown
	lea	mnoise,a0	; noise: random bytes from Chapter 6's LFSR
	move.w	#1024-1,d7
	move.w	#$ace1,d0
mmwnoise:
	moveq	#8-1,d1		; 8 steps of the LFSR for each byte
mmwstep:
	lsr.w	#1,d0
	bcc.s	mmwskip
	eor.w	#$b400,d0
mmwskip:
	dbf	d1,mmwstep
	move.b	d0,(a0)+
	dbf	d7,mmwnoise
	rts

; makesine: fill the sine table: 256 steps round the circle, 16384 = 1.0.
; A point (x, y) starts at (1, 0) and is turned a little at a time:
;   x = x - y * e,  then  y = y + x * e,  with e = 2 * pi / 256.
; Changes d0, d1, d2, d7, a0.
mE	= 1608		; 2 * pi / 256 = 0.0245, times 65536
mmakesine:
	lea	msine,a0
	move.w	#16384,d0	; x = 1.0
	moveq	#0,d1		; y = 0
	move.w	#256-1,d7
mmsloop:
	move.w	d1,(a0)+	; y is the sine
	move.w	d1,d2
	muls.w	#mE,d2		; y * e, as a 16.16 number...
	add.l	#$8000,d2	; ...rounded...
	swap	d2		; ...to a whole number
	sub.w	d2,d0		; x = x - y * e
	move.w	d0,d2
	muls.w	#mE,d2
	add.l	#$8000,d2
	swap	d2
	add.w	d2,d1		; y = y + x * e
	dbf	d7,mmsloop
	rts

	SECTION	copperlist,DATA_C
mcopper:
	dc.w	$0100,$0200	; BPLCON0: no bitplanes
	dc.w	$ffff,$fffe

	SECTION	chipdata,BSS_C
msquare:
	ds.b	32
msaw:
	ds.b	32
mtriangle:
	ds.b	32
mnoise:
	ds.b	1024

	SECTION	tables,BSS
msine:	ds.w	256
