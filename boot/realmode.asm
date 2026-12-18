; 16-bit Real Mode helpers for Stage 2

; Enables the A20 address line via Fast A20 (port 0x92)
enable_a20:
    in al, 0x92
    SLOG_HEX8 slog_a20_before

    or al, 2
    out 0x92, al

    in al, 0x92
    SLOG_HEX8 slog_a20_after
    ret

; Queries BIOS E820 memory map (int 0x15, EAX=0xE820)
; Stores entry count at 0x0500 (dword) and 24-byte entries starting at 0x0504
detect_memory:
    mov di, E820_ENTRIES_ADDR
    xor ebx, ebx                ; Continuation value (must be 0 on first call)
    xor ebp, ebp                ; EBP = entry counter (clear all 32 bits)
    mov edx, 0x534D4150         ; 'SMAP' magic signature

.loop:
    mov eax, 0xE820
    mov ecx, 24                 ; Request 24-byte E820 entry
    int 0x15
    jc .stop_cf                 ; Carry flag set = end of list or error

    cmp eax, 0x534D4150         ; BIOS must return 'SMAP' in EAX
    jne .stop_smap

    inc bp                      ; Count valid entry
    cmp bp, E820_MAX_ENTRIES
    jge .stop_max

    add di, 24                  ; Advance buffer pointer to next entry
    test ebx, ebx               ; EBX == 0 means last entry reached
    jnz .loop

    mov si, slog_e820_ebx0
    jmp .done
.stop_cf:
    mov si, slog_e820_cf
    jmp .done
.stop_smap:
    mov si, slog_e820_smap
    jmp .done
.stop_max:
    mov si, slog_e820_max

.done:
    mov [E820_COUNT_ADDR], ebp  ; Save total entry count at 0x0500
    push si                     ; Save stop reason string
    mov si, slog_e820_cnt
    call serial_print
    mov ax, bp
    call serial_hex16
    mov si, slog_e820_stop
    call serial_print
    pop si
    call serial_print
    mov si, slog_crlf
    call serial_print
    ret

; Loads the 64-bit kernel from disk (LBA 5, 16 sectors) to 0x10000
load_kernel:
    mov ah, 0x42
    mov dl, [boot_drive]
    mov si, kernel_dap
    int 0x13
    jc .disk_err
    ret
.disk_err:
    mov al, ah
    SLOG_HEX8 slog_kerr
    mov si, msg_kerr
    call print_string
.halt:
    cli
    hlt
    jmp .halt

; Prints null-terminated string pointed to by SI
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
