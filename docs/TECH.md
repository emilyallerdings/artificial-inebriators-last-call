# How the game is built

Godot 4.7.2, GDScript. Small on purpose: a fighter is one script, a map is one script, everything else is shared.

| Path | What |
|---|---|
| `src/core/` | `game.gd` (autoload Game: seats, rules, settings, roster and map lists), `sfx.gd` (autoload Sfx: all sound by event name; short .ogg are unpacked in the background before a match, because starting a packed one costs half a millisecond), `keep.gd` (autoload Keep: holds one material of every kind, or Godot rebuilds the shaders of every effect each time it is used; `Keep.file()` instead of `load()` for models that come and go in a match; `Keep.rehearse()` builds the fighters' shaders while the match loads and finds them by itself, but only if their text is a constant of the script, not written inside a function), `pad.gd` (one person's controls), `intent.gd` (what a brain wants), `type.gd` (fonts) |
| `src/fighter/` | `fighter_def.gd` (base of a fighter script), `fighter.gd` (movement, states, being hit), `move.gd` + `cast.gd` (attacks), `body.gd` + `poser.gd` + `clip.gd` (looks and posed animation) |
| `src/arena/` | `arena.gd` (match rules, hits, knockouts, drinks, messages between machines), `arena_map.gd` (map base and building kit), `shot.gd`, `thing.gd`, `loose_prop.gd`, `jump_pad.gd` |
| `src/view/` | `view.gd` (camera per person), `hud.gd` |
| `src/ai/bot.gd` | Computer players: they fill in the same Intent a pad does. How each fighter should be played stands in the fighter's own script: `habits(f, b)` fills in what the bot likes right now (`keep` its distance, `want` and `from` for each button, `go`, `look`, `hold`), `answer()` what it does about an attack it sees coming instead of dodging, `fancies()` whom it goes for. All optional; Straight Edge bots don't use them. `tools/check/bots.tscn` plays matches and prints how they did it, `--plain=1` lets a seat play without |
| `src/fx/fx.gd` | Shared effects |
| `src/roster/<id>.gd` | One fighter each |
| `src/maps/<id>.gd` | One map each |
| `src/ui/`, `src/net/`, `src/update/` | Menus, online, updater |
| `tools/check/` | `play.sh` (bot match with pictures), `showcase.sh` (posed picture), `match_check.gd` |

## A fighter
Copy the way `src/roster/jotaro.gd` does it. `extends FighterDef`, fill in fields in `setup()`: name, tagline, role, weight, color, height,
radius, speed, stance, gait, `attack` (array of Moves, the string), `special`, `trick`, `ult`. `dress(f, body)` puts weapons in hands
(`body.attach("knife")`, `"gun"` hold for firearms).

A **Move** is a timeline: `Move.new("Name", "One plain sentence.").time(length, cancel_after).with({...}).at(t, func(c: Cast): ...)`,
plus `.during(from, to, func(c, dt))`, `.every(from, step, count, func(c, i))`, `.after(func(c))`. Fields: see `move.gd`. Set `reach`
(and `reach_min`) honestly, bots use it. `icon` is one to five letters or a symbol that exists in Barlow Condensed.

The **Cast** `c` is the toolbox: `melee`, `blast`, `line`, `shoot`, `thing`, `dash`, `hop`, `lunge`, `sound`, `voice`, `fx()`, `aim()`, `flat()`,
`c.f` (the fighter), `c.target`, `c.arena`, `c.rng`, `c.data`, `c.charge`. Hit fields are listed in `cast.gd`.

