"""Master Yoda's voice and sounds: python tools/import/yoda_sounds.py <folder> [voice/yoda/death ...]   (from the project folder; needs ffmpeg)
<folder> has the sound of the YouTube videos as <id>.m4a (the owner's links) and of the effects as fx_<id>.m4a. Each piece is cut out, brought to
the same loudness and faded at its ends. The lines were picked so that no slur, nothing crude and nobody's faith is in them; of the owner's five
videos "Yoda Says N word" is not used at all.
Writes assets/audio/{voice,sfx}/yoda and their entries in index.json: all of them, or only those named behind the folder."""
import array, json, math, os, subprocess, sys
D, A, ONLY = sys.argv[1], "assets/audio", sys.argv[2:]
KET, PAIN, ORDER, FACTORY = "c81cppSqBUk", "OlQfIZQUNa0", "XJatXb3pHgo", "0448ZRHBfek"
SCREAM, STRIKES_BACK = "glN0W8WogK8", "4ZDUKoVvpec"
IGNITE, SWINGS, CLASH, FORCE, CIVIC, NEEDLE = "fx_oXCprxiPiok", "fx_JxlmDx-lBdM", "fx_RlHO7-YYK-g", "fx_k02TOzLUJwQ", "fx_j-6_WN7pA90", "fx_wkaYI_PkGxI"
NAMES = {KET: 'Memetopia Coverup "Yoda\'s ketamine addiction"', PAIN: 'Vnlist "yoda endures maximum pain"', ORDER: 'Spine_apples "Yoda during Order 66"', FACTORY: 'JakeMac "[ASMR] Yoda Robs The Ketamine Factory To Fuel his addiction"',
         SCREAM: 'Jakosn "Lego Yoda death sound"', STRIKES_BACK: 'Captain_Brandon "Lego Yoda C&B Torture ASMR Strikes Back"',
         IGNITE: 'Sound FX "LIGHT SABER IGNITION SOUND EFFECT - FREE"', SWINGS: 'SOUND FOUND FX "Lightsaber Swings & Energy Clashes (Royalty Free)"', CLASH: 'Sound Library "All Lightsaber Deflect Sounds (Fortnite)"',
         FORCE: 'twopatti es "Force Push"', CIVIC: 'TheAutoClub "HONDA CIVIC EXI PROSMATEC 7th Generation: Startup/ Exhaust/ Revving/ Engine Sound"', NEEDLE: 'Sound Dimension "Health Syringe Sound Effect | Far Cry 4 Sounds"'}
# event: [(video, from, seconds)]
VOICE = {
    "spawn": [(FACTORY, 66.35, 1.6), (FACTORY, 35.15, 1.75)],                                            # Found you I have. / Very exciting this is.
    "ketamine": [(KET, 1.1, 2.3)],                                                                       # Ketamine I need.
    "pain": [(PAIN, 3.85, 3.2), (STRIKES_BACK, 4.7, 3.25)],                                              # Maximum pain I must endure. / Endure the pain to defeat the Sith I must.
    "ult": [(KET, 32.5, 3.9)],                                                                           # Run over people in my 2001 Honda Civic I must.
    "kill": [(ORDER, 68.0, 2.7), (FACTORY, 98.5, 2.55), (FACTORY, 104.5, 1.75)],                         # Killed eight clones already I have. / Chosen your fate you have. / Time to die it is.
    "taunt": [(ORDER, 20.95, 1.75), (FACTORY, 78.65, 2.4), (FACTORY, 90.9, 1.8), (KET, 14.8, 2.85)],      # Slime you anyway I might. / Give me ketamine or die you will. / Last chance I am giving you. / Bad things for ketamine I have done.
    "pick": [(FACTORY, 84.4, 3.5)],                                                                      # Advise you to not mess with the Jedi master I will.
    "death": [(SCREAM, .46, 1.32)],                                                                      # The scream of Lego Yoda.
    "hurt": [(FACTORY, 98.5, .7), (KET, 6.55, .38), (KET, 32.55, .5)],                                   # Mmm.
}
SFX = {
    "ignite": [(IGNITE, .87, 1.6)], "swing": [(SWINGS, .18, .85), (SWINGS, 1.32, .85), (SWINGS, 2.25, .75), (SWINGS, 5.65, .75), (SWINGS, 6.45, .7), (SWINGS, 7.35, .65)],
    "deflect": [(CLASH, a, b - a) for a, b in ((.18, 1.03), (1.60, 2.42), (2.81, 3.88), (4.14, 4.83), (5.03, 5.91), (6.07, 7.03))],
    "push": [(FORCE, .86, 1.0)], "inject": [(NEEDLE, .2, 1.45)], "engine": [(CIVIC, 20.6, 3.4)],
}
LOUD = {"voice": -17., "sfx": -18.}


def cut(src, a, n, out, loud):
    raw = subprocess.check_output(["ffmpeg", "-nostdin", "-v", "error", "-ss", str(a), "-t", str(n), "-i", "%s/%s.m4a" % (D, src), "-ac", "1", "-ar", "44100", "-f", "s16le", "-"], timeout=60)
    x = [v / 32768. for v in array.array("h", raw)]
    rows = sorted(sum(v * v for v in x[i:i + 2205]) / 2205 for i in range(0, max(len(x) - 2205, 1), 2205))
    top = rows[len(rows) // 2:]                                                                          # The louder half: pauses don't count.
    gain = 10 ** ((loud - 10 * math.log10(sum(top) / len(top) + 1e-9)) / 20)
    m, i0, i1 = len(x), int(44100 * .012), int(44100 * min(.12, n * .15))
    y = array.array("h", (int(32767 * .97 * math.tanh(v * gain) * min(1, i / i0) * min(1, (m - i) / i1)) for i, v in enumerate(x)))
    subprocess.run(["ffmpeg", "-nostdin", "-v", "error", "-y", "-f", "s16le", "-ar", "44100", "-ac", "1", "-i", "-", "-c:a", "libvorbis", "-q:a", "5", out], input=y.tobytes(), check=True, timeout=60)
    return round(m / 44100, 2)


path = A + "/index.json"
index = {k: v for k, v in json.load(open(path, encoding="utf-8")).items() if "/yoda/" not in k or ONLY}
for kind, all_ in (("voice", VOICE), ("sfx", SFX)):
    os.makedirs("%s/%s/yoda" % (A, kind), exist_ok=True)
    for e, l in all_.items():
        if ONLY and "%s/yoda/%s" % (kind, e) not in ONLY:
            continue
        row = index["%s/yoda/%s" % (kind, e)] = {"files": [], "about": "", "secs": []}
        for i, (src, a, n) in enumerate(l):
            out = "%s/yoda/%s_%d.ogg" % (kind, e, i + 1)
            row["secs"].append(cut(src, a, n, "%s/%s" % (A, out), LOUD[kind])); row["files"].append(out)
        row["about"] = "; ".join("YouTube %s, https://www.youtube.com/watch?v=%s" % (NAMES[s], s[3:] if s.startswith("fx_") else s) for s in dict.fromkeys(s for s, _, _ in l))
with open(path, "w", encoding="utf-8", newline="\n") as f:
    f.write("{\n" + ",\n".join("  %s: %s" % (json.dumps(k, ensure_ascii=False), json.dumps(v, ensure_ascii=False)) for k, v in index.items()) + "\n}\n")
for k, v in index.items():
    if "/yoda/" in k and (not ONLY or k in ONLY):
        print("| `%s` | %s | none stated; belongs to its owner |" % (k, v["about"]))
