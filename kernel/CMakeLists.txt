cmake_minimum_required(VERSION 3.23)
project(axon C CXX)

include(../cmake/axon.cmake)

axon_read_version(AXON_VERSION)
find_package(Threads REQUIRED)

add_library(axon_core STATIC
    src/buffer.c
    src/config.c
    src/core_version.c
    src/diag.c
    src/grid.c
    src/host.c
    src/kernel.c
    src/keys.c
    src/layout.c
    src/loader.c
    src/loop.c
    src/registry.c
    src/tty.c
    src/view.c)
target_include_directories(axon_core PUBLIC src)
target_compile_definitions(axon_core PUBLIC AXON_VERSION="${AXON_VERSION}")
target_link_libraries(axon_core PUBLIC axon_headers ${CMAKE_DL_LIBS} Threads::Threads PRIVATE axon_warnings)

add_executable(axon src/main.c)
set_target_properties(axon PROPERTIES RUNTIME_OUTPUT_DIRECTORY ${CMAKE_BINARY_DIR})
target_link_libraries(axon PRIVATE axon_core axon_warnings)

# The example plugins that the docs show. They are built outside plugins/, so that neither the
# tests nor `notch run dev` load them.
foreach(example hello region)
    axon_add_module(${example} ${CMAKE_BINARY_DIR}/examples ${AXON_ROOT}/examples/${example}/${example}.c)
endforeach()

if(AXON_BUILD_TESTS)
    add_subdirectory(tests)
endif()

# What a release ships: the editor, and the headers to write plugins with.
install(TARGETS axon RUNTIME DESTINATION ${CMAKE_INSTALL_BINDIR})
install(DIRECTORY include/axon DESTINATION ${CMAKE_INSTALL_INCLUDEDIR})
