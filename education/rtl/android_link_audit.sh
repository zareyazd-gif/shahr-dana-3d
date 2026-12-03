#!/usr/bin/env bash
# Build only pinned RTL libraries and an ARM64 link probe. Never build an APK.
set -euo pipefail
: "${ANDROID_HOME:?Android SDK is required}"
ndk="${ANDROID_HOME}/ndk/29.0.14206865"
tools="$ndk/toolchains/llvm/prebuilt/linux-x86_64/bin"
test -x "$tools/aarch64-linux-android21-clang++"
root="$(cd "$(dirname "$0")/../.." && pwd)"
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT
prefix="$work/install"
mkdir -p "$prefix"
fetch() {
    local url="$1" rev="$2" dir="$3"
    git init -q "$dir"
    git -C "$dir" remote add origin "$url"
    git -C "$dir" fetch -q --depth=1 origin "$rev"
    git -C "$dir" checkout -q --detach FETCH_HEAD
    test "$(git -C "$dir" rev-parse HEAD)" = "$rev"
}
fetch https://github.com/fribidi/fribidi.git 68162babff4f39c4e2dc164a5e825af93bda9983 "$work/fribidi"
fetch https://github.com/harfbuzz/harfbuzz.git 3ef8709829a5884517ad91a97b32b9435b2f20d1 "$work/harfbuzz"
cat > "$work/android.ini" <<EOF
[binaries]
c = '$tools/aarch64-linux-android21-clang'
ar = '$tools/llvm-ar'
strip = '$tools/llvm-strip'
[host_machine]
system = 'android'
cpu_family = 'aarch64'
cpu = 'aarch64'
endian = 'little'
[properties]
needs_exe_wrapper = true
EOF
# Shared FriBidi for LGPL compliance planning; no distribution in this audit.
meson setup "$work/fb-build" "$work/fribidi" --cross-file "$work/android.ini" \
    --prefix "$prefix" --libdir lib --buildtype release --default-library shared \
    -Ddocs=false -Dbin=false -Dtests=false
meson compile -C "$work/fb-build" -j 2
meson install -C "$work/fb-build"
cmake -S "$work/harfbuzz" -B "$work/hb-build" -G Ninja \
    -DCMAKE_TOOLCHAIN_FILE="$ndk/build/cmake/android.toolchain.cmake" \
    -DANDROID_ABI=arm64-v8a -DANDROID_PLATFORM=android-21 -DANDROID_STL=c++_shared \
    -DCMAKE_BUILD_TYPE=Release -DCMAKE_INSTALL_PREFIX="$prefix" \
    -DCMAKE_INSTALL_LIBDIR=lib -DCMAKE_POSITION_INDEPENDENT_CODE=ON \
    -DBUILD_SHARED_LIBS=OFF -DHB_BUILD_SUBSET=OFF -DHB_BUILD_UTILS=OFF \
    -DHB_HAVE_FREETYPE=OFF -DHB_HAVE_GLIB=OFF -DHB_HAVE_ICU=OFF -DHB_HAVE_GRAPHITE2=OFF
cmake --build "$work/hb-build" --parallel 2
cmake --install "$work/hb-build"
test -f "$prefix/lib/libharfbuzz.a"
test -f "$prefix/lib/libfribidi.so"
"$tools/aarch64-linux-android21-clang++" -std=c++17 -Wall -Wextra -Werror \
    -I"$prefix/include/fribidi" -I"$prefix/include/harfbuzz" \
    "$root/education/rtl/test_shape.cpp" "$prefix/lib/libharfbuzz.a" \
    -L"$prefix/lib" -lfribidi -o "$work/dana-rtl-arm64"
"$tools/llvm-readelf" -h "$work/dana-rtl-arm64" | tee "$work/elf.txt"
grep -q 'AArch64' "$work/elf.txt"
"$tools/llvm-readelf" -d "$work/dana-rtl-arm64" | tee "$work/needed.txt"
grep -q 'libfribidi.so' "$work/needed.txt"
echo 'PASS: Android ARM64 compilation and linking only; no runtime or APK.'
