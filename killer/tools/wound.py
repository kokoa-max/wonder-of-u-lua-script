"""The blood that runs out of the wound on Outis' face: a thin run from the lower end of the wound down his cheek to his chin (trickle), and the drop that falls from there (drip).
Both are drawn three times as fine as he is, like his heads, in the reds of the burn that is painted on them. The script lets the run grow and shrink and lets the drops fall.
python wound.py <textures> <sheet.png>   draws a sheet with all four of his heads"""
import sys, os
from PIL import Image, ImageDraw
FINE = 3
# where the run comes out of the wound, in the pictures of his heads (his pixels from the left top corner; the four heads have it at the same place), and the joint of the heads
TOP, NECK = (21.0, 16.6), (12, 27)
JX = 6.5                              # (the column of the picture that lies on TOP)
C = {"r": (255, 23, 0), "d": (184, 16, 0), "k": (113, 15, 0), "s": (255, 96, 58)}
RUN = """
.....rrr..
.....rrrd.
.....rrrd.
.....rrd..
....rrrd..
....rrd...
....rrd...
....rrd...
...rrd....
...rrd....
.r.rd.....
.d.rd.....
.d.rd.....
...rrd....
...rrd....
....rd....
....rd....
....rrd...
....rrd...
...rrrd...
...srrd...
..ssrrdd..
..srrrdd..
...rrdd...
....dk....
""".strip().split("\n")
DROP = """
...r..
...r..
..rr..
..rrd.
.srrd.
.srrrd
srrrrd
srrrdd
rrrrdk
.rrdd.
..dk..
""".strip().split("\n")
def art(rows):
    im = Image.new("RGBA", (max(map(len, rows)), len(rows)), (0, 0, 0, 0))
    for y, r in enumerate(rows):
        for x, v in enumerate(r):
            if v in C: im.putpixel((x, y), C[v] + (255,))
    return im
def trickle():
    """the picture and what the script has to know about it: its size and its joint (the top of it) in his pixels, and how far below the joint its lower end is"""
    im = art(RUN); return im, dict(w=im.width / FINE, h=im.height / FINE, at=[JX / FINE, .5 / FINE], fine=FINE), dict(at=(TOP[0] - NECK[0], NECK[1] - TOP[1]), tip=((4.5 - JX) / FINE, -(im.height - .5) / FINE))
def drip():
    im = art(DROP); return im, dict(w=im.width, h=im.height, fine=FINE)
if __name__ == "__main__":
    T, out = sys.argv[1], sys.argv[2]; Z = 6; run, P, W = trickle(); dr, _ = drip(); N = ("head", "head_m", "head2", "head2_m")
    o = Image.new("RGB", (4 * (78 * Z // 2 + 170) + 10, 2 * (110 * Z // 2 + 10)), (128, 126, 118)); x = 0
    for i, n in enumerate(N):
        h = Image.open(os.path.join(T, n + ".png")).convert("RGBA")
        for j, k in enumerate((1.0, .55)):
            c = Image.new("RGBA", (90, 130), (0, 0, 0, 0)); c.alpha_composite(h, (0, 0))
            r = run.resize((run.width, max(1, round(run.height * k))), Image.NEAREST); px = round(TOP[0] * FINE - JX), round(TOP[1] * FINE - .5); c.alpha_composite(r, px)
            if j: c.alpha_composite(dr, (px[0] + 2, 96))
            b = c.resize((c.width * Z // 2, c.height * Z // 2), Image.NEAREST); o.paste(b, (10 + i * (78 * Z // 2 + 170) + j * 0, j * (110 * Z // 2 + 10)), b)
            s = c.resize((c.width * 2 // 5, c.height * 2 // 5), Image.LANCZOS); o.paste(s, (10 + i * (78 * Z // 2 + 170) + 270, 30 + j * (110 * Z // 2 + 10)), s)
    o.save(out); print(o.size, run.size, dr.size, P, W)
