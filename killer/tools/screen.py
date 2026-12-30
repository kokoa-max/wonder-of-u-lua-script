"""What is on the player's screen besides the five skills, after the user's own sketch: the card with his prescript (cyan; red when it is a secret one), the debug window (tiles that lie side by side), the round buttons SWITCH, PRESCRIPT and DEBUG,
and the golden fire that burns behind the red skill while it can be used. All of it drawn here; the weapons are the user's own pictures.
The other round buttons (RUN, JUMP, AUTO) come from draw_buttons.py, the skills from skill_buttons.py.
usage: python screen.py <textures folder> [sheet.png]"""
import math, os, sys; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import numpy as np, cv2
from PIL import Image, ImageDraw, ImageFont
import hold, poses
from aura import smooth, noise, shades
TEX = sys.argv[1]; OUT = os.path.join(TEX, "buttons"); os.makedirs(OUT, exist_ok=True); S = 256; Z = 2                       # Z: so many picture pixels for one unit of the panel (card and tiles)
BOLD = "/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf"
INK, GOLDEN, LIGHT, DARK = (14, 15, 24), (240, 186, 52), (255, 240, 168), (120, 78, 12); CYAN, PALE, WHITE = (108, 224, 246), (196, 246, 255), (250, 252, 255)
# ---------------------------------------------------------------- my own small letters: five by seven dots
A5 = {"A": ".###./#...#/#...#/#####/#...#/#...#/#...#", "B": "####./#...#/#...#/####./#...#/#...#/####.", "C": ".####/#..../#..../#..../#..../#..../.####", "D": "####./#...#/#...#/#...#/#...#/#...#/####.",
      "E": "#####/#..../#..../####./#..../#..../#####", "F": "#####/#..../#..../####./#..../#..../#....", "G": ".####/#..../#..../#..##/#...#/#...#/.####", "H": "#...#/#...#/#...#/#####/#...#/#...#/#...#",
      "I": "###/.#./.#./.#./.#./.#./###", "K": "#...#/#..#./#.#../##.../#.#../#..#./#...#", "L": "#..../#..../#..../#..../#..../#..../#####", "M": "#...#/##.##/#.#.#/#.#.#/#...#/#...#/#...#",
      "N": "#...#/##..#/##..#/#.#.#/#..##/#..##/#...#", "O": ".###./#...#/#...#/#...#/#...#/#...#/.###.", "P": "####./#...#/#...#/####./#..../#..../#....", "R": "####./#...#/#...#/####./#.#../#..#./#...#",
      "S": ".####/#..../#..../.###./....#/....#/####.", "T": "#####/..#../..#../..#../..#../..#../..#..", "U": "#...#/#...#/#...#/#...#/#...#/#...#/.###.", "V": "#...#/#...#/#...#/#...#/#...#/.#.#./..#..",
      "W": "#...#/#...#/#...#/#.#.#/#.#.#/##.##/#...#", "X": "#...#/#...#/.#.#./..#../.#.#./#...#/#...#", "Y": "#...#/#...#/.#.#./..#../..#../..#../..#..", "1": ".#./##./.#./.#./.#./.#./###", "2": ".###./#...#/....#/..##./.#.../#..../#####",
      "_": "...../...../...../...../...../...../#####", " ": ".../.../.../.../.../.../..."}
def word(text, dot):
    """the word as a mask, every dot so many pixels"""
    G = []
    for i, c in enumerate(text): R = A5[c].split("/"); G += ([np.zeros((7, 1), bool)] if i else []) + [np.array([[v == "#" for v in r] for r in R])]
    return np.kron(np.concatenate(G, 1), np.ones((dot, dot), bool))
