; From Zero to Demo - Chapter 18, p2-scroller.s
; Part 2: logo, sine scroller and copper bars (Chapter 11, step 4).
; Every label here starts with "p2", so nothing clashes with the other parts.
; Changed for the demo: a new message, the bars jump on every kick drum
; (as in Chapter 13, exercise 2), and the mouse test is now partdone.

	SECTION	p2code,CODE

p2PLANE	= 40*256
p2LOGOTOP	= 40
p2LOGOROWS = 10
p2SLINE	= 42		; the strip: 20 words, plus the hidden one
p2SPEED	= 2
p2LASTMASK = $3fff
p2NCHARS	= 59
p2WAVEAMP	= 32		; the wave goes 32 lines up and down
p2WAVESTEP = 2		; steps round the circle from one column to the next
p2WAVESPEED = 4		; steps per frame
p2WAVEMID	= 180
p2NBARS	= 4
p2BARH	= 15		; each bar is 15 lines tall
p2BARMID	= 120
p2BARAMP	= 100
p2BARGAP	= 20
p2BARSPEED = 2

p2main:
	move.w	#$8240,$dff096	; blitter on, for the clears
	bsr	p2waitblit
	move.w	#$0100,$dff040	; clear the logo's planes and both scroller planes
	move.w	#$0000,$dff042
	move.l	#p2logoplanes,$dff054
	move.w	#0,$dff066
	move.w	#(512<<6)+20,$dff058	; the logo's two planes...
	bsr	p2waitblit
	move.l	#p2screen1,$dff054
	move.w	#(512<<6)+20,$dff058	; ...and the scroller's two
	bsr	p2waitblit
	move.l	#p2strip,$dff054
	move.w	#(16<<6)+p2SLINE/2,$dff058
	bsr	p2waitblit
	bsr	p2makesine
	bsr	p2makebig
	bsr	p2makebarlist
	lea	p2logo,a0		; the logo (Chapter 5) in planes 1 and 2
	lea	p2logoplanes+p2LOGOTOP*40,a1
	moveq	#p2LOGOROWS-1,d7
p2row:
	moveq	#40-1,d6
p2char:
	move.b	(a0)+,d0
	sub.b	#'0',d0
	ble.s	p2next
	move.l	a1,a2
	moveq	#8-1,d5
p2block:
	btst	#0,d0
	beq.s	p2no1
	move.b	#$ff,(a2)
p2no1:
	btst	#1,d0
	beq.s	p2no2
	move.b	#$ff,p2PLANE(a2)
p2no2:
	add.w	#40,a2
	dbf	d5,p2block
p2next:
	addq.l	#1,a1
	dbf	d6,p2char
	add.w	#7*40,a1
	dbf	d7,p2row
	move.l	#p2logoplanes,d0
	move.w	d0,p2bplptr+6
	swap	d0
	move.w	d0,p2bplptr+2
	move.l	#p2logoplanes+p2PLANE,d0
	move.w	d0,p2bplptr+14
	swap	d0
	move.w	d0,p2bplptr+10
	move.l	#p2screen1,d0
	bsr	p2show
	move.l	#p2copper,$dff080
	move.w	#0,$dff088
	move.w	#$83c0,$dff096	; DMACON: DMAEN + BPLEN + COPEN + BLTEN

p2frame:
	jsr	waitframe
	move.l	p2drawing,d0	; show what we drew last frame
	bsr	p2show
	move.l	p2showing,d1
	move.l	d0,p2showing
	move.l	d1,p2drawing
	tst.w	mbeat		; (demo) a kick drum since last frame?
	beq.s	p2nobeat
	clr.w	mbeat
	move.w	p2barphase,d0	; yes: the bars jump 24 steps on
	add.w	#24,d0
	and.w	#255,d0
	move.w	d0,p2barphase
