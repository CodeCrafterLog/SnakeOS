%include "macro.asm"
game:
	call	disable_cursor
	mov	cx,	APPLES
.apples:
	call	put_apple
	loop	.apples
.loop:
	call 	input
	call	update
	call	draw
	call	delay
	jmp	.loop

disable_cursor:
	mov ah, 0x01
	mov ch, 0x20   ; Bit 5 set = disable cursor
	int 0x10
	ret

; updates rand_state
update_rand:
	pusha
	mov	ax,	[rand_state]
	mov	bx,	ax
	shl	bx,	7
	ror	ax,	4
	mov	cx,	ax
	add	cx,	0x2233
	shr	cx,	3
	add	ax,	bx
	sub	ax,	cx
	xor	ax,	bx
	mov	[rand_state], ax
	popa
	ret

; converts a 2D point to grid offset
; AX = row
; CX = col
; BX = grid offset = 2 * (WIDTH * row + col)
get_cell:
	mov	bx,	ax
	mul	bx,	WIDTH
	add	bx,	cx
	shl	bx, 	1
	ret

put_apple:
	push	ax
	push	bx
	push	cx

	;rdrand	ax
	call	update_rand
	mov	ax,	[rand_state]
	mov	cx,	WIDTH * HEIGHT
	xor	dx,	dx
	div	cx
	mov	ax,	dx
	add	ax,	cx

	xor	bx,	bx
.loop:
	mov	cx,	[grid + bx]
	cmp	cx,	0
	jne	.end_dec
	dec	ax
	cmp	ax,	0
	je	.done
.end_dec:
	add	bx,	2
	cmp	bx,	WIDTH * HEIGHT * 2
	jl	.end_cycle
	sub	bx,	WIDTH * HEIGHT * 2
.end_cycle:
	jmp	.loop
.done:
	mov	word [grid + bx], -1

	pop	cx
	pop	bx
	pop	ax
	ret

input:
	push	ax
	mov	ah,	1
	int	0x16
	jz	.done

	mov	ah,	0
	int	0x16

	cmp	al,	'w'
	je	.up
	cmp	al,	'a'
	je	.left
	cmp	al,	's'
	je	.down
	cmp	al,	'd'
	je	.right
	jmp	.done
.up:
	cmp	byte [headd],	2
	je	.done
	cmp	byte [headd],	0
	je	.skip
	mov	byte [headd],	0
	jmp	.done
.left:
	cmp	byte [headd],	3
	je	.done
	cmp	byte [headd], 	1
	je	.skip
	mov	byte [headd],	1
	jmp	.done
.down:
	cmp	byte [headd],	0
	je	.done
	cmp	byte [headd], 	2
	je	.skip
	mov	byte [headd],	2
	jmp	.done
.right:
	cmp	byte [headd],	1
	je	.done
	cmp	byte [headd], 	3
	je	.skip
	mov	byte [headd],	3
	jmp	.done
.skip:
	mov	byte [do_delay], 0
.done:
	pop	ax
	ret

; draws the grid
draw:
	pusha

	mov	ax,	0		; AX = row
.row:
	mov	cx,	0		; CX = col
.cell:
	call 	get_cell
	mov	dx,	[grid + bx]

	cmp	dx,	0
	je	.empty
	cmp	dx,	[length]
	je	.head
	cmp	dx,	-1
	je	.apple
	cmp	dx,	0
	jg	.body
	jmp	.error
.error:
	mov	dx,	CHAR_ERROR
	jmp	.put
.empty:
	mov	dx,	CHAR_EMPTY
	jmp	.put
.apple:
	mov	dx,	CHAR_APPLE
	jmp	.put
.head:
	mov	dx,	CHAR_HEAD
	jmp	.put
.body:
	mov	dx,	CHAR_BODY
	jmp	.put
.put:
	mov	bx,	cx
	add	bx,	bx

	pusha
	push	dx
	mov	dx,	0xb800
	mov	es,	dx
	pop	dx

	mov	di,	ax
	mul	di, 	160
	shl	cx,	2
	add	di,	cx

	mov	bx,	dx
	mov	ax,	[bx]
	mov	[es:di], ax

	add	di,	2
	mov	ax,	[bx + 2]
	mov	[es:di], ax
	popa
