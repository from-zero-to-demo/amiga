; From Zero to Demo - Chapter 16, exercise 2 (one possible answer)
; The 256-colour logo in front of step 1's sunset, all of it in 24-bit
; colour: the copper changes colour 0 on every line.

	INCLUDE	"ZERO:common/startup.s"

PLANE	= 40*256
LOGOTOP	= 88		; the logo's first line
LOGOROWS = 10

main:
	bsr	setplanes
	lea	palette,a0
	bsr	loadpalette
	bsr	drawlogo
	bsr	makesky
	move.l	#copper,$dff080
	move.w	#0,$dff088
	move.w	#$8380,$dff096	; DMACON: DMAEN + BPLEN + COPEN
wait:
	btst	#6,$bfe001
	bne.s	wait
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

; makesky: build the copper list: on each of the 256 lines, colour 0 from
; the table sky. The high nibbles at the start of the line; the low nibbles
; straight after. Changes d0-d7, a0, a1.
makesky:
	lea	sky,a0
	lea	skylist,a1
	move.w	#$2c07,d7	; the first line's WAIT
skyline:
	cmp.w	#$0007,d7	; line 256 (the WAIT wrapped to 0)?
	bne.s	sknowrap
	move.l	#$ffdffffe,(a1)+	; yes: first wait for the end of line 255
sknowrap:
	move.w	d7,(a1)+	; WAIT for the start of the line
	move.w	#$fffe,(a1)+
	move.l	(a0)+,d0
	bsr	split
	move.w	#$0106,(a1)+	; BPLCON3: high nibbles
	move.w	#$0c00,(a1)+
	move.w	#$0180,(a1)+	; COLOR00 = the high nibbles
	move.w	d1,(a1)+
	move.w	#$0106,(a1)+	; BPLCON3: LOCT, low nibbles
	move.w	#$0e00,(a1)+
	move.w	#$0180,(a1)+	; COLOR00 = the low nibbles
	move.w	d2,(a1)+
	add.w	#$0100,d7	; the next line
	cmp.w	#$2c07,d7	; all 256 done?
	bne.s	skyline
	move.l	#$2c07fffe,(a1)+	; after the last line (300):
	move.l	#$01800000,(a1)+	; black again
	move.l	#$fffffffe,(a1)+	; the end
	rts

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

sky:			; 256 colours, $00RRGGBB: one for each line
	dc.l	$000010,$000011,$000112,$010113
	dc.l	$010114,$010214,$010215,$010216
	dc.l	$010317,$020318,$020419,$02041a
	dc.l	$02041b,$02051c,$02051c,$03051d
	dc.l	$03061e,$03061f,$030620,$030721
	dc.l	$040722,$040723,$040824,$040824
	dc.l	$040925,$040926,$050927,$050a28
	dc.l	$050a29,$050a2a,$050b2b,$060b2c
	dc.l	$060b2c,$060c2d,$060c2e,$060c2f
	dc.l	$060d30,$070d31,$070e32,$070e33
	dc.l	$070e34,$070f34,$070f35,$080f36
	dc.l	$081037,$081038,$081039,$08113a
	dc.l	$09113b,$09113c,$09123c,$09123d
	dc.l	$09123e,$09133f,$0a1340,$0a1441
	dc.l	$0a1442,$0a1443,$0a1544,$0a1544
	dc.l	$0b1545,$0b1646,$0b1647,$0b1648
	dc.l	$0b1749,$0c174a,$0c174b,$0c184c
	dc.l	$0c184c,$0c194d,$0c194e,$0d194f
	dc.l	$0d1a50,$0d1a51,$0d1a52,$0d1b53
	dc.l	$0e1b54,$0e1b54,$0e1c55,$0e1c56
	dc.l	$0e1c57,$0e1d58,$0f1d59,$0f1e5a
	dc.l	$0f1e5b,$0f1e5c,$0f1f5c,$0f1f5d
	dc.l	$101f5e,$10205f,$102060,$122060
	dc.l	$142161,$162161,$182261,$1a2262
	dc.l	$1b2262,$1d2362,$1f2363,$212463
	dc.l	$232463,$252464,$272564,$292564
	dc.l	$2b2665,$2d2665,$2f2665,$312766
	dc.l	$322766,$342867,$362867,$382867
	dc.l	$3a2968,$3c2968,$3e2a68,$402a69
	dc.l	$422a69,$442b69,$462b6a,$482c6a
	dc.l	$492c6a,$4b2c6b,$4d2d6b,$4f2d6b
	dc.l	$512e6c,$532e6c,$552e6c,$572f6d
	dc.l	$592f6d,$5b306d,$5d306e,$5e306e
	dc.l	$60316e,$62316f,$64326f,$66326f
	dc.l	$683270,$6a3370,$6c3370,$6e3471
	dc.l	$703471,$723471,$743572,$753572
	dc.l	$773673,$793673,$7b3673,$7d3774
	dc.l	$7f3774,$813874,$833875,$853875
	dc.l	$873975,$893976,$8b3a76,$8c3a76
	dc.l	$8e3a77,$903b77,$923b77,$943c78
	dc.l	$963c78,$983d77,$993e75,$9b4074
	dc.l	$9d4173,$9e4271,$a04370,$a1456f
	dc.l	$a3466e,$a5476c,$a6486b,$a84a6a
	dc.l	$aa4b68,$ab4c67,$ad4d66,$af4f64
	dc.l	$b05063,$b25162,$b35260,$b5535f
	dc.l	$b7555e,$b8565d,$ba575b,$bc585a
	dc.l	$bd5a59,$bf5b57,$c15c56,$c25d55
	dc.l	$c45f53,$c56052,$c76151,$c9624f
	dc.l	$ca644e,$cc654d,$ce664b,$cf674a
	dc.l	$d16949,$d36a48,$d46b46,$d66c45
	dc.l	$d76d44,$d96f42,$db7041,$dc7140
	dc.l	$de723e,$e0743d,$e1753c,$e3763a
	dc.l	$e57739,$e67938,$e87a37,$e97b35
	dc.l	$eb7c34,$ed7e33,$ee7f31,$f08030
	dc.l	$f08231,$f18432,$f18634,$f28935
	dc.l	$f28b36,$f28d37,$f38f38,$f3913a
	dc.l	$f3933b,$f4963c,$f4983d,$f49a3e
	dc.l	$f59c40,$f59e41,$f6a042,$f6a243
	dc.l	$f6a544,$f7a746,$f7a947,$f8ab48
	dc.l	$f8ad49,$f8af4a,$f9b14c,$f9b44d
	dc.l	$f9b64e,$fab84f,$faba50,$fabc52
	dc.l	$fbbe53,$fbc054,$fcc355,$fcc556
	dc.l	$fcc758,$fdc959,$fdcb5a,$fecd5b
	dc.l	$fed05c,$fed25e,$ffd45f,$ffd660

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
	dc.w	$0180,$0000	; black above the sky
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
skylist:
	ds.l	256*5+4		; 256 lines of 5 copper moves, line 256's WAIT, black, the end

	SECTION	chipdata,BSS_C
planebuf:
	ds.b	PLANE*8+8	; 8 planes, and room to line them up
