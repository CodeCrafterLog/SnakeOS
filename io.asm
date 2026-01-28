; BX => address of start of string (null terminated)
print:
	push	ax
	mov	ah,	0x0e
.loop:
	mov	al,	[bx]
	cmp 	al, 	0
	je	.done

	int	0x10
	inc	bx
	jmp	.loop
.done:
	pop 	ax
	ret
printsp:
	push	bx
	mov	bx,	space
	call	print
	pop	bx
	ret
printnl:
	push	bx
	mov	bx,	endl
	call 	print
	pop	bx
	ret

; AX => the number to print it's hex code
print_hex:
	push	bx
	push	dx
	lea	bx,	0
.loop:
	mov	dl,	ah
	shr	dl,	4
	add	dl,	'0'
	cmp	dl,	'9'
	jng	.end_char
.char:
	add	dl,	'A' - '9' - 1
.end_char:
	mov	[bx + hex_buffer + 2],	dl
	rol	ax,	4
	inc	bx

	cmp	bx,	4
	jl	.loop
.done:
	mov	bx,	hex_buffer
	call 	print
	pop	dx
	pop	bx
	ret

hex_buffer	db	'0x0000', 0
endl		db	0x0a, 0x0d, 0
space		db	' ', 0
