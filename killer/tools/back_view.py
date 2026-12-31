"""Outis seen from behind, for the end of his last attack: his back to the camera, one hand in his pocket, the other one low on the scythe, looking back over his shoulder.
All of him but his head and the scythe is one still picture (like his run). His arms, legs, shoes, glove and handle are the user's own pieces, only put together anew; the back of the jacket is painted here in the
colours of his cloth. Places in his pixels from his hip, x to the right, y down; he holds the scythe on the right side of the picture.
usage: python back_view.py <out.png> [zoom] [flat]         (a picture to look at; tools/bake_script.py takes picture())"""
import math, os, sys; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from PIL import Image, ImageDraw
import rig, hold
P, IMG, J = rig.P, rig.IMG, rig.J; F = P["chest_in"]["fine"]; W, H, AT = 120, 210, (60, 74)                       # canvas in his pixels, and where his hip is in it
C, K0, K1, K2, K3, G1, G2, G3 = (21, 27, 27), (0, 0, 0), (2, 3, 3), (7, 8, 8), (15, 15, 15), (50, 56, 56), (65, 70, 70), (70, 75, 75); WHITE, PALE = (255, 255, 255), (216, 216, 216)
# his build seen from behind (the user, 2026-12-31: "make the back less wide and the waist smaller but the upper part more wide"): how much wider the shoulders and how much narrower the back, the waist, the hem and the hips are than
# in the first drawing of it; (height, factor), in between it goes over smoothly
BUILD = [(-60, 1.0), (-55, 1.12), (-46, 1.16), (-38, 1.03), (-27, .87), (-16, .79), (-9, .76), (3, .75), (12, .80), (22, .84)]
def V(x, y):
    for (y0, k0), (y1, k1) in zip(BUILD, BUILD[1:]):
        if y <= y1: t = max(0, (y - y0) / (y1 - y0)); return x * (k0 + (k1 - k0) * t)
    return x * BUILD[-1][1]
HEAD = dict(at=(2.5, -61.5), a=4)                      # where his neck is in this view, and how far his head bends (degrees, forwards)
SHOULDER, ARM = (20, -46), 10                                       # the arm with the scythe: it hangs stretched out from here, so many degrees away from him
_g = rig.rot(rig.sub(J["grip"], J["shoulder"]), math.radians(ARM)); GRIP = (round(SHOULDER[0] + _g[0], 1), round(SHOULDER[1] + _g[1], 1))   # where his hand holds the handle
AIM, FLAT = 70, .32                                                 # where the scythe points, and how wide it still looks: it lies on its flat side, so it is seen from its edge
def new(): return Image.new("RGBA", (W, H), (0, 0, 0, 0))
def put(o, name, x, y, a=0, m=1, kx=1.0, ky=1.0, dark=1.0):
    """a piece with its own joint at (x, y), turned by a degrees (+ = what hangs down goes to the right), m = -1: mirrored, kx, ky = so much wider and higher"""
    q, im = P[name], IMG[name]; b = rig.fine(q) / F; r = math.radians(a); c, s = math.cos(r), math.sin(r); X, Y = (AT[0] + x) * F, (AT[1] + y) * F; px, py = q["at"][0] * rig.fine(q), q["at"][1] * rig.fine(q)
    # canvas -> picture: turn back, then stretch, then mirror
    t = im.transform(o.size, Image.AFFINE, (c * b * m / kx, -s * b * m / kx, px - (c * X - s * Y) * b * m / kx, s * b / ky, c * b / ky, py - (s * X + c * Y) * b / ky), Image.NEAREST)
    if dark < 1: r_, g_, b_, a_ = t.split(); t = Image.merge("RGBA", [v.point(lambda u: int(u * dark)) for v in (r_, g_, b_)] + [a_])
    o.alpha_composite(t)
