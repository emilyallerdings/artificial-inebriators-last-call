#!/bin/bash
# bash src_art/fighters_b/run.sh <script.py> [names...]: build models and write the preview pictures.
D=$(cd "$(dirname "$0")" && pwd -W); S=$1; shift
timeout 900 bash /c/Games/last-call-swarm/heavy.sh timeout 280 /c/Games/_devtools/blender-5.3.1-windows-x64/blender.exe -b --factory-startup --python-exit-code 3 -P "$D/$S" -- "$@" 2>&1 | grep -E "WEAPON|FIGHTER|PREVIEW|NODE|Error|error|File|line|Trace" | grep -v "INFO" | tail -40
