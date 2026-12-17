; From Zero to Demo - Chapter 16, step 2
; 8 bitplanes, 256 colours from a 24-bit palette: a 16 x 16 chart of all
; of them. Each row is a hue, each column a little brighter.

	INCLUDE	"ZERO:common/startup.s"

PLANE	= 40*256

main:
	bsr	setplanes
	lea	palette,a0
	bsr	loadpalette
	bsr	drawchart
	move.l	#copper,$dff080
	move.w	#0,$dff088
	move.w	#$8380,$dff096	; DMACON: DMAEN + BPLEN + COPEN
wait:
	btst	#6,$bfe001
	bne.s	wait
	move.w	#$0000,$dff1fc	; FMODE back to 0 for the OS
	rts

; drawchart: 16 x 16 squares, 16 pixels each way, colour = row * 16 + column.
; Each square is one word in each of the 8 planes: all ones or all zeros.
drawchart:
	move.l	planes,a0
	moveq	#0,d7		; d7 = the line, 0-255
dcline:
	move.w	d7,d1
	mulu.w	#40,d1
	addq.l	#4,d1		; the line's first square: 2 words in
	moveq	#0,d6		; d6 = the column, 0-15
dcsquare:
	move.w	d7,d0
	and.w	#$f0,d0		; the row (line / 16) times 16...
	or.w	d6,d0		; ...plus the column: the colour
	move.l	d1,d3
	moveq	#8-1,d5
dcplane:
	lsr.w	#1,d0		; the next bit of the colour into X/C
	scs	d4		; $ff if it was 1, else 0
	ext.w	d4		; $ffff or 0
	move.w	d4,(a0,d3.l)	; this plane's word
	add.l	#PLANE,d3	; the next plane
	dbf	d5,dcplane
	addq.l	#2,d1		; the next square
	addq.w	#1,d6
	cmp.w	#16,d6
	bne.s	dcsquare
	addq.w	#1,d7
	cmp.w	#256,d7
	bne.s	dcline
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

palette:			; 256 colours: 16 hues, 16 brightnesses, then greys
	dc.l	$000010,$200505,$300707,$400a0a
	dc.l	$500c0c,$600e0e,$701111,$801313
	dc.l	$8f1616,$9f1818,$af1a1a,$bf1d1d
	dc.l	$cf1f1f,$df2121,$ef2424,$ff2626
	dc.l	$100702,$200f05,$301607,$401e0a
	dc.l	$50250c,$602d0e,$703411,$803c13
	dc.l	$8f4316,$9f4b18,$af521a,$bf5a1d
	dc.l	$cf611f,$df6921,$ef7024,$ff7826
	dc.l	$100d02,$201905,$302607,$40320a
	dc.l	$503f0c,$604b0e,$705811,$806413
	dc.l	$8f7116,$9f7e18,$af8a1a,$bf971d
	dc.l	$cfa31f,$dfb021,$efbc24,$ffc926
	dc.l	$0e1002,$1c2005,$2b3007,$39400a
	dc.l	$47500c,$55600e,$647011,$728013
	dc.l	$808f16,$8e9f18,$9daf1a,$abbf1d
	dc.l	$b9cf1f,$c7df21,$d6ef24,$e4ff26
	dc.l	$091002,$122005,$1b3007,$25400a
	dc.l	$2e500c,$37600e,$407011,$498013
	dc.l	$528f16,$5c9f18,$65af1a,$6ebf1d
	dc.l	$77cf1f,$80df21,$89ef24,$93ff26
	dc.l	$041002,$082005,$0c3007,$10400a
	dc.l	$14500c,$19600e,$1d7011,$218013
	dc.l	$258f16,$299f18,$2daf1a,$31bf1d
	dc.l	$35cf1f,$39df21,$3def24,$41ff26
	dc.l	$021006,$05200c,$073011,$0a4017
	dc.l	$0c501d,$0e6023,$117028,$13802e
	dc.l	$168f34,$189f3a,$1aaf40,$1dbf45
	dc.l	$1fcf4b,$21df51,$24ef57,$26ff5c
	dc.l	$02100b,$052016,$073021,$0a402b
	dc.l	$0c5036,$0e6041,$11704c,$138057
	dc.l	$168f62,$189f6d,$1aaf77,$1dbf82
	dc.l	$1fcf8d,$21df98,$24efa3,$26ffae
	dc.l	$021010,$052020,$073030,$0a4040
	dc.l	$0c5050,$0e6060,$117070,$138080
	dc.l	$168f8f,$189f9f,$1aafaf,$1dbfbf
	dc.l	$1fcfcf,$21dfdf,$24efef,$26ffff
	dc.l	$020b10,$051620,$072130,$0a2b40
	dc.l	$0c3650,$0e4160,$114c70,$135780
	dc.l	$16628f,$186d9f,$1a77af,$1d82bf
	dc.l	$1f8dcf,$2198df,$24a3ef,$26aeff
	dc.l	$020610,$050c20,$071130,$0a1740
	dc.l	$0c1d50,$0e2360,$112870,$132e80
	dc.l	$16348f,$183a9f,$1a40af,$1d45bf
	dc.l	$1f4bcf,$2151df,$2457ef,$265cff
	dc.l	$040210,$080520,$0c0730,$100a40
	dc.l	$140c50,$190e60,$1d1170,$211380
	dc.l	$25168f,$29189f,$2d1aaf,$311dbf
	dc.l	$351fcf,$3921df,$3d24ef,$4126ff
	dc.l	$090210,$120520,$1b0730,$250a40
	dc.l	$2e0c50,$370e60,$401170,$491380
	dc.l	$52168f,$5c189f,$651aaf,$6e1dbf
	dc.l	$771fcf,$8021df,$8924ef,$9326ff
	dc.l	$0e0210,$1c0520,$2b0730,$390a40
	dc.l	$470c50,$550e60,$641170,$721380
	dc.l	$80168f,$8e189f,$9d1aaf,$ab1dbf
	dc.l	$b91fcf,$c721df,$d624ef,$e426ff
	dc.l	$10020d,$200519,$300726,$400a32
	dc.l	$500c3f,$600e4b,$701158,$801364
	dc.l	$8f1671,$9f187e,$af1a8a,$bf1d97
	dc.l	$cf1fa3,$df21b0,$ef24bc,$ff26c9
	dc.l	$101010,$202020,$303030,$404040
	dc.l	$505050,$606060,$707070,$808080
	dc.l	$8f8f8f,$9f9f9f,$afafaf,$bfbfbf
	dc.l	$cfcfcf,$dfdfdf,$efefef,$ffffff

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
