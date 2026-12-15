cmake_minimum_required(VERSION 3.25)

find_package(cmake-toolchains REQUIRED PATHS ../../..)

project(host_toolchain C)

if(NOT EXISTS "${CMAKE_HOST_TOOLCHAIN_FILE}")
  message(FATAL_ERROR "No toolchain file for the host: '${CMAKE_HOST_TOOLCHAIN_FILE}'")
endif()
