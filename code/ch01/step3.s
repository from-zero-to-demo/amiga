; From Zero to Demo - Chapter 1, step 3
; A different color every time round the loop.

	moveq	#0,d0		; d0 = 0: our color counter
loop:
	move.w	d0,$dff180	; COLOR00 = whatever is in d0
	addq.w	#1,d0		; next color
	btst	#6,$bfe001	; left mouse button pressed?
	bne.s	loop		; no: keep going
	rts			; yes: back to AsmPro
