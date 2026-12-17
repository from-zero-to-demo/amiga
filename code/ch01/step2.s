; From Zero to Demo - Chapter 1, step 2
; Keep writing red until the left mouse button is pressed.

loop:
	move.w	#$0f00,$dff180	; COLOR00 = red
	btst	#6,$bfe001	; test bit 6 of CIA-A port A (left mouse button)
	bne.s	loop		; bit is 1 = not pressed: go round again
	rts			; bit is 0 = pressed: back to AsmPro