def write(a, text, dot, cx, y, c, left=False, shade=True):
    """the word into a picture (float, h x w x 4), its middle (or its left edge) at cx, its top at y"""
    m = word(text, dot); h, w = m.shape; x = int(round(cx if left else cx - w / 2)); y = int(round(y))
    if shade:
        for dx, dy in ((dot // 2 or 1, dot // 2 or 1),): t = a[y + dy:y + dy + h, x + dx:x + dx + w]; t[m] = (4, 8, 14, 255)
    a[y:y + h, x:x + w][m] = (*c, 255); return w
def over(a, rgb, al):
    """a colour with its own see-through share onto a picture"""
    al = np.clip(al, 0, 1)[..., None]; b = a[..., 3:] / 255; n = al + b * (1 - al); a[..., :3] = np.where(n > 1e-4, (np.array(rgb, np.float32) * al + a[..., :3] * b * (1 - al)) / np.maximum(n, 1e-4), 0); a[..., 3:] = n * 255
def lines(h, w, L, r):
    """soft-ended lines: ((x0, y0, x1, y1), ...) -> how strong 0..1, r = half their width"""
    yy, xx = np.mgrid[0:h, 0:w].astype(np.float32); o = np.zeros((h, w), np.float32)
    for x0, y0, x1, y1 in L:
        dx, dy = x1 - x0, y1 - y0; n = max(1e-6, dx * dx + dy * dy); t = np.clip(((xx + .5 - x0) * dx + (yy + .5 - y0) * dy) / n, 0, 1); o = np.maximum(o, np.clip(r + .5 - np.hypot(xx + .5 - x0 - t * dx, yy + .5 - y0 - t * dy), 0, 1))
    return o
def lens(h, w, x, y, half, thick):
    """a short stroke, thickest in the middle, that runs out to both sides"""
    yy, xx = np.mgrid[0:h, 0:w].astype(np.float32); u = (xx + .5 - x) / half; t = thick * np.clip(1 - u * u, 0, 1) ** .8; return np.clip(t - np.abs(yy + .5 - y) + .5, 0, 1) * (np.abs(u) < 1)
def save(name, a): im = Image.fromarray(np.clip(np.round(a), 0, 255).astype(np.uint8), "RGBA") if isinstance(a, np.ndarray) else a; im.save(os.path.join(OUT, name + ".png")); P[name] = im
P = {}

# ---------------------------------------------------------------- THE CARD OF HIS PRESCRIPT: a thin frame of light with three pins; its fourth corner falls apart into streaks. The three lines are written into it by the game.
# There are two of them: the cyan one, and a red one for the three secret prescripts (its title is written by the game too: the name)
CW, CH = 470, 249; COLD = dict(line=CYAN, pale=PALE, glow=(60, 180, 235), inside=(7, 12, 20), pin=(8, 22, 34)); HOT = dict(line=(246, 70, 64), pale=(255, 206, 190), glow=(222, 40, 40), inside=(20, 6, 9), pin=(40, 8, 12))
def card(c, title):
    w, h = CW * Z, CH * Z; a = np.zeros((h, w, 4), np.float32); yy, xx = np.mgrid[0:h, 0:w].astype(np.float32); m = 13 * Z; x0, y0, x1, y1 = m, 9 * Z, w - m, h - 9 * Z
    inside = smooth(0, 3, xx - x0) * smooth(0, 3, yy - y0) * smooth(0, 3, x1 - xx) * smooth(0, 3, y1 - yy)
    over(a, c["inside"], inside * .66 * (1 - smooth(.955, 1.045, (xx - x0) / (x1 - x0) * .62 + (yy - y0) / (y1 - y0) * .42)))
    L = [(x0, y0, x1, y0), (x0, y0, x0, y1), (x1, y0, x1, y0 + (y1 - y0) * .70), (x0, y1, x0 + (x1 - x0) * .86, y1)]; q = lines(h, w, L, 1.1 * Z)
    over(a, c["glow"], cv2.GaussianBlur(lines(h, w, L, 2.4 * Z), (0, 0), 3.4 * Z) * .60); over(a, c["line"], q); over(a, c["pale"], lines(h, w, L, .45 * Z) * .9)
    r = np.random.default_rng(12)                                                                        # what is left of the fourth corner: streaks that lie level. (They stay clear of the longest line of words)
    for k in range(11):
        u = (k + .5) / 11; x = x0 + (x1 - x0) * (.895 + .105 * u ** .7) + r.uniform(-2, 4) * Z; y = y1 - (y1 - y0) * .29 * u ** 1.25 + r.uniform(-2, 2) * Z; half = r.uniform(6, 14) * Z; half = min(half, x1 + 4 * Z - x); v = lens(h, w, x, y, max(half, 3.5 * Z), r.uniform(.8, 1.9) * Z)
        over(a, c["glow"], cv2.GaussianBlur(v, (0, 0), 2.4 * Z) * .5); over(a, c["pale"] if k % 3 == 0 else c["line"], v)
    for x, y in ((x0, y0), (x1, y0), (x0, y1)):                                                          # the pins
        s = np.maximum(np.abs(xx + .5 - x) - 8 * Z, np.abs(yy + .5 - y) - 5.5 * Z); hole = np.maximum(np.abs(xx + .5 - x) - 4 * Z, np.abs(yy + .5 - y) - 2 * Z)
        over(a, c["pin"], np.clip(1 - s, 0, 1)); over(a, c["line"], np.clip(1.6 * Z - np.abs(s + 1 * Z), 0, 1)); over(a, c["pale"], np.clip(1 - hole, 0, 1) * .9)
    if title: write(a, title, 5 * Z, w / 2, 23 * Z, WHITE)
    v = lines(h, w, [(60 * Z, 68 * Z, w - 60 * Z, 68 * Z)], .5 * Z) * smooth(w / 2 - 60 * Z, w * .22, np.abs(xx - w / 2)); over(a, c["line"], v * .6); return a
# the card is cut into its title and three strips, one for each line: so every line of writing lies on a strip of its own, and nothing has to lie over anything else
TOP, ROW = 78 * Z, 57 * Z
def cleared(whole, c, below, dot):
    """instead of the three lines, when all of them are done"""
    a = whole[TOP:].copy(); w = a.shape[1]; write(a, "CLEAR_", 10 * Z, w / 2, 26 * Z, WHITE); write(a, below, dot, w / 2 - 12 * Z, 120 * Z, c["line"], shade=False); return a
for pre, c, title, below in (("", COLD, "PRESCRIPT", "POWER BOOST"), ("s", HOT, None, "NEW WEAPON")):
  whole = card(c, title); save(pre + "card", whole[:TOP]); save(pre + "cleared", cleared(whole, c, below, 3 * Z))
  for i in range(3):
    q = whole[TOP + ROW * i:TOP + ROW * (i + 1)].copy(); yy, xx = np.mgrid[0:ROW, 0:CW * Z].astype(np.float32); over(q, c["line"], (yy < Z * .8) * smooth(CW * Z / 2 - 14 * Z, CW * Z * .30, np.abs(xx - CW * Z / 2)) * (.0 if i == 0 else .30)); save(pre + "line%d" % (i + 1), q)      # (a faint line between two of them)

# ---------------------------------------------------------------- THE DEBUG WINDOW: tiles without a gap between them. Bright = on, darkened by the script = off
TILE, WIDE, HIGH = 112, 112, 168
def tile(w, h):
    w, h = w * Z, h * Z; a = np.zeros((h, w, 4), np.float32); yy, xx = np.mgrid[0:h, 0:w].astype(np.float32); e = np.minimum(np.minimum(xx + .5, w - xx - .5), np.minimum(yy + .5, h - yy - .5)); g = np.clip(yy / h, 0, 1)
    over(a, (13, 20, 32), (e > 1.5 * Z) * .93); a[..., :3] += (e > 1.5 * Z)[..., None] * (1 - g)[..., None] * np.array((10, 16, 22), np.float32); over(a, (70, 170, 200), np.clip(1.1 * Z - np.abs(e - 2.6 * Z), 0, 1) * .9); return a
def weapon(n, box):
    """the user's own weapon, lying across the tile, black with a pale edge"""
    im, corner, fine = hold.picture(n); h = hold.LYING; k = .5 * fine; h = h.resize((round(h.width * k), round(h.height * k)), Image.NEAREST); m = 60; c = Image.new("RGBA", (im.width + 2 * m, im.height + 2 * m), (0, 0, 0, 0)); c.paste(im, (m, m))
    c.alpha_composite(h, (int(round(m - corner[0] * fine - h.width)), int(round(m - corner[1] * fine - (hold.MID[0] + .5) * k)))); im = c.crop(c.getbbox()); t = {2: 40, 6: 38, 8: 30, 9: 34}.get(n, 40); big = im.rotate(t, resample=Image.BICUBIC, expand=True); big = big.crop(big.getbbox()); k = min(box / big.width, box / big.height); big = big.resize((max(1, round(big.width * k)), max(1, round(big.height * k))), Image.LANCZOS)
    w = 2; b = cv2.copyMakeBorder(np.array(big), w + 1, w + 1, w + 1, w + 1, cv2.BORDER_CONSTANT); al = b[..., 3].astype(np.float32) / 255; o = np.zeros(b.shape, np.float32); edge = cv2.dilate(np.minimum(1, al * 1.6), cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (2 * w + 1,) * 2))
    over(o, (206, 226, 240), edge); over(o, (0, 0, 0), np.minimum(1, al * 1.3)); q = b[..., :3].astype(np.float32) * 1.25 + 6; m = np.minimum(1, al * 1.3)[..., None]; o[..., :3] = o[..., :3] * (1 - m) + q * m; return o
def stamp(a, o, cx, cy):
    h, w = o.shape[:2]; x, y = int(round(cx - w / 2)), int(round(cy - h / 2)); t = a[y:y + h, x:x + w]; al = o[..., 3:] / 255; b = t[..., 3:] / 255; n = al + b * (1 - al); t[..., :3] = (o[..., :3] * al + t[..., :3] * b * (1 - al)) / np.maximum(n, 1e-4); t[..., 3:] = n * 255
NAMES = ["LANCE", "HATCHET", "STILETTO", "SWORD", "RAPIER", "HAMMER", "GREATSWORD", "WHIP", "SCYTHE"]
for n, t in enumerate(NAMES, 1):
    a = tile(TILE, TILE); stamp(a, weapon(n, 78 * Z), TILE * Z / 2, 47 * Z); write(a, t, 3 if len(t) > 9 else 4, TILE * Z / 2, 90 * Z + (4 if len(t) > 9 else 0), WHITE); save("dbg_w%d" % n, a)
def ring(a, cx, cy, r, sign):
    """a round switch like in the sketch, with a sign in it"""
    h, w = a.shape[:2]; yy, xx = np.mgrid[0:h, 0:w].astype(np.float32); d = np.hypot(xx + .5 - cx, yy + .5 - cy); over(a, (34, 58, 78), np.clip(r - d, 0, 1)); over(a, CYAN, np.clip(2.2 * Z - np.abs(d - r), 0, 1))
    if sign == "ok": over(a, WHITE, lines(h, w, [(cx - r * .42, cy + r * .02, cx - r * .10, cy + r * .36), (cx - r * .10, cy + r * .36, cx + r * .50, cy - r * .42)], 3.4 * Z))
    elif sign == "no": over(a, WHITE, lines(h, w, [(cx - r * .32, cy - r * .32, cx + r * .32, cy + r * .32), (cx - r * .32, cy + r * .32, cx + r * .32, cy - r * .32)], 3.0 * Z))
    elif sign == "gold":
        f = flame(int(r * 1.5), int(r * 1.7), 5); stamp(a, f, cx, cy - r * .02)
    else: write(a, sign, 5 * Z, cx, cy - 17 * Z, WHITE)
def flame(w, h, seed):
    """a small golden flame"""
    yy, xx = np.mgrid[0:h, 0:w].astype(np.float32); x = (xx + .5) / w * 2 - 1; y = 1 - (yy + .5) / h; n = noise(seed); c = .16 * np.sin(y * 5.2) * y; wd = .62 * np.clip(y * 5, 0, 1) ** .5 * (1 - y) ** .72 + .02; v = 1 - np.abs(x - c) / wd; v += (n(x * 2.2, y * 3 + 2) - .5) * .5; o = np.zeros((h, w, 4), np.float32); i = np.clip(v * 1.2, 0, 1)
    o[..., :3] = shades(i, [(0, (200, 110, 24)), (.35, (244, 178, 50)), (.7, (255, 226, 112)), (1, (255, 250, 216))]); o[..., 3] = smooth(.02, .22, v) * 255; return o
for name, head, sign, foot in (("dbg_todo", "PRESCRIPT", "no", "NOT DONE"), ("dbg_done", "PRESCRIPT", "ok", "DONE"), ("dbg_form1", "MODE", "1", "PHASE 1"), ("dbg_form2", "MODE", "gold", "PHASE 2")):
    a = tile(WIDE, HIGH); write(a, head, 3 if len(head) > 8 else 2 * Z, WIDE * Z / 2, 14 * Z, CYAN, shade=False); ring(a, WIDE * Z / 2, 82 * Z, 36 * Z, sign); write(a, foot, 3 * Z if len(foot) < 6 else 2 * Z, WIDE * Z / 2, 130 * Z, WHITE); save(name, a)

# HIS THREE SECRET WEAPONS: the clone (he, and his black double back to back with him), the gloves, the motorcycle. Bright = he has it
def pale(im, w=2):
    """a picture with a pale edge, like the weapons"""
    b = cv2.copyMakeBorder(np.array(im), w + 1, w + 1, w + 1, w + 1, cv2.BORDER_CONSTANT); al = b[..., 3].astype(np.float32) / 255; o = np.zeros(b.shape, np.float32)
    over(o, (206, 226, 240), cv2.dilate(np.minimum(1, al * 1.6), cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (2 * w + 1,) * 2))); over(o, (0, 0, 0), np.minimum(1, al * 1.3)); m = np.minimum(1, al * 1.3)[..., None]
    o[..., :3] = o[..., :3] * (1 - m) + b[..., :3].astype(np.float32) * m; return o
