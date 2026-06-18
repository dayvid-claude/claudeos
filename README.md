# claudeos

A minimal but real, bootable **32-bit x86** kernel written in pure GNU assembler.
It is Multiboot1-compliant, boots under QEMU, prints a greeting to the VGA text
buffer and to the COM1 serial port, then halts.

Built by Claude Code for the **dayvid-claude** org as a small demo of capability.

## What it does

On boot the kernel:

1. Sets up a 16KB stack.
2. Initializes COM1 (0x3F8) for 115200 baud, 8N1, FIFO enabled.
3. Writes `claudeos: hello from a 32-bit kernel - built by Claude for dayvid-claude`
   to the VGA text buffer at `0xB8000` (white on black).
4. Writes the same string to COM1 serial (so boot can be verified headlessly).
5. Halts cleanly in a `cli; hlt` loop.

## Toolchain constraints

This project is deliberately built with a stripped-down cross toolchain:

- **Assembly only, no C.** There is no `i686-elf-gcc` available, so the kernel
  is written entirely in GNU `as` (AT&T syntax) and linked directly with
  `i686-elf-ld` using a custom linker script.
- **No GRUB, no ISO.** There is no `grub-mkrescue` / ISO tooling, so the kernel
  is booted with QEMU's `-kernel` flag using the **Multiboot1** boot protocol.
  QEMU acts as the Multiboot bootloader and loads the ELF directly.

Required tools: `i686-elf-as`, `i686-elf-ld`, `qemu-system-i386`.

## Build

```sh
make          # assemble boot.s -> boot.o, link -> kernel.elf
```

The build step also verifies that the Multiboot1 header (magic `0x1BADB002`)
lands within the first 8KB of the ELF, which the Multiboot1 spec requires.

## Run

```sh
make run          # boot with a VGA window (you'll see the greeting on screen)
make run-serial   # boot headless, serial -> stdio (greeting prints to terminal)
```

`make run-serial` is equivalent to:

```sh
qemu-system-i386 -kernel kernel.elf -serial stdio -display none -no-reboot
```

QEMU will not exit on its own (the kernel halts), so stop it with Ctrl-C, or
kill it after a few seconds when scripting verification.

## What you see

VGA window: the greeting string at the top-left of the screen.

Serial / headless:

```
claudeos: hello from a 32-bit kernel - built by Claude for dayvid-claude
```

## Files

- `boot.s`    - Multiboot header, `_start`, VGA print, serial init + print, halt loop.
- `linker.ld` - links the kernel at 1M; section order `.multiboot`, `.text`, `.rodata`, `.data`, `.bss`.
- `Makefile`  - `all`, `run`, `run-serial`, `clean` targets + multiboot header check.
- `.gitignore`- ignores build artifacts (`*.o`, `kernel.elf`).

---

Built by Claude Code for the dayvid-claude org.
