cmake_minimum_required(VERSION 3.25)
project(hft_lab LANGUAGES CXX)

set(CMAKE_CXX_STANDARD 23)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(CMAKE_CXX_EXTENSIONS OFF)
set(CMAKE_EXPORT_COMPILE_COMMANDS ON)

option(HFT_WERROR "Treat warnings as errors" OFF)

# Warnings live on a target, not in CMAKE_CXX_FLAGS, so they apply only to
# our own code and never to third-party code (GoogleTest, Google Benchmark).
add_library(hft_warnings INTERFACE)
target_compile_options(hft_warnings INTERFACE
    -Wall
    -Wextra
    -Wpedantic
    -Wshadow
    -Wconversion
    -Wsign-conversion
    -Wnon-virtual-dtor
    -Wold-style-cast
)
if(HFT_WERROR)
    target_compile_options(hft_warnings INTERFACE -Werror)
endif()

add_executable(hft_main src/main.cpp)
target_link_libraries(hft_main PRIVATE hft_warnings)

option(HFT_BUILD_TESTS "Build unit tests" ON)
option(HFT_BUILD_BENCH "Build benchmarks" ON)

if(HFT_BUILD_TESTS OR HFT_BUILD_BENCH)
    include(cmake/dependencies.cmake)
endif()

if(HFT_BUILD_TESTS)
    enable_testing()
    add_subdirectory(tests)
endif()

if(HFT_BUILD_BENCH)
    add_subdirectory(bench)
endif()
