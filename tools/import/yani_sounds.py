"""Yani Neko's sounds out of the first game: python tools/import/yani_sounds.py (from the project's folder). Only made as loud as they were there, not cut."""
import json, os, subprocess
FROM = "../../artificial-inebriators/artificial-inebriators/content/characters/yani/sfx/"
SITE = "https://www.myinstants.com/en/instant/"
NEW = {
    "jump": [("diarrhea_jump__1.ogg", 4.6), ("diarrhea_jump__2.mp3", 5.5)],
    "fart": [("fart__1.mp3", 6.0), ("fart__2.mp3", -3.3), ("fart__3.mp3", -6.1), ("fart__4.ogg", 2.3), ("fart__5.mp3", 5.7)],
    "climb": [("cat_climb__1.mp3", -4.2)], "puff": [("smoke_puff__1.ogg", 0.0)], "smoke_break": [("smoke_break__1.ogg", 0.7)], "rush": [("nicotine_rush__1.mp3", 4.0)],
}
ABOUT = {
    "jump": f'myinstants "Explosive Diarrhea", {SITE}explosive-diarrhea-69231/; "Diarrhea Fart noise", {SITE}diarrhea-fart-noise-94851/',
    "fart": f'myinstants "Wet fart meme", {SITE}wet-fart-meme-47937/; "Fart", {SITE}fart/; "Loud Fart", {SITE}loud-fart/; "Taco Fart", {SITE}taco-fart-63569/; "Big fart", {SITE}big-fart/',
    "climb": f'myinstants "Angry Cat Meow", {SITE}angry-cat-meow/',
    "puff": "the first game's smoke_puff__1 (myinstants)", "smoke_break": "the first game's smoke_break__1 (myinstants)",
    "rush": f'myinstants "500 cigarettes (SHORTENED)", {SITE}500-cigarettes-shortened-14381/',
}
index = json.load(open("assets/audio/index.json", encoding="utf8"))
for name, files in NEW.items():
    out, secs = [], []
    for i, (file, gain) in enumerate(files):
        to = f"sfx/yani/{name}_{i + 1}.ogg"
        subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", FROM + file, "-map_metadata", "-1", "-vn", "-af", f"volume={gain}dB,alimiter=limit=0.9:level=false", "-ar", "44100", "-c:a", "libvorbis", "-q:a", "5", "assets/audio/" + to], check=True)
        out.append(to)
        secs.append(round(float(subprocess.run(["ffprobe", "-v", "error", "-show_entries", "format=duration", "-of", "csv=p=0", "assets/audio/" + to], capture_output=True, text=True).stdout), 2))
    index[f"sfx/yani/{name}"] = {"files": out, "about": ABOUT[name], "secs": secs}
index["voice/yani/ult"] = dict(index["voice/yani/kill"]) # UMAINYAA, as there. "500 cigarettes" goes with the Nicotine Rush.
with open("assets/audio/index.json", "w", encoding="utf8", newline="\n") as f:
    f.write("{\n" + ",\n".join(f"  {json.dumps(k, ensure_ascii=False)}: {json.dumps(v, ensure_ascii=False)}" for k, v in index.items()) + "\n}\n")
