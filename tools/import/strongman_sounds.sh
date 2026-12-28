#!/bin/bash
echo "The sounds this made were replaced by real recordings on 2026-12-28 (docs/CREDITS.md); running it would bring the old ones back. Kept to look up how they were made."; exit 1
# Layers the game's own recordings into wrestling sounds. mk <name> <secs> <tail filter> <file|pitch|db|delay ms|filter>...
cd /c/Games/artificial-inebriators-last-call/assets/audio; O=sfx/zangief
mk(){ local n=$1 secs=$2 tail=$3; shift 3; local in=() g="" m="" i=0
 for l in "$@"; do IFS='|' read f p d w x <<<"$l"; in+=(-i common/$f.ogg)
  g+="[$i:a]aresample=44100,aformat=channel_layouts=mono,asetrate=44100*$p,aresample=44100,${x:-anull},volume=${d}dB,adelay=$w[a$i];"; m+="[a$i]"; i=$((i+1)); done
 ffmpeg -v error -y "${in[@]}" -filter_complex "$g${m}amix=inputs=$i:normalize=0:duration=longest,$tail,alimiter=limit=0.8:level=0,apad,atrim=0:$secs,afade=t=out:st=$(awk "BEGIN{print $secs*0.75}"):d=$(awk "BEGIN{print $secs*0.25}")[o]" -map "[o]" -ar 44100 -c:a libvorbis -q:a 5 $O/$n.ogg
 echo "$n $(ffmpeg -hide_banner -i $O/$n.ogg -af volumedetect -f null - 2>&1 | grep -E 'mean_v|max_v' | sed 's/.*] //' | tr '\n' ' ')"; }
LOW="lowpass=f=260,volume=6dB"; HI="highpass=f=900"
ROOM="aecho=0.9:0.6:38|71|113:0.28|0.18|0.1"
mk jab_1 0.42 "volume=3dB" "punch_heavy_1|0.82|0|0" "punch_1|1.25|-2|0|$HI" "slam_2|0.6|-1|4|$LOW"
mk jab_2 0.42 "volume=3dB" "punch_heavy_2|0.78|0|0" "punch_2|1.2|-2|0|$HI" "land_1|0.6|0|4|$LOW"
mk jab_3 0.42 "volume=3dB" "punch_heavy_1|0.72|0|0" "punch_3|1.3|-2|0|$HI" "slam_1|0.62|-1|6|$LOW"
mk chop_1 0.7 "volume=4dB,$ROOM" "punch_1|1.7|3|0|$HI" "punch_3|1.45|1|9|$HI" "punch_heavy_2|0.7|1|6" "door_slam_1|0.8|-5|8|$LOW"
mk chop_2 0.7 "volume=4dB,$ROOM" "punch_2|1.65|3|0|$HI" "punch_1|1.4|1|11|$HI" "punch_heavy_1|0.68|1|6" "door_slam_1|0.72|-5|8|$LOW"
mk arm_1 0.4 "volume=3dB" "punch_2|0.8|1|0" "punch_heavy_2|0.95|-1|3" "punch_1|1.5|-5|0|$HI"
mk arm_2 0.4 "volume=3dB" "punch_3|0.78|1|0" "punch_heavy_1|0.98|-1|3" "punch_2|1.45|-5|0|$HI"
mk arm_3 0.4 "volume=3dB" "punch_1|0.74|1|0" "punch_heavy_2|0.88|-1|3" "punch_3|1.6|-5|0|$HI"
mk knockout_1 0.95 "volume=4dB,$ROOM" "punch_heavy_1|0.62|2|0" "punch_3|1.1|1|0|$HI" "smash_1|0.7|-1|10" "wall_splat_2|0.65|-3|14"
mk cyclone_1 1.35 "volume=5dB,tremolo=f=6.5:d=0.35" "whoosh_2|0.55|-4|0" "whoosh_1|0.66|-3|170" "whoosh_2|0.7|-2|320" "whoosh_1|0.74|-1|470" "whoosh_2|0.8|0|610" "whoosh_1|0.78|0|750" "whoosh_2|0.62|0|890"
mk swing_1 0.5 "volume=4dB" "whoosh_1|0.72|0|0" "dash_1|0.6|-6|0|lowpass=f=900"
mk swing_2 0.55 "volume=4dB" "whoosh_2|0.76|0|0" "dash_2|0.6|-6|0|lowpass=f=900"
mk clap_1 0.45 "volume=12dB,aecho=0.9:0.5:29|61:0.25|0.12" "punch_1|1.9|2|0|highpass=f=700" "punch_2|1.7|1|7|highpass=f=700" "land_2|1.1|-6|4"
mk clinch_1 0.55 "volume=4dB" "grab_1|0.7|1|0" "punch_3|0.7|0|12|lowpass=f=1500" "land_1|0.7|-2|20"
mk crunch_1 1.3 "volume=4dB,$ROOM" "slam_1|0.55|2|0" "wall_splat_1|0.62|0|6" "punch_heavy_1|0.55|2|0" "punch_2|1.2|0|0|$HI" "door_slam_1|0.5|-3|25" "smash_2|0.8|-4|60"
mk flat_1 0.95 "volume=4dB,$ROOM" "punch_1|1.15|3|0|highpass=f=500" "punch_3|1.0|2|14|highpass=f=500" "slam_2|0.55|2|3" "land_2|0.55|1|10" "door_slam_1|0.6|-3|15"
mk palm_1 0.7 "volume=4dB,aecho=0.9:0.5:33|67:0.22|0.12" "punch_3|1.35|2|0|$HI" "punch_heavy_1|0.86|2|3" "whoosh_1|0.6|-6|20"
mk leap_1 0.6 "volume=3dB" "launch_1|0.7|-3|0|lowpass=f=1200" "land_1|0.7|0|0" "whoosh_2|0.7|0|30"
mk bell_1 3.0 "volume=2dB" "bell_1|1.5|0|0" "bell_1|1.5|0|210" "bell_1|1.5|1|420"
