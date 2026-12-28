# ARTIFICIAL INEBRIATORS: LAST CALL - design

A 3D arena brawler for 1-8 fighters. 1-4 people on one screen, friends online through Steam (app 480), bots in any free seat.
The bar is closing and everybody wants the last drink.

## Reuse rule (the owner's words, strict)
Only **character models and audio that came from the internet** may be taken from the old game. Everything else is new:
code, maps, textures, props, weapons, interface, icons, animation. Homemade parts glued to downloaded models (guns, leek,
gourd, microphone, bodies under Grand Dad's and Yandere Dev's heads) are old homemade assets, so they are removed and made
again. Homemade or synthesised sounds stay behind. Libraries (GodotSteam) are fine.

## Rules of a fight
- **Health** 85 (light), 100 (medium), 125 (heavy). No armour, no shields, no regeneration.
- **Flow (owner, 2026-12-26):** little ragdoll, little interrupting. A hit is one of three things (`Arena._weigh`): *light* only hurts; *stagger* is a shove of
  at most 9 m/s and a short stun, not again within 0.8 s; *launch* takes them off their feet. Basic shots are always light, and so are the small hits of a flurry
  (up close they slow a little). The last blow of a string and specials below 16 knock stagger. Specials from 16, ultimates, throws and the map launch.
  **The blow that knocks somebody out always sends them flying as far as it can.**
- **Light and heavy moves** (`Move.heavy`): in a light move you can jump and dodge and it goes on; a hit lets it flow into another move at once, a miss after 60 %.
  Heavy ones (ultimates, charged, planted, flying) tie you down, and only a launch or a grab stops them.