p2nobeat:
	bsr	p2drawbars	; the copper bars, before the copper reaches them
	bsr	p2scrollstrip
	move.l	p2drawing,a0
	bsr	p2clearband
	move.l	p2drawing,a0
	bsr	p2sinecols
	jsr	partdone	; (demo) time for the next part, or a click?
	beq	p2frame
	bsr	p2waitblit
	rts

p2showing:	dc.l	p2screen1
p2drawing:	dc.l	p2screen2

; show: point plane 3 at the scroller plane d0. Changes d1.
p2show:
	move.l	d0,d1
	move.w	d1,p2bplptr+22
	swap	d1
	move.w	d1,p2bplptr+18
	rts

; drawbars: work out where the bars are and fill in barlist's colours.
; Changes d0-d7, a0-a3.
p2drawbars:
	lea	p2lines,a0	; clear the colour of every line
	move.w	#256/2-1,d7
p2dbclear:
	clr.l	(a0)+
	dbf	d7,p2dbclear
	lea	p2sine,a1
	lea	p2barcolours,a2
	move.w	p2barphase,d6	; d6 = this bar's step round the circle
	moveq	#p2NBARS-1,d7
p2dbbar:
	move.w	d6,d0
	add.w	d0,d0
	move.w	(a1,d0.w),d1	; sin, 16384 = 1.0...
	muls.w	#p2BARAMP,d1	; ...times the swing...
	moveq	#14,d0
	asr.l	d0,d1		; ...divided by 16384
	add.w	#p2BARMID,d1	; d1 = the bar's top line
	lea	p2lines,a3
	add.w	d1,d1
	add.w	d1,a3
	moveq	#p2BARH-1,d5
p2dbline:
	move.w	(a2)+,(a3)+	; this bar's colours, line by line
	dbf	d5,p2dbline
	add.w	#p2BARGAP,d6	; the next bar is further round the circle
	and.w	#255,d6
	dbf	d7,p2dbbar
	lea	p2lines,a0	; copy the colours into the copper list
	lea	p2barlist+6,a1	; (the colour word of the first MOVE)
	move.w	#256-1,d7
p2dbcopy:
	move.w	(a0)+,(a1)
	addq.l	#8,a1
	cmp.w	#256-212,d7	; just past line 211: skip the extra WAIT
	bne.s	p2dbnext
	addq.l	#4,a1
p2dbnext:
	dbf	d7,p2dbcopy
	move.w	p2barphase,d0	; next frame, start a little further round
	addq.w	#p2BARSPEED,d0
	and.w	#255,d0
	move.w	d0,p2barphase
	rts

p2barphase:	dc.w	0
p2barcolours:		; 15 lines per bar: dark, bright, dark
	dc.w	$0200,$0410,$0611,$0821,$0921,$0b22,$0d32,$0f32,$0d32,$0b22,$0921,$0821,$0611,$0410,$0200
	dc.w	$0020,$0141,$0162,$0282,$0292,$02b3,$03d4,$03f4,$03d4,$02b3,$0292,$0282,$0162,$0141,$0020
	dc.w	$0012,$0124,$0126,$0238,$0249,$024b,$035d,$036f,$035d,$024b,$0249,$0238,$0126,$0124,$0012
	dc.w	$0220,$0430,$0641,$0861,$0981,$0b92,$0da2,$0fc2,$0da2,$0b92,$0981,$0861,$0641,$0430,$0220

; makebarlist: write a WAIT and a COLOR00 move for each of the 256 lines
; into barlist. Line 212 is the 256th line of the frame: the copper needs a
; WAIT for the end of line 255 first. Changes d0, d7, a0.
p2makebarlist:
	lea	p2barlist,a0
	move.w	#$2c07,d0	; the first line's WAIT: line $2c, at the left
	move.w	#256-1,d7
p2mbl:
	cmp.w	#$0007,d0	; has the line number gone past 255?
	bne.s	p2mblwait
	move.l	#$ffdffffe,(a0)+	; yes: wait for the end of line 255
