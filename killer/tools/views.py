"""Outis' jacket in one piece for his attack poses, in three views: "turned" = half turned to the camera (hammer, handle), "half" = half turned away from it (axe, blade), "rear" = from behind (lance, scythe).
The jacket is a V: a narrow waist (18 pixels), above it it opens out to the chest and to square shoulders (36 pixels) that end where the sleeves begin; the hem swings out a little and ends at his hip.
Head and neck sit on the collar as in the user's drawing of him from the front (your_pictures/50_front_and_behind.png); the back of his head comes from there too (tools/cut_model.py). Colours and strokes are those of the user's drawings.
x runs to where he looks, y down, 0/0 = his hip. One unit = one of his pixels.
usage: python views.py <textures folder> [picture to look at]"""
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from PIL import Image, ImageDraw
C, K0, K1, K2, K3, G1, G2, G3, WHITE, PALE = (21, 27, 27), (0, 0, 0), (2, 3, 3), (7, 8, 8), (15, 15, 15), (50, 56, 56), (65, 70, 70), (70, 75, 75), (255, 255, 255), (216, 216, 216)      # the colours of the user's suit (as in back_view.py)
W, H, AT = 50, 74, (24, 68)
MORE = 4            # so many pixels wider on each side are his chest and his shoulders than the points below say. Nothing is added at the waist and below it, and nothing at the collar
def broad(p):
    """the V of his trunk: from the waist (y = -28) it opens out up to the chest (y = -44)"""
    x, y = p; k = max(0, min(1, (-28 - y) / 16)) * max(0, min(1, (abs(x) - 4) / 8)); return (x + round(MORE * k) * (1 if x > 0 else -1), y)
SHADE, DEEP = (14, 19, 19), (9, 12, 12)                                              # the sides that are turned away from the light
GOLD, LIT, BROWN = (196, 142, 60), (255, 220, 140), (130, 86, 30)
def new(): return Image.new("RGBA", (W, H), (0, 0, 0, 0))
def at(p): return (AT[0] + p[0], AT[1] + p[1])
def poly(im, P, c): ImageDraw.Draw(im).polygon([at(broad(p)) for p in P], fill=c + (255,))
def dots(im, L):
    """single pixels"""
    pixels(im, [(*broad((x, y)), c) for x, y, c in L])
def pixels(im, L):
    """only where there is cloth"""
    for x, y, c in L:
        p = at((x, y))
        if 0 <= p[0] < W and 0 <= p[1] < H and im.getpixel(p)[3]: im.putpixel(p, c + (255,))
def way(P):
    """all pixels of a line through these points"""
    L = []
    for (x0, y0), (x1, y1) in zip(P, P[1:]):
        n = max(abs(x1 - x0), abs(y1 - y0), 1); L += [(round(x0 + (x1 - x0) * i / n), round(y0 + (y1 - y0) * i / n)) for i in range(n + 1)]
    return list(dict.fromkeys(L))
def line(im, P, c, every=0):
    """a stroke; every = leave a gap at each n-th pixel"""
    pixels(im, [(x, y, c) for i, (x, y) in enumerate(way([broad(p) for p in P])) if not every or i % every])
def inside(im, P, c, over):
    """fills an area, but only where the cloth still has the colour "over" """
    m = Image.new("1", (W, H)); ImageDraw.Draw(m).polygon([at(broad(p)) for p in P], fill=1)
    for y in range(H):
        for x in range(W):
            if m.getpixel((x, y)) and im.getpixel((x, y))[:3] == over and im.getpixel((x, y))[3]: im.putpixel((x, y), c + (255,))
