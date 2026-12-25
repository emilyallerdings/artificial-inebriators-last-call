# Weapons and thrown things (made by `weapons_b.py`)

`assets/weapons/<name>.glb`, metres, origin at the grip, +Z forward, +Y up, under 3,000 triangles.
Rebuild: `bash src_art/fighters_b/run.sh weapons_b.py [names]`; add `look` to only render what is on disk.
Fighter ids are the ones of `src_art/fighters_b` (see the table at the end).

| Name | What it looks like | Meant for |
|---|---|---|
| tile_sword | Blade of glazed red, orange and cream tiles in a brass channel, 1 m | kiln_mason |
| bomb_crate | 0.8 m wooden crate with stars, firework rockets and a lit fuse (origin in the middle) | kiln_mason |
| anvil | Rusty anvil with a polished face, 0.9 m long (origin in the middle) | kiln_mason |
| branch_club | Gnarled mossy branch, thick end forward, one sprouting leaf | stumpkin |
| harpoon_rifle | Long wooden gun with brass bands, harpoon tip and a glowing signal lamp as a sight | lightkeeper |
| stake | Iron-ringed wooden stake with a steel point and red rag | lightkeeper |
| ghost_gull | Pale ghost gull, 0.5 m; nodes `Wing_L`, `Wing_R` turn at the shoulders | lightkeeper |
| bottle_staff | Copper pipe staff curling round a glowing flask; held in the middle | brewmaster |
| whip_handle | Plum leather grip, brass ends, start of a braided lash (draw the lash in game) | boar_knight |
| boar_spear | Leaf-bladed spear with stop bar and red streamer, 2 m | boar_knight |
| tavern_greatsword | Huge sword with a ram-horn guard and a glowing green stone | boar_knight |
| bone | Cracked bone, 0.5 m (origin in the middle) | osso |
| ram_skull_cannon | Floating ram skull, 0.9 m, glowing eyes, brass throat; node `Jaw` opens; fires to +Z | osso |
| captcha_box | 1.1 m cage with tick-box signs (origin in the middle of its floor) | lumo |
| cartridge | Worn game cartridge with a sunset label, 0.16 m, thrown flat | free |
| sticky_flask | Glowing pink bottle grenade with rubber suckers | free: sticky grenade |
| keg_maul | Steel-hooped beer keg on a pole with a tap, two-handed | free: big hammer |
| ember_brand | Black hilt, blade of three glowing tongues of fire | free: fire sword |
| knife | Bowie knife with rosewood grip | free |
| rose | Violet rose on a stem | free |
| sea_mine | Teal spiky ball with a grumpy porthole eye, 0.7 m (origin in the middle) | free: ball to bat |
| baseball_bat | Ash bat, black tape, burnt rings, 0.95 m | free |

## Fighters of this folder
Original characters; each fills the slot of the roster entry in the last column.

| id | Name | Who | Slot in DESIGN.md |
|---|---|---|---|
| kiln_mason | KILN MASON | Walking brick kiln of a builder, fire in the belly | steve |
| osso | OSSO | Lanky ram-skulled skeleton in a mustard poncho, one burning eye | sans |
| stumpkin | STUMPKIN | Grumpy mossy tree stump on root feet | tung_sahur |
| lightkeeper | THE LIGHTKEEPER | Drowned lighthouse keeper in a storm coat | vindicta |
| brewmaster | THE BREWMASTER | Pot-bellied brewer with a copper still on his back | wise_old_man |
| boar_knight | SIR TUSKER | Knight in a boar-faced helm and crimson tabard | pker |
| vesper | VESPER | Tired moth woman on the night shift | yani |
| lumo | LUMO | Floating moody glass lamp with two gloves | verity |
| lumo_true | LUMO UNSHADED | Its true form: a tall wire-thin thing wearing the broken shade | verity_true |