p2mblwait:
	move.w	d0,(a0)+	; WAIT for this line
	move.w	#$fffe,(a0)+
	move.w	#$0180,(a0)+	; MOVE to COLOR00...
	move.w	#$0000,(a0)+	; ...the colour, filled in every frame
	add.w	#$0100,d0	; the next line
	dbf	d7,p2mbl
	move.l	#$fffffffe,(a0)+	; the end of the copper list
	rts

; sinecols: copy the strip to the plane at a0 in 160 columns, 2 pixels
; wide, each at its own height on the wave. Changes d0-d7, a1-a4.
p2sinecols:
	move.l	a0,a4
	add.l	#p2WAVEMID*40,a4	; a4 = the wave's middle line, x = 0
	bsr	p2waitblit
	move.w	#$0bfa,$dff040	; A, C and D: D = A or C, so the columns add up
	move.w	#$0000,$dff042
	move.w	#p2SLINE-2,$dff064	; BLTAMOD: one word of each strip line
	move.w	#40-2,$dff060	; BLTCMOD
	move.w	#40-2,$dff066	; BLTDMOD
	lea	p2sine,a1
	lea	p2strip,a2	; a2 = the strip's word for this column
	move.w	p2wavephase,d6	; d6 = this column's step round the circle
	moveq	#0,d5		; d5 = the column: 0-159
p2scol:
	move.w	d6,d0
	add.w	d0,d0
	move.w	(a1,d0.w),d1	; sin...
	muls.w	#p2WAVEAMP,d1
	moveq	#14,d0
	asr.l	d0,d1		; ...times the height of the wave
	muls.w	#40,d1		; as a line offset
	move.w	d5,d0
	lsr.w	#3,d0		; 8 columns in a word
	add.w	d0,d0
	add.w	d0,d1
	lea	(a4,d1.l),a3	; a3 = where this column goes
	move.w	d5,d0
	and.w	#7,d0		; which 2 pixels of the word
	add.w	d0,d0
	move.w	#$c000,d2
	lsr.w	d0,d2		; the mask: 2 bits
	bsr	p2waitblit
	move.w	d2,$dff044	; BLTAFWM and BLTALWM: a one-word blit uses both
	move.w	d2,$dff046
	move.l	a2,$dff050	; A: the strip
	move.l	a3,$dff048	; C: the screen...
	move.l	a3,$dff054	; D: ...and back to it
	move.w	#(16<<6)+1,$dff058	; 16 lines, 1 word
	addq.w	#p2WAVESTEP,d6	; the next column, further round the circle
	and.w	#255,d6
	addq.w	#1,d5
	move.w	d5,d0
	and.w	#7,d0
	bne.s	p2scsame
	addq.l	#2,a2		; every 8 columns, the strip's next word
p2scsame:
	cmp.w	#160,d5
	bne.s	p2scol
	move.w	p2wavephase,d0	; next frame, the wave moves on
	addq.w	#p2WAVESPEED,d0
	and.w	#255,d0
	move.w	d0,p2wavephase
	rts

p2wavephase:	dc.w	0

; clearband: clear the lines the wave can reach, in the plane at a0.
; (One line more at each end: our sine goes a hair past 1.0.)
p2clearband:
	bsr	p2waitblit
	move.w	#$0100,$dff040	; D only: D = 0
	move.w	#$0000,$dff042
	move.l	a0,d0
	add.l	#(p2WAVEMID-p2WAVEAMP-1)*40,d0
	move.l	d0,$dff054
	move.w	#0,$dff066
	move.w	#((p2WAVEAMP*2+18)<<6)+20,$dff058
	rts

