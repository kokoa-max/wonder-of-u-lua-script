# the new effects for the user: dark background, plain names
import os
from PIL import Image, ImageDraw, ImageFont
D = 'yoru/y3/fx/'; F = ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf', 24)
L = [("arc", "Slash", 1.0), ("line", "Cut", 1.0), ("beam", "Dash and draw", 1.0), ("ring", "Spin", .8), ("web", "Big cuts", .8), ("spark", "Hit", 1.0), ("gore", "Blood", 1.0), ("shards", "Splinters", 1.0)]
o = Image.new('RGBA', (1500, 1120), (26, 28, 44, 255)); d = ImageDraw.Draw(o)
POS = [(30, 50), (330, 60), (330, 330), (900, 60), (900, 560), (60, 640), (380, 700), (560, 600)]
POS = dict(arc=(40, 60), line=(350, 70), beam=(350, 340), ring=(950, 60), web=(950, 590), spark=(40, 700), gore=(380, 760), shards=(640, 620))
for n, t, z in L:
    im = Image.open(D + n + '.png').convert('RGBA'); im = im.resize((round(im.width * z), round(im.height * z)), Image.LANCZOS); x, y = POS[n]; o.alpha_composite(im, (x, y)); d.text((x + im.width / 2, y - 6), t, font=F, fill=(236, 242, 255), anchor='mb')
o.convert('RGB').save('yoru/y3/look/new_effects.png'); print(o.size)
