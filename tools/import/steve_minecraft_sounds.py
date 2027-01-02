"""The eating, shield, fire, zombie and chicken sounds Steve uses, unchanged out of the owner's own copy of Minecraft 1.21.1:
python tools/import/steve_minecraft_sounds.py <CurseForge's minecraft/Install folder>   (from the project folder; needs ffprobe)
Writes the files and only their own lines in index.json."""
import json, re, shutil, subprocess, sys
I, A = sys.argv[1], "assets/audio"
EVENTS = {"eat": ["random/eat1", "random/eat2", "random/eat3"], "burp": ["random/burp"], "block": ["item/shield/block%d" % i for i in range(1, 6)],
          "shield_break": ["random/break"], "fire_hurt": ["entity/player/hurt/fire_hurt%d" % i for i in range(1, 4)],
          "ignite": ["fire/ignite"], "burning": ["fire/fire"], "whoosh": ["mob/ghast/fireball4"],
          "zombie": ["mob/zombie/say1", "mob/zombie/say2", "mob/zombie/say3"], "zombie_hurt": ["mob/zombie/hurt1", "mob/zombie/hurt2"], "zombie_death": ["mob/zombie/death"],
          "chicken": ["mob/chicken/say1", "mob/chicken/say2", "mob/chicken/say3"], "chicken_hurt": ["mob/chicken/hurt1", "mob/chicken/hurt2"]}
which = json.load(open(I + "/versions/1.21.1/1.21.1.json"))["assetIndex"]["id"]
objects = json.load(open("%s/assets/indexes/%s.json" % (I, which)))["objects"]
path = A + "/index.json"
text = open(path, encoding="utf-8", newline="").read()
end = "\r\n" if "\r\n" in text else "\n"
for e, names in EVENTS.items():
    row = {"files": [], "about": "Minecraft Java Edition 1.21.1 (%s), from the owner's own copy" % ", ".join(names), "secs": []}
    for i, n in enumerate(names):
        h = objects["minecraft/sounds/%s.ogg" % n]["hash"]
        out = "sfx/steve/%s_%d.ogg" % (e, i + 1)
        shutil.copyfile("%s/assets/objects/%s/%s" % (I, h[:2], h), "%s/%s" % (A, out))
        secs = subprocess.check_output(["ffprobe", "-v", "error", "-show_entries", "format=duration", "-of", "csv=p=0", "%s/%s" % (A, out)], text=True)
        row["files"].append(out); row["secs"].append(round(float(secs), 2))
    line = '  "sfx/steve/%s": %s' % (e, json.dumps(row, ensure_ascii=False))
    text, n = re.subn(r'(?m)^  "sfx/steve/%s": \{.*\}(?=,?\r?$)' % e, lambda _: line, text)
    if n == 0:
        text = re.sub(r'(?m)^  "sfx/steve/.*\},(?=\r?$)', lambda x: x.group(0) + end + line + ",", text, count=1)
json.loads(text)
with open(path, "w", encoding="utf-8", newline="") as f:
    f.write(text)
