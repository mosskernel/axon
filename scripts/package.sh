#!/usr/bin/env bash
# Builds a release of the Project in the current folder, and archives it in that folder's
# dist/ with a SHA-256 checksum. The `package` Targets run it.
#
# RELEASE_TARGET names the platform in the archive name, such as linux-x86_64 or
# linux-arm64. By default it is the platform this script runs on.
set -euo pipefail

root=$(cd "$(dirname "$0")/.." && pwd)

fail() {
    echo "package: $1" >&2
    exit 1
}

# Prints the platform this runs on as release archives name it.
detect_platform() {
    local arch
    arch=$(uname -m)
    [[ $arch != aarch64 ]] || arch=arm64

    echo "$(uname -s | tr '[:upper:]' '[:lower:]')-$arch"
}

# Prints a string from the Project file, where only [project] has a name and a version.
project_value() {
    sed -n "s/^$1 = \"\(.*\)\"\$/\1/p" notch.toml
}

[[ -f notch.toml ]] || fail "no notch.toml in $PWD"

project=$(project_value name)
version=$(project_value version)
[[ -n $project && -n $version ]] || fail "no name or version in $PWD/notch.toml"

name=$project-v$version-${RELEASE_TARGET:-$(detect_platform)}

cmake -S . -B build/release -G Ninja -DCMAKE_BUILD_TYPE=Release -DAXON_BUILD_TESTS=OFF \
    -DCMAKE_INSTALL_LIBDIR=lib || fail "cannot configure $project"
cmake --build build/release || fail "cannot build $project"

# dist/ holds only what the release workflow uploads, so the tree is staged in build/.
rm -rf dist build/stage
mkdir -p dist
cmake --install build/release --prefix "build/stage/$name" || fail "cannot install $project"
cp "$root/LICENSE" "build/stage/$name/"
[[ $project != axon ]] || cp "$root/README.md" "build/stage/$name/"

tar -C build/stage -czf "dist/$name.tar.gz" "$name"
cd dist
sha256sum "$name.tar.gz" > "$name.tar.gz.sha256"

echo "packaged $PWD/$name.tar.gz"
