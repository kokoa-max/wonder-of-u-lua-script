# before and after, the same moments of the step under each other: ba.py <scene> <first> <step> <count> <out> [ppm]
import sys, json, os
SC, FA, ST_, N_, OUT_ = sys.argv[1], int(sys.argv[2]), int(sys.argv[3]), int(sys.argv[4]), sys.argv[5]; PP = float(sys.argv[6]) if len(sys.argv) > 6 else 330; sys.argv = [sys.argv[0], 'none']
src = open('yoru/film_draw.py').read(); exec(src[:src.index('if __name__ == "__main__":')])
W, H = 460, 700; rows = []
for tag in ('before', 'after'):
    F = json.load(open('yoru/film_%s/%s.json' % (tag, SC))); rows.append([picture(F[FA + k * ST_], PP, F[FA + k * ST_]['cx'], .22) for k in range(N_) if FA + k * ST_ < len(F)])
o = Image.new('RGB', (N_ * (W + 4), 2 * (H + 30)), (30, 26, 32)); d = ImageDraw.Draw(o)
for r, L in enumerate(rows):
    d.text((8, r * (H + 30) + 4), ('BEFORE', 'AFTER')[r], font=small, fill=(255, 230, 120))
    for k, im in enumerate(L): o.paste(im, (k * (W + 4), r * (H + 30) + 26))
if o.width > 2400: o = o.resize((2400, round(o.height * 2400 / o.width)), Image.LANCZOS)
o.save(OUT_); print(o.size)
