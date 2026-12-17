; From Zero to Demo - Chapter 0
; red.s: turn the screen red until the left mouse button is pressed

loop:
	move.w	#$0f00,$dff180	; COLOR00 = red
	btst	#6,$bfe001	; left mouse button pressed?
	bne.s	loop		; no: keep going
	rts			; yes: back to AsmPro
