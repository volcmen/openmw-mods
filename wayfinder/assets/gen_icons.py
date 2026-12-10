# Generates Wayfinder UI icons (white on transparent, 32-bit TGA). Run: uv run --with pillow gen_icons.py <outdir>
import sys, os
from PIL import Image, ImageDraw, ImageFilter
out = sys.argv[1]
S = 4
def canvas(w, h):
    return Image.new("RGBA", (w * S, h * S), (255, 255, 255, 0))
def save(img, name, w, h):
    img = img.resize((w, h), Image.LANCZOS)
    img.save(os.path.join(out, name), format="TGA", rle=False)
W = (255, 255, 255, 255); C = (255, 255, 255, 0)
def poly(d, pts, fill=W): d.polygon([(x * S, y * S) for x, y in pts], fill=fill)

def outlined(im, name, w, h, grow=3, shrink=0.86):
    # white shape + dark outline so tinted markers stay legible over any background
    sw, sh = im.size
    inner = im.resize((int(sw * shrink), int(sh * shrink)), Image.LANCZOS)
    big = Image.new("RGBA", im.size, (255, 255, 255, 0))
    big.paste(inner, ((sw - inner.width) // 2, (sh - inner.height) // 2), inner)
    a = big.split()[3].filter(ImageFilter.MaxFilter(grow * S * 2 // 2 * 2 + 1))
    dark = Image.new("RGBA", im.size, (0, 0, 0, 255)); dark.putalpha(a.point(lambda v: int(v * 0.9)))
    dark.alpha_composite(big)
    save(dark, name, w, h)

# marker: diamond with a round hole
im = canvas(64, 64); d = ImageDraw.Draw(im)
poly(d, [(32, 3), (61, 32), (32, 61), (3, 32)])
d.ellipse([(32 - 9) * S, (32 - 9) * S, (32 + 9) * S, (32 + 9) * S], fill=C)
outlined(im, "marker.tga", 64, 64)

# marker_float: downward pointing pin/arrow with hole
im = canvas(64, 64); d = ImageDraw.Draw(im)
poly(d, [(32, 62), (12, 28), (16, 14), (32, 4), (48, 14), (52, 28)])
d.ellipse([(32 - 9) * S, (26 - 9) * S, (32 + 9) * S, (26 + 9) * S], fill=C)
outlined(im, "marker_float.tga", 64, 64)

# door: arched door with knob
im = canvas(64, 64); d = ImageDraw.Draw(im)
d.rectangle([10 * S, 20 * S, 38 * S, 46 * S], fill=W)
d.pieslice([10 * S, 4 * S, 38 * S, 36 * S], 180, 360, fill=W)
d.rectangle([17 * S, 18 * S, 31 * S, 40 * S], fill=C)
d.pieslice([17 * S, 11 * S, 31 * S, 25 * S], 180, 360, fill=C)
d.ellipse([27 * S, 29 * S, 30 * S, 32 * S], fill=W)
outlined(im.transform(im.size, Image.AFFINE, (1, 0, -8 * S, 0, 1, -8 * S)), "marker_door.tga", 64, 64)

# travel: circle with double arrow cut out
im = canvas(64, 64); d = ImageDraw.Draw(im)
d.ellipse([2 * S, 2 * S, 46 * S, 46 * S], fill=W)
poly(d, [(10, 24), (19, 15), (19, 21), (29, 21), (29, 15), (38, 24), (29, 33), (29, 27), (19, 27), (19, 33)], fill=C)
outlined(im.transform(im.size, Image.AFFINE, (1, 0, -8 * S, 0, 1, -8 * S)), "marker_travel.tga", 64, 64)

# dot
im = canvas(16, 16); d = ImageDraw.Draw(im)
d.ellipse([1 * S, 1 * S, 15 * S, 15 * S], fill=W)
outlined(im, "dot.tga", 16, 16, 2, 0.9)

# carets
im = canvas(32, 16); d = ImageDraw.Draw(im); poly(d, [(2, 14), (16, 2), (30, 14), (16, 9)]); outlined(im, "caret_up.tga", 32, 16, 2, 0.9)
im = canvas(32, 16); d = ImageDraw.Draw(im); poly(d, [(2, 2), (16, 14), (30, 2), (16, 7)]); outlined(im, "caret_down.tga", 32, 16, 2, 0.9)

# tick (finished)
im = canvas(16, 16); d = ImageDraw.Draw(im); poly(d, [(2, 9), (4.5, 6.5), (6.5, 9), (12, 2.5), (14.5, 5), (6.5, 14)]); save(im, "tick.tga", 16, 16)

# edge arrows (off-screen target)
im = canvas(32, 32); d = ImageDraw.Draw(im); poly(d, [(4, 16), (24, 3), (24, 11), (30, 11), (30, 21), (24, 21), (24, 29)]); outlined(im, "arrow_left.tga", 32, 32)
im = canvas(32, 32); d = ImageDraw.Draw(im); poly(d, [(28, 16), (8, 3), (8, 11), (2, 11), (2, 21), (8, 21), (8, 29)]); outlined(im, "arrow_right.tga", 32, 32)

# action glyphs (16 px, white)
im = canvas(16, 16); d = ImageDraw.Draw(im); poly(d, [(2, 6), (9, 6), (9, 2), (14, 8), (9, 14), (9, 10), (2, 10)]); save(im, "act_goto.tga", 16, 16)
im = canvas(16, 16); d = ImageDraw.Draw(im); d.rounded_rectangle([1 * S, 2 * S, 15 * S, 11 * S], 3 * S, fill=W); poly(d, [(4, 10), (4, 15), (9, 10)]); save(im, "act_talk.tga", 16, 16)
im = canvas(16, 16); d = ImageDraw.Draw(im); d.line([(3 * S, 3 * S), (13 * S, 13 * S)], fill=W, width=3 * S); d.line([(13 * S, 3 * S), (3 * S, 13 * S)], fill=W, width=3 * S); save(im, "act_kill.tga", 16, 16)
im = canvas(16, 16); d = ImageDraw.Draw(im); poly(d, [(8, 1), (14, 6), (8, 15), (2, 6)]); save(im, "act_get.tga", 16, 16)
im = canvas(16, 16); d = ImageDraw.Draw(im); d.ellipse([2 * S, 2 * S, 14 * S, 14 * S], outline=W, width=2 * S); d.ellipse([6 * S, 6 * S, 10 * S, 10 * S], fill=W); save(im, "act_activate.tga", 16, 16)
im = canvas(16, 16); d = ImageDraw.Draw(im); d.ellipse([2 * S, 2 * S, 14 * S, 14 * S], outline=W, width=2 * S); d.line([(8 * S, 4 * S), (8 * S, 8 * S), (11 * S, 10 * S)], fill=W, width=2 * S); save(im, "act_wait.tga", 16, 16)

im = canvas(16, 16); d = ImageDraw.Draw(im); d.rectangle([3 * S, 1 * S, 13 * S, 15 * S], fill=W); [d.line([(5 * S, y * S), (11 * S, y * S)], fill=C, width=1 * S) for y in (5, 8, 11)]; save(im, "act_note.tga", 16, 16)

# strip: horizontal fade, thin lines on top/bottom edges, translucent body
w, h = 256, 32
img = Image.new("RGBA", (w, h))
px = img.load()
for x in range(w):
    t = min(x, w - 1 - x) / (w * 0.18)
    fade = max(0.0, min(1.0, t))
    for y in range(h):
        a = 0.28
        if y in (0, 1, h - 2, h - 1): a = 0.9
        px[x, y] = (255, 255, 255, int(255 * a * fade))
img.save(os.path.join(out, "strip.tga"), format="TGA", rle=False)
# tick: 1x? use white builtin texture instead; provide a small soft vertical tick anyway
print("ok")
