bits 16
org 0x7E00

%define E820_COUNT_ADDR 0x0500
%define E820_ENTRIES_ADDR 0x0504
%define E820_MAX_ENTRIES 32

stage2_start:
    mov [boot_drive], dl        ; Save boot drive passed from Stage 1

    mov si, slog_stage2
    call serial_print

    mov si, msg_stage2
    call print_string

    call detect_memory
    mov si, slog_e820
    call serial_print

    call load_kernel
    mov si, slog_kernel
    call serial_print

    mov si, msg_e820_ok
    call print_string

    ; Enable A20 line, load 32-bit GDT, and switch to Protected Mode
    mov si, slog_pm
    call serial_print
    call enable_a20

    mov si, slog_gdt_base
    call serial_print
    mov eax, [gdt32_descriptor + 2]
    call serial_hex32
    mov si, slog_gdt_lim
    call serial_print
    mov ax, [gdt32_descriptor]
    call serial_hex16
    mov si, slog_crlf
    call serial_print

    mov si, slog_cr0
    call serial_print
    mov eax, cr0
    call serial_hex32
    mov si, slog_crlf
    call serial_print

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
    push ax
    mov si, slog_a20_before
    call serial_print
    pop ax
    push ax
    call serial_hex8
    mov si, slog_crlf
    call serial_print
    pop ax

    or al, 2
    out 0x92, al

    in al, 0x92
    push ax
    mov si, slog_a20_after
    call serial_print
    pop ax
    call serial_hex8
    mov si, slog_crlf
    call serial_print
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
    mov si, slog_kload_dl
    call serial_print
    mov al, [boot_drive]
    call serial_hex8
    mov si, slog_kload_si
    call serial_print
    mov ax, kernel_dap
    call serial_hex16
    mov si, slog_crlf
    call serial_print

    mov ah, 0x42
    mov dl, [boot_drive]
    mov si, kernel_dap
    int 0x13
    jc .disk_err
    ret
.disk_err:
    push ax                     ; Save AH error code
    mov si, slog_kerr
    call serial_print
    pop ax
    mov al, ah
    call serial_hex8
    mov si, slog_crlf
    call serial_print
    mov si, msg_kerr
    call print_string
.halt:
    cli
    hlt
    jmp .halt

%include "boot/serial16.asm"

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
    jz .enter_long_mode
    stosw                       ; Write AX (AL=char, AH=color) to [EDI], EDI += 2
    jmp .print_loop

.enter_long_mode:
    ; 1. Zero out 3 pages (12 KB) for PML4 (0x1000), PDPT (0x2000), PD (0x3000)
    mov edi, 0x1000
    xor eax, eax
    mov ecx, 3072               ; 3072 * 4 bytes = 12288 bytes
    rep stosd

    ; 2. Wire up 4-level page tables (identity-map first 2MB with a 2MB huge page)
    mov dword [0x1000], 0x2003  ; PML4[0] -> PDPT at 0x2000 (Present + Writable)
    mov dword [0x2000], 0x3003  ; PDPT[0] -> PD   at 0x3000 (Present + Writable)
    mov dword [0x3000], 0x0083  ; PD[0]   -> 0x00000000    (Present + Writable + 2MB Page)

    ; 3. Load PML4 address into CR3
    mov eax, 0x1000
    mov cr3, eax

    ; 4. Enable PAE (CR4 bit 5)
    mov eax, cr4
    or eax, 1 << 5
    mov cr4, eax

    ; 5. Enable Long Mode in IA32_EFER MSR (0xC0000080, bit 8)
    mov ecx, 0xC0000080
    rdmsr
    or eax, 1 << 8
    wrmsr

    ; 6. Enable Paging (CR0 bit 31)
    mov eax, cr0
    or eax, 1 << 31
    mov cr0, eax

    ; 7. Load 64-bit GDT and far-jump to 64-bit Long Mode
    lgdt [gdt64_descriptor]
    jmp 0x08:lm_entry

; 64-bit Global Descriptor Table
align 8
gdt64:
    dq 0x0000000000000000       ; 0x00: Null descriptor
    dq 0x00209A0000000000       ; 0x08: 64-bit Code segment (L=1, D/B=0, exec/read)
    dq 0x00CF92000000FFFF       ; 0x10: 64-bit Data segment (read/write)
gdt64_end:

gdt64_descriptor:
    dw gdt64_end - gdt64 - 1
    dd gdt64

bits 64
lm_entry:
    mov ax, 0x10
    mov ds, ax
    mov es, ax
    mov fs, ax
    mov gs, ax
    mov ss, ax
    mov rsp, 0x90000

    ; Write msg_lm in bright cyan (0x0B) to Row 1 of VGA text buffer (0xB80A0)
    mov rsi, msg_lm
    mov rdi, 0xB80A0            ; Row 1, Column 0 (0xB8000 + 160 bytes)
    mov ah, 0x0B                ; Bright cyan on black
.print_loop:
    lodsb                       ; Load next char from [RSI] into AL, RSI++
    test al, al                 ; End of string (null byte)?
    jz .call_kernel
    stosw                       ; Write AX (AL=char, AH=color) to [RDI], RDI += 2
    jmp .print_loop

.call_kernel:
    ; Jump into 64-bit C kmain() at 0x10000
    mov rax, 0x10000
    call rax

.halt:
    hlt
    jmp .halt

boot_drive:  db 0
msg_kerr:    db "Kernel load error!", 0x0D, 0x0A, 0
slog_stage2: db "[stage2] Entered Stage 2", 0x0D, 0x0A, 0
slog_e820:   db "[stage2] E820 memory map detected", 0x0D, 0x0A, 0
slog_kernel: db "[stage2] Kernel loaded at 0x10000", 0x0D, 0x0A, 0
slog_pm:         db "[stage2] Enabling A20 & switching to Protected/Long Mode", 0x0D, 0x0A, 0
slog_a20_before: db "[stage2] A20 port 0x92 before: ", 0
slog_a20_after:  db "[stage2] A20 port 0x92 after:  ", 0
slog_crlf:       db 0x0D, 0x0A, 0
slog_kerr:       db "[stage2] Kernel disk read failed, AH=", 0
slog_kload_dl:   db "[stage2] load_kernel: DL=", 0
slog_kload_si:   db ", SI=", 0
slog_e820_cnt:   db "[stage2] E820 entries=", 0
slog_e820_stop:  db ", stop=", 0
slog_e820_ebx0:  db "EBX=0", 0
slog_e820_cf:    db "CF=1", 0
slog_e820_smap:  db "bad SMAP", 0
slog_e820_max:   db "max entries", 0
slog_gdt_base:   db "[stage2] gdt32 base=", 0
slog_gdt_lim:    db ", limit=", 0
slog_cr0:        db "[stage2] CR0 before PM=", 0

align 4
kernel_dap:
    db 0x10                     ; Size of DAP (16 bytes)
    db 0x00                     ; Reserved
    dw 16                       ; 16 sectors (8192 bytes)
    dw 0x0000                   ; Destination offset
    dw 0x1000                   ; Destination segment (0x1000:0x0000 = 0x10000)
    dq 5                        ; Starting LBA (1 boot + 4 stage2 = 5)

msg_pm: db "PROTECTED MODE ENABLED (ONLY AMIGA, MAKES IT POSSIBLE!)", 0
msg_lm: db "LONG MODE ENABLED (ONLY AMIGA, MAKES IT POSSIBLE!)", 0

; Pad Stage 2 to 4 sectors (2048 bytes)
times 2048 - ($ - $$) db 0
