"""SAIKAI: the clone of Outis, made of the black liquid of his handle. Every piece of it is the user's own picture of that piece of him, cast in the liquid: black and wet, the folds of the suit only just to be seen, a cold line of
light along its edges, a few bright wet spots. So it is as big as he is, bends in the same joints, and the script can copy each piece of him one to one (src/9a_clone.lua turns it over).
It has fewer pieces than he has: one head, one trunk turned to the side (used for all three views), no corners at knees and elbows (its limbs are round there), no shoulder pads (the shoulders are part of its arms).
Usage: python clone.py <textures> [sheet.png]"""
import os, sys
import numpy as np, cv2
from PIL import Image
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import rig, views
views.add(); P, BIG = rig.P, rig.BIG
DEEP, BLACK, DARK, MID, COLD, SHINE = (3, 3, 8), (11, 12, 20), (22, 25, 39), (44, 52, 82), (98, 120, 180), (226, 236, 255); TONES = np.array([DEEP, BLACK, DARK, MID, COLD, SHINE], np.uint8)
# piece of the clone: (the user's picture it is made of, round places [x, y, radius] added to its outline, in his pixels). FAR ones are a little darker
PIECES = {
    'c_head': ('head', ()), 'c_chest': ('chest_in', ()), 'c_belly': ('belly', ()), 'c_waist': ('waist', ()), 'c_trunk': ('half', ()),
    'c_arm': ('arm', ((10, 9.5, 8.4), (10, 36, 7.2))), 'c_fore': ('fore', ((9, 9, 7.2), (10, 46, 4.6))), 'c_hand': ('hand', ()),
    'c_thigh': ('thigh', ((11, 11, 10.4), (9, 62, 8.4))), 'c_shin': ('shin', ((10, 9, 8.4),)), 'c_foot': ('foot', ()), 'c_handle': ('handle', ())}
