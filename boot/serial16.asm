; Shared 16-bit Real Mode serial routines for COM1 (0x3F8)

; Prints a single character in AL to COM1 (preserves AX, DX)
serial_putc:
    push ax
    push dx
.wait:
    mov dx, 0x3F8 + 5           ; Line Status Register
    in al, dx
    test al, 0x20               ; Transmitter Holding Register Empty?
    jz .wait
    pop dx
    pop ax
    push dx
    mov dx, 0x3F8
    out dx, al
    pop dx
    ret

; Prints null-terminated string in SI to COM1 (preserves AX, SI)
serial_print:
    push ax
    push si
.loop:
    lodsb
    test al, al
    jz .done
    call serial_putc
    jmp .loop
.done:
    pop si
    pop ax
    ret

; Prints byte in AL as "0xXX" to COM1 (preserves AX)
serial_hex8:
    push ax
    mov al, '0'
    call serial_putc
    mov al, 'x'
    call serial_putc
    pop ax
    push ax
    call .raw
    pop ax
    ret
.raw:
    push ax
    shr al, 4
    call .nibble
    pop ax
    and al, 0x0F
.nibble:
    cmp al, 10
    jb .digit
    add al, 'A' - 10
    jmp serial_putc
.digit:
    add al, '0'
    jmp serial_putc

; Prints word in AX as "0xXXXX" to COM1
serial_hex16:
    push ax
    mov al, '0'
    call serial_putc
    mov al, 'x'
    call serial_putc
    pop ax
    push ax
    mov al, ah
    call serial_hex8.raw
    pop ax
    jmp serial_hex8.raw

; Prints dword in EAX as "0xXXXXXXXX" to COM1
serial_hex32:
    push eax
    mov al, '0'
    call serial_putc
    mov al, 'x'
    call serial_putc
    pop eax
    push eax
    shr eax, 16
    push ax
    mov al, ah
    call serial_hex8.raw
    pop ax
    call serial_hex8.raw
    pop eax
    push ax
    mov al, ah
    call serial_hex8.raw
    pop ax
    jmp serial_hex8.raw
