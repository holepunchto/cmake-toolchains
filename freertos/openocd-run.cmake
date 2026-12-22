# Writes an executable to the flash of a board and runs it, exiting with its
# status, when invoked as:
#
#   cmake [-DHOST=<destination>] [-DSERIAL=<serial>] [-DPROGRAM=<command>] \
#     [-DBINARY=<address> -DOBJCOPY=<objcopy>] -P openocd-run.cmake \
#     <openocd> [<option>...] -- <executable> [<arg>...]
#
# PROGRAM is the OpenOCD command that writes the executable, `program` unless
# given. With BINARY, the executable is first converted to a raw image, which is
# written at that address. With HOST, the file to write is copied there with scp
# and OpenOCD runs there through ssh. SERIAL picks the debug probe when more
# than one is attached. The executable and its arguments are handed to it as its
# command line through semihosting, which splits the command line on spaces.

set(openocd)
set(executable)
set(args)
set(separated FALSE)

math(EXPR last "${CMAKE_ARGC} - 1")

# The arguments of the script start after its path, which follows -P.
foreach(i RANGE 1 ${last})
  if(CMAKE_ARGV${i} STREQUAL "-P")
    math(EXPR first "${i} + 2")
    break()
  endif()
endforeach()

foreach(i RANGE ${first} ${last})
  set(arg "${CMAKE_ARGV${i}}")

  if(separated)
    if(NOT executable)
      set(executable "${arg}")
    else()
      list(APPEND args "${arg}")
    endif()
  elseif(arg STREQUAL "--")
    set(separated TRUE)
  else()
    list(APPEND openocd "${arg}")
  endif()
endforeach()

if(NOT executable)
  message(FATAL_ERROR "Usage: cmake -P openocd-run.cmake <openocd> [<option>...] -- <executable> [<arg>...]")
endif()

if(NOT PROGRAM)
  set(PROGRAM program)
endif()

set(image "${executable}")

if(BINARY)
  set(image "${executable}.bin")

  execute_process(
    COMMAND "${OBJCOPY}" -O binary --gap-fill 0xff "${executable}" "${image}"
    COMMAND_ERROR_IS_FATAL ANY
  )
endif()

if(HOST)
  execute_process(
    COMMAND ssh "${HOST}" mktemp -d
    OUTPUT_VARIABLE directory
    OUTPUT_STRIP_TRAILING_WHITESPACE
    COMMAND_ERROR_IS_FATAL ANY
  )

  cmake_path(GET image FILENAME name)

  execute_process(
    COMMAND scp -q "${image}" "${HOST}:${directory}/${name}"
    COMMAND_ERROR_IS_FATAL ANY
  )

  set(image "${directory}/${name}")
endif()

list(POP_FRONT openocd program)

set(command ${program} -d1 ${openocd})

if(SERIAL)
  list(APPEND command -c "adapter serial ${SERIAL}")
endif()

list(JOIN args " " cmdline)

list(APPEND command
  -c init
  -c "${PROGRAM} ${image} ${BINARY} verify"
  -c "arm semihosting enable"
  -c "arm semihosting_cmdline ${executable} ${cmdline}"
  -c "reset run"
)

if(HOST)
  # ssh hands the remote shell a single string, so each argument is quoted.
  set(remote)

  foreach(arg IN LISTS command)
    string(REPLACE "'" "'\\''" arg "${arg}")
    string(APPEND remote " '${arg}'")
  endforeach()

  # A test that CTest stopped leaves OpenOCD running on the host, holding the
  # debug probe, so the next test first stops it. The pattern is anchored to
  # the start of the command line so that it doesn't match this shell, whose
  # command line contains the same text.
  if(SERIAL)
    set(stale "^[^ ]*openocd .*adapter serial ${SERIAL}")
  else()
    set(stale "^[^ ]*openocd ")
  endif()

  # Newlines separate the commands, as CMake would split the list on `;`.
  string(JOIN "\n" remote
    "pkill -f '${stale}' && sleep 1"
    "${remote}"
    "status=$?"
    "rm -r '${directory}'"
    "exit $status"
  )

  set(command ssh "${HOST}" "${remote}")
endif()

execute_process(
  COMMAND ${command}
  RESULT_VARIABLE status
)

if(NOT status MATCHES "^[0-9]+$")
  message(FATAL_ERROR "OpenOCD did not exit: ${status}")
endif()

cmake_language(EXIT ${status})
