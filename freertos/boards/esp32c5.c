#include <stdint.h>

// The boot ROM maps flash at 0x42000000 and, finding this magic twice at the
// start of flash, jumps to the instruction that follows it. The linker places
// the section there, ahead of the flash of picolibc, and keeps it although
// nothing refers to it.
__asm__(
  ".section .esp32c5.boot, \"axR\"\n"
  ".word 0xaedb041d\n"
  ".word 0xaedb041d\n"
  "j _start\n"
  ".previous\n"
);

#define esp32c5__reg(address) (*(volatile uint32_t *) (address))

#define ESP32C5_WDT_KEY 0x50d83aa1

#define TIMG0_BASE         0x60008000
#define TIMG1_BASE         0x60009000
#define TIMG_WDTCONFIG0    0x48
#define TIMG_WDTWPROTECT   0x64
#define TIMG_WDT_EN        (1u << 31)
#define TIMG_WDT_UPDATE    (1u << 22)
#define TIMG_WDT_FLASHBOOT (1u << 14)

#define LP_WDT_CONFIG0       0x600b1c00
#define LP_WDT_WPROTECT      0x600b1c18
#define LP_WDT_SWD_CONFIG    0x600b1c1c
#define LP_WDT_SWD_WPROTECT  0x600b1c20
#define LP_WDT_EN            (1u << 31)
#define LP_WDT_FLASHBOOT     (1u << 12)
#define LP_WDT_SWD_AUTO_FEED (1u << 18)

#define CLIC_INT_CTRL(n) (0x20801000 + (n) * 4)

static void
esp32c5__disable_timg_wdt(uint32_t base) {
  esp32c5__reg(base + TIMG_WDTWPROTECT) = ESP32C5_WDT_KEY;
  esp32c5__reg(base + TIMG_WDTCONFIG0) &= ~(TIMG_WDT_EN | TIMG_WDT_FLASHBOOT);
  esp32c5__reg(base + TIMG_WDTCONFIG0) |= TIMG_WDT_UPDATE;
  esp32c5__reg(base + TIMG_WDTWPROTECT) = 0;
}

// The boot ROM leaves the watchdogs running, which would reset the chip during
// any test that runs for longer than a moment.
__attribute__((constructor(101))) static void
esp32c5__disable_watchdogs(void) {
  esp32c5__disable_timg_wdt(TIMG0_BASE);
  esp32c5__disable_timg_wdt(TIMG1_BASE);

  esp32c5__reg(LP_WDT_WPROTECT) = ESP32C5_WDT_KEY;
  esp32c5__reg(LP_WDT_CONFIG0) &= ~(LP_WDT_EN | LP_WDT_FLASHBOOT);
  esp32c5__reg(LP_WDT_WPROTECT) = 0;

  esp32c5__reg(LP_WDT_SWD_WPROTECT) = ESP32C5_WDT_KEY;
  esp32c5__reg(LP_WDT_SWD_CONFIG) |= LP_WDT_SWD_AUTO_FEED;
  esp32c5__reg(LP_WDT_SWD_WPROTECT) = 0;
}

// The CLIC only delivers the machine timer interrupt, 7, that drives the tick
// once enabled, as a machine mode interrupt at the highest level.
__attribute__((constructor(101))) static void
esp32c5__enable_timer_interrupt(void) {
  esp32c5__reg(CLIC_INT_CTRL(7)) = (0xffu << 24) | (0xc0u << 16) | (1u << 8);
}
