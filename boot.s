/* boot.s - Multiboot1 32-bit x86 kernel in pure GNU as (AT&T syntax)
 * Built by Claude Code for the dayvid-claude org.
 *
 * Boots via QEMU `-kernel` using the Multiboot1 protocol (no GRUB/ISO).
 * Prints a greeting to the VGA text buffer (0xB8000) and to COM1 (0x3F8),
 * then halts.
 */

/* --- Multiboot1 header constants --- */
.set MB_MAGIC,    0x1BADB002
.set MB_ALIGN,    1 << 0              /* align loaded modules on page boundaries */
.set MB_MEMINFO,  1 << 1              /* provide memory map */
.set MB_FLAGS,    MB_ALIGN | MB_MEMINFO
.set MB_CHECKSUM, -(MB_MAGIC + MB_FLAGS)

/* --- Multiboot header (must be in first 8KB, 4-byte aligned) --- */
.section .multiboot, "a"
.align 4
    .long MB_MAGIC
    .long MB_FLAGS
    .long MB_CHECKSUM

/* --- Stack (16KB) in BSS --- */
.section .bss
.align 16
stack_bottom:
    .skip 16384
stack_top:

/* --- Read-only data --- */
.section .rodata
greeting:
    .asciz "claudeos: hello from a 32-bit kernel - built by Claude for dayvid-claude"

/* --- Code --- */
.section .text
.global _start
.type _start, @function
_start:
    /* Set up the stack */
    mov $stack_top, %esp

    /* Initialize COM1 serial (0x3F8) */
    call serial_init

    /* Print greeting to VGA text buffer */
    call vga_print

    /* Print greeting to COM1 serial */
    call serial_print

    /* Halt cleanly */
.Lhang:
    cli
    hlt
    jmp .Lhang

/* ---------------------------------------------------------------------------
 * serial_init: configure COM1 (0x3F8) for 115200 8N1, FIFO enabled.
 * --------------------------------------------------------------------------- */
.type serial_init, @function
serial_init:
    /* Disable all interrupts:  IER (0x3F9) = 0x00 */
    mov $0x3F9, %dx
    mov $0x00, %al
    out %al, %dx

    /* Enable DLAB:  LCR (0x3FB) = 0x80 */
    mov $0x3FB, %dx
    mov $0x80, %al
    out %al, %dx

    /* Set baud divisor to 1 (115200) -> DLL=0x01 (0x3F8), DLM=0x00 (0x3F9) */
    mov $0x3F8, %dx
    mov $0x01, %al
    out %al, %dx
    mov $0x3F9, %dx
    mov $0x00, %al
    out %al, %dx

    /* 8 bits, no parity, 1 stop bit; clear DLAB:  LCR (0x3FB) = 0x03 */
    mov $0x3FB, %dx
    mov $0x03, %al
    out %al, %dx

    /* Enable FIFO, clear them, 14-byte threshold:  FCR (0x3FA) = 0xC7 */
    mov $0x3FA, %dx
    mov $0xC7, %al
    out %al, %dx

    /* RTS/DSR set, OUT2 enabled:  MCR (0x3FC) = 0x0B */
    mov $0x3FC, %dx
    mov $0x0B, %al
    out %al, %dx

    ret

/* ---------------------------------------------------------------------------
 * serial_putc: send AL over COM1, polling LSR (0x3FD) bit 5 (THR empty).
 * Clobbers: %dx, %ah, %al (caller saves AL of interest)
 * --------------------------------------------------------------------------- */
.type serial_putc, @function
serial_putc:
    mov %al, %ah            /* stash byte to send in AH */
.Lwait_thr:
    mov $0x3FD, %dx         /* Line Status Register */
    in  %dx, %al
    test $0x20, %al         /* bit 5 = THR empty */
    jz  .Lwait_thr
    mov $0x3F8, %dx         /* Transmit Holding Register */
    mov %ah, %al
    out %al, %dx
    ret

/* ---------------------------------------------------------------------------
 * serial_print: write the greeting string + CRLF to COM1.
 * --------------------------------------------------------------------------- */
.type serial_print, @function
serial_print:
    mov $greeting, %esi
.Lsp_loop:
    lodsb                   /* AL = [ESI++], zero-extended scan of asciz */
    test %al, %al
    jz  .Lsp_done
    call serial_putc
    jmp .Lsp_loop
.Lsp_done:
    mov $0x0D, %al          /* CR */
    call serial_putc
    mov $0x0A, %al          /* LF */
    call serial_putc
    ret

/* ---------------------------------------------------------------------------
 * vga_print: write the greeting to the VGA text buffer at 0xB8000.
 * Attribute 0x0F = white on black.
 * --------------------------------------------------------------------------- */
.type vga_print, @function
vga_print:
    mov $greeting, %esi
    mov $0xB8000, %edi
    mov $0x0F, %ah          /* attribute byte: white on black */
.Lvga_loop:
    mov (%esi), %al
    test %al, %al
    jz  .Lvga_done
    mov %al, (%edi)         /* character */
    mov %ah, 1(%edi)        /* attribute */
    inc %esi
    add $2, %edi
    jmp .Lvga_loop
.Lvga_done:
    ret

/* Mark stack non-executable */
.section .note.GNU-stack, "", @progbits
