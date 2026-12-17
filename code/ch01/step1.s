; From Zero to Demo - Chapter 1, step 1
; One instruction. Blink and you'll miss it.

	move.w	#$0f00,$dff180	; write $0f00 (red) to COLOR00
	rts			; return to AsmPro
