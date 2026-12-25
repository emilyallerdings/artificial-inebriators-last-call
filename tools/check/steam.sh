#!/bin/bash
# Steam starts as app 480 and a table can be opened (needs Steam running): tools/check/steam.sh
G=${GODOT:-/c/Programs/Godot_v4.7.2-stable_win64.exe/Godot_v4.7.2-stable_win64_console.exe}
cd "$(dirname "$0")/../.."
timeout 40 "$G" --headless --path . -- --steam 2>&1 | grep -vE "^\s*$|Godot Engine|Steam ID"
