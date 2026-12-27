"""Draws the three proposals for his head on his own body: large, and in three poses. usage: python preview_heads.py <out.png>"""
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import rig
from PIL import Image, ImageDraw, ImageFont
F = lambda n: ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf', n)
W, H = 1500, 1700; BG, CARD, INK, DIM = (24, 25, 31, 255), (150, 158, 170, 255), (240, 238, 230, 255), (168, 172, 184, 255)
LOOK = [dict(head='head1'), dict(head='head2', chest='chest_dark'), dict(head='head3', chest='chest_dark')]
STAND = {}
RUN = rig.feet(20, (40, 8, 7), (-66, -52, 0), waist=30, belly=6, chest=4, head=-26, arm=-50, fore=30, farm=38, ffore=58)
HIT = rig.feet(20, (50, 0, 0), (-58, -26, 0), waist=12, belly=6, chest=6, head=-12, arm=106, fore=4, farm=-54, ffore=30)
o = Image.new('RGBA', (W, H), BG); d = ImageDraw.Draw(o)
for n in range(3):
    x = 20 + n * 490; Z = 12; card = Image.new('RGBA', (480, 560), CARD); rig.draw(card, STAND, (240 - 6 * Z // 2, 30 + (rig.S['ground'] - 18) * Z), Z, look=LOOK[n]); o.paste(card, (x, 90))
    d.text((x + 16, 20), ('1  THE HAT', '2  THE MASK', '3  THE CLOTH')[n], font=F(44), fill=INK)
card = Image.new('RGBA', (1460, 990), CARD); g = ImageDraw.Draw(card); g.rectangle((0, 920, 1460, 990), fill=(104, 110, 120, 255))
rig.draw(card, STAND, (170, 920), 4, look=LOOK[0]); rig.draw(card, RUN, (588, 920), 4, look=LOOK[1]); rig.draw(card, HIT, (1148, 920), 4, look=LOOK[2])
for x, t in ((170, 'standing'), (588, "running in"), (1148, "striking")): g.text((x - g.textlength(t, font=F(30)) / 2, 938), t, font=F(30), fill=(28, 30, 36, 255))
o.paste(card, (20, 680))
o.convert('RGB').save(sys.argv[1]); print(o.size)
