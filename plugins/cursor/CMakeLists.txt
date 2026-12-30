cmake_minimum_required(VERSION 3.23)
project(cursor C)

include(../../cmake/axon.cmake)

axon_add_plugin(cursor plugin.c cursor_logic.c)
install(FILES cursor.h DESTINATION ${CMAKE_INSTALL_INCLUDEDIR}/cursor)

# The logic is compiled straight into the test; the .so is not loaded.
if(AXON_BUILD_TESTS)
    axon_add_test(test_cursor_logic tests/test_cursor_logic.c cursor_logic.c)
endif()
