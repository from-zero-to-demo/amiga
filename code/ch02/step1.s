; From Zero to Demo - Chapter 2, step 1
; Fill the registers, then read them back in AsmPro's register dump.

	moveq	#100,d0		; d0 = 100 (decimal: no $)
	move.l	#$12345678,d1	; d1 = a whole long
	move.l	d1,d2		; copy d1 to d2...
	move.w	#$abcd,d2	; ...then change only d2's low word
	move.l	d1,d3		; copy d1 to d3...
	move.b	#$ff,d3		; ...then change only d3's low byte
	moveq	#-1,d4		; minus one
	move.w	#-2,d6		; minus two, as a word
	lea	store,a0	; a0 = the address of store
	move.l	d1,(a0)		; write d1 into memory, where a0 points
	move.b	(a0),d7		; read back only the first byte
	moveq	#5,d5
	subq.l	#5,d5		; 5 - 5 = 0: look for the Z flag
	rts

store:	dc.l	0		; 4 bytes of memory for us
