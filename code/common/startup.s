; From Zero to Demo - common/startup.s (Chapter 3)
; Take the Amiga away from the OS, run main, give everything back.
;
; Use it like this, at the very top of a program:
;
;	INCLUDE	"ZERO:common/startup.s"
; main:
;	...your effect, looping until the mouse is clicked...
;	rts
;
; While main runs: no OS, no interrupts, no DMA (so no copper, no bitplanes,
; no sprites). COLOR00 is the whole screen. main may change any register.
; Also provides: waitframe - wait for the start of the next frame.

; exec.library
Forbid		= -132
Permit		= -138
CloseLibrary	= -414
OpenLibrary	= -552
; graphics.library
LoadView	= -222
WaitBlit	= -228
WaitTOF		= -270
OwnBlitter	= -456
DisownBlitter	= -462
gb_ActiView	= 34		; where graphics.library keeps the current view
gb_copinit	= 38		; ...and the OS's own copper list

startup:
	movem.l	d1-d7/a0-a6,-(sp)	; save the caller's registers
	move.l	4.w,a6			; a6 = exec.library
	lea	gfxname,a1
	moveq	#0,d0
	jsr	OpenLibrary(a6)		; d0 = graphics.library
	move.l	d0,gfxbase
	beq	nogfx			; 0 = couldn't open it: give up

	move.l	d0,a6			; a6 = graphics.library
	move.l	gb_ActiView(a6),oldview	; remember what's on screen
	sub.l	a1,a1			; a1 = 0
	jsr	LoadView(a6)		; LoadView(0): an empty display
	jsr	WaitTOF(a6)		; wait two frames, so it has really
	jsr	WaitTOF(a6)		; happened (interlace needs two)
	jsr	OwnBlitter(a6)		; the blitter is ours...
	jsr	WaitBlit(a6)		; ...once it has finished what it was doing

	move.l	4.w,a6
	jsr	Forbid(a6)		; no more task switching

	lea	$dff000,a5		; a5 = custom chips, from here on
	move.w	$02(a5),olddma		; DMACONR: which DMA was on
	move.w	$1c(a5),oldintena	; INTENAR: which interrupts were on
	move.w	#$7fff,$9a(a5)		; INTENA: all interrupts off
	move.w	#$7fff,$9c(a5)		; INTREQ: forget any pending ones
	move.w	#$7fff,$96(a5)		; DMACON: all DMA off

	bsr	main			; ===== your program runs here =====

waitup:
	btst	#6,$bfe001		; wait until the mouse button is let go,
	beq.s	waitup			; or the OS would see the click too

	lea	$dff000,a5
	move.w	#$7fff,$96(a5)		; DMA off, interrupts off, nothing pending,
	move.w	#$7fff,$9a(a5)		; so we start from a clean state
	move.w	#$7fff,$9c(a5)
	move.w	olddma,d0
	or.w	#$8000,d0		; bit 15 = "set these bits"
	move.w	d0,$96(a5)		; DMA back as it was
	move.w	oldintena,d0
	or.w	#$8000,d0
	move.w	d0,$9a(a5)		; interrupts back as they were

	move.l	4.w,a6
	jsr	Permit(a6)		; task switching back on
	move.l	gfxbase,a6
	move.l	gb_copinit(a6),$dff080	; the OS's copper list back (COP1LC)
	jsr	DisownBlitter(a6)
	move.l	oldview,a1
	jsr	LoadView(a6)		; and the old display
	jsr	WaitTOF(a6)
	jsr	WaitTOF(a6)
	move.l	a6,a1
	move.l	4.w,a6
	jsr	CloseLibrary(a6)
nogfx:
	movem.l	(sp)+,d1-d7/a0-a6	; the caller's registers back
	moveq	#0,d0			; 0 = "all went well"
	rts

; waitframe: wait until the beam reaches line 300, near the bottom of the
; screen, then until it has left it. Changes no registers.
waitframe:
	move.l	d0,-(sp)
wf_wait:
	move.l	$dff004,d0		; VPOSR + VHPOSR as one long
	and.l	#$1ff00,d0		; keep the 9-bit line number
	cmp.l	#300<<8,d0		; line 300?
	bne.s	wf_wait
wf_leave:
	move.l	$dff004,d0		; and wait until it's over,
	and.l	#$1ff00,d0		; so we never see the same
	cmp.l	#300<<8,d0		; line twice
	beq.s	wf_leave
	move.l	(sp)+,d0
	rts

gfxbase:	dc.l	0
oldview:	dc.l	0
olddma:		dc.w	0
oldintena:	dc.w	0
gfxname:	dc.b	"graphics.library",0
		even
