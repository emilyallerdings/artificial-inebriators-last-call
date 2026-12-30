#!/bin/bash
# Online matches between real copies of the game on this PC, played by bots, and what differs between them.  MORE="--fighters=ae86,miku" before it: who plays.
#   tools/check/net.sh plain    two machines with two people each, and two bots
#   tools/check/net.sh bad      three machines, two of them on a line with 80 ms delay each way and 5% loss
#   tools/check/net.sh leave    one of three machines disappears in the middle
#   tools/check/net.sh hostgone the host disappears in the middle
#   tools/check/net.sh late     one joins during the match and gets in afterwards; the other loads slowly
#   tools/check/net.sh build    somebody with another build is refused
#   tools/check/net.sh child    on Gorilla World somebody who isn't the host hits the child; compare the CHILD lines and KNOCKOUTS
#   tools/check/net.sh steal    somebody on the other machine is robbed of a knockout: the STOLEN lines have to be alike
#   tools/check/net.sh song     songs from the jukebox, one machine with a slow line (LAG=80 LOSS=3): how far apart everybody hears them
#   tools/check/net.sh rude     nonsense and lies from a client change nothing
G=${GODOT:-/c/Programs/Godot_v4.7.2-stable_win64.exe/Godot_v4.7.2-stable_win64_console.exe}
cd "$(dirname "$0")/../.." || exit 1
OUT=$(mktemp -d) || exit 1
PORT=$((25000 + RANDOM % 4000)); T=${T:-25}
one() { # id, arguments
  local id=$1; shift
  timeout ${LIMIT:-55} "$G" --headless --path . -- --net --local --nosteam --port=$PORT --out="$(cygpath -m "$OUT")" --id=$id --time=$T $MORE "$@" > "$OUT/$id.log" 2>&1 &
}
case "$1" in
  plain) one host --host --people=2 --bots=2; one b --join=127.0.0.1 --people=2 ;;
  bad) one host --host --people=1 --machines=3 --bots=3; one b --join=127.0.0.1 --people=2 --lag=80 --loss=5; one c --join=127.0.0.1 --lag=80 --loss=5 ;;
  leave) one host --host --machines=3 --bots=1; one b --join=127.0.0.1 --people=2 --leave=8; one c --join=127.0.0.1 ;;
  hostgone) one host --host --machines=2 --bots=1 --leave=6; one b --join=127.0.0.1 ;;
  late) T=14; one host --host --machines=2 --bots=2 --again; one b --join=127.0.0.1 --slow=4; one c --join=127.0.0.1 --wait=14 ;;
  build) LIMIT=15; one host --host --machines=3; one b --join=127.0.0.1 --fake_version=0.0.1-1-0 ;;
  child) T=46; LIMIT=100; LINES_MAX=60; one host --host --map=gorilla_world --bots=1 $LIVE; one b --join=127.0.0.1 --child ;; # LIVE=--live before it: without the cutscene
  steal) T=14; LINES_MAX=60; one host --host --bots=1 --steal; one b --join=127.0.0.1 ;;
  song) T=16; LINES_MAX=6; one host --host --machines=3 --song --bots=1; one b --join=127.0.0.1 --song; one c --join=127.0.0.1 --song --lag=${LAG:-80} --loss=${LOSS:-3} ;;
  rude) T=12; one host --host --machines=2 --idle; one b --join=127.0.0.1 --rude ;;
  *) sed -n 2,13p "$0"; exit 1 ;;
esac
wait
echo "logs in $OUT"
[ "$1" = song ] && python tools/check/song_apart.py "$(cygpath -m "$OUT")"
for f in "$OUT"/*.log; do echo "== $(basename "$f" .log)"; grep -vE "^\s*$|Godot Engine|^D3D12|^Vulkan" "$f" | awk '!s[$0]++' | head -${LINES_MAX:-25}; done