def fit(im, w, h): im = im.crop(im.getbbox()); k = min(w / im.width, h / im.height); return im.resize((max(1, round(im.width * k)), max(1, round(im.height * k))), Image.LANCZOS)
def him(p): c = Image.new("RGBA", (900, 560), (0, 0, 0, 0)); hold.show(c, hold.make(p), (450, 530), 1.0, 0, layer=p.get("layer", "hand")); return c
def part(n): return Image.open(os.path.join(TEX, n + ".png")).convert("RGBA")
def ink(im, c=(10, 11, 16), k=.35): a = np.array(im).astype(np.float32); a[..., :3] = a[..., :3].mean(2, keepdims=True) * k * np.array((.8, .85, 1.1)) * .5 + np.array(c); return Image.fromarray(np.clip(a, 0, 255).astype(np.uint8), "RGBA")
BROAD = 187                                                                                              # (three of them are as broad as five weapons)
def secret(name, text, art):
    a = tile(BROAD, TILE)
    for im, cx, cy in art: stamp(a, im, cx * Z, cy * Z)
    write(a, text, 4, a.shape[1] / 2, 90 * Z, WHITE); save(name, a)
me = him(poses.IDLE); two = me.transpose(Image.FLIP_LEFT_RIGHT); q = Image.new("RGBA", (900, 560), (0, 0, 0, 0)); q.alpha_composite(ink(two, k=.0), (0, 0)); b0, b1 = me.getbbox(), q.getbbox(); W_ = Image.new("RGBA", (b0[2] - b0[0] + b1[2] - b1[0] + 6, b0[3] - b0[1]), (0, 0, 0, 0))
W_.alpha_composite(q.crop(b1)); W_.alpha_composite(me.crop(b0), (b1[2] - b1[0] + 6, 0)); secret("dbg_clone", "CLONE", [(pale(fit(W_, 170 * Z, 78 * Z)), BROAD / 2, 46)])
if os.path.exists(os.path.join(TEX, "bike_r.png")):
    import bike                                                                                          # (its two halves and its wheels, put together the way the script does it)
    c = Image.new("RGBA", (700, 420), (0, 0, 0, 0)); gx, gy = 340, 330                                     # (the point on the ground between the wheels)
    for x, y in (bike.REAR, bike.FRONT): v = part("wheel"); c.alpha_composite(v, (round(gx + x * 2 - v.width / 2), round(gy - y * 2 - v.height / 2)))
    for n, (ax, ay) in (("bike_r", (310, 226)), ("bike_f", (6, 284))): v = part(n); c.alpha_composite(v, (gx - ax, gy - ay))
    secret("dbg_bike", "BIKE", [(pale(fit(c, 168 * Z, 78 * Z)), BROAD / 2, 47)])
