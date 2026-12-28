"""One picture with all nine weapons in his hands: how he gets ready, how he strikes (and how he shows the needle sword afterwards), and his sharp knee and elbow from near.
usage: python sheet_poses.py <out.png> [pixels per pixel of his, 2]"""
import math, sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import poses, hold, rig, weapons
from PIL import Image, ImageDraw, ImageFont
OUT, Z = sys.argv[1], float(sys.argv[2]) if len(sys.argv) > 2 else 2
def font(size, bold=True): return ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSans%s.ttf" % ("-Bold" if bold else ""), int(size * Z))
BG, GROUND, INK, PALE = (125, 123, 118), (46, 46, 46), (18, 18, 22), (222, 220, 214)
def figure(n, key):
    """one pose, cut out: the picture and where the middle of his feet is in it"""
    p = poses.MOVES[n][key]; W, H = int(900 * Z), int(420 * Z); at = (int(430 * Z), int(406 * Z)); c = Image.new("RGBA", (W, H), (0, 0, 0, 0)); hold.show(c, hold.make(p), at, Z, p.get("pic", poses.weapon(n)), layer=p.get("layer", "hand")); b = c.getbbox(); return c.crop((b[0], b[1], b[2], at[1] + int(4 * Z)))
def joint(kind, bend):
    q = Z * 1.9; p = dict(rig.ZERO); c = Image.new("RGBA", (int(150 * q), int(220 * q)), (0, 0, 0, 0)); a = bend / 2
    if kind == "knee": p.update(thigh=a, shin=-bend, foot=-a * .3); rig.draw(c, p, (60 * q, 200 * q), q, order=["foot", "knee", "shin", "thigh"])
    else: p.update(arm=a - bend, fore=bend, hand=0); rig.draw(c, p, (60 * q, 210 * q), q, order=["hand", "elbow", "fore", "arm"])
    return c.crop(c.getbbox())
ROWS = [[(1, "wind", "hit"), (2, "wind", "hit"), ("2b", "wind", "hit")], [(3, "wind", "hit", "stay"), (4, "wind", "hit"), ("4b", "wind", "hit")], [(5, "carry", "wind", "hit"), (6, "wind", "hit")], [(7, "carry", "hit"), (9, "wind", "hit")], [(8, "wind", "hit", "stay")]]
GAP, BETWEEN, TOP, FLOOR = int(16 * Z), int(52 * Z), int(30 * Z), int(12 * Z); lines = []
for row in ROWS:
    L = []; x = 0
    for g in row:
        if g == "joints": pics = [joint("knee", 95), joint("elbow", 95)]; name = "sharp knee, sharp elbow"
        else: pics = [figure(g[0], k) for k in g[1:]]; name = "%s  %s" % (str(g[0]).strip("b"), weapons.NAMES[poses.weapon(g[0])] + (" (another move)" if "b" in str(g[0]) else ""))
        L.append((x, name, pics)); x += sum(p.width for p in pics) + GAP * (len(pics) - 1) + BETWEEN
    lines.append((L, x - BETWEEN, max(p.height for _, name, pics in L for p in pics if "sharp" not in name)))
W = max(w for _, w, _ in lines) + 2 * BETWEEN; o = Image.new("RGB", (W, sum(h + TOP + FLOOR for _, _, h in lines)), BG); d = ImageDraw.Draw(o); y0 = 0
for L, w, h in lines:
    y = y0 + TOP + h - int(4 * Z); spare = (W - 2 * BETWEEN - w) / max(1, len(L) - 1); d.rectangle((0, y, W, y0 + TOP + h + FLOOR), fill=GROUND)
    for i, (x, name, pics) in enumerate(L):
        x = int(BETWEEN + x + spare * i); x0 = x
        for p in pics:
            foot = 0 if "sharp" in name else int(4 * Z)
            o.paste(p, (x, y + foot - p.height - (int(24 * Z) if "sharp" in name else 0)), p); x += p.width + GAP
        d.text((x0, y0 + int(8 * Z)), name, font=font(9.5), fill=INK)
    y0 += h + TOP + FLOOR
o.save(OUT); print(o.size)
