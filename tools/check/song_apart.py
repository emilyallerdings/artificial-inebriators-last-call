"""How far apart the machines of `tools/check/net.sh song` hear the jukebox: python song_apart.py <folder with host.log, b.log, c.log>"""
import re
import sys

at = {}
for who in ("host", "b", "c"):
    for line in open(f"{sys.argv[1]}/{who}.log", encoding="utf8"):
        m = re.match(r"SONG (\d+) (\S+) (\S+) (\S+)", line)
        if m:
            at.setdefault(int(m[1]), {})[who] = (m[2], float(m[3]), float(m[4]))
for s in sorted(at):
    r = at[s]
    if len(r) < 3:
        print("--  %4.1f s  only %s" % (s / 2, sorted(r)))
        continue
    same = len({v[0] for v in r.values()}) == 1
    _, began, secs = r["host"]
    off = {w: (v[1] - began + secs / 2) % secs - secs / 2 for w, v in r.items()}
    far = max(off.values()) - min(off.values())
    print("%s %4.1f s  %-34s %3.0f ms apart  (b %+.0f, c %+.0f)" % ("OK " if same and far < 0.06 else "BAD", s / 2, r["host"][0] if same else "DIFFERENT SONGS", far * 1000, off["b"] * 1000, off["c"] * 1000))
