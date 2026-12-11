#include <stdint.h>

#define COM1_PORT 0x3F8
#define E820_COUNT_ADDR   0x0500
#define E820_ENTRIES_ADDR 0x0504

struct e820_entry {
    uint64_t base;
    uint64_t length;
    uint32_t type;
    uint32_t acpi_ext;
} __attribute__((packed));

static inline void outb(uint16_t port, uint8_t val) {
    __asm__ volatile ("outb %0, %1" : : "a"(val), "Nd"(port));
}

static inline uint8_t inb(uint16_t port) {
    uint8_t ret;
    __asm__ volatile ("inb %1, %0" : "=a"(ret) : "Nd"(port));
    return ret;
}

static void serial_putc(char c) {
    while ((inb(COM1_PORT + 5) & 0x20) == 0) {}
    outb(COM1_PORT, (uint8_t)c);
}

static void serial_print(const char *s) {
    for (int i = 0; s[i] != '\0'; i++) {
        if (s[i] == '\n') {
            serial_putc('\r');
        }
        serial_putc(s[i]);
    }
}

static void serial_hex(uint64_t val) {
    const char *hex = "0123456789ABCDEF";
    serial_print("0x");
    for (int shift = 60; shift >= 0; shift -= 4) {
        serial_putc(hex[(val >> shift) & 0xF]);
    }
}

static void serial_dec(uint32_t val) {
    char buf[12];
    int i = 0;
    if (val == 0) {
        serial_putc('0');
        return;
    }
    while (val > 0) {
        buf[i++] = (char)('0' + (val % 10));
        val /= 10;
    }
    while (i > 0) {
        serial_putc(buf[--i]);
    }
}

static const char *e820_type_str(uint32_t type) {
    switch (type) {
        case 1: return "Usable";
        case 2: return "Reserved";
        case 3: return "ACPI Reclaimable";
        case 4: return "ACPI NVS";
        case 5: return "Bad Memory";
        default: return "Unknown";
    }
}

static void log_e820_map(void) {
    uint32_t count = *(volatile uint32_t *)E820_COUNT_ADDR;
    struct e820_entry *entries = (struct e820_entry *)E820_ENTRIES_ADDR;

    serial_print("[kmain] E820 Memory Map (");
    serial_dec(count);
    serial_print(" entries):\n");

    for (uint32_t i = 0; i < count; i++) {
        serial_print("  [");
        serial_dec(i);
        serial_print("] Base: ");
        serial_hex(entries[i].base);
        serial_print(" | Length: ");
        serial_hex(entries[i].length);
        serial_print(" | Type: ");
        serial_print(e820_type_str(entries[i].type));
        serial_print("\n");
    }
}

void kmain(void) {
    serial_print("[kmain] Entered 64-bit C kmain()\n");
    log_e820_map();

    volatile uint16_t *vga = (volatile uint16_t *)0xB8000;
    const char *msg = "Hello from 64-bit C kmain! (But remember, ONLY AMIGA MAKES IT POSSIBLE!)";
    const uint16_t color = 0x0F00; // Bright white on black

    // Write to row 2 (offset 160 characters)
    for (int i = 0; msg[i] != '\0'; i++) {
        vga[160 + i] = color | (uint8_t)msg[i];
    }

    serial_print("[kmain] VGA banner written, halting.\n");

    for (;;) {
        __asm__ volatile ("hlt");
    }
}