; scrollstrip: the Chapter 10 scroller, on a strip that isn't shown:
; shift it left SPEED pixels; every 16 pixels, a new letter in the hidden word.
p2scrollstrip:
	bsr	p2waitblit
	move.w	#(p2SPEED<<12)+$09f0,$dff040
	move.w	#$0002,$dff042	; descending
	move.w	#$ffff,$dff044
	move.w	#p2LASTMASK,$dff046
	move.l	#p2strip+16*p2SLINE-2,$dff050
	move.l	#p2strip+16*p2SLINE-2,$dff054
	move.w	#0,$dff064
	move.w	#0,$dff066
	move.w	#(16<<6)+p2SLINE/2,$dff058
	subq.w	#1,p2count
	bne.s	p2ssdone
	move.w	#16/p2SPEED,p2count
	move.l	p2textptr,a0
	moveq	#0,d0
	move.b	(a0)+,d0
	bne.s	p2sschar
	lea	p2message,a0
	move.b	(a0)+,d0
p2sschar:
	move.l	a0,p2textptr
	sub.w	#32,d0
	lsl.w	#5,d0
	lea	p2bigfont,a1
	add.w	d0,a1
	lea	p2strip+40,a2
	bsr	p2waitblit
	moveq	#16-1,d7
p2sscopy:
	move.w	(a1)+,(a2)
	add.w	#p2SLINE,a2
	dbf	d7,p2sscopy
p2ssdone:
	rts

p2count:		dc.w	1
p2textptr:	dc.l	p2message

; makebig: make the 16 x 16 font from the 8 x 8 one: every pixel becomes
; two pixels across, and every line is used twice. Changes d0, d1, d6, d7, a0, a1.
p2makebig:
	lea	p2font,a0
	lea	p2bigfont,a1
	move.w	#p2NCHARS*8-1,d7	; every line of every character
p2mkline:
	move.b	(a0)+,d0	; 8 pixels...
	moveq	#0,d1
	moveq	#8-1,d6
p2mkbit:
	lsl.w	#2,d1		; make room for two pixels
	add.b	d0,d0		; the leftmost pixel falls out into the carry
	bcc.s	p2mkoff
	addq.w	#3,d1		; it was on: two pixels on
p2mkoff:
	dbf	d6,p2mkbit
	move.w	d1,(a1)+	; ...become 16, on two lines
	move.w	d1,(a1)+
	dbf	d7,p2mkline
	rts

; makesine: fill the sine table: 256 steps round the circle, 16384 = 1.0.
; A point (x, y) starts at (1, 0) and is turned a little at a time:
;   x = x - y * e,  then  y = y + x * e,  with e = 2 * pi / 256.
; Changes d0, d1, d2, d7, a0.
p2E	= 1608		; 2 * pi / 256 = 0.0245, times 65536
p2makesine:
	lea	p2sine,a0
	move.w	#16384,d0	; x = 1.0
	moveq	#0,d1		; y = 0
	move.w	#256-1,d7
p2msloop:
	move.w	d1,(a0)+	; y is the sine
	move.w	d1,d2
	muls.w	#p2E,d2		; y * e, as a 16.16 number...
	add.l	#$8000,d2	; ...rounded...
	swap	d2		; ...to a whole number
	sub.w	d2,d0		; x = x - y * e
	move.w	d0,d2
	muls.w	#p2E,d2
	add.l	#$8000,d2
	swap	d2
	add.w	d2,d1		; y = y + x * e
	dbf	d7,p2msloop
	rts

; waitblit: wait until the blitter has finished. Changes no registers.
p2waitblit:
	tst.w	$dff002
p2wbloop:
	btst	#6,$dff002
	bne.s	p2wbloop
	rts

p2message:
	dc.b	"ZERO...   A DEMO FOR THE AMIGA 1200, MADE FROM NOTHING IN THE BOOK "
	dc.b	"FROM ZERO TO DEMO.   EVERY PIXEL, EVERY NOTE AND EVERY LINE OF CODE "
	dc.b	"WAS TYPED IN BY YOU.   CODE: YOU.   GRAPHICS: YOU.   MUSIC: YOU.   "
	dc.b	"GREETINGS TO EVERYONE WHO STILL LOVES THIS MACHINE...          ",0
	even