**Aiming.** The reticle is the middle of a camera over the right shoulder, not the line `aim()` from the head or the hand. Whatever flies or reaches far has to go
from where it comes out to `c.arena.aim_point(c.f, how_far_it_gets, how_fast_it_flies)`: the first person, thing or wall under the reticle. `shoot` without a `dir`
does that by itself, and works out the arc if there is `gravity` (a fan: `turn`, in degrees). `Kit.aim_floor(c, far)`: the floor there. `c.level()`: for what rolls along the floor.
`arena.steer(f, at)`: for what is steered. `arena.sight(f)`: the line itself. `c.aim()` and `c.flat()` are for blows and dashes. The PKer still aims from his head (`Arena.HEAD_LINE`).
Check: `tools/check/crosshair.tscn` (every move of everybody; run a new fighter through it with `--who=id --ults`).

**How well bots aim.** `miss` in `Bot.BRAINS` (degrees their aim wanders, per level) goes into where they look, so every move that uses the reticle has it. A move that goes straight for `c.target` when a bot
plays has to go through `f.bot.astray(from, at)`. `tools/check/aim.tscn -- --nosteam --level=3` counts how often they hit.
**What they notice, and when.** `react` in `BRAINS` is their reaction time. Never read what an opponent does straight from the fighter in `habits`: ask `b.at(v)` (where it thinks they are), `b.seen(v)`, `b.busy(v)`,
`b.faces(v)`, `b.near`, `b.far`. `strafe` and `close` are how well they move with and against shooters. `tools/check/wits.tscn -- --nosteam --level=3` measures all three.

Rules that keep online play right:
- **Every machine runs every timeline.** `melee/blast/line/hit` only count on the owner's machine by themselves, so call them normally and don't
  put anything visible inside `if c.mine()`. `melee()` returns who was hit **only on the owner's machine**: effects on the victim
  go into the hit (`buff`, `hold`, `tag` + `on_hit`), which is sent to everybody.
- Random numbers that matter come from `c.rng`, never `randf()`.
- What a fighter remembers goes into `f.mem` (cleared on respawn), never into the def, which everybody playing that fighter shares.
  Nodes made in `dress()` go in `f.set_meta()`.
