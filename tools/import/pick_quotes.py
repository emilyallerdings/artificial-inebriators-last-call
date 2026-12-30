"""What the fighters say when somebody picks them in the character select, as far as it isn't one of their other lines (src/ui/quotes.gd).
  python tools/import/pick_quotes.py <empty folder for the downloads>     (needs ffmpeg, ffprobe and yt-dlp)
Writes assets/audio/voice/<fighter>/pick_*.ogg and their entries in index.json. The words were written down with a speech recognizer; the Japanese ones are
only roughly what is said."""
import json, os, re, subprocess, sys, urllib.request
from concurrent.futures import ThreadPoolExecutor

LOUD = -15.0  # LUFS, about as loud as the other lines.
# fighter: [(page name on myinstants.com, file, from, to, what is heard)]
CLIPS = {
    'ae86': [
        ("Deja Vu! I feel like I've been here before!", 'https://www.myinstants.com/media/sounds/initial-d-deja-vu-audiotrimmer.mp3', 0, 6, "Deja vu! I've just been in this place before"),
        ('Deja vu I just been in this place before', 'https://www.myinstants.com/media/sounds/initial-d-deja-vu-in-and-out_KEYhHhB.mp3', 0, 6, 'Deja vu, the next line'),
        ('Initial D: Eye-catch 1', 'https://www.myinstants.com/media/sounds/initial-d-eye-catch-1.mp3', 0, 5.7, 'Initial D eye-catch'),
    ],
    'cyborg': [
        ('# Robocop - Directive', 'https://www.myinstants.com/media/sounds/robocop-directive.mp3', 0.55, 8.6, 'Serve the public trust, protect the innocent, uphold the law.'),
        ('# Robocop - Your move, creep', 'https://www.myinstants.com/media/sounds/robocop-your-move-creep.mp3', 0, 9, 'Your move, creep.'),
        ('ED-209 20 second to comply', 'https://www.myinstants.com/media/sounds/ed-209-20-second-to-comply.mp3', 0, 9, 'You have 20 seconds to comply.'),
        ("Terminator: I'll be back", 'https://www.myinstants.com/media/sounds/ill-be-back_T7Tkygy.mp3', 0, 9, "I'll be back."),
        ('Hastala Vista Baby Terminator 2', 'https://www.myinstants.com/media/sounds/hastala-vista-baby-terminator-2.mp3', 0, 9, 'Hasta la vista, baby.'),
        ('You Are Terminated', 'https://www.myinstants.com/media/sounds/you-are-terminated.mp3', 0, 3, 'You are terminated.'),
        ('"I Never Asked for This"', 'https://www.myinstants.com/media/sounds/deus-ex_-human-revolution-cutscene-11-i-never-asked-for-this-hd-ultra-quality.mp3', 0, 9, 'I never asked for this.'),
        ('I like it Robocop', 'https://www.myinstants.com/media/sounds/i-like-it_QktJVhd.mp3', 0, 9, 'I like it!'),
    ],
    'cruelty': [
        ('C.E.O. Destruction', 'https://www.myinstants.com/media/sounds/c-e-o-destruction.mp3', 0, 6.5, 'CEO! Destruction!'),
        ("there's the reroll", 'https://www.myinstants.com/media/sounds/theres-the-reroll.mp3', 0, 9, "Oh, and there's the reroll!"),
    ],
    'freddy_fazbear': [
        ('I always come back - ScrapTrap/William Afton', 'https://www.myinstants.com/media/sounds/ialwayscomeback.mp3', 0, 2.6, 'I always come back.'),
        ('Way to go Superstar', 'https://www.myinstants.com/media/sounds/way-to-go-superstar_7qSuxye.mp3', 0, 9, 'Way to go, Superstar!'),
        ('Freddy Fazbear Ur Ur Ur', 'https://www.myinstants.com/media/sounds/freddy-fazbear-ur-ur-ur_ZKeqRFI.mp3', 0, 9, 'ur ur ur'),
        ('Freddy Fazbear Har Har Har Har', 'https://www.myinstants.com/media/sounds/freddy-fazbear-har-har-har-har.mp3', 0, 9, 'har har har har'),
        ('FNAF 1 - Hur hur hur hur', 'https://www.myinstants.com/media/sounds/fnaf-1-hur-hur-hur-hur.mp3', 0, 5, 'hur hur hur hur'),
        ('Freddy Fazbear Nose Honk', 'https://www.myinstants.com/media/sounds/freddy-fazbear-nose-honk.mp3', 0, 0.5, 'nose honk'),
    ],
    'harambe': [
        ('do you wanna play minigames', 'https://www.myinstants.com/media/sounds/do-you-wanna-play-minigames.mp3', 0, 9, 'You wanna play minigames?'),
        ('look behind you gorilla tag', 'https://www.myinstants.com/media/sounds/look-behind-you-gorilla-tag.mp3', 0, 9, 'Do not look behind you.'),
    ],
    'miku': [
        ('Miku - Oh, Thank you', 'https://www.myinstants.com/media/sounds/miku-oh-thank-you.mp3', 0.35, 1.85, 'Oh, thank you.'),
        ('Hatsune Miku - What kind of fruit is this?', 'https://www.myinstants.com/media/sounds/hatsune-miku-what-kind-of-fruit-is-this.mp3', 0, 9, 'What kind of fruit is this?'),
        ('hello (miku)', 'https://www.myinstants.com/media/sounds/hello-miku.mp3', 0, 9, 'Hello?'),
        ('miku miku beam', 'https://www.myinstants.com/media/sounds/miku-miku-beam.mp3', 0, 15, 'One, two, three, ready? Miku Miku Beam!'),
        ('Miku - oh, hey', 'https://www.myinstants.com/media/sounds/miku-oh-hey.mp3', 0, 9, 'Oh, hey!'),
    ],
    'ogreman': [
        ('OH HELLO THERE. ( Shrek )', 'https://www.myinstants.com/media/sounds/shrek-oh-hello-there_nhnoZHY.mp3', 0, 9, 'Oh, hello there!'),
        ("It's no wonder you don't have any friends", 'https://www.myinstants.com/media/sounds/its-no-wonder-you-dont-have-any-friends.mp3', 0, 9, "It's no wonder you don't have any friends."),
        ('Are you a Donkey?!', 'https://www.myinstants.com/media/sounds/are-you-a-donkey.mp3', 0, 9, 'Are you a donkey?'),
        ('i like that boulder only shrek', 'https://www.myinstants.com/media/sounds/i-like-that-boulder-only-shrek_ehltPkr.mp3', 0, 9, 'I like that boulder.'),
        ('You definitely need some Tic-Tacs or something', 'https://www.myinstants.com/media/sounds/you-definitely-need-some-tic-tacs-or-something.mp3', 0, 2.85, 'You definitely need some Tic Tacs or something.'),
        ('Donkey! (Shrek)', 'https://www.myinstants.com/media/sounds/donkey-shrek_sWVrhCj.mp3', 1.1, 1.95, 'Donkey!'),
        ('please? of course! really? no.', 'https://www.myinstants.com/media/sounds/please-of-course-really-no.mp3', 0, 9, 'Please? Of course! Really? No.'),
    ],
    'pker': [
        ('Runescape Ice Barrage', 'https://www.myinstants.com/media/sounds/ice-barrage1.mp3', 0, 5.4, 'Ice Barrage'),
        ('sea shanty 2', 'https://www.myinstants.com/media/sounds/sea-shanty.mp3', 0, 6, 'Sea Shanty 2'),
        ('Runescape - Attack Level Up', 'https://www.myinstants.com/media/sounds/runescape-attack-level-up.mp3', 0, 9, 'Attack level up'),
        ('Ha Ha Sit', 'https://www.myinstants.com/media/sounds/ha-ha-sit_yVizoFB.mp3', 0, 2.3, 'Ha ha ha! Sit!'),
        ('I aamm HIM', 'https://www.myinstants.com/media/sounds/i-aamm-him.mp3', 6.25, 9.8, 'I am him, and none of you can stop me.'),
    ],
    'roaring_knight': [
        ('Roaring knight Laugh', 'https://www.myinstants.com/media/sounds/roaring-knight-laugh.mp3', 0, 9, 'his laugh'),
        ('roaring knight voiceline', 'https://www.myinstants.com/media/sounds/roaring-knight-voiceline.mp3', 0, 2.3, 'his voice'),
        ('Roaring Knight Roar', 'https://www.myinstants.com/media/sounds/roaring-knight-roar.mp3', 0, 5.4, 'his roar'),
        ('Roaring knight cut', 'https://www.myinstants.com/media/sounds/roaring-knight-cut.mp3', 0, 9, 'his cut'),
        ('Deltarune Dark Fountain Open', 'https://www.myinstants.com/media/sounds/deltarune-dark-fountain-open.mp3', 0, 5, 'a dark fountain opens'),
    ],
    'rewrite_sonic': [
        ('Sonic exe laugh', 'https://www.myinstants.com/media/sounds/sonic-exe-laugh_AOPHgnI.mp3', 0, 9, 'a laugh'),
        ('Sonic exe (i am god)', 'https://www.myinstants.com/media/sounds/sonic-exe-i-am-god.mp3', 0, 9, 'I am God!'),
        ('sonic exe your too slow', 'https://www.myinstants.com/media/sounds/sonic-exe-your-too-slow.mp3', 0, 4.5, "You're too slow."),
        ('Sonic Exe (Im gonna get ya)', 'https://www.myinstants.com/media/sounds/sonic-exe-im-gonna-get-ya.mp3', 0, 9, "I'm gonna get ya!"),
        ('sonic.exe 2011x I AM GOD! voiceline', 'https://www.myinstants.com/media/sounds/sonic-exe-2011x-i-am-god-voiceline.mp3', 0, 4.5, 'I am God!'),
        ("Sonic - You're Too Slow", 'https://www.myinstants.com/media/sounds/sonic-youre-too-slow.mp3', 0, 9, "You're too slow!"),
        ('Sonic Exe (laughing)', 'https://www.myinstants.com/media/sounds/sonic-exe-laughing.mp3', 0, 9, 'a laugh'),
    ],
    'trickshot': [
        ('GET NOSCOPED!', 'https://www.myinstants.com/media/sounds/get-noscoped.mp3', 0, 9, "That's right, get noscoped!"),
        ('SIKE! (MLG sound)', 'https://www.myinstants.com/media/sounds/sike-mlg-sound.mp3', 0.4, 1.95, 'Sike!'),
        ('OHHH (MLG)', 'https://www.myinstants.com/media/sounds/ohhh-mlg.mp3', 0.5, 4.5, 'Ohhh!'),
        ('360 No scope', 'https://www.myinstants.com/media/sounds/360-no-scope.mp3', 0, 9, 'I remember when I was 10, my mother would randomly 360 no scope me across the kitchen.'),
        ('MLG - OMG FULL', 'https://www.myinstants.com/media/sounds/mlg-omg-oh-full_1.mp3', 0, 6, 'Oh my god!'),
    ],
    'yandere_dev': [
        ('Crazy Yandere Anime Girl Laugh', 'https://www.myinstants.com/media/sounds/crazy-yandere-laugh.mp3', 0.6, 6.7, 'a laugh'),
        ('"I love you~" Yandere Anime Girl', 'https://www.myinstants.com/media/sounds/yandere-anime-girl-i-love-you_YSLELrb.mp3', 0, 9, 'I love you.'),
        ('I killed everyone for you :3', 'https://www.myinstants.com/media/sounds/i-killed-everyone-for-you.mp3', 0, 2.7, 'You know I killed everyone for you.'),
        ('Ryoba Aishi yandere lines', 'https://www.myinstants.com/media/sounds/ryoba-aishi-yandere-lines.mp3', 1.8, 4.95, "If I can't have you, no one can."),
        ('Notice me Senpai!', 'https://www.myinstants.com/media/sounds/pewdiepie-notice-me-senpai-compilation-mp3cut.mp3', 0, 1.6, 'Notice me, senpai!'),
        ('Anime Girl "Senpai!"', 'https://www.myinstants.com/media/sounds/anime-girl-senpai.mp3', 0, 1.3, 'Senpai!'),
    ],
    'yani': [
        ('Nya~ Anime Cat Girl/Neko', 'https://www.myinstants.com/media/sounds/nyaaa.mp3', 0, 9, 'Nya.'),
        ('500 cigarettes', 'https://www.myinstants.com/media/sounds/500-cigarettes.mp3', 0, 9, '500 cigarettes.'),
        ('A CIGARETTE OF COURSE', 'https://www.myinstants.com/media/sounds/yuor-smoking-a-cigarette-of-course.mp3', 0, 9, 'A cigarette, of course! Smoking is very bad!'),
        ("Y'all got a cigarette?", 'https://www.myinstants.com/media/sounds/cigarette.mp3', 0, 9, "Hey, y'all got a cigarette?"),
        ("I smoke cigarettes, they're in my car", 'https://www.myinstants.com/media/sounds/i-smoke-cigarettes-theyre-in-my-car.mp3', 0, 9, "I smoke cigarettes, they're in my car."),
        ('NYa~', 'https://www.myinstants.com/media/sounds/nya_3m5EtGg.mp3', 0.4, 1.25, 'Nya!'),
    ],
    'frank': [
        ('filthy frank yes thats about right', 'https://www.myinstants.com/media/sounds/filthy-frank-yes-thats-about-right.mp3', 0, 9, "Yes, that's about right."),
        ('what do you want filthy frank', 'https://www.myinstants.com/media/sounds/what-do-you-want-filthy-frank.mp3', 0, 9, 'What? What do you want?'),
        ('Filthy Frank - AHAHAHAH THATS HILARIOUS', 'https://www.myinstants.com/media/sounds/filthy-frank-ahahahah-thats-hilarious.mp3', 0, 9, "That's hilarious!"),
        ("Filthy Frank - Hey, that's mildly adequate", 'https://www.myinstants.com/media/sounds/hey-thats-mildly-adequate.mp3', 0, 3.75, "Hey, that's mildly adequate."),
        ('oh my goodness filthy frank', 'https://www.myinstants.com/media/sounds/oh-my-goodness-filthy-frank.mp3', 0, 9, 'Oh my goodness!'),
        ('Filthy Frank - This is not OK', 'https://www.myinstants.com/media/sounds/filthy-frank-this-is-cancer-clip-mp3cut.mp3', 0, 9, 'This... this is not okay.'),
        ('Pink Guy - Hey Boss', 'https://www.myinstants.com/media/sounds/hey-boss-pink-guy.mp3', 0, 9, 'Hey, boss!'),
        ('filthy frank i didnt see anything', 'https://www.myinstants.com/media/sounds/filthy-frank-i-didnt-see-anything.mp3', 0, 9, "I didn't see anything."),
    ],
    'rat_chef': [
        ("It's raw", 'https://www.myinstants.com/media/sounds/rawwww_ramsay.mp3', 0, 9, "It's raw!"),
        ("Where's the lamb sauce?", 'https://www.myinstants.com/media/sounds/wheresthelambsauce.mp3', 0, 9, "Where's the lamb sauce?"),
        ('Gordon You DONKEY', 'https://www.myinstants.com/media/sounds/gordon-you-donkey.mp3', 0, 9, 'You donkey!'),
        ('Chef Skinner - You are COOKIIIIIING?!!', 'https://www.myinstants.com/media/sounds/chef-skinner-you-are-cookiiiiiing.mp3', 0.4, 9, 'You are cooking?!'),
        ('oh my god ratatouille', 'https://www.myinstants.com/media/sounds/oh-my-god-ratatouille.mp3', 0, 9, 'Oh my god, ratatouille!'),
        ('ITS BLACK!', 'https://www.myinstants.com/media/sounds/its-black_m1gMPUf.mp3', 0, 9, "It's black!"),
        ('Gordon Ramsay smell it', 'https://www.myinstants.com/media/sounds/gordon-ramsay-smell-it.mp3', 0, 9, 'Smell it!'),
    ],
    'tyler1': [
        ('Tyler1 Help', 'https://www.myinstants.com/media/sounds/ayhelp.mp3', 0, 4, 'Help!'),
        ('Because Draven', 'https://www.myinstants.com/media/sounds/because-draven.mp3', 0, 9, 'Because Draven.'),
        ('Best God dammit cool player', 'https://www.myinstants.com/media/sounds/ffx.mp3', 0.6, 9, "Because I'm the best goddamn pool player!"),
    ],
    'jerma': [
        ('Oho you missed that one...', 'https://www.myinstants.com/media/sounds/ohoh-you-missed-that-one_xJflGkh.mp3', 0, 9, 'You missed that one! Try another!'),
        ('How much ketchup could you drink in 5 seconds?', 'https://www.myinstants.com/media/sounds/x7acs2.mp3', 0, 9, 'How much ketchup could you drink in 5 seconds?'),
        ('when in doubt radish it out', 'https://www.myinstants.com/media/sounds/when-in-doubt-radish-it-out.mp3', 0, 2.6, 'Well, when in doubt, radish it out!'),
        ("Jerma I'm a baby", 'https://www.myinstants.com/media/sounds/jerma-im-a-baby.mp3', 0, 9, "I'm a baby!"),
        ('Mystery Solved', 'https://www.myinstants.com/media/sounds/mystery-solved.mp3', 0, 3.4, 'Mystery solved.'),
        ('Jerma calm down', 'https://www.myinstants.com/media/sounds/scout_taunts05.mp3', 0, 9, "Calm down, you don't have to worry about it."),
        ('coffee cheetos chicken', 'https://www.myinstants.com/media/sounds/coffee-cheetos-chicken.mp3', 0, 9, 'Coffee, Cheetos, chicken!'),
    ],
    'dedede': [
        ('king dedede chips', 'https://www.myinstants.com/media/sounds/king-dedede-chips.mp3', 0, 9, 'Chips!'),
        ('Dedede Bag of Chips', 'https://www.myinstants.com/media/sounds/mystery_sound.mp3', 0, 9, 'Hand me another bag of them chips!'),
    ],
}
# Touhou LostWord, in Japanese. fighter: (YouTube video, [(from, to, roughly what)])
LOSTWORD = {
    'flandre': ('kKhi2i_gXZg', [(49.48, 50.46, 'a giggle'), (40.08, 44.28, 'about all the time in the basement'), (80.1, 84.18, 'how much fun there is in the world outside'), (94.36, 97.38, 'that something is boring'), (134.2, 138.54, 'play with me'), (143.52, 146.18, 'that she is still going to play'), (51.62, 53.12, "that she won't forgive you next time")]),
    'koishi': ('-s9CI83pWp0', [(58.04, 58.98, 'poke, poke'), (85.14, 88.58, "let's go and play"), (97.4, 101.52, "I'm home, that was fun"), (115.96, 119.96, 'asks whether you want to play'), (125.62, 128.62, 'there is another one over there, go, go'), (139.96, 142.18, 'yay, good job')]),
    'suika': ('yrIf4q4Fb8Q', [(13.26, 17.16, "I'm Ibuki Suika, an oni"), (134.88, 138.56, 'asks whether you want a drink'), (108.68, 113.08, "let's start the party"), (168.14, 172.08, 'that she will drink it and sleep'), (129.48, 133.72, 'good work'), (154.98, 158.5, 'that even a typhoon is no trouble')]),
}
folder = sys.argv[1]
A = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "assets", "audio")


