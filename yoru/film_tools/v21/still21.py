# the small preview of version 21: four moments of one loss of health. still21.py <out>
import sys, json
exec(open('yoru/film_draw.py').read().split('LIST = []')[0])
from PIL import ImageFont
B = '/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf'; big, mid, sm = (ImageFont.truetype(B, s) for s in (34, 22, 16))
F = json.load(open('yoru/film/n_stand2.json')); CW, CH, PPM = 430, 560, 250
C = [(40, "he stands"), (43, "-20: he turns red..."), (46, "...and coughs blood"), (57, "he just goes on")]
o = Image.new('RGB', (4 * CW + 5 * 8, CH + 8 + 118), (17, 16, 22)); d = ImageDraw.Draw(o)
d.text((14, 12), "Yoru's second form: 1000 health, he loses 20 every 3 seconds", font=big, fill=(255, 214, 120)); d.text((14, 58), "It never stops him or breaks off an attack. (Drawn in my test world, not in the game.)", font=mid, fill=(196, 198, 212))
for k, (n, t) in enumerate(C):
    f = dict(F[n]); f['cap'] = ''; me = [q[1] for q in f['s'] if q[0] in ('body', 'run', 'hurt')][0]
    im = picture(f, PPM, me + .18, .20).convert('RGB'); x0 = (W - CW) // 2; im = im.crop((x0, H - CH, x0 + CW, H)); e = ImageDraw.Draw(im); w = e.textlength(t, font=mid)
    e.rounded_rectangle((8, 8, 8 + w + 20, 42), 8, fill=(20, 18, 28)); e.text((18, 12), t, font=mid, fill=(255, 255, 255)); o.paste(im, (8 + k * (CW + 8), 100))
o.save(sys.argv[1]); print(o.size)
