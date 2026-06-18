/* linker.ld - link claudeos kernel at 1M for Multiboot1.
 * Built by Claude Code for the dayvid-claude org.
 */
ENTRY(_start)

SECTIONS
{
    /* Conventional load address for Multiboot kernels. */
    . = 1M;

    /* Multiboot header must come first so it lands within the first 8KB. */
    .multiboot : ALIGN(4)
    {
        *(.multiboot)
    }

    .text : ALIGN(4K)
    {
        *(.text)
    }

    .rodata : ALIGN(4K)
    {
        *(.rodata)
    }

    .data : ALIGN(4K)
    {
        *(.data)
    }

    .bss : ALIGN(4K)
    {
        *(COMMON)
        *(.bss)
    }
}
