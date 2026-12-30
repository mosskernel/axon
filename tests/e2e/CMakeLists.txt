cmake_minimum_required(VERSION 3.23)
project(axon_e2e C)

include(../../cmake/axon.cmake)

# In the root build, the tests use the axon and plugins of that build. Alone, those are built
# beforehand, and AXON_BIN and AXON_PLUGIN_DIR say where.
set(plugins cursor insert linenumbers mode motions statusline)
if(TARGET axon)
    set(axon_bin $<TARGET_FILE:axon>)
    set(built_targets axon ${plugins})
else()
    set(AXON_BIN "" CACHE FILEPATH "The axon executable to test")
    if(NOT AXON_BIN)
        message(FATAL_ERROR "Set AXON_BIN to the axon executable to test")
    endif()
    set(axon_bin ${AXON_BIN})
    set(built_targets)
endif()

axon_add_pty_run()
axon_add_test(test_pty_run test_pty_run.c)
target_link_libraries(test_pty_run PRIVATE pty_run)

axon_add_module(fx_mode ${CMAKE_CURRENT_BINARY_DIR}/test-plugins/mode fx_mode.c)

foreach(name test_e2e_edit test_e2e_full test_e2e_mode test_e2e_motions)
    axon_add_test(${name} ${name}.c)
    target_link_libraries(${name} PRIVATE pty_run)
    target_compile_definitions(${name} PRIVATE AXON_BIN="${axon_bin}")
endforeach()
target_compile_definitions(test_e2e_mode PRIVATE AXON_FX_MODE="$<TARGET_FILE:fx_mode>")
add_dependencies(test_e2e_mode fx_mode)

axon_add_test(test_plugin_versions test_plugin_versions.c)
target_link_libraries(test_plugin_versions PRIVATE ${CMAKE_DL_LIBS})
target_compile_definitions(test_plugin_versions PRIVATE
    AXON_PLUGIN_DIR="${AXON_PLUGIN_DIR}"
    AXON_PLUGIN_SOURCE_DIR="${AXON_ROOT}/plugins")

if(built_targets)
    foreach(name test_e2e_edit test_e2e_full test_e2e_mode test_e2e_motions test_plugin_versions)
        add_dependencies(${name} ${built_targets})
    endforeach()
endif()
