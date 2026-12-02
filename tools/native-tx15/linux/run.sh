#!/usr/bin/env bash
set -euo pipefail

here=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
tools=$(cd -- "$here/.." && pwd)
repo=$(cd -- "$tools/../.." && pwd)

source_path=$(realpath -e -- "${1:?Pass the EdgeTX source checkout used to build the simulator}")
simulator=$(realpath -e -- "${2:?Pass libedgetx-tx15-simulator.so from that build}")
scenario=${3:-game}
mode=${4:-fast}
output_root=${5:-"$repo/.build/native-tx15-linux"}

case "$scenario:$mode" in
    game:fast|game:stock|cadence:fast|cadence:stock|cadence:rf-on|lifecycle:fast) ;;
    *) printf 'Unknown scenario/mode: %s %s\n' "$scenario" "$mode" >&2; exit 2 ;;
esac

mkdir -p -- "$output_root"
run_dir=$(mktemp -d "$(realpath -e -- "$output_root")/$scenario-$mode.XXXXXX")
card="$run_dir/sd"
mkdir -p "$card"/{RADIO,MODELS,THEMES,WIDGETS,SCRIPTS/TOOLS}
cp "$tools/fixtures/radio.yml" "$card/RADIO/radio.yml"
cp "$tools/fixtures/model.yml" "$card/MODELS/model1.yml"
printf '2.12.3\n' > "$card/edgetx.sdcard.version"

stage_cadence() {
    local name=$1 result=$2 opt_in=$3
    sed -e "s@/SCRIPTS/cadence.txt@/SCRIPTS/$result@" \
        -e "s@return { run = run }@return { run = run, fastRefresh = $opt_in }@" \
        "$tools/cadence.lua" > "$card/SCRIPTS/TOOLS/$name.lua"
}

case "$scenario" in
    game)
        game_source="$repo/SCRIPTS/TOOLS/Ultra Dot.lua"
        game_staged="$card/SCRIPTS/TOOLS/Ultra Dot.lua"
        if [[ $mode == fast ]]; then
            cp "$game_source" "$game_staged"
        else
            sed 's/, fastRefresh = true//' "$game_source" > "$game_staged"
        fi
        cp -a "$repo/SCRIPTS/UltraDot" "$card/SCRIPTS/"
        ;;
    cadence)
        if [[ $mode == stock ]]; then opt_in=false; else opt_in=true; fi
        stage_cadence Cadence cadence.txt "$opt_in"
        if [[ $mode == rf-on ]]; then
            printf '\nmoduleData:\n   1:\n      type: TYPE_CROSSFIRE\n' >> "$card/MODELS/model1.yml"
        fi
        ;;
    lifecycle)
        stage_cadence A-CadenceFast cadence-fast.txt true
        stage_cadence B-CadenceStock cadence-stock.txt false
        ;;
esac

printf 'Headless files: %s\n' "$run_dir"
qt_moc=${QT_MOC:-"$(qtpaths6 --query QT_INSTALL_LIBEXECS)/moc"}
"$qt_moc" "$here/NativeTx15.cpp" -o "$run_dir/native.moc"
read -r -a qt_flags <<< "$(pkg-config --cflags --libs Qt6Core Qt6SerialPort sdl2)"
g++ -std=c++17 -O2 -I"$source_path/companion/src" -I"$run_dir" \
    "$here/NativeTx15.cpp" -o "$run_dir/native" "${qt_flags[@]}"

SDL_AUDIODRIVER=dummy timeout --foreground 45s "$run_dir/native" "$simulator" "$card" "$run_dir" "$scenario"
find "$card/SCRIPTS" -maxdepth 1 -type f -name 'cadence*.txt' -print -exec cat {} \;
