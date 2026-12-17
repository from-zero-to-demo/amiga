; From Zero to Demo - Chapter 16, exercise 1 (one possible answer)
; Liquid gold: the logo's 96 face colours cycle, one step a frame, so the
; shading flows through the letters. Not a pixel is redrawn.

	INCLUDE	"ZERO:common/startup.s"

PLANE	= 40*256
LOGOTOP	= 88		; the logo's first line
LOGOROWS = 10

main:
	bsr	setplanes
	lea	palette,a0
	bsr	loadpalette
	bsr	drawlogo
	move.l	#copper,$dff080
	move.w	#0,$dff088
	move.w	#$8380,$dff096	; DMACON: DMAEN + BPLEN + COPEN
frame:
	bsr	waitframe
	bsr	cycle
	btst	#6,$bfe001
	bne.s	frame
	move.w	#$0000,$dff1fc	; FMODE back to 0 for the OS
	rts

; drawlogo: draw the logo's art (Chapter 5) pixel by pixel, each pixel in
; its own colour:
;   art 1 (the face): 72 + y + 7 - dx - dy: a gradient down the logo, each
;                     block lit from the top left
;   art 2 (the shadow): 192 + y / 4
;   art 3 (the edge):   224 + y / 4
; (y = 0-79 down the logo; dx, dy = 0-7 inside each block)
drawlogo:
	lea	logo,a2
	moveq	#0,d7		; d7 = the block row, 0-9
dlrow:
	moveq	#0,d6		; d6 = the block column, 0-39
dlblock:
	moveq	#0,d5
	move.b	(a2)+,d5
	sub.b	#'0',d5		; the art: 1, 2 or 3 (or not)
	ble	dlnext
	moveq	#0,d4		; d4 = dy
dldy:
	moveq	#0,d3		; d3 = dx
dldx:
	move.w	d7,d1
	lsl.w	#3,d1
	add.w	d4,d1		; y = row * 8 + dy
	cmp.b	#1,d5
	bne.s	dlnot1
	move.w	#72+7,d2	; the face
	add.w	d1,d2
	sub.w	d3,d2
	sub.w	d4,d2
	bra.s	dlplot
dlnot1:
	move.w	d1,d2
	lsr.w	#2,d2
	add.w	#192,d2		; the shadow...
	cmp.b	#2,d5
	beq.s	dlplot
	add.w	#224-192,d2	; ...or the edge
dlplot:
	move.w	d6,d0
	lsl.w	#3,d0
	add.w	d3,d0		; x = column * 8 + dx
	add.w	#LOGOTOP,d1
	bsr	plot
	addq.w	#1,d3
	cmp.w	#8,d3
	bne.s	dldx
	addq.w	#1,d4
	cmp.w	#8,d4
	bne.s	dldy
dlnext:
	addq.w	#1,d6
	cmp.w	#40,d6
	bne.s	dlblock
	addq.w	#1,d7
	cmp.w	#LOGOROWS,d7
	bne.s	dlrow
	rts

; cycle: load colours 64-159 from the table gold, starting one further on
; each frame and wrapping round. Changes d0-d7, a0, a1.
cycle:
	move.w	phase,d7
	addq.w	#1,d7		; one step on
	cmp.w	#96,d7
	bne.s	cyok
	moveq	#0,d7
cyok:
	move.w	d7,phase
	lea	$dff180,a1	; colour 64 is bank 2, colour 0 in it
	moveq	#0,d6		; d6 = which of the 96
cycolour:
	lea	gold,a0
	move.w	d7,d0
	add.w	d0,d0
	add.w	d0,d0
	move.l	(a0,d0.w),d0	; gold[(phase + d6) mod 96]
	bsr	split
	move.w	d6,d0
	add.w	#64,d0		; colour 64 + d6...
	move.w	d0,d3
	lsr.w	#5,d3
	ror.w	#3,d3		; ...its bank...
	or.w	#$0c00,d3
	and.w	#31,d0
	add.w	d0,d0		; ...and its register
	move.w	d3,$dff106	; high nibbles
	move.w	d1,(a1,d0.w)
	or.w	#$0200,d3
	move.w	d3,$dff106	; low nibbles
	move.w	d2,(a1,d0.w)
	addq.w	#1,d7		; the next table entry, wrapping
	cmp.w	#96,d7
	bne.s	cynext
	moveq	#0,d7
cynext:
	addq.w	#1,d6
	cmp.w	#96,d6
	bne.s	cycolour
	move.w	#$0c00,$dff106	; bank 0, high nibbles
	rts

phase:	dc.w	0

