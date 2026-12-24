"""The panel's buttons (dark blue discs with a silver rim, his own shapes inside, the name below) and the save's list icon (the user's whole
picture on a night sky). Usage: draw_buttons.py <textures folder> <the user's whole picture>"""
import os, sys
from PIL import Image, ImageDraw, ImageFilter, ImageFont
import numpy as np
tex, full = sys.argv[1], sys.argv[2]; os.makedirs(os.path.join(tex, "buttons"), exist_ok=True)
BOLD = "/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf"; S = 256
P = lambda n: Image.open(os.path.join(tex, n + ".png")).convert("RGBA")
def fit(im, w, h):
    im = im.crop(im.getbbox()); k = min(w / im.width, h / im.height); return im.resize((max(1, int(im.width * k)), max(1, int(im.height * k))), Image.NEAREST)
def fade(im, k):
    a = np.array(im).astype(float); a[..., 3] *= k; return Image.fromarray(a.astype(np.uint8), "RGBA")
def own(im):                                                                     # his own colours a little brighter, so he stands out on the dark disc
    a = np.array(im).astype(float); a[..., :3] = np.clip(a[..., :3] * 1.12 + 14, 0, 255); return Image.fromarray(a.astype(np.uint8), "RGBA")
def disc():
    im = Image.new("RGBA", (S * 2, S * 2), (0, 0, 0, 0)); d = ImageDraw.Draw(im)
    d.ellipse((12, 12, S * 2 - 13, S * 2 - 13), fill=(17, 21, 48, 245), outline=(206, 218, 244, 255), width=26)
    d.ellipse((50, 50, S * 2 - 51, S * 2 - 51), outline=(78, 98, 176, 255), width=5)
    return im.resize((S, S), Image.LANCZOS)
def paste(im, q, cx, cy): im.alpha_composite(q, (int(cx - q.width / 2), int(cy - q.height / 2)))
def name(im, text):
    d = ImageDraw.Draw(im); size = 46
    while d.textlength(text, font=ImageFont.truetype(BOLD, size)) > 150: size -= 1
    f = ImageFont.truetype(BOLD, size); w = d.textlength(text, font=f)
    d.text(((S - w) / 2, 205 - size * 0.95), text, font=f, fill=(240, 245, 255, 255), stroke_width=4, stroke_fill=(10, 13, 32, 255))
B = {}
im = disc(); paste(im, fade(fit(P("arc"), 100, 126), .95), 176, 100); paste(im, fit(P("c_cutA"), 128, 122), 106, 101); name(im, "SLASH"); B["slash"] = im
im = disc(); g = fit(P("c_dash"), 146, 100)
for k, x in ((.3, 86), (.55, 108), (1, 136)): paste(im, fade(g, k), x, 108)
name(im, "DASH"); B["dash"] = im
im = disc(); paste(im, fit(P("c_stand"), 120, 128), 118, 98); s = fit(P("spark"), 56, 56); paste(im, s, 150, 82); name(im, "DRAW"); B["draw"] = im
im = disc(); a, b, c = fit(P("c_cutA"), 104, 104), fit(P("c_cutB"), 104, 104), fit(P("c_dash"), 120, 90)
paste(im, fade(a.transpose(Image.FLIP_LEFT_RIGHT), .7), 158, 96); paste(im, fade(b, .7), 92, 98); paste(im, c, 126, 112)
l = P("line").resize((190, 12), Image.NEAREST)
for r in (28, -24): q = l.rotate(r, Image.NEAREST, expand=True); paste(im, q, 128, 100)
name(im, "STORM"); B["storm"] = im
im = disc(); d = ImageDraw.Draw(im); px = 10; art = ["....##....", "...####...", "..######..", ".########.", "...####...", "...####...", "..........", "...####...", "....##...."]
for y, row in enumerate(art):
    for x, v in enumerate(row):
        if v == "#": d.rectangle((128 - 50 + x * px, 50 + y * px, 128 - 50 + x * px + px - 1, 50 + y * px + px - 1), fill=(226, 234, 255, 255) if y < 6 else (118, 144, 224, 255))
name(im, "JUMP"); B["jump"] = im
im = disc(); d = ImageDraw.Draw(im); art = ["#...##......", "##...##.....", ".##...##....", "..##...##...", "...##...##..", "..##...##...", ".##...##....", "##...##.....", "#...##......"]
for y, row in enumerate(art):
    for x, v in enumerate(row):
        if v == "#": d.rectangle((128 - 52 + x * 10, 56 + y * 10, 128 - 52 + x * 10 + 9, 56 + y * 10 + 9), fill=(226, 234, 255, 255) if x >= 4 + (4 - abs(y - 4)) * .8 else (118, 144, 224, 255))
