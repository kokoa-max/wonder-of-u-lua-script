"""One picture with Outis holding each of the nine liquid weapons. usage: python sheet_weapons.py <out.png>"""
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import hold, poses, weapons, clip_weapons as C
from PIL import Image, ImageDraw, ImageFont
Z, W, H, FL = 2, 344, 318, 12; AT = {1: 142, 2: 172, 3: 92, 4: 162, 5: 102, 6: 264, 7: 186, 8: 180, 9: 198}; NAME = {1: "HAND AXE", 2: "BROAD BLADE", 3: "LANCE", 4: "NEEDLE SWORD", 5: "RAPIER", 6: "GREATSWORD", 7: "SCYTHE", 8: "STRAIGHT SWORD", 9: "LONGSWORD"}
F = ImageFont.truetype("/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf", 26); gap = 8; o = Image.new("RGB", (3 * (W * Z + gap) + gap, 3 * (H * Z + gap) + gap), (24, 25, 31))
for n in range(1, 10):
    g = Image.new("RGBA", (W * Z, H * Z), C.BG); d = ImageDraw.Draw(g); d.rectangle((0, (H - FL) * Z, W * Z, H * Z), fill=C.GROUND); D = poses.SHOW[n]
    hold.show(g, hold.make(D), (AT[n] * Z, (H - FL) * Z), Z, n, 1, layer=D.get("layer", "hand"))
    q = C.digit(n, 3); q = q.resize((q.width * 2, q.height * 2), 0); g.alpha_composite(q, (14, H * Z - q.height - 34)); d.text((22 + q.width, H * Z - 66), NAME[n], font=F, fill=(255, 255, 255), stroke_width=3, stroke_fill=(30, 31, 38))
    k = n - 1; o.paste(g.convert("RGB"), (gap + k % 3 * (W * Z + gap), gap + k // 3 * (H * Z + gap)))
o.save(sys.argv[1]); print(o.size)