def turned():
    im = new()
    poly(im, [(-3, -62), (-6, -60), (-13, -58), (-14, -57), (-14, -52), (-13, -42), (-10, -28), (-10, -24), (-14, -6), (-14, -4), (3, -1), (5, -2), (12, -4), (13, -6), (9, -24), (8, -28), (11, -42), (13, -52), (13, -57), (12, -58), (9, -60), (7, -62)], C)
    inside(im, [(4, -60), (14, -60), (14, 0), (5, 0)], SHADE, C)                     # the far front is turned away
    inside(im, [(-15, -44), (-9, -44), (-8, -28), (-9, 0), (-15, 0)], SHADE, C)      # the side under his arm
    # shirt, collar and tie
    poly(im, [(-2, -63), (6, -63), (7, -58), (7, -51), (4, -38), (3, -38), (-2, -51), (-3, -60)], WHITE)
    line(im, [(-2, -60), (0, -57), (2, -59)], PALE); line(im, [(6, -60), (5, -57), (4, -59)], PALE); line(im, [(6, -56), (6, -50), (5, -45)], PALE); line(im, [(-2, -54), (1, -46)], PALE)
    poly(im, [(2, -59), (4, -59), (4, -57), (2, -57)], K0); poly(im, [(2, -56), (4, -56), (5, -44), (4, -38), (3, -38), (2, -44)], K0); dots(im, [(3, -58, K3), (3, -53, G1), (3, -48, K3)])
    # the lapels: broad, with a notch
    poly(im, [(-3, -61), (-6, -59), (-8, -51), (-6, -50), (-7, -48), (3, -35), (3, -38), (-2, -51)], C); poly(im, [(7, -61), (9, -59), (11, -51), (9, -50), (10, -48), (4, -35), (4, -38), (7, -51)], SHADE)
    line(im, [(-6, -59), (-8, -51), (-6, -50), (-7, -48), (3, -35)], K0); line(im, [(-5, -59), (-7, -52)], G2); line(im, [(-6, -47), (2, -37)], G1); line(im, [(-3, -60), (-2, -51), (3, -38)], K2)
    line(im, [(9, -59), (11, -51), (9, -50), (10, -48), (4, -35)], K0); line(im, [(8, -58), (10, -52)], G1); line(im, [(7, -60), (8, -51), (5, -39)], K2)
    # the front edge, the two buttons
    line(im, [(4, -35), (4, -2)], K0); line(im, [(3, -33), (3, -2)], G1, 5)
    for y in (-33, -23): dots(im, [(1, y, GOLD), (2, y, LIT), (1, y + 1, BROWN), (2, y + 1, GOLD), (0, y + 2, K1), (1, y + 2, K1), (2, y + 2, K1)])
    # the seams of the sleeves: square shoulders
    line(im, [(-10, -59), (-11, -52), (-11, -45), (-13, -41)], K1); line(im, [(-13, -57), (-11, -58)], G3); line(im, [(-13, -56), (-13, -50)], G1); line(im, [(10, -59), (11, -52), (11, -43)], K0); line(im, [(12, -57), (12, -51)], G1)
    # folds that run to the upper button, the waist
    line(im, [(-1, -31), (-5, -29), (-9, -30)], K1); line(im, [(-2, -32), (-5, -30)], G2); line(im, [(-1, -28), (-5, -25), (-10, -26)], K0); line(im, [(-6, -27), (-9, -28)], G1); line(im, [(-2, -21), (-6, -21), (-9, -23)], K1); line(im, [(6, -30), (8, -28)], K0); line(im, [(6, -25), (9, -24)], K0); line(im, [(6, -29), (7, -27)], G1)
    # the seam of the side, the pocket, the hem
    line(im, [(-8, -45), (-8, -34)], K2); line(im, [(-8, -19), (-9, -5)], K2, 6)
    line(im, [(-12, -17), (-5, -15)], K0); line(im, [(-12, -16), (-13, -13)], K1); line(im, [(-13, -13), (-6, -11)], K1); line(im, [(-5, -14), (-6, -11)], K1); line(im, [(-11, -14), (-7, -13)], G1)
    line(im, [(-13, -5), (3, -2)], G1, 7); line(im, [(6, -3), (12, -5)], G1, 4); line(im, [(-14, -4), (3, -1)], K1); line(im, [(5, -2), (12, -4)], K1); line(im, [(8, -20), (9, -5)], K1, 5)
    # the clip on his breast pocket
    for x, y, c in [(-10, -48, LIT), (-9, -48, GOLD), (-10, -47, BROWN), (-11, -46, LIT), (-10, -46, GOLD), (-8, -46, LIT), (-8, -45, GOLD), (-8, -44, GOLD), (-9, -43, BROWN), (-8, -43, BROWN)]: dots(im, [(x + 1, y, c)])
    return im
