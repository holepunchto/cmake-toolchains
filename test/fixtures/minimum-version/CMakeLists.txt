cmake_minimum_required(VERSION 3.25)

project(minimum_version C)

include(ExternalProject)

add_library(check STATIC check.c)

target_compile_definitions(check PRIVATE EXPECTED_MINIMUM_VERSION=${EXPECTED_MINIMUM_VERSION})

ExternalProject_Add(
  subproject
  SOURCE_DIR "${CMAKE_CURRENT_LIST_DIR}/subproject"
  CMAKE_ARGS
    "-DCMAKE_MAKE_PROGRAM=${CMAKE_MAKE_PROGRAM}"
    "-DEXPECTED_MINIMUM_VERSION=${EXPECTED_MINIMUM_VERSION}"
  INSTALL_COMMAND ""
)
