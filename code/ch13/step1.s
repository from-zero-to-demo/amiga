; From Zero to Demo - Chapter 13, step 1
; Our first interrupt: a handler that runs at the start of every frame and
; flashes the screen once a second, while main does nothing at all.

	INCLUDE	"ZERO:common/startup.s"

main:
	bsr	startirq
wait:
	btst	#6,$bfe001	; main just waits for the mouse
	bne.s	wait
	bsr	stopirq
	rts

; the work done every frame, by the interrupt
vblank:
	addq.w	#1,frames
	move.w	frames,d0
	cmp.w	#50,d0		; once a second...
	bne.s	vbdone
	clr.w	frames
	eor.w	#$0f80,colour	; ...swap between two colours
vbdone:
	move.w	colour,$dff180	; COLOR00
	rts

frames:	dc.w	0
colour:	dc.w	$0013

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
