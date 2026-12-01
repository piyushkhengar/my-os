bits 16
org 0x7E00

stage2_start:
    mov si, msg_stage2
    call print_string

.halt:
    cli
    hlt
    jmp .halt

print_string:
    mov ah, 0x0E
.loop:
    lodsb
    test al, al
    jz .done
    int 0x10
    jmp .loop
.done:
    ret

msg_stage2: db "Stage 2 loaded!", 0x0D, 0x0A, 0

; Pad Stage 2 to 4 sectors (2048 bytes)
times 2048 - ($ - $$) db 0
