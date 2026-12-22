include_guard()

# Links executables with the startup code of picolibc that uses semihosting for
# the console, the command line and the exit status, laid out in the given
# flash and RAM.
macro(use_semihosting)
  cmake_parse_arguments(semihosting "" "FLASH;FLASH_SIZE;RAM;RAM_SIZE" "" ${ARGN})

  append_flags_once(CMAKE_EXE_LINKER_FLAGS_INIT "-nostartfiles \"${CMAKE_SYSROOT}/lib/crt0-semihost.o\" -lsemihost")

  append_flags_once(CMAKE_EXE_LINKER_FLAGS_INIT "-Wl,--defsym=__flash=${semihosting_FLASH},--defsym=__flash_size=${semihosting_FLASH_SIZE},--defsym=__ram=${semihosting_RAM},--defsym=__ram_size=${semihosting_RAM_SIZE}")
endmacro()
