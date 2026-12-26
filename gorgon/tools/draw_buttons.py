"""Draws the two button pictures (bandage off, bandage on) and the picture of the save, from the pictures in the textures folder and the snakes of the settings file.
Usage: python draw_buttons.py <textures dir>      (needs Pillow and numpy)"""
import math, os, re, sys
import numpy as np
from PIL import Image, ImageDraw
D = sys.argv[1]; T = lambda n: Image.open(os.path.join(D, n + ".png")).convert("RGBA"); small = lambda n: T(n).resize((T(n).width // 4, T(n).height // 4), Image.NEAREST)
FONT = {"A": "01110 10001 10001 11111 10001 10001 10001", "B": "11110 10001 10001 11110 10001 10001 11110", "D": "11110 10001 10001 10001 10001 10001 11110", "E": "11111 10000 10000 11110 10000 10000 11111", "F": "11111 10000 10000 11110 10000 10000 10000", "G": "01110 10001 10000 10111 10001 10001 01110",
        "K": "10001 10010 10100 11000 10100 10010 10001", "N": "10001 11001 11101 10111 10011 10001 10001", "O": "01110 10001 10001 10001 10001 10001 01110", "P": "11110 10001 10001 11110 10000 10000 10000", "S": "01111 10000 10000 01110 00001 00001 11110", "T": "11111 00100 00100 00100 00100 00100 00100", "U": "10001 10001 10001 10001 10001 10001 01110", "Y": "10001 10001 01010 00100 00100 00100 00100", " ": "000 000 000 000 000 000 000"}
def word(t, col, edge):
    """letters of 5 x 7 dots with a dark rim"""
    W = sum(len(FONT[c].split()[0]) + 1 for c in t) + 1; m = np.zeros((9, W + 1), bool); x = 1
    for c in t:
        R = FONT[c].split()
        for y, r in enumerate(R):
            for i, v in enumerate(r): m[y + 1, x + i] = v == "1"
        x += len(R[0]) + 1
    a = np.zeros(m.shape + (4,), np.uint8)
    for y in range(m.shape[0]):
        for x in range(m.shape[1]):
            if m[y, x]: a[y, x] = col + (255,)
            elif any(0 <= y + j < m.shape[0] and 0 <= x + i < m.shape[1] and m[y + j, x + i] for i in (-1, 0, 1) for j in (-1, 0, 1)): a[y, x] = edge + (255,)
    a[1:-1, 1:-1][a[1:-1, 1:-1, 3] == 0] = edge + (255,)            # (the gap between two words is dark too)
    return Image.fromarray(a)
def disc(n, ring, inner, key):
    """a round stone medal with a Greek border"""
    a = np.zeros((n, n, 4), np.uint8); c = (n - 1) / 2; R = n / 2
    for y in range(n):
        for x in range(n):
            r = math.hypot(x - c, y - c); u = (y / n)
            if r > R - .5: continue
            if r > R - 1.6: q = (22, 24, 24)
            elif r > R - 7.2:
                k = int((math.atan2(y - c, x - c) / (2 * math.pi) + .5) * 28); w = (math.atan2(y - c, x - c) / (2 * math.pi) + .5) * 28 - k; d = (R - 1.6 - r) / 5.6
                on = d < .2 or d > .84 or (.0 <= w < .22) or (.42 < d < .64 and w < .72) or (.6 < w < .8 and .2 < d < .64)
                q = key if on else ring; q = tuple(int(v * (1.12 - .34 * u)) for v in q)
            elif r > R - 8.4: q = (22, 24, 24)
            else: q = tuple(int(v * (1.18 - .5 * r / R)) for v in inner)
            a[y, x] = tuple(min(255, v) for v in q) + (255,)
    return Image.fromarray(a)
def number(t): return float(t)
def settings():
    """the snakes of his head and their pieces, as the script's settings have them"""
    c = open(os.path.join(os.path.dirname(os.path.realpath(__file__)), "..", "src", "1_config.lua"), encoding="utf-8").read(); B, S = {}, []
    for k, row in re.findall(r"^        (\w+)\s*= \{ (\{ \".*?\}) \},", c[c.index("    BODY = {"):], re.M):
        B[k] = [[v.strip().strip('"') if '"' in v else number(v) for v in q.split(",")] for q in re.findall(r"\{([^{}]*)\}", row)]
    for row in re.findall(r"^        \{ (.*?kind = .*?) \},$", c[c.index("    SNAKES = {"):c.index("    BODY = {")], re.M):
        q = dict(re.findall(r'(\w+) = "(\w+)"', row)); q.update({k: number(v) for k, v in re.findall(r"(\w+) = (-?[\d.]+)", row)}); q["at"] = [number(v) for v in re.search(r"at = \{([^}]*)\}", row).group(1).split(",")]
        b = re.search(r"bend = \{([^}]*)\}", row); q["bend"] = [number(v) for v in b.group(1).split(",")] if b else [0] * 5; S.append(q)
    return B, S
def melon_head():
    """a small melon head of my own, one picture point for each dot: rim, three greens with stripes, a black eye"""
    a = np.zeros((20, 20, 4), np.uint8); G = ((66, 92, 20), (104, 138, 30), (128, 166, 38), (150, 188, 52))
    for y in range(0, 20, 2):
        for x in range(0, 20, 2):
            i, j = x // 2, y // 2
            if (i in (0, 9)) and (j in (0, 9)): continue
            r = i in (0, 9) or j in (0, 9) or (i in (1, 8) and j in (1, 8) and (i + j) % 7 == 2)
            k = 0 if r else 3 if 3 <= i <= 6 and 2 <= j <= 6 else 2 if 2 <= i <= 7 and 1 < j < 8 else 1
            if not r and (i, j) in ((2, 2), (2, 3), (4, 1), (4, 8), (7, 6), (6, 8), (3, 7)): k = max(0, k - 1)
            a[y:y + 2, x:x + 2] = G[k] + (255,)
    a[9:11, 14:16] = (10, 12, 8, 255)
    return Image.fromarray(a)
DOT = 1 / 102.2
def bust(bare, W, H, hx, hy, gold=True):
    """his head with everything that grows on it, drawn by the same rules as in the script (at rest). hx, hy: where the middle of his head is, in dots"""
    B, S = settings(); im = Image.new("RGBA", (W * 4, H * 4))
    def put(t, x, y, a=0, up=1):
        if up < 0: t = t.transpose(Image.FLIP_TOP_BOTTOM)
        t = t.rotate(a, Image.NEAREST, expand=True); X, Y = round((hx + x) * 4 - t.width / 2), round((hy - y) * 4 - t.height / 2); l = Image.new("RGBA", im.size); l.paste(t, (X, Y)); im.alpha_composite(l)
    big = lambda t: t.resize((t.width * 4, t.height * 4), Image.NEAREST)
    def snake(q, bite=False):
        b = B[q["kind"]]; h = b[-1]; n = len(b) - 1; up, L = q.get("up", 1), q.get("long", 1); x, y = q["at"][0] / DOT, q["at"][1] / DOT + (-38.3 if q["on"] == "MiddleBody" else 0); a = q["dir"] + (q["rise"] if bare else 0); half = 0
        for j in range(n):
            a -= up * ((half + b[j][2] / 2 + q["bend"][j - 1]) if j else 0); half = b[j][2] / 2; x2, y2 = x + math.cos(math.radians(a)) * b[j][1] * L, y + math.sin(math.radians(a)) * b[j][1] * L
            put(T(b[j][0]), (x + x2) / 2, (y + y2) / 2, a, up); x, y = x2, y2
        a -= up * (half + h[3] + q["bend"][n - 1]); wx, wy = math.cos(math.radians(a)), math.sin(math.radians(a)); X, Y = x - (h[1] * wx - h[2] * up * wy), y - (h[1] * wy + h[2] * up * wx)
        put(T(h[6] if bite and len(h) > 6 else h[0]), X, Y, a, up); return X + h[4] * wx - h[5] * up * wy, Y + h[4] * wy + h[5] * up * wx
    hair = [q for q in S if q["on"] == "Head"]; mouth = snake(hair[0], bare)
    for q in hair[1:3]: snake(q)
    put(T("mane"), 0, 0)
    body = np.zeros((60, 16, 4), np.uint8); body[:, :] = (66, 92, 20, 255); body[:, 2:14] = (104, 138, 30, 255); body[:, 5:10] = (128, 166, 38, 255); body[::9, 4:6] = body[4::11, 9:12] = (84, 114, 24, 255); put(big(Image.fromarray(body)), 0, -40); put(big(melon_head()), 0, 0)
    if not bare: put(T("band"), 0, .8); put(T("knot"), -11.4, .4); put(T("tail1"), -12.5, -5, 255); put(T("tail2"), -14, -14, 262)
    for i, q in enumerate(hair[3:]): snake(q, bare and i in (1, 4))
    if gold:
        for q in S:
            if q.get("name") == "gold": put(T("g_coil"), 0, -38.3 + 1); snake(q, bare)
    if bare: g = T("glow"); k = .30 / DOT * 4; put(g.resize((round(k), round(k)), Image.NEAREST), 5, 1); put(T("knot"), mouth[0], mouth[1]); put(T("tail1"), mouth[0] - 1, mouth[1] - 5, 262); put(T("tail2"), mouth[0] - 1.5, mouth[1] - 14, 268)
    return im.resize((W, H), Image.NEAREST)
if __name__ == "__main__":
    os.makedirs(os.path.join(D, "buttons"), exist_ok=True); two = lambda t: t.resize((t.width * 2, t.height * 2), Image.NEAREST)
    for n, bare, txt, ring, inner, key in (("take_off", True, "TAKE OFF", (86, 118, 62), (34, 48, 36), (190, 226, 110)), ("put_on", False, "PUT ON", (150, 128, 92), (58, 50, 42), (240, 226, 186))):
        b = two(disc(64, ring, inner, key)); f = bust(bare, 128, 128, 63, 66); y, x = np.mgrid[0:128, 0:128]; a = np.array(f); a[np.hypot(x - 63.5, y - 63.5) > 47] = 0; b.alpha_composite(Image.fromarray(a)); w = two(word(txt, (255, 250, 226), (18, 18, 20)))
        b.alpha_composite(w, ((128 - w.width) // 2, 94)); two(b).save(os.path.join(D, "buttons", n + ".png"))
    # the picture of the save: his face large, his eye bare, on dark stone
    y, x = np.mgrid[0:86, 0:86]; r = np.hypot(x - 46, y - 44) / 62; q = np.zeros((86, 86, 4), np.uint8)
    for k, (a0, a1) in enumerate(((70, 24), (92, 30), (62, 28))): q[..., k] = np.clip(a0 + (a1 - a0) * r, 0, 255)
    q[..., 3] = 255; i = Image.fromarray(q); i.alpha_composite(bust(True, 86, 86, 43, 48)); i.resize((258, 258), Image.NEAREST).crop((1, 1, 257, 257)).save(os.path.join(D, "save_icon.png")); print("drawn")
