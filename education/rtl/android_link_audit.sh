#!/usr/bin/env bash
# Build pinned RTL libraries and a native link probe for the requested ABI. Never build an APK.
set -euo pipefail
: "${ANDROID_HOME:?Android SDK is required}"
ndk="${ANDROID_HOME}/ndk/29.0.14206865"
tools="$ndk/toolchains/llvm/prebuilt/linux-x86_64/bin"
abi="${1:-arm64-v8a}"
case "$abi" in
    arm64-v8a) triple=aarch64-linux-android; family=aarch64; cpu=aarch64; machine=AArch64;;
    armeabi-v7a) triple=armv7a-linux-androideabi; family=arm; cpu=armv7; machine=ARM;;
    x86) triple=i686-linux-android; family=x86; cpu=i686; machine='Intel 80386';;
    x86_64) triple=x86_64-linux-android; family=x86_64; cpu=x86_64; machine='Advanced Micro Devices X86-64';;
    *) echo "Unsupported ABI: $abi"; exit 1;;
esac
test -x "$tools/${triple}21-clang++"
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
c = '$tools/${triple}21-clang'
ar = '$tools/llvm-ar'
strip = '$tools/llvm-strip'
[host_machine]
system = 'android'
cpu_family = '$family'
cpu = '$cpu'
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
    -DANDROID_ABI="$abi" -DANDROID_PLATFORM=android-21 -DANDROID_STL=c++_shared \
    -DCMAKE_BUILD_TYPE=Release -DCMAKE_INSTALL_PREFIX="$prefix" \
    -DCMAKE_INSTALL_LIBDIR=lib -DCMAKE_POSITION_INDEPENDENT_CODE=ON \
    -DBUILD_SHARED_LIBS=OFF -DHB_BUILD_SUBSET=OFF -DHB_BUILD_UTILS=OFF \
    -DHB_HAVE_FREETYPE=OFF -DHB_HAVE_GLIB=OFF -DHB_HAVE_ICU=OFF -DHB_HAVE_GRAPHITE2=OFF
cmake --build "$work/hb-build" --parallel 2
cmake --install "$work/hb-build"
test -f "$prefix/lib/libharfbuzz.a"
test -f "$prefix/lib/libfribidi.so"
# Exercise the exact CMake dependency module intended for Luanti.
mkdir -p "$work/probe"
cat > "$work/probe/CMakeLists.txt" <<EOF
cmake_minimum_required(VERSION 3.20)
project(dana_rtl_probe LANGUAGES CXX)
set(CMAKE_CXX_STANDARD 17)
set(DANA_RTL_ROOT "$prefix")
include("$root/education/rtl/dana_rtl_android.cmake")
add_executable(dana-rtl-probe "$root/education/rtl/test_shape.cpp")
target_compile_options(dana-rtl-probe PRIVATE -Wall -Wextra -Werror)
target_link_libraries(dana-rtl-probe PRIVATE dana_rtl)
EOF
cmake -S "$work/probe" -B "$work/probe-build" -G Ninja \
    -DCMAKE_TOOLCHAIN_FILE="$ndk/build/cmake/android.toolchain.cmake" \
    -DANDROID_ABI="$abi" -DANDROID_PLATFORM=android-21 -DANDROID_STL=c++_shared
cmake --build "$work/probe-build" --parallel 2
"$tools/llvm-readelf" -h "$work/probe-build/dana-rtl-probe" | tee "$work/elf.txt"
grep -Fq "$machine" "$work/elf.txt"
"$tools/llvm-readelf" -d "$work/probe-build/dana-rtl-probe" | tee "$work/needed.txt"
grep -Fq '[libfribidi.so]' "$work/needed.txt"
"$tools/llvm-readelf" -d "$prefix/lib/libfribidi.so" | tee "$work/soname.txt"
grep 'SONAME' "$work/soname.txt" | grep -Fq '[libfribidi.so]'
echo "PASS: $abi Android CMake dependency linkage and SONAME; no runtime or APK."

# Optional disposable integration output; the default audit still cleans up.
if [ -n "${2:-}" ]; then
    dest="$2"
    test ! -e "$dest"
    mkdir -p "$dest"
    cp -a "$prefix/." "$dest/"
    mkdir -p "$dest/provenance"
    git -C "$work/fribidi" rev-parse HEAD > "$dest/provenance/fribidi-commit.txt"
    git -C "$work/harfbuzz" rev-parse HEAD > "$dest/provenance/harfbuzz-commit.txt"
    git -C "$work/fribidi" archive --format=tar.gz -o "$dest/provenance/fribidi-source.tar.gz" HEAD
    git -C "$work/harfbuzz" archive --format=tar.gz -o "$dest/provenance/harfbuzz-source.tar.gz" HEAD
fi