name(im, "RUN"); B["run"] = im
im = disc(); d = ImageDraw.Draw(im); art = ["...######...", ".##......##.", "#....##....#", "#...####...#", "#...####...#", "#....##....#", ".##......##.", "...######..."]
for y, row in enumerate(art):
    for x, v in enumerate(row):
        if v == "#": d.rectangle((128 - 60 + x * 10, 66 + y * 10, 128 - 60 + x * 10 + 9, 66 + y * 10 + 9), fill=(118, 144, 224, 255) if 4 <= x <= 7 and 2 <= y <= 5 else (226, 234, 255, 255))
name(im, "AUTO"); B["auto"] = im
# THE THREE OF HIS SECOND FORM: the rim is gold and burns (drawn past the round: the canvas is bigger, the round itself keeps its size)
BIG = 312; OFF = (BIG - S) // 2; ART = os.path.join(os.path.dirname(os.path.abspath(__file__)), "art")
def gold(im, lo=(196, 138, 18), hi=(255, 246, 176)):                              # greys to pure gold, like his fire
    a = np.array(im).astype(float); k = (a[..., :3].max(2) / 255)[..., None]; a[..., :3] = np.array(lo) * (1 - k) + np.array(hi) * k; return Image.fromarray(np.clip(a, 0, 255).astype(np.uint8), "RGBA")
def flames():
    """tongues of fire that all burn upwards from the rim, longest at the top"""
    k = 3; im = Image.new("L", (BIG * k, BIG * k), 0); d = ImageDraw.Draw(im); rng = np.random.RandomState(11); c = BIG * k / 2; r = 118 * k
    for n in range(74):
        t = np.radians(rng.uniform(-204, 24)); up = max(0.0, -np.sin(t)); x, y = c + np.cos(t) * r, c + np.sin(t) * r
        h = (10 + 26 * up * rng.uniform(.35, 1)) * k; w = rng.uniform(4, 8) * k; lean = rng.uniform(-7, 7) * k + (x - c) * .05
        L, R = [], []
        for q in np.linspace(0, 1, 14):
            m = w * (1 - q) ** .8 * (1 - .25 * np.sin(q * 6 + n)); sx = lean * q * q + np.sin(q * 5 + n) * 2 * k * q
            L.append((x + sx - m, y + 8 * k - h * q * 1.25)); R.append((x + sx + m, y + 8 * k - h * q * 1.25))
        d.polygon(L + R[::-1], fill=int(rng.uniform(150, 255)))
    a = np.array(im.resize((BIG, BIG), Image.LANCZOS)).astype(float); o = np.zeros((BIG, BIG, 4)); o[..., :3] = a[..., None]; o[..., 3] = np.clip(a * 1.6, 0, 255); return gold(Image.fromarray(o.astype(np.uint8), "RGBA"))
def disc2():
    im = Image.new("RGBA", (S * 2, S * 2), (0, 0, 0, 0)); d = ImageDraw.Draw(im)
    d.ellipse((12, 12, S * 2 - 13, S * 2 - 13), fill=(16, 17, 40, 248), outline=(252, 212, 84, 255), width=22)
    d.ellipse((34, 34, S * 2 - 35, S * 2 - 35), outline=(255, 246, 190, 255), width=4)
    d.ellipse((50, 50, S * 2 - 51, S * 2 - 51), outline=(150, 108, 20, 255), width=5)
    return im.resize((S, S), Image.LANCZOS)
FIRE = flames(); FIRE_SOFT = FIRE.filter(ImageFilter.GaussianBlur(5))
def second(layer, text):
    """layer = what is seen inside the round (S x S)"""
    m = Image.new("L", (S * 2, S * 2), 0); ImageDraw.Draw(m).ellipse((54, 54, S * 2 - 55, S * 2 - 55), fill=255); m = m.resize((S, S), Image.LANCZOS)
    q = disc2(); q.alpha_composite(Image.composite(layer, Image.new("RGBA", (S, S), (0, 0, 0, 0)), m)); name(q, text)
    o = Image.new("RGBA", (BIG, BIG), (0, 0, 0, 0)); o.alpha_composite(FIRE_SOFT); o.alpha_composite(FIRE); o.alpha_composite(q, (OFF, OFF)); return o
