#!/bin/bash
# tools/check/showcase.sh <map> <outdir> [camera x,y,z,tx,ty,tz]
G=${GODOT:-/c/Programs/Godot_v4.7.2-stable_win64.exe/Godot_v4.7.2-stable_win64_console.exe}
cd "$(dirname "$0")/../.."; mkdir -p "$2"
timeout 60 "$G" --path . --resolution 1920x1080 --windowed -- --windowed --showcase --map=$1 --out="$(cygpath -m "$2")" ${3:+--cam=$3} 2>&1 | grep -E "ERROR|at:|SHOT" | sort -u | head -20
