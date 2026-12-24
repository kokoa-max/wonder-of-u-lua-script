# the user's picture beside my whirl (front and back together, a dark block where his legs are), on dark red, grey and night
import sys
from PIL import Image, ImageDraw
P = '/tmp/claude-0/s/411227670288/scratchpad/yoru/p15/whirl/'; T = sys.argv[1]
L = {n: Image.open(T + '/whirl%s.png' % n).convert('RGBA') for n in ('F1', 'B1', 'F2', 'B2')}; w, h = L['F1'].size; Z = 3
ref = Image.open('/home/user/yoru/your_pictures/ex_37963_blue_whirl.jpg').convert('RGB').crop((0, 460, 1000, 665)); ref = ref.resize((w * Z, ref.height * w * Z // ref.width), Image.LANCZOS)
rows = [ref]
for k, bg in (('1', (84, 30, 44)), ('2', (125, 123, 118)), ('1', (46, 46, 70))):
    im = Image.new('RGBA', (w * Z, h * Z), bg + (255,)); big = lambda i: i.resize((w * Z, h * Z), Image.BILINEAR)
    im.alpha_composite(big(L['B' + k])); d = ImageDraw.Draw(im); m = w * Z // 2; d.rectangle([m - 55, 0, m + 55, h * Z - 100], fill=(20, 18, 34, 255)); im.alpha_composite(big(L['F' + k])); rows.append(im.convert('RGB'))
o = Image.new('RGB', (w * Z, sum(r.height + 6 for r in rows))); y = 0
for r in rows: o.paste(r, (0, y)); y += r.height + 6
o.save(P + sys.argv[2]); print(o.size)
