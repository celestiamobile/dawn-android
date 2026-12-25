# Dawn for Android

Builds `libwebgpu_dawn.so` with **Vulkan only** for `arm64-v8a`,
`armeabi-v7a` and `x86_64`. The minimum Android API level is 24. Dawn
requires Vulkan 1.1 and a compatible driver; check adapter availability at
runtime. There is no GLES or software fallback.

## Build

Use Linux or macOS with Git, CMake, Ninja, Python 3, a JDK and zip. Set
`ANDROID_HOME` to an SDK with NDK r30 (`30.0.16248370`) installed, or set
`ANDROID_NDK_HOME` to the NDK directory.

```sh
./build.sh arm64-v8a
./build.sh armeabi-v7a
./build.sh x86_64
./package_aar.sh
```

The build pins the same Dawn revision as `dawn-apple` and `dawn-windows`.
Each build links a C++20 client and keeps the unstripped library in
`staging/<abi>/symbols/`. Packaging produces `dist/dawn-android.aar` and
`dist/dawn-android-jniLibs.zip`.

## Use

Copy the AAR into your app's `libs` directory. Enable Prefab and use the
NDK's shared C++ runtime in `build.gradle.kts`:

```kotlin
android {
    buildFeatures { prefab = true }
    defaultConfig {
        minSdk = 24
        externalNativeBuild {
            cmake { arguments += "-DANDROID_STL=c++_shared" }
        }
    }
}
dependencies { implementation(files("libs/dawn-android.aar")) }
```

```cmake
find_package(dawn REQUIRED CONFIG)
target_link_libraries(my_app PRIVATE dawn::webgpu_dawn)
```

Include `<webgpu/webgpu.h>` or `<webgpu/webgpu_cpp.h>`. Alternatively use
the ZIP's `include/` and `jniLibs/` directly. The app must package a
matching `libc++_shared.so` for each ABI.

## Releases

Pushes and pull requests build artifacts only. To publish, run **Dawn Android**
manually with a major.minor version such as `1.0`. The workflow appends the
run number, attaches both archives to a GitHub release and writes
`space.celestia:dawn-android:<version>@aar` to `gh-pages`. Configure GitHub
Pages to serve that branch at `https://celestiamobile.github.io/dawn-android/`.
