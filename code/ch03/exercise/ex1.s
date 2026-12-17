; From Zero to Demo - Chapter 3, exercise 1 (one possible answer)
; Chapter 2's bouncing bars, with the machine to ourselves.

	INCLUDE	"ZERO:common/startup.s"

main:
	move.b	#$40,d6		; d6 = the line where the bars start
	moveq	#1,d5		; d5 = speed: +1 or -1
frame:
	lea	rainbow,a0
	moveq	#16-1,d7
top:
	cmp.b	$dff006,d6
	bne.s	top
bar:
	move.w	(a0)+,$dff180
	move.b	$dff006,d0
	addq.b	#8,d0
wait:
	cmp.b	$dff006,d0
	bne.s	wait
	dbf	d7,bar
	move.w	#$0000,$dff180
	add.b	d5,d6
	cmp.b	#$40,d6
	beq.s	turn
	cmp.b	#$b0,d6
	bne.s	check
turn:
	neg.b	d5
check:
	btst	#6,$bfe001
	bne.s	frame
	rts

rainbow:
	dc.w	$0f00,$0f40,$0f80,$0fc0,$0ff0,$0af0,$05f0,$00f0
	dc.w	$00f8,$00ff,$008f,$000f,$040f,$080f,$0c0f,$0f0f
