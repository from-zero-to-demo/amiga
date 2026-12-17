; From Zero to Demo - Chapter 2, exercise 2 (one possible answer)
; The bars bounce: d5 is the speed, +1 (down) or -1 (up).

	move.b	#$40,d6		; d6 = the line where the bars start
	moveq	#1,d5		; d5 = speed: 1 line per frame, downwards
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
	add.b	d5,d6		; move: adding -1 ($ff) is the same as going up
	cmp.b	#$40,d6		; at the top?
	beq.s	turn
	cmp.b	#$b0,d6		; at the bottom?
	bne.s	check
turn:
	neg.b	d5		; flip the direction: 1 <-> -1
check:
	btst	#6,$bfe001
	bne.s	frame
	rts

rainbow:
	dc.w	$0f00,$0f40,$0f80,$0fc0,$0ff0,$0af0,$05f0,$00f0
	dc.w	$00f8,$00ff,$008f,$000f,$040f,$080f,$0c0f,$0f0f
