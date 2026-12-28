# What was wrong with the old game, and what this one does instead

Based on the old project's code, its balance and bot-duel tests, its screenshots and the owner's own play feedback.
Points marked *(judgement)* are opinions; the rest can be looked up in the old project.

## The short version

The old game was a hero shooter wearing 31 costumes. It had a huge amount of **content** and very little **feel**.
People died in seconds to things they could not read, on maps built for a different game, and hitting someone hardly
felt like anything. More content could not fix that.

## What was wrong

| # | Problem | Evidence | What it did to the fun |
|---|---|---|---|
| 1 | **Hits have no weight.** | No hit-stop anywhere in the old core code. A hit was a number, a spark and a small shove. | Zangief and Miku feel the same to land a hit with. *(judgement)* |
| 2 | **Fights end before they start.** | The balance test allowed kills from 2.5 s; duels typically ran 4-6 s. Two of Dedede's hammer swings are 150 damage against characters with 130-200 health. | No back and forth, no comebacks, no time to use a kit. You die, then read what killed you. |
| 3 | **Shooters win, brawlers walk.** | Melee reached 2-4 m, rifles the whole map. The game patched this with a hidden "Closing In" buff for being shot at. The owner reported the same imbalance. | Half the roster spends the match running at people. |
| 4 | **Too many buttons and too much text.** | Up to six moves each plus a shared dash, double jump, slide and crouch; charge, hold, tap, toggle and per-character resource bars. Many moves need a paragraph to explain (PKer, Sans, Kira). | Nobody learns 31 kits. Friends press one button and die. |
| 5 | **Rules nobody can see.** | KARMA, Eyes, Runes, prayers, Drowsy stacks, blue and orange bones, five kinds of armour, shields, and status effects in 154 content files. | Losing feels random. |
| 6 | **Losing control all the time.** | Stuns, roots, silences, blackout, flash, nausea and spun cameras on most kits; several ultimates stun the whole map. | The least fun thing in a party game is not being allowed to play. |
| 7 | **Maps from other games.** | Dust 2, Nuketown and Valhalla copied at shooter scale: long sight lines, small rooms, low ceilings, narrow doors. | Long walks, dead ends, camera jammed into walls, and more help for shooters. |
| 8 | **The map does not take part.** | Hazards were saws and fire jets placed at the side. Walls, ledges and height did nothing for you. | No stories. "I threw him into the toilet" never happened. |
| 9 | **Everybody moves the same.** | One stock library of 46 animations shared by the whole roster. | A gorilla, a pop idol and a skeleton run and punch alike. |
| 10 | **Art that does not belong together.** | Ripped models, mannequin-like generated bodies and photo textures under one realistic light. | It looks like a test level, however good each part is. |
| 11 | **A crowded screen.** | Health, shield, armour type, two ammo counters, up to six named buttons, a resource bar, scoreboard and centre text, all in a quarter of a screen in split screen. | You read the HUD instead of the fight. |
| 12 | **Too much machinery.** | About 60,000 lines and 326 scripts. The host re-ran everybody's full kit online. | Every change broke something else, so the game got content instead of polish. |

What was **good** and stays as an idea: the roster's jokes, the drinks theme, ridiculous ultimates, the voice clips and
music, any mix of people and bots, and friends-only online through Steam.

## What the new game does

**LAST CALL is a 3D arena brawler: launch your friends across the room.** Not a shooter.

1. **Every hit is an event.** Hit-stop, camera kick, flying sparks and dust, a sound that fits. Heavy hits *launch*.
2. **The lower your health, the farther you fly.** Everyone understands it at once, and the end of every fight is a home run.
3. **The room is a weapon.** Being launched into a wall hurts more, furniture smashes, kegs fly when hit, and most maps have an edge to be thrown off.
4. **Four moves, one button each:** Attack, Special, Trick, Ultimate. Jump and Dodge are the same for all. Each move fits in one sentence.
5. **12-18 seconds of real fighting per knockout.** A good combo takes a quarter of your health, never all of it.
6. **Closing the distance is built in.** Attacks lunge to a target you aim at, a dodge gets you out of the way of a shot, and ranged hits deal little damage and never launch by themselves.
7. **You keep control.** No blackouts, no silences, no long stuns. The longest hold is 1 s, and chains of hits always end in a launch that sets you free.
8. **Drinks, not upgrades.** One drink at a time appears in the middle of the map and everybody runs for it. Effects are short, loud and visible.
9. **Small, open arenas with one big gimmick each** that everyone sees coming. No ceilings in the way of the camera, no dead ends, a fight within 5 s of spawning.
10. **One light.** Real materials under strong, coloured, film-like light, the same for every fighter, so a Halo soldier and a
    Kirby king belong in the same picture. Every map has its own mood instead of flat daylight on tiled boxes.
11. **Everybody moves like themselves.** New animation made of strong, held poses, with own stances and own attacks.
12. **Small code.** A fighter is one file, a map is one file. Each player's own machine runs their fighter online, so controls never lag.

## How we will know it worked

| Goal | Check |
|---|---|
| Fights last | Bot matches: median time from first hit to knockout 8-20 s |
| No useless or unbeatable fighter | Bot matches: nobody below 30 % or above 70 % wins (a sanity check, not fine tuning) |
| No walking simulator | Bot matches: first hit within 8 s of spawning, typically |
| The room matters | At least a quarter of knockouts involve a wall, an edge, a prop or the map's gimmick |
| Readable | A new player can say what each move does after using it once (needs people to test) |
| Smooth | 60 frames a second with four views on the owner's PC |