def corner(o, x, y, a1, a2, side):
    """the sharp corner of a bent elbow"""
    q, im = P["elbow"], IMG["elbow"]; z = rig.corner((x, y), math.radians(a1), math.radians(a2), side, q["edge"], q["most"])
    if not z: return
    (jx, jy), a, wide, high = z; X, Y = (AT[0] + jx) * F, (AT[1] + jy) * F; c, s = math.cos(a), math.sin(a); B = rig.BIG; kx, ky = B * q["tri"][0] / (2 * wide * F), B * q["tri"][1] / (high * F); px, py = q["at"][0] * B, q["at"][1] * B
    o.alpha_composite(im.transform(o.size, Image.AFFINE, (c * kx, -s * kx, px - c * kx * X + s * kx * Y, s * ky, c * ky, py - s * ky * X - c * ky * Y), Image.NEAREST))
def bare(im, a, b, tones):
    """a line of single pixels whose colours change along it, the way his folds are drawn (None = a gap)"""
    n = max(1, int(max(abs(b[0] - a[0]), abs(b[1] - a[1]))))
    for i in range(n + 1):
        x, y = round(AT[0] + a[0] + (b[0] - a[0]) * i / n), round(AT[1] + a[1] + (b[1] - a[1]) * i / n); t = tones[i % len(tones)]
        if t and 0 <= x < W and 0 <= y < H and im.getpixel((x, y))[3]: im.putpixel((x, y), t + (255,))
line = bare
def poly(im, pts, col): ImageDraw.Draw(im).polygon([(AT[0] + x, AT[1] + y) for x, y in pts], fill=col + (255,))
def big(o, im): o.alpha_composite(im.resize(o.size, Image.NEAREST))
def jacket():
    """the back of his jacket"""
    def line(im, a, b, tones): bare(im, (V(*a), a[1]), (V(*b), b[1]), tones)
    im = new(); R = [(6, -59), (10, -56), (15, -54), (19, -51), (21, -46), (20.5, -39), (18.6, -31), (16.6, -23), (14.6, -16), (14, -11), (14.6, -5), (16.2, 1), (15.4, 3)]
    poly(im, [(0, -59)] + [(V(x, y), y) for x, y in R] + [(1, 3), (0, -7), (-1, 3)] + [(-V(x, y), y) for x, y in R[::-1]], C)
    # the seam down his spine, the light beside it, the slit at the bottom
    line(im, (0, -53), (0, -8), [K2, K2, K1, K2, K3, K2]); line(im, (-1, -44), (-1, -22), [None, G1, G1, None, G1, None, None]); line(im, (0, -7), (0, 3), [K0]); line(im, (1, -6), (1, 3), [K1, K2]); line(im, (-1, -6), (-1, 2), [G1, None, G1])
    for s in (-1, 1):
        # the seam over the shoulder blade, the pull from the armpit, the folds over the waist, the edge of the hem
        line(im, (s * 15, -44), (s * 9, -24), [K3, K2, K3, None]); line(im, (s * 9, -24), (s * 10, 0), [K3, None, K3, K2])
        line(im, (s * 18, -36), (s * 11, -31), [K0, K1, K0]); line(im, (s * 17, -34), (s * 12, -29), [K1, K0, None, K2]); line(im, (s * 17, -38), (s * 12, -34), [G2, G1, None])
        line(im, (s * 14, -16), (s * 7, -13), [K0, K0, K1]); line(im, (s * 14, -13), (s * 8, -10), [K1, K0, None]); line(im, (s * 13, -18), (s * 7, -15), [G1, G2, G1, None]); line(im, (s * 13, -11), (s * 9, -8), [G1, None])
        line(im, (s * 15, 2), (s * 2, 2), [K1, K0, K1, K1])
    line(im, (-16, -52), (-8, -55), [G1, G2, G1, G1]); line(im, (9, -55), (17, -51), [None, G1, G1, None]); line(im, (-19, -47), (-17, -36), [G1, None, G1, G1, None]); line(im, (4, -36), (7, -26), [G1, None, None, G1]); line(im, (-6, -40), (-3, -28), [K3, None, K3])
    # the shirt's collar and the collar of the jacket over it
    poly(im, [(-7, -63), (7, -63), (9, -58), (-9, -58)], WHITE); line(im, (-8, -61), (-7, -58), [PALE]); line(im, (7, -62), (8, -58), [PALE])
    poly(im, [(-9, -60), (-4, -61), (4, -61), (9, -60), (12, -55), (6, -53), (0, -52), (-6, -53), (-12, -55)], C); line(im, (-12, -54), (-5, -52), [K1, K0]); line(im, (-5, -52), (5, -52), [K0, K1, K0]); line(im, (5, -52), (12, -54), [K0, K1]); line(im, (-8, -59), (6, -60), [G1, G1, None, G1])
    return im
