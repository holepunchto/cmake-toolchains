include_guard()

include("${CMAKE_CURRENT_LIST_DIR}/semihosting.cmake")

set(FREERTOS_OPENOCD_HOST "" CACHE STRING "The SSH destination that the debug probe is attached to, if not this machine")
set(FREERTOS_OPENOCD_SERIAL "" CACHE STRING "The serial number of the debug probe, if more than one is attached")

# Runs executables on a board on top of the FreeRTOS kernel, so that tests can
# run on real hardware. OpenOCD writes each executable to flash through a debug
# probe and stands in for the console, the command line and the exit status
# with semihosting, as QEMU does.
function(use_openocd)
  cmake_parse_arguments(PARSE_ARGV 0 ARGV "" "PORT;FLASH;FLASH_SIZE;RAM;RAM_SIZE;CPU_CLOCK_HZ" "OPTIONS;SOURCES")

  if(FREERTOS_OPENOCD_HOST)
    set(openocd openocd)
  else()
    find_program(openocd NAMES openocd REQUIRED)
  endif()

  use_semihosting(
    FLASH ${ARGV_FLASH}
    FLASH_SIZE ${ARGV_FLASH_SIZE}
    RAM ${ARGV_RAM}
    RAM_SIZE ${ARGV_RAM_SIZE}
  )

  set(CMAKE_EXE_LINKER_FLAGS_INIT "${CMAKE_EXE_LINKER_FLAGS_INIT}" PARENT_SCOPE)

  set(CMAKE_CROSSCOMPILING_EMULATOR
    "${CMAKE_COMMAND}"
    "-DHOST=${FREERTOS_OPENOCD_HOST}"
    "-DSERIAL=${FREERTOS_OPENOCD_SERIAL}"
    -P "${CMAKE_CURRENT_FUNCTION_LIST_DIR}/openocd-run.cmake"
    "${openocd}"
    ${ARGV_OPTIONS}
    --
    PARENT_SCOPE
  )

  set(FREERTOS_PORT ${ARGV_PORT} PARENT_SCOPE)
  set(FREERTOS_CPU_CLOCK_HZ ${ARGV_CPU_CLOCK_HZ} PARENT_SCOPE)
  set(FREERTOS_BOARD_SOURCES ${ARGV_SOURCES} PARENT_SCOPE)

  set(CMAKE_PROJECT_INCLUDE "${CMAKE_CURRENT_FUNCTION_LIST_DIR}/kernel/kernel.cmake" PARENT_SCOPE)
endfunction()
