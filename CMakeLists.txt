# Builds and tests everything in one folder, for use without notch.
cmake_minimum_required(VERSION 3.23)
project(axon_workspace C CXX)

include(cmake/axon.cmake)

add_subdirectory(kernel projects/axon)
foreach(plugin cursor insert linenumbers mode motions statusline)
    add_subdirectory(plugins/${plugin} projects/${plugin})
endforeach()
if(AXON_BUILD_TESTS)
    add_subdirectory(tests/e2e projects/e2e)
endif()
