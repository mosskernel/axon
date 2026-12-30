# 0001. Separate Projects for the kernel and the plugins

- **Status:** Implemented
- **Date:** 2026-12-30

Terms with a capital, such as Project, Target and Version, are those of
[notch's glossary](https://github.com/mosskernel/notch-cli/blob/master/GLOSSARY.md).

## Problem

axon is one notch Project, so its six bundled plugins share its Version and Changelog. A user
can't see which plugins a release changed, or update only one. A plugin developer can't build
or test one plugin without the rest, and every run repeats work that nothing changed.

Done means that the kernel and each plugin are Projects of one Workspace, with their own Versions
and releases. Targets run for one Project or for all, at the same time, and skip what is up to date.

## Behaviour

**Working on one plugin.** In `plugins/cursor`, `notch run test` builds only that plugin and
runs its unit tests. A second run says `up to date`.

**Checking everything.** `notch run --all -j auto test` builds and tests the kernel, every
plugin and the end-to-end tests. After a change in `plugins/statusline`, only `statusline` and
`e2e` run again.

**Trying it out.** `notch run dev -- FILE` in the root builds the kernel and all plugins, and opens
`FILE` with them.

**Releasing a plugin.** A `feat` in `cursor`, with its docs page and end-to-end tests, gives only
`cursor` a new Version. The GitHub release `cursor@0.2.0` holds the plugin's archives.

**Releasing the kernel.** A new minor or patch Version of axon changes no plugin. When axon goes to
1.0.0, notch warns for each plugin until its Project file declares the new major Version:

```
notch: warning: cursor uses axon 0, but axon is at 1.0.0; once cursor works with it, set axon = "1" in its [project.uses]
```

**Without notch**, the CMake commands in `README.md` still build and test everything in one folder.

## Out of scope

- Changes to what the kernel or a plugin does, to the ABI, or to a service version.
- Letting the kernel read or show plugin Versions.
- Installing or updating plugins from axon, or one download that holds axon and the plugins.
- Releasing the examples, or versioning the docs.
- Making the tests themselves faster. `test_e2e_edit` alone takes 2.7 of the 3.3 seconds.
- Tests for `linenumbers`, which has none today.

## Contract

### Projects

`notch-workspace.toml` in the root lists the Members `.`, `kernel`, `plugins/*` and `tests/e2e`.

| Project       | Folder                | Version at the split | Tag pattern             | Uses, each at major `0`  |
|---------------|-----------------------|----------------------|-------------------------|--------------------------|
| `workspace`   | `.`                   | `private`            |                         |                          |
| `axon`        | `kernel`              | `0.2.0`              | `v{version}`            |                          |
| `cursor`      | `plugins/cursor`      | `0.0.0`              | `cursor@{version}`      | `axon`                   |
| `insert`      | `plugins/insert`      | `0.0.0`              | `insert@{version}`      | `axon`, `cursor`, `mode` |
| `linenumbers` | `plugins/linenumbers` | `0.0.0`              | `linenumbers@{version}` | `axon`, `cursor`         |
| `mode`        | `plugins/mode`        | `0.0.0`              | `mode@{version}`        | `axon`                   |
| `motions`     | `plugins/motions`     | `0.0.0`              | `motions@{version}`     | `axon`, `cursor`, `mode` |
| `statusline`  | `plugins/statusline`  | `0.0.0`              | `statusline@{version}`  | `axon`, `cursor`, `mode` |
| `e2e`         | `tests/e2e`           | `private`            |                         |                          |

No Project has `bundles`.

### Files

| Path                            | Holds                                                                |
|---------------------------------|----------------------------------------------------------------------|
| `kernel/include/axon/`          | the public headers, from `include/axon/`                             |
| `kernel/src/`                   | the kernel, from `src/`                                              |
| `kernel/tests/`                 | the kernel's tests, with `test_e2e_core` and its fixtures            |
| `kernel/CHANGELOG.md`           | axon's Changelog, from the root                                      |
| `plugins/<name>/tests/`         | the plugin's unit tests                                              |
| `tests/`                        | the helpers that several Projects use: `test.h` and `pty_run`        |
| `tests/e2e/`                    | `test_e2e_motions`, `_full`, `_mode`, `_edit`, `test_pty_run` and `fx_mode.c` |
| `examples/`, `docs/`            | what they hold today                                                 |
| `CMakeLists.txt`                | the build of everything in one folder, for use without notch         |
| `build/debug/plugins/<name>.so` | every plugin that the Targets build, for `dev` and `e2e`             |
| `<project>/dist/`               | the archives of that Project                                         |

The kernel, each plugin and `tests/e2e` have a `CMakeLists.txt` that works alone and as part of the
root build. `#include` lines for public and service headers don't change.

### Targets

| Target           | `workspace` (the root)                | `axon`                        | each plugin                   | `e2e`                                 |
|------------------|---------------------------------------|-------------------------------|-------------------------------|---------------------------------------|
| `build`          |                                       | the kernel, its tests and the examples | the plugin and its unit tests | the tests; first axon and the plugins |
| `test`           |                                       | the kernel tests              | its unit tests, if it has any | its tests                             |
| `package`        |                                       | axon's archive                | the plugin's archive          |                                       |
| `clean`          | removes its `build/`                  | removes its `build/`, `dist/` | same                          | same                                  |
| `dev`            | builds axon and all plugins, runs axon |                              |                               |                                       |
| `lint`, `format` | every C and C++ file in the repository |                              |                               |                                       |

- `build` treats warnings as errors everywhere.
- `build` and `test` declare `inputs`, and `build` its `outputs`. Everything they read counts,
  including shared CMake files, headers of other Projects and `notch.toml`.
- A plugin's `build` depends on no other Project. Its `inputs` hold the public headers and the
  service headers it uses, but not the kernel's sources.
- No two Projects build in the same folder, so all Targets of `build` and `test` can run with `-j`.
- `insert`, `linenumbers` and `motions` have no unit tests today, and so no `test`.

### Versions in code

Each Project's `notch.toml` is the only place its Version is written. The build passes it on, so
`axon --version` prints axon's, and the `version` in a plugin's descriptor is the plugin's.

### Archives

Each has a `.sha256` file next to it. `<target>` is `linux-x86_64` or `linux-arm64`.

| Archive                             | Holds, in one folder with the archive's name                   |
|-------------------------------------|----------------------------------------------------------------|
| `axon-v<version>-<target>.tar.gz`   | `bin/axon`, `include/axon/`, `README.md` and `LICENSE`         |
| `<name>-v<version>-<target>.tar.gz` | `lib/axon/plugins/<name>.so` and `LICENSE`; for `cursor` and `mode` also `include/<name>/<name>.h` |

### notch

- axon needs notch 0.4.0 or later. No file pins an exact Version, and `.notch-version` goes away.
- `make dev-setup` installs the latest release when notch is missing or older than 0.4.0, and
  otherwise leaves the installed one alone.
- An older notch refuses to load the Project files, because it doesn't know `inputs` in `[project]`
  or the Version `private`.

### CI

- **`ci.yml`** installs notch with `mosskernel/notch-action/install@v1`. It runs `lint`, and on
  both platforms `notch run --all --force --keep-going -j auto test build`. One job builds and
  tests with plain CMake, as `README.md` describes.
- **`release-pr.yml`** no longer passes a notch Version.
- **`release.yml`** packages each released Project on both platforms, and uploads its archives to
  that Project's own GitHub release. It works without axon among them.
- **`docs.yml`** also runs for changes in `kernel/`, where the public headers now are.

## Decisions

- **The kernel and the plugins have their own Versions, and plugins only use axon**
  ([ADR 0001](../adr/0001-version-each-plugin-separately.md)). The ADR also explains `kernel/`.
- **axon v0.2.0 is released first.** notch counts only commits that changed files in a Project's
  current folder. If `kernel/` came first, it would find nothing to release for axon since v0.1.0.
  The split starts once v0.2.0 is merged back into `develop`.
- **Plugins start at `0.0.0`**, so the first release makes each `0.1.0`, with a Changelog of its
  whole history and without tags made by hand.
- **The root has no `build` or `test`.** `--all` runs those of every Project, and `axon/test` the
  kernel's. Arguments after `--` work for one Project at a time, such as
  `notch run axon/test -- -R test_view`: notch 0.4.0 refuses them together with `--all`.
- **A minimum notch Version, not a pinned one.** The cost is that a new notch release can break CI.
- **CI uses `--force`**, because a missing input would otherwise hide a failure.
- **The clean build gets slower**, because each Project configures CMake itself. Skipping unchanged
  work and testing one plugin alone outweigh that; today's clean build takes 0.7 seconds.
- **Assumption:** `uses` follows the major Version of a Project. The ABI and service versions stay in
  the code, and the kernel checks those when it loads a plugin.
- **Assumption:** the work is one `build` commit, which raises no Version by itself.
- **The docs checks cover the split.** `check_site.py` fails when a page names a repository path that
  doesn't exist, or when a bundled plugin isn't documented.
- **axon's v0.2.0 archive still holds the plugins**, because this work releases no new axon.
  `getting-started.md` says so until a newer axon is out.
- **Known limitation:** packaging on arm64 and a real upload are first seen at the next release. The
  `artifacts` job ran only with act, on x86-64 and with a fake `gh`.
- **Known limitation:** notch can't see a new compiler. Use `--force` after changing it.

Readings made while planning, where the text above leaves room:

- **Shared CMake code is in `cmake/axon.cmake`**: the warnings, reading a Version, and how to add a plugin
  or a test. It is an Input of every Project, so changing it builds everything again.
- **A Project's Inputs are everything in its folder**, except `build/` and `dist/`, plus the files outside it
  that it reads. A changed `CHANGELOG.md` thus builds once more than needed, but no new file is forgotten.
- **The examples are Inputs of axon**, which builds them. So changing one also runs `e2e` again.
- **Plugin Versions are tested in `e2e`**, by a new test `test_plugin_versions`, because `insert`, `linenumbers`
  and `motions` have no `test`. The build gives a plugin its Version as `AXON_PLUGIN_VERSION`.
- **With plain CMake**, each Project's own build files are in `build/projects/`, so that `build/plugins/` holds
  only plugins.
- **`make dev-setup` looks at the notch on the `PATH`**, and without one at that in the install folder. When
  it installs one while the `PATH` still finds an older one first, it warns.
- **The release workflow has one job for each released Project on each platform.**
- **The docs name headers by their path in the repository**, such as `kernel/include/axon/axon.h`. In an
  archive the same file is `include/axon/axon.h`.

## Acceptance criteria

Workspace and Versions:

- [x] The tag `v0.2.0` exists, and the feature branch contains its release.
- [x] `notch workspace` lists the nine Projects with the Versions and uses above, and no bundles.
- [x] On the feature branch, `notch version --all --dry-run` takes each plugin to 0.1.0, finds
      nothing to release for axon, and gives no warnings.

In a clone where those Versions are released and tagged:

- [x] A `feat` that changes `plugins/cursor`, `docs/` and `tests/e2e` raises only `cursor`.
- [x] A `fix` that changes only `kernel/` raises only axon, without warnings.
- [x] A `feat` that changes only `docs/`, `examples/` or `tests/` raises no Project.
- [x] A `feat!` in `kernel/` takes axon to 1.0.0, raises no plugin and warns once for each of the six.
      After `axon = "1"` in `cursor`, five warnings are left.

Versions in code:

- [x] `axon --version` prints the Version in `kernel/notch.toml`. For each plugin, a test reads the
      descriptor's `version` from the `.so` and finds the one in its `notch.toml`.
- [x] After changing a Version in a `notch.toml`, the next build uses the new one.

Targets:

- [x] From a fresh clone, `notch run --all -j auto test` passes. The 23 tests of before the split
      all still run, each in exactly one Project.
- [x] Running it again runs nothing: every Target is up to date.
- [x] After a change in `plugins/statusline/format.c`, only Targets of `statusline` and `e2e` run.
- [x] After a change in `kernel/src/view.c`, only Targets of axon and `e2e` run.
- [x] After a change in `plugins/cursor/cursor.h`, `build` runs again for `cursor`, `insert`,
      `linenumbers`, `motions` and `statusline`, but not for `mode`.
- [x] After a change in `kernel/include/axon/axon.h`, `build` runs again for every Project that has it.
- [x] After `build/debug/plugins/cursor.so` is deleted, `notch run cursor/build` makes it again.
- [x] In a fresh clone, `notch run build` in each plugin folder succeeds without building the kernel.
- [x] Ten runs in a row of `notch run --all --force -j auto test` pass.
- [x] `notch run dev -- FILE` in a fresh clone opens `FILE` with all six plugins loaded.
- [x] `notch run axon/test -- -R test_view` runs only that test.
- [x] A compiler warning in any Project makes its `build` fail.
- [x] `notch run lint` fails for a badly formatted file in `kernel/`, a plugin or `tests/`.
- [x] `notch run --all clean` removes every `build/` and `dist/`.

Plain CMake:

- [x] The commands in `README.md` build `build/axon`, the plugins in `build/plugins/` and the examples
      in `build/examples/`, and run all tests of all Projects.
- [x] `cmake -S <folder> -B <build folder>` and a build work for `kernel` and each plugin, without notch.

Archives and CI:

- [x] Each archive holds exactly the files above, and its checksum matches.
- [x] axon from its archive starts without plugins, and loads all six from their archives when their
      `.so` files are in one plugin folder.
- [x] `notch run --all -j auto package` makes all seven archives.
- [x] For a release of only `cursor`, the release workflow uploads two archives and two checksums to
      its GitHub release. For one of axon and `cursor`, each GitHub release gets only its own.
- [x] CI passes on both platforms, and fails when a test in any one Project fails.

Setup and documentation:

- [x] `make dev-setup` installs notch when it is missing or 0.3.0, and changes nothing when it is
      0.4.0 or later.
- [x] notch 0.3.0 exits 3 in the repository root.
- [x] No file in the repository names `.notch-version` or a pinned notch Version, apart from this spec.
- [x] `AGENTS.md` and `README.md` describe the layout, Projects, Targets and minimum notch Version.
- [x] The docs site explains how to install axon and the plugins from their archives, and what plugin
      Versions mean next to the ABI version. The checks in `docs.yml` pass.
