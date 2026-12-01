# my-os

A first-principles x86_64 operating system built from scratch in Assembly and C, targeting QEMU.

## Building & Running

### Prerequisites (macOS)

```sh
brew install nasm x86_64-elf-gcc x86_64-elf-gdb qemu
```

### Commands

- `make` — Build the raw disk image (`build/os.img`)
- `make run` — Boot `build/os.img` in QEMU
- `make debug` — Boot in QEMU paused with GDB stub (`-s -S` on `localhost:1234`)
- `make clean` — Remove build artifacts

---

## The First-Principles x86_64 OS Curriculum

Each layer below is scoped to be a self-contained milestone with a visible, verifiable result in QEMU.

### Phase 1: Bare-Metal Boot & CPU Mode Transitions (Pure Assembly)

- **Layer 0 — Toolchain & QEMU Harness:** Set up `nasm`, an `x86_64-elf` cross-compiler (`gcc` + `ld`), `qemu-system-x86_64`, and a clean `Makefile` that builds a raw disk image and boots it in QEMU with GDB stub support (`-s -S`).
- **Layer 1 — 512-Byte Boot Sector (16-bit Real Mode):** Write Stage 1 (`boot.asm`) loaded by BIOS at `0x7C00`, ending with `0x55AA`. Print a string to the screen using BIOS interrupt `int 0x10` (teletype output) and halt cleanly.
- **Layer 2 — Disk Loading & Memory Map:** Use BIOS `int 0x13` (Extended Read / LBA) to load a multi-sector Stage 2 bootloader from disk into RAM. Query the BIOS E820 memory map (`int 0x15, EAX=0xE820`) while still in Real Mode and store the physical RAM regions in a known memory location for the kernel.
- **Layer 3 — 32-bit Protected Mode & 64-bit Long Mode Trampoline:** Enable the A20 line, load a 32-bit GDT, switch `CR0.PE`, then construct minimal 4-level page tables (identity-mapping the first 2MB), enable PAE + `EFER.LME` + paging, load a 64-bit GDT, and jump into your 64-bit C entry point (`kmain`).

### Phase 2: Hardware Output & Interrupts (Entering C)

- **Layer 4 — Bare-Metal Drivers (Serial UART & VGA Text Mode):** Write a polling UART serial driver (`COM1` at port `0x3F8`) so `kprintf` logs straight to your macOS terminal via QEMU's `-serial stdio`, plus a VGA text-mode buffer driver at `0xB8000` with scrolling and cursor control.
- **Layer 5 — Interrupt Descriptor Table (IDT) & CPU Exceptions:** Build the 64-bit IDT and Assembly interrupt stubs (`ISR 0–31`) that save/restore all 16 registers. Catch CPU exceptions like Divide-by-Zero (`#DE`) and Page Fault (`#PF`) and print a full register dump instead of letting QEMU silently triple-fault.
- **Layer 6 — Programmable Interrupt Controller (PIC) & Hardware IRQs:** Remap the legacy 8259 PIC so hardware IRQs don't collide with CPU exceptions. Wire up the Programmable Interval Timer (PIT) for a system tick counter and a PS/2 keyboard driver (scancode translation + ring buffer) so you can type into a basic kernel monitor/shell.

### Phase 3: Memory Management

- **Layer 7 — Physical Memory Manager (PMM):** Parse the E820 memory map saved in Layer 2 and build a bitmap page-frame allocator (`pmm_alloc_frame` / `pmm_free_frame`) managing 4KB physical frames while protecting your kernel binary and bootloader regions.
- **Layer 8 — Virtual Memory Manager (VMM) & Higher-Half Kernel:** Replace the bootloader's temporary 2MB identity map with full 4-level page table management (`vmm_map_page`, `vmm_unmap_page`, `invlpg`), move the kernel into the higher half (`0xFFFFFFFF80000000`), and handle `#PF` page faults cleanly.
- **Layer 9 — Kernel Heap (`kmalloc` / `kfree`):** Build a dynamic heap allocator on top of the VMM (start with a clean free-list / boundary-tag allocator) so the rest of the OS can allocate dynamic data structures.

### Phase 4: Multitasking, User Space & Storage

- **Layer 10 — Preemptive Multitasking (Kernel Threads):** Implement `struct thread`, per-thread kernel stacks, and an assembly `switch_context` routine triggered by the PIT timer IRQ to round-robin schedule concurrent kernel threads.
- **Layer 11 — Ring 3 User Space & Syscalls:** Add Ring 3 segments + a Task State Segment (TSS) to the GDT, transition a thread into unprivileged Ring 3 execution via `iretq`, and implement `syscall`/`sysret` (or `int 0x80`) for `sys_write` and `sys_exit`.
- **Layer 12 — Block Storage & Simple Filesystem:** Write a PIO-mode ATA disk driver (or VirtIO block driver), build a Virtual File System (VFS) layer, and mount a minimal read-only filesystem (like a custom flat archive or `tar` ramdisk/disk image) so Ring 3 programs can be loaded from disk rather than hardcoded into the kernel.