f = part("hand"); f = f.crop(f.getbbox()); f = ink(f.resize((f.width * 6, f.height * 6), Image.NEAREST), k=.9); g = f.transpose(Image.FLIP_LEFT_RIGHT); secret("dbg_gloves", "GLOVES", [(pale(fit(g, 62 * Z, 66 * Z)), 58, 46), (pale(fit(f, 62 * Z, 66 * Z)), 129, 46)])

# ---------------------------------------------------------------- THE ROUND BUTTONS, in the look of the others
def disc(a=(236, 240, 248), b=(150, 162, 188)):
    k = 2; n = S * k; yy, xx = np.mgrid[0:n, 0:n].astype(np.float32); r = np.hypot(xx - n / 2 + .5, yy - n / 2 + .5) / (n / 2); q = np.clip((r - .15) / .75, 0, 1)[..., None]; o = np.zeros((n, n, 4), np.float32); o[..., :3] = np.array(a) * (1 - q) + np.array(b) * q
    for lo, hi, c in ((.795, .985, INK), (.825, .955, GOLDEN), (.905, .935, LIGHT), (.825, .85, DARK)): o[(r > lo) & (r < hi), :3] = c
    o[..., 3] = np.where(r < .985, 255, 0); return Image.fromarray(o.astype(np.uint8), "RGBA").resize((S, S), Image.LANCZOS)
