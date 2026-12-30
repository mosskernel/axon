#!/usr/bin/env bash
# Installs the latest release of notch, unless the one that is there is recent enough for
# axon. That is the notch on the PATH, or without one the notch in the install folder.
# Any failure leaves it as it was, prints one line on stderr and exits 1.
#
# NOTCH_INSTALL_DIR is the folder that gets notch, by default ~/.local/bin.
#
# Based on notch-action's scripts/install-notch.sh. Runs on macOS's bash 3.2 and Git for Windows too.
set -euo pipefail

minimum_version=0.4.0
releases_url=https://github.com/mosskernel/notch-cli/releases
temp_dir=
staging_dir=

fail() {
    echo "install-notch: $1" >&2
    exit 1
}

clean_up() {
    [[ -z $temp_dir ]] || rm -rf "$temp_dir" 2> /dev/null || true
    [[ -z $staging_dir ]] || rm -rf "$staging_dir" 2> /dev/null || true
}
trap clean_up EXIT

# Prints the platform this runs on as <os>-<arch>, as release archives are named:
# linux-x86_64, macos-arm64, windows-x86_64. An unknown system keeps its own name.
detect_platform() {
    local os arch
    case "$(uname -s)" in
        Linux) os=linux ;;
        Darwin) os=macos ;;
        MINGW* | MSYS* | CYGWIN*) os=windows ;;
        *) os=$(uname -s | tr '[:upper:]' '[:lower:]') ;;
    esac
    case "$(uname -m)" in
        x86_64 | amd64) arch=x86_64 ;;
        aarch64 | arm64) arch=arm64 ;;
        *) arch=$(uname -m) ;;
    esac
    echo "$os-$arch"
}

# Succeeds when the given notch runs and is minimum_version or later.
is_recent_enough() {
    local output found minimum i
    # The braces also silence bash itself, which reports a crash on stderr.
    { output=$("$1" --version < /dev/null); } 2> /dev/null || return 1
    [[ $output =~ ^notch\ ([0-9]+)\.([0-9]+)\.([0-9]+) ]] || return 1

    found=("${BASH_REMATCH[@]:1}")
    IFS=. read -r -a minimum <<< "$minimum_version"

    for i in 0 1 2; do
        [[ ${found[i]} -eq ${minimum[i]} ]] || break
    done
    [[ ${found[i]} -ge ${minimum[i]} ]]
}

# Prints the Version of the latest published release. It follows the redirect of the
# releases page, because GitHub's API has a rate limit.
latest_version() {
    local url
    # Offline, curl still prints the URL it was given, so its exit code counts too.
    url=$(curl -fsLI -o /dev/null -w '%{url_effective}' "$releases_url/latest" 2> /dev/null) || return 1
    [[ $url == */tag/v?* ]] || return 1

    echo "${url##*/tag/v}"
}

# download <url> <file>
download() {
    curl -fsL -o "$2" "$1" 2> /dev/null || fail "cannot download $1"
}

# Prints the SHA-256 checksum of a file. macOS may have only shasum.
checksum() {
    if command -v sha256sum > /dev/null; then
        sha256sum < "$1"
    else
        shasum -a 256 < "$1"
    fi | cut -d ' ' -f 1
}

install_dir=${NOTCH_INSTALL_DIR:-}
[[ -n $install_dir ]] || install_dir=~/.local/bin

current=$(type -P notch) || current=$install_dir/notch
! is_recent_enough "$current" || exit 0

platform=$(detect_platform)
executable=notch
extension=tar.gz
case $platform in
    linux-x86_64 | linux-arm64 | macos-arm64) ;;
    windows-x86_64)
        executable=notch.exe
        extension=zip
        ;;
    *) fail "no release for $platform; build notch from source" ;;
esac

version=$(latest_version) || fail "cannot find the latest release"
name=notch-v$version-$platform
archive=$name.$extension
archive_url=$releases_url/download/v$version/$archive

temp_dir=$(mktemp -d "${TMPDIR:-/tmp}/install-notch.XXXXXX" 2> /dev/null) || fail "cannot create a temporary folder"

download "$archive_url" "$temp_dir/$archive"
download "$archive_url.sha256" "$temp_dir/$archive.sha256"

actual=$(checksum "$temp_dir/$archive" 2> /dev/null) || actual=
expected=$(cut -d ' ' -f 1 "$temp_dir/$archive.sha256")
[[ -n $actual && $actual == "$expected" ]] || fail "checksum mismatch for $archive"

if [[ $extension == zip ]]; then
    # Git for Windows has no unzip, and its tar can't read zip files. Windows' own can.
    "${SYSTEMROOT:-C:/Windows}/System32/tar.exe" -xf "$temp_dir/$archive" -C "$temp_dir" > /dev/null 2>&1 ||
        fail "cannot unpack $archive"
else
    tar -xzf "$temp_dir/$archive" -C "$temp_dir" 2> /dev/null || fail "cannot unpack $archive"
fi
[[ -f $temp_dir/$name/bin/$executable ]] || fail "cannot unpack $archive"

# Staged inside the install folder, so that the final mv is a rename on one filesystem.
mkdir -p "$install_dir" 2> /dev/null || fail "cannot install in $install_dir"
staging_dir=$(mktemp -d "$install_dir/.install-notch.XXXXXX" 2> /dev/null) || fail "cannot install in $install_dir"
staged=$staging_dir/$executable
cp "$temp_dir/$name/bin/$executable" "$staged" 2> /dev/null || fail "cannot install in $install_dir"

# The braces also silence bash itself, which reports a crash on stderr.
{ "$staged" --version < /dev/null > /dev/null; } 2> /dev/null ||
    fail "the downloaded notch does not run on this machine"

# mv would put notch inside a folder of that name.
[[ ! -d $install_dir/$executable ]] || fail "cannot install in $install_dir"
mv -f "$staged" "$install_dir/$executable" 2> /dev/null || fail "cannot install in $install_dir"

echo "installed notch $version in $install_dir"

hash -r
current=$(type -P notch) || exit 0
is_recent_enough "$current" ||
    echo "install-notch: warning: the PATH finds the older $current first" >&2
