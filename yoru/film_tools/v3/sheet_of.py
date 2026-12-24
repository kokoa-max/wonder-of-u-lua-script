# a contact sheet of one filmed move: sheet_of.py <scene> <first> <step> <count> <columns> <out> [pixels a metre] [middle x]
import sys, json, os
exec(open('yoru/film_draw.py').read().split('LIST = []')[0])
s, a, st, n, co, out = sys.argv[1], int(sys.argv[2]), int(sys.argv[3]), int(sys.argv[4]), int(sys.argv[5]), sys.argv[6]
F = json.load(open('yoru/film/%s.json' % s)); ppm, cx, low, _ = VIEW[s]; ppm = float(sys.argv[7]) if len(sys.argv) > 7 else ppm; cx = float(sys.argv[8]) if len(sys.argv) > 8 else cx
cw, ch = 1800 // co, int(1800 / co * 9 / 16); o = Image.new('RGB', (co * cw, -(-n // co) * ch), (0, 0, 0))
for k in range(n):
    i = a + k * st
    if i >= len(F): break
    im = picture(F[i], ppm, F[i]["cx"] if cx is None else cx, low).resize((cw - 4, ch - 4), Image.LANCZOS); ImageDraw.Draw(im).text((6, 4), "%d" % i, font=small, fill=(20, 20, 30)); o.paste(im, ((k % co) * cw, (k // co) * ch))
o.save(out); print(s, len(F), 'pictures', o.size)
