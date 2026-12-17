; From Zero to Demo - Chapter 3, step 3
; The machine is ours: fade the whole screen in and out, once per frame.

	INCLUDE	"ZERO:common/startup.s"

main:
	moveq	#0,d0		; d0 = brightness, 0 to 15
	moveq	#1,d1		; d1 = direction: +1 or -1
frame:
	bsr	waitframe	; one step per frame
	move.w	d0,d2
	lsl.w	#8,d2		; shift it into the red digit: $0R00
	move.w	d2,$dff180	; COLOR00
	add.w	d1,d0		; brighter (or darker)
	beq.s	turn		; reached 0: turn round
	cmp.w	#15,d0
	bne.s	check		; not at 15 yet
turn:
	neg.w	d1		; turn round
check:
	btst	#6,$bfe001
	bne.s	frame
	rts
