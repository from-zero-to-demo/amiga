; From Zero to Demo - Chapter 3, exercise 2 (one possible answer)
; The rainbow scrolls through the bars: one colour on every 4 frames.

	INCLUDE	"ZERO:common/startup.s"

main:
	moveq	#0,d6		; d6 = frame counter
frame:
	move.w	d6,d0
	lsr.w	#2,d0		; /4: a new colour every 4 frames
	and.w	#15,d0		; keep it 0-15: wraps round
	add.w	d0,d0		; x2: colours are words
	lea	rainbow,a0
	add.w	d0,a0		; start that many bytes into the table
	moveq	#16-1,d7
top:
	cmp.b	#$50,$dff006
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
	addq.w	#1,d6		; next frame
	btst	#6,$bfe001
	bne.s	frame
	rts

rainbow:			; the table twice, so 16 colours from any start fit
	dc.w	$0f00,$0f40,$0f80,$0fc0,$0ff0,$0af0,$05f0,$00f0
	dc.w	$00f8,$00ff,$008f,$000f,$040f,$080f,$0c0f,$0f0f
	dc.w	$0f00,$0f40,$0f80,$0fc0,$0ff0,$0af0,$05f0,$00f0
	dc.w	$00f8,$00ff,$008f,$000f,$040f,$080f,$0c0f,$0f0f