p2logo:
	dc.b	"........................................"
	dc.b	"..3333333..3333333..333333....33333....."
	dc.b	"...2222112.11222222.1122211..1122211...."
	dc.b	"......1122.112......112..112.112..112..."
	dc.b	".....1122..111111...11111122.112..112..."
	dc.b	"....1122...1122222..1121122..112..112..."
	dc.b	"...1122....112......112.11...112..112..."
	dc.b	"..1111111..1111111..112..11...1111122..."
	dc.b	"...2222222..2222222..22...22...22222...."
	dc.b	"........................................"
	even

p2font:			; 8 x 8: one byte per line, ASCII 32 (space) to 90 (Z)
	dc.b	$00,$00,$00,$00,$00,$00,$00,$00	; space
	dc.b	$18,$18,$18,$18,$18,$00,$18,$00	; !
	dc.b	$6c,$6c,$24,$00,$00,$00,$00,$00	; "
	dc.b	$6c,$fe,$6c,$6c,$fe,$6c,$00,$00	; #
	dc.b	$18,$7e,$c0,$7c,$03,$fc,$18,$00	; $
	dc.b	$c6,$cc,$18,$30,$60,$cc,$8c,$00	; %
	dc.b	$38,$6c,$38,$76,$dc,$cc,$76,$00	; &
	dc.b	$18,$18,$30,$00,$00,$00,$00,$00	; '
	dc.b	$0c,$18,$30,$30,$30,$18,$0c,$00	; (
	dc.b	$30,$18,$0c,$0c,$0c,$18,$30,$00	; )
	dc.b	$00,$66,$3c,$ff,$3c,$66,$00,$00	; *
	dc.b	$00,$18,$18,$7e,$18,$18,$00,$00	; +
	dc.b	$00,$00,$00,$00,$00,$18,$18,$30	; ,
	dc.b	$00,$00,$00,$7e,$00,$00,$00,$00	; -
	dc.b	$00,$00,$00,$00,$00,$18,$18,$00	; .
	dc.b	$03,$06,$0c,$18,$30,$60,$c0,$00	; /
	dc.b	$7c,$c6,$ce,$de,$f6,$e6,$7c,$00	; 0
	dc.b	$18,$38,$18,$18,$18,$18,$7e,$00	; 1
	dc.b	$7c,$c6,$06,$1c,$70,$c0,$fe,$00	; 2
	dc.b	$7c,$c6,$06,$3c,$06,$c6,$7c,$00	; 3
	dc.b	$0e,$1e,$36,$66,$fe,$06,$06,$00	; 4
	dc.b	$fe,$c0,$fc,$06,$06,$c6,$7c,$00	; 5
	dc.b	$3c,$60,$c0,$fc,$c6,$c6,$7c,$00	; 6
	dc.b	$fe,$06,$0c,$18,$30,$30,$30,$00	; 7
	dc.b	$7c,$c6,$c6,$7c,$c6,$c6,$7c,$00	; 8
	dc.b	$7c,$c6,$c6,$7e,$06,$0c,$78,$00	; 9
	dc.b	$00,$18,$18,$00,$18,$18,$00,$00	; :
	dc.b	$00,$18,$18,$00,$18,$18,$30,$00	; ;
	dc.b	$0c,$18,$30,$60,$30,$18,$0c,$00	; <
	dc.b	$00,$00,$7e,$00,$7e,$00,$00,$00	; =
	dc.b	$60,$30,$18,$0c,$18,$30,$60,$00	; >
	dc.b	$7c,$c6,$06,$1c,$18,$00,$18,$00	; ?
	dc.b	$7c,$c6,$de,$de,$dc,$c0,$7c,$00	; @
	dc.b	$38,$6c,$c6,$c6,$fe,$c6,$c6,$00	; A
	dc.b	$fc,$c6,$c6,$fc,$c6,$c6,$fc,$00	; B
	dc.b	$7c,$c6,$c0,$c0,$c0,$c6,$7c,$00	; C
	dc.b	$f8,$cc,$c6,$c6,$c6,$cc,$f8,$00	; D
	dc.b	$fe,$c0,$c0,$f8,$c0,$c0,$fe,$00	; E
	dc.b	$fe,$c0,$c0,$f8,$c0,$c0,$c0,$00	; F
	dc.b	$7c,$c6,$c0,$de,$c6,$c6,$7e,$00	; G
	dc.b	$c6,$c6,$c6,$fe,$c6,$c6,$c6,$00	; H
	dc.b	$7e,$18,$18,$18,$18,$18,$7e,$00	; I
	dc.b	$0e,$06,$06,$06,$c6,$c6,$7c,$00	; J
	dc.b	$c6,$cc,$d8,$f0,$d8,$cc,$c6,$00	; K
	dc.b	$c0,$c0,$c0,$c0,$c0,$c0,$fe,$00	; L
	dc.b	$c6,$ee,$fe,$d6,$c6,$c6,$c6,$00	; M
	dc.b	$c6,$e6,$f6,$de,$ce,$c6,$c6,$00	; N
	dc.b	$7c,$c6,$c6,$c6,$c6,$c6,$7c,$00	; O
	dc.b	$fc,$c6,$c6,$fc,$c0,$c0,$c0,$00	; P
	dc.b	$7c,$c6,$c6,$c6,$d6,$cc,$76,$00	; Q
	dc.b	$fc,$c6,$c6,$fc,$d8,$cc,$c6,$00	; R
	dc.b	$7c,$c6,$c0,$7c,$06,$c6,$7c,$00	; S
	dc.b	$fc,$30,$30,$30,$30,$30,$30,$00	; T
	dc.b	$c6,$c6,$c6,$c6,$c6,$c6,$7c,$00	; U
	dc.b	$c6,$c6,$c6,$c6,$6c,$38,$10,$00	; V
	dc.b	$c6,$c6,$c6,$d6,$fe,$ee,$c6,$00	; W
	dc.b	$c6,$6c,$38,$38,$38,$6c,$c6,$00	; X
	dc.b	$cc,$cc,$cc,$78,$30,$30,$30,$00	; Y
	dc.b	$fe,$06,$0c,$18,$30,$60,$fe,$00	; Z
	even

	SECTION	copperlist,DATA_C
