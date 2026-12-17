; From Zero to Demo - Chapter 1, exercise 1 (one possible answer)
; Are we on AGA? Green = yes, red = no.

loop:
	move.w	$dff07c,d0	; read the display chip ID register
	cmp.b	#$f8,d0		; Lisa (AGA) answers $f8 in the low byte
	beq.s	aga		; equal: it's AGA
	move.w	#$0f00,$dff180	; not AGA: red
	bra.s	check
aga:
	move.w	#$00f0,$dff180	; AGA: green
check:
	btst	#6,$bfe001
	bne.s	loop
	rts
