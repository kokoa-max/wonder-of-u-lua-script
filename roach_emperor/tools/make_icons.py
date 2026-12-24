"""Draw the 8 button icons (original art): a dark shell-brown tile, a symbol, and the button's name."""
import math, os, sys
from PIL import Image, ImageDraw, ImageFont
tex = sys.argv[1]; out = os.path.join(tex, "buttons")
BOLD = "/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf"
BG, EDGE, INK, HI, ACID = (46, 30, 20, 235), (150, 104, 62, 255), (236, 214, 178, 255), (255, 240, 205, 255), (150, 220, 60, 255)
S = 256

def tile():
    im = Image.new("RGBA", (S, S), (0, 0, 0, 0)); d = ImageDraw.Draw(im)
    d.rounded_rectangle((6, 6, S - 7, S - 7), 40, fill=BG, outline=EDGE, width=8)
    return im, d

def label(d, text):
    size = 40
    while True:
        f = ImageFont.truetype(BOLD, size)
        w = d.textlength(text, font=f)
        if w <= S - 40 or size <= 18: break
        size -= 2
    d.text(((S - w) / 2, 186 - size / 2), text, font=f, fill=INK, stroke_width=3, stroke_fill=(20, 12, 8, 255))

def roach(im, cx, cy, L, ang=0):
    r = Image.open(os.path.join(tex, "roach.png")).convert("RGBA")
    k = L / r.width
    r = r.resize((max(1, int(r.width * k)), max(1, int(r.height * k))), Image.NEAREST).rotate(ang, expand=True, resample=Image.NEAREST)
    im.alpha_composite(r, (int(cx - r.width / 2), int(cy - r.height / 2)))

def icon_transform(im, d):          # a cocoon swirl with a burst
    for i in range(3):
        d.arc((70 + i * 14, 34 + i * 12, 186 - i * 14, 160 - i * 12), 200 + i * 40, 520 + i * 40, fill=HI, width=9)
    for a in range(0, 360, 45):
        r = math.radians(a); d.line((128 + 70 * math.cos(r), 97 + 62 * math.sin(r), 128 + 86 * math.cos(r), 97 + 76 * math.sin(r)), fill=EDGE, width=7)
def icon_swarm(im, d):
    for (x, y, a) in ((88, 70, 20), (160, 64, -25), (124, 112, 5), (70, 128, 40), (178, 122, -10)):
        roach(im, x, y, 64, a)
def icon_stab(im, d):               # a long claw striking down-right
    d.line((54, 46, 186, 128), fill=INK, width=16)
    d.polygon(((186, 128), (150, 100), (214, 150)), fill=HI)
    d.polygon(((176, 112), (206, 104), (198, 140)), fill=HI)
    d.ellipse((40, 32, 70, 62), fill=EDGE)
def icon_spit(im, d):               # acid drops
    for (x, y, s) in ((96, 92, 34), (150, 64, 22), (162, 120, 18), (120, 140, 12)):
        d.ellipse((x - s, y - s * 0.7, x + s, y + s * 1.1), fill=ACID)
        d.polygon(((x - s * 0.7, y - s * 0.3), (x + s * 0.7, y - s * 0.3), (x - s * 0.6, y - s * 1.9)), fill=ACID)
def icon_miasma(im, d):             # a brown cloud
    for (x, y, r) in ((90, 104, 38), (134, 82, 46), (176, 108, 34), (122, 120, 40)):
        d.ellipse((x - r, y - r, x + r, y + r), fill=(120, 86, 56, 255))
    for (x, y, r) in ((118, 76, 18), (160, 96, 12)):
        d.ellipse((x - r, y - r, x + r, y + r), fill=(160, 122, 84, 255))
def icon_auto(im, d):               # eye of the emperor: always watching
    d.ellipse((50, 58, 206, 136), outline=INK, width=10)
    d.ellipse((104, 72, 152, 122), fill=ACID); d.ellipse((120, 86, 136, 108), fill=(20, 12, 8, 255))
def icon_turn(im, d):               # two arrows, left and right
    d.line((60, 80, 196, 80), fill=INK, width=12); d.polygon(((206, 80), (176, 58), (176, 102)), fill=INK)
    d.line((60, 126, 196, 126), fill=EDGE, width=12); d.polygon(((50, 126), (80, 104), (80, 148)), fill=EDGE)

def icon_jump(im, d):               # a thick arrow springing up from two dust puffs
    d.polygon(((128, 34), (182, 92), (148, 92), (148, 140), (108, 140), (108, 92), (74, 92)), fill=INK)
    for cx in (84, 172):
        d.ellipse((cx - 26, 132, cx + 26, 160), fill=EDGE)
ICONS = [("transform", "TRANSFORM", icon_transform), ("swarm", "SWARM", icon_swarm), ("stab", "STAB", icon_stab),
         ("spit", "SPIT", icon_spit), ("miasma", "MIASMA", icon_miasma), ("auto", "AUTO", icon_auto), ("turn", "TURN", icon_turn),
         ("jump", "JUMP", icon_jump)]
sheet = Image.new("RGBA", (S * len(ICONS), S), (90, 90, 90, 255))
for i, (gate, name, draw) in enumerate(ICONS):
    im, d = tile(); draw(im, d); label(ImageDraw.Draw(im), name)
    im.save(os.path.join(out, gate + ".png")); sheet.alpha_composite(im, (i * S, 0))
sheet.save(sys.argv[2]); print("icons", [g for g, _, _ in ICONS])
