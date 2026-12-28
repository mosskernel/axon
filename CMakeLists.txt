cmake_minimum_required(VERSION 3.23)

# notch.toml is the only place the version is written.
set_property(DIRECTORY APPEND PROPERTY CMAKE_CONFIGURE_DEPENDS notch.toml)
file(STRINGS notch.toml AXON_VERSION_LINE REGEX "^version = \"" LIMIT_COUNT 1)
string(REGEX REPLACE "^version = \"(.*)\"$" "\\1" AXON_VERSION "${AXON_VERSION_LINE}")
if(NOT AXON_VERSION)
    message(FATAL_ERROR "notch.toml has no version")
endif()

project(axon C CXX)

include(GNUInstallDirs)

option(AXON_BUILD_TESTS "Build the tests" ON)
option(AXON_WARNINGS_AS_ERRORS "Treat compiler warnings as errors" OFF)

set(CMAKE_C_STANDARD 23) # Enable the C23 standard
set(CMAKE_C_STANDARD_REQUIRED ON)
set(CMAKE_CXX_STANDARD 20)

# The same warnings for every target and compiler.
add_library(axon_warnings INTERFACE)
target_compile_options(axon_warnings INTERFACE
    -Wall -Wextra -Wpedantic -Wshadow -Wconversion -Wsign-conversion
    $<$<BOOL:${AXON_WARNINGS_AS_ERRORS}>:-Werror>)

add_library(axon_core STATIC src/core_version.c src/diag.c src/config.c src/buffer.c src/keys.c src/grid.c src/layout.c src/registry.c src/loader.c src/tty.c src/loop.c
    src/view.c src/host.c src/kernel.c)
target_include_directories(axon_core PUBLIC ${CMAKE_CURRENT_SOURCE_DIR}/src)
target_include_directories(axon_core PUBLIC ${CMAKE_CURRENT_SOURCE_DIR}/include)
target_compile_definitions(axon_core PUBLIC AXON_VERSION="${AXON_VERSION}")
find_package(Threads REQUIRED)
target_link_libraries(axon_core PUBLIC ${CMAKE_DL_LIBS} Threads::Threads)
target_link_libraries(axon_core PRIVATE axon_warnings)

add_executable(axon src/main.c)
target_link_libraries(axon PRIVATE axon_core)
target_link_libraries(axon PRIVATE axon_warnings)

# Plugins are built here (Task 11); the e2e tests symlink from it.
file(MAKE_DIRECTORY ${CMAKE_BINARY_DIR}/plugins)

if(AXON_BUILD_TESTS)
    enable_testing()
    add_subdirectory(tests)
endif()
add_subdirectory(plugins)

# Example plugin shown in the README; built outside plugins/ so tests never load it.
add_library(hello MODULE examples/hello/hello.c)
set_target_properties(hello PROPERTIES PREFIX "" LIBRARY_OUTPUT_DIRECTORY ${CMAKE_BINARY_DIR}/examples
                      C_VISIBILITY_PRESET hidden)
target_include_directories(hello PRIVATE ${CMAKE_SOURCE_DIR}/include)
target_link_libraries(hello PRIVATE axon_warnings)

# Example plugin claiming a top row, shown in the plugin guide; built like hello.
add_library(region MODULE examples/region/region.c)
set_target_properties(region PROPERTIES PREFIX "" LIBRARY_OUTPUT_DIRECTORY ${CMAKE_BINARY_DIR}/examples
                      C_VISIBILITY_PRESET hidden)
target_include_directories(region PRIVATE ${CMAKE_SOURCE_DIR}/include)
target_link_libraries(region PRIVATE axon_warnings)

# What a release ships: the editor, the bundled plugins, and the headers to write plugins with.
install(TARGETS axon RUNTIME DESTINATION ${CMAKE_INSTALL_BINDIR})
install(DIRECTORY include/axon DESTINATION ${CMAKE_INSTALL_INCLUDEDIR})
install(FILES plugins/cursor/cursor.h DESTINATION ${CMAKE_INSTALL_INCLUDEDIR}/cursor)
install(FILES plugins/mode/mode.h DESTINATION ${CMAKE_INSTALL_INCLUDEDIR}/mode)