p2copper:
	dc.w	$008e,$2c81	; DIWSTRT
	dc.w	$0090,$2cc1	; DIWSTOP
	dc.w	$0092,$0038	; DDFSTRT
	dc.w	$0094,$00d0	; DDFSTOP
	dc.w	$0100,$3200	; BPLCON0: 3 bitplanes
	dc.w	$0102,$0000
	dc.w	$0104,$0000
	dc.w	$0108,$0000
	dc.w	$010a,$0000
	dc.w	$01fc,$0000
	dc.w	$0182,$0fa0	; colours 1-3: the logo
	dc.w	$0184,$0520
	dc.w	$0186,$0ff8
	dc.w	$0188,$0fff	; colours 4-7: the scroller, in front of the logo
	dc.w	$018a,$0fff
	dc.w	$018c,$0fff
	dc.w	$018e,$0fff
p2bplptr:
	dc.w	$00e0,$0000	; BPL1PTH
	dc.w	$00e2,$0000	; BPL1PTL
	dc.w	$00e4,$0000	; BPL2PTH
	dc.w	$00e6,$0000	; BPL2PTL
	dc.w	$00e8,$0000	; BPL3PTH
	dc.w	$00ea,$0000	; BPL3PTL
p2barlist:
	ds.l	2*256+1+1	; 256 WAITs and MOVEs, the extra WAIT, the end

	SECTION	chipdata,BSS_C
p2logoplanes:
	ds.b	p2PLANE*2
p2screen1:
	ds.b	p2PLANE
p2screen2:
	ds.b	p2PLANE
p2strip:
	ds.b	p2SLINE*16
p2bigfont:
	ds.b	p2NCHARS*32

	SECTION	tables,BSS
p2sine:	ds.w	256		; sin(0) to sin(255/256 of a turn), 16384 = 1.0
p2lines:	ds.w	256		; the colour of each line
