#!/bin/bash
# Pictures of every menu, or of split screen: tools/check/menus.sh <outdir> [--only=title,lobby] [--views=2,3,4] [--map=id]
G=${GODOT:-/c/Programs/Godot_v4.7.2-stable_win64.exe/Godot_v4.7.2-stable_win64_console.exe}
cd "$(dirname "$0")/../.."; mkdir -p "$1"
timeout ${SECONDS_MAX:-60} "$G" --path . --resolution 1920x1080 --windowed -- --windowed --nosteam --shy --menus --out="$(cygpath -m "$1")" "${@:2}" 2>&1 | grep -vE "^\s*$|Godot Engine|^D3D12|^Vulkan" | awk '!s[$0]++' | head -${LINES_MAX:-40}
