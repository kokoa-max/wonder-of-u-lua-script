"""The panel's four small buttons (MARK, RUN, JUMP, AUTO; the four skills carry the user's own pictures, see skill_buttons.py. They are pale discs with a rim of his gold, he himself or his sign inside, the name below) and the picture of the save in the game's list: Outis in front of all nine weapons.
usage: python draw_buttons.py <textures folder>"""
import math, os, sys; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import numpy as np, cv2
from PIL import Image, ImageDraw, ImageFont
import poses, hold
TEX = sys.argv[1]; os.makedirs(os.path.join(TEX, "buttons"), exist_ok=True); S = 256
BOLD = "/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf"; INK, GOLDEN, LIGHT, DARK = (14, 15, 24), (240, 186, 52), (255, 240, 168), (120, 78, 12)
P = lambda n: Image.open(os.path.join(TEX, n + ".png")).convert("RGBA")
def disc(a=(236, 240, 248), b=(150, 162, 188)):
    """pale in the middle, a little darker to the edge; ink, gold, ink as the rim"""
    k = 2; n = S * k; yy, xx = np.mgrid[0:n, 0:n].astype(np.float32); r = np.hypot(xx - n / 2 + .5, yy - n / 2 + .5) / (n / 2); q = np.clip((r - .15) / .75, 0, 1)[..., None]; o = np.zeros((n, n, 4), np.float32)
    o[..., :3] = np.array(a) * (1 - q) + np.array(b) * q
    for lo, hi, c in ((.795, .985, INK), (.825, .955, GOLDEN), (.905, .935, LIGHT), (.825, .85, DARK)): o[(r > lo) & (r < hi), :3] = c
    o[..., 3] = np.where(r < .985, 255, 0); return Image.fromarray(o.astype(np.uint8), "RGBA").resize((S, S), Image.LANCZOS)
def inside(im, layer):
    """only what lies within the rim is seen"""
    m = Image.new("L", (S * 2, S * 2), 0); ImageDraw.Draw(m).ellipse((54, 54, S * 2 - 55, S * 2 - 55), fill=255); m = m.resize((S, S), Image.LANCZOS); im.alpha_composite(Image.composite(layer, Image.new("RGBA", (S, S), (0, 0, 0, 0)), m)); return im
def name(im, text):
    d = ImageDraw.Draw(im); size = 44
    while d.textlength(text, font=ImageFont.truetype(BOLD, size)) > 142: size -= 1
    f = ImageFont.truetype(BOLD, size); w = d.textlength(text, font=f); d.text(((S - w) / 2, 206 - size * .95), text, font=f, fill=(255, 250, 232), stroke_width=5, stroke_fill=INK); return im
def him(p, z=1.0, n=0, W=900, H=560, layer=None):
    """he in one of his poses, cut out"""
    c = Image.new("RGBA", (int(W * z), int(H * z)), (0, 0, 0, 0)); hold.show(c, hold.make(p), (int(W * z / 2), int((H - 30) * z)), z, n, layer=layer or p.get("layer", "hand")); return c.crop(c.getbbox())
def tint(im, c, al=1.0): a = np.array(im).astype(np.float32); a[..., :3] *= np.array(c); a[..., 3] *= al; return Image.fromarray(np.clip(a, 0, 255).astype(np.uint8), "RGBA")
def one(im, c, al=1.0): a = np.array(im); a[..., :3] = c; a[..., 3] = (a[..., 3] * al).astype(np.uint8); return Image.fromarray(a, "RGBA")
def size(im, k): return im.resize((max(1, round(im.width * k)), max(1, round(im.height * k))), Image.LANCZOS if k < 1 else Image.NEAREST)
def put(L, im, cx, cy): L.alpha_composite(im, (0, 0)) if False else L.paste(im, (int(cx - im.width / 2), int(cy - im.height / 2)), im) if L.mode == "RGB" else lay(L, im, cx, cy)
def lay(L, im, cx, cy): q = Image.new("RGBA", L.size, (0, 0, 0, 0)); q.paste(im, (int(cx - im.width / 2), int(cy - im.height / 2))); L.alpha_composite(q)
def empty(): return Image.new("RGBA", (S, S), (0, 0, 0, 0))
def outline(im, c, w=2):
    """a thin line round it, so that his black suit stands out"""
    a = np.array(im); p = cv2.copyMakeBorder(a, w, w, w, w, cv2.BORDER_CONSTANT); m = cv2.dilate((p[..., 3] > 90).astype(np.uint8), cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (2 * w + 1,) * 2)); o = np.zeros_like(p); o[m > 0] = (*c, 255); o = Image.fromarray(o, "RGBA"); o.alpha_composite(Image.fromarray(p, "RGBA")); return o
