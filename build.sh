#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
root=$PWD
cache="$root/cache"

# The filenames and hashes in SHA256SUMS pin all three source releases.
archive() {
    local -a matches
    mapfile -t matches < <(awk -v name="$1" '$2 ~ ("^" name "-") {print $2}' SHA256SUMS)
    if [[ ${#matches[@]} != 1 || ! ${matches[0]} =~ ^$1-[0-9]+(\.[0-9]+)+\.tar\.(xz|gz)$ ]]; then
        echo "Expected one $1 release archive in SHA256SUMS" >&2
        exit 1
    fi
    echo "${matches[0]}"
}
ffmpeg=$(archive ffmpeg)
zlib=$(archive zlib)
dav1d=$(archive dav1d)
version=${ffmpeg#ffmpeg-}
version=${version%.tar.*}
case "${1:-}" in
    --version) echo "$version"; exit 0 ;;
    --install)
        elevate=()
        if (( EUID != 0 )); then elevate=(sudo); fi
        "${elevate[@]}" apt-get update
        "${elevate[@]}" apt-get install -y build-essential curl ca-certificates xz-utils nasm meson ninja-build pkg-config python3 g++-mingw-w64-x86-64-posix binutils-mingw-w64-x86-64 \
            g++-mingw-w64-i686-posix binutils-mingw-w64-i686
        ;;
    ""|--fetch-only) ;;
    *) echo "Usage: ./build.sh [--install|--fetch-only|--version]" >&2; exit 2 ;;
esac

mkdir -p "$cache"
fetch() {
    local url file="$cache/${1##*/}" hash
    hash=$(awk -v name="${file##*/}" '$2 == name {print $1}' SHA256SUMS)
    if [[ -f "$file" ]]; then return 0; fi
    for url in "$@"; do
        echo "Downloading $url"
        if curl --fail --location --retry 3 --proto '=https' "$url" -o "$file.part" &&
            printf '%s  %s\n' "$hash" "$file.part" | sha256sum -c -; then
            mv "$file.part" "$file"
            return 0
        fi
        rm -f "$file.part"
        echo "Download or checksum failed for $url" >&2
    done
    return 1
}
fetch "https://ffmpeg.org/releases/$ffmpeg"
zv=${zlib#zlib-}
fetch "https://github.com/madler/zlib/releases/download/v${zv%.tar.*}/$zlib" \
      "https://zlib.net/fossils/$zlib"
dv=${dav1d#dav1d-}
fetch "https://download.videolan.org/pub/videolan/dav1d/${dv%.tar.*}/$dav1d"
(cd "$cache" && sha256sum -c "$root/SHA256SUMS")
if [[ ${1:-} == --fetch-only ]]; then exit 0; fi

for tool in make gcc meson ninja nasm pkg-config python3 {x86_64,i686}-w64-mingw32-{gcc,g++,objdump,dlltool}; do
    command -v "$tool" >/dev/null || { echo "Missing $tool. Run ./build.sh --install on Debian 13." >&2; exit 1; }
done
tmp=$(mktemp -d /tmp/es-ffmpeg.XXXXXXXX)
trap 'rm -rf "$tmp"' EXIT
jobs=${JOBS:-$(nproc)}
build_sdk() (
    arch=$1
    cpu=$2
    family=$3
    target="$cpu-w64-mingw32"
    work="$tmp/$arch"
    mkdir "$work"
    echo "Building FFmpeg $version for $arch"
    for file in "$ffmpeg" "$zlib" "$dav1d"; do
        tar xf "$cache/$file" -C "$work"
    done
    d="$work/${dav1d%.tar.*}"
    z="$work/${zlib%.tar.*}"
    printf "%s\n" "[binaries]" "c = '$target-gcc'" "ar = '$target-ar'" "strip = '$target-strip'" \
        "[host_machine]" "system = 'windows'" "cpu_family = '$family'" "cpu = '$cpu'" "endian = 'little'" > "$work/windows.meson"
    meson setup "$work/db" "$d" --cross-file "$work/windows.meson" \
        --prefix="$work/dav" --libdir=lib --buildtype=release --default-library=static \
        -Denable_tools=false -Denable_tests=false -Denable_docs=false
    ninja -C "$work/db" -j"$jobs" install
    export PKG_CONFIG_LIBDIR="$work/dav/lib/pkgconfig"
    unset PKG_CONFIG_PATH
    make -C "$z" -j"$jobs" -f win32/Makefile.gcc PREFIX="$target-" libz.a
    mapfile -t args < <(tr ' ' '\n' < "$root/flags" | sed '/^$/d')
    cd "$work/ffmpeg-$version"
    ./configure --arch="$cpu" --cross-prefix="$target-" "${args[@]}" --extra-cflags="-I$z" --extra-ldflags="-L$z" --prefix="$work/sdk" | tee "$work/configuration.txt"
    # Keep the MinGW runtime inside the FFmpeg DLLs.
    sed -i 's/^LDFLAGS=/LDFLAGS= -static /' ffbuild/config.mak
    make -j"$jobs" install
    cd "$work/sdk"
    # FFmpeg calls MinGW dlltool for the versioned DLLs during the build.
    mv bin/*.lib lib/
    rm -rf lib/pkgconfig
    cp "$work/configuration.txt" "$work/ffmpeg-$version/COPYING.LGPLv2.1" "$root/licenses/MinGW-notices.txt" .
    cp "$z/LICENSE" zlib-LICENSE.txt
    cp "$d/COPYING" dav1d-COPYING.txt
    cp "$root"/{flags,SHA256SUMS} .
    # Pass the .lib files explicitly so the linker cannot select .dll.a instead.
    "${target}-gcc" -Iinclude "$root/tests/imports.c" lib/*.lib -o "$work/imports.exe"
    python3 "$root/tests/verify.py" . "$work/imports.exe" "$arch"
    sha256sum bin/*.dll > DLL-SHA256SUMS.txt
)

build_sdk x64 x86_64 x86_64
build_sdk x86 i686 x86

mkdir -p "$root/out"
if [[ -e out/ffmpeg ]]; then
    backup=$(mktemp -d "$root/out/previous.XXXXXXXX")
    mv out/ffmpeg "$backup/"
    echo "Previous SDK saved in $backup/ffmpeg"
fi
mkdir out/ffmpeg
for arch in x64 x86; do
    mv "$tmp/$arch/sdk" "out/ffmpeg/$arch"
done
python3 package.py
