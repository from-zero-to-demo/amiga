; From Zero to Demo - Chapter 4, step 1
; The smallest copper list: one MOVE, then the end.

	INCLUDE	"ZERO:common/startup.s"

main:
	move.l	#copper,$dff080	; COP1LC: where our copper list starts
	move.w	#0,$dff088	; COPJMP1: start it right now
	move.w	#$8280,$dff096	; DMACON: set DMAEN + COPEN
wait:
	btst	#6,$bfe001	; the CPU has nothing left to do
	bne.s	wait
	rts

	SECTION	copperlist,DATA_C	; copper lists must be in chip RAM
copper:
	dc.w	$0180,$006a	; MOVE $006a to COLOR00 ($dff180)
	dc.w	$ffff,$fffe	; end of the list
