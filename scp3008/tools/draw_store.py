"""Original art for the SCP-3008 save: a generic endless furniture store (no real brand), its faceless staff,
speech bubbles, the night vignette and the button icons. Usage: python draw_store.py <textures dir>"""
import os, sys, random, math
from PIL import Image, ImageDraw, ImageFont, ImageFilter
OUT = sys.argv[1]
random.seed(3008)
B = "/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf"
def save(im, name): im.save(os.path.join(OUT, name)); print(name, im.size)
def new(w, h): return Image.new("RGBA", (w, h), (0, 0, 0, 0))
def shade(c, k): return tuple(max(0, min(255, int(v * k))) for v in c[:3]) + ((c[3],) if len(c) > 3 else (255,))

# ---------------- the store ----------------
# back wall tile (10 m x 14 m): pale panels, a dark steel truss under the ceiling
w = new(320, 448); d = ImageDraw.Draw(w)
d.rectangle([0, 0, 319, 447], fill=(214, 210, 200, 255))
for y in range(0, 448, 4):
    d.line([0, y, 319, y], fill=(214 - y // 40, 210 - y // 40, 200 - y // 40, 255))
d.rectangle([0, 0, 319, 90], fill=(70, 72, 78, 255))                 # dark ceiling space
for x in range(0, 320, 40):                                           # truss
    d.line([x, 70, x + 40, 20], fill=(120, 122, 128, 255), width=3)
    d.line([x, 20, x + 40, 70], fill=(120, 122, 128, 255), width=3)
d.rectangle([0, 16, 319, 22], fill=(140, 142, 148, 255)); d.rectangle([0, 68, 319, 74], fill=(140, 142, 148, 255))
for x in (0, 160): d.rectangle([x, 92, x + 2, 447], fill=(188, 184, 175, 255))   # panel seams
d.rectangle([0, 300, 319, 306], fill=(176, 172, 162, 255))
save(w, "wall.png")
p = new(24, 448); d = ImageDraw.Draw(p)
d.rectangle([0, 0, 23, 447], fill=(178, 176, 170, 255)); d.rectangle([0, 0, 5, 447], fill=(198, 196, 190, 255))
d.rectangle([18, 0, 23, 447], fill=(150, 148, 142, 255)); d.rectangle([0, 360, 23, 370], fill=(230, 200, 40, 255))
save(p, "pillar.png")

def books(d, x0, y0, x1, y1):
    x = x0
    while x < x1 - 3:
        bw = random.randint(3, 6); bh = random.randint(int((y1 - y0) * 0.55), y1 - y0)
        col = random.choice([(180, 60, 50), (60, 90, 150), (230, 220, 200), (90, 130, 80), (200, 160, 60), (120, 110, 100)])
        if random.random() < 0.2:
            d.rectangle([x, y1 - 10, min(x1, x + 12), y1], fill=(170, 130, 90, 255)); x += 14; continue
        d.rectangle([x, y1 - bh, x + bw - 1, y1], fill=col + (255,)); x += bw + (1 if random.random() < 0.3 else 0)
b = new(80, 120); d = ImageDraw.Draw(b)                                # tall white bookcase
d.rectangle([0, 0, 79, 119], fill=(238, 236, 230, 255)); d.rectangle([5, 5, 74, 116], fill=(205, 200, 190, 255))
for i in range(5):
    y0 = 6 + i * 22; books(d, 7, y0 + 3, 72, y0 + 19); d.rectangle([5, y0 + 19, 74, y0 + 22], fill=(238, 236, 230, 255))
d.rectangle([0, 0, 79, 4], fill=(246, 245, 240, 255)); d.line([0, 0, 0, 119], fill=(190, 186, 178, 255))
save(b, "bookcase.png")
r = new(200, 220); d = ImageDraw.Draw(r)                               # giant stock shelving
for x in (0, 96, 192): d.rectangle([x, 0, x + 7, 219], fill=(70, 80, 96, 255))
for y in (60, 130, 200):
    d.rectangle([0, y, 199, y + 7], fill=(214, 120, 40, 255))
for y0, y1 in ((8, 60), (78, 130), (148, 200)):
    x = 10
    while x < 190:
        bw = random.randint(22, 40); bh = random.randint(20, y1 - y0 - 2)
        if x + bw > 190: break
        if not (88 < x + bw / 2 < 104):
            c = random.choice([(186, 146, 96), (170, 132, 86), (200, 164, 112)])
            d.rectangle([x, y1 - bh, x + bw, y1 - 1], fill=c + (255,)); d.line([x, y1 - bh + 4, x + bw, y1 - bh + 4], fill=shade(c, 0.8))
            d.rectangle([x + bw // 2 - 4, y1 - bh + 8, x + bw // 2 + 4, y1 - bh + 14], fill=(240, 236, 226, 255))
        x += bw + random.randint(2, 6)
save(r, "rack.png")
e = new(120, 50); d = ImageDraw.Draw(e)                                 # bed
d.rectangle([2, 4, 12, 49], fill=(150, 112, 78, 255)); d.rectangle([10, 26, 117, 42], fill=(150, 112, 78, 255))
d.rectangle([12, 16, 116, 30], fill=(244, 244, 240, 255)); d.rectangle([60, 14, 116, 30], fill=(120, 150, 190, 255))
d.ellipse([14, 8, 40, 22], fill=(250, 250, 248, 255)); d.rectangle([12, 42, 16, 49], fill=(120, 90, 60, 255)); d.rectangle([110, 42, 114, 49], fill=(120, 90, 60, 255))
save(e, "bed.png")
s = new(110, 50); d = ImageDraw.Draw(s)                                 # sofa
c = (128, 134, 140, 255)
d.rounded_rectangle([6, 6, 104, 34], 6, fill=shade(c, 0.85)); d.rounded_rectangle([0, 18, 18, 44], 5, fill=c)
d.rounded_rectangle([92, 18, 109, 44], 5, fill=c); d.rounded_rectangle([14, 26, 96, 42], 4, fill=shade(c, 1.1))
d.line([55, 26, 55, 42], fill=shade(c, 0.8), width=2)
for x in (8, 100): d.rectangle([x, 44, x + 3, 49], fill=(60, 50, 40, 255))
save(s, "sofa.png")
t = new(90, 46); d = ImageDraw.Draw(t)                                  # table with two chairs
wood = (196, 160, 112, 255)
d.rectangle([20, 16, 70, 20], fill=wood); d.rectangle([24, 20, 27, 45], fill=shade(wood, 0.8)); d.rectangle([63, 20, 66, 45], fill=shade(wood, 0.8))
for x0, back in ((2, 2), (74, 84)):
    d.rectangle([x0, 26, x0 + 14, 29], fill=wood); d.rectangle([back, 4, back + 3, 45], fill=shade(wood, 0.85))
    d.rectangle([x0 + (12 if back == 2 else 0), 29, x0 + (14 if back == 2 else 2), 45], fill=shade(wood, 0.8))
d.ellipse([38, 9, 52, 16], fill=(230, 230, 226, 255))
save(t, "table.png")
a = new(80, 110); d = ImageDraw.Draw(a)                                 # wardrobe
oak = (214, 186, 140, 255)
d.rectangle([0, 0, 79, 105], fill=oak); d.line([40, 4, 40, 102], fill=shade(oak, 0.75), width=2)
d.rectangle([0, 0, 79, 4], fill=shade(oak, 1.08)); d.rectangle([34, 46, 36, 60], fill=(90, 90, 90, 255)); d.rectangle([44, 46, 46, 60], fill=(90, 90, 90, 255))
d.rectangle([2, 105, 8, 109], fill=shade(oak, 0.7)); d.rectangle([71, 105, 77, 109], fill=shade(oak, 0.7))
save(a, "wardrobe.png")
x = new(70, 60); d = ImageDraw.Draw(x)                                  # stacked boxes
for bx, by, bw, bh in ((0, 30, 34, 30), (36, 26, 34, 34), (10, 2, 38, 28)):
    c = random.choice([(186, 146, 96), (200, 164, 112)])
    d.rectangle([bx, by, bx + bw - 1, by + bh - 1], fill=c + (255,)); d.line([bx, by + 5, bx + bw - 1, by + 5], fill=shade(c, 0.8))
    d.rectangle([bx + bw // 2 - 3, by + 9, bx + bw // 2 + 3, by + 14], fill=(240, 236, 226, 255))
save(x, "boxes.png")
l = new(40, 60); d = ImageDraw.Draw(l)                                  # hanging ceiling lamp
d.line([10, 0, 10, 44], fill=(60, 60, 64, 255)); d.line([30, 0, 30, 44], fill=(60, 60, 64, 255))
d.rectangle([0, 44, 39, 52], fill=(200, 200, 204, 255)); d.rectangle([2, 52, 37, 58], fill=(255, 250, 220, 255))
save(l, "lamp.png")
cn = new(128, 192); px = cn.load()                                      # the light under a lamp
for yy in range(192):
    half = 6 + yy * 0.32
    for xx in range(128):
        dx = abs(xx - 64)
        if dx < half:
            k = (1 - yy / 192) ** 1.3 * (1 - (dx / half) ** 2)
            px[xx, yy] = (255, 246, 200, int(110 * k))
save(cn, "cone.png")
SIGNS = ["EXCHANGE AND RETURNS", "PICKUP", "CHECKOUTS", "TROLLEYS", "AISLE 630", "BEDROOMS", "BOOKCASES", "LIVING ROOMS", "DINING", "STORAGE"]
for i, txt in enumerate(SIGNS):
    g = new(300, 90); d = ImageDraw.Draw(g)
    d.line([40, 0, 40, 22], fill=(60, 60, 64, 255), width=2); d.line([260, 0, 260, 22], fill=(60, 60, 64, 255), width=2)
    d.rectangle([6, 22, 293, 87], fill=(34, 64, 56, 255)); d.rectangle([10, 26, 289, 83], outline=(236, 236, 230, 255), width=2)
    size = 30
    while True:
        f = ImageFont.truetype(B, size); bb = d.textbbox((0, 0), txt, font=f)
        if bb[2] - bb[0] < 266 or size < 12: break
        size -= 1
    d.text((150 - (bb[2] - bb[0]) / 2 - bb[0], 55 - (bb[3] - bb[1]) / 2 - bb[1]), txt, font=f, fill=(244, 244, 238, 255))
    save(g, "sign%d.png" % (i + 1))
# the night: black everywhere but a soft hole in the middle (what you can still make out in the dark)
nw, nh = 400, 240
n = new(nw, nh); px = n.load()
for yy in range(nh):
    for xx in range(nw):
        r2 = math.hypot((xx - nw / 2) / 1.0, (yy - nh / 2) / 0.8)
        k = min(1, max(0, (r2 - 9) / 18))
        px[xx, yy] = (4, 4, 10, int(255 * (0.30 + 0.70 * k)))
save(n, "night.png")

# ---------------- the staff (faceless, in an original teal-and-charcoal uniform) ----------------
SKIN = (222, 196, 176, 255); SHIRT = (58, 150, 140, 255); PANTS = (62, 62, 70, 255); SHOE = (34, 30, 30, 255)
h = new(40, 48); d = ImageDraw.Draw(h)
d.ellipse([2, 2, 37, 46], fill=SKIN); d.chord([2, 2, 37, 30], 180, 360, fill=(70, 52, 40, 255))
d.ellipse([2, 18, 11, 36], fill=shade(SKIN, 0.9))       # the back of the head a little darker (it faces right): no face at all
save(h, "st_head.png")
o = new(48, 80); d = ImageDraw.Draw(o)
d.rounded_rectangle([2, 4, 45, 79], 8, fill=SHIRT); d.polygon([(16, 4), (24, 14), (32, 4)], fill=shade(SHIRT, 0.8))
d.rectangle([22, 14, 25, 30], fill=shade(SHIRT, 0.85)); d.line([4, 40, 4, 76], fill=shade(SHIRT, 0.85), width=2)
save(o, "st_torso.png")
y = new(48, 28); d = ImageDraw.Draw(y)
d.rounded_rectangle([3, 0, 44, 27], 5, fill=PANTS); d.rectangle([3, 0, 44, 5], fill=(30, 30, 34, 255)); d.rectangle([21, 0, 27, 5], fill=(170, 170, 170, 255))
save(y, "st_hips.png")
u = new(18, 48); d = ImageDraw.Draw(u)
d.rounded_rectangle([3, 16, 14, 47], 5, fill=SKIN); d.rounded_rectangle([0, 0, 17, 22], 6, fill=SHIRT)
save(u, "st_uarm.png")
fa = new(22, 60); d = ImageDraw.Draw(fa)
d.rounded_rectangle([5, 0, 16, 40], 5, fill=SKIN); d.rounded_rectangle([1, 34, 21, 59], 8, fill=shade(SKIN, 0.97))
for k in range(3): d.line([5 + 5 * k, 50, 5 + 5 * k, 59], fill=shade(SKIN, 0.8))
save(fa, "st_farm.png")
th = new(22, 52); d = ImageDraw.Draw(th); d.rounded_rectangle([1, 0, 20, 51], 7, fill=PANTS); save(th, "st_thigh.png")
sh = new(18, 56); d = ImageDraw.Draw(sh); d.rounded_rectangle([1, 0, 16, 55], 6, fill=PANTS); d.line([4, 6, 4, 50], fill=shade(PANTS, 0.85)); save(sh, "st_shin.png")
ft = new(34, 14); d = ImageDraw.Draw(ft); d.rounded_rectangle([0, 0, 33, 13], 5, fill=SHOE); d.rectangle([0, 11, 33, 13], fill=(20, 18, 18, 255)); save(ft, "st_foot.png")
# a dead one lying on the floor (they don't rot)
cp = new(200, 56); d = ImageDraw.Draw(cp)
d.ellipse([168, 14, 199, 44], fill=SKIN); d.chord([180, 14, 199, 44], 270, 90, fill=(70, 52, 40, 255))
d.rounded_rectangle([100, 18, 170, 50], 8, fill=SHIRT); d.rounded_rectangle([72, 22, 104, 48], 5, fill=PANTS)
d.rounded_rectangle([10, 30, 76, 44], 6, fill=PANTS); d.rounded_rectangle([18, 42, 78, 54], 6, fill=shade(PANTS, 0.8))
d.rounded_rectangle([0, 28, 14, 44], 4, fill=SHOE); d.rounded_rectangle([6, 42, 20, 55], 4, fill=SHOE)
d.rounded_rectangle([110, 2, 168, 14], 5, fill=SKIN); d.ellipse([100, 0, 116, 16], fill=shade(SKIN, 0.95))
d.rounded_rectangle([120, 46, 172, 55], 4, fill=shade(SKIN, 0.85))
save(cp, "st_corpse.png")
# speech bubbles (our own wording of what the article says they repeat)
LINES = ["The store is closed now.", "Please leave the building.", "We are closed. Please exit.", "Please make your way out."]
for i, txt in enumerate(LINES):
    f = ImageFont.truetype(B, 22); tmp = ImageDraw.Draw(new(10, 10)); bb = tmp.textbbox((0, 0), txt, font=f)
    W2, H2 = bb[2] - bb[0] + 36, bb[3] - bb[1] + 30
    g = new(W2, H2 + 16); d = ImageDraw.Draw(g)
    d.rounded_rectangle([1, 1, W2 - 2, H2 - 2], 14, fill=(252, 252, 248, 255), outline=(30, 30, 30, 255), width=3)
    d.polygon([(28, H2 - 4), (48, H2 - 4), (30, H2 + 14)], fill=(252, 252, 248, 255), outline=(30, 30, 30, 255))
    d.line([29, H2 - 4, 47, H2 - 4], fill=(252, 252, 248, 255), width=4)
    d.text((18 - bb[0], 15 - bb[1]), txt, font=f, fill=(24, 24, 24, 255))
    save(g, "bubble%d.png" % (i + 1))

# ---------------- button icons ----------------
def icon(name, fn):
    g = new(128, 128); d = ImageDraw.Draw(g)
    d.rounded_rectangle([4, 4, 123, 123], 22, fill=(34, 64, 56, 255), outline=(236, 236, 230, 255), width=5)
    fn(g, d); save(g, os.path.join("buttons", name + ".png"))
def lights(g, d):
    d.line([64, 18, 64, 40], fill=(220, 220, 220, 255), width=4); d.rectangle([30, 40, 98, 52], fill=(220, 220, 224, 255))
    d.polygon([(34, 54), (94, 54), (110, 104), (18, 104)], fill=(255, 236, 150, 160))
    d.ellipse([70, 64, 106, 100], fill=(20, 20, 40, 255)); d.ellipse([80, 60, 116, 96], fill=(34, 64, 56, 255))
def daystaff(g, d):
    d.ellipse([50, 14, 78, 46], fill=SKIN); d.rounded_rectangle([42, 46, 86, 86], 8, fill=SHIRT)
    d.rectangle([46, 86, 62, 116], fill=PANTS); d.rectangle([66, 86, 82, 116], fill=PANTS)
    d.ellipse([90, 14, 116, 40], fill=(255, 220, 80, 255))
    for k in range(8):
        a = k * math.pi / 4; d.line([103 + 16 * math.cos(a), 27 + 16 * math.sin(a), 103 + 21 * math.cos(a), 27 + 21 * math.sin(a)], fill=(255, 220, 80, 255), width=3)
def reset(g, d):
    d.arc([28, 28, 100, 100], 40, 330, fill=(236, 236, 230, 255), width=10); d.polygon([(92, 22), (110, 56), (76, 52)], fill=(236, 236, 230, 255))
icon("lights", lights); icon("daystaff", daystaff); icon("reset", reset)

# ---------------- the save icon: the store at closing time, one of the staff in the aisle ----------------
def ld(n): return Image.open(os.path.join(OUT, n)).convert("RGBA")
ic = Image.new("RGBA", (512, 512), (0, 0, 0, 255))
ic.alpha_composite(ld("wall.png").resize((512, 716)).crop((0, 150, 512, 662)), (0, 0))
for x in (20, 150, 340):
    ic.alpha_composite(ld("bookcase.png").resize((128, 192), Image.NEAREST), (x, 250))
ic.alpha_composite(ld("cone.png").resize((300, 360)), (106, 90))
ic.alpha_composite(ld("lamp.png").resize((100, 150), Image.NEAREST), (206, -30))
# a staff member, too tall, long arms, standing in the light
fig = new(200, 330)
def put(name, size, at, ang=0):
    im = ld(name).resize(size, Image.NEAREST).rotate(ang, expand=True, resample=Image.BICUBIC)
    fig.alpha_composite(im, (int(at[0] - im.width / 2), int(at[1] - im.height / 2)))
put("st_uarm.png", (22, 70), (78, 130), -6); put("st_farm.png", (30, 100), (74, 205), -4)
put("st_thigh.png", (30, 72), (88, 252)); put("st_shin.png", (24, 66), (88, 300))
put("st_hips.png", (66, 34), (100, 224)); put("st_torso.png", (66, 120), (100, 160))
put("st_head.png", (52, 62), (102, 70), 8)
put("st_thigh.png", (30, 72), (112, 252)); put("st_shin.png", (24, 66), (114, 300))
put("st_uarm.png", (22, 70), (126, 130), 10); put("st_farm.png", (32, 104), (132, 206), 14)
ic.alpha_composite(fig, (156, 170))
dark = Image.new("RGBA", (512, 512), (0, 0, 0, 0)); dp = dark.load()
for yy in range(512):
    for xx in range(512):
        r = math.hypot(xx - 256, yy - 300) / 330
        dp[xx, yy] = (0, 0, 8, int(255 * min(0.85, max(0, r - 0.35) * 1.6)))
ic.alpha_composite(dark)
d = ImageDraw.Draw(ic)
f = ImageFont.truetype(B, 70); bb = d.textbbox((0, 0), "SCP-3008", font=f)
d.rectangle([0, 420, 511, 511], fill=(10, 10, 14, 220))
d.text((256 - (bb[2] - bb[0]) / 2 - bb[0], 466 - (bb[3] - bb[1]) / 2 - bb[1]), "SCP-3008", font=f, fill=(240, 236, 226, 255))
ic.save(os.path.join(OUT, "save_icon.png")); print("save_icon.png", ic.size)
