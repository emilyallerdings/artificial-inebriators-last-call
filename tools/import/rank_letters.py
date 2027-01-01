"""Draws the rank letters of the character select (assets/ui/ranks): python -P tools/import/rank_letters.py
Polished metal with a bevelled rim and a thick coloured outline, nothing behind it. The lower the rank, the less it shines."""
import os
from multiprocessing import Pool
import numpy as np
from PIL import Image, ImageDraw, ImageFont

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../assets/ui/ranks")
FONT = "C:/Windows/Fonts/arialbd.ttf"
N, SIZE = 768, 192  # Drawn at, saved at.
PLUS, OVER = 270, 36  # How high the plus of S+ is, of N, and how far it lies over the S, of SIZE.

# file: text, outline, dark, middle, light of the metal, shine 0..1
RANKS = {
    "s_plus": ("S+", "8a12e0", "9a5a00", "ffc21a", "fff6c8", 1.0),
    "s": ("S", "cc0610", "8f5600", "f2b61c", "fff3c4", 0.9),
    "a": ("A", "4a0410", "8c0a14", "f0303a", "ffc0b8", 0.68),
    "b": ("B", "260848", "4c1a90", "9a50ec", "e0c4ff", 0.5),
    "c": ("C", "06204c", "124a94", "3a8ce6", "b4dcff", 0.34),
    "d": ("D", "08300f", "1e6428", "4aa850", "b0e0ac", 0.16),
    "f": ("F", "1c1a1e", "56525a", "86818a", "a8a4ac", 0.0),
}


def rgb(h):
    return np.array([int(h[i:i + 2], 16) / 255 for i in (0, 2, 4)])


def distance(inside):
    """Exact distance of every pixel to the nearest one that is inside."""
    n = inside.shape[0]
    k = np.arange(n, dtype=np.float32)
    far = np.float32(4 * n * n)
    sq = (k[:, None] - k[None, :]) ** 2
    a = np.where(inside, np.float32(0), far)
    for _ in range(2):  # Columns, then rows.
        a = np.stack([(a[:, c][None, :] + sq).min(1) for c in range(n)], 1).T
    return np.sqrt(a)


def smooth(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def piece(text, outline, dark, mid, light, shine, high=N - 2 * 92, line=49):
    """One sign in the middle of an empty picture, high: how high it is without its outline, line: how far that reaches."""
    font = ImageFont.truetype(FONT, 800)
    im = Image.new("L", (N * 2, N * 2))
    d = ImageDraw.Draw(im)
    d.text((100, 100), text, 255, font)
    im = im.crop(im.getbbox())
    f = high / im.height
    im = im.resize((round(im.width * f), round(im.height * f)), Image.LANCZOS)
    full = Image.new("L", (N, N))
    full.paste(im, ((N - im.width) // 2, (N - im.height) // 2))
    glyph = np.asarray(full) > 127
    out, deep = distance(glyph), distance(~glyph)
    s = np.where(glyph, -deep, out)  # Below 0 inside.
    s = s - 16  # A little fatter and rounder than the font.
    y, x = np.mgrid[0:N, 0:N] / N
    D, M, L = rgb(dark), rgb(mid), rgb(light)
    mix = lambda a, b, t: a + (b - a) * t[..., None]

    # Face: metal, light from the top; the shiny ones have hard diagonal reflections and a white gloss.
    face = mix(M * np.ones((N, N, 3)), D, smooth(0.45, 0.95, y) * (0.35 + 0.25 * shine))
    face = mix(face, L, smooth(0.5, 0.05, y) * 0.45 * (0.3 + 0.7 * shine))
    u = x * 0.55 + y  # Diagonal.
    for a, b, k in ((0.30, 0.52 + 0.1 * (shine > 0.8), 0.95), (0.72, 0.79, 0.75), (0.86, 1.06, 0.85), (1.28, 1.33, 0.6)):
        band = smooth(a - 0.012, a + 0.012, u) * (1 - smooth(b - 0.07, b + 0.02, u))
        face = mix(face, L * 0.35 + 0.65, band * k * shine)
    for a, b in ((0.64, 0.69), (1.08, 1.2)) if shine > 0.8 else ((0.54, 0.61), (1.08, 1.2)):
        band = smooth(a - 0.02, a + 0.02, u) * (1 - smooth(b - 0.02, b + 0.02, u))
        face = mix(face, D, band * 0.5 * shine)
    # Rim: a bevel lit from the top left.
    gy, gx = np.gradient(s)
    lit = np.clip(-(gx * 0.5 + gy * 0.86), -1, 1)
    rim = mix(mix(M * np.ones((N, N, 3)), L, np.clip(lit, 0, 1) * (0.35 + 0.65 * shine)), D, np.clip(-lit, 0, 1) * 0.85)
    c = mix(face, rim, smooth(-27, -24, s))
    groove = smooth(-34, -30, s) * (1 - smooth(-26, -22, s))
    c = mix(c, D * 0.75, groove * (0.45 + 0.45 * shine))
    # Outline, with a dark line where the metal sits on it.
    edge = rgb(outline)
    o = mix(edge * np.ones((N, N, 3)), edge * 0.55, smooth(0.35, 1.0, y))
    o = mix(o, edge * 0.25, 1 - smooth(0, 14, s))
    c = mix(c, o, smooth(-1.5, 1.5, s))
    alpha = 1 - smooth(line - 3, line, s)
    outside = Image.fromarray((alpha < 0.98).astype(np.uint8) * 255).copy()  # What the outline closes off is filled.
    ImageDraw.floodfill(outside, (0, 0), 128)
    alpha = np.where(np.asarray(outside) == 255, 1, alpha)
    # Glints on the two best.
    if shine > 0.8 and text != "+":
        for px, py, r in ((0.235, 0.27, 0.13), (0.70, 0.77, 0.085)):
            dx, dy = np.abs(x - px) / r, np.abs(y - py) / r
            star = np.clip(1 - (dx ** 0.5 + dy ** 0.5), 0, 1) ** 0.7 + np.exp(-(dx ** 2 + dy ** 2) * 22) * 0.9
            c = mix(c, np.ones(3), np.clip(star * 1.6, 0, 1) * (s < line - 3))
    # Smaller, with colour weighted by alpha so the edge stays clean.
    k = N // SIZE
    small = lambda a: a.reshape(SIZE, k, SIZE, k, -1).mean((1, 3))
    a = small(alpha)
    col = small(c * alpha[..., None]) / np.maximum(a, 1e-4)
    return Image.fromarray((np.clip(np.concatenate([col, a], -1), 0, 1) * 255 + 0.5).astype(np.uint8), "RGBA")


def letter(text, *look):
    im = piece(text[0], *look)
    if len(text) > 1:  # The plus lies over the right edge of the letter, halfway up.
        edge = im.getchannel("A").getbbox()[2]
        plus = piece(text[1], *look, high=PLUS, line=34)
        box = plus.getchannel("A").getbbox()
        wide = Image.new("RGBA", (SIZE * 2, SIZE))
        wide.paste(im, (0, 0))
        wide.alpha_composite(plus.crop(box), (edge - OVER, (SIZE - box[3] + box[1]) // 2))
        im = wide
    left, _, right, _ = im.getchannel("A").point(lambda v: 255 * (v > 8)).getbbox()
    return im.crop((left, 0, right, SIZE))  # All as high as each other, as wide as they need.


def save(name):
    letter(*RANKS[name]).save(f"{OUT}/{name}.png")


if __name__ == "__main__":
    with Pool(4) as pool:
        pool.map(save, RANKS)
