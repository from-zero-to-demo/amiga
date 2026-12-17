; From Zero to Demo - Chapter 17, exercise 2 (one possible answer)
; A rotozoomer: a texture turned and zoomed, every pixel looked up, through
; the same c2p.

	INCLUDE	"ZERO:common/startup.s"

PLANE	= 40*128	; one bitplane: 320 x 128 (each line shown twice)
CHUNKYW	= 320
CHUNKYH	= 128

main:
	bsr	makesine
	bsr	makedoubler
	bsr	maketexture
	lea	palette,a0
	bsr	loadpalette
	move.l	#planebuf,d0	; the two screens, each on a multiple of 8
	bsr	align8
	move.l	d0,screen1
	add.l	#PLANE*8,d0
	move.l	d0,screen2
	move.l	screen1,a0	; clear both
	move.w	#PLANE*8*2/4-1,d7
clear:
	clr.l	(a0)+
	dbf	d7,clear
	move.l	screen1,d0
	bsr	show
	move.l	#copper,$dff080
	move.w	#0,$dff088
	move.w	#$8380,$dff096	; DMACON: DMAEN + BPLEN + COPEN
	bsr	readtod
	move.l	d0,starttime
frame:
	lea	sine,a2	; zoom = 384 + sin * 256: between 128 and 640
	move.w	frame2,d0
	and.w	#255,d0
	add.w	d0,d0
	move.w	(a2,d0.w),d0
	asr.w	#6,d0
	add.w	#384,d0
	move.w	d0,zoom
	bsr	roto		; the chunky picture...
	lea	chunky,a0
	move.l	screen2,a1
	bsr	c2p		; ...into the hidden screen
	bsr	waitframe
	move.l	screen2,d0	; show it, and swap
	bsr	show
	move.l	screen1,d0
	move.l	screen2,screen1
	move.l	d0,screen2
	addq.w	#2,angle	; turn a little more
	addq.w	#1,frame2
	addq.l	#1,updates
	btst	#6,$bfe001
	bne.s	frame
	bsr	readtod		; how many frames did it all take?
	sub.l	starttime,d0
	move.l	d0,frames
	move.w	#$0000,$dff1fc	; FMODE back to 0
	rts

starttime:	dc.l	0
frames:		dc.l	0	; frames that went by...
updates:	dc.l	0	; ...and pictures we made in them
screen1:	dc.l	0
screen2:	dc.l	0

; readtod: d0 = CIA-A's time-of-day counter, which counts frames by itself.
; (Reading the top byte first holds the count still until the bottom byte
; is read.)
readtod:
	moveq	#0,d0
	move.b	$bfea01,d0	; bits 16-23
	lsl.l	#8,d0
	move.b	$bfe901,d0	; bits 8-15
	lsl.l	#8,d0
	move.b	$bfe801,d0	; bits 0-7
	rts

; c2p: chunky to planar. Turn the CHUNKYW x CHUNKYH bytes at a0 (one byte
; per pixel) into 8 bitplanes at a1, 16 pixels at a time. Each "merge"
; swaps groups of bits between two registers; after five rounds of them,
; each register holds two planes' 16 bits. Changes d0-d7, a0-a2.
c2p:
	lea	4*PLANE(a1),a2	; a2: planes 4-7 (a1: planes 0-3)
	move.w	#CHUNKYW*CHUNKYH/16-1,d7