def half():
    im = new()
    poly(im, [(-2, -64), (6, -64), (6, -61), (-2, -61)], WHITE); line(im, [(-2, -62), (6, -62)], PALE)
    poly(im, [(-3, -62), (-6, -60), (-13, -58), (-14, -57), (-14, -52), (-12, -42), (-9, -28), (-9, -24), (-14, -6), (-14, -4), (-6, -2), (-4, -3), (11, -3), (13, -4), (13, -6), (9, -24), (9, -28), (12, -41), (13, -50), (12, -56), (9, -59), (7, -62)], C)
    inside(im, [(-15, -58), (-7, -58), (-7, -42), (-6, -27), (-7, 0), (-15, 0)], SHADE, C)                     # the far side of his back
    # the collar
    line(im, [(-3, -62), (7, -62)], G1); line(im, [(-7, -58), (-3, -56), (5, -56), (10, -58)], K0); line(im, [(-5, -59), (-2, -58)], G2)
    # the seam of the back, open at the bottom
    line(im, [(-6, -55), (-7, -44), (-6, -28), (-6, -22), (-7, -3)], K0); line(im, [(-5, -52), (-6, -44), (-5, -32)], G1, 6); line(im, [(-6, -14), (-6, -3)], G1, 5)
    # the seam of the far sleeve: a square shoulder; the seam of the near sleeve lies under the arm
    line(im, [(-11, -59), (-11, -50), (-12, -42)], K0); line(im, [(-13, -57), (-13, -51)], G1); line(im, [(-13, -57), (-12, -58)], G2); line(im, [(-1, -55), (-2, -49), (1, -41)], K2)
    # folds: from the shoulder blade to the waist
    line(im, [(1, -40), (5, -37), (11, -40)], K1); line(im, [(2, -38), (5, -36)], G1); line(im, [(-1, -36), (0, -31), (-3, -27)], K2); line(im, [(-2, -29), (3, -27), (8, -29)], K0); line(im, [(-1, -31), (3, -29)], G2); line(im, [(-3, -24), (2, -23), (9, -25)], K1); line(im, [(4, -25), (7, -26)], G1); line(im, [(-9, -27), (-7, -26)], K0); line(im, [(-10, -23), (-8, -23)], K0)
    # the seam of the side, the pocket, the hem
    line(im, [(4, -35), (4, -30)], K2); line(im, [(3, -21), (3, -4)], K2, 6)
    line(im, [(5, -16), (11, -18)], K0); line(im, [(5, -15), (6, -12)], K1); line(im, [(6, -12), (12, -14)], K1); line(im, [(7, -14), (10, -15)], G1)
    line(im, [(-13, -5), (-8, -4)], G1, 4); line(im, [(-5, -5), (12, -5)], G1, 6); line(im, [(-14, -4), (-7, -2)], K1); line(im, [(-4, -3), (11, -3), (13, -4)], K1)
    im.putpixel(at((-7, -2)), (0, 0, 0, 0)); return im
