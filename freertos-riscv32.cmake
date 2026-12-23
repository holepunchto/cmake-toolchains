set(CMAKE_SYSTEM_NAME FreeRTOS)
set(CMAKE_SYSTEM_PROCESSOR riscv32)

include("${CMAKE_CURRENT_LIST_DIR}/freertos/find-clang.cmake")
include("${CMAKE_CURRENT_LIST_DIR}/picolibc/find-picolibc.cmake")

set(CMAKE_C_COMPILER_TARGET riscv32-unknown-none-elf)

find_llvm_builtins("${clang}" "${CMAKE_C_COMPILER_TARGET}" llvm_builtins)

find_picolibc_sysroot("${CMAKE_C_COMPILER_TARGET}" picolibc_sysroot)

set(CMAKE_SYSROOT "${picolibc_sysroot}")

set(CMAKE_LINKER_TYPE LLD)

set(CMAKE_C_COMPILER "${clang}")

set(CMAKE_CXX_COMPILER "${clang++}")
set(CMAKE_CXX_COMPILER_TARGET ${CMAKE_C_COMPILER_TARGET})
set(CMAKE_CXX_COMPILER_CLANG_SCAN_DEPS "${clang-scan-deps}")

set(CMAKE_ASM_COMPILER "${clang}")
set(CMAKE_ASM_COMPILER_TARGET ${CMAKE_C_COMPILER_TARGET})

# The driver defaults to the same `rv32imac` baseline and `ilp32` ABI, but
# leaves out the CSR and fence instructions that the FreeRTOS port for RISC-V
# relies on.
foreach(language IN ITEMS ASM C CXX)
  append_flags_once(CMAKE_${language}_FLAGS_INIT "-march=rv32imac_zicsr_zifencei -mabi=ilp32")
endforeach()

# Executables are laid out by the linker script of the board they run on. Until
# a project passes one with `-T`, the generic one of picolibc stands in, so that
# builds that link executables of their own still succeed.
append_flags_once(CMAKE_EXE_LINKER_FLAGS_INIT "-Wl,--default-script=picolibc.ld")

if(FREERTOS_QEMU AND FREERTOS_BOARD)
  message(FATAL_ERROR "FREERTOS_QEMU and FREERTOS_BOARD are mutually exclusive")
endif()

if(FREERTOS_QEMU)
  include("${CMAKE_CURRENT_LIST_DIR}/freertos/qemu.cmake")

  use_qemu(
    SYSTEM riscv32
    PORT GCC_RISC_V
    OPTIONS -M virt -bios none
    FLASH 0x80000000
    FLASH_SIZE 0x400000
    RAM 0x80400000
    RAM_SIZE 0x1000000
  )
elseif(FREERTOS_BOARD STREQUAL "esp32c5")
  include("${CMAKE_CURRENT_LIST_DIR}/freertos/openocd.cmake")

  # The 16 MiB of flash that the boot ROM maps, after the 16 bytes of the boot
  # header, and the SRAM below the stack of the boot ROM. The CLINT timer runs
  # at 192 MHz with the clocks that the boot ROM leaves, and its interrupt goes
  # through a CLIC. Only Espressif's OpenOCD supports the chip, and writes the
  # flash as a raw image.
  use_openocd(
    PORT GCC_RISC_V
    OPTIONS -c "set ESP_RTOS none" -f board/esp32c5-builtin.cfg
    PROGRAM program_esp
    BINARY 0x0
    FLASH 0x42000010
    FLASH_SIZE 0xfffff0
    RAM 0x40800000
    RAM_SIZE 0x5e5a0
    DEFINITIONS
      configCPU_CLOCK_HZ=192000000
      configMTIME_BASE_ADDRESS=0x2000bff8
      configMTIMECMP_BASE_ADDRESS=0x20004000
      portasmHAS_CLIC=1
    SOURCES "${CMAKE_CURRENT_LIST_DIR}/freertos/boards/esp32c5.c"
  )

  append_flags_once(CMAKE_EXE_LINKER_FLAGS_INIT "-Wl,--section-start=.esp32c5.boot=0x42000000")
elseif(FREERTOS_BOARD)
  message(FATAL_ERROR "Unknown FreeRTOS board '${FREERTOS_BOARD}'")
endif()

# Linking an executable takes the linker script and startup code of a board,
# which only the firmware that embeds the build has.
set(CMAKE_TRY_COMPILE_TARGET_TYPE STATIC_LIBRARY)

# No compiler predefines anything for FreeRTOS.
add_compile_definitions(__FREERTOS__)

include("${CMAKE_CURRENT_LIST_DIR}/external-project/use-toolchain.cmake")
