#!/bin/bash
# Only the two of Koishi's hidden old moves are left: everybody else got real recordings on 2026-12-28 (see CREDITS.md).
# ONLY=koishi/ makes just those.
# Sounds of the basic attacks, layered from recordings the game already has. mk <name> <secs> <tail filter> <file|pitch|db|delay ms|filter>...
cd "$(dirname "$0")/../../assets/audio"
mk(){ [[ $1 == ${ONLY:-}* ]] || return 0; local n=$1 secs=$2 tail=$3; shift 3; local in=() g="" m="" i=0
 for l in "$@"; do IFS='|' read f p d w x <<<"$l"; [[ $f == */* ]] || f=common/$f; in+=(-i $f.ogg)
  g+="[$i:a]aresample=44100,aformat=channel_layouts=mono,asetrate=44100*$p,aresample=44100,${x:-anull},volume=${d}dB,adelay=$w,apad=whole_dur=$secs[a$i];"; m+="[a$i]"; i=$((i+1)); done
 timeout 20 ffmpeg -v error -y "${in[@]}" -filter_complex "$g${m}amix=inputs=$i:normalize=0:duration=longest,$tail,alimiter=limit=0.8:level=0,atrim=0:$secs,afade=t=out:st=$(awk "BEGIN{print $secs*0.7}"):d=$(awk "BEGIN{print $secs*0.3}")[o]" -map "[o]" -ar 44100 -c:a libvorbis -q:a 5 sfx/$n.ogg </dev/null
 echo "$n $(ffmpeg -hide_banner -i sfx/$n.ogg -af volumedetect -f null - 2>&1 </dev/null | grep -E 'mean_v|max_v' | sed 's/.*] //' | tr '\n' ' ')"; }
LOW="lowpass=f=260,volume=6dB"; HI="highpass=f=900"; ROOM="aecho=0.9:0.6:38|71|113:0.28|0.18|0.1"
# Koishi: in and out before anybody notices.
mk koishi/prick_1 0.22 "volume=3dB" "sfx/koishi/knife_1|1.2|0|0" "punch_1|1.5|-7|0"
mk koishi/prick_2 0.22 "volume=3dB" "sfx/koishi/knife_2|1.25|1|0" "punch_2|1.5|-7|0"
mk koishi/twirl_1 0.5 "volume=3dB" "whoosh_1|1.1|-1|0" "sfx/koishi/petals_1|1.3|-8|0"