; plot: set pixel (d0, d1) to colour d2, in all 8 planes. Changes d0-d2, a0, a1.
plot:
	move.l	planes,a0
	mulu.w	#40,d1
	move.w	d0,a1
	lsr.w	#3,d0
	add.w	d0,d1		; the byte...
	move.w	a1,d0
	not.w	d0		; ...and the bit: 7 - x mod 8
	add.l	d1,a0
	moveq	#8-1,d1
plplane:
	lsr.w	#1,d2		; the next bit of the colour
	bcc.s	plzero
	bset	d0,(a0)
plzero:
	add.l	#PLANE,a0	; the next plane
	dbf	d1,plplane
	rts

; setplanes: find 8-byte-aligned room for the 8 planes (FMODE 3 fetches 64
; bits at a time, so each plane must start on a multiple of 8), clear it,
; and point the copper list at it. Changes d0-d2, d7, a0, a1.
setplanes:
	move.l	#planebuf+7,d0
	and.w	#$fff8,d0	; round up to a multiple of 8
	move.l	d0,planes
	move.l	d0,a0
	move.w	#PLANE*8/4-1,d7
spclear:
	clr.l	(a0)+
	dbf	d7,spclear
	lea	bplptr+2,a1
	moveq	#8-1,d2
spplane:
	move.l	d0,d1
	swap	d1
	move.w	d1,(a1)		; BPLxPTH
	move.w	d0,4(a1)	; BPLxPTL
	addq.l	#8,a1
	add.l	#PLANE,d0
	dbf	d2,spplane
	rts

planes:	dc.l	0		; the first plane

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

logo:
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

palette:			; 0: navy. 64-159: the face. 192-223: shadow. 224-255: edge
	dc.l	$000010,$000010,$000010,$000010
	dc.l	$000010,$000010,$000010,$000010
	dc.l	$000010,$000010,$000010,$000010
	dc.l	$000010,$000010,$000010,$000010
	dc.l	$000010,$000010,$000010,$000010
	dc.l	$000010,$000010,$000010,$000010
	dc.l	$000010,$000010,$000010,$000010
	dc.l	$000010,$000010,$000010,$000010
	dc.l	$000010,$000010,$000010,$000010
	dc.l	$000010,$000010,$000010,$000010
	dc.l	$000010,$000010,$000010,$000010
	dc.l	$000010,$000010,$000010,$000010
	dc.l	$000010,$000010,$000010,$000010
	dc.l	$000010,$000010,$000010,$000010
	dc.l	$000010,$000010,$000010,$000010
	dc.l	$000010,$000010,$000010,$000010
	dc.l	$fffabe,$fff8ba,$fff7b5,$fff5b1
	dc.l	$fff4ac,$fff2a8,$fff0a4,$ffef9f
	dc.l	$ffed9b,$ffec96,$ffea92,$ffe88e
	dc.l	$ffe789,$ffe585,$ffe480,$ffe27c
	dc.l	$ffe078,$ffdf73,$ffdd6f,$ffdc6a
	dc.l	$ffda66,$ffd862,$ffd75d,$ffd559
	dc.l	$ffd454,$ffd250,$fecf4e,$fecd4d
	dc.l	$fdca4b,$fcc849,$fbc547,$fbc346
	dc.l	$fac044,$f9bd42,$f9bb41,$f8b83f
	dc.l	$f7b63d,$f6b33b,$f6b13a,$f5ae38
	dc.l	$f4ab36,$f4a935,$f3a633,$f2a431
	dc.l	$f1a12f,$f19f2e,$f09c2c,$ef992a
	dc.l	$ef9729,$ee9427,$ed9225,$ec8f23
	dc.l	$ec8d22,$eb8a20,$ea871e,$ea851d
	dc.l	$e9821b,$e88019,$e77d17,$e77b16
	dc.l	$e67814,$e37514,$df7313,$dc7013
	dc.l	$d86e13,$d56b13,$d16912,$ce6612
	dc.l	$cb6312,$c76111,$c45e11,$c05c11
	dc.l	$bd5911,$b95710,$b65410,$b35110
	dc.l	$af4f0f,$ac4c0f,$a84a0f,$a5470f
	dc.l	$a1450e,$9e420e,$9b3f0e,$973d0d
	dc.l	$943a0d,$90380d,$8d350d,$89330c
	dc.l	$86300c,$832d0c,$7f2b0b,$7c280b
	dc.l	$78260b,$75230b,$71210a,$6e1e0a
	dc.l	$000010,$000010,$000010,$000010
	dc.l	$000010,$000010,$000010,$000010
	dc.l	$000010,$000010,$000010,$000010
	dc.l	$000010,$000010,$000010,$000010
	dc.l	$000010,$000010,$000010,$000010
	dc.l	$000010,$000010,$000010,$000010
	dc.l	$000010,$000010,$000010,$000010
	dc.l	$000010,$000010,$000010,$000010
	dc.l	$46143c,$44143b,$43133b,$41133a
	dc.l	$401239,$3e1239,$3c1138,$3b1137
	dc.l	$391037,$371036,$360f36,$340f35
	dc.l	$330e34,$310e34,$2f0d33,$2e0d32
	dc.l	$2c0c32,$2b0c31,$290b30,$270b30
	dc.l	$260a2f,$240a2e,$23092e,$21092d
	dc.l	$1f082d,$1e082c,$1c072b,$1a072b
	dc.l	$19062a,$170629,$160529,$140528
	dc.l	$ffffff,$fffefb,$fffdf8,$fffcf4
	dc.l	$fffaf0,$fff9ec,$fff8e9,$fff7e5
	dc.l	$fff6e1,$fff5de,$fff4da,$fff3d6
	dc.l	$fff1d2,$fff0cf,$ffefcb,$ffeec7
	dc.l	$ffedc4,$ffecc0,$ffebbc,$ffeab9
	dc.l	$ffe8b5,$ffe7b1,$ffe6ad,$ffe5aa
	dc.l	$ffe4a6,$ffe3a2,$ffe29f,$ffe19b
	dc.l	$ffdf97,$ffde93,$ffdd90,$ffdc8c

