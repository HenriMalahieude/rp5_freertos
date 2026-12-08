TRPL := aarch64-linux-gnu-

FLAGS := -nostdlib -nostartfiles -Wl,--build-id=none -T kernel.ld -static -no-pie -O2 \
		 -ffreestanding -mgeneral-regs-only -mcpu=cortex-a76 -Wl,--no-warn-rwx-segments -DGUEST
BUILD_DIR ?= .

KRNL_DIR := ./FreeRTOS_Kernel
KRNL_SRC := $(KRNL_DIR)/list.c $(KRNL_DIR)/tasks.c
APPL_SRC := $(wildcard ./*.c) $(wildcard ./*.S)
ARCH_DIR := $(abspath ./FreeRTOS_Kernel/portable/GCC/ARM_AARCH64)

INC := -I ./FreeRTOS_Kernel/include -I$(ARCH_DIR) -I.
SRC := $(APPL_SRC) $(KRNL_SRC) $(ARCH_DIR)/port.c $(ARCH_DIR)/portASM.S

kernel_frtosrp5.img: $(SRC)
	$(TRPL)gcc $(FLAGS) $(INC) -o $(BUILD_DIR)/kernel.elf $(SRC)
	$(TRPL)objcopy -O binary $(BUILD_DIR)/kernel.elf $(BUILD_DIR)/$@

#assuming build_dir = .
clean:
	rm -f kernel.elf kernel_frtosrp5.img

.PHONY: clean