c2ploop:
	movem.l	(a0)+,d0-d3	; 16 pixels: 4 in each register
	move.l	d2,d4		; merge d0 and d2, 8-bit groups
	lsr.l	#8,d4
	eor.l	d0,d4
	and.l	#$00ff00ff,d4
	eor.l	d4,d0
	lsl.l	#8,d4
	eor.l	d4,d2
	move.l	d3,d4		; merge d1 and d3, 8-bit groups
	lsr.l	#8,d4
	eor.l	d1,d4
	and.l	#$00ff00ff,d4
	eor.l	d4,d1
	lsl.l	#8,d4
	eor.l	d4,d3
	move.l	d2,d4		; merge d0 and d2, 1-bit groups
	lsr.l	#1,d4
	eor.l	d0,d4
	and.l	#$55555555,d4
	eor.l	d4,d0
	lsl.l	#1,d4
	eor.l	d4,d2
	move.l	d3,d4		; merge d1 and d3, 1-bit groups
	lsr.l	#1,d4
	eor.l	d1,d4
	and.l	#$55555555,d4
	eor.l	d4,d1
	lsl.l	#1,d4
	eor.l	d4,d3
	move.l	d2,d4		; merge d0 and d2, 16-bit groups
	swap	d4
	eor.l	d0,d4
	and.l	#$0000ffff,d4
	eor.l	d4,d0
	swap	d4
	eor.l	d4,d2
	move.l	d3,d4		; merge d1 and d3, 16-bit groups
	swap	d4
	eor.l	d1,d4
	and.l	#$0000ffff,d4
	eor.l	d4,d1
	swap	d4
	eor.l	d4,d3
	move.l	d2,d4		; merge d0 and d2, 2-bit groups
	lsr.l	#2,d4
	eor.l	d0,d4
	and.l	#$33333333,d4
	eor.l	d4,d0
	lsl.l	#2,d4
	eor.l	d4,d2
	move.l	d3,d4		; merge d1 and d3, 2-bit groups
	lsr.l	#2,d4
	eor.l	d1,d4
	and.l	#$33333333,d4
	eor.l	d4,d1
	lsl.l	#2,d4
	eor.l	d4,d3
	move.l	d1,d4		; merge d0 and d1, 4-bit groups
	lsr.l	#4,d4
	eor.l	d0,d4
	and.l	#$0f0f0f0f,d4
	eor.l	d4,d0
	lsl.l	#4,d4
	eor.l	d4,d1
	move.l	d3,d4		; merge d2 and d3, 4-bit groups
	lsr.l	#4,d4
	eor.l	d2,d4
	and.l	#$0f0f0f0f,d4
	eor.l	d4,d2
	lsl.l	#4,d4
	eor.l	d4,d3
	move.w	d0,2*PLANE(a2)	; d0 = planes 7 and 6
	swap	d0
	move.w	d0,3*PLANE(a2)
	move.w	d2,0*PLANE(a2)	; d2 = planes 5 and 4
	swap	d2
	move.w	d2,1*PLANE(a2)
	move.w	d1,2*PLANE(a1)	; d1 = planes 3 and 2
	swap	d1
	move.w	d1,3*PLANE(a1)
	move.w	d3,(a1)+	; d3 = planes 1 and 0
	swap	d3
	move.w	d3,PLANE-2(a1)
	addq.l	#2,a2		; the next 16 pixels
	dbf	d7,c2ploop
	rts

; maketexture: a 256 x 256 texture, one byte per texel: x xor y, a classic
maketexture:
	lea	texture,a0
	moveq	#0,d1		; d1 = y
mty2:
	moveq	#0,d0		; d0 = x
mtx2:
	move.b	d0,d2
	eor.b	d1,d2
	move.b	d2,(a0)+
	addq.b	#1,d0
	bne.s	mtx2		; 256 of them (the byte wraps to 0)
	addq.b	#1,d1
	bne.s	mty2
	rts

; roto: draw the texture into the chunky buffer, turned by angle and scaled
; by zoom. Along a line, each pixel steps (du, dv) = zoom * (cos, sin)
; through the texture; each line starts a step (-dv, du) * 2 further on
; (twice, because each chunky line is shown twice). u and v are 8.8 fixed
; point: the top byte is the texel. Changes d0-d7, a0-a2.
roto:
	lea	sine,a2
	move.w	angle,d0	; cos(angle) * zoom / 16384 -> du (8.8)
	add.w	#64,d0
	and.w	#255,d0
	add.w	d0,d0
	move.w	(a2,d0.w),d4
	muls.w	zoom,d4
	moveq	#14,d1
	asr.l	d1,d4		; d4 = du
	move.w	angle,d0	; sin(angle) * zoom / 16384 -> dv
	and.w	#255,d0
	add.w	d0,d0
	move.w	(a2,d0.w),d5
	muls.w	zoom,d5
	asr.l	d1,d5		; d5 = dv
	move.w	d4,d0		; start in the top left corner:
	muls.w	#-CHUNKYW/2,d0	; u = -160 du + 128 dv (= -64 lines * -2 dv)
	move.w	d5,d1
	muls.w	#CHUNKYH,d1
	add.l	d1,d0
	move.w	d0,ustart
	move.w	d5,d0		; v = -160 dv - 128 du
	muls.w	#-CHUNKYW/2,d0
	move.w	d4,d1
	muls.w	#-CHUNKYH,d1
	add.l	d1,d0
	move.w	d0,vstart
	move.w	frame2,d0	; and drift across the texture
	lsl.w	#8,d0
	add.w	d0,ustart
	lea	chunky,a0
	lea	texture,a1
	moveq	#0,d0		; d0's top word stays 0: it's an index
	move.w	#CHUNKYH-1,d7
