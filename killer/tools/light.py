"""The light of Outis' weapons and what it leaves behind: cuts, stabs, the star with its needle on the one he hit, chips of light, fire, lightning, the whirl of ink round his waist.
Everything is drawn in his own pixel size (1 picture pixel = 1 of his pixels). White shapes with hard edges, a thin blue edge, and round them a glow in a few clear steps.
A cut has three moments: full light (cutA) - only two lines of light left on black ink (cutM) - torn ink (cutK). All three lie exactly over each other."""
import math
import numpy as np, cv2
from PIL import Image
WHITE, PALE, SOFT, BLUE, VIOLET, DEEP = (255, 255, 255), (222, 238, 255), (160, 198, 255), (92, 128, 255), (150, 112, 255), (52, 44, 128)
INK, INK2, INK3 = (9, 9, 15), (22, 23, 38), (38, 36, 74)
CYAN = [(24, 84, 214), (52, 158, 255), (118, 218, 255), (214, 246, 255)]
FIRE = [(150, 34, 16), (228, 70, 18), (255, 132, 32), (255, 194, 74), (255, 236, 150), (255, 252, 226)]
K = 2                                                                               # everything is worked out twice as fine and then brought down to his pixels
def grid(w, h, cx, cy):
    yy, xx = np.mgrid[0:h * K, 0:w * K].astype(np.float32); return (xx + .5) / K - cx, (yy + .5) / K - cy
def table(seed, cell_a, cell_b, n=64):
    """smooth noise over two free coordinates, looked up with at(a, b). It repeats without a seam after n cells"""
    r = np.random.default_rng(seed); g = np.pad(r.random((n, n)), 4, mode="wrap").astype(np.float32); g = cv2.resize(g, ((n + 8) * 16,) * 2, interpolation=cv2.INTER_CUBIC); m = n * 16
    def at(a, b): a, b = np.broadcast_arrays(np.asarray(a, np.float32), np.asarray(b, np.float32)); return cv2.remap(g, (np.mod(b / cell_b * 16, m) + 64).astype(np.float32), (np.mod(a / cell_a * 16, m) + 64).astype(np.float32), cv2.INTER_LINEAR)
    return at
def spike(x, y, cx, cy, ang, long, half, p=1.0, back=0.0):
    """a pointed shape from (cx, cy) into the direction ang (degrees, y down): > 0 inside. back = it also reaches that far the other way"""
    c, s = math.cos(math.radians(ang)), math.sin(math.radians(ang)); a, b = (x - cx) * c + (y - cy) * s, -(x - cx) * s + (y - cy) * c
    q = np.where(a >= 0, a / long, -a / max(back, 1e-3)); return half * np.clip(1 - q, 0, 1) ** p * (q <= 1) - np.abs(b)
def spindle(x, y, cx, cy, ang, long, half, thick=.5, p=1.0):
    """a splinter of light round (cx, cy): both ends pointed, long = its whole length, thick = where it is thickest (0..1)"""
    c, s = math.cos(math.radians(ang)), math.sin(math.radians(ang)); a, b = ((x - cx) * c + (y - cy) * s) / long + .5, -(x - cx) * s + (y - cy) * c
    q = np.where(a < thick, a / thick, (1 - a) / (1 - thick)); return half * np.clip(q, 0, 1) ** p - np.abs(b)
