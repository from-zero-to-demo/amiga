; From Zero to Demo - Chapter 11, step 2
; Copper bars swinging on a sine wave.

	INCLUDE	"ZERO:common/startup.s"

NBARS	= 4
BARH	= 15		; each bar is 15 lines tall
BARMID	= 120		; the middle of the swing...
BARAMP	= 100		; ...and how far up and down it goes
BARGAP	= 20		; the bars are 20 steps apart round the circle
BARSPEED = 2		; steps per frame

main:
	bsr	makesine
	bsr	makebarlist
	move.l	#copper,$dff080
	move.w	#0,$dff088
	move.w	#$83c0,$dff096	; DMACON: DMAEN + BPLEN + COPEN + BLTEN

frame:
	bsr	waitframe
	bsr	drawbars
	btst	#6,$bfe001
	bne.s	frame
	rts

; drawbars: work out where the bars are and fill in barlist's colours.
; Changes d0-d7, a0-a3.
drawbars:
	lea	lines,a0	; clear the colour of every line
	move.w	#256/2-1,d7
dbclear:
	clr.l	(a0)+
	dbf	d7,dbclear
	lea	sine,a1
	lea	barcolours,a2
	move.w	barphase,d6	; d6 = this bar's step round the circle
	moveq	#NBARS-1,d7
dbbar:
	move.w	d6,d0
	add.w	d0,d0
	move.w	(a1,d0.w),d1	; sin, 16384 = 1.0...
	muls.w	#BARAMP,d1	; ...times the swing...
	moveq	#14,d0
	asr.l	d0,d1		; ...divided by 16384
	add.w	#BARMID,d1	; d1 = the bar's top line
	lea	lines,a3
	add.w	d1,d1
	add.w	d1,a3
	moveq	#BARH-1,d5
dbline:
	move.w	(a2)+,(a3)+	; this bar's colours, line by line
	dbf	d5,dbline
	add.w	#BARGAP,d6	; the next bar is further round the circle
	and.w	#255,d6
	dbf	d7,dbbar
	lea	lines,a0	; copy the colours into the copper list
	lea	barlist+6,a1	; (the colour word of the first MOVE)
	move.w	#256-1,d7
dbcopy:
	move.w	(a0)+,(a1)
	addq.l	#8,a1
	cmp.w	#256-212,d7	; just past line 211: skip the extra WAIT
	bne.s	dbnext
	addq.l	#4,a1
dbnext:
	dbf	d7,dbcopy
	move.w	barphase,d0	; next frame, start a little further round
	addq.w	#BARSPEED,d0
	and.w	#255,d0
	move.w	d0,barphase
	rts

barphase:	dc.w	0
barcolours:		; 15 lines per bar: dark, bright, dark
	dc.w	$0200,$0410,$0611,$0821,$0921,$0b22,$0d32,$0f32,$0d32,$0b22,$0921,$0821,$0611,$0410,$0200
	dc.w	$0020,$0141,$0162,$0282,$0292,$02b3,$03d4,$03f4,$03d4,$02b3,$0292,$0282,$0162,$0141,$0020
	dc.w	$0012,$0124,$0126,$0238,$0249,$024b,$035d,$036f,$035d,$024b,$0249,$0238,$0126,$0124,$0012
	dc.w	$0220,$0430,$0641,$0861,$0981,$0b92,$0da2,$0fc2,$0da2,$0b92,$0981,$0861,$0641,$0430,$0220

; makebarlist: write a WAIT and a COLOR00 move for each of the 256 lines
; into barlist. Line 212 is the 256th line of the frame: the copper needs a
; WAIT for the end of line 255 first. Changes d0, d7, a0.
makebarlist:
	lea	barlist,a0
	move.w	#$2c07,d0	; the first line's WAIT: line $2c, at the left
	move.w	#256-1,d7
mbl:
	cmp.w	#$0007,d0	; has the line number gone past 255?
	bne.s	mblwait
	move.l	#$ffdffffe,(a0)+	; yes: wait for the end of line 255
mblwait:
	move.w	d0,(a0)+	; WAIT for this line
	move.w	#$fffe,(a0)+
	move.w	#$0180,(a0)+	; MOVE to COLOR00...
	move.w	#$0000,(a0)+	; ...the colour, filled in every frame
	add.w	#$0100,d0	; the next line
	dbf	d7,mbl
	move.l	#$fffffffe,(a0)+	; the end of the copper list
	rts

; makesine: fill the sine table: 256 steps round the circle, 16384 = 1.0.
; A point (x, y) starts at (1, 0) and is turned a little at a time:
;   x = x - y * e,  then  y = y + x * e,  with e = 2 * pi / 256.
; Changes d0, d1, d2, d7, a0.
E	= 1608		; 2 * pi / 256 = 0.0245, times 65536
makesine:
	lea	sine,a0
	move.w	#16384,d0	; x = 1.0
	moveq	#0,d1		; y = 0
	move.w	#256-1,d7
msloop:
	move.w	d1,(a0)+	; y is the sine
	move.w	d1,d2
	muls.w	#E,d2		; y * e, as a 16.16 number...
	add.l	#$8000,d2	; ...rounded...
	swap	d2		; ...to a whole number
	sub.w	d2,d0		; x = x - y * e
	move.w	d0,d2
	muls.w	#E,d2
	add.l	#$8000,d2
	swap	d2
	add.w	d2,d1		; y = y + x * e
	dbf	d7,msloop
	rts

	SECTION	copperlist,DATA_C
copper:
	dc.w	$0100,$0200	; BPLCON0: no bitplanes, only colour 0
	dc.w	$01fc,$0000
barlist:
	ds.l	2*256+1+1	; 256 WAITs and MOVEs, the extra WAIT, the end

	SECTION	tables,BSS
sine:	ds.w	256		; sin(0) to sin(255/256 of a turn), 16384 = 1.0
lines:	ds.w	256		; the colour of each line
