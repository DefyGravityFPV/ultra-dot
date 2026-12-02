# EdgeTX firmware experiment

The [TX-15 refresh patch](tx15-fast-lua-v2.12.6.patch) modifies the standalone Lua window and GUI task from [EdgeTX v2.12.6](https://github.com/EdgeTX/edgetx/tree/v2.12.6). The Ultra Dot project added the opt-in GUI and display timing changes in November 2026.

The EdgeTX source is copyright EdgeTX and its contributors. Preserve the upstream file notices when applying the patch. The patch and its EdgeTX-derived portions use the GNU GPL version 2 or later, as specified by the upstream source headers. [GNU GPL version 2](COPYING)

## Build the TX-15 experiment

Use the upstream EdgeTX build dependencies for the platform. The firmware build was verified with CMake, Ninja, Python with the EdgeTX generator dependencies, and GNU Arm Embedded 14.2.Rel1. The Linux simulator was built with GCC, Qt 6 and SDL2. Set `ARM_GCC_BIN` to the Arm toolchain's `bin` directory before building firmware. Run these commands from the Ultra Dot checkout in a POSIX shell.

```sh
repo=$PWD
src="$repo/.build/edgetx-v2.12.6"
git clone --branch v2.12.6 --recurse-submodules https://github.com/EdgeTX/edgetx.git "$src"
git -C "$src" apply "$repo/tools/firmware/tx15-fast-lua-v2.12.6.patch"
```

Build the TX-15 UF2 in a separate output folder. The prefix maps keep local checkout paths out of firmware diagnostic strings.

```sh
arm="$repo/.build/edgetx-arm-tx15"
path_map="$repo/.build/ultra-dot-path-map.cmake"
cat > "$path_map" <<'CMAKE'
add_compile_options("-ffile-prefix-map=${CMAKE_SOURCE_DIR}=edgetx-source")
add_compile_options("-ffile-prefix-map=${CMAKE_BINARY_DIR}=edgetx-build")
CMAKE
EDGETX_VERSION_SUFFIX=ultra-dot-fast-40 cmake -S "$src" -B "$arm" -G Ninja \
  -DPCB=TX15 -DEdgeTX_SUPERBUILD=OFF -DNATIVE_BUILD=OFF \
  -DCMAKE_BUILD_TYPE=Release -DCMAKE_TOOLCHAIN_FILE="$src/cmake/toolchain/arm-none-eabi.cmake" \
  -DARM_TOOLCHAIN_DIR="$ARM_GCC_BIN" -DCMAKE_PROJECT_TOP_LEVEL_INCLUDES="$path_map"
cmake --build "$arm" --target firmware-size --parallel 8
```

To build the native simulator plugin on Linux or WSL, use its own build directory.

```sh
sim="$repo/.build/edgetx-native-wsl"
EDGETX_VERSION_PREFIX=experimental EDGETX_VERSION_SUFFIX=ultra-dot cmake -S "$src" -B "$sim" -G Ninja \
  -DPCB=TX15 -DTRANSLATIONS=EN -DEdgeTX_SUPERBUILD=OFF -DNATIVE_BUILD=ON \
  -DCMAKE_TOOLCHAIN_FILE="$src/cmake/toolchain/native.cmake" -DCMAKE_BUILD_TYPE=Release \
  -DCMAKE_POLICY_VERSION_MINIMUM=3.5
cmake --build "$sim" --target libsimulator --parallel 8
```

Run the [headless TX-15 test](../native-tx15/linux/README.md) against the resulting plugin. The verified 0.2.0 opening run measured 39.99 changed frames per second. The same patch compiled to a TX-15 UF2 with GNU Arm Embedded 14.2.Rel1. The simulator measurement qualifies the software cadence. Physical screen timing and RF bench behavior still need a handset test.
