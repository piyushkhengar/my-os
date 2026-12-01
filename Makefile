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

$(OS_IMG): | $(BUILD_DIR)
	dd if=/dev/zero of=$(OS_IMG) bs=512 count=1

run: $(OS_IMG)
	$(QEMU) $(QEMU_FLAGS)

debug: $(OS_IMG)
	$(QEMU) $(QEMU_FLAGS) -s -S

clean:
	rm -rf $(BUILD_DIR)