gold:			; 96 colours that go round: pale, gold, dark, gold, pale
	dc.l	$fffabe,$fff8b9,$fff6b3,$fff4ae
	dc.l	$fff2a8,$fff0a3,$ffee9e,$ffeb98
	dc.l	$ffe993,$ffe78d,$ffe588,$ffe382
	dc.l	$ffe17d,$ffdf78,$ffdd72,$ffdb6d
	dc.l	$ffd967,$ffd762,$ffd45c,$ffd257
	dc.l	$ffd052,$ffce4c,$ffcc47,$ffca41
	dc.l	$ffc83c,$fdc33a,$fabf38,$f8ba36
	dc.l	$f6b634,$f4b132,$f1ac30,$efa82d
	dc.l	$eda32b,$ea9f29,$e89a27,$e69625
	dc.l	$e49123,$e18c21,$df881f,$dd831d
	dc.l	$da7f1b,$d87a19,$d67616,$d37114
	dc.l	$d16c12,$cf6810,$cd630e,$ca5f0c
	dc.l	$c85a0a,$ca5f0c,$cd630e,$cf6810
	dc.l	$d16c12,$d37114,$d67616,$d87a19
	dc.l	$da7f1b,$dd831d,$df881f,$e18c21
	dc.l	$e49123,$e69625,$e89a27,$ea9f29
	dc.l	$eda32b,$efa82d,$f1ac30,$f4b132
	dc.l	$f6b634,$f8ba36,$fabf38,$fdc33a
	dc.l	$ffc83c,$ffca41,$ffcc47,$ffce4c
	dc.l	$ffd052,$ffd257,$ffd45c,$ffd762
	dc.l	$ffd967,$ffdb6d,$ffdd72,$ffdf78
	dc.l	$ffe17d,$ffe382,$ffe588,$ffe78d
	dc.l	$ffe993,$ffeb98,$ffee9e,$fff0a3
	dc.l	$fff2a8,$fff4ae,$fff6b3,$fff8b9

	SECTION	copperlist,DATA_C
copper:
	dc.w	$008e,$2c81	; DIWSTRT
	dc.w	$0090,$2cc1	; DIWSTOP
	dc.w	$0092,$0038	; DDFSTRT
	dc.w	$0094,$00a0	; DDFSTOP: $a0 with FMODE 3, not $d0
	dc.w	$0100,$0210	; BPLCON0: 8 bitplanes (bit 4), colour on
	dc.w	$0102,$0000
	dc.w	$0104,$0000
	dc.w	$0106,$0c00	; BPLCON3: bank 0, high nibbles
	dc.w	$0108,$0000	; BPL1MOD
	dc.w	$010a,$0000	; BPL2MOD
	dc.w	$01fc,$0003	; FMODE: 64-bit bitplane fetch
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
	dc.w	$ffff,$fffe

	SECTION	chipdata,BSS_C
planebuf:
	ds.b	PLANE*8+8	; 8 planes, and room to line them up
