; Initializes COM1 (0x3F8) at 38400 baud, 8N1
serial_init:
    mov dx, 0x3F8 + 1
    xor al, al
    out dx, al              ; Disable interrupts
    mov dx, 0x3F8 + 3
    mov al, 0x80
    out dx, al              ; Enable DLAB
    mov dx, 0x3F8 + 0
    mov al, 0x03
    out dx, al              ; Divisor low = 3 (38400 baud)
    mov dx, 0x3F8 + 1
    xor al, al
    out dx, al              ; Divisor high = 0
    mov dx, 0x3F8 + 3
    mov al, 0x03
    out dx, al              ; 8N1
    mov dx, 0x3F8 + 2
    mov al, 0xC7
    out dx, al              ; Enable & clear FIFO
    ret