def rear():
    im = new()
    poly(im, [(-4, -64), (4, -64), (4, -61), (-4, -61)], WHITE); line(im, [(-4, -62), (4, -62)], PALE)
    poly(im, [(-5, -62), (-7, -60), (-13, -58), (-14, -57), (-14, -52), (-12, -42), (-9, -28), (-9, -24), (-13, -6), (-13, -4), (0, -2), (13, -4), (13, -6), (9, -24), (9, -28), (12, -42), (14, -52), (14, -57), (13, -58), (7, -60), (5, -62)], C)
    inside(im, [(6, -58), (15, -58), (15, 0), (8, 0), (6, -26)], SHADE, C)
    line(im, [(-5, -62), (5, -62)], G1); line(im, [(-8, -58), (-3, -56), (3, -56), (8, -58)], K0); line(im, [(-5, -59), (-2, -58)], G2)
    line(im, [(0, -55), (0, -2)], K0); line(im, [(-1, -50), (-1, -30)], G1, 6); line(im, [(-1, -14), (-1, -3)], G1, 5)
    for s, a, b in ((-1, K1, G2), (1, K0, G1)):
        line(im, [(s * 11, -59), (s * 11, -50), (s * 12, -42)], a); line(im, [(s * 13, -57), (s * 13, -51)], G1); line(im, [(s * 13, -57), (s * 12, -58)], b)
        line(im, [(s * 10, -40), (s * 5, -38), (s * 3, -40)], K1); line(im, [(s * 8, -38), (s * 5, -36)], G1); line(im, [(s * 9, -28), (s * 4, -27), (s * 2, -29)], K0); line(im, [(s * 6, -29), (s * 3, -31)], b); line(im, [(s * 9, -24), (s * 5, -23)], K1); line(im, [(s * 6, -35), (s * 5, -30)], K2); line(im, [(s * 6, -21), (s * 8, -5)], K2, 6)
    line(im, [(-13, -5), (-2, -3)], G1, 5); line(im, [(2, -3), (12, -5)], G1, 5); line(im, [(-13, -4), (0, -2), (13, -4)], K1); return im
CUT = ((2, -8), (8, -2))
def pad(base=C, light=G2, seam=K0):
    """a shoulder of its own: it sits on the joint, over the jacket, and turns a little with the arm. Its left side is the seam towards the neck; the sleeve goes on to the right and downwards.
    Its outer top corner is cut off: from CUT[0] on the top edge it slopes straight down to CUT[1] and into the sleeve (so the user drew it, 38589)"""
    im = new(); (x0, y0), (x1, y1) = CUT; poly(im, [(-4, -7), (-3, -8), (x0, y0), (x1, y1), (8, 3), (5, 6), (-2, 6), (-4, 4)], base); line(im, [(-4, 4), (-4, -7)], seam); line(im, [(-3, 5), (-2, 6)], seam)
    line(im, [(-2, -8), (x0, -8)], light, 6); line(im, [(-3, -6), (-3, 2)], G1, 4); line(im, [(3, 5), (6, 2)], K2)
    return im
PICTURES = {"turned": (turned, AT, 2), "half": (half, AT, 2), "rear": (rear, AT, 2), "pad": (pad, AT, 2), "pad_far": (lambda: pad(SHADE, G1), AT, 2)}
def picture(name):
    """the picture and its entry for rig.PART: size, where his hip is, how many pixels of the file one pixel has"""
    f, a, fine = PICTURES[name]; im = f(); b = im.getbbox(); im = im.crop(b); return im.resize((im.width * fine, im.height * fine), Image.NEAREST), dict(w=im.width, h=im.height, at=[a[0] - b[0], a[1] - b[1]], fine=fine)
def add():
    """hands the pictures to rig.py (shapes.json doesn't know them)"""
    import rig
    for n in PICTURES: rig.IMG[n], rig.P[n] = picture(n)
if __name__ == "__main__":
    os.makedirs(sys.argv[1], exist_ok=True)
    for n in PICTURES: im, e = picture(n); im.save(os.path.join(sys.argv[1], n + ".png")); print(n, im.size, e)
    if len(sys.argv) > 2:
        L = [picture(n) for n in PICTURES]; Z = 10; w = sum(e["w"] * Z + 20 for _, e in L); o = Image.new("RGBA", (w, max(e["h"] for _, e in L) * Z + 20), (125, 123, 118, 255)); x = 10
        for im, e in L: q = im.resize((e["w"] * Z, e["h"] * Z), Image.NEAREST); r, g, b, a = q.split(); q = Image.merge("RGBA", [c.point(lambda v: min(255, int(255 * (v / 255) ** .72))) for c in (r, g, b)] + [a]); o.alpha_composite(q, (x, 10)); x += q.width + 20
        o.convert("RGB").save(sys.argv[2])
