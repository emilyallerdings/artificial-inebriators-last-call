"""Which recording becomes which sound (see clean_sounds.py).
A source is a path without its ending: plain ones lie in the fighter's own folder of the old project (content/characters/<id>/), "C:" is
content/, "P:" is art_src/personal/, "A:" is assets/audio/. (source, {options}): at/to = cut in seconds, max = longest length,
speed = played faster or slower, back = reversed, mix = further sources laid on top, gain = dB against the rest of its kind."""

CHIEF = "P:halo/Master Chief/%s_mas"

FIGHTERS = {
    "ae86": {
        "spawn": ["sfx/spawn__1"], "kill": ["sfx/horn__1"], "death": ["sfx/death__1"], "trick": ["sfx/nitro_ram__1"], "ult": ["sfx/asgore__1"],
        "taunt": ["sfx/horn__1"],
        "sfx": {"horn": ["sfx/horn__1"], "crash": ["sfx/death__1"], "nitro": ["sfx/nitro_ram__1"], "speed_chime": ["sfx/overclock__1"], "slip": ["sfx/oil_slick__1"]}},
    "cruelty": {
        "spawn": ["sfx/spawn__1"], "kill": ["sfx/kill__1", "sfx/kill__2"], "hurt": ["sfx/hurt__%d" % i for i in range(1, 6)], "death": ["sfx/death__1"],
        "ult": ["voice/ceo_mindset__r1"], "taunt": ["sfx/kill__2"],
        "sfx": {"shot": ["sfx/kh_r5__%d" % i for i in (1, 2, 3)], "reload": ["sfx/reload__1"], "slots": ["sfx/market_crash__1"], "hook": ["sfx/grappendix__1", "sfx/grappendix__2"],
                "flesh": ["sfx/organ_harvest__1", "sfx/organ_harvest__2"], "eat": ["voice/organ_harvest__r1"], "implant": ["sfx/ceo_mindset__1"],
                "elevator_bell": ["sfx/spawn__2"], "boost": ["sfx/air_jump__1"], "jump": ["sfx/jump__1", "sfx/jump__2"], "step": ["sfx/step__1"], "kick": ["P:audio_src/cruelty/kick"],
                "slot_spin": ["C:shared/audio/slot_spin"], "slot_win": [("C:shared/audio/slot_win", {"max": 4})], "jackpot": [("C:shared/audio/slot_jackpot", {"max": 5})],
                "sad_trombone": ["C:shared/audio/slot_lose"]}},
    "dedede": {
        "spawn": ["sfx/spawn__1"], "kill": ["voice/kill__r1"], "death": ["sfx/death__1"], "trick": ["sfx/gordo_toss__1"], "ult": [("voice/super_dedede_jump__r1", {"max": 5})],
        "taunt": [("voice/big_dance__r1", {"max": 4})],
        "sfx": {"hammer": ["sfx/hammer__1"], "big_hit": ["sfx/forward_smash__1"], "warp_star": ["sfx/super_dedede_jump__1"], "dance": ["sfx/big_dance__1"]}},
    "expand_dong": {
        "spawn": ["sfx/spawn__1", "sfx/spawn__2"], "kill": ["sfx/kill__1", "sfx/kill__2"], "hurt": [("sfx/hurt__1", {"max": 1.4})], "death": [("sfx/death__1", {"max": 4}), "sfx/death__2"],
        "special": ["sfx/expand_dong__1"], "ult": ["sfx/expansion_pak__1"], "taunt": [("sfx/expand_dong__2", {"max": 4})],
        "sfx": {"coconut_gun": ["sfx/coconut_shooter__1"], "pie": ["sfx/coconut_cream_pie__1"], "barrel": [("sfx/barrel_blast__1", {"max": 3}), "sfx/barrel_blast__2"],
                "boing": ["sfx/big_pink_dildo__1"]}},
    "flandre": {
        "spawn": ["sfx/spawn__1"], "death": ["sfx/death__1"],
        "sfx": {"sword": ["sfx/laevateinn__1"], "critical": ["sfx/kyuu_destroy__1"], "destroyed": ["sfx/kyuu_crush__1"], "bats": ["sfx/bat_swarm__1"],
                "spell_card": ["sfx/reappear__1"], "four_of_a_kind": ["sfx/four_of_a_kind__1"], "lightning": [("sfx/and_then_none__1", {"max": 4})],
                "crystal": ["sfx/starbow_crystal__1"], "sparkle": ["sfx/starbow_break__1"]}},
    "freddy_fazbear": {
        "spawn": ["sfx/spawn__1", ("C:npcs/freddy/voice/spawn__r1", {"max": 4})], "kill": [("C:npcs/freddy/voice/kill__r1", {"max": 4}), ("C:npcs/freddy/voice/kill__r2", {"max": 4})],
        "death": ["sfx/death__1"], "special": ["sfx/jumpscare__1"], "ult": ["sfx/power_outage__1"], "taunt": [("C:npcs/freddy/voice/kill__r2", {"max": 4})],
        "sfx": {"bite": ["sfx/bite__1"], "jumpscare": ["sfx/jumpscare__1", "C:npcs/freddy/voice/jumpscare__r1"], "power_down": ["sfx/power_down__1"], "vent": ["sfx/vent_sprint__1"],
                "music_box": ["sfx/power_outage__1"], "six_am": ["C:npcs/freddy/voice/death__r1"]}},
    "grand_dad": {
        "spawn": ["sfx/spawn__1"], "kill": ["sfx/kill__1", "sfx/kill__2"], "death": ["sfx/death__1"], "trick": ["sfx/footmobile__1"], "ult": ["sfx/grand_dad_ult__1"],
        "taunt": ["sfx/grand_dad_scream__1", "sfx/grand_dad_scream__2", "sfx/bootleg_cart__1"],
        "sfx": {"bonk": ["sfx/stone_club__1"], "strike": ["sfx/bowling_ball__1"]}},
    "harambe": {
        "spawn": ["sfx/spawn__1"], "kill": ["sfx/doll_swing__1"], "death": ["sfx/death__1"], "trick": ["sfx/vine_swing__1"], "ult": ["sfx/silverback_rage__1"], "taunt": ["sfx/chest_beat__1"],
        "sfx": {"chest_beat": ["sfx/chest_beat__1"], "slam": ["sfx/ground_slam__1"], "wilhelm": ["sfx/doll_toss__1"], "roar": ["sfx/silverback_rage__1"], "monkeys": ["sfx/doll_swing__1"]}},
    "jotaro": {
        "spawn": ["voice/spawn__r1", "voice/spawn__r2"], "kill": ["voice/kill__r1", "voice/kill__r2", "voice/kill__r3"], "death": ["voice/death__r1"], "special": ["sfx/ora_barrage__1"],
        "trick": ["sfx/star_finger__1"], "ult": ["voice/za_warudo__r1", "voice/za_warudo__r2"], "taunt": ["voice/summon_star_platinum__r1", "voice/kill__r2"],
        "sfx": {"punch": ["sfx/hit__1", "sfx/hit__2", "sfx/hit__3"], "ora": ["sfx/jotaro_punches__%d" % i for i in (1, 2, 3, 4)], "ora_rush": ["sfx/ora_barrage__1"],
                "ora_final": ["sfx/ora_barrage_end__1", "sfx/jotaro_punches_3__1"], "stand": ["sfx/summon_star_platinum__1"], "leap": ["sfx/stand_leap__1"], "menacing": ["sfx/spawn__1"],
                "time_stop": ["audio/za_warudo"], "time_resume": [("audio/za_warudo", {"back": True})]}},
    "kira": {
        "spawn": ["sfx/spawn__1"], "kill": ["sfx/kill__1", "sfx/kill__2"], "death": [("sfx/death__1", {"max": 5})], "special": ["sfx/first_bomb__1"], "trick": ["sfx/sheer_heart_attack__1"],
        "ult": ["sfx/bites_the_dust__2", ("sfx/bites_the_dust__1", {"max": 6})], "taunt": ["sfx/kill__2"],
        "sfx": {"punch": ["sfx/killer_queen__1"], "plant": ["sfx/killer_queen_4__1"], "click": ["sfx/first_bomb__2"], "boom": ["sfx/blast_step__1"], "stand": ["sfx/spawn__2"],
                "meow": ["sfx/stray_cat__1"]}},
    "koishi": {
        "spawn": ["sfx/giggle__1"], "kill": ["sfx/giggle__2"], "hurt": ["sfx/noticed__1"], "death": ["sfx/death__1"], "ult": ["sfx/call_connect__1"], "taunt": ["sfx/giggle__1", "sfx/giggle__2"],
        "sfx": {"knife": ["sfx/knife_1__1", "sfx/knife_2__1", "sfx/knife_3__1"], "rose": ["sfx/subterranean_rose__1"], "petals": ["sfx/embers_of_love__1"], "vanish": ["sfx/unconscious__1"],
                "appear": ["sfx/spawn__1"], "ring": ["sfx/ring__1"], "spell_card": ["sfx/mary_call__1"], "surprise": ["sfx/surprise__1"], "power": ["sfx/super_ego__1"],
                "hit": ["sfx/hit__1"], "defeat": ["sfx/kill__1"]}},
    "marisa_bot": {
        "spawn": ["voice/spawn__r1", "voice/spawn__r2"], "kill": ["voice/kill__r1", "voice/kill__r2", "voice/kill__r3"], "hurt": ["voice/hurt__r1", "voice/hurt__r2"], "death": ["voice/death__r1"],
        "special": ["voice/laser_grenade__r1"], "trick": ["voice/broom_flight__r1"], "ult": ["voice/fentanyl_reactor__r1"], "taunt": ["sfx/spawn__1"],
        "sfx": {"star": ["sfx/star_shot__1"], "spark": ["sfx/laser_grenade__1"], "master_spark": ["audio/master_spark", "audio/ultimate_start"], "broom": ["sfx/broom_flight__1"],
                "sweep": ["sfx/broom_smack__1"], "destroyed": ["sfx/death__1"]}},
    "master_chief": {
        "spawn": ["sfx/spawn__1"], "kill": [CHIEF % n for n in ("020la_150", "050lb_020", "070lc_070", "110lb_060", "130la_050")], "death": ["sfx/death_line__1", "sfx/death_line__2"],
        "taunt": [CHIEF % n for n in ("020la_210", "050lb_250", "070lc_030", "070lc_180", "100lc_040", "120la_150", "120lb_220")],
        "sfx": {"rifle": [("sfx/battle_rifle__%d" % i, {"max": 1.8}) for i in range(1, 8)], "reload": ["sfx/reload__%d" % i for i in (1, 2, 3)], "throw": ["sfx/plasma_grenade__1"],
                "armed": ["sfx/grenade_armed__%d" % i for i in (1, 2, 3)], "grenade_boom": ["sfx/grenade_explode__%d" % i for i in (1, 2, 3, 4)], "bubble_up": ["sfx/bubble_deploy__1"],
                # Made by hand from P:halo/Plasma Grenade: grenade_fuse (plasma_detonation_start 6.5 dB louder), grenade_stick (drop_soft with armed on top).
                "bubble_down": ["sfx/bubble_collapse__1"], "hammer": [("sfx/gravity_hammer__%d" % i, {"max": 3}) for i in (1, 2, 3)],
                "hammer_swing": ["P:halo/Gravity Hammer/fp_hammer/hammer_melee/hammer_melee%d" % i for i in (1, 2, 3)],
                "hammer_ready": ["P:halo/Gravity Hammer/fp_hammer/hammer_ready/hammer_ready%d" % i for i in (1, 2, 3)], "zoom_in": ["sfx/zoom_in__1"], "zoom_out": ["sfx/zoom_out__1"]}},
    "miku": {
        "spawn": ["voice/spawn__r1"], "kill": ["voice/kill__r1"], "hurt": ["voice/hurt__r1"], "death": ["voice/death__r1"], "trick": ["sfx/leek_spin__1"],
        "taunt": [("sfx/world_is_mine__1", {"max": 4}), ("voice/world_is_mine__r1", {"max": 4})],
        "sfx": {"note": ["sfx/voice_wave__1"], "bass_drop": ["sfx/bass_drop__1"], "glitch": ["sfx/glitch_step__1"]}},
    "pker": {
        "spawn": ["C:characters/wise_old_man/sfx/teleport__1"], "kill": ["C:characters/wise_old_man/sfx/spawn__1"], "hurt": ["P:retired_sfx/pker/sfx/dark_bow__1"], "death": ["C:characters/wise_old_man/sfx/death__1"],
        "sfx": {"whip": ["sfx/whip__1"], "whip_crack": ["sfx/whip_crack__1"], "spear": ["sfx/dragon_spear__1"], "stun": ["sfx/dragon_spear_hit__1"], "godsword": ["sfx/ags_spec__1"],
                "ice": ["sfx/ice_barrage__1"], "freeze": [("sfx/freeze__1", {"max": 4})], "blood": ["sfx/blood_barrage__1"], "prayer_tick": ["sfx/prayer_flick__1"],
                "prayer": ["sfx/prayer_protect_%s__1" % k for k in ("melee", "missiles", "magic")], "maul": ["sfx/granite_maul__1"], "equip": ["sfx/gear_switch__1"], "crossbow": ["sfx/crossbow__1"]}},
    "rat_chef": {
        "spawn": ["sfx/spawn__1"], "kill": ["sfx/kill__1", "sfx/kill__2"], "hurt": ["sfx/hurt__1"], "death": ["sfx/death__1"], "trick": ["sfx/olive_oil__1"], "ult": ["sfx/giant_rat__1"],
        "taunt": ["sfx/rat_pack__1", "sfx/tortilla__1"],
        "sfx": {"pan": ["sfx/frying_pan__1"], "flames": ["sfx/flamethrower__1"]}},
    "sans": {
        "spawn": ["sfx/spawn__1", "sfx/spawn__2"], "kill": ["sfx/kill__1", "sfx/kill__2"], "hurt": ["sfx/hurt__1"], "death": ["sfx/death__1"], "ult": ["sfx/bad_time__1", "sfx/bad_time__2"],
        "taunt": ["sfx/kill__1"],
        "sfx": {"bone": ["sfx/bones__1"], "bone_row": ["sfx/bone_gauntlet__1"], "blaster": ["sfx/blaster__1", "sfx/blaster__2"], "soul_slam": ["sfx/blue_soul__1"],
                "ding": ["sfx/blue_soul_end__1"], "shortcut": ["sfx/shortcut__1"]}},
    "steve": {  # His other lines, his hit sound and his song: steve_sounds.py.
        "kill": ["sfx/pickup__1"], "death": ["sfx/death__1"], "taunt": ["sfx/spawn__1"],
        "sfx": {"sword": ["sfx/diamond_sword__1"], "bow": ["sfx/bow__1"], "pearl": ["sfx/ender_pearl__1"], "place": [("sfx/place_block__1", {"max": 0.6})], "piston": ["sfx/piston_punch__1"],
                "tnt": ["sfx/tnt_rain__1"], "fuse": ["C:npcs/creeper/sfx/creeper_fuse__1"], "creeper_boom": ["C:npcs/creeper/sfx/death__1"], "xp": ["sfx/pickup__1"]}},
    "suika": {
        "spawn": ["sfx/spawn__1"], "kill": ["sfx/oni_sake__1"], "hurt": ["voice/hurt__r1"], "death": ["voice/death__r1"], "taunt": ["sfx/oni_sake__1"],
        "sfx": {"chain": ["sfx/chain_flail__1"], "boulder": ["sfx/boulder_throw__1"], "grow": ["sfx/missing_power__1"], "charge": ["voice/missing_power__r1"], "horn": ["sfx/mist__1"],
                "gulp": ["C:characters/yandere_dev/sfx/drink__1"]}},
    "surfer": {
        "spawn": ["voice/spawn__r1", "sfx/spawn__1"], "kill": ["voice/kill__r1"], "hurt": ["sfx/death__1"], "death": ["voice/death__r1"], "special": ["sfx/flashbang__1", "sfx/he_grenade__1"],
        "ult": ["voice/c4__r1"], "taunt": ["voice/he_grenade__r1"],
        "sfx": {"deagle": ["sfx/deagle__1"], "bomb": [("sfx/c4__1", {"max": 4.5})], "knife": ["sfx/knife__1"], "surf": ["sfx/surf__1"], "headshot": ["sfx/death__1"]}},
    "test_gunner": {"sfx": {"revolver": ["C:characters/surfer/sfx/deagle__1"], "rocket": ["A:sfx/launcher"], "bottle": ["A:sfx/bottle"]}},
    "test_mage_brawler": {"sfx": {"glass": ["A:sfx/bottle"], "splash": ["C:characters/yandere_dev/sfx/chalice_toss__1"], "gulp": ["C:characters/yandere_dev/sfx/drink__1"],
                                  "bell": ["C:characters/verity/sfx/captcha_pass__1"]}},
    "trickshot": {
        "spawn": ["voice/spawn__r1"], "kill": ["voice/kill__r1"], "death": ["sfx/death__1"], "trick": ["sfx/spin_360__1"], "ult": ["sfx/moab__1"],
        "taunt": ["voice/tomahawk__r1", "voice/moab__r1", ("voice/care_package__r1", {"max": 4})],
        "sfx": {"sniper": ["sfx/intervention__1"], "hitmarker": ["voice/hurt__r1"], "airhorn": ["audio/airhorn", "sfx/spawn__1"], "tomahawk": ["sfx/tomahawk__1"],
                "care_package": ["sfx/care_package__1"], "sad_violin": ["sfx/death__1"]}},
    "tung_sahur": {
        "spawn": ["sfx/spawn__1"], "death": ["sfx/death__1"], "ult": ["sfx/tung_tung_tung_sahur__1"], "taunt": ["sfx/the_call__1"], "special": ["sfx/bat_3__1"], "kill": ["sfx/kill__1"],
        "sfx": {"tung_one": ["sfx/bat_1__1"], "tung_two": ["sfx/bat_2__1"], "tung_three": ["sfx/bat_3__1"], "bonk": ["sfx/bonk__1", "sfx/bonk__2"], "kentongan": ["sfx/kentongan__1"],
                "run": ["sfx/comes_for_you__1"], "vine_boom": ["sfx/kill__1"]}},
    "tyler1": {
        "spawn": ["sfx/spawn__1"], "kill": ["sfx/kill__1"], "hurt": ["sfx/shoulder_check__1"], "death": ["sfx/death__1"], "special": ["sfx/alpha_scream__1"], "trick": ["sfx/run_it_down__1"],
        "ult": ["sfx/whirling_death__1"], "taunt": ["sfx/pre_workout__1", ("sfx/full_tilt__1", {"max": 4}), "sfx/axe_drop__1"],
        "sfx": {"axe": ["sfx/spinning_axes__1"], "axe_catch": ["sfx/axe_catch__1"], "keyboard": ["sfx/keyboard_toss__1"]}},
    "vindicta": {
        "spawn": ["sfx/spawn__1", "sfx/spawn__2", "sfx/spawn__3"], "kill": ["sfx/kill__%d" % i for i in range(1, 6)], "hurt": ["sfx/hurt__%d" % i for i in (1, 2, 3)],
        "death": ["sfx/death__1", "sfx/death__2"], "special": ["sfx/stake__2"], "trick": ["sfx/flight__2"], "ult": ["sfx/crow_familiar__3"], "taunt": ["sfx/spawn__3"],
        "sfx": {"rifle": [("sfx/rifle__%d" % i, {"max": 1.8}) for i in (1, 2, 3)], "stake": ["sfx/stake__1"], "crow": ["sfx/crow_familiar__1", "sfx/crow_familiar__2"], "hover": ["sfx/flight__1"],
                "hover_end": ["sfx/flight_end__1"], "execute": ["sfx/assassinate__1", "sfx/assassinate__2"], "scope_in": ["sfx/zoom_in__1"], "scope_out": ["sfx/zoom_out__1"],
                "step": ["sfx/step__%d" % i for i in (1, 2, 3, 4)], "jump": ["sfx/jump__1", "sfx/jump__2"]}},
    "wise_old_man": {
        "spawn": ["sfx/spawn__1"], "kill": ["sfx/rambling__1"], "death": ["sfx/death__1"], "ult": ["sfx/drop_party__1"], "taunt": [("sfx/rambling__2", {"max": 5})], "trick": ["sfx/deposit_box__1"],
        "sfx": {"air": ["sfx/air_strike__1"], "water": ["sfx/water_strike__1"], "earth": ["sfx/earth_strike__1"], "fire": ["sfx/fire_strike__1"], "grab": ["sfx/telekinetic_grab__1"],
                "bank": ["sfx/deposit_box__2"], "coins": ["sfx/coins__1", "sfx/withdraw__1"], "teleport": ["sfx/teleport__1"], "snore": ["sfx/asleep__1"], "party": ["sfx/drop_party__1"]}},
    "yandere_dev": {
        "spawn": ["sfx/spawn__1"], "kill": [("P:sfx_src/yandere_dev/yandere_knife__1", {"max": 3})], "death": ["sfx/death__1"],
        "sfx": {"typing": ["sfx/if_else_chain__1"], "error": ["sfx/revert_build__1"], "gulp": ["sfx/drink__1"], "splash": ["sfx/chalice_slam__1"], "splash_small": ["sfx/chalice_toss__1"],
                "alarm": [("P:sfx_src/yandere_dev/delay__1", {"max": 3})], "lag": ["P:sfx_src/yandere_dev/old_kit/lag_spike__1"], "school_bell": [("P:sfx_src/yandere_dev/osana_release__1", {"max": 6})],
                "aura": ["sfx/drink_end__1"], "toothbrush": [("sfx/toothbrush__1", {"max": 1.6})]}},
    "yani": {
        "spawn": ["sfx/spawn__1"], "kill": ["voice/nicotine_rush__r1"], "hurt": ["sfx/cat_climb__1"], "death": ["sfx/death__1"], "ult": ["sfx/nicotine_rush__1"], "taunt": ["sfx/spawn__1"],
        "sfx": {"meow": ["sfx/spawn__1"], "angry_meow": ["sfx/cat_climb__1"], "cough": ["sfx/smoke_puff__1"], "smoke": ["sfx/smoke_bomb__1"]}},
    "zangief": {
        "spawn": ["voice/spawn__r1", "sfx/spawn__1"], "kill": ["voice/kill__r1", "voice/kill__r2", "voice/kill__r3"], "death": ["sfx/death__1"], "special": [("voice/spinning_piledriver__r1", {"max": 4})],
        "trick": ["voice/double_lariat__r1"], "ult": [("voice/bolshoi_storm_buster__r1", {"max": 6})], "taunt": ["sfx/cyclone_rush__1", ("voice/body_press__r1", {"max": 4}), "voice/kettlebell_toss__r1"],
        "sfx": {"punch": ["sfx/heavy_hands__1"]}},
    # Visitors
    "reimu": {
        "spawn": [("C:npcs/reimu/voice/spawn__r1", {"max": 4})], "hurt": ["C:npcs/reimu/voice/hurt__r1"], "death": ["C:npcs/reimu/voice/death__r1"], "kill": ["C:npcs/reimu/voice/kill__r1"],
        "sfx": {"spell_card": ["C:npcs/reimu/voice/fantasy_seal__r1"]}},
}

