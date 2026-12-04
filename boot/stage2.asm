bits 16
org 0x7E00

%define E820_COUNT_ADDR 0x0500
%define E820_ENTRIES_ADDR 0x0504
%define E820_MAX_ENTRIES 32

stage2_start:
    mov si, msg_stage2
    call print_string

    call detect_memory

    mov si, msg_e820_ok
    call print_string

.halt:
    cli
    hlt
    jmp .halt

; Queries BIOS E820 memory map (int 0x15, EAX=0xE820)
; Stores entry count at 0x0500 (dword) and 24-byte entries starting at 0x0504
detect_memory:
    mov di, E820_ENTRIES_ADDR
    xor ebx, ebx                ; Continuation value (must be 0 on first call)
    xor bp, bp                  ; BP = entry counter
    mov edx, 0x534D4150         ; 'SMAP' magic signature

.loop:
    mov eax, 0xE820
    mov ecx, 24                 ; Request 24-byte E820 entry
    int 0x15
    jc .done                    ; Carry flag set = end of list or error

    cmp eax, 0x534D4150         ; BIOS must return 'SMAP' in EAX
    jne .done

    inc bp                      ; Count valid entry
    cmp bp, E820_MAX_ENTRIES
    jge .done

    add di, 24                  ; Advance buffer pointer to next entry
    test ebx, ebx               ; EBX == 0 means last entry reached
    jnz .loop

.done:
    mov [E820_COUNT_ADDR], ebp  ; Save total entry count at 0x0500
    ret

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

msg_stage2:  db "Stage 2 loaded!", 0x0D, 0x0A, 0
msg_e820_ok: db "E820 memory map detected!", 0x0D, 0x0A, 0

; Pad Stage 2 to 4 sectors (2048 bytes)
times 2048 - ($ - $$) db 0