def ff(*args):
    return subprocess.run(["ffmpeg", "-nostdin", "-hide_banner", "-y", *args], check=True, timeout=60, capture_output=True, text=True, encoding="utf-8", errors="replace").stderr


def length(f):
    return float(subprocess.check_output(["ffprobe", "-v", "error", "-show_entries", "format=duration", "-of", "csv=p=0", f]))


def make(job):
    src, to, a, b = job
    b = min(b, length(src))
    cut = ["-ss", str(a), "-t", str(b - a), "-i", src]
    even = "aresample=44100,aformat=channel_layouts=mono"
    raw = os.path.join(folder, re.sub(r"\W", "_", to[-40:]) + ".raw.wav")
    ff(*cut, "-af", even, raw)
    loud = float(re.findall(r"I:\s+(-?[\d.]+) LUFS", ff("-stream_loop", "5", "-i", raw, "-af", "ebur128", "-f", "null", "-"))[-1])  # Several times over, or it is too short to measure.
    ff("-i", raw, "-af", "volume=%.1fdB,alimiter=limit=0.85:level=0,afade=t=in:d=0.01,afade=t=out:st=%.3f:d=0.08" % (min(LOUD - loud, 25.0), b - a - 0.08), "-map_metadata", "-1", "-c:a", "libvorbis", "-q:a", "5", to)
    return round(length(to), 2)


