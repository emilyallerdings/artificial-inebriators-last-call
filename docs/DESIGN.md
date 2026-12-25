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
- **Launch:** knockback = move's knock x (1 + 1.2 x missing health share) / weight. Weight: light 0.85, medium 1, heavy 1.25.
- **Wall splat:** hitting a wall faster than 13 m/s while launched: +6 damage, short stun, stars.
- **Knockout:** health 0 (the last hit sends you flying) or leaving the arena. The last person to hit you in 6 s gets it.
- **Hit-stun** 0.15-0.45 s. The fourth hit in one chain always launches, and a launched fighter who lands is untouchable for 0.5 s.
- **Dodge:** 0.28 s of untouchable, every 1.1 s, any direction, also in the air (once). Dodging through an attack at the last
  moment is a **Perfect Dodge**: a moment of slow motion for you and +12 ultimate.
- **Jump** twice.
- **Ultimate** fills from damage dealt (x1), damage taken (x0.6) and slowly by itself. Full takes about 45 s. Kept when knocked out (half).
- **Lunge:** melee slides you up to 3.5 m to the target nearest your aim, so close enough is close enough.
- **Ranged:** basic shots 3-5 damage, visible projectiles, no launch; they fall off beyond 25 m.
- **Loose things** (kegs, stools, crates): any hit sends them flying the way you aim, 12 damage and a launch to whoever they meet.
- **Drinks** (one at a time, centre spots, every 14 s, held for 8 s): *Double Shot* (your next 3 hits launch twice as far), *Energy Drink*
  (much faster), *Protein Shake* (giant), *Fizzy Water* (moon jumps), *Coffee* (specials recharge three times as fast), *Milk* (heals 40).
- **Respawn** 2.5 s, drop in from above, 1.5 s untouchable (ends when you attack).

## Damage budget
| Move | Damage | Notes |
|---|---|---|
| Attack, melee | 5 / 5 / 9 | third hit launches; about 1.2 s for the string |
| Attack, ranged | 7-9 a second if all hit | no launch |
| Special (5-8 s) | 12-18 | the character's signature, launches |
| Trick (6-10 s) | 0-12 | movement, trap, counter, summon |
| Ultimate | 30-45 to one person | big, loud, avoidable, at most 6 s long |
Nothing takes more than 45 % of a medium fighter's health in one go.

## Modes
Brawl (most knockouts), Teams, Last Call (3 lives, last one standing), King of the Bar (hold the moving spotlight).
Any seat can be a person, a bot with a chosen fighter, or a bot with a random one. Bots: Tipsy, Sober, Designated Driver.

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
| cruelty | MT FOXTROT | S M | Burst SMG / market crash: a red graph line falls from the sky / intestine hook pulls him or them / everything weightless for him to juggle |
| dedede | KING DEDEDE | H | Two hammer swings / Gordo batted across the room, can be batted back / inhale and spit a person as a missile / rocket hammer spin |
| flandre | Flandre Scarlet | B L | Laevateinn sword / fist closes on the marked target: boom / bat swarm step / four of her |
| freddy_fazbear | Freddy Fazbear | H | Microphone club and bite / jumpscare lunge grab / vent: goes in here, comes out there / lights out, his eyes are everywhere |
| harambe | Harambe | H | Ape fists / picks somebody up and throws them / vine leap / silverback rage |
| jotaro | Jotaro Kujo | B M | Star Platinum punches beside him / ORA rush then launch / star finger / ZA WARUDO: 2.5 s, stored hits land when time restarts |
| kira | Kira Yoshikage | T M | Killer Queen jabs / touch makes a bomb, press again: click / Sheer Heart Attack tank / Bites the Dust: everyone back 4 s, his health too |
| koishi | Koishi Komeiji | T L | Knife, stronger from behind / rose burst / unseen for 2.5 s / phone rings, she is behind you |
| marisa_bot | MARISA-BOT | S L | Star shots / Master Spark (short) / broom ride / full Master Spark sweep |
| master_chief | MASTER CHIEF | S M | Battle rifle bursts / sticky grenade / bubble shield / gravity hammer rampage |
| miku | HATSUNE MIKU | S L | Voice notes that bounce / bass drop ring / leek spin / concert: a stage rises and the beat launches everybody |
| rat_chef | Rat Chef | T M | Frying pan / pan fire breath / oil slick, burns / giant rat charge |
| suika | SUIKA IBUKI | B M | Chain fists / boulder / mist / turns giant |
| surfer | surf_kitsune_god | S L | Deagle / flash and dash / surf: speed becomes damage / bomb has been planted |
| test_gunner | THE REGULAR | S M | (was Test Gunner) a veteran who never left the bar: revolver / bottle rocket / slide / draws on everyone: high noon |
| test_mage_brawler | THE BARTENDER | B M | (was Test Mage-Brawler) glowing cocktail fists / shaker bomb / bar slide counter / Last Orders |
| trickshot | xX_360_N0SC0PE_Xx | S L | Sniper, stronger while spinning / tomahawk / 360 hop / airstrike montage |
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
| last_call | The Last Call | The bar itself: long counter, upper gallery, dance floor. Gimmick: the counter fires bar trays down its length |
| bazaar | Bazaar After Midnight | Moonlit desert market above a gorge, star pool, roof terrace. Gimmick: a sandstorm gust carries everybody along the square |
| pier | Last Ride Pier | Seaside funfair on stilts at sunset, big wheel, carousel. Gimmick: the runaway coaster train crosses the deck. Edges |
| midnight_slice | Midnight Slice | Pizza parlour with an oven as big as a house. Gimmick: lights out, the oven breathes in, then blows |
| lantern_shrine | Lantern Shrine | Floating islands with a mountain shrine at dawn. Gimmick: the great bell sends out rings of light to jump over. Edges |
| glass_ceiling | Glass Ceiling | Rainy rooftop offices at night. Gimmick: glass floor panes crack, fall and come back. Edges |
| concrete_disco | Concrete Disco | Illegal party in an abandoned cooling tower. Gimmick: lit floor tiles launch people on the drop |
| sublevel_nine | Sublevel Nine | Gallery round an underground reactor. Gimmick: gravity fails, then the core shocks the lower floor |
| bathtime | Bathtime | Toy-sized on the rim of a full bathtub. Gimmick: the plug is pulled and a whirlpool drags everybody in. Edges |
| broken_wing | Broken Wing | A crashed cargo plane bridging two icy cliffs. Gimmick: the wing tilts under weight. Edges |
| geyser_steps | Geyser Steps | Ochre hot-spring terraces in morning steam. Gimmick: geysers throw people between terraces. Edges |
| the_drop | The Drop | Small duel platform on chains over a furnace shaft. Gimmick: the outer segments fall away. Edges |
