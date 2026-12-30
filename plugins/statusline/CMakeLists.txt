cmake_minimum_required(VERSION 3.23)
project(statusline C)

include(../../cmake/axon.cmake)

axon_add_plugin(statusline plugin.c format.c)

# The formatting is compiled straight into the test; the .so is not loaded.
if(AXON_BUILD_TESTS)
    axon_add_test(test_statusline_format tests/test_statusline_format.c format.c)
endif()
