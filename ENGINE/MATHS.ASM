; ============================================================================================
; LUMINARY - a game engine and framework for the SEGA Mega Drive
; ============================================================================================
; Matt Phillips - Big Evil Corporation Ltd - 2nd January 2027
; ============================================================================================
; MATHS.ASM - Maths routines
; ============================================================================================

RND_Init:
	move.l #0x26121985, RAM_RAND_SEED
	rts

RND_GenerateLong:
	move.l (RAM_RAND_SEED),D0
	btst   #1,D0
	sne    D1
	btst   #5,D0
	sne    D2
	eor.b  D2,D1
	btst   #6,D0
	sne    D2
	eor.b  D2,D1
	btst   #31,D0
	sne    D2
	eor.b  D2,D1
	add.b  D1,D1
	addx.l D0,D0
	move.l D0,RAM_RAND_SEED
	rts

RND_GenerateWordClamped:
	; d0 (w) Out
	; d1 (w) Min
	; d2 (w) Max

	PUSHM  d1-d2
	jsr    RND_GenerateLong
	POPM   d1-d2
	moveq #0x0, d3
	andi.l #0xFFFF, d0
	andi.l #0xFFFF, d1
	andi.l #0xFFFF, d2
	move.w d2, d3
	sub.w  d1, d2	; Max-min
	bne    @NonZero
	move.w #0x1, d2
	@NonZero:
	divs   d2, d0	; Rand to (max-min) range
	swap   d0		; Remainder
	add.w  d1, d0	; Add min

	rts

RND_Chance:
	; d0 (w) IN: Percent chance of result being 1 or 0
	;    (b) OUT: Result

	move.w d0, d4
	move.w #0, d1
	move.w #100, d2
	jsr    RND_GenerateWordClamped
	move.w d0, d1
	move.b #0x0, d0
	cmp.w  d4, d1
	bgt    @No
	move.b #0x1, d0
	@No:

	rts