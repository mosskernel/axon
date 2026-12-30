foreach(name buffer config diag grid headers host keys layout loader loop registry view)
    axon_add_test(test_${name} test_${name}.c)
    target_link_libraries(test_${name} PRIVATE axon_core)
endforeach()

axon_add_test(test_headers_cxx test_headers_cxx.cpp)

# host->log is printf-checked: a correct call builds, a mismatched one must not.
add_library(log_format_ok OBJECT compile/log_format.c)
target_link_libraries(log_format_ok PRIVATE axon_headers axon_warnings)
add_library(log_format_bad OBJECT EXCLUDE_FROM_ALL compile/log_format.c)
target_link_libraries(log_format_bad PRIVATE axon_headers)
target_compile_definitions(log_format_bad PRIVATE AXON_BAD_FORMAT)
target_compile_options(log_format_bad PRIVATE -Wall -Wextra -Werror=format)
add_test(NAME test_log_format_checked
         COMMAND ${CMAKE_COMMAND} --build ${CMAKE_BINARY_DIR} --target log_format_bad)
set_tests_properties(test_log_format_checked PROPERTIES WILL_FAIL TRUE)

# The loader finds every plugin in a folder, so the fixtures are grouped in folders by test.
set(fixtures ${CMAKE_CURRENT_BINARY_DIR}/fixtures)

foreach(fixture fx_ok fx_abi_bad fx_not_plugin fx_size_bad)
    axon_add_module(${fixture} ${fixtures}/basic fixtures/${fixture}.c)
    add_dependencies(test_loader ${fixture})
endforeach()
axon_add_module(fx_cxx ${fixtures}/cxx fixtures/fx_cxx.cpp)
add_dependencies(test_loader fx_cxx)
target_compile_definitions(test_loader PRIVATE
    AXON_FIXTURE_DIR="${fixtures}/basic"
    AXON_CXX_FIXTURE_DIR="${fixtures}/cxx")

# Runs axon in a pseudo-terminal, without the bundled plugins.
axon_add_pty_run()
axon_add_test(test_e2e_core test_e2e_core.c)
target_link_libraries(test_e2e_core PRIVATE axon_core pty_run)
target_compile_definitions(test_e2e_core PRIVATE AXON_BIN="$<TARGET_FILE:axon>")
add_dependencies(test_e2e_core axon)

# Each of these misbehaves in its own way, so each has a folder to itself.
foreach(name crash fpe stack_overflow startup view_wrap)
    axon_add_module(fx_${name} ${fixtures}/${name} fixtures/fx_${name}.c)
    string(TOUPPER ${name} macro)
    target_compile_definitions(test_e2e_core PRIVATE AXON_${macro}_DIR="${fixtures}/${name}")
    add_dependencies(test_e2e_core fx_${name})
endforeach()
