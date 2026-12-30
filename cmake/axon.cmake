# What the CMakeLists.txt of the kernel, each plugin and the end-to-end tests share. Include
# it right after project(). It works for one of them alone and for the root build.

include(GNUInstallDirs)

option(AXON_BUILD_TESTS "Build the tests" ON)
option(AXON_WARNINGS_AS_ERRORS "Treat compiler warnings as errors" OFF)
set(AXON_PLUGIN_DIR "${CMAKE_BINARY_DIR}/plugins" CACHE PATH "Where plugins are built, and where the tests find them")

get_filename_component(AXON_ROOT "${CMAKE_CURRENT_LIST_DIR}/.." ABSOLUTE)

set(CMAKE_C_STANDARD 23)
set(CMAKE_C_STANDARD_REQUIRED ON)
set(CMAKE_CXX_STANDARD 20)

if(AXON_BUILD_TESTS)
    enable_testing()
endif()

# The same warnings for every target and compiler.
if(NOT TARGET axon_warnings)
    add_library(axon_warnings INTERFACE)
    target_compile_options(axon_warnings INTERFACE
        -Wall -Wextra -Wpedantic -Wshadow -Wconversion -Wsign-conversion
        $<$<BOOL:${AXON_WARNINGS_AS_ERRORS}>:-Werror>)
endif()

# The public headers, as <axon/...>, and the service headers, as <cursor/cursor.h>.
if(NOT TARGET axon_headers)
    add_library(axon_headers INTERFACE)
    target_include_directories(axon_headers INTERFACE ${AXON_ROOT}/kernel/include)
    add_library(axon_service_headers INTERFACE)
    target_include_directories(axon_service_headers INTERFACE ${AXON_ROOT}/plugins)
    target_link_libraries(axon_service_headers INTERFACE axon_headers)
endif()

# axon_read_version(variable): sets variable to the Version in the notch.toml of the calling
# folder, the only place it is written. A new Version makes the next build configure again.
function(axon_read_version variable)
    set(file ${CMAKE_CURRENT_SOURCE_DIR}/notch.toml)
    set_property(DIRECTORY APPEND PROPERTY CMAKE_CONFIGURE_DEPENDS ${file})
    file(STRINGS ${file} line REGEX "^version = \"" LIMIT_COUNT 1)
    string(REGEX REPLACE "^version = \"(.*)\"$" "\\1" version "${line}")
    if(NOT version)
        message(FATAL_ERROR "${file} has no version")
    endif()
    set(${variable} ${version} PARENT_SCOPE)
endfunction()

# axon_add_module(name directory sources...): builds <directory>/<name>.so, which exports only
# its descriptor.
function(axon_add_module name directory)
    add_library(${name} MODULE ${ARGN})
    set_target_properties(${name} PROPERTIES
        PREFIX ""
        LIBRARY_OUTPUT_DIRECTORY ${directory}
        C_VISIBILITY_PRESET hidden
        CXX_VISIBILITY_PRESET hidden)
    target_link_libraries(${name} PRIVATE axon_service_headers axon_warnings)
endfunction()

# axon_add_plugin(name sources...): builds and installs the plugin of the calling folder, with
# its Version as the string AXON_PLUGIN_VERSION.
function(axon_add_plugin name)
    axon_read_version(version)
    axon_add_module(${name} ${AXON_PLUGIN_DIR} ${ARGN})
    target_compile_definitions(${name} PRIVATE AXON_PLUGIN_VERSION="${version}")
    install(TARGETS ${name} LIBRARY DESTINATION ${CMAKE_INSTALL_LIBDIR}/axon/plugins)
endfunction()

# axon_add_test(name sources...): adds a test that can use test.h and every header.
function(axon_add_test name)
    add_executable(${name} ${ARGN})
    target_include_directories(${name} PRIVATE ${AXON_ROOT}/tests)
    target_link_libraries(${name} PRIVATE axon_service_headers axon_warnings)
    add_test(NAME ${name} COMMAND ${name})
endfunction()

# axon_add_pty_run(): adds the library pty_run, once, for tests that run axon in a terminal.
function(axon_add_pty_run)
    if(TARGET pty_run)
        return()
    endif()
    add_library(pty_run STATIC ${AXON_ROOT}/tests/pty_run.c)
    target_compile_definitions(pty_run PRIVATE AXON_PLUGIN_BUILD_DIR="${AXON_PLUGIN_DIR}")
    target_include_directories(pty_run PUBLIC ${AXON_ROOT}/tests)
    target_link_libraries(pty_run PUBLIC util PRIVATE axon_warnings)
endfunction()
