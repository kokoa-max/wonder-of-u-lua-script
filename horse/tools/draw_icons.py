"""Button icons and the save icon for the horse (the save icon uses the horse picture you sent).
Usage: python draw_icons.py <textures dir> <your horse picture>"""
import os, sys, math
from PIL import Image, ImageDraw, ImageFont
OUT, PHOTO = sys.argv[1], sys.argv[2]
B = "/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf"
BG, FG = (92, 58, 34, 255), (246, 232, 206, 255)
def icon(name, text, fn):
    g = Image.new("RGBA", (128, 128), (0, 0, 0, 0)); d = ImageDraw.Draw(g)
    d.rounded_rectangle([4, 4, 123, 123], 22, fill=BG, outline=FG, width=5)
    fn(d)
    f = ImageFont.truetype(B, 17); bb = d.textbbox((0, 0), text, font=f)
    d.text((64 - (bb[2] - bb[0]) / 2 - bb[0], 104 - (bb[3] - bb[1]) / 2 - bb[1]), text, font=f, fill=FG)
    g.save(os.path.join(OUT, "buttons", name + ".png"))
icon("mount", "MOUNT", lambda d: (d.ellipse([50, 18, 78, 46], fill=FG), d.rectangle([56, 46, 72, 72], fill=FG),
     d.arc([30, 56, 98, 96], 200, 340, fill=FG, width=6)))
icon("jump", "JUMP", lambda d: (d.arc([24, 30, 104, 110], 200, 340, fill=FG, width=6), d.polygon([(92, 40), (106, 62), (82, 60)], fill=FG),
     d.rectangle([56, 70, 72, 88], fill=(200, 160, 110, 255))))
icon("gallop", "GALLOP", lambda d: [d.polygon([(24 + 26 * i, 30), (46 + 26 * i, 56), (24 + 26 * i, 82)], fill=FG) for i in range(3)])
icon("kick", "KICK", lambda d: (d.line([40, 40, 70, 60, 104, 40], fill=FG, width=8), d.rectangle([96, 30, 112, 48], fill=FG),
     d.line([18, 60, 36, 60], fill=FG, width=4), d.line([14, 74, 34, 70], fill=FG, width=4)))
icon("rear", "REAR", lambda d: (d.line([46, 86, 62, 40, 82, 22], fill=FG, width=10), d.line([62, 52, 88, 58], fill=FG, width=6),
     d.line([66, 40, 92, 36], fill=FG, width=6), d.rectangle([30, 84, 98, 90], fill=FG)))
icon("reset", "RESET", lambda d: (d.arc([34, 18, 94, 78], 40, 330, fill=FG, width=9), d.polygon([(86, 14), (102, 44), (72, 40)], fill=FG)))
# the save icon: your horse on a field
ph = Image.open(PHOTO).convert("RGBA"); ph = ph.crop(ph.getbbox())
ic = Image.new("RGBA", (512, 512), (150, 196, 232, 255)); d = ImageDraw.Draw(ic)
for y in range(512): d.line([0, y, 511, y], fill=(150 + y // 10, 196 + y // 20, 232, 255))
d.rectangle([0, 360, 511, 511], fill=(112, 160, 80, 255)); d.rectangle([0, 356, 511, 364], fill=(96, 140, 66, 255))
w = 440; h = int(ph.height * w / ph.width)
ic.alpha_composite(ph.resize((w, h), Image.LANCZOS), (36, 380 - h))
d.rectangle([0, 430, 511, 511], fill=(40, 26, 16, 220))
f = ImageFont.truetype(B, 66); bb = d.textbbox((0, 0), "HORSE", font=f)
d.text((256 - (bb[2] - bb[0]) / 2 - bb[0], 470 - (bb[3] - bb[1]) / 2 - bb[1]), "HORSE", font=f, fill=FG)
ic.save(os.path.join(OUT, "save_icon.png")); print("icons done")
