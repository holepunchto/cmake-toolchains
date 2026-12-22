include_guard()

include("${CMAKE_CURRENT_LIST_DIR}/semihosting.cmake")

# Runs executables under QEMU on top of the FreeRTOS kernel, so that tests can
# run in place of on a board. Semihosting stands in for the console, the command
# line and the exit status, which takes startup code of its own and a memory
# layout that fits the machine.
function(use_qemu)
  cmake_parse_arguments(PARSE_ARGV 0 ARGV "" "SYSTEM;PORT;FLASH;FLASH_SIZE;RAM;RAM_SIZE" "OPTIONS")

  find_program(qemu-system-${ARGV_SYSTEM} NAMES qemu-system-${ARGV_SYSTEM} REQUIRED)

  use_semihosting(
    FLASH ${ARGV_FLASH}
    FLASH_SIZE ${ARGV_FLASH_SIZE}
    RAM ${ARGV_RAM}
    RAM_SIZE ${ARGV_RAM_SIZE}
  )

  set(CMAKE_EXE_LINKER_FLAGS_INIT "${CMAKE_EXE_LINKER_FLAGS_INIT}" PARENT_SCOPE)

  set(CMAKE_CROSSCOMPILING_EMULATOR
    "${CMAKE_COMMAND}"
    -P "${CMAKE_CURRENT_FUNCTION_LIST_DIR}/qemu-run.cmake"
    "${qemu-system-${ARGV_SYSTEM}}"
    ${ARGV_OPTIONS}
    -nographic
    -monitor none
    -serial none
    --
    PARENT_SCOPE
  )

  set(FREERTOS_PORT ${ARGV_PORT} PARENT_SCOPE)

  set(CMAKE_PROJECT_INCLUDE "${CMAKE_CURRENT_FUNCTION_LIST_DIR}/kernel/kernel.cmake" PARENT_SCOPE)
endfunction()
