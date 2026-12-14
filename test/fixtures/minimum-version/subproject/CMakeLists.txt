cmake_minimum_required(VERSION 3.25)

project(subproject C)

add_library(check STATIC ../check.c)

target_compile_definitions(check PRIVATE EXPECTED_MINIMUM_VERSION=${EXPECTED_MINIMUM_VERSION})
