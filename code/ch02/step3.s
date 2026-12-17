; From Zero to Demo - Chapter 2, step 3
; Where is the beam? Use the line number as the colour.

	moveq	#0,d0		; clear all of d0
loop:
	move.b	$dff006,d0	; VHPOSR's first byte: the line the beam is on
	move.w	d0,$dff180	; COLOR00 = line number
	btst	#6,$bfe001	; left mouse button pressed?
	bne.s	loop		; no: keep going
	rts
