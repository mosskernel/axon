# axon

A terminal-editor kernel in C23 where everything is a plugin. The C ABI between the
kernel and its plugins is the real product. The kernel and each plugin are notch
Projects in one Workspace: CMake builds them, and notch runs their Targets and versions
them. axon runs on Linux only.

Follow CODING_STANDARDS.md for all code.

## Where things are

| Path                  | Holds                                                                 |
|-----------------------|-----------------------------------------------------------------------|
| `kernel/`             | the Project `axon`: the kernel in `src/` (`src/main.c` is the executable) and its tests in `tests/` |
| `kernel/include/axon/` | the public plugin ABI                                                |
| `plugins/<name>/`     | a Project for each bundled plugin, with its unit tests in `tests/`; `cursor/cursor.h` and `mode/mode.h` are the service headers |
| `examples/`           | example plugins, shown verbatim in the docs; `hello.c` also in `README.md` |
| `tests/`              | what the tests of several Projects share: `test.h`, and `pty_run`, which runs axon in a pseudo-terminal |
| `tests/e2e/`          | the Project `e2e`: tests of axon with the bundled plugins              |
| `cmake/axon.cmake`    | the CMake code that every Project shares                              |
| `CMakeLists.txt`      | builds everything in one folder, for use without notch                |
| `docs/`               | the Zola site for axon.twankuipers.nl; its pages are in `docs/content/` |
| `notch-workspace.toml` | the folders of the Projects                                          |
| `notch.toml`          | in each Project: its Targets, and the only place its Version is written |
| `CODING_STANDARDS.md` | how code is written here; `clang-format` enforces the layout          |
| `ARCHITECTURE.md`     | the module map (not written yet; the `explore-codebase` skill does). `docs/content/architecture.md` explains the design |
| `GLOSSARY.md`         | the domain language (not written yet; the `glossary` skill does)      |
| `docs/specs/`         | feature specs and their index, `docs/specs/README.md`                 |
| `docs/adr/`           | architecture decisions and their index, `docs/adr/README.md`          |
| `docs/reviews/`       | review reports, ignored by git                                        |
| `ROADMAP.md`          | the goals of each planned version                                     |
| `DESIGN.md`           | the visual house style of the docs site, not the software design      |

## Branch flow

- `master` holds released code. Only the release pull request lands there, as a merge
  commit; a squash or rebase makes the release fail. The docs site deploys from it.
- `develop` holds integrated work. Feature branches `<type>/<kebab-summary>` start from
  `develop` and land on it as one squash commit with a Conventional Commit message.
- Each push to `develop` updates the release pull request from `release/next`. Merging
  that tags every Project with a new Version, attaches its archives to its own GitHub
  release and merges `master` back into `develop`. Never edit a Version, a
  `CHANGELOG.md` or tags by hand.
- `axon` and each plugin have their own Version, Changelog and tag: `v<Version>` for
  `axon`, `<name>@<Version>` for a plugin. The root and `e2e` are private, without a Version.
- A commit counts for each Project whose folder it changes. One that changes only
  `docs/`, `examples/`, `tests/` or other files outside `kernel/` and `plugins/`
  releases nothing, even as a `feat`.
- A `feat` raises the minor Version and a `fix` the patch. A breaking change (`feat!:`)
  raises the major, **also in 0.x**. In `kernel/` it would release axon 1.0.0, which is
  the ABI freeze. Before 1.0, describe an ABI break in the commit body without `!` or
  `BREAKING CHANGE:`.

## Targets

notch must be 0.4.0 or later. `make dev-setup` installs the latest release in
`~/.local/bin` when it is missing or older, sets the git hooks path and checks the
toolchain.

| Target           | In                                       | Does                                      |
|------------------|------------------------------------------|-------------------------------------------|
| `build`          | `axon`, each plugin, `e2e`               | debug build with tests, warnings as errors; `e2e` first builds axon and the plugins |
| `test`           | `axon`, `cursor`, `mode`, `statusline`, `e2e` | runs its tests, after `build`        |
| `package`        | `axon`, each plugin                      | release build, archived in its `dist/`    |
| `clean`          | every Project                            | removes its `build/`, and its `dist/` if it packages |
| `dev`            | the root                                 | builds axon and the plugins and runs axon with them; `-- FILE` opens `FILE` |
| `lint`, `format` | the root                                 | checks or formats every C and C++ file    |

- `notch run <target>` runs a Target of the Project in the current folder, and
  `notch run <project>/<target>` one of any Project, such as `cursor/test`. The root's
  name is `workspace`. `notch workspace` lists all Projects and Targets.
- `notch run --all -j auto test` builds and tests everything. `--all` runs a Target in every
  Project that has it, and `-j auto` runs several at the same time.
- `notch run axon/test -- -R <regex>` picks tests. Arguments after `--` don't work with `--all`.
- `build` and `test` skip what is up to date. `--force` runs them anyway; use it after
  changing the compiler, which notch can't see.

After changing `docs/`, `examples/`, `README.md`, a public header or a `diag_add`
message, run the checks of `.github/workflows/docs.yml`.
