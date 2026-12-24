"""The panel's buttons (round, gold rim, the name in cream, like Verity's) and the save's list icon
(the user's own full picture on a night sky). Usage: python draw_buttons.py <textures dir> <full picture>"""
import os, sys
from PIL import Image, ImageDraw, ImageFont
tex, full = sys.argv[1], sys.argv[2]
BOLD = "/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf"
S = 256
NAMES = {"run": "RUN", "jump": "JUMP", "scream": "SCREAM", "chain": "CHAIN", "sword": "SWORD", "army": "ARMY",
         "stab": "STAB", "flames": "FLAMES", "charge": "CHARGE", "auto": "AUTO"}
for gate, text in NAMES.items():
    im = Image.new("RGBA", (S, S), (0, 0, 0, 0)); d = ImageDraw.Draw(im)
    d.ellipse((8, 8, S - 9, S - 9), fill=(24, 20, 14, 245), outline=(212, 160, 23, 255), width=16)
    d.ellipse((34, 34, S - 35, S - 35), outline=(140, 100, 14, 255), width=2)
    size = 64
    while True:
        f = ImageFont.truetype(BOLD, size); w = d.textlength(text, font=f)
        if w <= 196 or size <= 24: break
        size -= 2
    d.text(((S - w) / 2, S / 2 - size * 0.62), text, font=f, fill=(245, 228, 180, 255), stroke_width=2, stroke_fill=(20, 14, 8, 255))
    im.save(os.path.join(tex, "buttons", gate + ".png"))
# the list icon: the user's picture, enlarged with hard pixels, on a dark sky with a pale moon
pic = Image.open(full).convert("RGBA")
bb = pic.getchannel("A").point(lambda v: 255 if v > 30 else 0).getbbox()
pic = pic.crop(bb)
k = min(220 / pic.width, 220 / pic.height)
pic = pic.resize((max(1, int(pic.width * k)), max(1, int(pic.height * k))), Image.NEAREST)
ic = Image.new("RGBA", (S, S), (0, 0, 0, 255)); d = ImageDraw.Draw(ic)
for y in range(S):
    c = (int(18 + 20 * y / S), int(14 + 10 * y / S), int(30 + 16 * y / S), 255); d.line((0, y, S, y), fill=c)
d.ellipse((150, 18, 226, 94), fill=(236, 228, 200, 255)); d.ellipse((140, 12, 206, 78), fill=(24, 18, 34, 255))
ic.alpha_composite(pic, ((S - pic.width) // 2, S - pic.height - 12))
ic.save(os.path.join(tex, "save_icon.png"))
print("buttons:", list(NAMES), "| icon", ic.size)