def seat():
    """his trousers below the jacket"""
    def line(im, a, b, tones): bare(im, (V(*a), a[1]), (V(*b), b[1]), tones)
    im = new(); poly(im, [(V(x, y), y) for x, y in [(-15, -4), (15, -4), (17, 12), (9, 22), (2, 16), (0, 14), (-2, 16), (-9, 22), (-17, 12)]], C); line(im, (0, 2), (0, 15), [K1, K0, K1]); line(im, (3, 14), (9, 9), [K0, K1, None, K2]); line(im, (-3, 14), (-10, 8), [K1, K0, K2, None]); line(im, (5, 16), (10, 12), [G1, None, G1]); return im
def arm(o, x, y, a, m):
    """his upper arm from behind: the user's piece, but the marks on its outer side move to the edge, half as wide"""
    q, src = P["arm"], IMG["arm"].convert("RGBA"); far = IMG["arm_far"].convert("RGBA"); B = rig.BIG; w, h = src.size; im = far.copy(); s, d = src.load(), im.load()
    on = lambda c: c[3] and (c[0] > c[2] + 40 or min(c[:3]) > 150)
    for Y in range(h):
        for X in range(w):
            c = far.getpixel((X, Y)); u = src.getpixel((X, Y)); d[X, Y] = (C + (255,)) if on(u) else u                                                     # the sleeve without the marks
    xs = [X for Y in range(h) for X in range(w) if on(s[X, Y])]; x0, x1 = min(xs) // B, (max(xs) + 1) // B
    for Y in range(0, h, B):
        row = [X for X in range(0, w, B) if s[X, Y][3]]
        if not row: continue
        edge = max(row) // B                                                                                                                               # the outer edge of the sleeve in this row
        for i in range(x0, x0 + (x1 - x0) // 2 + 1):
            c = s[i * B, Y]
            if on(c):
                X = edge - (i - x0) // 1
                for v in range(B):
                    for z in range(B): d[X * B + z, Y + v] = c
    keep = IMG["arm"]; IMG["arm"] = im
    try: put(o, "arm", x, y, a, m)
    finally: IMG["arm"] = keep
def picture():
    """gives the picture (F pixels for one of his) and where his hip is in it"""
    o = Image.new("RGBA", (W * F, H * F), (0, 0, 0, 0)); LEG, FOOT, SLIM = (6.4, -8), .60, .86
    for s, a in ((-1, -9.5), (1, 9)):
        # his legs, a little apart; the shoes point outwards
        x, y = LEG[0] * s, LEG[1]; t = rig.rot((s * 2, 51), math.radians(a)); kx, ky = x + t[0], y + t[1]; t = rig.rot((s * 2, 67), math.radians(a)); ax, ay = kx + t[0], ky + t[1]; dy = 110 - ay                       # (both feet stand on the ground)
        put(o, "foot", ax, 110, 0, s, FOOT); put(o, "shin", kx, ky + dy, a, -s, (1 + SLIM) / 2); put(o, "thigh", x, y + dy, a, -s, SLIM)
    big(o, seat())
    # the arm with the hand in his pocket: the elbow points outwards, the glove is gone in the trousers
    sx, sy, a1 = -20, -46, -25; e = rig.rot((0, 27), math.radians(a1)); ex, ey = sx + e[0], sy + e[1]; a2 = 30
    big(o, jacket())
    corner(o, ex, ey, a1, a2, -1); put(o, "fore", ex, ey, a2, -1); arm(o, sx, sy, a1, -1)
    # the pocket: the trousers lie over his hand
    im = new(); u = 3.2; poly(im, [(x + u, y) for x, y in [(-20.6, 5), (-18, 8), (-8, 13), (-6, 22), (-9, 34), (-19, 30), (-21, 18)]], C)
    for a_, b_, t_ in (((-20, 8), (-8, 13), [K0, K0, K1]), ((-20, 9), (-9, 14), [G1, G1, None, G2]), ((-18, 16), (-12, 24), [G1, None, G1, None]), ((-20, 17), (-17, 29), [K2, None, K3])): line(im, (a_[0] + u, a_[1]), (b_[0] + u, b_[1]), t_)
    big(o, im)
    # the arm that holds the scythe; the golden handle is behind his glove
    (sx, sy), a1 = SHOULDER, ARM; a2 = a1; e = rig.rot(rig.sub(J["elbow"], J["shoulder"]), math.radians(a1)); ex, ey = sx + e[0], sy + e[1]; v = rig.rot(rig.sub(J["wrist"], J["elbow"]), math.radians(a2)); wx, wy = ex + v[0], ey + v[1]
    hold.lay(o, hold.LYING, (-hold.HANDLE.height * hold.SMALL, -hold.MID[0] * hold.SMALL), {"hand": ((wx, wy), math.radians(a2))}, (AT[0] * F, (AT[1] + rig.S["ground"] - J["hip"][1]) * F), F, False, AIM, hold.SMALL)
    put(o, "hand_far", wx, wy, a2); corner(o, ex, ey, a1, a2, -1); put(o, "fore", ex, ey, a2); arm(o, sx, sy, a1, 1)
    return o, AT
if __name__ == "__main__":
    import weapons
    Z = int(sys.argv[2]) if len(sys.argv) > 2 else 4; im, at = picture(); w, h = 330, 235; c = Image.new("RGBA", (w * Z, h * Z), (120, 117, 115, 255)); hx, hy = 110, 235 - 18 - 121; ImageDraw.Draw(c).rectangle((0, (hy + 121) * Z, w * Z, h * Z), fill=(46, 46, 46, 255))
    q = float(sys.argv[3]) if len(sys.argv) > 3 else FLAT
    # the scythe lies behind him; it is seen from its edge (q = how wide it still looks)
    sc, corner_, fine = weapons.finished(9); d = hold.to(AIM); e = (-d[1], d[0]); ox, oy = GRIP[0] + d[0] * hold.REACH, GRIP[1] + d[1] * hold.REACH; X, Y = (hx + ox) * Z, (hy + oy) * Z; k = 1 / Z
    c.alpha_composite(sc.transform(c.size, Image.AFFINE, tuple(fine * v for v in (d[0] * k, d[1] * k, -corner_[0] - (d[0] * X + d[1] * Y) * k, e[0] * k / q, e[1] * k / q, -corner_[1] - (e[0] * X + e[1] * Y) * k / q)), Image.NEAREST))
    b = P["head"]; hd = IMG["head"]; r = math.radians(-HEAD["a"]); co, si = math.cos(r), math.sin(r); X, Y = (hx + HEAD["at"][0]) * Z, (hy + HEAD["at"][1]) * Z; f = b["fine"] / Z; px, py = b["at"][0] * b["fine"], b["at"][1] * b["fine"]
    c.alpha_composite(hd.transform(c.size, Image.AFFINE, (co * f, -si * f, px - (co * X - si * Y) * f, si * f, co * f, py - (si * X + co * Y) * f), Image.NEAREST))
    c.alpha_composite(im.resize((im.width * Z // F, im.height * Z // F), Image.NEAREST), ((hx - at[0]) * Z, (hy - at[1]) * Z)); c.convert("RGB").save(sys.argv[1]); print(c.size)
