# makes "Yoru picture guide.png": the user's own whole picture with a frame round every part, and each part cut out with the hidden places hatched
from PIL import Image, ImageDraw, ImageFont, ImageChops
SRC = Image.open('/home/user/yoru/your_pictures/whole.png').convert('RGBA'); P = SRC.load()
BG, CARD, INK, DIM, HATCH = (24, 23, 32), (142, 152, 168), (244, 236, 214), (176, 172, 186), (255, 196, 40)
F = lambda n, b=True: ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans%s.ttf' % ('-Bold' if b else ''), n)
NAVY, PALE = (40, 44, 69), (214, 214, 224)
skin = lambda c: c[0] > 90 and c[0] - c[2] > 28 and c[0] > c[1] > c[2] and not gold(c)
gold = lambda c: abs(c[0] - 137) < 12 and abs(c[1] - 128) < 12 and c[2] < 80
def inside(poly):
    m = Image.new('L', SRC.size, 0); ImageDraw.Draw(m).polygon(poly, fill=255); return m.load()
def take(box, test):
    o = Image.new('RGBA', SRC.size, (0, 0, 0, 0)); q = o.load()
    for y in range(box[1], box[3]):
        for x in range(box[0], box[2]):
            if P[x, y][3] > 0 and test(x, y, P[x, y]): q[x, y] = P[x, y]
    return o
ARMU, ARML = inside([(94, 60), (100, 56), (108, 60), (110, 92), (96, 92)]), inside([(96, 90), (110, 90), (110, 127), (103, 130), (95, 127)])
hair = lambda c: c[:3] in ((16, 12, 26),) or (c[0] < 60 and c[2] < 60 and c[0] >= c[1] and c[2] - c[0] < 24)
part = {
    1: take((93, 26, 117, 55), lambda x, y, c: (y < 36 and not (y > 33 and x > 104 and not hair(c))) or (hair(c) and y < 50 and x < 107) or (skin(c) and y < 56)),
    2: take((105, 34, 117, 53), lambda x, y, c: not skin(c) and not hair(c) and not (y < 36 and max(c[:3]) < 90)),
    3: take((88, 50, 121, 101), lambda x, y, c: not skin(c) and not (x > 117 and y < 92) and not (x > 118 and y < 94) and not (y < 53 and x < 98 and c[:3] == (16, 12, 26)) and not (x > 111 and y < 58) and not (y < 54 and x > 107 and max(c[:3]) > 60)),
    4: take((64, 100, 114, 214), lambda x, y, c: c[:3] == NAVY),
    5: take((88, 100, 122, 211), lambda x, y, c: c[:3] == PALE and (x > 106 or y < 209)),
    6: take((93, 55, 111, 93), lambda x, y, c: ARMU[x, y] > 0 and c[:3] == NAVY),
    7: take((94, 89, 112, 131), lambda x, y, c: ARML[x, y] > 0 and c[:3] == NAVY),
    8: take((99, 125, 114, 146), lambda x, y, c: skin(c)),
    9: take((95, 209, 121, 222), lambda x, y, c: c[:3] in ((232, 232, 232), (49, 63, 47))),
    10: take((117, 63, 147, 98), lambda x, y, c: c[:3] != NAVY and not (x < 119 and y < 85) and not (x < 121 and y > 93 and c[2] > 170 and c[0] > 160)),
    11: take((31, 126, 82, 171), lambda x, y, c: c[:3] != NAVY),
    12: take((107, 100, 114, 157), lambda x, y, c: c[:3] not in (NAVY, PALE) and not skin(c) and (gold(c) or c[2] > c[0] + 60 or max(c[:3]) < 60 or min(c[:3]) > 240) and not (y < 104)),
}
def grow(im, z): return im.resize((im.width * z, im.height * z), Image.NEAREST)
def hatch(d, im, poly, z=1, ox=0, oy=0):                    # a place he has to draw himself: yellow stripes with a dashed edge
    m = Image.new('L', im.size, 0); pts = [(ox + x * z, oy + y * z) for x, y in poly]; ImageDraw.Draw(m).polygon(pts, fill=255)
    s = Image.new('L', im.size, 0); sd = ImageDraw.Draw(s); bx = m.getbbox()
    for k in range(bx[0] - (bx[3] - bx[1]), bx[2], 15): sd.line((k, bx[3], k + (bx[3] - bx[1]), bx[1]), fill=255, width=4)
    im.paste(HATCH, (0, 0), ImageChops.multiply(m, s))
    for a, b in zip(pts, pts[1:] + pts[:1]):
        n = max(1, int(((a[0] - b[0]) ** 2 + (a[1] - b[1]) ** 2) ** .5 / 13))
        for i in range(0, n, 2): d.line((a[0] + (b[0] - a[0]) * i / n, a[1] + (b[1] - a[1]) * i / n, a[0] + (b[0] - a[0]) * min(n, i + 1) / n, a[1] + (b[1] - a[1]) * min(n, i + 1) / n), fill=HATCH, width=4)