B = {}
# MARK: the flower
L = empty(); lay(L, P("mark"), 128, 106); B["mark"] = name(inside(disc((46, 58, 98), (18, 22, 44)), L), "MARK")
# RUN: he and what the ink leaves of him
L = empty(); r_ = him(poses.RUNIN); lay(L, size(tint(P("c_run"), (.16, .20, .34), .55), .66), 78, 108); lay(L, size(r_, .74), 142, 110); B["run"] = name(inside(disc(), L), "RUN")
# JUMP: he leaps, an arrow of ink under him
L = empty(); d = ImageDraw.Draw(L); art = ["......##......", ".....####.....", "....######....", "...########...", "..##########..", ".############.", "....######....", "....######....", "....######....", "....######...."]
for y, row in enumerate(art):
    for x, v in enumerate(row):
        if v == "#":
            edge = any(not (0 <= y + j < len(art) and 0 <= x + i < len(row) and art[y + j][x + i] == "#") for i, j in ((1, 0), (-1, 0), (0, 1), (0, -1))); d.rectangle((128 - 70 + x * 10, 48 + y * 10, 128 - 70 + x * 10 + 9, 48 + y * 10 + 9), fill=(*INK, 255) if edge else (*(LIGHT if x < 7 and y < 6 else GOLDEN), 255))