def small(m, how=.5):
    """a mask in fine pixels -> his pixels"""
    h, w = m.shape; return cv2.resize(m.astype(np.float32), (w // K, h // K), interpolation=cv2.INTER_AREA) >= how
def clean(m, n):
    k, lab, st, _ = cv2.connectedComponentsWithStats(m.astype(np.uint8), connectivity=8); keep = np.zeros(k, bool); keep[1:] = st[1:, 4] >= n; return keep[lab]
class Picture:
    def __init__(s, w, h): s.w, s.h, s.c, s.a = w, h, np.zeros((h, w, 3), np.float32), np.zeros((h, w), np.float32)
    def over(s, colour, alpha):
        """lays a colour over it. colour: one, or one for every pixel; alpha 0..1"""
        al = np.asarray(alpha, np.float32) * np.ones((s.h, s.w), np.float32); col = np.asarray(colour, np.float32) * np.ones((s.h, s.w, 3), np.float32); o = al + s.a * (1 - al); k = np.where(o > 0, al / np.maximum(o, 1e-6), 0)[..., None]; s.c, s.a = col * k + s.c * (1 - k), o; return s
    def glow(s, m, reach=26, power=.62, inner=(150, 192, 255), outer=(58, 84, 246), steps=9, on_ink=.55, p=1.25):
        """light round the mask m: it falls off over `reach` pixels in a few clear steps, in blocks of two pixels"""
        f = m.astype(np.float32); d = cv2.distanceTransform((f < .5).astype(np.uint8), cv2.DIST_L2, 5); near = np.clip(1 - d / reach, 0, 1); bulk = np.clip(cv2.GaussianBlur(f, (0, 0), reach * .55) * 2.6, 0, 1); g = near ** p * (.30 + .70 * bulk)
        q = cv2.resize(cv2.resize(g, ((s.w + 1) // 2, (s.h + 1) // 2), interpolation=cv2.INTER_AREA), (s.w, s.h), interpolation=cv2.INTER_NEAREST); q = np.round(q * steps) / steps; mix = np.clip(q * 1.15, 0, 1)[..., None]
        s.over(np.array(outer) * (1 - mix) + np.array(inner) * mix, q * power * np.where(s.a > .5, on_ink, 1)); return s
    def light(s, m, edge=1.0, core=WHITE, rim=SOFT, mid=PALE):
        """a white shape with a hard edge and a thin blue rim"""
        d = cv2.distanceTransform(m.astype(np.uint8), cv2.DIST_L2, 5); s.over(rim, m); s.over(mid, m & (d > edge)); s.over(core, m & (d > edge * 2)); return s
    def image(s): return Image.fromarray(np.dstack([np.clip(np.round(s.c), 0, 255), np.clip(np.round(s.a * 255), 0, 255)]).astype(np.uint8), "RGBA")
def cut_out(p, at, save, name, mid=False, **meta):
    """only what is drawn; at = its own point, given in the new picture. mid: that point is exactly the middle of the picture"""
    a = p.a > .02; ys, xs = np.nonzero(a); x0, x1, y0, y1 = xs.min(), xs.max() + 1, ys.min(), ys.max() + 1
    if mid: w, h = math.ceil(max(at[0] - x0, x1 - at[0])), math.ceil(max(at[1] - y0, y1 - at[1])); im = p.image().crop((int(at[0] - w), int(at[1] - h), int(at[0] + w), int(at[1] + h))); return save(name, im, **meta)
    return save(name, p.image().crop((x0, y0, x1, y1)), at=(round(float(at[0] - x0), 1), round(float(at[1] - y0), 1)), **meta)
# ------------------------------------------------------------------------------------------------ the cuts
def arc_space(R, span, W, cx, cy):
    """for every fine pixel: u = 0 (where the swing began) .. 1 (its head), d = how far inside the sharp outer edge. It runs anticlockwise; the middle of the swing lies on the right"""
    x, y = grid(W, W, cx, cy); r = np.hypot(x, y); a = np.degrees(np.arctan2(-y, x)); return (a + span * .5) / span, R - r, a, r
def lerp(a, b, t): return a + (b - a) * t
def ramp(u, *pts):
    """a line through (u, value) points, without corners"""
    xs, ys = zip(*pts); f = np.interp(u, xs, ys); return f.astype(np.float32)
def cuts(save):
    R, SPAN, W = 214, 230, 600; C = (W * .5 - 60, W * .5); u, d, a, r = arc_space(R, SPAN, W, *C); on = (u >= 0) & (u <= 1)
    n1, n2, n3 = table(3, 9, .085), table(4, 5, .32), table(5, 14, .05)              # noise: (across in pixels, along)
    T = ramp(u, (0, 0), (.10, 9), (.25, 24), (.42, 36), (.58, 45), (.74, 56), (.86, 58), (1, 47)) * on
    # the head is torn: three points of different length
    lane = d / np.maximum(T, 1) * 3; i = np.clip(np.floor(lane), 0, 2).astype(int); end = np.array([1.0, .955, .985])[i]; tip = np.clip((u - .885) / (end - .885), 0, 1); torn = np.abs(lane - i - .5) * 2 < np.clip(1 - tip, 0, 1) ** .62 + (tip <= 0) * 2
    body = on & (d >= 0) & (d < T) & torn & (u < end)
    # the brush: near its beginning it is only a few hairs
    f = d / np.maximum(T, 1); gaps = n2(d, u); hair = np.zeros(u.shape, bool)
    for b0, b1, s in ((.00, .30, .0), (.42, .70, .05), (.84, 1.0, .11)): w = np.clip((u - s) / .20, 0, 1); m = (b0 + b1) / 2; hair |= (np.abs(f - m) < (b1 - b0) / 2 * (.35 + .65 * w)) & (u > s)
    ink = body & (hair | (gaps < ramp(u, (0, 0), (.16, .10), (.34, .64), (.55, .93), (1, 1))))
    # the light: a thin line on the outer edge that swells until it fills everything
    streak = (n1(d, u) - .5) * ramp(u, (0, 0), (.40, 4), (.60, 26), (.76, 20), (1, 0)); w = ramp(u, (0, 0), (.10, 0), (.16, 1.4), (.42, 3.0), (.50, 6), (.60, 20), (.70, 41), (.78, 62), (1, 80)); lit = body & (d < w + streak)
    line = body & (np.abs(d - w * 1.0 - 7 - 9 * n3(d * 0, u)) < 1.1) & (u > .47) & (u < .72)                                                                        # a loose hair of light beside it
    beside = np.zeros(u.shape, bool)
    for off, b, e, g in ((-6, .58, .90, 1.2), (-12, .70, .96, .9), (-19, .80, .93, .7)): beside |= (np.abs(d - off - 2.5 * np.sin(u * 9)) < g * np.clip((u - b) / .06, 0, 1) * np.clip((e - u) / .10, 0, 1)) & (u > b) & (u < e)
    I, L, S = small(ink), clean(small(lit), 6), small(line | beside, .4); p = Picture(W, W); dark = small(ink & (n2(d + 40, u) > .60)); p.over(INK, I * .96); p.over(INK2, (I & dark) * .96)
    wisp = small(body & ~lit & (np.abs(d - w * .9 - 16 - 14 * (n3(d * 0 + 20, u) - .5)) < .8) & (u > .50) & (u < .82), .3); p.over(VIOLET, wisp * .9)
    p.glow(L, 40, .60).light(L).over(SOFT, S & ~L); cut_out(p, C, save, "cutA", r=R, head=SPAN / 2)
    # the second moment: the light has gone out except for two lines, its body is black with violet sparks in it
    w2 = ramp(u, (0, 0), (.24, 0), (.30, 1.0), (.60, 2.4), (.90, 3.4), (1, 1)); l1 = body & (d < w2); mid = T * .64 + 5 * (n3(d * 0 + 7, u) - .5) * 2; l2 = body & (np.abs(d - mid) < ramp(u, (0, 0), (.46, 0), (.56, .9), (.80, 1.5), (.96, .8), (1, .3)))
    e = table(8, 7, .045)(d, u); bolt = body & (np.abs(e - .5) < .035) & (u > .50) & (u < .95) & (d > 6) & (d < T - 4); keep = body & (hair & (u > .10) | (gaps < ramp(u, (0, 0), (.24, .30), (.42, .62), (.60, .90), (1, 1))))
    I, L, B = small(keep), clean(small(l1 | l2, .45), 5), small(bolt, .4); near = cv2.GaussianBlur(L.astype(np.float32), (0, 0), 7); p = Picture(W, W); p.over(INK, I * .95); p.over(INK3, (I & (near > .10)) * .95); p.over(INK2, (I & small(keep & (n2(d + 40, u) > .66))) * .95)
    p.over(DEEP, (small(keep & (u > .45)) & ~cv2.erode(I.astype(np.uint8), np.ones((3, 3), np.uint8)).astype(bool)) * .95); p.over((116, 84, 236), B * 1.0); p.glow(L, 20, .46, (150, 150, 255), (72, 58, 226), on_ink=.7).light(L, .8, PALE, (128, 116, 255), SOFT); cut_out(p, C, save, "cutM", r=R, head=SPAN / 2)
    # the third moment: torn ink
    hole = table(12, 11, .040)(d, u) * .62 + table(13, 30, .11)(d, u) * .38; drift = d + 10 * (table(15, 40, .12)(d * 0, u) - .5); left = on & (drift > -5) & (drift < T + 5) & (hole > ramp(u, (0, 1), (.20, .74), (.36, .56), (.60, .47), (.90, .50), (1, .64))); I = clean(small(left), 14); p = Picture(W, W); p.over(INK, I * .94)
    edge = I & ~cv2.erode(I.astype(np.uint8), np.ones((3, 3), np.uint8)).astype(bool); n = table(16, 26, .10)(d, u)[K // 2::K, K // 2::K]; p.over(DEEP, (edge & (n > .56)) * .94); p.over((104, 82, 214), (edge & (n > .70)) * .9); rng = np.random.default_rng(6)
    for _ in range(34):
        q, z, s = math.radians(rng.uniform(-70, 112)), R - 24 + rng.uniform(-52, 44), rng.uniform(1.6, 5.2); P = [(C[0] + z * math.cos(q) + s * rng.uniform(.5, 1.5) * math.cos(t), C[1] - z * math.sin(q) + s * rng.uniform(.4, 1.1) * math.sin(t)) for t in np.sort(rng.uniform(0, 6.28, 5))]; m = np.zeros((W, W), np.uint8); cv2.fillPoly(m, [np.round(np.array(P)).astype(np.int32)], 1); p.over(INK, (m > 0) * .94)
    cut_out(p, C, save, "cutK", r=R, head=SPAN / 2)
    # the quick cut: a long thin line that swells only near its head
    R, SPAN = 226, 210; u, d, a, r = arc_space(R, SPAN, W, *C); on = (u >= 0) & (u <= 1); T = ramp(u, (0, 0), (.06, 1.0), (.40, 2.6), (.60, 6), (.76, 18), (.88, 29), (.95, 25), (1, 0)) * on; f = d / np.maximum(T, 1); lane = f * 2; i = np.clip(np.floor(lane), 0, 1).astype(int); end = np.array([1.0, .955])[i]; tip = np.clip((u - .88) / (end - .88), 0, 1)
    body = on & (d >= 0) & (d < T + (table(23, 6, .06)(d, u) - .5) * ramp(u, (0, 0), (.5, 1), (.75, 9), (1, 0))) & (u < end) & ((np.abs(lane - i - .5) * 2 < (1 - tip) ** .6) | (tip <= 0)); hairs = np.zeros(u.shape, bool)
    for off, b, e, g in ((9, .30, .78, 1.0), (16, .46, .80, .8), (-7, .55, .88, 1.0), (-13, .70, .95, .8)): hairs |= (np.abs(d - off - 3 * np.sin(u * 7 + off)) < g * np.clip((u - b) / .08, 0, 1) * np.clip((e - u) / .10, 0, 1)) & (u > b) & (u < e)
    under = on & (np.abs(d - 13 - 26 * u * n1(d * 0, u)) < ramp(u, (0, 0), (.30, 0), (.50, 5), (.78, 10), (.92, 2), (1, 0))) & (n2(d, u) < .62); p = Picture(W, W); p.over(INK, small(under) * .92); L = clean(small(body), 5); p.glow(L, 32, .58).light(L).over(SOFT, small(hairs, .4) & ~L); cut_out(p, C, save, "cutB", r=R, head=SPAN / 2)
def rings(save):
    """the scythe's cut all the way round him, seen flat from the side: the half in front of him and the half behind him. Its fat bright head lies on the right"""
    W, H, F, R = 512, 210, .34, 222; x, y = grid(W, H, W / 2, H / 2); r = np.hypot(x, y / F); q = np.degrees(np.arctan2(y / F, x)); n1, n2 = table(31, 7, 14), table(32, 5, 40)
    for name, front in (("ringF", True), ("ringB", False)):
        # u: it begins on the left behind him, comes forward round him and ends on the right, a little way round to the back
        w = np.where(q >= -40, q, q + 360); u = np.where(front, (180 - q) / 180, 0); d = R - r; p = Picture(W, H)
        if front: on = y >= 0; T = ramp((180 - q) / 180, (0, 5), (.12, 3.4), (.40, 6), (.62, 13), (.82, 27), (1, 38)); T2 = T + (n1(d, q) - .5) * ramp(u, (0, 1), (.5, 5), (.8, 8), (1, 2)); lit = on & (d >= 0) & (d < T2); under = on & (d > T - 2) & (d < ramp(u, (0, 22), (.3, 30), (.6, 34), (.8, 30), (1, 38))) & (n2(d, q) < .52)
        else:
            on = y < 0; v = -q / 180                                               # 0 = right end, 1 = left end
            T = ramp(v, (0, 38), (.06, 30), (.14, 15), (.24, 3), (.30, 0), (.72, 0), (.80, 1.6), (1, 5)); lit = on & (d >= 0) & (d < T + (n1(d, q) - .5) * ramp(v, (0, 2), (.10, 7), (.22, 2), (1, 0)))
            under = on & (d > -3) & (d < ramp(v, (0, 40), (.2, 24), (.5, 18), (.8, 26), (1, 22))) & (n2(d, q) < ramp(v, (0, .3), (.2, .50), (.8, .56), (1, .5)))
        L = clean(small(lit), 6); p.over(INK, clean(small(under), 12) * .92); hair = np.zeros(lit.shape, bool)
        for off, b, e, g in ((9, 150, 60, 1.1), (15, 128, 40, .9), (-7, 110, 24, 1.0)) if front else ((9, -28, -70, 1.0), (4, -110, -150, 1.0)): hair |= on & (np.abs(d - off - 3 * np.sin(q / 20)) < g * np.clip((b - q) / 12, 0, 1) * np.clip((q - e) / 12, 0, 1))
        p.glow(L, 30, .58).light(L).over(SOFT, small(hair, .4) & ~L); cut_out(p, (W / 2, H / 2), save, name, r=R)
# ------------------------------------------------------------------------------------------------ the stabs
def thrust(save):
    """a stab: a spear of light that is thickest shortly before its point (right), two thinner ones that open backwards, and feathers of light beside it"""
    W, H = 512, 200; x, y = grid(W, H, 0, H / 2); rng = np.random.default_rng(8); q = x / 500; n = table(41, 9, 90)(y, x)
    T = 17 * np.where(q < .74, np.clip(q / .74, 0, 1) ** 1.25, np.clip((1 - q) / .26, 0, 1) ** .60); m = (np.abs(y + (n - .5) * 3.0 * np.clip(q * 2, 0, 1)) < T) & (q > .01) & (q < 1)
    for ang, l, h in ((8.5, 390, 5.4), (-9.0, 350, 4.6), (4.2, 440, 3.4)): m |= spindle(x, y, 436 - math.cos(math.radians(ang)) * l / 2, -math.sin(math.radians(ang)) * l / 2, ang, l, h, .78, .9) > 0
    for i in range(12): s = 1 if i % 2 else -1; l = rng.uniform(46, 128); o = rng.uniform(17, 46); X = rng.uniform(150, 420); m |= spindle(x, y, X, s * o * (1.25 - X / 640), s * rng.uniform(1.5, 7), l, rng.uniform(1.6, 3.6), .70, .8) > 0
    L = clean(small(m, .45), 6); p = Picture(W, H).glow(L, 30, .60).light(L); cut_out(p, (0, H / 2), save, "thrust", long=500)
    # what is left of it a moment later: it has fallen apart into splinters
    m, v = np.zeros(x.shape, bool), np.zeros(x.shape, bool); rng = np.random.default_rng(18)
    for i in range(34):
        X = 500 * rng.beta(2.2, 1.7); wide = 4 + 40 * (1 - X / 500) ** .8; o = rng.normal(0, .55) * wide; l = rng.uniform(24, 118) * (.6 + .8 * X / 500); g = spindle(x, y, X, o, math.degrees(math.atan2(-o, 560 - X)) * .8, l, rng.uniform(1.1, 3.3), rng.uniform(.5, .8), .8) > 0
        if i % 4 == 3: v |= g
        else: m |= g
    m |= spindle(x, y, 300, 0, 0, 400, 3.0, .74, .9) > 0; L, V = clean(small(m, .42), 4), clean(small(v, .42), 4); p = Picture(W, H).glow(L | V, 15, .44, (150, 170, 255), (80, 70, 240)); p.light(V, .8, (190, 176, 255), (96, 74, 224), VIOLET).light(L, .8); cut_out(p, (0, H / 2), save, "split", long=500)
def needle(save):
    """the long needle of light through the one he hit: like a blade with a point at both ends, its edges made of many splinters"""
    W, H = 512, 110; x, y = grid(W, H, W / 2, H / 2); rng = np.random.default_rng(10); m = spindle(x, y, 0, 0, 0, 502, 12.5, .5, 1.15) > 0; c = np.zeros(x.shape, bool)
    for i in range(34):
        s = 1 if i % 2 else -1; X = rng.uniform(-170, 170); l = rng.uniform(60, 150); edge = 12.5 * max(0, 1 - abs(X) / 251) ** 1.15; o = edge * rng.uniform(.75, 1.12) + rng.uniform(.5, 3.5); g = spindle(x, y, X, s * o, s * np.sign(X or 1) * rng.uniform(1.5, 4.5), l, rng.uniform(1.4, 3.2), .5 + .24 * np.sign(X), .85) > 0
        if i % 4 == 3: c |= g
        else: m |= g
    L, C = clean(cv2.morphologyEx(small(m, .42).astype(np.uint8), cv2.MORPH_CLOSE, np.ones((2, 5), np.uint8)).astype(bool), 4), clean(small(c, .42), 4); p = Picture(W, H).glow(L | C, 26, .68, (130, 196, 255), (48, 92, 250), 9); p.light(C & ~L, 1, CYAN[2], CYAN[0], CYAN[1]).light(L, 1.0, WHITE, (108, 184, 255), PALE); cut_out(p, (W / 2, H / 2), save, "needle", mid=True, long=502)
def star(save):
    """the flash where it hits: a jagged star, few thick points and no two alike, with rays of blue light behind it"""
    W = 440; x, y = grid(W, W, W / 2, W / 2); r = np.hypot(x, y); m = r < 34; rays = np.zeros(x.shape, np.float32); c = np.zeros(x.shape, bool)
    points = [(-96, 132, 21), (-58, 72, 15), (-22, 116, 22), (14, 84, 17), (47, 138, 23), (83, 70, 16), (112, 104, 20), (143, 146, 22), (178, 78, 17), (207, 112, 20), (236, 66, 13)]
    for a, l, h in points: m |= spike(x, y, 0, 0, a, l, h, .92, 14) > 0
    for a, l, h, o in ((-76, 40, 5, 66), (-3, 46, 5, 66), (30, 40, 4.4, 72), (66, 38, 4.4, 60), (128, 46, 5, 66), (160, 38, 4, 74), (193, 44, 5, 62), (222, 40, 4.4, 60)): c |= spindle(x, y, o * math.cos(math.radians(a)), o * math.sin(math.radians(a)), a, l, h, .4, .8) > 0
    for a, l, h in ((-108, 214, 24), (-40, 200, 20), (32, 212, 22), (62, 196, 18), (126, 206, 20), (160, 214, 22), (216, 206, 20)): rays = np.maximum(rays, np.clip(spike(x, y, 0, 0, a, l, h, .55) / 9, 0, 1) * np.clip(1 - r / l, 0, 1) ** .8)
    p = Picture(W, W); q = cv2.resize(rays, (W // 2, W // 2), interpolation=cv2.INTER_AREA); q = np.round(cv2.resize(q, (W, W), interpolation=cv2.INTER_NEAREST) * 7) / 7; p.over((96, 132, 255), q * .46); L, C = clean(small(m), 6), clean(small(c, .42), 4); p.glow(L, 62, .68, (168, 206, 255), (62, 92, 250), 10, p=1.4).light(C & ~L, 1, CYAN[3], CYAN[1], CYAN[2]).light(L)
    cut_out(p, (W / 2, W / 2), save, "star", mid=True, long=236)
def shock(save):
    """a ring of pressed air round a stab, seen nearly from the side: torn like a flame, its tongues are pulled backwards (to the left)"""
    W, H = 220, 390; cx = 142; x, y = grid(W, H, cx, H / 2); f, R = .24, 156; m = np.zeros(x.shape, bool); rng = np.random.default_rng(12); a = np.arctan2(y, x / f); r = np.hypot(x / f, y); n = table(19, 1 / 12, 60, 12); w = np.mod(a / (2 * math.pi), 1); wob = (n(w, r * 0) - .5) * 20
    near = .5 + .5 * np.cos(a); gap = n(w, r * 0 + 33); T = np.maximum((3.5 + 13 * near + 9 * np.abs(np.sin(a))) * np.clip((gap - .22) / .2, 0, 1), 1.4 * (gap > .30)); m = (np.abs(r - R - wob) < T * (.6 + .5 * np.abs(np.cos(a)) * 2))
    for i in range(26):                                                             # tongues: they begin on the ring and lick backwards
        q = rng.uniform(0, 6.283); wo = float((n(np.float32([[q / 6.2832]]), np.float32([[0.]]))[0, 0] - .5) * 20); X, Y = math.cos(q) * (R + wo) * f, math.sin(q) * (R + wo); l = rng.uniform(26, 74) * (.55 + .6 * abs(math.sin(q))); h = rng.uniform(3.2, 7.4); up = -math.copysign(rng.uniform(4, 26), math.sin(q)); m |= spike(x, y, X + 3, Y, 180 + up, l, h, .8, 7) > 0
    L = clean(cv2.morphologyEx(small(m).astype(np.uint8), cv2.MORPH_CLOSE, np.ones((3, 3), np.uint8)).astype(bool), 14); p = Picture(W, H).glow(L, 26, .56).light(L, 1.2); cut_out(p, (cx, H / 2), save, "shock", long=2 * R)
# ------------------------------------------------------------------------------------------------ lightning, chips, fire
def plasma(save):
    """lightning like water: flat ragged pools of violet and pale blue light one above the other, bent into each other, with long tails that the speed pulls backwards (to the left)"""
    W, H = 380, 210; X0 = 250; x, y = grid(W, H, X0, H / 2); rng = np.random.default_rng(37); I = np.zeros(x.shape, np.float32); n = table(38, 7, 44)
    pools = [(-78, 6, 34, 120, 3.6), (-56, -34, 66, 150, 7.2), (-37, -4, 52, 86, 5.0), (-14, -58, 60, 176, 9.0), (8, -10, 38, 96, 4.6), (27, -40, 74, 190, 8.4), (48, 2, 46, 104, 5.4), (66, -22, 50, 140, 6.6), (84, 4, 30, 70, 3.2)]
    for i, (cy, a, b, tail, h) in enumerate(pools):
        bend = cy + 3.6 * np.sin((x - a) / 26 + i * 1.7); body = np.clip((x - a) / 16 + 1, 0, 1) * np.clip((b - x) / 12 + 1, 0, 1); long = np.clip(1 - (a - x) / tail, 0, 1) * (x < a + 10); wide = h * np.maximum(body * (.72 + .42 * np.sin((x - a) / 15 + i)), .62 * long ** 1.3); I += 1.5 * np.maximum(body, long ** .8) * np.exp(-((y - bend) / np.maximum(wide, .6)) ** 2)
        if i:                                                                       # where one pool runs over into the next, now on the right, now on the left
            py, pa, pb = pools[i - 1][:3]; k = min(b, pb) - 6 if i % 2 else max(a, pa) + 6; t = np.clip((y - py) / (cy - py), 0, 1); I += 1.15 * np.exp(-(((x - k - 15 * np.sin(t * math.pi) * (1 if i % 2 else -1)) / (5.5 + 2.5 * math.cos(i))) ** 2)) * ((y > py) & (y < cy))
    I = I * (.70 + .60 * n(y, x)); t = I[K // 2::K, K // 2::K]; L = clean(t > .56, 8); p = Picture(W, H).glow(L, 20, .54, (150, 140, 255), (88, 56, 236))
    for q, c in ((.56, (104, 70, 232)), (.72, (150, 124, 255)), (.88, (120, 196, 255)), (1.04, (190, 236, 255)), (1.22, WHITE)): p.over(c, L & (t > q))
    cut_out(p, (X0, H / 2), save, "bolt")
def leaf(p, cx, cy, ang, long, half, tones, glow=9):
    """one chip of light: a leaf with a sharp and a round end"""
    g = int(long + glow * 2 + 6); x0, y0 = int(cx) - g, int(cy) - g; x, y = grid(2 * g, 2 * g, cx - x0, cy - y0); m = spindle(x, y, 0, 0, ang, long, half, .36, .62) > 0; in_ = spindle(x, y, 0, 0, ang, long * .66, half * .56, .36, .62) > 0; M = np.zeros((p.h, p.w), bool); N = M.copy(); a, b = small(m, .45), small(in_, .45)
    ys, xs = np.nonzero(a); ok = (ys + y0 >= 0) & (ys + y0 < p.h) & (xs + x0 >= 0) & (xs + x0 < p.w); M[ys[ok] + y0, xs[ok] + x0] = True; ys, xs = np.nonzero(b); ok = (ys + y0 >= 0) & (ys + y0 < p.h) & (xs + x0 >= 0) & (xs + x0 < p.w); N[ys[ok] + y0, xs[ok] + x0] = True
    return M, N, tones
def chips(save):
    """chips of light that hang in the air after a hit: cyan, white and a few violet ones"""
    W = 340; rng = np.random.default_rng(33); p = Picture(W, W); all_ = np.zeros((W, W), bool); L = []; KIND = [(CYAN[1], CYAN[2]), (CYAN[1], CYAN[3]), (SOFT, WHITE), (CYAN[0], CYAN[2]), (SOFT, WHITE), (VIOLET, PALE)]; spots = []
    for i in range(17):
        for _ in range(60):
            a, r = rng.uniform(0, 6.283), 150 * math.sqrt(rng.uniform(.06, 1)); X, Y = W / 2 + r * math.cos(a), W / 2 + r * math.sin(a) * .86
            if all(math.hypot(X - q[0], Y - q[1]) > 46 for q in spots): break
        spots.append((X, Y)); big = (i % 3 == 0); l = rng.uniform(15, 22) if big else rng.uniform(7, 13); L.append(leaf(p, X, Y, rng.uniform(0, 360), l, l * rng.uniform(.26, .40), KIND[i % len(KIND)])); all_ |= L[-1][0]
    p.glow(all_, 11, .62, (110, 190, 255), (44, 84, 246), 5)
    for M, N, (c, core) in L: p.over(c, M); p.over(core, N)
    cut_out(p, (W / 2, W / 2), save, "glow", mid=True)
def blast(save):
    """a ball of fire that is there for a blink of an eye"""
    W = 260; x, y = grid(W, W, W / 2, W / 2); r = np.hypot(x, y); rng = np.random.default_rng(57); I = np.clip(1.5 - r / 46, 0, 1.5).astype(np.float32); n = table(58, 12, 12)
    for i in range(15): a = i / 15 * 360 + rng.uniform(-9, 9); l = rng.uniform(56, 104); h = rng.uniform(11, 19); I = np.maximum(I, 1.32 * np.clip(spike(x, y, 0, 0, a, l, h, .72, 10) / h, 0, 1) ** .55 * np.clip(1.25 - r / l, 0, 1))
    I = I * (.80 + .42 * n(y, x)); t = I[K // 2::K, K // 2::K]; L = clean(t > .20, 10); p = Picture(W, W).glow(L, 20, .50, (255, 150, 50), (226, 52, 20), 5)
    for q, c in zip((.20, .30, .44, .62, .84, 1.10), FIRE): p.over(c, L & (t > q))
    cut_out(p, (W / 2, W / 2), save, "blast", mid=True)
def embers(save):
    """burning splinters that fly on: short thick dashes in front of the blow (it goes to the right)"""
    W, H = 360, 210; x, y = grid(W, H, 30, H / 2); rng = np.random.default_rng(66); p = Picture(W, H); E, all_ = [], np.zeros((H, W), bool)
    for i in range(12):
        X = rng.uniform(26, 300); a = rng.uniform(-24, 24); Y = math.tan(math.radians(a)) * X * .8; l, h = rng.uniform(15, 38), rng.uniform(2.0, 3.5); m = small(spindle(x, y, X, Y, a * .8, l, h, .6, .45) > 0, .42); c = small(spindle(x, y, X + 2, Y, a * .8, l * .72, h * .58, .6, .5) > 0, .42); E.append((m, c, i % 3)); all_ |= m
    p.glow(all_, 9, .56, (255, 120, 40), (214, 40, 18), 4)
    for m, c, k in E: p.over(FIRE[1] if k else FIRE[2], m); p.over(FIRE[3] if k else FIRE[4], c)
    cut_out(p, (30, H / 2), save, "sparks")
# ------------------------------------------------------------------------------------------------ ink
def whirl(save):
    """the whirl of ink round his waist while a weapon takes its shape: torn strokes that go round him like a net, the half in front of him and the half behind him"""
    W, H = 330, 170
    for name, front, seed in (("whirlF", 1, 71), ("whirlB", -1, 79)):
        x, y = grid(W, H, W / 2, H / 2); rng = np.random.default_rng(seed); m, veil = np.zeros(x.shape, bool), np.zeros(x.shape, bool)
        for i in range(11):
            A = rng.uniform(78, 146); B = A * rng.uniform(.20, .30); lift = rng.uniform(-24, 24); s, e = sorted(rng.uniform(4, 176, 2)); e = max(e, s + 52); w0 = rng.uniform(2.4, 7.5); n = rng.uniform(0, 6)
            ts = np.radians(np.linspace(s, min(e, 178), 90)); q = np.linspace(0, 1, 90); X, Y = A * np.cos(ts) + 5 * np.sin(q * 9 + n), front * B * np.sin(ts) + lift + 4 * np.sin(q * 13 + n * 2); w = w0 * np.sin(np.pi * np.clip(q, 0, 1)) ** .6 * (.55 + .6 * np.abs(np.sin(q * 7 + n))) + .5
            for a, b, c in zip(X, Y, w): m |= (np.abs(x - a) < c) & (np.abs(y - b) < c * .8) if c < 1.2 else np.hypot(x - a, (y - b) * 1.15) < c
            for _ in range(3):                                                      # barbs that fly off it
                j = int(rng.integers(12, 80)); a = math.degrees(math.atan2(front * B * math.cos(ts[j]), -A * math.sin(ts[j]))) + rng.choice((-1, 1)) * rng.uniform(16, 52); m |= spike(x, y, X[j], Y[j], a, rng.uniform(12, 32), rng.uniform(1.6, 3.4), .8, 3) > 0
            if i % 3 == 0: veil |= (np.abs(np.hypot(x / A, (y - lift) / B) - .88) < .13) & (y * front > lift * front) & (np.degrees(np.arctan2((y - lift) * front, x)) > s) & (np.degrees(np.arctan2((y - lift) * front, x)) < e)
        M, V = clean(small(m), 6), small(veil & (table(seed + 1, 9, 26)(y, x) > .42)); p = Picture(W, H); p.over((26, 26, 34), V * .42); p.over(INK, M * .97); hi = M & ~np.roll(M, 1, 0); p.over((58, 58, 78), (hi & (table(seed + 2, 12, 30)(y, x)[K // 2::K, K // 2::K] > .62)) * .97); cut_out(p, (W / 2, H / 2), save, name, r=146)
def base(save):
    """the pale blue fire round his feet in the golden phase: a low crown of small flames, white where it touches the ground"""
    W, H = 220, 90; y0 = 66; x, y = grid(W, H, W / 2, y0); R = 78; q = np.clip(1 - (x / R) ** 2, 0, 1); n, n2 = table(95, 15, 13), table(96, 9, 7); low = 9 * np.sqrt(q); tall = 40 * q ** .42 * (.32 + 1.25 * np.clip(n(y * 0 + 5, x + y * .10) - .18, 0, 1)) + 7 * (n2(y * .5, x) - .5); v = (low - y) / np.maximum(low + tall, 1); on = (q > 0) & (v > 0) & (v < 1); hole = np.clip(1 - ((y - 1) / 6.5) ** 2 - (x / 52) ** 2, 0, 1) > .25
    M = clean(small(on), 10); V = v[K // 2::K, K // 2::K]; Hm = small(on & hole); p = Picture(W, H).glow(M, 16, .46, (150, 156, 255), (84, 70, 240), 6); p.over((122, 104, 246), M * .62)
    for lim, c, a in ((.80, (150, 158, 255), .66), (.60, (186, 206, 255), .74), (.40, (226, 238, 255), .84), (.24, WHITE, .92)): p.over(c, (M & (V < lim)) * a)
    p.over((170, 186, 255), Hm * .55); cut_out(p, (W / 2, y0), save, "base", r=R)
def giant(save):
    """the last cut: a beam from edge to edge, white in the middle and pale blue outside, with splinters along its edges"""
    W, H = 512, 170; x, y = grid(W, H, W / 2, H / 2); rng = np.random.default_rng(9); q = np.abs(x) / 254; env = np.clip(1 - q, 0, 1); n = table(61, 12, 70); wide = (np.abs(y + (n(y * 0, x) - .5) * 4) < 7 + 13 * env ** .8) & (q < 1); core = (np.abs(y + (n(y * 0 + 30, x) - .5) * 3) < 3 + 9.5 * env ** .9) & (q < 1)
    for i in range(34): s = 1 if i % 2 else -1; X = rng.normal(0, 92); l = rng.uniform(60, 170); o = 6 + 20 * math.exp(-(X / 100) ** 2) * rng.uniform(.4, 1.1); g = spindle(x, y, X, s * o, s * rng.uniform(-5, 5) * np.sign(X or 1), l, rng.uniform(2, 5.5), .5 + .2 * np.sign(X), .8) > 0; wide |= g; core |= g & (i % 3 == 0)
    B, L = small(wide), small(core); p = Picture(W, H).glow(B, 40, .60, (120, 196, 255), (44, 84, 250)); p.light(B, 1.2, CYAN[2], CYAN[0], CYAN[1]).light(L, 1.2, WHITE, CYAN[3], PALE); cut_out(p, (W / 2, H / 2), save, "giant", mid=True, long=508)
ALL = dict(cuts=cuts, rings=rings, thrust=thrust, needle=needle, star=star, shock=shock, plasma=plasma, chips=chips, blast=blast, embers=embers, whirl=whirl, base=base, giant=giant)
