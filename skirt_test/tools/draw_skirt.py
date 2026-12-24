# draws the skirt of the test: an original, plain pleated skirt in chunky pixels (the same pixel size as the game's melon)
# usage: python draw_skirt.py <out dir>     every picture is saved 4 times as big, so its hard pixel edges stay hard in the game
import sys, os, random
from PIL import Image
OUT = sys.argv[1]; os.makedirs(OUT, exist_ok=True); K = 4
LINE, DARK, MID, LIGHT, HI = (58, 12, 22), (104, 20, 34), (146, 30, 46), (182, 44, 58), (206, 66, 74)
GOLD_D, GOLD, GOLD_L = (142, 96, 34), (204, 156, 62), (238, 204, 112)
def save(im, n): im.resize((im.width * K, im.height * K), Image.NEAREST).save(os.path.join(OUT, n + ".png"))
def link(cls, j, last, rnd):
    """one link of a strip, 5 x 7 pixels: cls = b (back edge), m (between), f (front edge)"""
    im = Image.new("RGBA", (5, 7), (0, 0, 0, 0)); p = im.load()
    for y in range(7):
        row = [DARK, MID, LIGHT, MID, DARK]                              # (the fold lines are soft; only the outside is outlined)
        if j == 1 and y < 3: row = [DARK, DARK, MID, DARK, DARK]          # gathered under the waistband
        if cls == "b": row[0] = LINE
        if cls == "f": row[4] = LINE
        for x in range(5): p[x, y] = row[x] + (255,)
    # a few lighter and darker pixels, like the melon's skin has
    for _ in range(3):
        x, y = rnd.choice((1, 2, 3)), rnd.randrange(1, 6); c = p[x, y][:3]
        up = {DARK: MID, MID: LIGHT, LIGHT: HI, LINE: LINE}; dn = {HI: LIGHT, LIGHT: MID, MID: DARK, DARK: DARK, LINE: LINE}
        p[x, y] = (up if rnd.random() < .55 else dn)[c] + (255,)
    if last:                                                              # the hem: a gold ribbon and a dark edge
        for x in range(5):
            edge = (cls == "b" and x == 0) or (cls == "f" and x == 4)
            p[x, 4] = (LINE if edge else (GOLD_D, GOLD, GOLD_L, GOLD, GOLD_D)[x]) + (255,)
            p[x, 5] = (LINE if edge else (LINE, DARK, MID, DARK, DARK)[x]) + (255,)
            p[x, 6] = LINE + (255,)
    return im
rnd = random.Random(7)
for cls in "bmf":
    for j in range(1, 6): save(link(cls, j, j == 5, rnd), "c_%s%d" % (cls, j))
# the waistband, 11 x 3 pixels, with a small gold buckle
im = Image.new("RGBA", (11, 3), (0, 0, 0, 0)); p = im.load()
for y, row in enumerate(["LddddddGgdL", "LkkkkkkGlkL", "LLLLLLLGgLL"]):
    for x, c in enumerate(row): p[x, y] = {"L": (22, 16, 22), "d": (70, 56, 66), "k": (42, 32, 42), "G": GOLD_D, "g": GOLD, "l": GOLD_L}[c] + (255,)
save(im, "band")
print(sorted(os.listdir(OUT)))
