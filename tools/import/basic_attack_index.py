"""Enters the sounds made by basic_attack_sounds.sh in assets/audio/index.json (one line each, in order)."""
import json, os, re, subprocess
R = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..")
A = os.path.join(R, "assets", "audio")
names = re.findall(r"^mk (\S+)_\d+ ", open(os.path.join(R, "tools/import/basic_attack_sounds.sh"), encoding="utf-8").read(), re.M)
index = json.load(open(os.path.join(A, "index.json"), encoding="utf-8"))
for n in dict.fromkeys(names):
    files = ["sfx/%s_%d.ogg" % (n, i) for i in range(1, 9) if os.path.exists(os.path.join(A, "sfx/%s_%d.ogg" % (n, i)))]
    secs = [round(float(subprocess.check_output(["ffprobe", "-v", "error", "-show_entries", "format=duration", "-of", "csv=p=0", os.path.join(A, f)])), 2) for f in files]
    index["sfx/" + n] = {"files": files, "about": "layered from recordings already in the game (tools/import/basic_attack_sounds.sh)", "secs": secs}
    print(n, len(files), end="; ")
with open(os.path.join(A, "index.json"), "w", encoding="utf-8", newline="\n") as f:
    f.write("{\n" + ",\n".join("  %s: %s" % (json.dumps(k, ensure_ascii=False), json.dumps(index[k], ensure_ascii=False)) for k in sorted(index)) + "\n}\n")
