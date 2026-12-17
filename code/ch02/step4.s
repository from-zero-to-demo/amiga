; From Zero to Demo - Chapter 2, step 4
; Raster bars made by the CPU: a new colour every 8 lines.

frame:
	lea	rainbow,a0	; a0 = the first colour
	moveq	#16-1,d7	; 16 bars
top:
	cmp.b	#$50,$dff006	; is the beam on line $50 yet?
	bne.s	top		; no: ask again
bar:
	move.w	(a0)+,$dff180	; COLOR00 = next colour from the table
	move.b	$dff006,d0	; the line we're on now...
	addq.b	#8,d0		; ...plus 8: where this bar ends
wait:
	cmp.b	$dff006,d0	; there yet?
	bne.s	wait		; no: keep waiting
	dbf	d7,bar		; next bar
	move.w	#$0000,$dff180	; black below the bars
	btst	#6,$bfe001	; left mouse button pressed?
	bne.s	frame		; no: draw the next frame
	rts

rainbow:
	dc.w	$0f00,$0f40,$0f80,$0fc0,$0ff0,$0af0,$05f0,$00f0
	dc.w	$00f8,$00ff,$008f,$000f,$040f,$080f,$0c0f,$0f0f
