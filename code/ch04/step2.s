; From Zero to Demo - Chapter 4, step 2
; WAIT for a line, then MOVE: sky, a white horizon, sea.

	INCLUDE	"ZERO:common/startup.s"

main:
	move.l	#copper,$dff080	; COP1LC
	move.w	#0,$dff088	; COPJMP1
	move.w	#$8280,$dff096	; DMACON: copper on
wait:
	btst	#6,$bfe001
	bne.s	wait
	rts

	SECTION	copperlist,DATA_C
copper:
	dc.w	$0180,$006c	; sky blue
	dc.w	$9007,$fffe	; WAIT for line $90
	dc.w	$0180,$0fff	; white
	dc.w	$9107,$fffe	; WAIT for line $91
	dc.w	$0180,$0037	; deep sea blue
	dc.w	$ffff,$fffe	; end
