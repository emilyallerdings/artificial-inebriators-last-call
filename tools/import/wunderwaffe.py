"""The owner's Wunderwaffe model (WunderWaffe_Fan_Art_LowPoly.glb) made fit for the game: python -I tools/import/wunderwaffe.py THE.glb assets/weapons/wunderwaffe.glb
Same mesh; pictures at 1024, no see-through, a gentler glow, cameras gone; muzzle along +Z, pistol grip at the origin."""
import io, json, site, struct, sys
sys.path.append(site.getusersitepackages())
from PIL import Image
SIZE, GRIP = 0.6, (0.0, 0.06, 0.53)
b = open(sys.argv[1], "rb").read()
n = struct.unpack("<I", b[12:16])[0]
j = json.loads(b[20:20 + n]); data = b[28 + n:]
pics = {i["bufferView"]: i for i in j["images"]}
out = bytearray()
for k, v in enumerate(j["bufferViews"]):
    o = v.get("byteOffset", 0); part = data[o:o + v["byteLength"]]
    if k in pics:
        f = io.BytesIO(); Image.open(io.BytesIO(part)).convert("RGB").resize((1024, 1024), Image.LANCZOS).save(f, "JPEG", quality=92)
        part = f.getvalue(); pics[k]["mimeType"] = "image/jpeg"; pics[k]["name"] = pics[k]["name"].split(".")[0]
    out += b"\0" * (-len(out) % 4)
    v["byteOffset"] = len(out); v["byteLength"] = len(part); out += part
out += b"\0" * (-len(out) % 4)
j["buffers"] = [{"byteLength": len(out)}]
m = j["materials"][0]; m["name"] = "wunderwaffe"; m["alphaMode"] = "OPAQUE"
m["extensions"]["KHR_materials_emissive_strength"]["emissiveStrength"] = 2.5
j.pop("cameras", None)
# Half a turn round Y, then the grip to the origin.
j["nodes"] = [{"name": "Wunderwaffe", "children": [1, 2], "rotation": [0, 1, 0, 0], "scale": [SIZE] * 3, "translation": [GRIP[0] * SIZE, -GRIP[1] * SIZE, GRIP[2] * SIZE]},
    {"name": "Gun", "mesh": 0}, {"name": "Gun2", "mesh": 1}]
j["scenes"] = [{"nodes": [0]}]; j["scene"] = 0
t = json.dumps(j, separators=(",", ":")).encode(); t += b" " * (-len(t) % 4)
open(sys.argv[2], "wb").write(struct.pack("<4sIII4s", b"glTF", 2, 28 + len(t) + len(out), len(t), b"JSON") + t + struct.pack("<I4s", len(out), b"BIN\0") + out)