roline:
	move.w	ustart,d2	; this line's start
	move.w	vstart,d3
	move.w	#CHUNKYW-1,d6
ropixel:
	add.w	d4,d2		; u += du
	add.w	d5,d3		; v += dv
	move.w	d3,d0		; the texel: v's top byte...
	move.w	d2,d1
	lsr.w	#8,d1
	move.b	d1,d0		; ...and u's top byte
	move.b	(a1,d0.l),(a0)+
	dbf	d6,ropixel
	move.w	d5,d0		; the next line: (-dv, du) * 2 on
	add.w	d0,d0
	sub.w	d0,ustart
	move.w	d4,d0
	add.w	d0,d0
	add.w	d0,vstart
	moveq	#0,d0
	dbf	d7,roline
	rts

angle:	dc.w	0
zoom:	dc.w	256		; 256 = 1 texel a pixel
frame2:	dc.w	0
ustart:	dc.w	0
vstart:	dc.w	0

; makedoubler: build a copper list that shows every line twice: on even
; lines the modulos are -40, so the next line fetches the same data again.
; Changes d0, d7, a0.
makedoubler:
	lea	doubler,a0
	move.w	#$2c07,d0	; the first line's WAIT
	moveq	#0,d7		; d7 = the line, 0-255
mdline:
	cmp.w	#$0007,d0	; line 256?
	bne.s	mdnowrap
	move.l	#$ffdffffe,(a0)+
mdnowrap:
	move.w	d0,(a0)+	; WAIT for the line
	move.w	#$fffe,(a0)+
	move.w	#-40,d1		; even line: show this line again
	btst	#0,d7
	beq.s	mdeven
	moveq	#0,d1		; odd line: on to the next
mdeven:
	move.w	#$0108,(a0)+	; BPL1MOD
	move.w	d1,(a0)+
	move.w	#$010a,(a0)+	; BPL2MOD
	move.w	d1,(a0)+
	add.w	#$0100,d0
	addq.w	#1,d7
	cmp.w	#256,d7
	bne.s	mdline
	move.l	#$fffffffe,(a0)+
	rts

; align8: round the address d0 up to a multiple of 8
align8:
	addq.l	#7,d0
	and.w	#$fff8,d0
	rts

; show: point the copper list at the 8 planes starting at d0. Changes d0-d2, a0.
show:
	lea	bplptr+2,a0
	moveq	#8-1,d2
shplane:
	move.l	d0,d1
	swap	d1
	move.w	d1,(a0)
	move.w	d0,4(a0)
	addq.l	#8,a0
	add.l	#PLANE,d0
	dbf	d2,shplane
	rts

; loadpalette: load all 256 colours from the table at a0 ($00RRGGBB each),
; 32 at a time: BPLCON3's top three bits choose which 32 (the bank).
; Changes d0-d7, a0, a1.
loadpalette:
	moveq	#0,d7		; d7 = the colour number
