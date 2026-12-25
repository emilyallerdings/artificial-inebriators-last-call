#!/bin/bash
# bash src_art/fighters_b/fight.sh <script.py> [quick|nopreview]: build one fighter with the shared toonkit.
D=$(cd "$(dirname "$0")" && pwd -W); S=$1; shift
export TOON_OUT="${TOON_OUT:-C:/Users/ericl/AppData/Local/Temp/claude/s/913938232162/scratchpad/models_b}"
timeout 900 bash /c/Games/last-call-swarm/heavy.sh timeout 280 /c/Games/_devtools/blender-5.3.1-windows-x64/blender.exe -b --factory-startup --python-exit-code 3 -P "$D/$S" -- "$@" 2>&1 | grep -E "joined|baked|EXPORTED|PREVIEW|NODE|Error|error|File|Trace|assert" | tail -30
