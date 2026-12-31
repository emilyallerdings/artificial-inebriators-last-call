class_name PatchNotes
extends RefCounted
## What changed in each build, for the players. The newest comes first: add one at the top for every build that goes out.
## build: 0 for the one that is about to go out, because GitHub only picks its number then. It is shown with the number of
## the copy it runs in. When the next one is added, write in the number this one got (Releases page).
## notes: [heading, [lines]]

const BUILDS := [
	{"build": 0, "date": "December 30, 2026", "notes": [
		["Performance", ["Big fights run faster: sounds, sparks, trails and afterimages cost much less than before.",
			"Far fewer freezes the first time somebody uses a move. That work is now done while the match loads, so the first match after an update can take a little longer to start.",
			"Nothing about the fights themselves has changed."]],
	]},
	{"build": 49, "date": "December 30, 2026", "notes": [
		["New fighter: Master Yoda", ["80 health. Slow on foot, nearly twice as fast in the air, and he has three jumps.",
			"Lightsabre Strike (left mouse): 4, 4, 4 and 9 without slowing down. In the air every strike is a spin that hits everybody around him for 5.",
			"Deflect (hold right mouse): up to 3 seconds, on the run or in the air. Shots, bullets and rockets go back to whoever fired them. Blows, beams and explosions get through.",
			"Force Push (E): throws back everybody in front of him, up to 9 metres. 4 damage, and 18 more if they hit a wall.",
			"Ketamine (F): for 8 seconds nothing hurts yet. Every hit is spread over the 10 seconds after it.",
			"Maximum Pain I Must Endure (R): for 3 seconds nothing hurts or moves him, and all of that damage becomes a shield.",
			"Ult, 2001 Honda Civic: straight ahead over everybody in the way, 12 damage, and they come along on the bonnet. Into a wall with them for 28 more. Jump or dodge to get out early."]],
		["360 Noscoper", ["Chopper gunner: 15 health (was 65)"]],
	]},
	{"build": 48, "date": "December 30, 2026", "notes": [
		["AE86 TRUENO", ["Running into somebody at full speed takes 45% of their health (was 88%). Slower still does less."]],
		["Jotaro", ["Ora Rush (right mouse): goes wherever you aim, up and down too. He no longer falls while he winds up, and if he catches somebody in the air, both stay up there until it is over.",
			"Star Finger (E): reaches as far as you can see (was 16 metres), and is a little wider.",
			"JoJo Pose (R): nothing stuns him, grabs him or knocks him out of it any more. Hits still hurt."]],
	]},
	{"build": 44, "date": "December 30, 2026", "notes": [
		["Last Call Bar", ["The jukebox works. Stand right in front of it and hit it, and you can pick any song in the game. Everybody in the match hears it, online at the same moment.",
			"The fight goes on while you choose, and getting hit closes the list."]],
		["New fighter: LowTierGod", ["100 health.",
			"Lightning Bolt (left mouse): lightning from his hands, right where you aim, up to 20 metres. 5 damage each. Every third one comes down from the sky for 9 and hits everybody close to it.",
			"Rage (right mouse): he loses it and throws his controller. 18 damage, sends them flying, and it is hard to get out of the way of.",
			"You Should... NOW (E): everybody within 9 metres in front of him runs away for 1.6 seconds and is sad for 6: 15% less damage and speed. In a team match, aim at a teammate and he tells them to love themselves instead, which gives them a shield of 30.",
			"THIS GAME SUCKS (F): so he changes it. 12% more damage, 6% faster and 6% less damage taken until he dies, up to three times. Cooldown 40 seconds.",
			"Deny Child Support (Q): somebody within 14 metres grows up without him. 46 damage, half as much again if they are sad already, and they are sad afterwards.",
			"Animation Meme (R): he dances to his own meme, all 14 seconds of it. It does nothing. Move or get hit and he stops. The song is on the jukebox too."]],
		["AE86 TRUENO", ["Rebuilt. It is a real car now, like in the first Artificial Inebriators: gas and brake forward and back, steering left and right. It can't sidestep, dodge or turn on the spot, and nothing is aimed. 90 health (was 125).",
			"It hits people with itself. Run into somebody at full speed and 88% of their health is gone; slower does less, and at a crawl it only pushes them aside.",
			"Nitro (hold left mouse): faster, in the air too, for as long as the tank lasts.", "Handbrake (hold Shift, B on a controller): drift. It is there instead of the dash. That fills the nitro, and a long drift ends in a burst of speed.",
			"Jump to hop, and again in the air for a boost with a flip.", "Horn (right mouse), Oil Slick (E) and Overclock (R): push people away, slow them down, or GAS GAS GAS for 8 seconds.",
			"King Asgore (Q): he drives by himself for 8 seconds and runs everybody over. Whoever he hits lies flat for 2.5 seconds.", "Knock it out and the wreck rolls onto its roof and explodes. Get away from it.",
			"Bumper Tap, Tail Flick, Gutter Run, Inertia Drift and Tofu Delivery are gone."]],
	]},
	{"build": 43, "date": "December 30, 2026", "notes": [
		["King Dedede", ["He can't dodge while he charges the hammer. He can again as soon as he lets go."]],
	]},
	{"build": 42, "date": "December 30, 2026", "notes": [
		["Aiming", ["Shots, beams and throws now go exactly where the crosshair is, whatever they come out of. They used to fly past on one side, because the camera looks over the shoulder.",
			"Moves that land on the floor go where the crosshair is as well, instead of jumping to the nearest enemy.", "Thrown things (onion, tofu, boulder, plasma grenade, cigarette ends) come down on the crosshair as long as it is within reach.",
			"Aim help only counts when you just miss somebody. Aim at a head and it goes to the head.", "Filthy Frank: Hip Fire hits the middle of the crosshair, and Spread Shot scatters about half as much."]],
		["Grand Dad", ["100 health (was 125)", "GRAND DAD?! is now on the right mouse button. Caveman Club is gone.", "New ultimate, Grand Slam: one swing of the club. It does 6 damage, but it sends everybody in front of him flying, and they can't get out of it for 3 seconds. The first wall they hit does 45.", "New move, Bargain Bin (R): lobs a cartridge onto the floor where you look. After a second it turns invisible for everybody but you. Whoever comes within 2 meters sets off a burst of static: 10 damage to everybody around it, 80% slower for 0.2 seconds, and glitched, copies and all. Three at a time, 25 seconds each.", "Bowling Night: the balls have real physics now. They bounce off walls, off each other and off people, last 5 seconds (was 2.6), and can hit the same person again. A slow ball hurts less. Look up to lob one.",
			"Bootleg Cartridge: whoever it hits sees five more Grand Dads running around, throwing balls and screaming. Nobody else sees them, and nothing they do hurts. Hit one and it glitches out of existence. Hitting somebody with it also resets the cooldown of Bargain Bin.",
			"Footmobile: he now drives for 4 seconds (was 0.6) with a song of its own, goes where you look, and can run the same person over again after 1.5 seconds. Dodge to get out. Cooldown 10 seconds (was 6.5).", "New line when he comes into the match", "His cartridges have the right label now"]],
		["King Dedede", ["Hammer Swing (left mouse): the Jet Hammer is part of the main attack now. Let go within half a second for a normal swing. Keep holding, and the hammer cracks open and a real jet burns out of it, hotter in three stages. The hotter, the further it carries him and the harder it hits: 12 to 26 damage. No cooldown.",
			"Gordo Throw (right mouse): the Gordo is bigger and about half as fast, and hops along ahead until it meets somebody. 28 damage (was 12), and it throws them much further.",
			"Inhale (E): hold it, for up to 3 seconds. A huge cone of wind pulls in everybody up to 12 metres away while he walks at a quarter of his speed. Whoever reaches his mouth is swallowed. Let go, and they shoot out as a star that hits whoever is in the way. Turning back costs them 12 damage, and hitting a wall as a star 14 more.",
			"Super Dedede Jump (F): goes over 9 metres up and comes down like a meteor. Everybody around the landing is sent flying. Whoever is right under him is flattened: 18 damage, and half as fast for 2 seconds.",
			"New move, Waddle Dee (R): a Waddle Dee with a spear stays by his side and pokes whoever comes near for 6 damage. It has 35 health. Once it is beaten, the next one takes 12 seconds.",
			"Masked Dedede (Q): spins for 4 seconds (was under 2), faster and faster, and every hit does more damage than the last one. Then the finish."]],
	]},
	{"build": 41, "date": "December 30, 2026", "notes": [
		["Character select", ["Everybody has something to say when you pick them, and not always the same: every fighter has several recorded lines, picked at random"]],
		["Jotaro", ["JoJo Pose: the shield takes 33 damage (was 50). It recharges for 12 seconds (was 8), and only starts once the shield is gone."]],
		["Spy", ["Fixed a crash when he attacked out of a disguise while covered in the Rat Chef's oil"]],
		["360 Noscoper", ["Sentry gun: 25 health (was 150), and 2.4 damage per bullet (was 3)"]],
		["Linux", ["The game now updates itself under Proton and Wine too"]],
	]},
	{"build": 39, "date": "December 30, 2026", "notes": [
		["Sonic.exe", ["Spindash: every stage charges 1.5 times as fast, 2 seconds for all of it (was 3)", "Being hit no longer stops the spindash, neither while it charges nor while he rolls. Grabs still do."]],
	]},
	{"build": 38, "date": "December 29, 2026", "notes": [
		["New fighter: Spy", ["The Spy from Team Fortress 2. 100 health.",
			"Revolver / Trickstab: he shoots from afar and takes the knife from close up. Everything deals double damage from behind. When he raises the knife, somebody has their back to him.",
			"Stealth Watch (right mouse): invisible for 8 seconds, but he can't attack meanwhile. Press it again to come out sooner.",
			"Disguise (E): turns into a copy of another fighter in the match, name and health bar included, until he attacks. That attack deals double damage.",
			"Pornography of your Mother (F): throws down a file of photographs and stuns everybody nearby for 1.5 seconds",
			"Cigarette (R): gives back 15 health over 10 seconds, but takes 5 off his maximum health until he is knocked out. Smoke as many at once as you like.",
			"Right Behind You (Q): steps out behind somebody and stabs them for 80 damage. Watch for the smoke at your back."]],
		["Jotaro", ["Star Finger (E) is now two attacks: hit somebody with it to mark them, and the same button becomes Time Skip. Press it again within 8 seconds to appear behind them. Then it recharges for 8 seconds.",
			"Time Skip is no longer a move of its own", "New move, JoJo Pose (R): he strikes a pose, and if he holds it for one second he gets a shield of 50 health for 6 seconds. Dodging, being grabbed or sent flying ruins it. 8 seconds of recharge."]],
		["Koishi", ["Subconscious (E): she stays hidden for 7 seconds (was 3.5). Cooldown 18 seconds (was 10).", "Attacking no longer ends it. It shows her for a moment, then she is gone again, until the 7 seconds are over. Attacks out of hiding still do 25% more damage. Her ult does end it."]],
		["Updates", ["Updating downloads far less: only what really changed"]],
	]},
	{"build": 37, "date": "December 29, 2026", "notes": [
		["New fighter: Roaring Knight", ["The Knight from Deltarune, all black with a white outline and echoes trailing behind. Floats, moves in the frames of the game, turns into an orb to dodge and into static when he is hit. 100 health.",
			"Black Knife: cut, cut, cleave. The echo of each cut strikes once more.", "Swordfall (right mouse): click, and a big sword shoots straight out of you where you aim. Or hold it, aim at somebody to mark them, and let go: the sword comes at them from another side. Only you see who is marked.",
			"Black Wings (E): turns into a bird and shoots ahead. Whoever is in the way gets carried along until he cuts them loose.",
			"Ignore (F): damage numbers appear all around him, 999 each. He slices them, they turn into 000, and he gets back 75% of the health he lost in the last 3 seconds. While it is ready, everybody sees how much that would be: the violet part of his health bar.",
			"Red Lines (R): three long lines cross where you look and spin. Once they stop, they tear open.", "The Roaring (Q): stars come out of him in every direction, stop, turn red and burst. Then one long cut. He takes half damage during it."]],
		["Moving around", ["Everybody walks, dodges and dashes up small steps (up to 20 cm) instead of getting stuck on them"]],
		["Kill steals", ["Better at telling what a kill steal is: two or more people are in the middle of a fight, one of them is down to about 10% health, and somebody who had no part in it comes in and takes the kill.",
			"Finishing off somebody who has already won their fight is not a kill steal, and neither is getting the kill in a fight you were part of."]],
		["Zangief", ["Iron Muscle: he takes 75% damage (was 50%), and he can be grabbed during it. Knockback still does nothing to him."]],
		["360 Noscoper", ["Akimbo Scorpions: 1.1 damage per bullet (was 1.5)"]],
	]},
	{"build": 36, "date": "December 29, 2026", "notes": [
		["New fighter: Sonic.exe", ["He gathers speed for four seconds, stops dead, and his legs do not bend that way. 100 health.",
			"A claw out of his chest for 3, 3 and 10. The string breaks if a blow misses or somebody hits him.",
			"Spindash: hold for up to 3 seconds, for 5 to 25 damage. The longer, the faster and further, and the harder to steer. Being hit stops the charge.",
			"Jump Pad: throws anybody 10 metres up. From up there his claw strikes below him, and the spindash slams straight down.",
			"Goner: something that used to be Miles comes for the nearest player", "Chomp: a bite right in front of him that stuns for half a second",
			"Ult, Transform: 12 seconds as something larger that eats people and takes only a quarter of the damage. Mash jump to get out."]],
	]},
	{"build": 35, "date": "December 29, 2026", "notes": [
		["Bots", ["Every difficulty but Liver Cirrhosis now has the same health, damage, speed and cooldowns as you. A higher difficulty only plays better.",
			"Straight Edge no longer hits weakly, but often just stands around", "Slammed and Blackout go for whoever is nearly beaten or caught out, and no longer dodge attacks that would miss them anyway",
			"Vegetable and Liver Cirrhosis are as they were"]],
		["Character select", ["Suika, Jerma985 and 360 Noscoper now face the same way as everybody else"]],
	]},
	{"build": 34, "date": "December 29, 2026", "notes": [
		["Ogreman is now Shrek", ["He has lines of his own when he arrives, throws his onion, uses his ultimate and dies", "Get Out! is now called Shrek Roar, and sounds like it", "Layers, Mud Bath and There and Back no longer send whoever they kill flying. Belly Bump now does."]],
		["Master Chief", ["A new, far more detailed model"]],
		["Square One", ["Random no longer picks this map. You can still choose it yourself."]],
	]},
	{"build": 33, "date": "December 29, 2026", "notes": [
		["Spawns", ["New spawns on every map except Wilderness and the two Meme Kits. They use far more of each map, and nobody starts right next to somebody else any more.",
			"Every match starts in different places, and you no longer come back where somebody just did.", "On the big maps the fight can now start anywhere: on the school's roof, in the jungle of Summoners Rift, in Lumbridge's fields."]],
		["Lumbridge and Wilderness", ["Fast attacks no longer push people through the ground"]],
		["360 Noscoper", ["On the big maps, the chopper gunner, predator missile and nuke now go where most people are"]],
	]},
	{"build": 32, "date": "December 29, 2026", "notes": [
		["360 Noscoper", ["In the air he looks around twice as fast as on the ground (was 1.5 times), and the aim help is stronger, most of all up there", "A 360 also counts standing on the ground: turn all the way round in one quick go, then shoot within a second and a half", "Wunderwaffle: a 360 counts for it, too, with 3.6 times the damage to everybody in its way", "He always faces and aims where the camera points", "Intervention: a thinner, fainter trail", "\"Oh baby, a triple\" is only heard at his third kill in one life"]],
	]},
	{"build": 31, "date": "December 29, 2026", "notes": [
		["360 Noscoper", ["Chopper gunner: shells hit half a metre further around them", "New hitmarker sound: Scorpions, Intervention, sentry gun, RC car, Predator missile, chopper gunner and nuke",
			"A 360 headshot kill with the Intervention, a 360 kill with the tomahawk, or a tomahawk headshot from over 30 metres now has a song",
			"He has a message for whoever he kills",
			"Dew and Doritos is now called Smonk, with a new animation and a much harsher green. One of three pictures bounces around instead of the MLG logo, and with the cat the screen flashes in all colours", "No more words popping up from his attacks", "The Intervention has a new shot", "Care Package: a new sound, and the name of what was in it at the top of his screen",
			"Tactical nuke: he launches it himself with the fire button. Everybody hears \"Tactical nuke incoming\" then, and only then"]],
		["Attack showcase", ["Shows the cooldown of every ability"]],
		["Kled", ["His voice lines are about half as loud"]],
	]},
	{"build": 29, "date": "December 29, 2026", "notes": [
		["New fighter: Ogreman", ["A big green ogre who wants everybody off his swamp. 150 health, a long arm and a longer belly.",
			"Layers, an onion that bursts with every bounce, Swamp Stampede, a roar that clears the room, and a Mud Bath that slows everybody but him", "Ult, My Swamp: the ground holds on to your feet, and then he lands on you"]],
		["Deaths", ["Everybody has a death animation of their own, for when they are killed on the spot. OSRS PK'er's is straight out of Old School RuneScape.",
			"Most basic attacks and some specials no longer send whoever they kill flying. Big hits still do.", "When you are knocked out, the camera stays with your body."]],
		["360 Noscoper", ["Tactical nuke: throws everybody much farther, in flames", "\"Tactical nuke incoming\" is only heard when it really is one"]],
	]},
	{"build": 28, "date": "December 29, 2026", "notes": [
		["Main menu", ["New button, Check for Updates: looks for a new version right away, without restarting the game."]],
	]},
	{"build": 26, "date": "December 29, 2026", "notes": [
		["Kill steals", ["When somebody takes a kill that was yours, everybody sees it at the top of the screen: who stole it, who got killed and who got robbed.", "Whoever got robbed gets 30% ult charge.",
			"It counts as stolen if you did at least 40% of the victim's health in the last 10 seconds, and the one who got the kill did half of that or less."]],
		["Koishi", ["Ult: catches people sooner, in a bigger circle, and also those who run into it a moment later", "Nothing can stop her ult, and nobody can knock her out during it.", "People who can't be grabbed now take the damage where they stand.",
			"Growing Pain (right mouse): easier to hit, reaches 0.6 metres further to each side"]],
		["Tyler1", ["Spinning axes turn a little towards people they would just miss"]],
		["360 Noscoper", ["Chopper gunner: 8.5 damage per shell (was 7)"]],
	]},
	{"build": 25, "date": "December 29, 2026", "notes": [
		["New", ["Patch notes, right here in the main menu."]],
		["The World", ["The match clock and respawn timers stop while time is stopped."]],
		["Zangief", ["Health: 150 (was 125)", "Bolshoi Storm Buster: 80 damage (was 45)", "Once he has grabbed somebody, nobody can knock him out of the Helicopter Slam or his ult.",
			"Chalk Wall is gone. New move, Iron Muscle: for 3 seconds he takes half damage and can't be moved, stunned or grabbed."]],
		["Jotaro", ["Once Ora Rush catches somebody, nobody can knock him out of it."]],
		["Yani Neko", ["Cat Scratch: 1 metre more range and 1 more damage per hit", "The Whole Carton: 2 more damage each time the smoke hurts"]],
		["Mt Foxtrot", ["CEO Mindset: 18 metre range (was 13)"]],
		["Jerma985", ["AA EE OO: 7.2 damage (was 9), and a pause of about a second between shouts", "Peep the Horror: 40 damage (was 50)"]],
		["360 Noscoper", ["Chopper gunner: 15 seconds (was 44), flies 15 metres lower and circles twice as fast", "Tactical nuke: 2% of care packages (was 5%)"]],
	]},
	{"build": 24, "date": "December 29, 2026", "notes": [
		["Install", ["No more update key. Installing and updating just works."]],
		["360 Noscoper", ["Intervention: fires after 0.75 s (was 1.5 s), 15 damage to the body and 35 to the head (was 10 and 30)", "Cross-Map Tomahawk: 12 and 20 damage (was 7 and 15)",
			"Looks around 50% faster in the air", "Sentry gun: 150 health (was 60), and it stays its full 30 seconds even if he is knocked out", "RC car: he can't be targeted or hurt while he drives it",
			"Predator missile: can be aimed straight down", "Wunderwaffle: 9 shots (was 6)"]],
		["Jerma985", ["AA EE OO: 9 damage (was 11.25)"]],
		["OSRS PK'er", ["Granite Maul: 21 damage (was 26)"]],
		["Flowery", ["Health: 100 (was 110)", "Louder ult music"]],
		["Suika", ["Mt. Ooe: 14.4 damage (was 18)", "Missing Power: 15.4 damage when she grows (was 22.4), and 40% more damage while giant (was 60%)"]],
	]},
	{"build": 22, "date": "December 29, 2026", "notes": [
		["New fighter: Kled", ["Rides in on Skaarl. When her health runs out she bolts, and he fights on alone on foot. Land hits to win back her courage, and she returns.",
			"Beartrap on a Rope, Jousting, Violent Tendencies, Mushroom Juice, and a charge that hits harder the longer the run"]],
		["360 Noscoper", ["All new: Akimbo Scorpions, an Intervention that never scopes in, and a tomahawk. Headshots hurt more, and after a full turn in the air a shot does 3.6 times the damage.",
			"Dew and Doritos: twice as fast, and the guns fire at once", "New ult, Care Package: sentry gun, Predator missile, chopper gunner, RC car, Wunderwaffle or, rarely, a tactical nuke",
			"A little aim help for people playing him, and a smarter computer player"]],
		["Zangief", ["New ult, Bolshoi Storm Buster: a piledriver with its own show"]],
		["Gorilla World", ["A child gets into the enclosure now and then. Don't hit him.", "The cutscene can be turned off when you set up a match", "A bamboo fence shows where the map ends"]],
	]},
	{"build": 19, "date": "December 28, 2026", "notes": [
		["Controls", ["Hold a button while its move recharges, and it goes off as soon as it is ready", "After being sent flying you get back in control by yourself after about a second"]],
		["Jerma985", ["One click is all of AA EE OO, or all of Audio Jungle", "Peep the Horror: if nobody looks, it takes him", "985: really 985 of him. He can walk meanwhile, and they run on if he is knocked out.",
			"Every food has its own glow: coffee blue, Cheetos orange, chicken green", "If he knocks himself out, it counts for whoever hit him last"]],
		["Flowery", ["Health: 110 (was 100)", "More damage on most moves, and Jarona is ready sooner"]],
		["The Droyd", ["Less damage from his basic attack and Plasma Beam"]],
		["OSRS PK'er", ["Whip: 13 damage (was 15)", "Granite Maul: 26 damage (was 31)"]],
		["Rat Chef", ["The tortilla holds people in place for 2 seconds", "Only he can see where his giant rat is aimed"]],
		["Fixed", ["A crash on Yandere High"]],
	]},
	{"build": 18, "date": "December 28, 2026", "notes": [
		["New fighter: Jerma985", ["Straight from the green screen: AA EE OO, a cloud of gas, a cartwheel, Loot Get, Peep the Horror, and 985 of him."]],
	]},
]


## The number of one of them in this copy, 0 if it has none yet (in the project folder).
static func number(i: int) -> int:
	return int(BUILDS[i].build) if int(BUILDS[i].build) > 0 else UpdateConfig.build_number()


static func title(i: int) -> String:
	return "BUILD %d" % number(i) if number(i) > 0 else "NEXT BUILD"