- `c.f.buff(id, secs, fields)` from a timeline runs on every machine, so it just works.
- Moving other people only through hits (knock, `dir`, `hold`). Never set another fighter's position.
- Guest fighters are themed on their source. They build on `src/roster/parts/guest.gd`: move shapes in `guest_arts.gd` (on top of `arts.gd`), objects made of shapes in `props.gd`. A shot can fly as any object: `{"made": Props.pizza}`.
- What a fighter says when picked in the character select: `src/ui/quotes.gd` (`voice/<id>/pick` plus chosen other lines; a new fighter needs an entry there). Audio only, no text. Check: `tools/check/quotes.tscn`.
- A fighter's sounds are their own: `sounds = {"punch": "sfx/<id>/fist", "launch": ""}` in `setup()` swaps the shared ones (hits, dash, jump, landing, steps, the start of the ultimate, everything `c.sound()` plays); `""` is silence. `Sfx.at` bends every pitch a little at random: for music use a player of your own.
- Chains, cords and hooks with physics: `src/roster/parts/rope.gd` (looks only; each machine works out its own).
- Demo: after a minute without input in the main menu (no other screen), `src/ui/menus.gd` starts four bots on a random map (`--demo=5` shortens the wait and also counts without focus). A key or button goes back; moving the mouse or a stick does not.
- Only bots: "MAKE CPU" on a seat (`Net.make_cpu`), "PLAY" on a bot takes the seat back. `Split` then follows the bots; a click looks at the next one.
- Pictures of heads in the character select (`assets/ui/faces`): `-- --windowed --faces=id`, then `--headless --import`. Framing and light of each: `FRAMES` in `tools/check/faces.gd`.
- How fighters die when a blow kills them without throwing them (`drops` in a move or a hit): `src/fighter/death_acts.gd`, one for each fighter and form (`FighterDef.dies_as()`; a new fighter needs an entry; without one the body goes limp). How they are written is at its top; `death.gd` plays them, with everything `idles.gd` can do. They take at most `Death.SECS`, because the respawn comes at 2.5 s, and must leave the body as it was. Attacks that throw, falls and the nuke don't use them. OSRS PK'er's is stepped after `references/OSRS PK'er/death.gif` on purpose.
- What fighters do in the menus when nobody needs them: `src/ui/idle_acts.gd` (two for each fighter; a new fighter needs an entry in `of()`), played by `idles.gd` (how acts are written is at its top) and `idle_limbs.gd` (feet stay put, hands go to a place on the body). `Doll.act()` starts one, `Doll.rests` lets them come by themselves. Pictures: `tools/check/idles.tscn -- --windowed --shy --nosteam --out=folder [--only=id --act=0 --zoom=1.8]`; `--measure` prints where heads and chests are.
- A fighter whose numbers change all the time by themselves: `FighterDef.nature(f, key)`, a factor in `Fighter.stat()` (Sonic.exe's speed). For something with an end, use a buff. `takes(f)`: how much of the damage from other fighters gets through, not of the map's. `endures(f, h, d)`: only on the host, with every hit and wall: how much of it counts now (Master Yoda puts it off or makes a shield of it, and tells everybody with `Arena.tell`). `air_jumps`: jumps left once in the air.
- Holds one can mash out of: `FighterDef.struggle(f, victim)` is the share of the way out each press of jump is worth; the victim's machine counts (`Fighter._struggle`), tells everybody (`Arena.break_free`), and the HUD shows button and bar. `FighterDef.cheer()`: a clip of its own for the results screen.
- Coarse pixels for one body only (`src/roster/parts/exe/exe_body.gd`): `exe_skin.gdshader` writes a mark into roughness, and `exe_pixels.gdshader`, on a box round the body, redraws only what carries that mark. A see-through one uses a second mark and leaves one pixel of each block open to see what is behind it.
- Attack showcase (title menu): `src/ui/showcase_screen.gd` (pickers), `showcase_stage.gd` (plays moves on `src/roster/sandbag.gd` in `src/maps/training_ring.gd`), `hit_splats.gd`. Neither the sandbag nor the ring is in the lists for matches. Check every attack: `-- --attacks --windowed --nosteam --out=folder [--only=id,id]`.
- Two-handed guns: `LongGun.hold()` in `src/roster/parts/long_gun.gd`, with `stance = RIFLE`.
- Buff flags anybody can use: `parry` (the host sends blows back, `Arena._parry`; shots turn round in `Shot._touch`), `deflects` (only shots, and hits marked `bullet`: guns that need no time to hit, `Arena._deflect`; a new gun of that kind needs the mark), `limp` (with `parts/limp.gd`), `deathless`; numbers `wide` (fat), `nimble` (dodges, dashes), `fall` (top falling speed). A hit with `heal` gives health.
- A car: `FighterDef.wheels` leaves `Fighter.facing` to the fighter's own `drive()`, takes the dodge away and lets the wreck stay where it is; `Move.pedal` is a button that is held for what `drive()` makes of it and never starts a move, with `on_dodge` on the dodge button. `view_back` and `view_side` move the camera. See `parts/ae86_driving.gd` and `tools/check/ae86.tscn`.
- Last stand: `FighterDef.last_stand(f)` true on the host turns a knockout down and tells every machine "last_stand"; `Arena.expire(f)` ends it. See `epic_gamer.gd`.
- The ground breaking: `parts/seismic.gd`, on floors and walls. Shaders `src/fx/shaders/quake*`, pictures from `tools/import/quake_textures.py`; it breaks into the
  floor's own material (`_place()` leaves it on the collision shape as "looks"). Pictures of it: `tools/check/quake.tscn`.
- The whole map dark: `Darkness.begin(arena, at)` and `.end(arena, at)` (`src/fx/darkness.gd`), a layer over the picture; nothing on the map is touched. Whoever is in the group `in_the_dark` gets a little light like the fighters do.
- Somebody who turns into others with attacks of their own: `src/roster/frank.gd` (`kits`, `FORMS`, `pick`). `changes = true` and `string(f)` let the showcase stay with whoever they turned into (`mem.who`) and offer their attacks; with "Then: NEXT ATTACK" it plays both after each swap. `holds()` says where a held person hangs when it isn't in front of the one who holds them. Check: `tools/check/frank.tscn`; pictures of one form: `strip.tscn -- --id=frank --who=1`.
- Time standing still: `TimeStop.begin(fighter, seconds)` (`src/fx/time_stop.gd`), a compositor effect on the finished picture. Pictures: `tools/check/time_stop.tscn`.
- PK'er's Vengeance: a buff with "vengeance" catches every attack that hits, grabs or sticks to him while it is up (1 s; one that is only on its way is not caught), and whatever such an attack does to him, now or later, it also does to its owner, and it throws them back, the harder the more damage it is (somebody in an ultimate is only shoved, the ultimate goes on; an attack that hits many times is paid back in one blow with its last hit, so mark all others as "flurry" or "more", see cast.gd): `Arena._catch`, `_avenge`, `_pay`. Hits know their attack by the cast's id, so a `report_hit` outside of a cast should pass one. All attacks: `tools/check/vengeance.tscn` (in a window it is a show; a new move that hurts nobody goes into `HARMLESS` there).
- `ready(f, slot)`: false while a move lacks something besides its cooldown (Yandere Dev's milk); `pool(f)`: what the fighter carries, shown as a bar above the health.
- For the interface, from a fighter's script: `stage(f, slot)` draws bars on a button for a move that gets better in stages; `steering(f)` (1-0, below 0: no) draws a ring round the reticle while something goes where they look. Both: `koishi_heart.gd`.
- Alone with somebody: `BlackRoom.open(fighter, secs)`, `.take_in(victim, secs)`, `.close()` (`src/fx/black_room.gd`). Screens of those inside are black but for each other; `.put(callable)` makes effects only they see. The buff field `only` (a seat) keeps everybody else and the map from aiming at or hurting them (`Fighter.shut_in`, `Arena.enemies`, `Arena._judge`). `tools/check/koishi_heart.tscn` tests all of it, and takes pictures with `--out`.
- Somebody who is no opponent (Gorilla World's child, `arena.bystander`): `arena.enemies(f)` is whom a move aims at, `arena.targets(f)` is whom it can hit, him included. Use `targets` for everything that hits. `arena.punish(fighter, velocity)` knocks out for whoever hurt them last. The buff field `helpless` makes nothing they press count.
- Taking over cameras: `arena.director`, with `frame(view, dt) -> bool`, true if it has placed that view's camera (`src/maps/parts/child_wrath.gd`).
- A buff with `vanish` (and `unseen`) hides a fighter from everybody but the person playing them: `Body.vanish()` moves the body to a render layer of its own, and `Body.eyes(seat)` is the cull mask for a camera. Any new camera needs that mask.
- A buff with `shy` ends when the fighter attacks, with any button but those in `keeps`; its `damage` still counts for that one attack. The fighter hears of it in `came_out`.
- Looking like somebody else: `parts/disguise.gd` puts a body of theirs on a fighter (dressed like a doll in the menus). `FighterDef.poses_as` gives the name and health over their head, `fools` whether a computer player falls for it. The most health somebody can have right now is `most(f)`, not `max_health()`.
- A buff called `ghosting` smears the picture of whoever has it (`src/fx/ghosting.gd`). Spilled milk (`parts/milk.gd`) feels out the floor with rays, so it lies on steps and ends at walls.
- Stopped time: a buff with `stopped` (Jotaro's ult) holds a fighter, their shots and their things exactly where they are, moves included: those go on afterwards. A move that measures how long it has lasted uses `Fighter.lived()`, not the match clock. The host keeps every hit on them
  (`Arena._keep`) and lands the sum as one when the buff ends (`_let_go`). Until then each is shown like any other hit (`show_kept`); what a fighter adds to the look of theirs goes in `FighterDef.struck()`, since `on_hit()` only comes with the sum. `frozen` only roots them and stops their pose; hits land as usual.
- Check `is_instance_valid()` in anything that runs later than the cast.

Budget and feel: see the table in DESIGN.md. Knock 16 and up launches from a special, 10 and up from an ultimate or a throw, never from a basic attack; 10-15 staggers (`tools/check/flow.tscn` tests all of this); 19-22 the biggest special, up to 26 for an
ultimate. Every attack needs: a wind-up pose you can read, a fast strike pose, a held follow-through, an effect in the fighter's
colour, a sound. Different body language for everybody: own stance, own gait, own attack poses. No two fighters may share clips.

- Things that swing on a body are `SkeletonModifier3D`s in step with the physics: `parts/hair.gd` (Miku), `parts/koishi_look.gd` (ropes held at both ends, and spring bones), `parts/koishi_hat.gd` (keeps her hair under the brim, after the springs). Only for show.
- Another body in the middle of a match: `Fighter.change_body(next)`; statuses, stuck shots and the pose move over.
- Low frame rate on purpose: `gait = {"fps": 12.0}`. Only the pose is held back; walking, hits, camera and strikes keep their timing. `Body.posed` fires with each new pose (see `parts/flowery_look.gd`).

### Poses
`Clip.make(length, [[time, pose, ease], ...])`; joints and angles are explained in `clip.gd`. Fighters face forward; `arm_r: [90, 0]` points
ahead, `[180, 0]` up, `[0, 90]` out to the side; `fore_r` bends the elbow; `chest: [lean, turn]`. The upper body plays over running legs
unless a key uses `hips_at`, `leg_*`, `shin_*`; then the whole body plays it.

## A map
`extends ArenaMap`, override `build()` (and `start()`/`tick()` for the gimmick). See `src/maps/last_call.gd`. Set title, info, size, orbit,
kill_y, spawns (12 to 30, see below), drink_spots (3), king_spots (3+). Build with the helpers: `box`, `slab`, `cyl`, `ball`, `ramp`, `stairs`, `mat("Name", tint,
metres)`, `glow`, `paint`, `lamp`, `spot`, `sun`, `sky`, `bounce`, `dust`, `sign_text`, `loose("keg"|"crate"|"stool")`, `jump_pad`, `prop`.
- `sky()` uses ACES tone mapping at exposure 1: keep emission of big surfaces below 0.5 and spot energy below about 10, or it washes out.
- Spawns: spread over everywhere people can walk, with `looks` (which way each faces, degrees), `middle` (of the map) and `roams = true` if the map is so large
  that the fight can be anywhere (then the noscoper's helicopter, missile and nuke go where most people are). `Arena._choose` picks: far enough from everybody
  (0.65 of `size`, 8 to 24 m), within 45 m of somebody, not where somebody just came back. A match starts from a number the host draws (`rules.draw`), so it is
  another arrangement each time and the same on every machine. `fixed = true` keeps the old way (seat 1 at spawn 1 and so on): both Meme Kits, by
  the owner's wish, and the showcase ring. `tools/check/spawns.tscn` proposes places (`--find`), checks them and takes pictures of each.
- `sections` (Wilderness): a match begins with everybody close together in a random part of the map (`Arena._gather`: 14 m to the next person with two people, 24 m
  with eight, see `_gap`), people come back as close to somebody (`_rejoin`), and drinks turn up near people (`_drink_near`). Places and sections are in
  `src/maps/parts/wilderness_spawns.gd`, written by `spawns.tscn -- --map=wilderness --sections` (about a minute); do that again after a change to what people bump into.
- `pointers = true` (Wilderness): `Hud._pointers` shows where everybody is who is more than 30 m away, except whoever is unseen or has doubles.
- `loot_spots`: a map that has some gets chests and shops with items (`src/arena/loot.gd`; `rules.loot = false` turns them off). The host decides everything; `sharpen` (before a hit counts; false: blocked), `soak` (item shield and barrier), `landed` and `killed` are where items act on hits and knockouts, `rescue` is Dio's, `_later` what goes on by itself, `_wear` plain numbers. The most health somebody can have is `Fighter.whole()`, not `def.max_health()`. Check: `tools/check/loot.tscn -- --nosteam [--part=spots|boxes|items|hits|guard|health|kills|dio|geysers|bots|look]`.
- Gimmicks run off `time` (the same on every machine). Hits from the map only through `arena.map_hit()`, which only acts on the host. Pushing
  people (wind, whirlpool, belts): change `f.velocity` only for `f.is_local` fighters. Warn 2 s before with `arena.announced.emit(...)`.
- Materials in `assets/materials` (file names before the underscore). Break up big surfaces: trim, skirting, pillars, props in groups, decals.
- At least 4.2 m of headroom under anything you can walk under, doorways at least 3 m wide, ramps under 40 degrees.
- A `Texture2DArray` may hold at most 4096 pictures times mip sizes (512 px: ten sizes, so 409 pictures). More crashes the whole game on
  Direct3D 12, which Windows uses; Vulkan and headless runs do not show it.

## Online
Each person's own machine runs their fighter (host runs the bots). Positions go out 30 times a second. Hits are reported to the host, which
owns health, knockouts, scores, drinks and time (`arena.gd`). The Arena is always `/root/Main/.../Arena` at the same path on all machines.

**The jukebox's song.** `Tunes` (`src/core/tunes.gd`) lists every recording under `music/` in the sound index that is at least 30 s long; give a new song a title there. A pick goes to the
host (`Arena._ask_tune`), which tells everybody when the song begins on its stopwatch (`host_now()`, worked out from the quickest answers there and back, because
the match clock is late by the length of the line). `Sfx.keep_time` then holds each machine to it. Check: `tools/check/net.sh song`: within about 20 ms.

**Steam and controllers.** `src/net/steam_boot.gd` starts the game a second time when it wasn't started by Steam, with Steam Input kept out (`hands_off`), so the game
reads the real controllers. Never rely on Steam's own virtual gamepads here: what they do goes by each person's layout for app 480, and those are made for Spacewar
(why: top of the file). `Options > Steam` turns all of it off. Check with a controller switched on: `-- --steam` in a window; the log must say
"Steam Input kept out true" and name the controller after CONTROLLERS.

## Checks
```bash
tools/check/play.sh last_call jotaro,miku,sans,dedede 90,300 <outdir>                       # pictures of a bot match through a person's view
tools/check/play.sh bazaar jotaro,miku 60,300 <outdir> --cam=x,y,z,tx,ty,tz                  # free camera, no interface
tools/check/play.sh last_call jotaro,miku 40,60,80 <outdir> --drill=miku:special                  # first seat uses one move over and over on a dummy
godot --headless --path . -- --match --map=last_call --seats=a,b,c,d --time=120 --speed=4         # RESULT line: knockouts, damage
godot --headless --path . --fixed-fps 60 res://tools/check/hear.tscn -- --nosteam [--only=id]            # every sound each move really plays, and when
godot --headless --path . --fixed-fps 60 res://tools/check/hush.tscn -- --nosteam [--only=id]            # nothing sounds on after a knockout; what dash, jump, landing and steps play
godot --headless --path . --fixed-fps 60 res://tools/check/drops.tscn -- --nosteam [--only=id]           # attacks that do not throw whoever they kill ("drops" in Cast): the body falls down where it is
godot --headless --path . --fixed-fps 60 res://tools/check/spawns.tscn -- --nosteam --map=id             # room at every spawn, a way to and from it, how far apart matches begin
godot --headless --path . --fixed-fps 60 res://tools/check/mansion.tscn -- --nosteam                      # Scarlet Devil Mansion: whom the chandelier hits, where the jump pads lead
godot --headless --path . res://tools/check/all_maps.tscn -- --nosteam [--part=0|1|2]                     # every script loads and every map builds: run it before every push
godot --headless --path . --fixed-fps 60 res://tools/check/deaths.tscn -- --nosteam [--only=id]          # everybody's own death: the body is whole again in the next life and nothing stays behind. Strips: --path . ... --windowed --shy --out=folder
godot --headless --path . --fixed-fps 60 res://tools/check/jukebox.tscn -- --nosteam --menus [--part=list|two|1|2|3|4|5]   # who opens the jukebox, choosing, every song
godot --headless --path . --fixed-fps 60 res://tools/check/jotaro.tscn -- --nosteam                       # ORA! in every direction, Star Grab, Star Finger that comes back as Time Skip, JoJo Pose, Ora Rush [--only=ora,grab,finger,pose,rush]; in a window with --out: pictures
godot --headless --path . --fixed-fps 60 res://tools/check/josuke.tscn -- --nosteam [--only=N]              # Josuke: every move counted, the rock that comes back, the seal, healing a friend
godot --headless --path . --fixed-fps 60 res://tools/check/ogreman.tscn -- --nosteam                      # Shrek's onion, swamp and mud: every hit counted
godot --headless --path . --fixed-fps 60 res://tools/check/rewrite_sonic.tscn -- --nosteam                # Sonic.exe: speed, string, spin, pad, ghost, bite and munch measured
godot --path . res://tools/check/rewrite_sonic_look.tscn -- --windowed --shy --nosteam --out=folder [--only=run,ball,beast]   # pictures of the same
godot --headless --path . --fixed-fps 60 res://tools/check/steve.tscn -- --nosteam   # Steve: every rule of his moves; --out=folder without --headless for pictures
godot --headless --path . --fixed-fps 60 res://tools/check/vergil.tscn -- --nosteam   # Vergil: every rule of his moves; --only=parry,hour for some of them, --out=folder without --headless for pictures, with --only=film for film strips of his cuts
godot --headless --path . --fixed-fps 60 res://tools/check/yoda.tscn -- --nosteam [--only=moves,strikes,deflect,push,ketamine,pain,civic]   # Master Yoda: everything he does, measured
godot --path . res://tools/check/yoda_look.tscn -- --windowed --shy --nosteam --out=folder [--only=stand,civic]   # pictures of the same
godot --headless --path . --fixed-fps 60 res://tools/check/time_waits.tscn -- --nosteam --part=0            # time stops in the middle of every move of everybody, parts 0 to 4
godot --headless --path . --fixed-fps 60 res://tools/check/steps.tscn -- --nosteam [--attacks] [--only=id]  # everybody gets up small steps and not up high ones; --attacks: which moves only reach somebody without the step
godot --headless --path . --fixed-fps 60 res://tools/check/knight.tscn -- --nosteam                       # the Roaring Knight's moves, counted, also on somebody who steps aside; what F gives back; whom the bird carries
godot --headless --path . --fixed-fps 60 res://tools/check/spy.tscn -- --nosteam [--part=moves|smokes|masks1|masks2|masks3]   # the Spy's moves, counted; the disguise as everybody; Koishi's Subconscious. With --windowed --film=folder: pictures
godot --path . res://tools/check/knight_frames.tscn -- --nosteam --windowed --out=folder                # his poses, each from where its sprite is seen
godot --path . res://tools/check/knight_fit.tscn -- --windowed --nosteam --port=7788                     # with tools/check/knight_fit.py: looks for the pose that covers a sprite of his best (knight_boxes.json: where they are on the sheet)
godot --path . --fixed-fps 60 res://tools/check/knight.tscn -- --nosteam --windowed --film=folder [--only=ult] [--map=last_call]   # and filmed; knight_look.tscn: his line and echoes from close by
godot --path . res://tools/check/running.tscn -- --windowed --shy --nosteam --out=folder [--only=id]      # everybody standing, walking, running, as strips
godot --headless --path . --import                                                          # after adding files or classes; must print no ERROR
```
