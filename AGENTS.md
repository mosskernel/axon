# axon

A terminal-editor kernel in C23 where everything is a plugin. The C ABI between the
kernel and its plugins is the real product. CMake builds it, and notch runs its
Targets and versions it. It runs on Linux only.

Follow CODING_STANDARDS.md for all code.

## Where things are

| Path                  | Holds                                                                 |
|-----------------------|-----------------------------------------------------------------------|
| `include/axon/`       | the public plugin ABI                                                 |
| `src/`                | the kernel; `src/main.c` is the executable                            |
| `plugins/`            | the bundled plugins, with the service headers `cursor/cursor.h` and `mode/mode.h` |
| `examples/`           | example plugins, shown verbatim in the docs; `hello.c` also in `README.md` |
| `tests/`              | CTest tests, using `test.h`; `test_e2e_*` run axon in a pseudo-terminal |
| `docs/`               | the Zola site for axon.twankuipers.nl; its pages are in `docs/content/` |
| `notch.toml`          | the Targets, and the only place the Version is written                |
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
  that tags `v<Version>`, attaches the archives to a GitHub release and merges `master`
  back into `develop`. Never edit the Version, `CHANGELOG.md` or tags by hand.
- A `feat` raises the minor Version and a `fix` the patch. A breaking change (`feat!:`)
  raises the major, **also in 0.x**, so it would release 1.0.0, which is the ABI freeze.
  Before 1.0, describe an ABI break in the commit body without `!` or `BREAKING CHANGE:`.

## Targets

`make dev-setup` installs the pinned notch in `~/.local/bin`, sets the git hooks path
and checks the toolchain.

| Target              | Does                                                             |
|---------------------|------------------------------------------------------------------|
| `notch run build`   | debug build with tests, warnings as errors                       |
| `notch run dev -- FILE` | builds axon and opens `FILE` with the bundled plugins        |
| `notch run test`    | runs every test, after `build`; `-- -R <regex>` picks some       |
| `notch run lint`    | checks formatting                                                |
| `notch run format`  | formats every C and C++ file                                     |
| `notch run package` | release build, archived in `dist/`                               |
| `notch run clean`   | removes `build/` and `dist/`                                     |

After changing `docs/`, `examples/`, `README.md`, a public header or a `diag_add`
message, run the checks of `.github/workflows/docs.yml`.
