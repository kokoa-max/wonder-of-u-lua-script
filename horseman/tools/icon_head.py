"""The save's list icon with the new flame head: the user's own full picture on the night sky, exactly as draw_buttons.py
makes it, but with the flame of textures/r_head.png in place of the first flame.
Usage: python icon_head.py <textures dir> <full picture> <first flame picture> <out.png>"""
import os, sys
import numpy as np
from PIL import Image, ImageDraw
tex, full, first, out = sys.argv[1:5]
S = 256
SIZE, OLD_SIZE = 0.32, 0.7                       # CONFIG.HEAD_SCALE now, and with the first flame
ROOT, OLD_ROOT = (146, 90), (60, 41)             # CONFIG.HEAD_AT now, and with the first flame
pic = Image.open(full).convert("RGBA")
bb = pic.getchannel("A").point(lambda v: 255 if v > 30 else 0).getbbox()
def find(part):                                  # where one of his pieces sits in the full picture
    p, a = np.array(part.convert("RGBA")).astype(int), np.array(pic).astype(int)
    ys, xs = np.where(p[..., 3] > 250); want = p[ys, xs, :3]; best = (0, 0, 0)
    for dy in range(-ys.min(), a.shape[0] - ys.max()):
        for dx in range(-xs.min(), a.shape[1] - xs.max()):
            q = a[ys + dy, xs + dx]
            best = max(best, (int(((np.abs(q[:, :3] - want).max(axis=1) < 12) & (q[:, 3] > 200)).sum()), dx, dy))
    return best[1], best[2], best[0] / len(xs)
old, collar = Image.open(first).convert("RGBA"), Image.open(os.path.join(tex, "r_torso.png")).convert("RGBA")
hx, hy, share = find(old); assert share > 0.99, share
cx, cy, cshare = find(collar)
# take the first flame out; where it lay over his collar, the collar comes back
px, o, c = pic.load(), old.load(), collar.load(); back = 0
for y in range(old.height):
    for x in range(old.width):
        if o[x, y][3] == 0: continue
        X, Y = x + hx, y + hy; u, v = X - cx, Y - cy
        if 0 <= u < collar.width and 0 <= v < collar.height and c[u, v][3] > 200: px[X, Y] = c[u, v]; back += 1
        else: px[X, Y] = (0, 0, 0, 0)
pic = pic.crop(bb)
k = min(220 / pic.width, 220 / pic.height)
pic = pic.resize((max(1, int(pic.width * k)), max(1, int(pic.height * k))), Image.NEAREST)
ic = Image.new("RGBA", (S, S), (0, 0, 0, 255)); d = ImageDraw.Draw(ic)
for y in range(S):
    col = (int(18 + 20 * y / S), int(14 + 10 * y / S), int(30 + 16 * y / S), 255); d.line((0, y, S, y), fill=col)
d.ellipse((150, 18, 226, 94), fill=(236, 228, 200, 255)); d.ellipse((140, 12, 206, 78), fill=(24, 18, 34, 255))
at = ((S - pic.width) // 2, S - pic.height - 12)
ic.alpha_composite(pic, at)
# the new flame, its root on his neck, as big as the first one was
new = Image.open(os.path.join(tex, "r_head.png")).convert("RGBA"); q = SIZE / OLD_SIZE * k
new = new.resize((round(new.width * q), round(new.height * q)), Image.LANCZOS)
nx, ny = at[0] + (hx + OLD_ROOT[0] - bb[0]) * k, at[1] + (hy + OLD_ROOT[1] - bb[1]) * k
# its soft glow, just behind it
GLOW, GLOW_PX, MID = 0.5, 1.5 / 0.02, (142, 58)               # CONFIG.HEAD_GLOW, HEAD_GLOW_SIZE in pixels, HEAD_GLOW_AT
g = Image.open(os.path.join(tex, "halo.png")).convert("RGBA").resize((round(GLOW_PX * k),) * 2, Image.LANCZOS)
g.putalpha(g.getchannel("A").point(lambda v: int(v * GLOW)))
ic.alpha_composite(g, (round(nx + (MID[0] - ROOT[0]) * q - g.width / 2), round(ny + (MID[1] - ROOT[1]) * q - g.height / 2)))
ic.alpha_composite(new, (round(nx - ROOT[0] * q), round(ny - ROOT[1] * q)))
ic.save(out)
print("first flame found at", (hx, hy), "| collar at", (cx, cy), "%.0f%%" % (cshare * 100), "| collar pixels put back", back, "| icon", ic.size)