def fetch(job):
    if not os.path.exists(job[1]):
        with urllib.request.urlopen(urllib.request.Request(job[0], headers={"User-Agent": "Mozilla/5.0"}), timeout=30) as r, open(job[1], "wb") as f:
            f.write(r.read())


jobs, new, gets = [], {}, []
for who, clips in CLIPS.items():
    for i, (page, url, a, b, words) in enumerate(clips):
        src = os.path.join(folder, "%s_%d.mp3" % (who, i))
        gets.append((url, src))
        jobs.append((who, src, a, b))
    new[who] = "myinstants: " + "; ".join('"%s" (%s)' % (c[0], c[4]) for c in clips)
for who, (video, lines) in LOSTWORD.items():
    src = os.path.join(folder, who + ".wav")
    if not os.path.exists(src):
        subprocess.run(["yt-dlp", "-q", "-f", "bestaudio", "-x", "--audio-format", "wav", "-o", os.path.join(folder, who + ".%(ext)s"), "--", video], check=True)
    jobs += [(who, src, a - 0.05, b + 0.12) for a, b, _ in lines]
    new[who] = "Touhou LostWord, YouTube %s: %s" % (video, "; ".join(l[2] for l in lines))
with ThreadPoolExecutor(5) as ex:
    list(ex.map(fetch, gets))
files, count, todo = {}, {}, []
for who, src, a, b in jobs:
    count[who] = count.get(who, 0) + 1
    f = "voice/%s/pick_%d.ogg" % (who, count[who])
    os.makedirs(os.path.join(A, "voice", who), exist_ok=True)
    files.setdefault(who, []).append(f)
    todo.append((src, os.path.join(A, f), a, b))
with ThreadPoolExecutor(5) as ex:
    secs = list(ex.map(make, todo))
path = os.path.join(A, "index.json")
index = json.load(open(path, encoding="utf-8"))
at = 0
for who, l in files.items():
    index["voice/%s/pick" % who] = {"files": l, "about": new[who], "secs": secs[at:at + len(l)]}
    at += len(l)
    print(who, index["voice/%s/pick" % who]["secs"])
with open(path, "w", encoding="utf-8", newline="\n") as f:
    f.write("{\n" + ",\n".join("  %s: %s" % (json.dumps(k, ensure_ascii=False), json.dumps(v, ensure_ascii=False)) for k, v in index.items()) + "\n}\n")
