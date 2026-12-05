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

    ; Enable A20 line, load 32-bit GDT, and switch to Protected Mode
    call enable_a20
    cli
    lgdt [gdt32_descriptor]
    mov eax, cr0
    or eax, 1
    mov cr0, eax
    jmp 0x08:pm_entry

.halt:
    cli
    hlt
    jmp .halt

; Enables the A20 address line via Fast A20 (port 0x92)
enable_a20:
    in al, 0x92
    or al, 2
    out 0x92, al
    ret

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

; 32-bit Global Descriptor Table (flat 0-4GB)
align 8
gdt32:
    dq 0x0000000000000000       ; 0x00: Null descriptor
    dq 0x00CF9A000000FFFF       ; 0x08: 32-bit Code segment (exec/read)
    dq 0x00CF92000000FFFF       ; 0x10: 32-bit Data segment (read/write)
gdt32_end:

gdt32_descriptor:
    dw gdt32_end - gdt32 - 1    ; Size of GDT - 1
    dd gdt32                    ; Base address of GDT

bits 32
pm_entry:
    mov ax, 0x10                ; Reload data segments with 0x10
    mov ds, ax
    mov es, ax
    mov fs, ax
    mov gs, ax
    mov ss, ax
    mov esp, 0x90000

    ; Write the message defined by msg_pm in bright green (0x0A) to VGA text buffer (0xB8000)
    mov esi, msg_pm
    mov edi, 0xB8000
    mov ah, 0x0A                ; Bright green on black
.print_loop:
    lodsb                       ; Load next char from [ESI] into AL, ESI++
    test al, al                 ; End of string (null byte)?
    jz .halt
    stosw                       ; Write AX (AL=char, AH=color) to [EDI], EDI += 2
    jmp .print_loop

.halt:
    hlt
    jmp .halt

msg_pm: db "ONLY AMIGA, MAKES IT POSSIBLE!", 0

; Pad Stage 2 to 4 sectors (2048 bytes)
times 2048 - ($ - $$) db 0
