# Plan: Separate Projects for the kernel and the plugins

- **Spec:** [0001](../specs/0001-notch-workspace.md)
- **Branch:** `build/notch-workspace`
- **Status:** In progress

Every commit on this branch has type `build`, `ci`, `docs` or `test`, never `feat` or `fix`: notch would
count those for axon. The core below was tried in a scratch clone, with quick versions of A, B and C: all 23
tests passed, and `notch version --all --dry-run` and the up-to-date checks gave what the spec asks.

## Tree

```
core ─┬─► A kernel build ────┐
      ├─► B plugin builds ───┤
      ├─► C e2e build ───────┤
      ├─► D scripts ─────────┼─► integration
      ├─► E workflows ───────┤
      ├─► F docs site ───────┤
      └─► G repository docs ─┘
```

No task needs another one.

## Core contract

- **Files:** the moves below, `.gitignore`, `CMakeLists.txt`, `cmake/axon.cmake`, `notch-workspace.toml`,
  the nine `notch.toml` files, and a stub `CMakeLists.txt` for A, B and C to replace.
- **Verify:** `cmake -S . -B build` configures; `notch workspace` lists the nine Projects;
  `notch version --all --dry-run` takes each plugin to 0.1.0, finds nothing for axon and gives no warnings.
  Nothing is compiled or tested until A, B and C are done.
- [x] Done

### Moves

All with `git mv`, without changing contents:

| From | To |
|------|----|
| `include/`, `src/`, `CHANGELOG.md` | `kernel/` |
| `tests/CMakeLists.txt`, `tests/compile/`, `tests/test_headers_cxx.cpp`, `tests/test_e2e_core.c` | `kernel/tests/` |
| `tests/test_{buffer,config,diag,grid,headers,host,keys,layout,loader,loop,registry,view}.c` | `kernel/tests/` |
| `tests/fixtures/`, without `fx_mode.c` | `kernel/tests/fixtures/` |
| `tests/test_cursor_logic.c` | `plugins/cursor/tests/` |
| `tests/test_mode_logic.c` | `plugins/mode/tests/` |
| `tests/test_statusline_format.c` | `plugins/statusline/tests/` |
| `tests/test_e2e_{edit,full,mode,motions}.c`, `tests/test_pty_run.c`, `tests/fixtures/fx_mode.c` | `tests/e2e/` |

`tests/` keeps `test.h`, `pty_run.c` and `pty_run.h`. `plugins/CMakeLists.txt` is deleted. In `.gitignore`,
`/dist/` becomes `dist/`.

### Build files

A stub in `kernel`, each plugin and `tests/e2e` holds `cmake_minimum_required(VERSION 3.23)`, `project(<name> C)`
(`C CXX` for the kernel) and the `include` of `cmake/axon.cmake`. The CMake project names are `axon`, the
name of each plugin, and `axon_e2e`.

`CMakeLists.txt`:

```cmake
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
```

`cmake/axon.cmake`:

```cmake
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
```

Names that A, B and C share: the targets `axon`, `axon_core` and one per plugin with the plugin's name; the
macros `AXON_VERSION` (kernel only) and `AXON_PLUGIN_VERSION`; and the cache variables `AXON_PLUGIN_DIR` and
`AXON_BIN` (`tests/e2e` only). `axon` is built in `${CMAKE_BINARY_DIR}`, and the examples in its `examples/`.

### Project files

`notch-workspace.toml`:

```toml
[workspace]
members = [".", "kernel", "plugins/*", "tests/e2e"]
```

`notch.toml`:

