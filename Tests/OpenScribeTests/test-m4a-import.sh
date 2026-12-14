#!/bin/bash
set -eu
cd "$(dirname "$0")"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
app="$tmp/Test.app/Contents"
mkdir -p "$app/MacOS" "$app/Resources/bin"
ffmpeg=${FFMPEG:-$(command -v ffmpeg)}
ln -s "$ffmpeg" "$app/Resources/bin/ffmpeg"
clang++ -std=c++20 -fobjc-arc m4a-import.mm -framework Foundation -framework AudioToolbox \
    -framework AudioUnit -framework CoreAudio -o "$app/MacOS/Test"
"$ffmpeg" -v error -f lavfi -i sine=frequency=440:sample_rate=22050:duration=4 \
    -c:a aac -movflags +dash+delay_moov "$tmp/fragmented.m4a"
"$app/MacOS/Test" "$tmp/fragmented.m4a" 4
"$ffmpeg" -v error -i "$tmp/fragmented.m4a" -c copy "$tmp/regular.m4a"
"$app/MacOS/Test" "$tmp/regular.m4a" 4
if [ "$#" -eq 2 ]; then
    "$app/MacOS/Test" "$1" "$2"
fi
