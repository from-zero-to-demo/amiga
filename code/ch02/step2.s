; From Zero to Demo - Chapter 2, step 2
; Walk through a table with (a0)+ and count with dbf.

	lea	numbers,a0	; a0 points at the first number
	moveq	#0,d0		; d0 = running total
	moveq	#4-1,d7		; 4 numbers; dbf stops at -1, so start at 3
loop:
	add.w	(a0)+,d0	; add the word a0 points at, then move a0 on by 2
	dbf	d7,loop		; d7 = d7 - 1; not -1 yet? go round again
	rts

numbers:
	dc.w	1,10,100,1000