```toml
[project]
name = "workspace"
version = "private"
description = "The kernel, its bundled plugins, the docs and the shared tooling of axon"

[targets.dev]
description = "Build axon and run it with the bundled plugins; pass a file after --"
command = "./kernel/build/debug/axon --plugin-dir build/debug/plugins"
depends_on = [
    "axon/build",
    "cursor/build",
    "insert/build",
    "linenumbers/build",
    "mode/build",
    "motions/build",
    "statusline/build",
]

[targets.lint]
description = "Check formatting with clang-format"
command = "git ls-files -z '*.c' '*.h' '*.cpp' | xargs -0 clang-format --dry-run --Werror"

[targets.format]
description = "Format every C and C++ file"
command = "git ls-files -z '*.c' '*.h' '*.cpp' | xargs -0 clang-format -i"

[targets.clean]
description = "Remove build/, which holds the plugins that the other projects build"
command = "rm -rf build"
```

`kernel/notch.toml`:

```toml
[project]
name = "axon"
version = "0.2.0"
description = "A terminal-editor kernel where everything is a plugin"
tag = "v{version}"
inputs = ["**", "!build", "!dist", "../cmake", "../examples", "../tests/*"]

[targets.build]
description = "Debug build of the kernel, its tests and the examples, warnings as errors"
command = [
    "cmake -S . -B build/debug -G Ninja -DCMAKE_BUILD_TYPE=Debug -DAXON_WARNINGS_AS_ERRORS=ON",
    "cmake --build build/debug",
]
inputs = ["@axon"]
outputs = ["build/debug"]

[targets.test]
description = "Run the kernel tests"
command = "ctest --test-dir build/debug --output-on-failure --parallel 4"
depends_on = ["build"]
inputs = ["@axon"]

[targets.package]
description = "Release build of axon, archived in dist/ with a checksum"
command = "bash ../scripts/package.sh"

[targets.clean]
description = "Remove build/ and dist/"
command = "rm -rf build dist"
```

`tests/e2e/notch.toml`:

```toml
[project]
name = "e2e"
version = "private"
description = "End-to-end tests of axon with its bundled plugins"
inputs = ["**", "!build", "!dist", "../../cmake", "../../kernel/include", "../../plugins/mode/mode.h", "../../plugins/*/notch.toml", "../*"]

[targets.build]
description = "Debug build of the end-to-end tests, warnings as errors, after axon and the plugins"
command = [
    'cmake -S . -B build/debug -G Ninja -DCMAKE_BUILD_TYPE=Debug -DAXON_WARNINGS_AS_ERRORS=ON -DAXON_BIN="$PWD/../../kernel/build/debug/axon" -DAXON_PLUGIN_DIR="$PWD/../../build/debug/plugins"',
    "cmake --build build/debug",
]
depends_on = [
    "axon/build",
    "cursor/build",
    "insert/build",
    "linenumbers/build",
    "mode/build",
    "motions/build",
    "statusline/build",
]
inputs = ["@e2e"]
outputs = ["build/debug"]

[targets.test]
description = "Run the end-to-end tests"
command = "ctest --test-dir build/debug --output-on-failure --parallel 4"
depends_on = ["build"]
inputs = ["@e2e"]

[targets.clean]
description = "Remove build/ and dist/"
command = "rm -rf build dist"
```

`plugins/statusline/notch.toml`:

```toml
[project]
name = "statusline"
version = "0.0.0"
description = "A status line on the bottom edge"
tag = "statusline@{version}"
inputs = ["**", "!build", "!dist", "../../cmake", "../../kernel/include", "../cursor/cursor.h", "../mode/mode.h", "../../tests/test.h"]

[project.uses]
axon = "0"
cursor = "0"
mode = "0"

[targets.build]
description = "Debug build of the plugin and its tests, warnings as errors"
command = [
    'cmake -S . -B build/debug -G Ninja -DCMAKE_BUILD_TYPE=Debug -DAXON_WARNINGS_AS_ERRORS=ON -DAXON_PLUGIN_DIR="$PWD/../../build/debug/plugins"',
    "cmake --build build/debug",
]
inputs = ["@statusline"]
outputs = ["build/debug", "../../build/debug/plugins/statusline.so"]

[targets.test]
description = "Run the plugin's unit tests"
command = "ctest --test-dir build/debug --output-on-failure --parallel 4"
depends_on = ["build"]
inputs = ["@statusline"]

[targets.package]
description = "Release build of the plugin, archived in dist/ with a checksum"
command = "bash ../../scripts/package.sh"

[targets.clean]
description = "Remove build/ and dist/"
command = "rm -rf build dist"
```

