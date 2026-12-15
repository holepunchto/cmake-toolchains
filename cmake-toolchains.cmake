if(CMAKE_TOOLCHAIN_FILE)
  get_filename_component(
    CMAKE_TOOLCHAIN_FILE
    "${CMAKE_TOOLCHAIN_FILE}"
    ABSOLUTE
  )

  set(
    CMAKE_TOOLCHAIN_FILE
    "${CMAKE_TOOLCHAIN_FILE}"
    CACHE FILEPATH "Toolchain file for the target build"
    FORCE
  )
endif()

block()
  if(CMAKE_HOST_SYSTEM_NAME STREQUAL "Darwin")
    set(host_platform darwin)
  elseif(CMAKE_HOST_SYSTEM_NAME STREQUAL "Linux")
    set(host_platform linux)
  elseif(CMAKE_HOST_SYSTEM_NAME STREQUAL "Windows")
    set(host_platform win32)
  endif()

  # The processor of the host is only known after the first call to project().
  if(CMAKE_HOST_SYSTEM_PROCESSOR)
    set(host_processor "${CMAKE_HOST_SYSTEM_PROCESSOR}")
  else()
    cmake_host_system_information(RESULT host_processor QUERY OS_PLATFORM)
  endif()

  if(host_processor MATCHES "^(arm64|aarch64|ARM64)$")
    set(host_arch arm64)
  elseif(host_processor MATCHES "^(x86_64|amd64|AMD64)$")
    set(host_arch x64)
  elseif(host_processor MATCHES "^(i[3-6]86|x86)$")
    set(host_arch ia32)
  elseif(host_processor MATCHES "^(armv7l|arm)$")
    set(host_arch arm)
  elseif(host_processor MATCHES "^riscv64$")
    set(host_arch riscv64)
  endif()

  if(DEFINED host_platform AND DEFINED host_arch)
    set(
      CMAKE_HOST_TOOLCHAIN_FILE
      "${CMAKE_CURRENT_LIST_DIR}/${host_platform}-${host_arch}.cmake"
      CACHE FILEPATH "Toolchain file for host-targeted build tools"
    )
  endif()
endblock()
