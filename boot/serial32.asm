; 32-bit Protected Mode serial routines for COM1 (0x3F8)

; Prints a single character in AL to COM1 (preserves EAX, EDX)
serial_putc32:
    push eax
    push edx
.wait:
    mov dx, 0x3F8 + 5           ; Line Status Register
    in al, dx
    test al, 0x20               ; Transmitter Holding Register Empty?
    jz .wait
    pop edx
    pop eax
    push edx
    mov dx, 0x3F8
    out dx, al
    pop edx
    ret

; Prints null-terminated string in ESI to COM1 (preserves EAX, ESI)
serial_print32:
    push eax
    push esi
.loop:
    lodsb
    test al, al
    jz .done
    call serial_putc32
    jmp .loop
.done:
    pop esi
    pop eax
    ret
