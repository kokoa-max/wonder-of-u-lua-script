"""Writes the finished weapons as single pictures: cut out, transparent, one pixel of the file = one pixel of his body.
Each weapon lies flat, the end he holds on the left. The empty gap is where his handle sits.
usage: python export_weapons.py <folder> <overview.png> [numbers, for example 1,2,3]"""
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import liquid, weapons
from PIL import Image, ImageDraw, ImageFont
OUT, ALL = sys.argv[1], sys.argv[2]; IDS = [int(v) for v in sys.argv[3].split(",")] if len(sys.argv) > 3 else range(1, 10)
os.makedirs(OUT, exist_ok=True); Z = 3; F = ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf", 24); f = ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf", 19)
H = Image.open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "textures", "handle.png")).convert("RGBA").rotate(-90, expand=True); H = H.crop(H.getbbox())      # his handle is drawn twice as fine as he is
R = []
for n in IDS:
    a, (x0, y0) = liquid.form(n, 1); im = Image.fromarray(a); b = im.getbbox(); im = im.crop(b); x0 += b[0]; y0 += b[1]; im.save(os.path.join(OUT, "%d %s.png" % (n, weapons.NAMES[n])))
    o = Image.new("RGBA", (im.width * 2, im.height * 2 + 24), (0, 0, 0, 0)); o.alpha_composite(H, (int(-x0 * 2) - H.width, int(-y0 * 2) - 5 + 12)); o.alpha_composite(im.resize((im.width * 2, im.height * 2), Image.NEAREST), (0, 12)); R.append((n, im, o.resize((o.width * Z // 2, o.height * Z // 2), Image.NEAREST) if Z % 2 == 0 else o.resize((o.width * 2, o.height * 2), Image.NEAREST)))
W = max(o.width for _, _, o in R) + 60; S = Image.new("RGB", (W, sum(o.height + 44 for _, _, o in R) + 20), (150, 153, 162)); d = ImageDraw.Draw(S); y = 14
for n, im, o in R:
    d.text((24, y), "%d  %s" % (n, weapons.NAMES[n]), font=F, fill=(18, 18, 22)); w = d.textlength("%d  %s" % (n, weapons.NAMES[n]), font=F); d.text((24 + w + 18, y + 5), "%d x %d pixels" % im.size, font=f, fill=(52, 54, 62)); S.paste(o, (30, y + 34), o); y += o.height + 44
S.save(ALL); print(S.size, [(n, im.size) for n, im, _ in R])