lpcolour:
	move.l	(a0)+,d0
	bsr	split
	move.w	d7,d6
	lsr.w	#5,d6		; the bank: colour / 32...
	ror.w	#3,d6		; ...in BPLCON3's top three bits
	or.w	#$0c00,d6
	move.w	d7,d0
	and.w	#31,d0
	add.w	d0,d0
	lea	$dff180,a1
	add.w	d0,a1		; COLORxx: colour mod 32
	move.w	d6,$dff106	; BPLCON3: this bank, high nibbles
	move.w	d1,(a1)
	or.w	#$0200,d6	; LOCT: low nibbles
	move.w	d6,$dff106
	move.w	d2,(a1)
	addq.w	#1,d7
	cmp.w	#256,d7
	bne.s	lpcolour
	move.w	#$0c00,$dff106	; back to bank 0, high nibbles
	rts

; split: turn a 24-bit colour d0 = $00RRGGBB into two 12-bit halves:
; d1 = the high nibbles $0RGB, d2 = the low nibbles $0RGB. Changes d0-d5.
split:
	moveq	#0,d1
	moveq	#0,d2
	moveq	#0,d4		; d4 = where this colour's nibble goes: 0, 4, 8
	moveq	#3-1,d3		; blue, then green, then red
spbyte:
	move.w	d0,d5
	and.w	#$0f,d5		; the low nibble...
	lsl.w	d4,d5
	or.w	d5,d2		; ...into d2
	move.w	d0,d5
	lsr.w	#4,d5
	and.w	#$0f,d5		; the high nibble...
	lsl.w	d4,d5
	or.w	d5,d1		; ...into d1
	lsr.l	#8,d0		; the next byte
	addq.w	#4,d4
	dbf	d3,spbyte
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

palette:			; 256 colours that go round smoothly: 255 runs into 0
	dc.l	$030c19,$030c19,$030b1a,$040b1a
	dc.l	$040b1b,$040b1c,$040b1e,$040b20
	dc.l	$050b22,$050b24,$050b27,$060b29
	dc.l	$060b2c,$070b30,$070a33,$080a37
	dc.l	$080a3b,$09093f,$0b0a43,$0d0a47
	dc.l	$0f0b4c,$120c51,$150c56,$180d5b
	dc.l	$1b0e60,$1f0f65,$23106a,$271070
	dc.l	$2b1175,$2f127b,$341381,$391486
	dc.l	$3e158c,$441591,$491697,$4f179d
	dc.l	$5518a2,$5b19a8,$621aad,$691ab2
	dc.l	$6f1bb8,$761cbd,$7d1dc2,$841dc7
	dc.l	$8c1ecc,$931fd0,$9a1fd5,$a220d9
	dc.l	$a921dd,$b121e1,$b822e4,$bf22e8
	dc.l	$c723eb,$ce23ee,$d524f1,$dc24f3
	dc.l	$e324f6,$ea25f8,$f125fa,$f725fb
	dc.l	$fc25fb,$fd26f7,$fe26f2,$fe26ee
	dc.l	$ff26e9,$fe26e4,$fe26de,$fd26d9
	dc.l	$fc25d3,$fb25cd,$fa25c6,$f825c0
	dc.l	$f624ba,$f324b3,$f124ac,$ee23a6
	dc.l	$eb239f,$e82298,$e42291,$e1218a
	dc.l	$dd2184,$d9207d,$d51f76,$d01f6f
	dc.l	$cc1e69,$c71d62,$c21d5c,$bd1c56
	dc.l	$b81b50,$b21a4a,$ad1a44,$a8193f
	dc.l	$a2183a,$9d1734,$971630,$91152b
	dc.l	$8c1526,$861422,$81131e,$7b121a
	dc.l	$751117,$701013,$6a1010,$65100f
	dc.l	$60110e,$5b120d,$56130c,$51130c
	dc.l	$4c140b,$47140a,$43140a,$3f1409
	dc.l	$3b1408,$371308,$331307,$301307
	dc.l	$2c1206,$291206,$271105,$241105
	dc.l	$221105,$201004,$1e1004,$1c1004
	dc.l	$1b1004,$1a1004,$1a1003,$191003
	dc.l	$191003,$191103,$1a1203,$1a1304
	dc.l	$1b1404,$1c1504,$1e1704,$201904
	dc.l	$221c05,$241e05,$272105,$292406
	dc.l	$2c2806,$302c07,$333007,$373408
	dc.l	$3b3908,$3f3f09,$42430a,$45470a
	dc.l	$484c0b,$4a510c,$4d560c,$505b0d
	dc.l	$53600e,$55650f,$576a10,$5a7010
	dc.l	$5c7511,$5e7b12,$5f8113,$618614
	dc.l	$628c15,$639115,$649716,$649d17
	dc.l	$65a218,$65a819,$65ad1a,$64b21a
	dc.l	$64b81b,$63bd1c,$61c21d,$60c71d
	dc.l	$5ecc1e,$5cd01f,$5ad51f,$57d920
	dc.l	$54dd21,$51e121,$4ee422,$4be822
	dc.l	$47eb23,$43ee23,$3ff124,$3bf324
	dc.l	$37f624,$32f825,$2efa25,$29fb25
	dc.l	$25fc27,$26fd2c,$26fe31,$26fe36
	dc.l	$26ff3b,$26fe40,$26fe45,$26fd4a
	dc.l	$25fc4f,$25fb54,$25fa58,$25f85c
	dc.l	$24f661,$24f365,$24f168,$23ee6c
	dc.l	$23eb6f,$22e872,$22e475,$21e178
	dc.l	$21dd7a,$20d97c,$1fd57e,$1fd07f
	dc.l	$1ecc81,$1dc782,$1dc282,$1cbd83
	dc.l	$1bb883,$1ab283,$1aad82,$19a881
	dc.l	$18a280,$179d7f,$16977e,$15917c
	dc.l	$158c7a,$148678,$138175,$127b73
	dc.l	$117570,$10706d,$106a6a,$0f6465
	dc.l	$0e5d60,$0d565b,$0c4f56,$0c4951
	dc.l	$0b434c,$0a3e47,$0a3943,$09343f
	dc.l	$082f3b,$082b37,$072733,$072430
	dc.l	$06202c,$061d29,$051a27,$051824
	dc.l	$051622,$041420,$04121e,$04111c
	dc.l	$040f1b,$040e1a,$030d1a,$030d19

	SECTION	copperlist,DATA_C
