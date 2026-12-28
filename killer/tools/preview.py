"""Draws Outis large (head, sleeve, glove) and in three poses. usage: python preview.py <out.png>"""
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import rig, hold, poses
from PIL import Image, ImageDraw, ImageFont
F = lambda n: ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf', n)
W, H = 1500, 1570; BG, CARD, INK = (24, 25, 31, 255), (150, 158, 170, 255), (240, 238, 230, 255)
STAND = dict(aim=45)
RUN = rig.feet(20, (40, 8, 7), (-66, -52, 0), waist=-30, belly=-6, chest=-4, head=30, arm=-50, fore=30, farm=38, ffore=58); RUN["aim"] = 20
HIT = hold.make(poses.SHOW[1])
o = Image.new('RGBA', (W, H), BG); d = ImageDraw.Draw(o); d.text((22, 14), 'OUTIS', font=F(58), fill=INK)
for n, (mx, my, Z) in enumerate(((63, 43, 13), (59, 73, 13), (61, 135, 13))):       # the middle of each close-up, in the pixels of the user's whole picture
    card = Image.new('RGBA', (480, 520), CARD); hold.show(card, STAND, (240 + (rig.J['hip'][0] - mx) * Z, 260 + (rig.S['ground'] - my) * Z), Z); o.paste(card, (20 + n * 490, 100))
card = Image.new('RGBA', (1460, 900), CARD); g = ImageDraw.Draw(card); g.rectangle((0, 830, 1460, 900), fill=(104, 110, 120, 255))
for x, p, t, n in ((200, STAND, 'standing', 0), (640, RUN, 'running in', 0), (1130, HIT, 'with number 1', 1)):
    hold.show(card, p, (x, 830), 3, n); g.text((x - g.textlength(t, font=F(30)) / 2, 848), t, font=F(30), fill=(28, 30, 36, 255))
o.paste(card, (20, 640)); o.convert('RGB').save(sys.argv[1]); print(o.size)
