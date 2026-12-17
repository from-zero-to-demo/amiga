; From Zero to Demo - Chapter 2, exercise 1 (one possible answer)
; The bars slide down one line per frame, then start again at the top.

	move.b	#$40,d6		; d6 = the line where the bars start
frame:
	lea	rainbow,a0
	moveq	#16-1,d7
top:
	cmp.b	$dff006,d6	; is the beam on line d6 yet?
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
	addq.b	#1,d6		; next frame: one line lower
	cmp.b	#$b0,d6		; too low?
	bne.s	check		; no: fine
	move.b	#$40,d6		; yes: back to the top
check:
	btst	#6,$bfe001
	bne.s	frame
	rts

rainbow:
	dc.w	$0f00,$0f40,$0f80,$0fc0,$0ff0,$0af0,$05f0,$00f0
	dc.w	$00f8,$00ff,$008f,$000f,$040f,$080f,$0c0f,$0f0f
