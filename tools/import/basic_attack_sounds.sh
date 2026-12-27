#!/bin/bash
# ONLY=koishi/ makes just those.
# Sounds of the basic attacks, layered from recordings the game already has. mk <name> <secs> <tail filter> <file|pitch|db|delay ms|filter>...
cd "$(dirname "$0")/../../assets/audio"
mk(){ [[ $1 == ${ONLY:-}* ]] || return 0; local n=$1 secs=$2 tail=$3; shift 3; local in=() g="" m="" i=0
 for l in "$@"; do IFS='|' read f p d w x <<<"$l"; [[ $f == */* ]] || f=common/$f; in+=(-i $f.ogg)
  g+="[$i:a]aresample=44100,aformat=channel_layouts=mono,asetrate=44100*$p,aresample=44100,${x:-anull},volume=${d}dB,adelay=$w,apad=whole_dur=$secs[a$i];"; m+="[a$i]"; i=$((i+1)); done
 timeout 20 ffmpeg -v error -y "${in[@]}" -filter_complex "$g${m}amix=inputs=$i:normalize=0:duration=longest,$tail,alimiter=limit=0.8:level=0,atrim=0:$secs,afade=t=out:st=$(awk "BEGIN{print $secs*0.7}"):d=$(awk "BEGIN{print $secs*0.3}")[o]" -map "[o]" -ar 44100 -c:a libvorbis -q:a 5 sfx/$n.ogg </dev/null
 echo "$n $(ffmpeg -hide_banner -i sfx/$n.ogg -af volumedetect -f null - 2>&1 </dev/null | grep -E 'mean_v|max_v' | sed 's/.*] //' | tr '\n' ' ')"; }
LOW="lowpass=f=260,volume=6dB"; HI="highpass=f=900"; ROOM="aecho=0.9:0.6:38|71|113:0.28|0.18|0.1"
# Miku: one clean note, and a wet vegetable.
mk miku/tone_1 0.55 "volume=2dB" "sfx/miku/note_1|1|0|0"
mk miku/leek_1 0.32 "volume=3dB" "sfx/flowery/slap_1|1.25|0|0" "punch_1|1.5|-5|0|$HI" "splash_1|1.8|-10|6|$HI"
mk miku/leek_2 0.32 "volume=3dB" "sfx/flowery/slap_2|1.35|0|0" "punch_2|1.4|-5|0|$HI" "splash_1|2.0|-10|8|$HI"
# AE86: sheet metal, and tyres.
mk ae86/bump_1 0.5 "volume=3dB" "metal_hit_1|0.6|0|0" "door_slam_1|0.9|0|0" "punch_heavy_1|0.7|0|4|$LOW"
mk ae86/bump_2 0.5 "volume=3dB" "metal_hit_3|0.55|0|0" "door_slam_1|0.8|0|3" "punch_heavy_2|0.7|0|4|$LOW"
mk ae86/skid_1 0.62 "volume=2dB" "sfx/ae86/slip_1|0.7|-3|0" "sfx/ae86/slip_1|0.78|-3|140" "sfx/ae86/slip_1|0.72|-4|280" "sfx/ae86/slip_1|0.62|-6|410" "whoosh_1|0.5|-4|60"
mk ae86/sideswipe_1 0.8 "volume=3dB" "sfx/ae86/crash_1|1.2|-4|0" "metal_hit_2|0.5|0|0" "punch_heavy_1|0.6|0|2|$LOW"
# Cyborg: the fist lands, then the piston goes off.
mk cyborg/press_1 0.3 "volume=3dB" "metal_hit_2|1.1|-3|0" "punch_1|0.8|0|0" "sfx/steve/place_1|0.7|-3|10"
mk cyborg/press_2 0.3 "volume=3dB" "metal_hit_4|1.0|-3|0" "punch_2|0.8|0|0" "sfx/steve/place_1|0.6|-3|10"
mk cyborg/fire_1 0.7 "volume=3dB" "sfx/steve/piston_1|1.3|0|0" "launcher_1|0.8|-3|0" "punch_heavy_1|0.65|1|4" "metal_hit_1|0.7|-4|8" "sfx/yani/smoke_1|2.2|-10|40|$HI"
mk cyborg/fire_2 0.7 "volume=3dB" "sfx/steve/piston_1|1.2|0|0" "launcher_1|0.72|-3|0" "punch_heavy_2|0.65|1|4" "metal_hit_3|0.7|-4|8" "sfx/yani/smoke_1|2.0|-10|40|$HI"
# Dedede: a barrel on a stick.
mk dedede/heave_1 0.8 "volume=4dB" "whoosh_2|0.5|0|0" "whoosh_1|0.55|-1|180" "dash_1|0.5|-6|60|lowpass=f=700"
mk dedede/whack_1 0.7 "volume=3dB" "sfx/dedede/hammer_1|0.9|1|0" "punch_heavy_1|0.7|0|0" "sfx/tung_sahur/bonk_1|0.6|0|3"
mk dedede/whack_2 0.7 "volume=3dB" "sfx/dedede/hammer_1|0.82|1|0" "punch_heavy_2|0.7|0|0" "sfx/tung_sahur/bonk_2|0.6|0|3"
mk dedede/pound_1 0.95 "volume=3dB,$ROOM" "slam_1|0.6|1|0" "sfx/tung_sahur/bonk_1|0.45|0|4" "smash_1|0.7|-3|8" "land_2|0.5|0|0|$LOW"
# Epic gamer: soft hands, no breath.
mk epic_gamer/slap_1 0.34 "volume=3dB" "sfx/flowery/slap_1|0.8|0|0" "land_1|1.1|-3|6" "punch_1|0.7|-4|0"
mk epic_gamer/slap_2 0.34 "volume=3dB" "sfx/flowery/slap_2|0.74|0|0" "land_2|1.1|-3|6" "punch_2|0.7|-4|0"
mk epic_gamer/slap_3 0.34 "volume=3dB" "sfx/flowery/slap_3|0.86|0|0" "land_1|1.2|-3|6" "punch_3|0.66|-4|0"
mk epic_gamer/wheeze_1 0.75 "highpass=f=350,lowpass=f=2600,volume=6dB" "whoosh_1|0.42|0|0" "whoosh_2|0.36|2|330" "sfx/yani/smoke_1|0.8|-12|0"
# Flandre: nails through a toy, a little crystal in it.
mk flandre/rip_1 0.3 "volume=3dB" "paper_1|1.9|0|0|atrim=0.12,asetpts=PTS-STARTPTS" "sfx/koishi/knife_1|0.8|0|0" "punch_1|1.1|-3|0"
mk flandre/rip_2 0.3 "volume=3dB" "paper_1|2.2|0|0|atrim=0.1,asetpts=PTS-STARTPTS" "sfx/koishi/knife_2|0.8|0|0" "punch_2|1.1|-3|0"
mk flandre/shred_1 0.8 "volume=3dB" "paper_1|1.2|1|0|atrim=0.18,asetpts=PTS-STARTPTS" "sfx/flandre/sword_1|0.8|0|0" "sfx/flandre/crystal_1|0.7|-3|20" "punch_heavy_1|0.8|0|0" "glass_1|0.8|-3|30"
mk flandre/swipe_1 0.3 "volume=3dB" "whoosh_1|1.5|0|0" "sfx/flandre/sparkle_1|1.6|-14|0"
# Flowery: low leg, high leg.
mk flowery/sweep_1 0.5 "volume=3dB" "sfx/flowery/petal_swing_1|0.8|0|0" "whoosh_2|0.8|-3|30" "paper_1|1.5|-12|0"
mk flowery/stamp_1 0.75 "volume=3dB" "sfx/flowery/heel_1|0.85|0|0" "slam_2|0.8|-3|3" "sfx/koishi/petals_1|1.1|-8|10"
# Freddy: servos, and a live microphone against a skull.
mk freddy_fazbear/servo_1 0.42 "volume=4dB" "sfx/steve/place_1|0.8|-2|0" "sfx/steve/place_1|0.86|-2|85" "sfx/steve/place_1|0.92|-2|170" "sfx/steve/place_1|1.0|-2|255" "sfx/steve/piston_1|1.9|-10|0|$HI"
mk freddy_fazbear/mic_1 0.85 "volume=3dB,$ROOM" "metal_hit_4|0.6|0|0" "punch_heavy_1|0.7|2|0" "sfx/freddy_fazbear/bite_1|0.7|-3|0" "sfx/miku/glitch_1|1.8|-15|30|bandpass=f=2400:w=500"
mk freddy_fazbear/mic_2 0.85 "volume=3dB,$ROOM" "metal_hit_2|0.55|0|0" "punch_heavy_2|0.7|2|0" "sfx/freddy_fazbear/bite_1|0.62|-3|0" "sfx/miku/glitch_1|2.1|-15|30|bandpass=f=2800:w=500"
# Harambe: a child on a rubber band.
mk harambe/lasso_1 0.95 "volume=5dB" "whoosh_1|0.6|-3|0" "whoosh_2|0.68|-1|190" "whoosh_1|0.74|0|380" "whoosh_2|0.8|0|560"
mk harambe/thwap_1 0.5 "volume=3dB" "punch_heavy_1|0.85|0|0" "sfx/flowery/slap_1|0.7|0|0" "sfx/expand_dong/boing_1|1.5|-9|20"
mk harambe/thwap_2 0.5 "volume=3dB" "punch_heavy_2|0.85|0|0" "sfx/flowery/slap_2|0.7|0|0" "sfx/expand_dong/boing_1|1.7|-9|20"
# Koishi: in and out before anybody notices.
mk koishi/prick_1 0.22 "volume=3dB" "sfx/koishi/knife_1|1.2|0|0" "punch_1|1.5|-7|0"
mk koishi/prick_2 0.22 "volume=3dB" "sfx/koishi/knife_2|1.25|1|0" "punch_2|1.5|-7|0"
mk koishi/twirl_1 0.5 "volume=3dB" "whoosh_1|1.1|-1|0" "sfx/koishi/petals_1|1.3|-8|0"
# Rat chef: the pan as a dinner bell.
mk rat_chef/ding_1 0.3 "volume=5dB" "sfx/rat_chef/pan_1|1.45|1|0" "punch_1|1.1|-3|0"
mk rat_chef/ding_2 0.3 "volume=5dB" "sfx/rat_chef/pan_1|1.6|1|0" "punch_2|1.1|-3|0"
mk rat_chef/toss_1 0.7 "volume=3dB" "sfx/rat_chef/pan_1|0.75|4|0" "punch_heavy_1|0.8|0|0" "sfx/rat_chef/flames_1|1.6|-13|20|$HI" "splash_1|1.5|-9|20"
# Suika: a weight on a chain, out and back.
mk suika/fling_1 0.6 "volume=3dB" "sfx/suika/chain_1|1.1|0|0" "whoosh_2|0.65|0|20"
mk suika/yank_1 0.5 "volume=3dB" "sfx/suika/chain_1|1.5|0|0|areverse" "whoosh_1|0.9|-3|40"
mk suika/clunk_1 0.55 "volume=3dB" "metal_hit_1|0.7|0|0" "punch_heavy_1|0.8|0|0" "sfx/suika/chain_1|1.4|-9|20"
mk suika/clunk_2 0.55 "volume=3dB" "metal_hit_3|0.65|0|0" "punch_heavy_2|0.8|0|0" "sfx/suika/chain_1|1.5|-9|20"
# Grand dad: six on the skull, and the seventh.
mk grand_dad/tok_1 0.24 "volume=3dB" "sfx/tung_sahur/tung_one_1|1.3|0|0"
mk grand_dad/knock_1 0.26 "volume=3dB" "sfx/grand_dad/bonk_1|1.5|-1|0" "punch_1|1.0|-4|0"
mk grand_dad/knock_2 0.26 "volume=3dB" "sfx/grand_dad/bonk_1|1.65|-1|0" "punch_2|1.0|-4|0"
mk grand_dad/seventh_1 0.9 "volume=3dB,$ROOM" "sfx/grand_dad/bonk_1|0.62|3|0" "sfx/tung_sahur/bonk_1|0.6|2|0" "punch_heavy_1|0.65|1|0" "slam_1|0.7|-3|6"
# Yani: paws, and what comes after paws.
mk yani/bap_1 0.22 "volume=3dB" "punch_1|1.35|0|0" "land_1|1.6|0|0"
mk yani/bap_2 0.22 "volume=3dB" "punch_2|1.3|0|0" "land_2|1.6|0|0"
mk yani/bap_3 0.22 "volume=3dB" "punch_3|1.4|0|0" "land_1|1.8|0|0"
mk yani/hiss_1 0.8 "volume=3dB" "sfx/yani/angry_meow_1|1.15|-2|0" "sfx/yani/smoke_1|1.8|-5|0|$HI"
# Zangief: two chalked hands shut like a door.
mk zangief/thunder_1 0.9 "volume=4dB,$ROOM" "sfx/zangief/clap_1|0.8|2|0" "punch_1|1.6|2|0|$HI" "punch_heavy_1|0.65|1|2" "door_slam_1|0.7|-4|5|$LOW"
mk zangief/thunder_2 0.9 "volume=4dB,$ROOM" "sfx/zangief/clap_1|0.74|2|0" "punch_3|1.5|2|0|$HI" "punch_heavy_2|0.62|1|2" "door_slam_1|0.65|-4|5|$LOW"
# Grand Dad's bowling: it leaves the hand, it rolls, it meets somebody.
mk grand_dad/drop_1 0.4 "volume=3dB" "land_2|0.7|0|0" "sfx/tung_sahur/bonk_1|0.7|-6|4" "whoosh_1|0.8|-6|0"
mk grand_dad/roll_1 2.6 "lowpass=f=700,volume=7dB" "land_1|0.5|-3|0" "land_2|0.45|-3|190" "land_1|0.48|-4|400" "land_2|0.5|-4|620" "land_1|0.46|-5|860" "land_2|0.44|-6|1110" "land_1|0.45|-7|1380" "land_2|0.42|-9|1680" "whoosh_1|0.2|-4|0" "whoosh_2|0.2|-6|700"
mk grand_dad/pin_1 0.45 "volume=3dB" "sfx/tung_sahur/bonk_1|1.5|0|0" "sfx/tung_sahur/bonk_2|1.9|-3|35" "sfx/tung_sahur/bonk_1|2.2|-6|80" "punch_heavy_1|0.8|-1|0"
mk grand_dad/pin_2 0.45 "volume=3dB" "sfx/tung_sahur/bonk_2|1.4|0|0" "sfx/tung_sahur/bonk_1|2.0|-3|30" "sfx/tung_sahur/bonk_2|2.3|-6|90" "punch_heavy_2|0.8|-1|0"