FAR = {'c_arm_far': 'c_arm', 'c_fore_far': 'c_fore', 'c_hand_far': 'c_hand', 'c_thigh_far': 'c_thigh', 'c_shin_far': 'c_shin', 'c_foot_far': 'c_foot'}
def liquid(im, fine, rounds=(), far=False, seed=0):
    """the picture cast in black liquid"""
    a = np.array(im.convert('RGBA')).astype(np.float32); h, w = a.shape[:2]; inside = a[..., 3] > 100; lum = np.where(inside, (a[..., 0] * .30 + a[..., 1] * .59 + a[..., 2] * .11) / 255, 0)
    y, x = np.mgrid[0:h, 0:w].astype(np.float32); cell = lambda v: np.floor(v / fine) + .5
    for cx, cy, r in rounds: inside |= np.hypot(cell(x) - cx, cell(y) - cy) < r
    # everything is worked out for his own big pixels, so that it stays as chunky as his drawing
    sm = lambda m: cv2.resize(m.astype(np.float32), (w // fine, h // fine), interpolation=cv2.INTER_AREA); m = (sm(inside) >= .5); L = sm(lum); H, W = m.shape
    pad = np.pad(m, 2).astype(np.uint8); d = cv2.distanceTransform(pad, cv2.DIST_L2, 5)[2:-2, 2:-2]; R = 5.0; z = np.sqrt(np.clip(1 - (1 - np.clip(d / R, 0, 1)) ** 2, 0, 1)) * R; z = cv2.GaussianBlur(z, (0, 0), 1.0)
    gx, gy = cv2.Sobel(z, cv2.CV_32F, 1, 0, ksize=3) / 8, cv2.Sobel(z, cv2.CV_32F, 0, 1, ksize=3) / 8; n = np.dstack([-gx * 1.6, -gy * 1.6, np.ones_like(gx)]); n /= np.linalg.norm(n, axis=2, keepdims=True)
    def shine(lx, ly, lz, power): v = np.array([lx, ly, lz + 1.0]); v = v / np.linalg.norm(v); return np.clip((n * v).sum(2), 0, 1) ** power
    base = np.clip(L, 0, 1); near = cv2.GaussianBlur(base, (0, 0), 2.0); fold = np.clip(base - near, -.3, .3)                 # (his folds, strands and seams, not how light the cloth is)
    t = np.full((H, W), 1.0, np.float32) + fold * 5.0 + np.clip(base - .55, 0, .45) * 1.6                                    # white things of his (shirt, gloves, skin) are a shade lighter
    edge = lambda dx, dy: m & ~np.roll(np.pad(m, 1), (dy, dx), (0, 1))[1:-1, 1:-1]
    back, front, top = edge(1, 0), edge(-1, 0), edge(0, 1)
    # the light runs down in him like in something wet: a broken bright band inside of his back edge, a dim one near his front edge
    r = np.random.default_rng(seed); flow = cv2.GaussianBlur(r.normal(0, 1, (H + 40, W + 40)).astype(np.float32), (0, 0), sigmaX=1.5, sigmaY=5.5)[20:-20, 20:-20]; flow = flow / (flow.std() + 1e-6)
    lit, dim = shine(-.80, -.30, .35, 7), shine(.85, .05, .25, 8); lit = np.where(d > 1.3, lit, 0); dim = np.where(d > 1.3, dim, 0)
    t += np.clip(lit - .42, 0, 1) * 4.6 * np.clip(.72 + .62 * flow, 0, 1.5) + np.clip(dim - .45, 0, 1) * 2.6 * np.clip(.55 + .5 * flow, 0, 1.2)
    t = np.where(back, np.maximum(t, 3.0), t); t = np.where(top, np.maximum(t, 3.0), t); t = np.where(front & ~back, np.maximum(t, 2.0), t)
    ok = np.argwhere(m & (d > 1.4) & (d < 3.4) & (gx > .1)); 
    for k in range(max(1, int(m.sum() / 420))):                                                                             # the wet spots: short, two or three pixels high, one of them white
        if not len(ok): break
        cy, cx = ok[r.integers(len(ok))]
        for j in range(int(r.integers(2, 5))):
            if cy + j < H and m[cy + j, cx]: t[cy + j, cx] = 5.4 if j == 1 else 4.2
    if far: t -= .75
    q = np.clip(np.floor(t), 0, 5).astype(int); o = np.zeros((H, W, 4), np.uint8); o[..., :3] = TONES[q]; o[..., 3] = m * 255
    return Image.fromarray(o).resize((w, h), Image.NEAREST)
def ink(im, seed=3):
    """one of his cuts of light, cast in ink: what is white in it is black, with a thin cold line along its edge; its glow is a dark violet one"""
    a = np.array(im.convert('RGBA')).astype(np.float32); al = a[..., 3] / 255; L = (a[..., 0] * .30 + a[..., 1] * .59 + a[..., 2] * .11) / 255; hot = ((L > .72) & (al > .6)); body = hot | ((L < .30) & (al > .6))
    d = cv2.distanceTransform(hot.astype(np.uint8), cv2.DIST_L2, 5); o = np.zeros_like(a); o[..., :3] = (58, 54, 120); o[..., 3] = al * 150
    o[body] = (*BLACK, 255); o[hot & (d <= 2.2)] = (*COLD, 255); o[hot & (d <= 1.1)] = (176, 190, 240, 255); y, x = np.mgrid[0:a.shape[0], 0:a.shape[1]].astype(np.float32); n = cv2.GaussianBlur(np.random.default_rng(seed).normal(0, 1, L.shape).astype(np.float32), (0, 0), 7); n /= n.std()
    o[hot & (d > 5) & (n > 1.15)] = (*DARK, 255); return Image.fromarray(np.clip(o, 0, 255).astype(np.uint8), 'RGBA')
POOL = (124, 15)                                            # the puddle it stands in, in his pixels; its middle is the ground under it
def puddle(seed=21):
    w, h = POOL; r = np.random.default_rng(seed); y, x = np.mgrid[0:h, 0:w].astype(np.float32); x = (x + .5 - w / 2) / (w / 2); y = (y + .5 - h / 2) / (h / 2); a = np.arctan2(y, x)
    rim = .80 + .10 * np.sin(3 * a + .6) + .07 * np.sin(7 * a + 2.1) + .05 * np.sin(11 * a); m = np.hypot(x, y) < rim; m |= np.hypot((x - .86) * 8.2, (y + .1)) < .34; m |= np.hypot((x + .90) * 8.2, (y - .25)) < .28
    im = np.zeros((h, w, 4), np.uint8); im[m] = (0, 0, 0, 255); o = np.array(liquid(Image.fromarray(im, 'RGBA'), 1, (), False, seed)); ring = np.hypot(x, y) / rim
    for r0, x0, x1, c in ((.52, -.55, .10, MID), (.52, -.40, -.18, COLD), (.74, .10, .62, MID), (.74, .22, .42, COLD), (.30, .05, .30, MID)): o[m & (np.abs(ring - r0) < .075) & (y < 0) & (x > x0) & (x < x1)] = (*c, 255)
    return Image.fromarray(o).resize((w * BIG, h * BIG), Image.NEAREST)
def effects(T):
    """(name, picture): its cuts are the script's cutA and thrust, cast in ink, so they are placed with the same numbers; and its puddle"""
    return [('cutC', ink(Image.open(os.path.join(T, 'cutA.png')))), ('stabC', ink(Image.open(os.path.join(T, 'thrust.png')), 5)), ('c_pool', puddle())]
def pictures(T):
    """(name, picture, entry like the ones of shapes.json)"""
    for i, (k, (src, rounds)) in enumerate(PIECES.items()): q = P[src]; yield k, liquid(Image.open(os.path.join(T, src + '.png')), int(q.get('fine', BIG)), rounds, False, 5 + i), q
    for i, (k, own) in enumerate(FAR.items()): src, rounds = PIECES[own]; q = P[src]; yield k, liquid(Image.open(os.path.join(T, src + '.png')), int(q.get('fine', BIG)), rounds, True, 40 + i), q
def main():
    T = sys.argv[1]; L = list(pictures(T))
    for k, im, q in L: im.save(os.path.join(T if len(sys.argv) < 4 else sys.argv[3], k + '.png'))
    X = effects(T)
    for k, im in X: im.save(os.path.join(T if len(sys.argv) < 4 else sys.argv[3], k + '.png'))
    print(len(L), 'pieces', {k: im.size for k, im, q in L}, {k: im.size for k, im in X})
    if len(sys.argv) > 2:
        o = Image.new('RGBA', (1500, 620), (125, 123, 118, 255)); x, y, tall = 10, 10, 0
        for k, im, q in L:
            f = int(q.get('fine', BIG)); s = im.resize((im.width * 3 // f, im.height * 3 // f), Image.NEAREST) if f != 3 else im
            if x + s.width > 1490: x, y, tall = 10, y + tall + 10, 0
            o.alpha_composite(s, (x, y)); x += s.width + 12; tall = max(tall, s.height)
        x = 10
        for k, im in X: s = im.resize((im.width * 3 // 4, im.height * 3 // 4), Image.NEAREST) if k != 'c_pool' else im.resize((im.width * 2, im.height * 2), Image.NEAREST); o.alpha_composite(s, (x, 250)); x += s.width + 12
        o.convert('RGB').save(sys.argv[2])
if __name__ == '__main__': main()
