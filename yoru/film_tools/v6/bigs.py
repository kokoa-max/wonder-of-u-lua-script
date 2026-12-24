# big pictures of a film: bigs.py <scene> <out> <columns> <width of one> <picture>...
import sys, json, os
exec(open('yoru/film_draw.py').read().split('LIST = []')[0])
s, out, co, cw = sys.argv[1], sys.argv[2], int(sys.argv[3]), int(sys.argv[4]); L = [int(i) for i in sys.argv[5:]]
if os.environ.get('WIDE'): W, H = 1606, 720                  # (as wide as the user's phone: 2410 x 1080)
F = json.load(open('yoru/film/%s.json' % s)); ppm, cx, low, _ = VIEW[s]; ch = cw * H // W
o = Image.new('RGB', (co * cw, -(-len(L) // co) * ch), (90, 20, 20))
for k, i in enumerate(L):
    fr = F[min(i, len(F) - 1)]; im = picture(fr, fr["z"], fr["cx"], fr["low"]).resize((cw - 4, ch - 4), Image.LANCZOS)
    ImageDraw.Draw(im).text((8, 6), "%d" % i, font=small, fill=(255, 90, 90)); o.paste(im, ((k % co) * cw, (k // co) * ch))
o.save(out); print(o.size)
