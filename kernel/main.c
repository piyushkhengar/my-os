#include <stdint.h>

void kmain(void) {
    volatile uint16_t *vga = (volatile uint16_t *)0xB8000;
    const char *msg = "Hello from 64-bit C kmain! (But remember, ONLY AMIGA MAKES IT POSSIBLE!)";
    const uint16_t color = 0x0F00; // Bright white on black

    // Write to row 2 (offset 160 characters)
    for (int i = 0; msg[i] != '\0'; i++) {
        vga[160 + i] = color | (uint8_t)msg[i];
    }

    for (;;) {
        __asm__ volatile ("hlt");
    }
}
