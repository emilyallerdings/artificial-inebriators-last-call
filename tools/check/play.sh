#!/bin/bash
# Runs a bot match in a window and takes pictures: tools/check/play.sh <map> <seats> <frames> <outdir> [more args]
G=${GODOT:-/c/Programs/Godot_v4.7.2-stable_win64.exe/Godot_v4.7.2-stable_win64_console.exe}
cd "$(dirname "$0")/../.."; mkdir -p "$4"
timeout 60 "$G" --path . --resolution 1920x1080 --windowed -- --windowed --match --map=$1 --seats=$2 --shots=$3 --out="$(cygpath -m "$4")" "${@:5}" 2>&1 | grep -vE "^\s*$|Godot Engine|^D3D12|^Vulkan" | awk '!s[$0]++' | head -${LINES_MAX:-40}
