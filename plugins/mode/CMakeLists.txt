cmake_minimum_required(VERSION 3.23)
project(mode C)

include(../../cmake/axon.cmake)

axon_add_plugin(mode plugin.c mode_logic.c)
install(FILES mode.h DESTINATION ${CMAKE_INSTALL_INCLUDEDIR}/mode)

# The logic is compiled straight into the test; the .so is not loaded.
if(AXON_BUILD_TESTS)
    axon_add_test(test_mode_logic tests/test_mode_logic.c mode_logic.c)
endif()
