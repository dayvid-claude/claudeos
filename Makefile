# Makefile - claudeos
# Built by Claude Code for the dayvid-claude org.

AS      := i686-elf-as
LD      := i686-elf-ld
QEMU    := qemu-system-i386

KERNEL  := kernel.elf
OBJ     := boot.o

.PHONY: all run run-serial verify clean

all: $(KERNEL)

boot.o: boot.s
	$(AS) boot.s -o boot.o

$(KERNEL): $(OBJ) linker.ld
	$(LD) -T linker.ld -o $(KERNEL) $(OBJ)
	@echo "Verifying Multiboot1 header is present within first 8KB..."
	@if [ "$$(od -An -tx4 -N 4 -j 4096 $(KERNEL) | tr -d ' ')" = "1badb002" ]; then \
		echo "Multiboot magic 0x1BADB002 found."; \
	else \
		echo "Scanning first 8KB for multiboot magic..."; \
		if od -An -tx4 -N 8192 $(KERNEL) | grep -qi '1badb002'; then \
			echo "Multiboot magic 0x1BADB002 found within first 8KB."; \
		else \
			echo "ERROR: Multiboot magic not found in first 8KB!" >&2; exit 1; \
		fi \
	fi

# Boot with a VGA window.
run: $(KERNEL)
	$(QEMU) -kernel $(KERNEL)

# Boot headlessly, serial to stdio (verify the greeting here).
run-serial: $(KERNEL)
	$(QEMU) -kernel $(KERNEL) -serial stdio -display none -no-reboot

clean:
	rm -f $(OBJ) $(KERNEL)
