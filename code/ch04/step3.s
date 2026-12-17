; From Zero to Demo - Chapter 4, step 3
; The CPU writes a copper list: a sky gradient, one WAIT and MOVE per line.

	INCLUDE	"ZERO:common/startup.s"

main:
	bsr	build		; write the list once
	move.l	#copper,$dff080	; COP1LC
	move.w	#0,$dff088	; COPJMP1
	move.w	#$8280,$dff096	; DMACON: copper on
wait:
	btst	#6,$bfe001
	bne.s	wait
	rts

; build: write the copper list at "copper"
build:
	lea	copper,a0
	move.l	#$01800000,(a0)+	; MOVE black to COLOR00 for the top border
	move.w	#$2c,d1		; d1 = line number, from $2c (the first visible line)
	move.w	#256-1,d7	; 256 lines
line:
	cmp.w	#$100,d1	; line 256?
	bne.s	same
	move.l	#$ffdffffe,(a0)+	; yes: first wait for the end of line 255
same:
	move.b	d1,(a0)+	; WAIT: the low 8 bits of the line
	move.b	#$07,(a0)+	;       horizontal position
	move.w	#$fffe,(a0)+	;       mask
	move.w	d1,d0
	sub.w	#$2c,d0		; 0-255 down the screen
	lsr.w	#4,d0		; shade: 0-15, a new one every 16 lines
	move.w	d0,d2		; blue  = shade
	lsr.w	#1,d0
	lsl.w	#4,d0
	or.w	d0,d2		; green = shade/2
	lsr.w	#5,d0
	lsl.w	#8,d0
	or.w	d0,d2		; red   = shade/4
	move.w	#$0180,(a0)+	; MOVE to COLOR00...
	move.w	d2,(a0)+	; ...this colour
	addq.w	#1,d1
	dbf	d7,line
	move.l	#$fffffffe,(a0)+	; end of the list
	rts

	SECTION	copperlist,BSS_C	; chip RAM, starts out empty
copper:
	ds.l	1+1+256*2+1	; black, the extra wait, 256 lines, end