.end_cell:
	inc	cx
	cmp	cx,	WIDTH
	jl	.cell
.end_row:
	inc	ax

	cmp	ax,	HEIGHT
	jl	.row
.done:
	popa
	ret

; updates the grid
update:
	pusha
.head:
	add	byte [headx], WIDTH
	add	byte [heady], HEIGHT

	mov	al,	[headd]
	cmp	al,	0
	je	.up
	cmp	al,	1
	je	.left
	cmp	al,	2
	je	.down
	cmp	al,	3
	je	.right
.up:
	dec	byte [heady]
	jmp	.bound
.left:
	dec	byte [headx]
	jmp	.bound
.down:
	inc	byte [heady]
	jmp	.bound
.right:
	inc	byte [headx]
	jmp	.bound
.bound:
	; loop x
	xor	ah,	ah
	xor	ch,	ch
	xor	dx,	dx

	mov	al,	[headx]
	mov	cl,	WIDTH
	div	cx
	mov	[headx], dl
	; loop y
	xor	ah,	ah
	xor	ch,	ch
	xor	dx,	dx

	mov	al,	[heady]
	mov	cl,	HEIGHT
	div	cx
	mov	[heady], dl
.end_head:
	xor	ah,	ah
	xor	bh,	bh
	mov	al,	[headx]
	mov	bl,	[heady]
	mul	bx,	WIDTH
	add	bx,	ax
	shl	bx,	1

	mov	dx,	[grid + bx]
	cmp	dx,	0
	jg	game_over

	cmp	dx,	-1
	jne	.end_appled
.appled:
	; put length on head pos
	mov	ax,	[length]
	inc	ax
	mov	[grid + bx],	ax
	inc	word [length]
	call	put_apple
	jmp	.end_dec
.end_appled:
	; put length on head pos
	mov	ax,	[length]
	inc	ax
	mov	[grid + bx],	ax
.dec:
	mov	cx,	0			; offset from grid
.cell:
	mov	bx,	cx
	shl	bx,	1
	mov	ax,	[grid + bx]
	cmp	ax,	0
	jng	.end_cell
	dec	[grid + bx]
.end_cell:
	inc	cx
	cmp	cx,	WIDTH * HEIGHT
	jl	.cell
	jmp	.end_dec
.end_dec:
done:
	popa
	ret

delay:
	mov	cl,	[do_delay]
	cmp	cl,	1
	jne	.done

	mov	cx,	DELAY_AMOUNT
.loop:
	push	cx
	mov	cx,	DELAY_AMOUNT
.inner_loop:
	loop	.inner_loop
.inner_done:
	pop	cx
	loop 	.loop
.done:
	mov	[do_delay], 1
	ret

game_over:
	int	0x19

; waits for nothing
; MUST be last to prevent out of bound jmps
halt:
	jmp	$

HELLO_MSG	db	"YAHOOOOOOOOOOOOO HELLO DEV! :)", 0x0a, 0x0d, 0
WIDTH		equ	40					; BIOS WIDTH = 50
HEIGHT		equ	25					; BIOS HEIGHT = 25
DELAY_AMOUNT	equ	0x23ff
APPLES		equ	1
CHAR_APPLE	db	' ', 0xef, ' ', 0xef
CHAR_HEAD	db	' ', 0xaf, ' ', 0xaf
CHAR_BODY	db	' ', 0x2f, ' ', 0x2f
CHAR_EMPTY	db	' ', 0x7f, ' ', 0x7f
CHAR_ERROR	db	'E', 0x2f, 'E', 0x2f

do_delay	db	1
rand_state	dw	0xab87
length		dw	3
headd		db	3					; WASD
headx		db	5
heady		db	5
grid 		times (WIDTH * HEIGHT)	dw 0 	; 0 = empty
						; -1 = apple
						; > 0 = body cell
; full fill segment
times (512 * GAME_SIZE) - ($ - game) db 0
