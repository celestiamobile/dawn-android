#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"

version=${1:-1.0.0}
[[ $version =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] || { echo "Expected major.minor.patch" >&2; exit 1; }
dist="$PWD/dist"
mkdir -p "$dist"
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
aar="$work/aar"
module="$aar/prefab/modules/webgpu_dawn"
mkdir -p "$module" "$work/zip" "$work/empty"
base=staging/arm64-v8a
cp -R "$base/include" "$module/"
cp -R "$base/include" "$base/LICENSE" "$base/commit.txt" "$work/zip/"
cp "$base/LICENSE" "$base/commit.txt" "$aar/"
jar cf "$aar/classes.jar" -C "$work/empty" .
cat > "$aar/AndroidManifest.xml" <<'EOF'
<manifest xmlns:android="http://schemas.android.com/apk/res/android" package="space.celestia.dawn">
    <uses-sdk android:minSdkVersion="24" />
</manifest>
EOF
cat > "$aar/prefab/prefab.json" <<EOF
{"schema_version":2,"name":"dawn","version":"$version","dependencies":[]}
EOF
echo '{"export_libraries":[],"library_name":"libwebgpu_dawn"}' > "$module/module.json"

for abi in arm64-v8a armeabi-v7a x86_64; do
  src="staging/$abi"
  cmp "$base/commit.txt" "$src/commit.txt"
  diff -qr "$base/include" "$src/include"
  ndk=$(cat "$src/ndk.txt")
  [[ $ndk =~ ^[0-9]+$ ]]
  prefab="$module/libs/android.$abi"
  mkdir -p "$prefab" "$aar/jni/$abi" "$work/zip/jniLibs/$abi"
  for dest in "$prefab" "$aar/jni/$abi" "$work/zip/jniLibs/$abi"; do
    cp "$src/libwebgpu_dawn.so" "$dest/"
  done
  cat > "$prefab/abi.json" <<EOF
{"abi":"$abi","api":24,"ndk":$ndk,"stl":"c++_shared","static":false}
EOF
done

(cd "$aar" && zip -qr ../dawn-android.aar .)
(cd "$work/zip" && zip -qr ../dawn-android-jniLibs.zip .)
mv "$work/dawn-android.aar" "$work/dawn-android-jniLibs.zip" "$dist/"
