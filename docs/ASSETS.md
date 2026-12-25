# Asset conventions

## What may come from the old game
`C:\Games\artificial-inebriators-remake` (read only). **Only character models and audio downloaded from the internet or handed over
by the owner.** Nothing homemade: no generated models, weapons, textures, icons, sounds, speech, animations, scenes or code.

## Folders
| Path | What |
|---|---|
| `assets/fighters/<id>.glb` | One fighter's body. Extra bodies: `<id>_<thing>.glb` (`jotaro_star_platinum`, `kira_killer_queen`, `ae86_asgore`, `verity_true`) |
| `assets/weapons/<thing>.glb` | Held things and thrown things |
| `assets/npc/<thing>.glb` | Reimu, Gopnik, SCP-173, rat |
| `assets/audio/voice/<id>/<event>_<n>.ogg` | A fighter's recorded lines |
| `assets/audio/sfx/<id>/<event>_<n>.ogg` | A fighter's own effects |
| `assets/audio/common/<event>_<n>.ogg` | Shared effects (hits, whooshes, steps, explosions, interface) |
| `assets/audio/music/{menu,match,map_<map id>,ult_<fighter id>}_<n>.ogg` | Music |
| `assets/audio/announcer/<line>.ogg` | Announcer recordings |
| `docs/CREDITS.md` | Every file from outside: where from, author, licence |

## Fighter models
- glTF binary, metres, feet at the origin, **faces +Z**, left side on +X, Y up. No animations in the file.
- Skeleton: the bones of `DEF-hips, DEF-spine.001-.003, DEF-neck, DEF-head, DEF-shoulder/upper_arm/forearm/hand.{L,R}` (plus optional
  fingers `DEF-f_{index,middle,ring,pinky}.0{1,2,3}.{L,R}`, `DEF-thumb.0{1,2,3}`), `DEF-thigh/shin/foot/toe.{L,R}`, under `root`.
  Rest pose is a **T-pose**: arms straight out to the sides, palms down. The game animates in model axes relative to that rest pose,
  so bone roll does not matter, but the rest pose does.
- 2,000-40,000 triangles, textures at most 2048 px, one skin. Real PBR materials: base colour, roughness, metallic,
  normal map where it helps, emission for things that glow. Unlit or plastic-looking downloads get sensible roughness (about 0.6-0.9).
- Vehicles and orbs (`ae86`, `verity`) have no skeleton; moving parts are separate named nodes (`Wheel_FL`, `Wheel_FR`, `Wheel_RL`, `Wheel_RR`).

## Weapons
Origin at the grip, **+Z is forward** (blade tip, muzzle), +Y is up. Real size in metres, under 3,000 triangles.

## Look
Stylised realism (see DESIGN.md): believable materials and light on slightly exaggerated shapes. **No outlines, no cel shading.**
Bevel hard edges so they catch light. Give cloth, leather, skin, fur, wood and metal their own roughness and a fine normal map or
baked detail. Avoid flat single-colour surfaces, and avoid noise. It must look clearly better than the old game, not like it.
