; From Zero to Demo - Chapter 18, exercise 2 (one possible answer)
; A proper ending: after the click, the screen goes dark and the music
; fades out over 64 frames before we return.

	INCLUDE	"ZERO:common/startup.s"

main:
	jsr	mmakewaves	; the music: its waves, its sine table...
	jsr	mmakesine
	jsr	minitplayer
	jsr	mstartirq	; ...and off it goes, on the interrupt
	move.l	#parts,partptr
nextpart:
	move.l	partptr,a0
	tst.l	(a0)		; the end of the list?
	bne.s	npnext
	lea	parts,a0	; yes: round again
npnext:
	move.l	(a0)+,partcode	; the part...
	move.w	(a0)+,d0	; ...and how many bars it lasts
	move.l	a0,partptr
	add.w	mbars,d0	; it ends when the music gets there
	move.w	d0,partend
	bsr	fade		; flash, and fade to black
	move.l	partcode,a0
	jsr	(a0)		; run the part, until partdone says stop
	tst.w	quit
	beq.s	nextpart
	move.l	#blank,$dff080	; a click: a dark screen...
	move.w	#$0000,$dff180
	moveq	#64-1,d7
endfade:
	bsr	waitframe	; ...while the music fades out
	subq.w	#1,mvolume
	dbf	d7,endfade
	jsr	mstopirq	; then the music off...
	move.w	#$000f,$dff096	; ...all sound off
	move.w	#$0000,$dff1fc	; FMODE 0 and bank 0 for the OS
	move.w	#$0c00,$dff106
	rts

; partdone: called by each part, once a frame, where it used to test the
; mouse. Z set: keep going. Z clear: this part is over (time's up, or a
; click, which also sets quit). Changes d0.
partdone:
	btst	#6,$bfe001
	bne.s	pdtime
	move.w	#1,quit		; a click: the end of the demo
	bra.s	pdover
pdtime:
	move.w	mbars,d0
	cmp.w	partend,d0	; has the music reached the part's last bar?
	bhs.s	pdover
	moveq	#0,d0		; no: Z set, keep going
	rts
pdover:
	moveq	#1,d0		; yes: Z clear
	rts

; fade: show a blank screen, flash it white, and fade to black in 16 frames.
; The next part sets itself up in the dark. Changes d0, d7.
fade:
	move.l	#blank,$dff080
	moveq	#15,d7
fdstep:
	bsr	waitframe
	move.w	d7,d0
	mulu.w	#$0111,d0	; grey: $0fff down to $0000
	move.w	d0,$dff180
	dbf	d7,fdstep
	rts

partptr:	dc.l	0	; the next entry in parts
partcode:	dc.l	0	; the part running now
partend:	dc.w	0	; the bar it stops at
quit:		dc.w	0	; 1 after a click

parts:				; each part: where it starts, and how many bars
	dc.l	p1main
	dc.w	4		; the 3D logo flies in
	dc.l	p2main
	dc.w	8		; logo, sine scroller and bars
	dc.l	p3main
	dc.w	4		; the glenz cube
	dc.l	p4main
	dc.w	4		; the 256-colour sunset
	dc.l	p5main
	dc.w	4		; the plasma
	dc.l	0		; the end: round again

	SECTION	glue,DATA_C
blank:				; a copper list with nothing in it
	dc.w	$0100,$0200	; BPLCON0: no bitplanes
	dc.w	$0106,$0c00	; BPLCON3: bank 0, high nibbles
	dc.w	$01fc,$0000	; FMODE
	dc.w	$ffff,$fffe

	INCLUDE	"ZERO:ch18/music.s"
	INCLUDE	"ZERO:ch18/p1-intro.s"
	INCLUDE	"ZERO:ch18/p2-scroller.s"
	INCLUDE	"ZERO:ch18/p3-glenz.s"
	INCLUDE	"ZERO:ch18/p4-sunset.s"
	INCLUDE	"ZERO:ch18/p5-plasma.s"
