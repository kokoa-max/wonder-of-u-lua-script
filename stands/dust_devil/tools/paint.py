"""A small painter for body parts in the user's pixel style: few, big pixels; painted folds; bright highlights over dark, muddy
shadows; hard edges. Every plate is a shape with a rounded surface that is lit from the upper left."""
import numpy as np
from PIL import Image
S = 6                                                            # sub-pixels a pixel (only for clean shapes)
RAMP = {
    'teal':   [(6, 22, 32), (12, 48, 60), (18, 84, 94), (34, 130, 134), (84, 182, 174), (172, 230, 214), (240, 255, 248)],
    'copper': [(30, 10, 12), (74, 28, 20), (128, 54, 28), (182, 92, 42), (226, 144, 72), (255, 206, 140), (255, 246, 214)],
    'steel':  [(10, 12, 20), (30, 38, 50), (62, 76, 90), (106, 124, 136), (160, 178, 184), (214, 228, 228), (255, 255, 255)],
    'bone':   [(40, 28, 32), (92, 72, 66), (150, 128, 106), (204, 186, 154), (238, 228, 202), (255, 252, 240)],
    'indigo': [(6, 6, 16), (16, 15, 36), (32, 31, 64), (54, 55, 100), (92, 98, 150), (156, 166, 208)],
    'wine':   [(24, 5, 14), (66, 13, 30), (116, 28, 44), (170, 54, 60), (218, 112, 96), (252, 196, 164)],
    'cloth':  [(58, 38, 36), (112, 84, 70), (170, 142, 112), (214, 194, 158), (242, 230, 204), (255, 252, 240)],
    'glow':   [(120, 10, 70), (214, 30, 120), (255, 84, 168), (255, 170, 214), (255, 240, 250)],
}
def ramp(name, v):
    p = np.array(RAMP[name], float); v = np.clip(v, 0, 1) * (len(p) - 1); i = np.minimum(v.astype(int), len(p) - 2); f = (v - i)[..., None]
    return p[i] * (1 - f) + p[i + 1] * f
def noise(p, q, seed):                                           # smooth random hills over (p, q)
    r = np.random.default_rng(seed); T = r.uniform(-1, 1, (64, 64)); i, j = np.floor(p).astype(int), np.floor(q).astype(int); u, v = p - i, q - j; u, v = u * u * (3 - 2 * u), v * v * (3 - 2 * v)
    a, b, c, d = T[i % 64, j % 64], T[(i + 1) % 64, j % 64], T[i % 64, (j + 1) % 64], T[(i + 1) % 64, (j + 1) % 64]
    return (a * (1 - u) + b * u) * (1 - v) + (c * (1 - u) + d * u) * v
