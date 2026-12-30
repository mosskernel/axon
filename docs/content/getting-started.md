+++
title = "Getting started"
description = "Install axon and the bundled plugins from a release or build them, and open a file."
weight = 10
+++

axon runs on Linux in a terminal. Install it from a release, or build it from
source.

## Install a release

axon and each bundled plugin have their own version and their own release on
[GitHub releases](https://github.com/mosskernel/axon/releases). A release of
axon is named after its version, such as `v0.2.0`. That of a plugin starts with
the plugin's name, such as `cursor@0.1.0`.

axon's archive holds no plugins, and without plugins axon only shows the file.
So download the newest archive of axon and of each plugin you want:

| Plugin | Adds | Needs |
| --- | --- | --- |
| `cursor` | The cursor. | — |
| `mode` | Editing modes. | — |
| `motions` | Movement and quitting in normal mode. | `cursor`, `mode` |
| `insert` | Typing in insert mode. | `cursor`, `mode` |
| `statusline` | A status line on the bottom edge. | `cursor` |
| `linenumbers` | Line numbers next to the text. | `cursor` |

Archives are named `NAME-vVERSION-TARGET.tar.gz`, where `TARGET` is
`linux-x86_64` or `linux-arm64`. Each has a checksum next to it, in a file with
`.sha256` added to its name. Download both into one empty folder and run this
there:

```sh
sha256sum -c *.sha256
```

It prints `OK` for each archive that arrived intact. Then unpack them and copy
the files to where they belong:

```sh
for archive in *.tar.gz; do tar -xzf "$archive"; done

mkdir -p ~/.local/bin ~/.config/axon/plugins
cp axon-v*/bin/axon ~/.local/bin/
for name in cursor mode motions insert statusline linenumbers; do
    cp "$name"-v*/lib/axon/plugins/"$name".so ~/.config/axon/plugins/
done
```

Leave out of the list the plugins you did not download. `~/.local/bin` must be
on your `PATH`; any other folder on it works too. Now `axon FILE` opens a file
with the plugins. To update axon or one plugin, do the same with only its new
archive.

| In the archive | Goes to |
| --- | --- |
| `bin/axon` | a folder on your `PATH` |
| `lib/axon/plugins/NAME.so` | the [plugin directory](#install-plugins) |
| `include/` | nowhere, unless you [write plugins](@/plugins/first-plugin.md) |

`include/` holds C headers: the public ones in axon's archive, and those of
their services in the archives of `cursor` and `mode`.

{% <callout kind="note" title="axon 0.2.0"> %}
The archive of axon 0.2.0 is from before the plugins had their own releases, so
it still holds them. The commands above don't use those copies.
{% </callout> %}

## Build

Building axon needs CMake 3.23 or newer, a C23 compiler and a C++20 compiler
(the project declares both languages and the tests build C++ targets).

```sh
cmake -B build && cmake --build build
ctest --test-dir build --output-on-failure
```

The build produces the `axon` executable, the six bundled plugins in
`build/plugins/`, such as `build/plugins/cursor.so`, and the example plugins
`build/examples/hello.so` and `build/examples/region.so`.

## Run

```sh
./build/axon --plugin-dir build/plugins FILE
```

With no plugins the kernel only shows the file, as much as fits on screen.
`Ctrl-C` quits. With the bundled plugins loaded, `h` `j` `k` `l` move the
cursor, `q` quits and a status line shows the file name and cursor position.
See [bundled plugins](@/using/bundled-plugins.md) for what each one does.

`FILE` is optional. If it does not exist, axon starts with an empty buffer that
carries that name. axon needs a terminal on standard input and exits with
status 1 otherwise; see [command line](@/using/command-line.md).

## Install plugins

axon loads every `*.so` in its plugin directory. Without `--plugin-dir` that
is `~/.config/axon/plugins`, or `$XDG_CONFIG_HOME/axon/plugins` when
`XDG_CONFIG_HOME` is set and not empty. To install the plugins you built:

```sh
mkdir -p ~/.config/axon/plugins
cp build/plugins/*.so ~/.config/axon/plugins/
```

## Disable a plugin

Create `~/.config/axon/config` and switch a plugin off by its name:

```ini
[plugin.statusline]
enabled = false
```

The other keys are covered in [configuration](@/using/configuration.md).

## If something is skipped

A plugin that cannot load is skipped, not fatal. axon shows a banner on the
first screen row until the first key press, writes the problems to
`axon.log` and prints a summary when it exits. [Diagnostics](@/using/diagnostics.md)
lists every message.
