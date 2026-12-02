#!/usr/bin/env bash
set -euo pipefail

if (( $# < 2 || $# > 8 )); then
    printf 'Usage: bash tools/playthrough/record.sh EDGETX_SOURCE SIMULATOR_SO [SEED] [PLAY_SECONDS] [OUTPUT_ROOT] [human|expert] [20|40] [MENU_LANGUAGE]\n' >&2
    exit 2
fi

here=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
repo=$(cd -- "$here/../.." && pwd)
source_path=$(realpath -e -- "$1")
simulator=$(realpath -e -- "$2")
seed=${3:-1013}
seconds=${4:-660}
output_root=${5:-"$repo/.build/playthrough"}
pilot_mode=${6:-human}
callback_hz=${7:-20}
menu_language=${8:-en}
case "$pilot_mode" in
    human) pilot="$here/human-pilot.lua" ;;
    expert) pilot="$here/pilot.lua" ;;
    *) printf 'Select the human or expert pilot.\n' >&2; exit 2 ;;
esac
if [[ $callback_hz != 20 && $callback_hz != 40 ]]; then
    printf 'Select 20 Hz stock cadence or 40 Hz fast refresh.\n' >&2
    exit 2
fi
if [[ ! $seed =~ ^(0|[1-9][0-9]{0,9})$ || ! $seconds =~ ^[1-9][0-9]{0,6}$ ]]; then
    printf 'Provide a nonnegative integer seed and a positive whole number of play seconds.\n' >&2
    exit 2
fi
if (( seed > 2147483647 || seconds * 100 + seed > 2147483647 )); then
    printf 'Seed and elapsed ticks must fit the EdgeTX Lua integer range.\n' >&2
    exit 2
fi
if [[ ! $menu_language =~ ^[a-z]{2}$ ]]; then
    printf 'Menu language must be a two-letter EdgeTX setting such as en, cn, or tw.\n' >&2
    exit 2
fi

encoder=${FFMPEG:-}
if [[ -z $encoder ]]; then
    encoder=$(command -v ffmpeg || command -v ffmpeg.exe) || {
        printf 'FFmpeg is required for the playthrough recording.\n' >&2
        exit 2
    }
fi
export FFMPEG=$encoder

game="$repo/SCRIPTS/TOOLS/Ultra Dot.lua"
if [[ $(tail -n 1 "$game" | tr -d '\r') != 'return { init = init, run = run, fastRefresh = true }' ]]; then
    printf 'The game entry point changed. Update the playthrough adapter before recording.\n' >&2
    exit 1
fi

mkdir -p -- "$output_root"
run_dir=$(mktemp -d "$(realpath -e -- "$output_root")/seed-$seed.XXXXXX")
card="$run_dir/sd"
fixtures="$repo/tools/native-tx15/fixtures"
mkdir -p "$card"/{RADIO,MODELS,THEMES,WIDGETS,SCRIPTS/TOOLS}
cp "$fixtures/radio.yml" "$card/RADIO/radio.yml"
printf '\nuiLanguage: "%s"\n' "$menu_language" >> "$card/RADIO/radio.yml"
cp "$fixtures/model.yml" "$card/MODELS/model1.yml"
cp -a "$repo/SCRIPTS/UltraDot" "$card/SCRIPTS/"
printf '2.12.3\n' > "$card/edgetx.sdcard.version"

{
    printf '%s\n' '-- TNS|0 Ultra Dot|TNE'
    printf 'local playthroughClock = %d\nlocal function getTime() return playthroughClock end\n' "$seed"
    sed '$d' "$game"
    # Keep the harness locals in a second function so the game can use Lua's full local budget.
    printf '\nreturn (function()\nlocal playthroughLimit, playthroughRate = %d, %d\n' "$((seconds * 100))" "$callback_hz"
    printf '\nlocal makePlaythroughPilot = (function()\n'
    cat "$pilot"
    printf '\nend)()\n'
    cat "$here/adapter.lua"
    printf '\nend)()\n'
} > "$card/SCRIPTS/TOOLS/Ultra Dot.lua"

{
    printf 'seed=%d\nplay_seconds=%d\n' "$seed" "$seconds"
    printf 'pilot=%s\ncallback_hz=%d\n' "$pilot_mode" "$callback_hz"
    printf 'menu_language=%s\n' "$menu_language"
    printf 'game_sha256=%s\n' "$(sha256sum < "$game" | cut -d ' ' -f 1)"
    printf 'pilot_sha256=%s\n' "$(sha256sum < "$pilot" | cut -d ' ' -f 1)"
    printf 'simulator_sha256=%s\n' "$(sha256sum < "$simulator" | cut -d ' ' -f 1)"
} > "$run_dir/recording.txt"

printf 'Recording directory: %s\n' "$run_dir"
ULTRA_DOT_CALLBACK_HZ="$callback_hz" bash "$here/run-native.sh" "$source_path" "$simulator" "$card" "$run_dir" "$((seconds + 30))"
result="$card/SCRIPTS/UltraDot-playthrough-done.txt"
if [[ ! -s $result ]]; then
    printf 'The simulator stopped without a completed game result in %s.\n' "$run_dir" >&2
    exit 1
fi
cat "$result" >> "$run_dir/recording.txt"
python3 "$here/align-audio.py" "$run_dir"

media_dir=$run_dir
if [[ $encoder == *.exe ]]; then media_dir=$(wslpath -w "$run_dir"); fi
"$encoder" -hide_banner -loglevel error -nostdin \
    -i "$media_dir/video-only.mkv" -i "$media_dir/audio.wav" \
    -map 0:v:0 -map 1:a:0 -c:v copy -c:a aac -b:a 128k -movflags +faststart \
    "$media_dir/Ultra-Dot-Playthrough.mp4"
cat "$run_dir/recording.txt"
printf 'Video with game audio: %s/Ultra-Dot-Playthrough.mp4\n' "$run_dir"