- **An ultimate can't be interrupted** by anything but a knockout, and its user can't dodge out of it.
- **Launch:** knockback = move's knock x (1 + 0.8 x missing health share, 1.2 for the last blow) / weight. Weight: light 0.85, medium 1, heavy 1.25.
- **Wall splat:** hitting a wall faster than 13 m/s while launched: +6 damage, short stun, stars.
- **Knockout:** health 0 (the last hit sends you flying) or leaving the arena. The last person to hit you in 6 s gets it.
- **Hit-stun** 0.15-0.45 s, from staggers only. Out of a launch with jump or dodge after 0.35 s; whoever lands is untouchable for 0.5 s.
- **Dodge:** a quick dash every 1.1 s, any direction, also in the air (once). It protects from nothing: it only gets you out of the way (owner's wish, 2026-12-27). The same goes for the dashes inside moves.
- **A knockout and a respawn wipe the slate** (`Fighter._wipe`, `Arena.call_off`): statuses, the move under way, pressed buttons that were still waiting, and everything they had left in the world. `tools/check/clean_slate.tscn` tries it with every move of everybody.
- **Jump** twice.
- **Ultimate** fills with time alone, 45 s for everybody (`Fighter.ULT_TIME`) but Jotaro, who needs 75 (`FighterDef.ult_time`), and is kept when knocked out. The three hardest bots are 15, 30 and 50 % quicker.
- **Lunge:** melee slides you up to 3.5 m to the target nearest your aim, so close enough is close enough.
- **Ranged:** basic shots 3-5 damage, visible projectiles, no launch; they fall off beyond 25 m.
- **Loose things** (kegs, stools, crates): any hit sends them flying the way you aim, 12 damage and a launch to whoever they meet.
- **Drinks** (one at a time, centre spots, every 14 s, held for 8 s): *Double Shot* (your next 3 hits launch twice as far), *Energy Drink*
  (much faster), *Protein Shake* (giant), *Fizzy Water* (moon jumps), *Coffee* (specials recharge three times as fast), *Milk* (heals 40).
- **Respawn** 2.5 s, drop in from above, 1.5 s untouchable (ends when you attack).

## Damage budget
| Move | Damage | Notes |
|---|---|---|
| Attack, melee | about 15-20 a second if all hit | every fighter has a pattern of their own (below); at most the last blow staggers |
| Attack, ranged | 7-9 a second if all hit | never moves or stops anybody |
| Special (5-8 s) | 12-18 | the character's signature; staggers, the biggest launch |
| Trick (6-10 s) | 0-12 | movement, trap, counter, summon |
| Ultimate | 30-45 to one person | big, loud, avoidable, at most 6 s long |
Nothing takes more than 45 % of a medium fighter's health in one go.

## Dashes
Whoever has to get close to hit with the basic attack (`FighterDef.melee()`: not a Shooter, reach under 6.5 m) dodges 5.7 m, everybody else 3.6 m. Every dash, also those inside moves, has a gust, streaks and fading pictures in the fighter's colour (`Fighter._rush`). `tools/check/moving.tscn` measures distances.

## Basic attacks
No two fighters share a rhythm. A new fighter gets one that isn't in this list yet, made of what they are.
| Fighter | Pattern |
|---|---|
| Miku | a bar of four beats, each the next note; turns on the third, the fourth throws the chord |
| AE86 | ram with the bumper, then a full handbrake turn |
| The Droyd | each punch hits twice: the fist lands, then the piston behind it goes off |
| Dedede | one swing all the way round him, then a slow slam |
| Epic Gamer | one windmill of six slaps, then out of breath |
| Flandre | five rakes, each quicker than the last, then tears it in two |
| Flowery | quick, quick, slow, slow: petal, petal, low sweep, axe kick |
| Freddy | one heavy blow at a time: the arm goes up in clicks and comes down at once |
| Harambe | twice round over his head with the kid, then the home run |
| Koishi | uneven on purpose: double stab, twirl, double stab, double stab, a pause, and the big one |
| Rat Chef | four on the head like a dinner bell, then flips them |
| Suika | the weight hits going out and coming back, and drags them along; then a stumble all the way round |
| Grand Dad | bowls: six balls up the scale, and the seventh is the big one. They roll in a straight line along the floor (`parts/roller.gd`) |
| Yani | one lazy paw, two paws, then a hiss and seven |
| Zangief | shuts both hands on somebody, then the axe |
| Jotaro | one big, slow ORA after another, right and left (0.95 s apart, 8 damage), each with a short dash into it. Jotaro keeps his hands in his pockets |
| Frank | as Frank: no string, one thrust and one laser out of his hips for every click. As Pink: knee, knee, head first. As Salamander: hold it, and his recorder plays everybody in front of him drowsy |
| Chief, Trickshot, Foxtrot, PKer, Tyler1, Yandere Dev | their weapons, as before |

## Modes
Brawl (most knockouts), Teams, Last Call (3 lives, last one standing), King of the Bar (hold the moving spotlight).
Any seat can be a person, a bot with a chosen fighter, or a bot with a random one. Bots, easiest first: Vegetable (does nothing at all), Straight Edge (hard to lose to), Sober (easy), Tipsy (medium, the usual one), Drunk (hard), Slammed, Blackout, Liver Cirrhosis (meant to be unfair). Sober and Tipsy play by the same numbers as people; Straight Edge hits weakly, and from Drunk on they hit harder and take less, more so at each step. All in `Bot.BRAINS`.

## Look
**Stylised realism, lit like a film.** (Owner, 2026-12-25: no comic look; the same kind of aesthetic as the last game, but it must
not look like the last game, and must look better.) No outlines, no halftone, no flat cel shading.
- **Materials are real:** cloth, leather, skin, metal, wood, wet stone, each with its own roughness and fine surface detail (PBR).
- **Light does the work:** one strong key light with a colour, a cooler fill, rim light on the fighters so they stand out from
  the background, light shafts and haze, glowing signs and lamps that really light the room, reflections on wet or polished floors.
- **Shapes are slightly exaggerated**, textures are not noisy. A fighter reads from 20 m away in a quarter of the screen.
- **What the last game got wrong and this one must not repeat:** bare tiled textures on huge flat boxes, bright even daylight with no
  mood, mannequin bodies with stuck-on parts, floating glowing hoops, no small details where walls meet floors. So: bevelled edges,
  trim, skirting, props in groups, decals, worn edges, at least one strong mood per map.
- Each map has its own time of day, weather and accent colour.
- Animation: strong readable poses, fast attacks, weight and follow-through, held frames on hits.
- Effects: glowing sparks, dust, shockwaves, heat, real light flashes. Short, and never hiding the fight.

## Fighters
Role: B brawler, H heavy, S shooter, T trickster. Weight class: L, M, H. Kits are new; do not port the old numbers or moves.

| id | Name | Class | Idea for the kit (Attack / Special / Trick / Ultimate) |
|---|---|---|---|
| ae86 | AE86 TRUENO | H car | Bumper and spin-out / drift ring that flings / nitro hop / King Asgore takes the wheel and drives through everybody |
| cruelty | MT FOXTROT | S M | Parasonic D2 silenced pistol, one round a click / Security Systems Cerebral Bore: a ball that flies into a head and drills / market crash: a red graph line falls from the sky / intestine hook pulls him or them / everything weightless for him to juggle |
| cyborg | THE DROYD | H | The owner's own character. Two piston punches and one with a rocket behind the elbow / Reactor Bomb (right mouse): a wrestler's grab with half a second of wind-up, over his head, slammed, pinned with a knee on their leg until his reactor blows and throws him off too / Jet Pack: passive, hold jump to fly for about 3 s, overheats and then has to cool down; the button of E does nothing / Fent Reactor (F): slams a canister into his shoulder, everything red on him glows nuclear blue, 7 s of more damage, speed, jump and quicker punches, and a cloud round him that poisons a little / Plasma Beam (R): 2.6 s of a thin white-hot beam from the red eye that follows his aim quickly; the jets work meanwhile; when the power goes it flares, shrinks to a thread and tears (`parts/plasma_beam.gd`), and the burns it leaves blow up together a second later / Terminal Velocity: every jet at once, the air in front of him burns (`parts/reentry.gd`), he takes along everybody within 2.5 m; into a wall they are crushed against it, it breaks, and then it blows them back out; without a wall it blows where he runs out |
| dedede | KING DEDEDE | H | Two hammer swings / Gordo batted across the room, can be batted back / inhale and spit a person as a missile / rocket hammer spin |
| epic_gamer | EPIC GAMER | H | The owner's own character with his own recorded lines; kit by the owner's wishes. Two slaps and a belly bump / Family Size (right mouse): a bag of Doritos into somebody's mouth, heals 18, then 5 s fat, slow and heavy / Belly Shield (E): blocks for 0.65 s, a blow goes back 1.25 times as hard (`Arena._parry`), shots fly back / Dead Weight (F): throws himself some 15 m ahead and goes limp, can bend his way a little in the air, every hit sends him bouncing with a quake at each landing and makes him stronger (up to 5 times, 10 s) / Belly Slam (R): leaps some 11 m ahead; damage, reach and the quake grow with the speed he lands at / Parry a Heart Attack: **passive**; with a full meter a knockout or a fall doesn't count, 10 s unkillable, faster, eye beams, the belly shrinks (blend shape "Thin"), then he blows up and it counts after all. Quakes are stone and dust, never glowing rings |
| flandre | Flandre Scarlet | B L | Hovers on her wings, bare hands: two rakes of her claws and a two-handed smash / fist closes on the marked target: boom / bat swarm step / four of her (F) / Laevateinn: sets it on fire, coils up for a second, one huge sweep of fire |
| flowery | FLOWERY | T L | From Deltarune. Moves at 12 pictures a second on purpose (`"fps"` in his gait). Two slaps and a turning heel kick / Jarona: hold to wind up, let go to fly in foot first; dodging out of it is a feint and gives it back / Speed Dash: 13 m in a blink with afterimages, then quicker for 1.5 s / Ja-Orange (F): **must look and sound exactly like Jarona until the word ends differently** (owner's wish; both are built by `_jarona()`), then an orange mouse with a huge boxing glove lands beside them, at 90 degrees to the line between them, and punches across it; one hit gets rid of it / All Flowers Have Roots (R): holds whoever stands there / Lend Me Your Power: the souls of seven flowers go into him, a blast, and for 10 s he floats, shines in their colours (`parts/flower_power.gd`), and both Jaronas are faster, stronger and back almost at once, while Flower Man plays and the match music steps back (`Sfx.step_back`) |
| frank | FILTHY FRANK | T M | The owner's own models; swaps, ultimate, the roles and Pink's dance by the owner's wishes (2026-12-27). Fights with left and right mouse only; E, R and F turn him into Filthy Frank the ranger, Pink Guy for close up and Salamander Man the mage, each with a body, a stance and two attacks of their own, and a right button that recharges by itself. Frank, both by the owner's wish and picture: Hip Fire, a laser from the hips / Spread Shot, on his back with his legs apart and a pistol in each hand (`parts/two_guns.gd`, model by `tools/import/make_frank_pistol.py`). Pink: Boing / Breakdance after the owner's film (`parts/breakdance.gd`: top rock, six step, handstand, back spin, kick up, worm; hands and feet planted): ten blows, each that lands holds them for the next (`on_hit` and `holds`), so he has to stay close. Salamander, recorder up his nose: both by the owner's wish and film: Recorder Serenade (left, held; `parts/serenade.gd`), whoever is in front of him gets hurt a little, slow and drowsy (`src/fx/drowsy.gd` is what they see) / NYYYESSSSS (right; `parts/rub.gd`, seen by `parts/power_glow.gd`), 8 s stronger and faster, whichever of the three he is by then. Turning keeps every status and makes both buttons ready again. Ultimate: Chin Chin (`parts/chin.gd`) charges in the air, a wave turns the map dark (`src/fx/darkness.gd`), he beats up the three nearest one after another, or as many as there are, and takes the dark away with him; Frank can fight meanwhile |
| freddy_fazbear | Freddy Fazbear | H | Three one-armed swings of the microphone / a pizza that comes back / jumpscare grab as in FNAF 1 / vent: goes in here, comes out there / lights out / The Bite of '87: has to stand nose to nose, then bites the head and doesn't let go |
| harambe | Harambe | H | Drags a kid behind him and swings him: rubbery, the faster the part that hits the harder / picks somebody up and throws them / vine leap / silverback rage |
| jotaro | Jotaro Kujo | B M | Star Platinum's one big ORA / Ora Rush: the floor shows where for 0.5 s, then an 11 m dash; the first one hit is locked into a wall of fists, then sent flying / Star Finger: a quick poke that marks (purple outline, 8 s) / Star Grab: the arm grows like a vine and bends the way he looks, then drags everybody it touched in front of him / Time Skip behind whoever is marked, at any distance; else 6 m ahead / ZA WARUDO: 7.5 s, but 75 s to charge; stored hits land together when time restarts |
| kira | Kira Yoshikage | T M | Killer Queen jabs / touch makes a bomb, press again: click / Sheer Heart Attack tank / Bites the Dust: everyone back 4 s, his health too |
| koishi | Koishi Komeiji | T L | Miy's model with the third eye and its cords, which swing (`parts/koishi_look.gd`). Her moves are those of Antinomy of Common Flowers (`koishi_heart.gd`; owner's wishes of 2026-12-27; the sounds are those of the same attacks in the original, `sfx/koishi/aocf_*`): Catch and Rose: four blows that cut hearts, the pink half, the blue half, a turn with one on either side, a big one that bursts into petals / Growing Pain (right mouse): the cords of her third eye fly out until they meet somebody, in three stages: short (2.9 m), long (7 m), and 11.5 m, which catches, pulls them in, and a rose closes and blows up. A hit goes up a stage and is ready again in 0.8 s, a miss goes down one and takes 4.5 s, the catch starts from the beginning; little hearts circling her show everybody the stage (`parts/heart_marks.gd`) / invisible for 3.5 s (only her own player sees her, faintly) / Stinging Mind (F): a red string goes round her until it hits somebody, once and hard; a jump clears it / Fiery Briar (R): a fast thorny vine steered by looking, shining while it is, with a ring round the reticle; whoever it touches is slow until the roses along it have burst / I'm Going to Call You Now: whoever is close is with her in the black (`BlackRoom`), out of everybody else's reach; the others see a black ball marked CAN'T BE HIT; she calls, comes nearer, stands behind them, and cuts everything in two (`RedSlash`). Her old moves (three knife stabs, rings of hearts, the phone and Subterranean Rose, `koishi.gd`) are kept but not shown anywhere (`Game.REMADE`; `--kit=1` in the checks) |
| marisa_bot | MARISA-BOT | S L | Star shots / Master Spark (short) / broom ride / full Master Spark sweep |
| master_chief | MASTER CHIEF | S M | Battle rifle bursts / energy sword / bubble shield / laser / plasma grenade that sticks to anything, people too, and goes off a second later / one swing of the gravity hammer |
| miku | HATSUNE MIKU | S L | Voice notes that bounce / bass drop ring / leek spin / Miku Miku Beam: charges through the song, then one huge beam for as long as she sings it |
| rat_chef | Rat Chef | T M | Frying pan / flambé, lights the oil / rats that scurry after somebody each / tortilla frisbee, wraps (looks only) / olive oil blob: slippery, "oiled up" takes 1.75x fire, burns / hold to aim the giant rat's lane from border to border, let go to send it; survivors are thrown a little, whoever it kills leaves the map |
| tyler1 | TYLER1 | B S | Axes that bounce off people; standing in the golden mark catches them, the next one hits harder / keyboard: slow, huge knockback / Blood Rush: pre-workout, red blaze, faster / Naruto-runs down mid / headset thrown like a lasso, pulls in whoever it hits, no aim help / two giant axes along the floor, 32 m out at most and back at the same speed (owner's wish): stun on the way out, knockback only on the way back |
| zangief | ZANGIEF | H | Street Fighter. The model is the owner's own (2026-12-26). A circus strongman's own kit, all gym chalk and broken floor, nothing glows (`parts/chalk.gd`, 2026-12-26): two Iron Hands and a Timber Chop / Helicopter Slam: whirls somebody overhead up into the air and throws them into the floor / Carousel Lariat / Falling Statue (F): belly flop / Chalk Wall (R): swats shots away / Closing Act: two suplexes and the highest helicopter slam |
| suika | SUIKA IBUKI | B M | Chain fists / boulder / turns into mist and flies (only her own player sees her in it) / turns giant |
| surfer | surf_kitsune_god | S L | Deagle / flash and dash / surf: speed becomes damage / bomb has been planted |
| test_gunner | THE REGULAR | S M | (was Test Gunner) a veteran who never left the bar: revolver / bottle rocket / slide / draws on everyone: high noon |
| test_mage_brawler | THE BARTENDER | B M | (was Test Mage-Brawler) glowing cocktail fists / shaker bomb / bar slide counter / Last Orders |
| trickshot | xX_360_N0SC0PE_Xx | S L | Sniper, stronger while spinning / tomahawk / 360 hop / Dew and Doritos / Noob Tube: a grenade in a high arc / tactical nuke |
| shellac | MAESTRO SHELLAC | original | A gramophone in a burgundy tailcoat who cannot stop dancing |
| brine | CAPTAIN BRINE | original | A deep-sea diver who walked out of the harbour and up to the bar |
| rosa | ROSA ROLLIN | original | Runs the bakery next door |
| wick | WICK | original | A candle with a temper: puts burning wax on people, then snuffs it all at once |
| lucky_lou | LUCKY LOU | original | A slot machine that learned to kick back |
| pidge | POSTMASTER PIDGE | original | Never lost a letter, never forgave a dog |
| tilda | TILDA TOCK | original | Clockmaker: everything she touches starts to tick |
| hush | HUSH | original | A theatre curtain with a porcelain face |
| parallax | PROFESSOR PARALLAX | original | An astronomer with a small star for a head |
| mags | MAGS | original | Runs the scrapyard: if it is iron, it is hers |
| bollard | BOLLARD | original, H | Harbour stevedore in yellow oilskins: grabs, hauls and slams people like cargo |
| pearl | PEARL TENPIN | original, B M | Retired bowling champion: swings a pin, rolls a ball |
| proof | PROOF | original, H | A bread-dough golem who rises as he fights |
| holler | HOLLER | original, B M | Fairground axe thrower with a megaphone |
| kernel | KERNEL PANIC | original, S M | A programmer who hasn't slept: hoodie, blanket cape, bunny slippers |

Fighters are either model files the owner supplied, or originals made here with their own name, look and moves. We don't model other
people's characters.

## Maps
Every map is an original place with its own name, floor plan and landmarks.
About 36-50 m across, open sky or cut-away roof, two or three heights linked by ramps and jump pads, no dead ends, at least two
ways out of every place, one landmark, **one gimmick with a loud 2 s warning**, launchable props, 8 spawns, 3 drink spots.

| id | Name | Idea |
|---|---|---|
| last_call | Last Call Bar | The bar itself, rebuilt larger at the owner's wish (2026-12-28; same look, same gimmick): 50 x 36 m on three floors. A horseshoe counter round a tower of bottles, a sunken dance floor under a round hanging balcony, galleries, bridges, booths, pool corner, stage, and a keg cellar under the counter with two stairs and a hatch. Gimmick: the bell rings, the counter's edge flashes red for 2 s, then four trays race round the whole counter, one way and the next time the other. Checks: `enclosed.tscn -- --bar` with `--walk` or `--throw=N` |
| bazaar | Bazaar After Midnight | Moonlit desert market above a gorge, star pool, roof terrace. Gimmick: a sandstorm gust carries everybody along the square |
| pier | Last Ride Pier | Seaside funfair on stilts at sunset, big wheel, carousel. Gimmick: the runaway coaster train crosses the deck. Edges |
| midnight_slice | Midnight Slice | Pizza parlour with an oven as big as a house. Gimmick: lights out, the oven breathes in, then blows |
| lantern_shrine | Lantern Shrine | Floating islands with a mountain shrine at dawn. Gimmick: the great bell sends out rings of light to jump over. Edges |
| glass_ceiling | Glass Ceiling | Rainy rooftop offices at night. Gimmick: glass floor panes crack, fall and come back. Edges |
| concrete_disco | Concrete Disco | Illegal party in an abandoned cooling tower. Gimmick: on the song's drop, lit floor tiles launch people and the speakers send two cone-shaped sonic booms through the whole room (their way is lit up beforehand, and changes every time) |
| sublevel_nine | Sublevel Nine | Gallery round an underground reactor. Gimmick: gravity fails, then the core shocks the lower floor |
| bathtime | Bathtime | Toy-sized on the rim of a full bathtub. Gimmick: the plug is pulled and a whirlpool drags everybody in. Edges |
| broken_wing | Broken Wing | A crashed cargo plane bridging two icy cliffs. Gimmick: the wing tilts under weight. Edges |
| geyser_steps | Geyser Steps | Ochre hot-spring terraces in morning steam. Gimmick: geysers throw people between terraces. Edges |
| the_drop | The Drop | Small duel platform on chains over a furnace shaft. Gimmick: the outer segments fall away. Edges |
| valhalla | Valhalla | Brought over from the first game at the owner's wish: a long green valley, two towers, a river, a wreck on a hill. By far the largest map. Gimmick: a man cannon at each tower throws people up the hill |
| meme_kit | Meme Kit PvP | Supplied by the owner: a whole world of halls, gardens and odd places (210 x 230 m, 150 m high), all of it open. The fight starts in the hall in the middle. No gimmick. Its 26 ladders can be climbed (walk against one; away from it goes down; jump, dodge or attack lets go; `LADDERS` in the map, `Fighter._on_ladder`), and so can its vines (`src/maps/parts/meme_kit_vines.gd`, measured for each of the two models). Glowing plates at the foot of its [Warp] signs (`WarpPlate`, `PLATES` and `PLACES` in the map) put whoever steps on them where the sign says. `tools/check/climbing.tscn` tries every climb and plate. Its light is painted on; bots' paths are made beforehand (`tools/import/memekit_paths.tscn`) |
| meme_kit_blocks | Meme Kit PvP Blocks | The same world with pixel pictures, also supplied by the owner. Shares hall, spawns, ladders and warps with meme_kit (`meme_kit_blocks.gd` extends it); bots' paths: `memekit_paths.tscn -- --blocks` |
| meme2 | Meme Kit PvP 2 | The sequel, supplied by the owner: 460 x 500 m of grass with halls, arenas and a tree like a hill, where the fight starts. 114 ladders and its vines can be climbed (`parts/meme2_climbs.gd`; `ArenaMap.ladders_near` keeps that cheap), warp plates as on meme_kit plus a TREE plate wherever they lead. Eleven hateful signs and two swastikas are taken out of the model (`tools/import/blank_signs.py`). Bots' paths: `memekit_paths.tscn -- --meme2`; they take about two seconds to be ready |
| pharmacokinetics | Pharmacokinetics | Supplied by the owner: Cruelty Squad's Level1.map, a drug company's head office with the street before it, 130 x 85 m. The fight starts in the lobby and on the floor above. No gimmick. Every door stands open for good and nobody bumps into it; steps have ramps in the collision; pools are ankle deep; the ladder in the street leads to a roof. Street, alley and courtyard are closed off by invisible walls and a lid 34 m up (`FENCE` in `tools/import/fit_pharmacokinetics.py`, which also proves that nobody gets out). `tools/check/enclosed.tscn` walks to every room and throws people at the walls. Bots' paths: `memekit_paths.tscn -- --pharma` |
| summoners_rift | Summoners Rift | Supplied by the owner: the Summoner's Rift of League of Legends, 150 x 150 m, all lanes, jungle, river and both bases. The fight starts in the middle lane. No gimmick. The model has holes where turrets, inhibitors and nexuses belong; the game puts its own there (`TURRETS`, `INHIBITORS`, `NEXUS` in the map, places from the real game's coordinates), and they only stand there. Clumps of trees block people, rocks and low walls can be climbed, an invisible fence and a lid 35 m up go round it all. `enclosed.tscn -- --rift` walks to every part, throws people at the fence, and with `--edge` checks that one can walk back in from everywhere along it. Bots' paths: `memekit_paths.tscn -- --rift`, needed again after every run of `tools/import/fit_summoners_rift.py` |
| wilderness | Wilderness | The real Wilderness of Old School RuneScape, 538 x 538 m (1.2 m to a tile), from the ditch to the northern sea: every tile and object with its own shape, colours, painted light and textures, read from the game's files (`tools/import/osrs/README.md`, asked for by the owner in place of a first version built by hand). 8.4 million triangles, 1.1 million of them different: what repeats is drawn from one copy, and `gielinor.gdshader` bends plants and stones to the ground as the original does. Pebbles are drawn to 55 m, stones to 110, trees to 210, the rest always. Ours: sky and fog, the 57 doors stand open, webs let people through, simple shapes for bumping into. Only the Wilderness itself can be entered: the back of Ice Mountain, the land south of the ditch and the ocean (map squares x 45-53, y 54-62) are scenery behind an invisible fence with a lid 60 m up (`closed` in `tools/import/fit_osrs.py`), and `_keep_in()` puts back whoever gets through it. The fight starts at the crossroads by the Graveyard of Shadows. Gimmicks: lava, its glowing rims included, does 8 damage, throws people clear and sets them on fire (1.5 every half second for 3 s), whatever the map tricks setting; the volcano in the north-east throws a fireball every 7 s from one of five pools (map tricks): a mark shows where it lands, 14 damage and fire within about 3 x 3 tiles, also for whoever it touches in the air; the six obelisks and the two levers of the Mage Arena are warp plates, 24 ladders can be climbed. The Fountain of Rune (267, -271) plays its original animation, runes and lightning over the obelisk every 7.8 s (`tools/import/osrs/Moves.java`, `gielinor_moving.gdshaderinc`); the 897 puffs of smoke over the lava play theirs, each at its own moment, and the fireballs are the game's effects 660 and 659. Checks: `enclosed.tscn -- --wild` with `--walk`, `--throw=N`, `--fence=N`, `--lava`, `--fire`, `--ladders`. Bots' paths: `memekit_paths.tscn -- --wild`, needed again after every change to what people bump into |
| lumbridge | Lumbridge | Lumbridge of Old School RuneScape, asked for by the owner, made as wilderness is and with the same shader and base (`src/maps/parts/gielinor_map.gd`). People can be in Lumbridge itself, about 165 x 155 m, along the line the owner drew on the world map (`outline` in `tools/import/fit_osrs.py`); a fence with a lid 45 m up closes it, and the land beyond (map squares x 48-52, y 48-52) is scenery. The fight starts before the castle's gate. Ours: sky and fog, open doors, people wade in water 0.45 m deep, holes in the floors round stairs are closed, cellars are left out. No gimmick. The windmill (sails, axle, shaft, millstones) and the watermill's wheel play their original animations, in step. On both this map and wilderness a see-through blue wall (`fence.gdshader`, `gielinor_map.gd`) shows the fence within 11 m of whoever plays on that machine, not round bots. 12 ladders and winding stairs can be climbed. Checks: `enclosed.tscn -- --lum` with `--walk` (the goblin house counts as BAD: the walker clips its door frame, people get in), `--throw=N`, `--fence=N`, `--ladders`. Bots' paths: `memekit_paths.tscn -- --lum`, needed again after every change to what people bump into |
| rat_chefs_kitchen | Rat Chef's Kitchen | The restaurant of the owner's game Rat Chef, as its own scripts build it (`tools/import/rat_chef/README.md`), four times as large so that everybody is about the size of a rat; about 110 x 135 m with the alley and the street. The fight starts in the kitchen (32 x 30 m). A double jump gets onto a counter. Gimmick: griddle and burner are on, 8 damage and a burn (both numbers ours), and throw people off (hazards switch). Ours: open doors, two jump pads to the roofs, a lid 31 m up, and the see-through wall across the alley and both ends of the street. `enclosed.tscn -- --rat`. Bots' paths: `memekit_paths.tscn -- --rat`, needed again after every export |
| koyo_nishi_park | Kōyō Nishi Park | The real park (向洋西公園) on Rokko Island in Kobe, 1 : 1, about 180 x 125 m, asked for by the owner with a Google Maps link and a video filmed there. Slopes, paths, bare earth, outline, shelters, trees and the houses round it come from public maps and an aerial photo (`tools/import/koyo_nishi_park/README.md`); pergola, bins, bricks, field and watering can from the video. Guessed: which of the roofs is the pergola in the video, its exact size, kinds and heights of trees, colours of the houses, heights of some, benches, lamps, railing, park sign, where the watering can stands. The fight starts between pergola and field. Pergola and shelters carry people, bushes don't stop them. No gimmick except four loose bins (`bin` in `loose_prop.gd`). A lid 26 m up and the see-through wall (`src/maps/parts/see_wall.gd`, shared with rat_chefs_kitchen) along the park's edge. `enclosed.tscn -- --park`. Bots' paths: `memekit_paths.tscn -- --park` |
| gorilla_world | Gorilla World | The real gorilla habitat of the Cincinnati Zoo, 1 : 1, about 82 x 68 m, asked for by the owner with a Google Maps link and a Street View panorama. Heights, moat, buildings and paths come from public data (`tools/import/gorilla_world/README.md`); brown rock wall, thatched hut, log fence and signs from the panorama, rest of the look from photos. Ours, not the zoo's: two fallen trunks across the moat, ramps out of it at both ends, the open door in the glass, a cave one can walk through. Guessed: where waterfall and stream lie, kinds and places of trees, inside of the house, where the statue stands, furniture. The moat is 4.7 m deep with shallow water and does no harm. Bins and crates are loose. Lid and see-through wall as in koyo_nishi_park (both on `src/maps/parts/real_place.gd`). `enclosed.tscn -- --gorilla`. Bots' paths: `memekit_paths.tscn -- --gorilla` |
| yandere_high | Yandere High | The school of Yandere Simulator at its true size, asked for by the owner and taken out of their installed copy (`tools/import/yandere_high/README.md`): three floors round a courtyard, roof, gym, pool, garden, maze, shower houses, the lane of cherry trees down to the gate. The fight starts in the courtyard. Changed: doors stand open, present-day rooms only, no people or weapons, pictures, dolls and clothes of characters left out, no bump maps, moving grass or the game's own water, light and sky are ours, hedge arches are not solid. No gimmick. Lid 34 m up, see-through wall along the school's wall and across the gate. A few corners behind hedges are only reached by jumping, so bots don't go there. `enclosed.tscn -- --yandere`. Bots' paths: `memekit_paths.tscn -- --yandere` |
| square_one | Square One | One large flat square (60 m) in the evening sky, for trying things out. No heights, props or gimmick, on purpose. Edges |

## The same fighter twice

Random seats never get somebody who is taken already. If people pick the same fighter, the second and later ones wear other colours: `src/fighter/alt_colors.gd` makes them from the fighter's own textures while the match loads, seven sets, skin and faces left alone. A new fighter needs nothing for it; name skin materials "skin" or "face" to be safe.

## Noclip

For looking around: up, down, left, right, left, right, B, A during a match (arrow keys, or the D-pad and buttons of a controller; `Pad.CODE`) lets that player fly through everything, and the same again ends it (`Fighter._fly`). They go where they look; jump rises, Ctrl or the left stick pressed sinks, dodge is three times as fast. Nobody can hit them, they cannot attack, and warp plates leave them alone. Not online.
