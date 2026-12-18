; 64-bit Long Mode serial routines for COM1 (0x3F8)

; Prints a single character in AL to COM1 (preserves RAX, RDX)
serial_putc64:
    push rax
    push rdx
.wait:
    mov dx, 0x3F8 + 5           ; Line Status Register
    in al, dx
    test al, 0x20               ; Transmitter Holding Register Empty?
    jz .wait
    pop rdx
    pop rax
    push rdx
    mov dx, 0x3F8
    out dx, al
    pop rdx
    ret

; Prints null-terminated string in RSI to COM1 (preserves RAX, RSI)
serial_print64:
    push rax
    push rsi
.loop:
    lodsb
    test al, al
    jz .done
    call serial_putc64
    jmp .loop
.done:
    pop rsi
    pop rax
    ret
