; From Zero to Demo - Chapter 4, exercise 1 (one possible answer)
; Copper bars that bounce: the CPU rewrites the list once per frame.

	INCLUDE	"ZERO:common/startup.s"

main:
	move.w	#$2c,d6		; d6 = line of the first bar
	moveq	#1,d5		; d5 = speed: +1 or -1
	bsr	build		; a complete list before the copper starts
	move.l	#copper,$dff080	; COP1LC
	move.w	#0,$dff088	; COPJMP1
	move.w	#$8280,$dff096	; DMACON: copper on
frame:
	bsr	waitframe	; line 300: the copper is done with the bars
	bsr	build		; rewrite the list for the next frame
	add.w	d5,d6
	cmp.w	#$2c,d6		; top of the screen?
	beq.s	turn
	cmp.w	#$7c,d6		; $7c + 128 lines of bars = line $fc: stay above 255
	bne.s	check
turn:
	neg.w	d5
check:
	btst	#6,$bfe001
	bne.s	frame
	rts

; build: 16 bars of 8 lines from line d6, then black
build:
	lea	copper,a0
	lea	rainbow,a1
	move.l	#$01800000,(a0)+
	move.w	d6,d1
	moveq	#16-1,d7
bar:
	move.b	d1,(a0)+
	move.b	#$07,(a0)+
	move.w	#$fffe,(a0)+
	move.w	#$0180,(a0)+
	move.w	(a1)+,(a0)+
	addq.w	#8,d1
	dbf	d7,bar
	move.b	d1,(a0)+
	move.b	#$07,(a0)+
	move.w	#$fffe,(a0)+
	move.l	#$01800000,(a0)+
	move.l	#$fffffffe,(a0)+
	rts

rainbow:
	dc.w	$0f00,$0f40,$0f80,$0fc0,$0ff0,$0af0,$05f0,$00f0
	dc.w	$00f8,$00ff,$008f,$000f,$040f,$080f,$0c0f,$0f0f

	SECTION	copperlist,BSS_C
copper:
	ds.l	1+16*2+2+1
