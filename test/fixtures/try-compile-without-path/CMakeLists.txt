cmake_minimum_required(VERSION 3.25)

project(try_compile_without_path C)

try_compile(
  result
  PROJECT check
  SOURCE_DIR "${CMAKE_CURRENT_LIST_DIR}/check"
  BINARY_DIR "${CMAKE_CURRENT_BINARY_DIR}/check"
  CMAKE_FLAGS
    "-DCMAKE_TOOLCHAIN_FILE=${CMAKE_TOOLCHAIN_FILE}"
    -DCMAKE_FIND_USE_SYSTEM_ENVIRONMENT_PATH:BOOL=OFF
  OUTPUT_VARIABLE output
)

if(NOT result)
  message(FATAL_ERROR "${output}")
endif()
