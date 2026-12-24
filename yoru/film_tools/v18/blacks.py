# my effect pictures in black on the pale world, as big as the phone would show them: blacks.py <out>
import sys
from PIL import Image, ImageDraw
T = '/home/user/yoru/textures/'; PPM = 100; TX = 1 / 51.1
L = [('spark', 5.0, 5.0), ('gore4', 3.2, 2.6), ('gore3', 2.6, 2.0), ('gore2', 2.0, 1.5), ('gore1', 1.4, 1.0), ('stain1', 1.0, 1.4), ('stain2', .9, 1.4), ('stain3', .9, 1.4), ('stain4', .9, 1.3), ('smoke', 2.6, 1.7),
     ('flow1', 1.2, 1.9), ('flow3', 1.2, 1.9), ('flow5', 1.2, 1.9), ('shards', 2.4, 2.4), ('web', 5, 5), ('ball1', 4, 4), ('ring', 4, 2), ('arc', 1.6, 3.0), ('bars', 1.6, 2.0), ('whirlF1', 5, 1.3)]
o = Image.new('RGB', (1900, 1900), (166, 166, 163)); d = ImageDraw.Draw(o); x = y = h = 0
for n, w, hh in L:
    i = Image.open(T + n + '.png').convert('RGBA'); s = (int(w * PPM), int(hh * PPM)); a = i.getchannel('A').resize(s, Image.LANCZOS)
    if x + s[0] > 1890: x = 0; y += h + 22; h = 0
    o.paste(Image.new('RGB', s, (6, 6, 6)), (x, y + 16), a); d.text((x + 4, y + 2), '%s  %.1f x %.1f m' % (n, w, hh), fill=(190, 20, 20)); x += s[0] + 12; h = max(h, s[1])
o = o.crop((0, 0, 1900, y + h + 20)); o.save(sys.argv[1]); print(o.size)