# name, what to mind, box in the picture that the card shows, places to draw, enlargement
CARDS = {
    1: ("HEAD", "with neck. Draw the face\nunder the cloth too", (90, 23, 122, 60), [[(105, 35), (117, 35), (117, 48), (113, 53), (106, 48)]], 6),
    2: ("FACE CLOTH", "only the cloth", (100, 30, 122, 56), [], 6),
    3: ("BODY", "neck to belt, no arm.\nFill in what the arm covers", (84, 47, 126, 104), [[(97, 60), (107, 64), (109, 98), (97, 98)]], 4),
    4: ("COAT, LOWER PART", "belt to hem, whole, also\nunder the hand", (60, 98, 118, 216), [[(92, 126), (108, 126), (108, 145), (92, 145)]], 4),
    5: ("PANTS", "belt to hem, also what\nthe coat covers", (82, 98, 128, 212), [[(97, 101), (113, 101), (113, 209), (89, 209), (89, 190)]], 4),
    6: ("UPPER ARM", "shoulder to elbow,\nwith the sleeve", (88, 52, 116, 96), [], 5),
    7: ("LOWER ARM", "elbow to wrist, with the\nwide end of the sleeve", (88, 86, 118, 134), [], 5),
    8: ("HAND", "closed, so it can hold\nthe sword", (94, 120, 119, 150), [], 7),
    9: ("FOOT + LOWER LEG", "the leg shows when\nthe pants fly up", (90, 176, 126, 224), [[(97, 180), (106, 180), (104, 212), (98, 212)]], 4),
    12: ("CORD + TASSEL", "only if it should\nswing by itself", (98, 98, 126, 160), [], 4),
}
W, H, Z = 2200, 1730, 7
o = Image.new('RGB', (W, H), BG); d = ImageDraw.Draw(o)
d.text((40, 26), "YORU: draw each part as its own picture", font=F(52), fill=INK)
# ---- the whole picture with numbers
X0, Y0, BX = 40, 120, (28, 22, 150, 224)
w = Image.new('RGB', ((BX[2] - BX[0]) * Z, (BX[3] - BX[1]) * Z), CARD); c = SRC.crop(BX); w.paste(grow(c, Z), (0, 0), grow(c, Z)); o.paste(w, (X0, Y0))
COL = {1: (255, 110, 110), 2: (255, 240, 120), 3: (120, 220, 255), 4: (120, 160, 255), 5: (255, 255, 255), 6: (140, 240, 150), 7: (60, 200, 160), 8: (255, 170, 90), 9: (150, 230, 90), 10: (240, 130, 255), 11: (190, 150, 255), 12: (230, 200, 70)}
at = lambda x, y: (X0 + (x - BX[0]) * Z, Y0 + (y - BX[1]) * Z)
def frame(n, poly, tag):
    pts = [at(*p) for p in poly]; d.line(pts + [pts[0]], fill=COL[n], width=4); a, b = pts[0], at(*tag); d.line((min(pts, key=lambda p: (p[0] - b[0]) ** 2 + (p[1] - b[1]) ** 2), b), fill=COL[n], width=3)
    d.ellipse((b[0] - 27, b[1] - 27, b[0] + 27, b[1] + 27), fill=COL[n]); s = str(n); d.text((b[0] - d.textlength(s, font=F(32)) / 2, b[1] - 19), s, font=F(32), fill=(20, 20, 26))
