; From Zero to Demo - Chapter 16, step 1
; 24-bit colour: a copper sunset. Left half: the old 12-bit colours, in
; bands. Right half: the same colours with their low nibbles, smooth.

	INCLUDE	"ZERO:common/startup.s"

main:
	bsr	makesky
	move.l	#copper,$dff080
	move.w	#0,$dff088
	move.w	#$8280,$dff096	; DMACON: DMAEN + COPEN
wait:
	btst	#6,$bfe001
	bne.s	wait
	rts

; makesky: build the copper list: on each of the 256 lines, colour 0 from
; the table sky. The high nibbles at the start of the line; the low nibbles
; halfway across, so the left half shows 12-bit colour, the right 24-bit. Changes d0-d7, a0, a1.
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
	move.w	d7,d0		; WAIT for the middle of the line:
	move.b	#$91,d0		; the same line, x = $90
	move.w	d0,(a1)+
	move.w	#$fffe,(a1)+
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
	dc.w	$0100,$0200	; BPLCON0: no bitplanes, colour on
	dc.w	$01fc,$0000	; FMODE
	dc.w	$0106,$0c00	; BPLCON3: bank 0, high nibbles
	dc.w	$0180,$0000	; black above the sky
skylist:
	ds.l	256*6+4		; 256 lines of 6 copper moves, line 256's WAIT, black, the end
