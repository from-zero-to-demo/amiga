; From Zero to Demo - Chapter 3, step 1
; Ask the OS for graphics.library and look inside it.

OpenLibrary	= -552		; exec.library's "open a library"
CloseLibrary	= -414		; ...and "I'm done with it"

	move.l	4.w,a6		; a6 = exec.library (its address lives at address 4)
	lea	gfxname,a1	; a1 = the name of the library we want
	moveq	#0,d0		; d0 = 0: any version will do
	jsr	OpenLibrary(a6)	; call exec: d0 = graphics.library's base address
	move.l	d0,a5		; keep it in a5
	move.w	20(a5),d2	; 20 bytes in: the library's version
	move.w	22(a5),d3	; 22 bytes in: its revision
	move.l	a5,a1		; which library to close
	jsr	CloseLibrary(a6)
	rts

gfxname:
	dc.b	"graphics.library",0