The other plugins have the same file with their own name, and these differences:

| Plugin | `uses`, next to `axon` | Service headers in `inputs` | `test` Target and `../../tests/test.h` |
|--------|------------------------|-----------------------------|----------------------------------------|
| `cursor` | | | yes |
| `insert` | `cursor`, `mode` | `cursor.h`, `mode.h` | no |
| `linenumbers` | `cursor` | `cursor.h` | no |
| `mode` | | | yes |
| `motions` | `cursor`, `mode` | `cursor.h`, `mode.h` | no |

Descriptions: `cursor` "The cursor and the cursor service", `insert` "Typing in insert mode", `linenumbers`
"Line numbers next to the text", `mode` "Editing modes and the mode service", `motions` "Movement and
quitting in normal mode". Without tests, the description of `build` is "Debug build of the plugin, warnings as errors".

## Tasks

### A. The kernel builds and tests on its own

- **Needs:** core
- **Owns:** `kernel/CMakeLists.txt`, `kernel/tests/CMakeLists.txt`
- **Brief:** Port the old root `CMakeLists.txt` and `tests/CMakeLists.txt` (see `git show develop:<path>`) to
  the helpers of `cmake/axon.cmake`. Build `axon_core`, `axon`, both examples and 15 tests:
  the 12 moved unit tests, `test_headers_cxx`, `test_log_format_checked` and `test_e2e_core`. Set `AXON_VERSION` from `axon_read_version`, and pass it on with `axon_core`, because
  `test_e2e_core` uses it. Put fixtures under `${CMAKE_CURRENT_BINARY_DIR}`, keep every `AXON_*_DIR` macro that
  the tests use, and build no tests with `AXON_BUILD_TESTS=OFF`. Install `bin/axon` and `include/axon/`,
  nothing else. `CMAKE_SOURCE_DIR` differs between the two ways to build, so don't use it.
- **Verify:** in `kernel/`, `notch run test` passes 15 tests. `axon --version` prints `axon 0.2.0`, and another Version
  after `notch.toml` changes and `notch run build`. Plain `cmake -S kernel -B <folder>` builds too.
- [x] Done

### B. Each plugin builds and tests on its own

- **Needs:** core
- **Owns:** `CMakeLists.txt` and `plugin.c` in each folder in `plugins/`
- **Brief:** Each `CMakeLists.txt` calls `axon_add_plugin` with the sources from the old `plugins/CMakeLists.txt`.
  `cursor` and `mode` also install their service header in `include/<name>/`. `cursor`, `mode` and `statusline`
  add their unit test, compiled with the logic file it tests, unless `AXON_BUILD_TESTS` is off. In each
  `plugin.c`, only `.version` changes, to `AXON_PLUGIN_VERSION`.
- **Verify:** in each folder, `notch run build` makes `build/debug/plugins/<name>.so` in the root, and no
  `kernel/build/` appears. `notch run test` passes in the three with tests. `strings` finds the Version in each `.so`.
- [x] Done

### C. The end-to-end tests build on their own

- **Needs:** core
- **Owns:** `tests/e2e/CMakeLists.txt`, `tests/e2e/test_plugin_versions.c`
- **Brief:** Build the four `test_e2e_*` tests, `test_pty_run` and `fx_mode`, with `AXON_BIN` and `AXON_FX_MODE` as
  before. In the root build, `AXON_BIN` is `$<TARGET_FILE:axon>` and the tests depend on `axon` and all plugins.
  Alone, it is a cache variable that `notch.toml` sets, and no target of another Project exists. Write
  `test_plugin_versions`: for each of the six plugins, `dlopen` `<AXON_PLUGIN_DIR>/<name>.so`, find `axon_plugin`, and
  compare its `version` with the one read at run time from `plugins/<name>/notch.toml`. A missing file or
  symbol fails the test.
