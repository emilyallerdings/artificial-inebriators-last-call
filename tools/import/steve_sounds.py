"""Steve's lines, hit sound and ult song: python tools/import/steve_sounds.py <folder>   (from the project folder; needs ffmpeg)
<folder> has the owner's YouTube links (2026-12-30) as <id>/v.webm or <id>/v.m4a. Each piece is cut out, brought to the loudness of its
kind and faded at its ends. Everything else of his (sword, blocks, death, taunt ...) comes from sound_list.py.
Writes the files and only their own lines in index.json, then prints the rows for docs/CREDITS.md."""
import array, glob, json, math, os, re, subprocess, sys
D, A = sys.argv[1], "assets/audio"
JOCKEY, FLINT, SONG, HIT, ARMOR, MINES, STEVE = "WH1VhgzJ6Rs", "hUM7NlksIts", "41O_MydqxTU", "OLJbtULNOaM", "NRH7qKg9C5g", "B9_To3JkwRc", "lg4woguInY0"
NAMES = {JOCKEY: 'SowaSFX "“Chicken Jockey” Minecraft Movie Sound Effect"', FLINT: 'Higher Quality Uploads "Flint & Steel | A Minecraft Movie (HDR+)"',
         SONG: 'WaterTower Music "Jack Black - Steve\'s Lava Chicken (Official Music Video)"', HIT: 'RecepKaragöz "Minecraft hit sound - 1080p60fps"',
         ARMOR: 'Entertainment Access "Full Diamond Armor In The Stash - A MINECRAFT MOVIE Clip (2025)"', MINES: 'KonaTea "“And as a child I yearned for the mines”"',
         STEVE: 'The Animated One "“I… am STEVE” A minecraft movie trailer vs movie comparison"'}
# event: [(video, from, seconds)]
CUTS = {
    "voice/steve/spawn": [(STEVE, 7.3, 3.15), (MINES, 2.86, 3.3), (ARMOR, 9.34, 1.58)],  # I... am Steve. / As a child I yearned for the mines. / Diamond armor, full set.
    "voice/steve/fire": [(FLINT, 1.82, 1.2)],                                            # Flint and steel.
    "voice/steve/jockey": [(JOCKEY, .24, 2.36)],                                         # Chicken jockey!
    "sfx/steve/hurt": [(HIT, .695, .2)],
    "music/ult_steve": [(SONG, 23.95, 17.0)],                                            # All of it, up to the bang behind it.
}
LOUD = {"voice": -17., "sfx": -18., "music": -17.5}


def cut(src, a, n, out, kind):
    ch = 2 if kind == "music" else 1
    raw = subprocess.check_output(["ffmpeg", "-nostdin", "-v", "error", "-ss", str(a), "-t", str(n), "-i", glob.glob("%s/%s/v.[wm][e4][ba]*" % (D, src))[0], "-ac", str(ch), "-ar", "44100", "-f", "s16le", "-"], timeout=60)
    x = [v / 32768. for v in array.array("h", raw)]
    w = 2205 * ch
    rows = sorted(sum(v * v for v in x[i:i + w]) / w for i in range(0, max(len(x) - w, 1), w))
    top = rows if kind == "music" else rows[len(rows) // 2:]                              # The louder half of speech: pauses don't count.
    gain = 10 ** ((LOUD[kind] - 10 * math.log10(sum(top) / len(top) + 1e-9)) / 20)
    m, i0, i1 = len(x) // ch, int(44100 * (.012 if kind != "sfx" else .001)), int(44100 * min(.12, n * .15))
    y = array.array("h", (int(32767 * .88 * math.tanh(v * gain / .88) * min(1, i // ch / i0) * min(1, (m - i // ch) / i1)) for i, v in enumerate(x)))
    subprocess.run(["ffmpeg", "-nostdin", "-v", "error", "-y", "-f", "s16le", "-ar", "44100", "-ac", str(ch), "-i", "-", "-c:a", "libvorbis", "-q:a", "5", out], input=y.tobytes(), check=True, timeout=60)
    return round(m / 44100, 2)


path = A + "/index.json"
text = open(path, encoding="utf-8", newline="").read()
for e, l in CUTS.items():
    row = {"files": [], "about": "; ".join("YouTube %s, https://www.youtube.com/watch?v=%s" % (NAMES[s], s) for s, _, _ in l), "secs": []}
    for i, (src, a, n) in enumerate(l):
        out = "%s_%d.ogg" % (e, i + 1)
        row["secs"].append(cut(src, a, n, "%s/%s" % (A, out), e.split("/")[0])); row["files"].append(out)
    line = '  "%s": %s' % (e, json.dumps(row, ensure_ascii=False))
    text, n = re.subn(r'(?m)^  "%s": \{.*\}(?=,?\r?$)' % re.escape(e), lambda _: line, text)
    if n == 0:                                                                            # New: behind the first of his of that kind.
        text = re.sub(r'(?m)^  "%s/steve/.*\},(?=\r?$)' % e.split("/")[0], lambda x: x.group(0) + "\n" + line + ",", text, count=1)
    print("| `%s` | %s | none stated; belongs to its owner |" % (e, row["about"].replace("|", "\\|")))
json.loads(text)
with open(path, "w", encoding="utf-8", newline="") as f:
    f.write(text)