COMMON = {
    "punch": ["A:sfx/punch_1", "A:sfx/punch_2", "A:sfx/punch_3"],
    "punch_heavy": ["A:sfx/punch_heavy_1", "A:sfx/punch_heavy_2"],
    "whoosh": ["A:sfx/whoosh_1", "A:sfx/whoosh_2"],
    "explosion": ["A:sfx/explosion_1", "A:sfx/explosion_2", "A:sfx/explosion_big"],
    "step": ["A:sfx/step_%d" % i for i in (1, 2, 3, 4)],
    "land": [("A:sfx/land", {"mix": ["A:sfx/cloth_2"]}), ("A:sfx/land", {"mix": ["A:sfx/cloth_2"], "speed": 0.88})],
    "jump": [("A:sfx/cloth_1", {"speed": 1.25}), ("A:sfx/cloth_2", {"speed": 1.1})],
    "dash": [("A:sfx/whoosh_1", {"speed": 1.35}), ("A:sfx/whoosh_2", {"speed": 1.35})],
    "metal_hit": ["A:sfx/metal_hit"] + ["P:halo/Gravity Hammer/hammer_drops/hammer_drop%d" % i for i in (1, 2, 3)],
    "smash": [("A:sfx/slam_1", {"mix": ["A:sfx/bottle"]}), ("A:sfx/slam_2", {"mix": ["A:sfx/bottle"], "speed": 0.9})],
    "wall_splat": [("A:sfx/slam_1", {"mix": ["A:sfx/explosion_1"], "speed": 0.85}), ("A:sfx/slam_2", {"mix": ["A:sfx/punch_heavy_1"], "speed": 0.8})],
    "launch": [("A:sfx/launcher", {"mix": ["A:sfx/whoosh_1"]})],
    "ko": ["C:characters/dedede/sfx/forward_smash__1"],
    "perfect": ["C:characters/sans/sfx/blue_soul_end__1"],
    "bell": [("P:audio_src/cruelty/Elevator_Bell", {"max": 2.5})],
    "time_stop": ["A:sfx/time_stop"],
    "jump_pad": ["A:sfx/jump_pad"],
    "pickup": ["A:sfx/pickup"],
    "drink_appears": [("A:sfx/powerup", {"mix": ["A:sfx/bottle"]})],
    "ult_ready": ["C:npcs/reimu/voice/kill__r1"],
    "ult_start": [("C:characters/flandre/sfx/kyuu_destroy__1", {"max": 2.2})],
    "ui_move": ["A:ui/click_002"],
    "ui_click": ["A:sfx/bottle"],
    "ui_back": ["A:ui/back_001"],
    "ui_confirm": ["A:ui/confirmation_002"],
    "ui_error": ["A:ui/error_004"],
    "countdown": ["A:sfx/grapple"],
    # More to pick from
    "beam": ["A:sfx/beam"], "zap": ["A:sfx/zap"], "grab": ["A:sfx/grab"], "glass": ["A:sfx/bottle"], "paper": ["A:sfx/paper"], "launcher": ["A:sfx/launcher"], "slam": ["A:sfx/slam_1", "A:sfx/slam_2"],
    "star": ["A:sfx/star_1", "A:sfx/star_2"], "splash": ["C:characters/yandere_dev/sfx/chalice_toss__1"], "gulp": ["C:characters/yandere_dev/sfx/drink__1"],
    "door_slam": ["C:characters/verity/sfx/knock_blast__1"], "power_down": ["C:characters/freddy_fazbear/sfx/power_down__1"], "danmaku": ["C:characters/flandre/sfx/starbow_crystal__1"],
}

