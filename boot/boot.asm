bits 16
org 0x7C00

start:
    ; Set up segment registers and stack
    xor ax, ax
    mov ds, ax
    mov es, ax
    mov ss, ax
    mov sp, 0x7C00

    ; Print boot message
    mov si, msg_boot
    call print_string

.halt:
    cli
    hlt
    jmp .halt

; Prints null-terminated string pointed to by SI
print_string:
    mov ah, 0x0E        ; BIOS teletype output
.loop:
    lodsb               ; Load byte at DS:SI into AL and increment SI
    test al, al
    jz .done
    int 0x10
    jmp .loop
.done:
    ret

msg_boot: db "Booting my-os (Layer 1)...", 0x0D, 0x0A, 0

; Pad boot sector to 510 bytes and append MBR boot signature
times 510 - ($ - $$) db 0
dw 0xAA55
