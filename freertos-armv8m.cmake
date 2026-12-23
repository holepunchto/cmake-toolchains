set(CMAKE_SYSTEM_NAME FreeRTOS)
set(CMAKE_SYSTEM_PROCESSOR armv8m)

include("${CMAKE_CURRENT_LIST_DIR}/freertos/find-clang.cmake")
include("${CMAKE_CURRENT_LIST_DIR}/picolibc/find-picolibc.cmake")

set(CMAKE_C_COMPILER_TARGET thumbv8m.main-none-eabihf)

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

# The driver gives Armv8-M Mainline a double precision FPU by default, but the
# Cortex-M33 has only a single precision one.
foreach(language IN ITEMS ASM C CXX)
  append_flags_once(CMAKE_${language}_FLAGS_INIT "-mfpu=fpv5-sp-d16")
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
    SYSTEM arm
    PORT GCC_ARM_CM33_NTZ_NONSECURE
    OPTIONS -M mps2-an505 -cpu cortex-m33
    FLASH 0x10000000
    FLASH_SIZE 0x400000
    RAM 0x38000000
    RAM_SIZE 0x400000
  )
elseif(FREERTOS_BOARD STREQUAL "rp2350")
  include("${CMAKE_CURRENT_LIST_DIR}/freertos/openocd.cmake")

  # The smallest flash of the boards, such as 4 MiB on the Pico 2, and the
  # 520 KiB of SRAM. Only the first of the two cores runs.
  use_openocd(
    PORT GCC_ARM_CM33_NTZ_NONSECURE
    OPTIONS -f interface/cmsis-dap.cfg -c "set USE_CORE 0" -f target/rp2350.cfg -c "adapter speed 5000"
    FLASH 0x10000000
    FLASH_SIZE 0x400000
    RAM 0x20000000
    RAM_SIZE 0x82000
    DEFINITIONS configCPU_CLOCK_HZ=150000000
    SOURCES "${CMAKE_CURRENT_LIST_DIR}/freertos/boards/rp2350.c"
  )
elseif(FREERTOS_BOARD)
  message(FATAL_ERROR "Unknown FreeRTOS board '${FREERTOS_BOARD}'")
endif()

# Linking an executable takes the linker script and startup code of a board,
# which only the firmware that embeds the build has.
set(CMAKE_TRY_COMPILE_TARGET_TYPE STATIC_LIBRARY)

# No compiler predefines anything for FreeRTOS.
add_compile_definitions(__FREERTOS__)

include("${CMAKE_CURRENT_LIST_DIR}/external-project/use-toolchain.cmake")
