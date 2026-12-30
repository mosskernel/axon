#!/usr/bin/env bash
# Builds a release of axon and archives it in dist/ with a SHA-256 checksum.
#
# RELEASE_TARGET names the platform in the archive name, such as linux-x86_64 or
# linux-arm64. By default it is the platform this script runs on.
set -euo pipefail

cd "$(dirname "$0")/.."

# Prints the platform this runs on as release archives name it.
detect_platform() {
    local arch
    arch=$(uname -m)
    [[ $arch != aarch64 ]] || arch=arm64

    echo "$(uname -s | tr '[:upper:]' '[:lower:]')-$arch"
}

version=$(sed -n 's/^version = "\(.*\)"$/\1/p' notch.toml)
target=${RELEASE_TARGET:-$(detect_platform)}
name=axon-v$version-$target

cmake -S . -B build/release -G Ninja -DCMAKE_BUILD_TYPE=Release -DAXON_BUILD_TESTS=OFF \
    -DCMAKE_INSTALL_LIBDIR=lib
cmake --build build/release

# dist/ holds only what the release workflow uploads, so the tree is staged in build/.
rm -rf dist "build/stage/$name"
mkdir -p dist
cmake --install build/release --prefix "build/stage/$name"
cp README.md LICENSE "build/stage/$name/"

tar -C build/stage -czf "dist/$name.tar.gz" "$name"
cd dist
sha256sum "$name.tar.gz" > "$name.tar.gz.sha256"

echo "packaged dist/$name.tar.gz"
