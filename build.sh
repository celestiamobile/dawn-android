#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"

abi=${1:-arm64-v8a}
case "$abi" in
  arm64-v8a) target=aarch64-linux-android ;;
  armeabi-v7a) target=armv7a-linux-androideabi ;;
  x86_64) target=x86_64-linux-android ;;
  *) echo "Usage: $0 [arm64-v8a|armeabi-v7a|x86_64]" >&2; exit 1 ;;
esac

ndk=${ANDROID_NDK_HOME:-${ANDROID_HOME:?Set ANDROID_NDK_HOME or ANDROID_HOME}/ndk/30.0.16248370}
ndk=$(cd "$ndk" && pwd)
tools="$ndk/toolchains/llvm/prebuilt/$(uname -s | tr '[:upper:]' '[:lower:]')-x86_64/bin"
rev=0fcc604ef839dc3681bc7e6d49c97856b739d99b
if [[ ! -d dawn/.git ]]; then
  git init -q dawn
  git -C dawn remote add origin https://dawn.googlesource.com/dawn
fi
if ! git -C dawn cat-file -e "$rev^{commit}" 2>/dev/null; then
  git -C dawn fetch --depth=1 origin "$rev"
fi
git -C dawn checkout --detach "$rev"

out="$PWD/out/$abi"
cmake -S dawn -B "$out" -G Ninja \
  -DCMAKE_TOOLCHAIN_FILE="$ndk/build/cmake/android.toolchain.cmake" \
  -DANDROID_ABI="$abi" -DANDROID_PLATFORM=android-24 -DANDROID_STL=c++_shared \
  -DCMAKE_BUILD_TYPE=Release -DCMAKE_CXX_FLAGS_RELEASE="-O2 -gline-tables-only -DNDEBUG" \
  -DDAWN_FETCH_DEPENDENCIES=ON -DDAWN_ENABLE_INSTALL=ON \
  -DDAWN_BUILD_MONOLITHIC_LIBRARY=SHARED \
  -DDAWN_ENABLE_VULKAN=ON -DDAWN_ENABLE_OPENGLES=OFF -DDAWN_ENABLE_DESKTOP_GL=OFF \
  -DDAWN_ENABLE_NULL=OFF -DDAWN_ENABLE_WEBGPU_ON_WEBGPU=OFF \
  -DDAWN_ENABLE_D3D11=OFF -DDAWN_ENABLE_D3D12=OFF -DDAWN_ENABLE_METAL=OFF \
  -DDAWN_BUILD_PROTOBUF=OFF -DDAWN_USE_GLFW=OFF \
  -DDAWN_BUILD_TESTS=OFF -DDAWN_BUILD_SAMPLES=OFF \
  -DTINT_BUILD_TESTS=OFF -DTINT_BUILD_CMD_TOOLS=OFF -DTINT_BUILD_GLSL_VALIDATOR=OFF
cmake --build "$out" --target webgpu_dawn webgpu_upstream_cpp_headers_gen
rm -rf "$out/install/include"
cmake --install "$out" --prefix "$out/install"

stage="$PWD/staging/$abi"
mkdir -p "$stage/symbols"
cp "$out/install/lib/libwebgpu_dawn.so" "$stage/symbols/"
"$tools/llvm-strip" --strip-unneeded "$stage/symbols/libwebgpu_dawn.so" -o "$stage/libwebgpu_dawn.so"
rm -rf "$stage/include"
cp -R "$out/install/include" "$stage/"
cp dawn/LICENSE "$stage/"
echo "$rev" > "$stage/commit.txt"
sed -n 's/^Pkg.Revision *= *\([0-9]*\).*/\1/p' "$ndk/source.properties" > "$stage/ndk.txt"

"$tools/clang++" --target="${target}24" \
  -std=c++20 -I"$stage/include" smoke.cpp -L"$stage" -lwebgpu_dawn -o "$out/smoke"
