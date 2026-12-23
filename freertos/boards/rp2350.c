#include <stdint.h>

// The boot ROM only starts an image with an IMAGE_DEF block in its first 4 KiB.
// This one marks an Arm executable for the secure state. picolibc places the
// `.init` sections at the start of flash, after the vector table.
__attribute__((section(".init.zpicobin"), used)) static const uint32_t rp2350__image_def[] = {
  0xffffded3, // PICOBIN_BLOCK_MARKER_START
  0x10210142, // IMAGE_TYPE: EXE, secure, Arm, RP2350
  0x000001ff, // LAST, of size 1
  0x00000000, // Links the block to itself
  0xab123579, // PICOBIN_BLOCK_MARKER_END
};

#define rp2350__reg(address) (*(volatile uint32_t *) (address))

// Every register has aliases that set and clear bits atomically.
#define rp2350__set(address, bits)   (rp2350__reg((address) + 0x2000) = (bits))
#define rp2350__clear(address, bits) (rp2350__reg((address) + 0x3000) = (bits))

#define RESETS_RESET      0x40020000
#define RESETS_RESET_DONE 0x40020008
#define RESETS_PLL_SYS    (1u << 14)

#define CLOCKS_CLK_REF_CTRL     0x40010030
#define CLOCKS_CLK_REF_DIV      0x40010034
#define CLOCKS_CLK_REF_SELECTED 0x40010038
#define CLOCKS_CLK_SYS_CTRL     0x4001003c
#define CLOCKS_CLK_SYS_DIV      0x40010040
#define CLOCKS_CLK_SYS_SELECTED 0x40010044

#define XOSC_CTRL    0x40048000
#define XOSC_STATUS  0x40048004
#define XOSC_STARTUP 0x4004800c

#define PLL_SYS_CS        0x40050000
#define PLL_SYS_PWR       0x40050004
#define PLL_SYS_FBDIV_INT 0x40050008
#define PLL_SYS_PRIM      0x4005000c

// Runs the system clock at 150 MHz from the 12 MHz crystal, in place of the
// 48 MHz or less that the boot ROM leaves it at. The boot ROM has already set
// up flash for reads at a third of the system clock, which stays within what
// the flash of the boards supports.
__attribute__((constructor(101))) static void
rp2350__init_clocks(void) {
  if (!(rp2350__reg(XOSC_STATUS) & (1u << 31))) {
    rp2350__reg(XOSC_STARTUP) = 47 * 64; // About 64 ms
    rp2350__reg(XOSC_CTRL) = (0xfab << 12) | 0xaa0;

    while (!(rp2350__reg(XOSC_STATUS) & (1u << 31)))
      continue;
  }

  // Run the system clock from the reference clock, and that from the crystal,
  // while the PLL is set up.
  rp2350__clear(CLOCKS_CLK_SYS_CTRL, 0x1);
  while (rp2350__reg(CLOCKS_CLK_SYS_SELECTED) != 0x1)
    continue;

  rp2350__reg(CLOCKS_CLK_REF_CTRL) = 0x2;
  while (rp2350__reg(CLOCKS_CLK_REF_SELECTED) != 0x4)
    continue;
  rp2350__reg(CLOCKS_CLK_REF_DIV) = 1 << 16;

  rp2350__set(RESETS_RESET, RESETS_PLL_SYS);
  rp2350__clear(RESETS_RESET, RESETS_PLL_SYS);
  while (!(rp2350__reg(RESETS_RESET_DONE) & RESETS_PLL_SYS))
    continue;

  // 12 MHz * 125 / (5 * 2) = 150 MHz.
  rp2350__reg(PLL_SYS_CS) = 1;
  rp2350__reg(PLL_SYS_FBDIV_INT) = 125;
  rp2350__clear(PLL_SYS_PWR, (1u << 0) | (1u << 5));
  while (!(rp2350__reg(PLL_SYS_CS) & (1u << 31)))
    continue;

  rp2350__reg(PLL_SYS_PRIM) = (5 << 16) | (2 << 12);
  rp2350__clear(PLL_SYS_PWR, 1u << 3);

  rp2350__reg(CLOCKS_CLK_SYS_CTRL) = 0x0;
  rp2350__reg(CLOCKS_CLK_SYS_DIV) = 1 << 16;
  rp2350__set(CLOCKS_CLK_SYS_CTRL, 0x1);
  while (rp2350__reg(CLOCKS_CLK_SYS_SELECTED) != 0x2)
    continue;
}
