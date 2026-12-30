# Changelog

## 0.2.0 (2026-12-29)

### Features

- **insert:** type into the buffer, save with Ctrl-S (3f3fb6c)
- **cursor:** follow buffer edits, allow past-end positions (cursor 1.1) (621ec14)
- **buffer:** add replace, save and modified (buffer 1.1) (2684e3d)
- **statusline:** show the current mode (926b219)
- **plugins:** route motions through normal mode, add insert plugin (74f7697)
- **plugins:** add mode plugin (b4159b1)
- **plugins:** add line number plugin (cf38ebe)

### Documentation

- add coding standards and agent instructions (a3419d5)

### Tests

- raise SIGFPE where division by zero doesn't trap (83c8459)

### Build

- run tasks and version releases with notch (e3e8304)

### CI

- test on x86_64 and arm64, and release with notch-action (068f466)

### Styles

- apply coding standards (92a3a89)

### Chores

- rename the GitHub account to mosskernel (4fa4de2)
- resolve CI problems (0ec300a)