frame(4, [(88, 101), (109, 101), (109, 214), (102, 214), (84, 207), (64, 193), (64, 180), (72, 140)], (52, 200)); frame(5, [(110, 101), (119, 101), (122, 210), (108, 210)], (136, 185))
frame(3, [(98, 50), (110, 50), (119, 74), (119, 100), (89, 100), (88, 72), (92, 58)], (76, 66)); frame(6, [(96, 60), (107, 60), (109, 91), (96, 91)], (76, 82)); frame(7, [(96, 93), (109, 93), (110, 125), (97, 125)], (74, 110))
frame(8, [(98, 126), (114, 126), (114, 146), (98, 146)], (130, 140)); frame(9, [(95, 209), (121, 209), (121, 222), (95, 222)], (136, 214)); frame(12, [(108.6, 101), (114, 101), (114, 157), (108.6, 157)], (132, 160))
frame(10, [(117, 88), (137, 63), (147, 68), (126, 98), (118, 98)], (140, 100)); frame(11, [(31, 163), (77, 126), (82, 132), (40, 171)], (46, 138)); frame(1, [(92, 25), (118, 25), (118, 34), (104, 34), (104, 56), (92, 56)], (80, 34)); frame(2, [(105, 35), (118, 35), (118, 53), (105, 53)], (132, 44))
q = at(93, 137); r = at(82, 153); d.line((q, r), fill=INK, width=3); d.ellipse((r[0] - 27, r[1] - 27, r[0] + 27, r[1] + 27), fill=INK); d.text((r[0] - d.textlength("?", font=F(34)) / 2, r[1] - 21), "?", font=F(34), fill=(20, 20, 26))
# ---- the parts
cx, cy, cw = 930, 120, 402
ROW = {1: (0, 0, 300), 2: (1, 0, 300), 3: (2, 0, 300), 4: (0, 312, 612), 5: (1, 312, 612), 6: (2, 312, 300), 7: (2, 624, 300), 8: (0, 936, 300), 9: (1, 936, 300), 12: (2, 936, 300)}
def badge(n, x, y): d.ellipse((x + 12, y + 12, x + 62, y + 62), fill=COL[n]); t = str(n); d.text((x + 37 - d.textlength(t, font=F(29)) / 2, y + 19), t, font=F(29), fill=(20, 20, 26))
def words(x, y, t, s): d.text((x + 74, y + 14), t, font=F(25), fill=(18, 18, 26)); d.multiline_text((x + 74, y + 47), s, font=F(19, False), fill=(30, 30, 42), spacing=4)
for n, (col, yy, ch) in ROW.items():
    t, note, b, hs, z = CARDS[n]; x, y = cx + col * (cw + 12), cy + yy; d.rounded_rectangle((x, y, x + cw, y + ch), 14, fill=CARD); badge(n, x, y); words(x, y, t, note)
    room = ch - 112; z = min(z, room // (b[3] - b[1])); z = max(z, 1); g = grow(part[n].crop(b), z); px, py = x + (cw - g.width) // 2, y + 102 + (room - g.height) // 2; o.paste(g, (px, py), g)
    for h_ in hs: hatch(d, o, [(a - b[0], c_ - b[1]) for a, c_ in h_], z, px, py)
def flat(n, b, ang, z): g = grow(part[n].crop(b), z).rotate(ang, Image.NEAREST, expand=True); return g.crop(g.getbbox())
y = cy + 1248; wide = (3 * cw + 24 - 12) // 2; hi = 168
for j, (n, t, note) in enumerate(((10, "SWORD, DRAWN", "handle, guard and the whole blade, lying flat"), (11, "SCABBARD", "whole, lying flat, also what the coat covers"))):
    x = cx + j * (wide + 12); d.rounded_rectangle((x, y, x + wide, y + hi), 14, fill=CARD); badge(n, x, y); words(x, y, t, note); m = y + 118
    if n == 10: g = flat(10, (117, 63, 147, 98), 130, 4); px = x + 26; o.paste(g, (px, m - g.height // 2), g); e = px + g.width + 2; hatch(d, o, [(e, m - 9), (x + wide - 60, m - 9), (x + wide - 22, m), (x + wide - 60, m + 9), (e, m + 9)])
    else: g = flat(11, (31, 126, 82, 171), 138.4, 4); px = x + wide - 26 - g.width; o.paste(g, (px, m - g.height // 2), g); hatch(d, o, [(x + 26, m - 14), (px - 2, m - 14), (px - 2, m + 14), (x + 26, m + 14)])
# ---- the rules
y = 1566; hatch(d, o, [(40, y), (80, y), (80, y + 40), (40, y + 40)]); d.text((96, y + 4), "= hidden in your picture: please draw it.", font=F(27), fill=INK)
d.ellipse((930, y - 4, 978, y + 44), fill=INK); d.text((954 - d.textlength("?", font=F(32)) / 2, y + 1), "?", font=F(32), fill=(20, 20, 26)); d.text((994, y + 4), "= what is this grey and white piece behind his hand?", font=F(27), fill=INK)
for k, t in enumerate(("Side view, looking right, arms and cloth hanging straight down. Same size as in the whole picture. See-through background.", "One arm and one leg are enough: I use them for both sides. All parts in one picture with gaps between them is fine too.")): d.text((40, y + 60 + k * 40), t, font=F(25, False), fill=INK)
o.save('/home/user/Yoru picture guide.png'); print(o.size)