H = "P:halo/Multiplayer (English)/"
ANNOUNCER = {
    "fight": "A:voice/fight", "game_over": "A:voice/game_over", "winner": "A:voice/winner", "three": "A:voice/3", "two": "A:voice/2", "one": "A:voice/1", "sudden_death": "A:voice/sudden_death",
    "prepare": "A:voice/prepare_yourself", "tie": "A:voice/its_a_tie", "time": "A:voice/time", "combo": "A:voice/combo", "multi_kill": "A:voice/multi_kill", "flawless": "A:voice/flawless_victory",
    "choose": "A:voice/choose_your_character",
    "double_kill": H + "flavor/double_kill", "triple_kill": H + "flavor/triple_kill", "overkill": H + "flavor/overkill", "killing_spree": H + "flavor/killing_spree", "unstoppable": H + "flavor/unstoppable",
    "last_man_standing": H + "infection/last_man_standing", "king_of_the_hill": H + "king_of_the_hill/king_of_the_hill", "hill_moved": H + "king_of_the_hill/hill_moved",
    "gained_the_lead": H + "general/gained_the_lead", "one_minute": H + "general/one_min_remaining", "thirty_seconds": H + "general/thirty_secs_remaining", "ten_seconds": H + "general/ten_secs_remaining",
}