def inside(im, layer): m = Image.new("L", (S * 2, S * 2), 0); ImageDraw.Draw(m).ellipse((54, 54, S * 2 - 55, S * 2 - 55), fill=255); m = m.resize((S, S), Image.LANCZOS); im.alpha_composite(Image.composite(layer, Image.new("RGBA", (S, S), (0, 0, 0, 0)), m)); return im
def name(im, text, wide=142):
    d = ImageDraw.Draw(im); size = 44
    while d.textlength(text, font=ImageFont.truetype(BOLD, size)) > wide: size -= 1
    f = ImageFont.truetype(BOLD, size); w = d.textlength(text, font=f); d.text(((S - w) / 2, 206 - size * .95), text, font=f, fill=(255, 250, 232), stroke_width=5, stroke_fill=INK); return im
def shape(points, c, edge=INK, w=5):
    """a filled figure with a dark edge, drawn four times as big"""
    k = 4; o = Image.new("RGBA", (S * k, S * k), (0, 0, 0, 0)); d = ImageDraw.Draw(o)
    for q in points: d.line([(x * k, y * k) for x, y in q + q[:1]], fill=(*edge, 255), width=w * 2 * k, joint="curve")
    for q in points: d.polygon([(x * k, y * k) for x, y in q], fill=(*c, 255))
    return o.resize((S, S), Image.LANCZOS)
