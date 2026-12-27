"""Draws Outis large (head, sleeve, glove) and in three poses. usage: python preview.py <out.png>"""
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import rig
from PIL import Image, ImageDraw, ImageFont
F = lambda n: ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf', n)
W, H = 1500, 1640; BG, CARD, INK = (24, 25, 31, 255), (150, 158, 170, 255), (240, 238, 230, 255)
STAND = {}
RUN = rig.feet(20, (40, 8, 7), (-66, -52, 0), waist=30, belly=6, chest=4, head=-26, arm=-50, fore=30, farm=38, ffore=58)
HIT = rig.feet(20, (50, 0, 0), (-58, -26, 0), waist=12, belly=6, chest=6, head=-12, arm=106, fore=4, farm=-54, ffore=30)
o = Image.new('RGBA', (W, H), BG); d = ImageDraw.Draw(o); d.text((22, 14), 'OUTIS', font=F(58), fill=INK)
for n, (mx, my, Z) in enumerate(((63, 43, 13), (59, 73, 13), (61, 135, 13))):       # the middle of each close-up, in the pixels of the user's whole picture
    card = Image.new('RGBA', (480, 520), CARD); rig.draw(card, STAND, (240 + (rig.J['hip'][0] - mx) * Z, 260 + (rig.S['ground'] - my) * Z), Z); o.paste(card, (20 + n * 490, 100))
card = Image.new('RGBA', (1460, 970), CARD); g = ImageDraw.Draw(card); g.rectangle((0, 900, 1460, 970), fill=(104, 110, 120, 255))
for x, p, t in ((170, STAND, 'standing'), (588, RUN, 'running in'), (1148, HIT, 'striking')):
    rig.draw(card, p, (x, 900), 4); g.text((x - g.textlength(t, font=F(30)) / 2, 918), t, font=F(30), fill=(28, 30, 36, 255))
o.paste(card, (20, 640)); o.convert('RGB').save(sys.argv[1]); print(o.size)