class Part:
    def __init__(s, w, h):
        s.w, s.h = w, h; y, x = np.mgrid[0:h * S, 0:w * S]; s.X, s.Y = (x + .5) / S, (y + .5) / S; y, x = np.mgrid[0:h, 0:w]; s.x, s.y = x + .5, y + .5
        s.rgb = np.zeros((h, w, 3)); s.on = np.zeros((h, w), bool)
    # shapes: how far each point is from the edge (less than 0 = inside)
    def ell(s, cx, cy, rx, ry, rot=0):
        c, n = np.cos(np.radians(rot)), np.sin(np.radians(rot)); u, v = (s.X - cx) * c + (s.Y - cy) * n, -(s.X - cx) * n + (s.Y - cy) * c
        k = np.sqrt((u / rx) ** 2 + (v / ry) ** 2); return (k - 1) * min(rx, ry)
    def cap(s, x0, y0, r0, x1, y1, r1):
        dx, dy = x1 - x0, y1 - y0; t = np.clip(((s.X - x0) * dx + (s.Y - y0) * dy) / max(1e-6, dx * dx + dy * dy), 0, 1); return np.hypot(s.X - x0 - t * dx, s.Y - y0 - t * dy) - (r0 + (r1 - r0) * t)
    def poly(s, pts, rnd=0.0):
        P = np.array(pts, float); d = np.full(s.X.shape, 1e9); ins = np.zeros(s.X.shape, bool)
        for (x0, y0), (x1, y1) in zip(P, np.roll(P, -1, 0)):
            dx, dy = x1 - x0, y1 - y0; t = np.clip(((s.X - x0) * dx + (s.Y - y0) * dy) / max(1e-9, dx * dx + dy * dy), 0, 1); d = np.minimum(d, np.hypot(s.X - x0 - t * dx, s.Y - y0 - t * dy))
            ins ^= ((y0 > s.Y) != (y1 > s.Y)) & (s.X < (x1 - x0) * (s.Y - y0) / (y1 - y0 + 1e-12) + x0)
        return np.where(ins, -d, d) - rnd
    def curve(s, pts, width):                                    # a line of some width through points
        d = np.full(s.X.shape, 1e9)
        for (x0, y0), (x1, y1) in zip(pts[:-1], pts[1:]):
            dx, dy = x1 - x0, y1 - y0; t = np.clip(((s.X - x0) * dx + (s.Y - y0) * dy) / max(1e-9, dx * dx + dy * dy), 0, 1); d = np.minimum(d, np.hypot(s.X - x0 - t * dx, s.Y - y0 - t * dy))
        return d - width / 2
    def fold(s, ang, width, length, amp, seed):                  # painted strokes along a direction
        c, n = np.cos(np.radians(ang)), np.sin(np.radians(ang)); p, q = s.x * c + s.y * n, -s.x * n + s.y * c
        return amp * np.tanh(1.7 * (noise(p / length + 9, q / width + 5, seed) + 0.55 * noise(p / length * 2.1 + 31, q / width * 1.9 + 17, seed + 1)))
    def crease(s, ang, width, length, amp, seed, warp=1.6, sharp=5.0, x=None, y=None):
        x, y = (s.x, s.y) if x is None else (x, y); c, n = np.cos(np.radians(ang)), np.sin(np.radians(ang))
        wx, wy = noise(x / 9 + 3, y / 9 + 8, seed + 7) * warp, noise(x / 9 + 21, y / 9 + 2, seed + 9) * warp
        def ridge(dx, dy):
            X, Y = x + wx * 3 + dx, y + wy * 3 + dy; p, q = X * c + Y * n, -X * n + Y * c
            return np.exp(-(noise(p / length + 9, q / width + 5, seed) * sharp) ** 2)
        broad = noise((x + wx * 3) / (width * 2.6) + 4, (y + wy * 3) / (width * 2.6) + 6, seed + 3)
        return amp * (0.55 * ridge(-n * -1.2, c * -1.2) - 1.0 * ridge(0, 0) + 0.75 * broad)
    def plate(s, d, col, round_=4.0, base=0.40, light=0.62, shine=0.35, folds=None, edge=0.20, shade=0.55, inside=False, clip=None, tilt=(0, 0)):
        """paint a shape: d its distance field, round_ how far in from the edge its surface bends"""
        if clip is not None: d = np.maximum(d, clip)
        k = np.clip(-d / round_, 0, 1); hgt = round_ * np.sqrt(np.clip(1 - (1 - k) ** 2, 0, 1)); gy, gx = np.gradient(hgt, 1 / S); nx, ny, nz = -gx + tilt[0], -gy + tilt[1], np.ones_like(gx); m = np.sqrt(nx * nx + ny * ny + nz * nz); nx, ny, nz = nx / m, ny / m, nz / m
        L = np.array((-0.50, -0.66, 0.56)); dif = np.clip(nx * L[0] + ny * L[1] + nz * L[2], 0, 1); H = np.array((-0.29, -0.38, 0.88)); spc = np.clip(nx * H[0] + ny * H[1] + nz * H[2], 0, 1) ** 26
        val = base + light * (dif - 0.5) + shine * spc; ins = d < 0
        def down(a): return a.reshape(s.h, S, s.w, S).mean(axis=(1, 3))
        cov = down(ins.astype(float)); on = cov > 0.5
        if inside: on &= s.on
        v = down(np.where(ins, val, 0)) / np.maximum(cov, 1e-6)
        if folds is not None: v = v + folds
        # its rim: dark at the lower right, a thin light at the upper left
        P = np.pad(on, 1); lo = on & (~P[2:, 1:-1] | ~P[1:-1, 2:]); hi = on & (~P[:-2, 1:-1] | ~P[1:-1, :-2]) & ~lo; v = v - edge * lo - edge * 0.25 * hi
        # what lies under it gets its shadow
        sh = np.zeros_like(on)
        for dx, dy in ((1, 1), (0, 1), (1, 0), (1, 2)): sh |= np.pad(on, ((dy, 0), (dx, 0)))[:s.h, :s.w]
        sh &= ~on & s.on; s.rgb[sh] *= shade
        s.rgb[on] = ramp(col, np.round(np.clip(v, 0, 1) * 15) / 15)[on]; s.on |= on; return on
    def dots(s, pts, col, v):
        for x, y in pts:
            if 0 <= x < s.w and 0 <= y < s.h: s.rgb[y, x] = ramp(col, np.array(v)); s.on[y, x] = True
    def image(s, rim=0.62):
        P = np.pad(s.on, 1); out = s.on & (~P[2:, 1:-1] | ~P[1:-1, 2:] | ~P[:-2, 1:-1] | ~P[1:-1, :-2]); c = s.rgb.copy(); c[out] *= rim
        return Image.fromarray(np.dstack([np.clip(c, 0, 255), s.on * 255.0]).astype(np.uint8), 'RGBA')
def spiral(cx, cy, r0, r1, turns, start=0, n=60, squash=1.0):
    t = np.linspace(0, 1, n); a = np.radians(start) + t * turns * 2 * np.pi; r = r0 + (r1 - r0) * t; return list(zip(cx + r * np.cos(a), cy + r * np.sin(a) * squash))