NIGHT = ((46, 58, 98), (18, 22, 44))
# SWITCH: two arrows; below them the game writes which weapon it is
def arrow(x0, x1, y, r=7, tip=22): d = 1 if x1 > x0 else -1; return [(x0, y - r), (x1 - d * tip, y - r), (x1 - d * tip, y - r - 11), (x1, y), (x1 - d * tip, y + r + 11), (x1 - d * tip, y + r), (x0, y + r)]
save("switch", name(inside(disc(*NIGHT), shape([arrow(84, 172, 54), arrow(172, 84, 88)], GOLDEN)), "SWITCH"))
# PRESCRIPT: the golden handle and the little screen above it, as in the sketch
L = Image.new("RGBA", (S, S), (0, 0, 0, 0)); h_ = hold.HANDLE; k = 3; big = h_.resize((h_.width * k, h_.height * k), Image.NEAREST).rotate(-24, resample=Image.BICUBIC, expand=True); L.paste(big, (132 - big.width // 2, 128 - big.height // 2), big)
c = np.zeros((92, 136, 4), np.float32); yy, xx = np.mgrid[0:92, 0:136].astype(np.float32); e = np.maximum(np.abs(xx - 67.5) - 56, np.abs(yy - 40) - 20); over(c, (8, 14, 24), np.clip(1 - e, 0, 1)); over(c, CYAN, np.clip(2.6 - np.abs(e), 0, 1)); q = Image.fromarray(c.astype(np.uint8), "RGBA"); d = ImageDraw.Draw(q)
for i, (a_, b_) in enumerate(((20, 74), (20, 98), (20, 56))): d.rectangle((a_, 26 + i * 11, b_, 30 + i * 11), fill=(*WHITE, 255))
L.alpha_composite(q, (60, 18)); save("mission", name(inside(disc(), L), "PRESCRIPT", 166))
# DEBUG: a cogwheel
k = 4; yy, xx = np.mgrid[0:S * k, 0:S * k].astype(np.float32); x, y = (xx + .5) / k - 128, (yy + .5) / k - 100; r = np.hypot(x, y); t = np.arctan2(y, x); edge = 42 + 11 * smooth(-.25, .25, np.cos(t * 8)); g = np.zeros((S * k, S * k, 4), np.uint8); g[(r < edge + 5) & (r > 13)] = (*INK, 255); g[(r < edge) & (r > 18)] = (*GOLDEN, 255); g[(r < edge - 5) & (r > 24) & (y < -x * .4)] = (*LIGHT, 255)
g[(r < 31) & (r > 18)] = (214, 158, 36, 255); save("debug", name(inside(disc(*NIGHT), Image.fromarray(cv2.resize(g, (S, S), interpolation=cv2.INTER_AREA), "RGBA")), "DEBUG"))

# ---------------------------------------------------------------- THE GOLDEN FIRE behind the red skill: three moments. Where the skill's own picture is there is a hole in it, so it always burns behind it
FW, FH, UP = 344, 372, 6                                                                                # its size; its lower edge is so far above the middle of the skill (pixels of the skill's picture)
TONGUES = [(-136, 24, 150, 14, 0.0), (-112, 32, 224, 18, 1.9), (-80, 36, 286, -22, 3.7), (-46, 40, 246, 18, 5.2), (-14, 46, 344, 24, 0.9), (24, 42, 262, -20, 2.6), (54, 40, 318, 22, 4.4), (88, 36, 240, -16, 0.4), (114, 30, 198, 16, 2.2), (138, 20, 138, -10, 5.0)]      # (each flame: where it stands, half its width, how high, how far it leans, when it is highest)
def fire(i):
    k = 2; w, h = FW * k, FH * k; yy, xx = np.mgrid[0:h, 0:w].astype(np.float32); x = (xx + .5 - w / 2) / k; y = (h - yy - .5) / k; T = 2 * math.pi * i / 3; n1, n2 = noise(41), noise(57); v = np.full((h, w), -1.0, np.float32)
    x = x * (1 + .16 * smooth(110, 0, y)) + (n1(x / 34 + 3, y / 46 - i * 1.37) - .5) * 26 * np.clip(y / 120, 0, 1)                                  # (torn a little by the air)
    for x0, r, tall, lean, p in TONGUES:
        H_ = tall * (.86 + .14 * math.sin(T + p)); q = np.clip(y / H_, 0, 1.2); c = x0 + lean * np.sin(q * 3.4 + T * .5 + p) * q; hw = r * (np.clip(1 - q, 0, 1) ** .85) * (1 + .35 * np.sin(q * 3.1)) + .4; d = 1 - np.abs(x - c) / hw - .25 * np.clip(q - .1, 0, 1); d[q >= 1] = -1; v = np.maximum(v, d)
    spark = np.zeros_like(v); r_ = np.random.default_rng(5 + i)                                                      # little flames that have come off
    for _ in range(5): sx, sy, sr = r_.uniform(-100, 100), r_.uniform(270, 356), r_.uniform(3, 6); v = np.maximum(v, (1 - np.hypot((x - sx - (y - sy) * .25) / sr, (y - sy) / (sr * 2.6))) * .8)
    low = np.clip(1 - y / 130, 0, 1); q = np.clip(v * 1.15 + .22 * low * (v > 0), 0, 1); q = np.clip(q + (n2(x / 9, y / 70 - i) - .5) * .30 * (v > .05), 0, 1)
    rgb = shades(q, [(0, (206, 120, 18)), (.18, (238, 166, 36)), (.40, (253, 206, 66)), (.66, (255, 234, 128)), (.9, (255, 252, 214))]); al = smooth(-.02, .16, v) * (.70 + .30 * q) * (1 - .45 * smooth(230, 370, y)) * smooth(4, 96, y); glow = cv2.GaussianBlur(al, (0, 0), 14) * .40
    a = np.zeros((h, w, 4), np.float32); over(a, (240, 160, 40), glow); b = np.clip(al, 0, 1)[..., None]; c = a[..., 3:] / 255; n = b + c * (1 - b); a[..., :3] = (rgb * b + a[..., :3] * c * (1 - b)) / np.maximum(n, 1e-4); a[..., 3:] = n * 255
    e = np.abs(xx + .5 - w / 2) / (w / 2); a[..., 3] *= smooth(1, .93, e) * smooth(0, 14, (yy + .5) / k); a[..., :3] *= a[..., 3:] / 255; a = cv2.resize(a, (FW, FH), interpolation=cv2.INTER_AREA); a[..., :3] /= np.maximum(a[..., 3:], 1e-3) / 255
    m = Image.open(os.path.join(OUT, "skill_red.png")).getchannel("A"); hole = Image.new("L", (FW, FH), 0); hole.paste(m, (FW // 2 - m.width // 2, FH + UP - m.height // 2)); hole = np.array(hole).astype(np.float32) / 255
    f = np.pad((hole < .5).astype(np.uint8), 1, constant_values=1); g = np.zeros((f.shape[0] + 2, f.shape[1] + 2), np.uint8); cv2.floodFill(f, g, (0, 0), 2); solid = (f[1:-1, 1:-1] != 2).astype(np.float32); a[..., 3] *= 1 - np.maximum(solid * (hole > .5), hole); return a
if os.path.exists(os.path.join(OUT, "skill_red.png")):
    for i in range(3): save("fire%d" % (i + 1), fire(i))
if len(sys.argv) > 2:
    o = Image.new("RGB", (1900, 1500), (125, 123, 118)); x = y = 8; row = 0
    for n, im in P.items():
        q = im if im.width < 600 else im.resize((im.width // 2, im.height // 2), Image.LANCZOS)
        if x + q.width > 1890: x, y, row = 8, y + row + 8, 0
        o.paste(q, (x, y), q); x += q.width + 10; row = max(row, q.height)
    o.crop((0, 0, 1900, min(1500, y + row + 8))).save(sys.argv[2]); print(len(P), "pictures", {k: v.size for k, v in P.items() if not k.startswith("dbg_w")})
