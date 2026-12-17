bits 16
org 0x7C00

start:
    ; Set up segment registers and stack
    xor ax, ax
    mov ds, ax
    mov es, ax
    mov ss, ax
    mov sp, 0x7C00

    ; BIOS passes the boot drive number in DL
    mov [boot_drive], dl

    call serial_init

    mov si, slog_start
    call serial_print
    mov al, [boot_drive]
    call serial_hex8
    mov si, slog_nl
    call serial_print

    mov si, msg_boot
    call print_string

    mov si, slog_read
    call serial_print

    ; Load Stage 2 using BIOS Extended Read (int 0x13, AH=0x42)
    mov ah, 0x42
    mov dl, [boot_drive]
    mov si, dap
    int 0x13
    jc disk_error

    mov si, slog_jump
    call serial_print

    ; Jump to Stage 2 at 0x0000:0x7E00
    mov dl, [boot_drive]
    jmp 0x0000:0x7E00

disk_error:
    push ax                 ; Save BIOS error code in AH
    mov si, slog_err
    call serial_print
    pop ax
    mov al, ah
    call serial_hex8
    mov si, slog_nl
    call serial_print

    mov si, msg_err
    call print_string
.halt:
    cli
    hlt
    jmp .halt

%include "boot/serial_init.asm"
%include "boot/serial16.asm"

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

boot_drive: db 0

; Disk Address Packet (16 bytes) for int 0x13 AH=0x42
align 4
dap:
    db 0x10             ; Size of DAP (16 bytes)
    db 0x00             ; Reserved (0)
    dw 4                ; Number of sectors to read (4 sectors = 2048 bytes)
    dw 0x7E00           ; Destination offset
    dw 0x0000           ; Destination segment
    dq 1                ; Starting LBA (sector 1, right after boot sector)

msg_boot:   db "Loading Stage 2...", 0x0D, 0x0A, 0
msg_err:    db "Disk read error!", 0x0D, 0x0A, 0
slog_start: db "[boot] Entered Stage 1, DL=", 0
slog_read:  db "[boot] Reading Stage 2 (LBA=1, sectors=4, dst=0x0000:0x7E00)", 0x0D, 0x0A, 0
slog_jump:  db "[boot] Stage 2 loaded, jumping to 0x0000:0x7E00", 0x0D, 0x0A, 0
slog_err:   db "[boot] Disk read error! AH=", 0
slog_nl:    db 0x0D, 0x0A, 0

; Pad boot sector to 510 bytes and append MBR boot signature
times 510 - ($ - $$) db 0
dw 0xAA55