# music/showcase (from "custom audio/Music/showcase.mp3") was added by hand: running clean_sounds.py again drops it.
# So was voice/jotaro/trick (from "custom audio/Jotaro/starFinger.mp3", 3 dB quieter): running it again brings the old clip back.
# And sfx/cruelty/pistol (from "custom audio/MT Foxtrot/pistol.mp3", its first second, 1 dB quieter), bore_fly and bore_drill (boreFlying.wav, boreDrilling.mp3, whole).
# And sfx/miku/polka (from "custom audio/Hatsune miku/polka.mp3", whole, 1.4 dB quieter), instead of leek_spin, and sfx/miku/beam (beam.mp3, whole, 5 dB quieter), which also replaces voice/miku/ult.
# And voice/frank/nyes (from "custom audio/Frank/nyes.mp3", its first 1.5 seconds, 1.5 dB quieter) and voice/frank/solo (solo.mp3, its first 2.86 seconds, 4.5 dB quieter).
# And voice/frank/spawn (rice.mp3, 2.5 dB quieter), to_pink (pinkSwap.mp3, 1 dB), to_salamander (salamanderSwap.mp3, 3.5 dB), pink_death (pinkDie.mp3, 12 dB), all whole; to_frank is the file of voice/rat_chef/ult.
# And voice/flowery: run flowery_voice.py afterwards to bring it back.
M = "A:music/"
BOSS = M + "overtime_epic_boss_battle"
MUSIC = {
    "menu": [M + "menu_awesomeness"], "select": [M + "select_stage_select"], "match": [M + "match_level_1", M + "match_level_2", M + "match_level_3"], "results": [M + "results_ending"],
    "map_last_call": [M + "match_stage_2"], "map_dust2": [M + "match_level_1"], "map_nuketown": [M + "match_level_2"], "map_pizzeria": ["C:maps/pizzeria/audio/music"],
    "map_hakurei": ["C:maps/hakurei/audio/music"], "map_cruelty_hq": ["C:maps/cruelty_hq/audio/music"], "map_rave": ["C:maps/rave/audio/music"], "map_scp_lab": [M + "match_stage_1"],
    "map_skibidi": ["C:maps/skibidi/audio/music"], "map_tilted_wreckage": [M + "match_level_3"], "map_valhalla": [M + "match_battle_theme_a"], "map_pit": [BOSS],
}
# Ultimates: the loudest stretch of about 20 s, unless the start is already that loud. Fighters without a track of their own share one.
ULT = {k: "audio/ultimate_music" for k in ("ae86", "cruelty", "dedede", "flandre", "freddy_fazbear", "grand_dad", "jotaro", "koishi", "marisa_bot", "miku", "suika", "trickshot",
                                           "wise_old_man", "zangief")}
ULT.update({"harambe": "P:sfx_src/harambe/spawn__1", "master_chief": "P:sfx_src/master_chief/spawn__1", "sans": "P:sfx_originals/sans/spawn__1", "surfer": "P:sfx_src/surfer/surf__1",
            "tung_sahur": "P:sfx_originals/tung_sahur/the_call__1", "yandere_dev": "P:sfx_src/yandere_dev/death__1"})
ULT_SHARED = [BOSS, M + "match_battle_theme_a"]
ULT_BORROW = ("cyborg", "expand_dong", "kira", "rat_chef", "test_gunner", "test_mage_brawler", "tyler1", "vindicta", "yani")
