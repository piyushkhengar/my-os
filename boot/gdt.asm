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
