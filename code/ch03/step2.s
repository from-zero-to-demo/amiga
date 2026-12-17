; From Zero to Demo - Chapter 3, step 2
; Watch the stack: movem pushes, bsr pushes, rts and movem pop.

	move.l	sp,d7		; d7 = where the stack is now
	moveq	#1,d0
	moveq	#2,d1
	movem.l	d0-d1,-(sp)	; push d0 and d1: 8 bytes
	move.l	sp,d6		; d6 = the stack after the push
	moveq	#0,d0		; wreck d0 and d1...
	moveq	#0,d1
	bsr	sub		; call sub: pushes the return address
	movem.l	(sp)+,d0-d1	; ...and get them back
	rts

sub:
	move.l	sp,d5		; d5 = the stack inside sub
	move.l	(sp),a1		; a1 = the return address on top of it
	rts			; pop it and jump there