copper:
	dc.w	$008e,$2c81	; DIWSTRT
	dc.w	$0090,$2cc1	; DIWSTOP
	dc.w	$0092,$0038	; DDFSTRT
	dc.w	$0094,$00a0	; DDFSTOP: FMODE 3
	dc.w	$0100,$0210	; BPLCON0: 8 bitplanes
	dc.w	$0102,$0000
	dc.w	$0104,$0000
	dc.w	$0106,$0c00	; BPLCON3
	dc.w	$01fc,$0003	; FMODE: 64-bit fetch
bplptr:
	dc.w	$00e0,$0000	; BPL1PTH
	dc.w	$00e2,$0000	; BPL1PTL
	dc.w	$00e4,$0000	; BPL2PTH
	dc.w	$00e6,$0000	; BPL2PTL
	dc.w	$00e8,$0000	; BPL3PTH
	dc.w	$00ea,$0000	; BPL3PTL
	dc.w	$00ec,$0000	; BPL4PTH
	dc.w	$00ee,$0000	; BPL4PTL
	dc.w	$00f0,$0000	; BPL5PTH
	dc.w	$00f2,$0000	; BPL5PTL
	dc.w	$00f4,$0000	; BPL6PTH
	dc.w	$00f6,$0000	; BPL6PTL
	dc.w	$00f8,$0000	; BPL7PTH
	dc.w	$00fa,$0000	; BPL7PTL
	dc.w	$00fc,$0000	; BPL8PTH
	dc.w	$00fe,$0000	; BPL8PTL
doubler:
	ds.l	256*3+1+1	; each line: WAIT, BPL1MOD, BPL2MOD; line 256's WAIT; the end

	SECTION	chipdata,BSS_C
planebuf:
	ds.b	PLANE*8*2+8	; two screens of 8 planes, and room to line them up

	SECTION	fastdata,BSS
chunky:	ds.b	CHUNKYW*CHUNKYH	; one byte per pixel
sine:	ds.w	256
texture:	ds.b	256*256
