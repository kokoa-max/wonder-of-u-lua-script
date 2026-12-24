"""One picture with all sprites, enlarged and numbered: sprite_list.py <sheets dir> <out.png>"""
import sys, glob, os
from PIL import Image, ImageDraw, ImageFont
D, OUT = sys.argv[1:3]; B = "/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf"; R = B.replace("-Bold", ""); F = lambda p, s: ImageFont.truetype(p, s)
W, PAD = 1800, 24
SEC = [("1 effects", "SHEET 1: EFFECTS", "1 to 4 are mine, 5 and 6 are your blood pictures, 7 has your handle and my blade", 270), ("2 afterimages", "SHEET 2: AFTERIMAGES", "made from your Yoru by my script", 330),
       ("3 buttons", "SHEET 3: BUTTONS", "mine", 200), ("4 body", "SHEET 4: BODY", "cut from your pictures", 200), ("5 clothes", "SHEET 5: CLOTHES", "cut from your pictures", 290)]
o = Image.new("RGB", (W, 6000), (40, 42, 52)); d = ImageDraw.Draw(o); y = PAD
d.text((PAD, y), "YORU: all sprites", font=F(B, 50), fill=(244, 232, 206)); y += 84
for folder, title, who, H in SEC:
    d.rectangle((0, y, W, y + 54), fill=(62, 46, 40)); d.text((PAD, y + 9), title, font=F(B, 30), fill=(246, 234, 208)); w = d.textlength(title, font=F(B, 30)); d.text((PAD + w + 24, y + 15), who, font=F(R, 24), fill=(214, 200, 182)); y += 54 + 22
    x, cells = PAD, []
    for f in sorted(glob.glob(os.path.join(D, "single pictures", folder, "*.png"))):
        im = Image.open(f).convert("RGBA"); full = im.size; im = im.crop(im.getchannel("A").getbbox()); num, name = os.path.basename(f)[:-4].split(" ", 1); most = 560
        k = min(H / im.height, most / im.width); k = max(1, int(k)) if k >= 1 else k
        if folder != "3 buttons": k = min(k, 14 if name == "the blood drop" else 6)
        im = im.resize((max(1, round(im.width * k)), max(1, round(im.height * k))), Image.NEAREST if k >= 1 else Image.LANCZOS)
        t = "%d  %s" % (int(num), name); tw = d.textlength(t, font=F(B, 22)); cells.append((im, t, "box %d x %d" % full, int(max(im.width, tw, 120))))
    rows, row, xx = [], [], PAD
    for c in cells:
        if xx + c[3] > W - PAD and row: rows.append(row); row, xx = [], PAD
        row.append(c); xx += c[3] + 34
    rows.append(row)
    for row in rows:
        h = max(c[0].height for c in row); x = PAD
        for im, t, s, w in row:
            o.paste(im, (x, y + h - im.height), im); d.text((x, y + h + 10), t, font=F(B, 22), fill=(240, 140, 60)); d.text((x, y + h + 38), s, font=F(R, 18), fill=(158, 168, 196)); x += w + 34
        y += h + 84
o = o.crop((0, 0, W, y)); o.save(OUT); print(o.size)
