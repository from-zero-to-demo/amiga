; From Zero to Demo - Chapter 4, step 4
; Chapter 2's raster bars, painted by the copper. The CPU is free.

	INCLUDE	"ZERO:common/startup.s"

main:
	bsr	build
	move.l	#copper,$dff080	; COP1LC
	move.w	#0,$dff088	; COPJMP1
	move.w	#$8280,$dff096	; DMACON: copper on
wait:
	btst	#6,$bfe001
	bne.s	wait
	rts

; build: 16 bars of 8 lines from line $50, then black
build:
	lea	copper,a0
	lea	rainbow,a1
	move.l	#$01800000,(a0)+	; black at the top
	move.w	#$50,d1		; d1 = line of the first bar
	moveq	#16-1,d7
bar:
	move.b	d1,(a0)+	; WAIT for line d1
	move.b	#$07,(a0)+
	move.w	#$fffe,(a0)+
	move.w	#$0180,(a0)+	; MOVE the next colour to COLOR00
	move.w	(a1)+,(a0)+
	addq.w	#8,d1		; next bar: 8 lines further down
	dbf	d7,bar
	move.b	d1,(a0)+	; after the last bar...
	move.b	#$07,(a0)+
	move.w	#$fffe,(a0)+
	move.l	#$01800000,(a0)+	; ...black again
	move.l	#$fffffffe,(a0)+	; end
	rts

rainbow:
	dc.w	$0f00,$0f40,$0f80,$0fc0,$0ff0,$0af0,$05f0,$00f0
	dc.w	$00f8,$00ff,$008f,$000f,$040f,$080f,$0c0f,$0f0f

	SECTION	copperlist,BSS_C
copper:
	ds.l	1+16*2+2+1
