"""Draws the two button pictures (bandage off, bandage on) and the picture of the save, from the pictures in the textures folder.
Usage: python draw_buttons.py <textures dir>      (needs Pillow and numpy)"""
import math, os, sys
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
def face(bare):
    """his head from the pictures, with a few snakes"""
    im = Image.new("RGBA", (46, 42)); P = lambda n, x, y, a=0, f=False: (lambda t: im.alpha_composite(t, (max(0, round(x - t.width / 2)), max(0, round(y - t.height / 2)))))((small(n).transpose(Image.FLIP_TOP_BOTTOM) if f else small(n)).rotate(a, Image.NEAREST, expand=True))
    P("mane", 21, 21); P("head_hiss" if bare else "head", 23, 25)
    for n, x, y, a, f in (("ha_head", 10, 8, 130, True), ("hb_head", 5, 18, 170, True), ("ha_head", 21, 5, 98, True), ("hb_head", 31, 6, 66, False), ("ha_head", 40, 12, 28, False)): P(n, x, y, a, f)
    if bare: P("eye", 28, 23)
    else: P("band", 23, 24); P("knot", 10, 24); P("tail3", 7, 30, 240)
    return im
if __name__ == "__main__":
    os.makedirs(os.path.join(D, "buttons"), exist_ok=True)
    for n, bare, txt, ring, inner, key in (("take_off", True, "TAKE OFF", (86, 118, 62), (34, 48, 36), (190, 226, 110)), ("put_on", False, "PUT ON", (150, 128, 92), (58, 50, 42), (240, 226, 186))):
        b = disc(64, ring, inner, key); f = face(bare); b.alpha_composite(f, (9, 6)); w = word(txt, (255, 250, 226), (18, 18, 20)); b.alpha_composite(w, ((64 - w.width) // 2, 47)); b.resize((256, 256), Image.NEAREST).save(os.path.join(D, "buttons", n + ".png"))
    # the picture of the save: his face large, his eye bare, on dark stone
    i = Image.new("RGBA", (64, 64)); y, x = np.mgrid[0:64, 0:64]; r = np.hypot(x - 36, y - 32) / 46; q = np.zeros((64, 64, 4), np.uint8)
    for k, (a0, a1) in enumerate(((70, 24), (92, 30), (62, 28))): q[..., k] = np.clip(a0 + (a1 - a0) * r, 0, 255)
    q[..., 3] = 255; i = Image.fromarray(q); f = face(True).resize((46, 42), Image.NEAREST); i.alpha_composite(f, (9, 10)); g = T("glow").resize((34, 34)); i.alpha_composite(g, (9 + 28 - 17, 10 + 23 - 17)); e = small("eye"); i.alpha_composite(e, (9 + 28 - 5, 10 + 23 - 3))
    i.resize((256, 256), Image.NEAREST).save(os.path.join(D, "save_icon.png")); print("drawn")