- **Verify:** `cmake -S tests/e2e -B <folder> -DAXON_BIN=/none` builds without the kernel or plugins, and `test_pty_run` passes.
  `test_plugin_versions` fails there, and passes with `AXON_PLUGIN_DIR` set to a scratch folder of six modules that
  have the right Versions. The other tests first run in integration.
- [x] Done

### D. Packaging and setup scripts

- **Needs:** core
- **Owns:** `scripts/package.sh`, `scripts/install-notch.sh`, `Makefile`, `.notch-version` (deleted)
- **Brief:** `package.sh` archives the Project in the current folder: name and Version from its `notch.toml`, a
  release build without tests in `build/release`, installed with `CMAKE_INSTALL_LIBDIR=lib` into
  `build/stage/<archive name>`. It adds `LICENSE`, and `README.md` only for axon, from the root. It replaces `dist/`
  with the archive and its `.sha256`, and keeps `RELEASE_TARGET`. Seven of them may run at the same time.
  `install-notch.sh` does nothing when notch is 0.4.0 or later, and otherwise installs the latest release, found
  as in [notch-action's script](https://github.com/mosskernel/notch-action/blob/master/scripts/install-notch.sh). Which
  notch it looks at is in the spec's Decisions. `NOTCH_VERSION` goes away, `NOTCH_INSTALL_DIR` stays. Compare
  Versions by number, so that 0.10.0 is later than 0.4.0. Follow the Bash part of `CODING_STANDARDS.md`.
- **Verify:** `package.sh` on a scratch copy of the repository with a small CMake project in `kernel/` and one in
  a plugin folder: the archives hold what the spec lists, and `sha256sum -c` passes. `install-notch.sh` with
  a scratch `NOTCH_INSTALL_DIR` and `PATH`: without notch and with the real 0.3.0 it installs, and with 0.4.0 and a
  fake 0.10.0 it changes nothing.
- [x] Done

### E. Workflows

- **Needs:** core
- **Owns:** `.github/workflows/ci.yml`, `release-pr.yml`, `release.yml`, `docs.yml`
- **Brief:** As in **CI** of the spec, with `mosskernel/notch-action/install@v1` wherever notch is needed. `ci.yml` gets
  a job with exactly the CMake commands of `README.md`. In `release-pr.yml`, the checkout and the step that reads the
  notch Version go away. In `release.yml`, `artifacts` has a matrix of `project`, from the `projects` output of `release`,
  and platform. It checks out the Project's tag, runs `notch run package` in its folder, and uploads its `dist/*` to that
  tag. The condition of `publish` stays. In `docs.yml`, `kernel/**` replaces `include/**` and `src/**`. Pass
  expressions through `env:`, never inside `run:`.
- **Verify:** `actionlint`
- [x] Done

### F. Docs site

- **Needs:** core
- **Owns:** `docs/content/`, `docs/tools/`
- **Brief:** Let `check_site.py` read `kernel/include` and `kernel/src`, and change those paths in every page. In
  `getting-started.md`, explain how to install axon and the plugins from their archives: which to download from
  GitHub releases, checking the checksum, and where the files go. Say that axon's archive holds no plugins,
  and list all six plugins where pages name only three. In `plugins/versioning.md`, explain what a plugin's Version means next
  to the ABI version and service versions, and that the kernel checks only those last two. In `first-plugin.md`, headers come
  from `kernel/include/` or axon's archive, and the CMake example works outside the repository, since
  the repository now uses a helper. The plain CMake commands and `build/` paths stay as they are.
- **Verify:** in `docs/`, the commands of the `build` job in `docs.yml`, all of them. The new CMake example builds `hello.so`.
- [x] Done

### G. Repository docs

- **Needs:** core
- **Owns:** `README.md`, `AGENTS.md`, `CODING_STANDARDS.md`
- **Brief:** `AGENTS.md`: the new layout, the Projects, the table of Targets and where each exists, `--all`,
  `<project>/<target>` and `--force`, the minimum notch 0.4.0, and the branch flow with a Version, Changelog and tag per
  Project. A `feat` counts for the Project whose folder it changes, and one in `docs/`, `examples/` or `tests/` for none.
  `README.md`: the same in short, all six bundled plugins, and that releases have an archive per plugin. Keep the
  C block and the texts that `readme_links` in `docs/tools/check_site.py` looks for. `CODING_STANDARDS.md`: only
  the path of the public headers in the exceptions.
- **Verify:** `grep -rnE '\.notch-version|pinned notch' README.md AGENTS.md CODING_STANDARDS.md` finds nothing. Every path they
  name exists. `readme_example` and `readme_links` from
  `docs/tools/check_site.py`, called on their own because F changes the rest of that file, return no failures.
- [x] Done

## Integration

- **Wires:** nothing new: the root `CMakeLists.txt` and the Project files already name every part. Fix what
  doesn't fit, and record it in Deviations.
- **Verify:** in a fresh clone in a scratch folder, unless noted.

| Criteria | Check |
|----------|-------|
| Workspace and Versions | `git merge-base --is-ancestor v0.2.0 HEAD`, `notch workspace`, `notch version --all --dry-run` |
| Released clone | `notch version --all --release` there and a tag for axon, then one commit per criterion, each followed by `notch version --all --dry-run` |
| Versions in code | `test_plugin_versions`; change a Version, build, and look at `axon --version` and that test |
| Up to date | `notch run --all -j auto test` twice, then after each change that the spec names; compare the Targets that ran |
| All tests | `ctest -N` in every `build/debug`: the 23 names of `develop` and `test_plugin_versions`, each once |
| Plugins alone | a fresh clone, `notch run build` in each plugin folder, and no `kernel/build/` |
| Stability | ten times `notch run --all --force -j auto test` |
| `dev` | `notch run dev -- README.md` in a pseudo-terminal, then `q`: no banner, and `axon.log` skips no plugin |
| Failures | an unused variable in each Project fails its `build`; a badly formatted tracked file in `kernel/`, a plugin and `tests/` fails `lint` |
| `clean` | `notch run --all clean`, then no `build/` or `dist/` is left |
| Plain CMake | the commands in `README.md`, and `cmake -S <folder> -B <build folder>` for `kernel` and each plugin |
| Archives | `notch run --all -j auto package`; list the seven, check the checksums, start axon without plugins and with all six |
| Release workflow | the `artifacts` job with `act` (`agents-md:act` skill), with a fake `gh` and a fixed `projects`: once only `cursor`, once axon and `cursor` |
| CI | the workflow on the pull request, on both platforms. Locally, a failing test in each Project makes the command of `ci.yml` fail |
| Setup | `make dev-setup` without notch, with 0.3.0 and with 0.4.0; notch 0.3.0 exits 3 in the root |
| Documentation | the commands of `docs.yml`; `git grep -nE '\.notch-version'` finds only the spec and this plan |

- [x] Done

## Deviations

- **F:** `check_site.py` also checks that the repository paths a page names exist, and that every bundled
  plugin is documented. `bundled-plugins.md` got a `linenumbers` section, and wrong statements about priorities
  and config were corrected.
- **F:** `getting-started.md` notes that axon's v0.2.0 archive still holds the plugins, because this work
  releases no new axon. The note can go after the next axon release.
- **Spec:** notch 0.4.0 refuses arguments after `--` together with `--all`, so they work for one Project at a
  time. The sentence about them in the spec's Decisions now says so.
- **Integration:** the `artifacts` job ran only with `act`, on x86-64 images and with a fake `gh`. A real upload,
  and packaging on arm64, are first seen at the next release.
