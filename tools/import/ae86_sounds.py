"""Three sounds of the AE86 from the first game: python tools/import/ae86_sounds.py <folder of the first game>  (needs ffmpeg)
Its song for Overclock (as loud as the other songs), its short horn, and its tyres sliding, which go round and round."""
import json, re, subprocess, sys
A, FROM = "assets/audio/", sys.argv[1] + "/content/characters/ae86/"
L = {"music/ae86_gas": ("audio/overclock_music.ogg", "music/ult_ae86_1", "Supplied by the owner with the first game: \"Gas Gas Gas\" (Manuel)"),
     "sfx/ae86/honk": ("sound/horn.wav", "sfx/ae86/horn_1", "made for the first game"),
     "sfx/ae86/skid_loop": ("sound/skid_loop.wav", "sfx/ae86/skid_1", "made for the first game")}


def loud(path):
    out = subprocess.run(["ffmpeg", "-hide_banner", "-t", "30", "-i", path, "-af", "volumedetect", "-f", "null", "-"], capture_output=True, text=True).stderr
    return float(re.search(r"mean_volume: (\S+)", out)[1]), float(re.search(r"max_volume: (\S+)", out)[1])


I = json.load(open(A + "index.json", encoding="utf8"))
for key, (file, like, about) in L.items():
    mean, top = loud(FROM + file)
    gain = min(loud(A + like + ".ogg")[0] - mean, -0.5 - top)
    out = key + "_1.ogg"
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-i", FROM + file, "-map_metadata", "-1", "-vn", "-af", "volume=%.2fdB" % gain, "-ar", "44100", "-c:a", "libvorbis", "-q:a", "5", A + out], check=True)
    secs = float(subprocess.run(["ffprobe", "-v", "error", "-show_entries", "format=duration", "-of", "csv=p=0", A + out], capture_output=True, text=True).stdout)
    I[key] = {"files": [out], "about": about, "secs": [round(secs, 2)]}
    print(key, "%.1f dB" % gain, round(secs, 2))
open(A + "index.json", "w", encoding="utf8", newline="\n").write("{\n" + ",\n".join("  %s: %s" % (json.dumps(k), json.dumps(v, ensure_ascii=False)) for k, v in I.items()) + "\n}\n")
