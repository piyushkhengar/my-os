NASM      := nasm
CC        := x86_64-elf-gcc
LD        := x86_64-elf-ld
QEMU      := qemu-system-x86_64

BUILD_DIR := build
OS_IMG    := $(BUILD_DIR)/os.img

QEMU_FLAGS := -drive format=raw,file=$(OS_IMG) -serial stdio -no-reboot

.PHONY: all run debug clean

all: $(OS_IMG)

$(BUILD_DIR):
	mkdir -p $(BUILD_DIR)

BOOT_BIN   := $(BUILD_DIR)/boot.bin
STAGE2_BIN := $(BUILD_DIR)/stage2.bin
KERNEL_BIN := $(BUILD_DIR)/kernel.bin

CFLAGS := -ffreestanding -mcmodel=kernel -mno-red-zone -mno-mmx -mno-sse -mno-sse2 -Wall -Wextra -O2

$(BOOT_BIN): boot/boot.asm | $(BUILD_DIR)
	$(NASM) -f bin $< -o $@

$(STAGE2_BIN): boot/stage2.asm | $(BUILD_DIR)
	$(NASM) -f bin $< -o $@

$(BUILD_DIR)/main.o: kernel/main.c | $(BUILD_DIR)
	$(CC) $(CFLAGS) -c $< -o $@

$(KERNEL_BIN): $(BUILD_DIR)/main.o linker.ld
	$(LD) -T linker.ld --oformat binary -o $@ $<
	truncate -s 8192 $@

$(OS_IMG): $(BOOT_BIN) $(STAGE2_BIN) $(KERNEL_BIN)
	cat $(BOOT_BIN) $(STAGE2_BIN) $(KERNEL_BIN) > $@

run: $(OS_IMG)
	$(QEMU) $(QEMU_FLAGS)

debug: $(OS_IMG)
	$(QEMU) $(QEMU_FLAGS) -s -S

clean:
	rm -rf $(BUILD_DIR)
