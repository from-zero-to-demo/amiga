; From Zero to Demo - Chapter 1, exercise 2 (one possible answer)
; Make the stripes taller: wait a little before each new color.

	moveq	#0,d0
loop:
	move.w	d0,$dff180
	addq.w	#1,d0
	move.w	#100,d1		; how long to wait: try 10, 50, 200...
wait:
	subq.w	#1,d1		; count down
	bne.s	wait		; not zero yet: keep counting
	btst	#6,$bfe001
	bne.s	loop
	rts