B["jump"] = name(inside(disc(), L), "JUMP")
# AUTO: his golden eye: he sees for himself
L = empty(); k = 4; e = np.zeros((S * k, S * k, 4), np.uint8); yy, xx = np.mgrid[0:S * k, 0:S * k].astype(np.float32); x, y = (xx + .5) / k - 128, (yy + .5) / k - 106; r = np.hypot(x, y - 2); u = np.clip(np.abs(x) / 70, 0, 1); top, bot = -42 * (1 - u ** 1.9), 34 * (1 - u ** 1.7); on = (y > top) & (y < bot) & (np.abs(x) < 70)
e[on] = (250, 250, 252, 255); iris = on & (r < 33); e[iris] = (*DARK, 255); e[on & (r < 30)] = (*GOLDEN, 255); e[on & (r < 30) & (y > 8)] = (255, 222, 104, 255); a_ = np.arctan2(y - 2, x); e[on & (r < 28) & (r > 15) & (np.abs(np.sin(a_ * 9)) < .16)] = (186, 126, 22, 255); e[on & (r < 13)] = (*INK, 255); e[on & (np.hypot(x + 10, y + 11) < 7)] = (255, 255, 255, 255); e[on & (y < top + 9)] = (*INK, 255)
lid = (np.abs(x) < 76) & (y > -50 * (1 - np.clip(np.abs(x) / 76, 0, 1) ** 1.9) - 2) & (y < top + 3); e[lid] = (*INK, 255); low = on & (y > bot - 4); e[low] = (*INK, 255); out = (np.abs(x) < 74) & (y >= bot - 3) & (y < 37 * (1 - np.clip(np.abs(x) / 74, 0, 1) ** 1.7)); e[out] = (*INK, 255)
for q in range(4): m = np.abs((y + 30 + q * 7) - (x + 58 + q * 0) * (.42 + q * .10)) < 3.2 * (1 - np.clip((-(x + 48)) / 34, 0, 1)); e[m & (x < -48) & (x > -84)] = (*INK, 255)
L.alpha_composite(Image.fromarray(cv2.resize(e, (S, S), interpolation=cv2.INTER_AREA), "RGBA")); B["auto"] = name(inside(disc(), L), "AUTO")
for n, im in B.items(): im.save(os.path.join(TEX, "buttons", n + ".png"))
# ---------------------------------------------------------------- the save's picture: he stands before a fan of all nine weapons
N = 512; yy, xx = np.mgrid[0:N, 0:N].astype(np.float32); r = np.hypot(xx - 256, (yy - 236)) / 330; q = np.clip(r, 0, 1)[..., None]; o = np.zeros((N, N, 4), np.float32); o[..., :3] = np.array((232, 240, 255)) * (1 - q) ** 1.3 + np.array((34, 48, 92)) * (1 - (1 - q) ** 1.3); o[..., :3] = np.round(o[..., :3] / 10) * 10; o[..., 3] = 255
I = Image.fromarray(np.clip(o, 0, 255).astype(np.uint8), "RGBA")
f = P("buttons/fan").resize((620, 586), Image.NEAREST); lay(I, tint(f, (1, 1, 1), .30), 256, 230)
c = (256, 250)
for i, n in enumerate((6, 2, 3, 1, 7, 5, 4, 8, 9)):                        # from the left over his head to the right
    a = math.radians((210, 173, 149, 121, 91, 64, 38, 8, -26)[i]); im, corner, fine = hold.picture(n); g = {1: .92, 7: .98, 9: .82, 8: .74, 5: 1.08, 4: 1.16, 3: 1.06, 2: 1.30, 6: 1.00}[n]
    # (x along the weapon, y across it; it begins 62 pixels from the middle of the fan. Left of him the sharp edge of the axe and of the scythe would look up: turned over)
    dx, dy = math.cos(a), -math.sin(a); f_ = -1 if dx < 0 and n in (9, 2) else 1; ex, ey = -dy * f_, dx * f_; x0, y0 = c[0] + dx * 62, c[1] + dy * 62; k = fine / g; Z_ = 2 if k > 1 else 1
    big = im.transform((N * Z_, N * Z_), Image.AFFINE, [v * k / Z_ for v in (dx, dy)] + [-(dx * x0 + dy * y0) * k - corner[0] * fine] + [v * k / Z_ for v in (ex, ey)] + [-(ex * x0 + ey * y0) * k - corner[1] * fine], Image.BICUBIC)
    lay(I, outline(big.resize((N, N), Image.BOX) if Z_ > 1 else big, (214, 226, 255), 1), 256, 256)
m = him(poses.IDLE, 3); lay(I, outline(m, (240, 186, 52), 3), 256, 250 + m.height / 2 - 128)
d = ImageDraw.Draw(I); f = ImageFont.truetype(BOLD, 78); w = d.textlength("OUTIS", font=f); d.text((256 - w / 2, 412), "OUTIS", font=f, fill=(*GOLDEN, 255), stroke_width=9, stroke_fill=(*INK, 255))
d.rectangle((0, 0, N - 1, N - 1), outline=(*INK, 255), width=12); d.rectangle((8, 8, N - 9, N - 9), outline=(*GOLDEN, 255), width=6)
I.save(os.path.join(TEX, "save_icon.png"))
if len(sys.argv) > 2:
    o = Image.new("RGB", (1710, 540), (125, 123, 118))
    for i, n in enumerate(("attack", "golden", "mark", "run", "jump", "auto")): o.paste(B[n], (6 + i % 3 * 268 + (268 if False else 0), 6 + i // 3 * 268), B[n]); s_ = B[n].resize((96, 96), Image.LANCZOS); o.paste(s_, (820 + i % 3 * 110, 40 + i // 3 * 120), s_)
    o.paste(I.convert("RGB"), (1180, 12)); s_ = I.convert("RGB").resize((160, 160), Image.LANCZOS); o.paste(s_, (840, 330)); o.save(sys.argv[2])
