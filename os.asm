%include "macro.asm"

[org BOOT_OFFSET]

mov	[BOOT_DRIVE],	dl

mov	bp,	0x9000
mov	sp,	bp

mov	bx,	GAME_OFFSET
mov	dh,	GAME_SIZE
mov	dl,	[BOOT_DRIVE]
call	disk_load

jmp	game

hlt

%include "io.asm"
%include "disk.asm"

BOOT_DRIVE	db	0
; padding and magic number
times 	510 - ($-$$) db 0
dw 	0xaa55

%include "game.asm"
