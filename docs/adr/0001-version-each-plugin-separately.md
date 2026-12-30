# 0001. Version the kernel and each plugin separately

- **Status:** Accepted
- **Date:** 2026-12-30

## Context

axon and its six bundled plugins shared one Version, one Changelog, one build and one archive. Yet
the plugins are meant to be ordinary ones that a user can replace one by one, and they reach the
kernel only through its C ABI. A user could not tell which plugins changed in a release, or update
only one of them.

notch 0.4.0 can version several Projects in one repository, each with its own tags. It counts a
commit for the Project whose folder holds the changed files.

## Decision

The kernel and each plugin are notch Projects with their own Version, Changelog, tags and archives.
A plugin declares that it **uses** axon at a major Version, and axon declares nothing about plugins.
So a plugin release never changes axon's Version, and a new major Version of axon warns for every
plugin that doesn't declare it yet.

The kernel lives in `kernel/`, next to `plugins/`. The repository root is a private Project, for what
is never released: the docs, the examples, the end-to-end tests and the shared tooling.

Each plugin builds on its own, from the public headers and the service headers it uses.

## Alternatives

- **One shared Version**: simplest, but it says nothing about a single plugin.
- **axon bundles the plugins**: a fresh install would work at once, but each plugin release would
  also raise axon's Version, though the kernel didn't change.
- **The kernel stays in the root**: no files move, but its Project then also owns `docs/` and
  `tests/`. A plugin feature that updates its docs page would raise axon's Version.
- **A repository per plugin**: a change to the ABI or a service would need several pull requests in
  a fixed order, which costs too much while ABI 0.x still changes.
- **One shared CMake build for all Projects**: a faster clean build. But two Ninja runs can't safely
  share a build folder, so plugins couldn't build at the same time, and nothing would show that a
  plugin needs only public headers.

## Consequences

- A plugin can be released, read about and downloaded on its own.
- axon's archive holds no plugins. A fresh install only shows the file until the user adds some.
- The warning follows axon's major Version, not the ABI version. An ABI break in 0.x gives none,
  because it doesn't raise the major. The kernel still checks the ABI version of each plugin it loads.
- `git log --follow` or `git blame -C` is needed to see a kernel file's history from before the move.
- Published tags stay. Going back to one Version would leave the plugin tags without a successor.
- GitHub marks no release as the latest any more, because one release has several GitHub releases.
