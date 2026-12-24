import sys, os
from PIL import Image, ImageDraw, ImageFont
D, OUT = sys.argv[1], sys.argv[2]; N = sys.argv[3].split(','); Z = float(sys.argv[4]) if len(sys.argv) > 4 else 1
F = ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf', 17); T = []
for n in N:
    im = Image.open(os.path.join(D, n + '.png')).convert('RGBA'); im = im.resize((round(im.width * Z), round(im.height * Z)), Image.LANCZOS if Z < 1 else Image.NEAREST)
    t = Image.new('RGBA', (im.width * 2 + 12, im.height + 26), (0, 0, 0, 255))
    for k, bg in enumerate(((176, 190, 205, 255), (30, 30, 44, 255))): p = Image.new('RGBA', im.size, bg); p.alpha_composite(im); t.paste(p, (k * (im.width + 6), 26))
    ImageDraw.Draw(t).text((6, 3), n + '  %d x %d' % (im.width / Z, im.height / Z), font=F, fill=(255, 240, 200)); T.append(t)
W = max(sum(t.width for t in T[i:i + 2]) for i in range(0, len(T), 2)) + 10; H = sum(max(t.height for t in T[i:i + 2]) for i in range(0, len(T), 2)); o = Image.new('RGB', (W, H)); y = 0
for i in range(0, len(T), 2):
    x = 0
    for t in T[i:i + 2]: o.paste(t.convert('RGB'), (x, y)); x += t.width + 10
    y += max(t.height for t in T[i:i + 2])
o.save(OUT); print(o.size)
