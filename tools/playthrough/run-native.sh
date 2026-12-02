#!/usr/bin/env bash
set -euo pipefail

here=$(cd -- "$(dirname -- "$0")" && pwd)
source_path=$(realpath -e -- "${1:?Pass the EdgeTX source checkout used to build the simulator}")
simulator=$(realpath -e -- "${2:?Pass the built TX-15 simulator .so}")
card=$(realpath -e -- "${3:?Pass the fresh staged simulator SD directory}")
output=${4:?Pass the capture directory}
max_seconds=${5:-900}
if [[ ! "$max_seconds" =~ ^[0-9]{1,8}$ ]] || (( 10#$max_seconds < 5 || 10#$max_seconds > 2147483647 / 40 )); then
    printf 'Duration must fit the 40 FPS frame counter.\n' >&2
    exit 2
fi

mkdir -p -- "$output"
output=$(realpath -e -- "$output")
if [[ -e "$output/video-only.mkv" || -e "$output/audio-packets.bin" ]]; then
    printf 'Use a fresh capture directory.\n' >&2
    exit 2
fi
ffmpeg=$(command -v "${FFMPEG:-ffmpeg}" || { [[ -z "${FFMPEG:-}" ]] && command -v ffmpeg.exe; }) || {
    printf 'Install FFmpeg with the libx264 encoder, or pass its executable through FFMPEG.\n' >&2
    exit 2
}
ffmpeg_output="$output/video-only.mkv"
if [[ "$ffmpeg" = *.exe ]]; then
    ffmpeg_output=$(wslpath -w "$ffmpeg_output")
fi

native_build=$(mktemp -d "$output/native.XXXXXX")
qt_moc=${QT_MOC:-"$(qtpaths6 --query QT_INSTALL_LIBEXECS)/moc"}
"$qt_moc" "$here/NativePlaythrough.cpp" -o "$native_build/native-playthrough.moc"
read -r -a native_flags <<< "$(pkg-config --cflags --libs Qt6Core Qt6SerialPort sdl2)"
g++ -std=c++17 -O2 -I"$source_path/companion/src" -I"$native_build" \
    "$here/NativePlaythrough.cpp" -o "$native_build/native-playthrough" "${native_flags[@]}"
read -r -a sdl_flags <<< "$(pkg-config --cflags sdl2)"
cc -std=c11 -O2 -fPIC -shared "${sdl_flags[@]}" "$here/audio-tap.c" -ldl -o "$native_build/audio-tap.so"

(
    cd -- "$native_build"
    # The dynamic linker splits preload paths on spaces, so use a relative path.
    timeout --foreground "$((10#$max_seconds + 45))s" env \
        FFMPEG="$ffmpeg" ULTRA_DOT_FFMPEG_OUTPUT="$ffmpeg_output" \
        ULTRA_DOT_AUDIO_TAP="$output/audio-packets.bin" LD_PRELOAD=./audio-tap.so \
        ./native-playthrough "$simulator" "$card" "$output" "$max_seconds"
)