def art(n, w, h, flip=False):
    im = Image.open(os.path.join(ART, n + ".png")).convert("RGBA"); k = min(w / im.width, h / im.height); im = own(im.resize((int(im.width * k), int(im.height * k)), Image.LANCZOS)); return im.transpose(Image.FLIP_LEFT_RIGHT) if flip else im
def colour(im, c, al=1.0):                                                        # a white effect picture in one colour
    a = np.array(im).astype(float); a[..., :3] = a[..., :3] * np.array(c); a[..., 3] *= al; return Image.fromarray(np.clip(a, 0, 255).astype(np.uint8), "RGBA")
def turned(n, w, h, ang, c=(1, 1, 1), al=1.0): return colour(P(n).resize((w, h), Image.LANCZOS), c, al).rotate(ang, Image.BICUBIC, expand=True)
def ghost(im, al):                                                                # an afterimage: blue and white
    a = np.array(im).astype(float); g = a[..., :3].mean(2)[..., None] / 255; a[..., :3] = np.array((52, 96, 214)) * (1 - g) + np.array((236, 244, 255)) * g; a[..., 3] *= al; return Image.fromarray(np.clip(a, 0, 255).astype(np.uint8), "RGBA")
# RAMPAGE: he races back and forth, a ring of light at every pass
L = Image.new("RGBA", (S, S), (0, 0, 0, 0))
paste(L, turned("ring", 250, 92, 24, (.55, .72, 1)), 128, 104); paste(L, turned("ring", 214, 150, -38, (.86, .56, 1), .9), 128, 100)
paste(L, ghost(art("rush", 150, 104, True), .55), 78, 118); paste(L, ghost(art("raise", 150, 118), .6), 178, 104); paste(L, art("rush", 170, 118), 122, 116)
paste(L, turned("line", 250, 12, 9), 128, 92); B["rampage"] = second(L, "RAMPAGE")
# AIR CUTS: he sits, and the rings go round him
L = Image.new("RGBA", (S, S), (0, 0, 0, 0))
paste(L, turned("ring", 236, 178, 12, (.56, .74, 1)), 128, 108); paste(L, turned("ring", 246, 84, -20, (.80, .58, 1)), 128, 110); paste(L, turned("ring", 226, 60, 16, (.62, .95, 1), .9), 128, 128)
paste(L, art("seat", 176, 96), 134, 122); B["aircuts"] = second(L, "AIR CUTS")
# WHITE CUT: his face without colours, only his eye is red, and the thin white cut through the picture
f = P("face").crop((122, 6, 352, 206)); f = f.resize((int(f.width * 1.10), int(f.height * 1.10)), Image.LANCZOS); L = Image.new("RGBA", (S, S), (0, 0, 0, 255)); paste(L, f, 132, 112)
for w_, al in ((13, .30), (4, 1)):                                                    # (soft white around it, then the cut itself)
    q = Image.new("RGBA", (S, S), (0, 0, 0, 0)); ImageDraw.Draw(q).line((0, 158, S, 141), fill=(255, 255, 255, int(255 * al)), width=w_); L.alpha_composite(q.filter(ImageFilter.GaussianBlur(3)) if al < 1 else q)
B["white"] = second(L, "WHITE CUT")
for k, im in B.items(): im.save(os.path.join(tex, "buttons", k + ".png"))
# the list icon: the user's picture as it is, enlarged with hard pixels, before a pale moon
pic = Image.open(full).convert("RGBA"); pic = pic.crop(pic.getchannel("A").point(lambda v: 255 if v > 30 else 0).getbbox())
ic = Image.new("RGBA", (S, S), (0, 0, 0, 255)); d = ImageDraw.Draw(ic)
for y in range(S): d.line((0, y, S, y), fill=(int(20 + 34 * y / S), int(26 + 40 * y / S), int(58 + 58 * y / S), 255))
d.ellipse((34, 8, 222, 196), fill=(226, 234, 250, 255))
up = pic.resize((int(pic.width * 1.75), int(pic.height * 1.75)), Image.NEAREST); ic.alpha_composite(up.crop((0, 0, up.width, S - 12)), ((S - up.width) // 2 + 14, 12))
ic.save(os.path.join(tex, "save_icon.png")); print("buttons", list(B), "| icon", ic.size, "| picture", pic.size)
