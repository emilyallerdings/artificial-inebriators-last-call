"""The ten pictures of a block being dug up, side by side, out of the owner's own copy of Minecraft 1.21.1:
python tools/import/steve_cracks.py <CurseForge's minecraft/Install folder>   (from the project folder; needs Pillow)"""
import io, sys, zipfile
from PIL import Image
z = zipfile.ZipFile(sys.argv[1] + "/versions/1.21.1/1.21.1.jar")
out = Image.new("RGBA", (160, 16))
for i in range(10):
    out.paste(Image.open(io.BytesIO(z.read("assets/minecraft/textures/block/destroy_stage_%d.png" % i))).convert("RGBA"), (i * 16, 0))
out.save("assets/fx/steve_cracks.png")
