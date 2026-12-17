; From Zero to Demo - Chapter 4, exercise 2 (one possible answer)
; The sky fades in from black: the demo's opening.

	INCLUDE	"ZERO:common/startup.s"

main:
	moveq	#0,d3		; d3 = brightness: 0 (black) to 16 (full)
	moveq	#0,d6		; d6 = frame counter
	bsr	build
	move.l	#copper,$dff080	; COP1LC
	move.w	#0,$dff088	; COPJMP1
	move.w	#$8280,$dff096	; DMACON: copper on
frame:
	bsr	waitframe
	cmp.w	#16,d3		; fully bright already?
	beq.s	check		; then leave the list alone
	addq.w	#1,d6
	move.w	d6,d3
	lsr.w	#2,d3		; brightness = frames / 4: about 1.3 seconds in all
	bsr	build
check:
	btst	#6,$bfe001
	bne.s	frame
	rts

; build: the sky gradient from step 3, at brightness d3 (0-16)
build:
	lea	copper,a0
	move.l	#$01800000,(a0)+
	move.w	#$2c,d1
	move.w	#256-1,d7
line:
	cmp.w	#$100,d1
	bne.s	same
	move.l	#$ffdffffe,(a0)+
same:
	move.b	d1,(a0)+
	move.b	#$07,(a0)+
	move.w	#$fffe,(a0)+
	move.w	d1,d0
	sub.w	#$2c,d0
	lsr.w	#4,d0		; shade: 0-15
	mulu.w	d3,d0		; x brightness...
	lsr.w	#4,d0		; ...divided by 16
	move.w	d0,d2
	lsr.w	#1,d0
	lsl.w	#4,d0
	or.w	d0,d2
	lsr.w	#5,d0
	lsl.w	#8,d0
	or.w	d0,d2
	move.w	#$0180,(a0)+
	move.w	d2,(a0)+
	addq.w	#1,d1
	dbf	d7,line
	move.l	#$fffffffe,(a0)+
	rts

	SECTION	copperlist,BSS_C
copper:
	ds.l	1+1+256*2+1
