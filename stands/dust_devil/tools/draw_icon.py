"""The save's icon: the stand's own pictures put together (head, chest, shoulders, drill) before a spiral."""
import os, sys, math
from PIL import Image, ImageDraw
T = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'textures', ''); K = 5
pic = lambda n: Image.open(T + n + '.png').convert('RGBA')
N = 256; im = Image.new('RGBA', (N, N), (0, 0, 0, 0)); d = ImageDraw.Draw(im)
for y in range(N): k = y / N; d.line((0, y, N, y), fill=(int(38 - 18 * k), int(30 - 14 * k), int(58 - 26 * k), 255))
sp = pic('x_spin').resize((330, 330), Image.NEAREST); im.alpha_composite(sp.crop((37, 47, 37 + 256, 47 + 256)), (0, 0))
def put(name, joint, at, ang=0, k=2.6, dark=1.0):                      # the picture with its joint at a point, turned by ang
    p = pic(name)
    if dark < 1: r, g, b, a = p.split(); p = Image.merge('RGBA', [c.point(lambda v: int(v * dark)) for c in (r, g, b)] + [a])
    p = p.resize((round(p.width * k), round(p.height * k)), Image.NEAREST); jx, jy = joint[0] * k, joint[1] * k; R = 260
    c = Image.new('RGBA', (2 * R, 2 * R), (0, 0, 0, 0)); c.alpha_composite(p, (round(R - jx), round(R - jy))); c = c.rotate(ang, Image.BICUBIC, center=(R, R)); im.paste(Image.alpha_composite(im, _on(c, at, R)), (0, 0))
def _on(c, at, R):
    o = Image.new('RGBA', (N, N), (0, 0, 0, 0)); x, y = round(at[0] - R), round(at[1] - R); q = c.crop((max(0, -x), max(0, -y), max(0, -x) + N, max(0, -y) + N)); o.alpha_composite(q, (max(0, x), max(0, y))); return o
k = 2.7; mid = (92, 236)
put('d_wheel', (18, 18), (146, 160), 0, k, .62); put('d_mid', (16, 25), (mid[0] + 2, mid[1] + 60), 0, k); put('d_head', (34.5, 40), (96, 134), 4, k); put('d_chest', (24.5, 40), mid, -4, k)
put('d_uarm', (12, 7), (72, 170), 46, k); put('d_farm', (15, 7), (126, 224), 152, k); put('d_wheel', (18, 18), (68, 170), 12, k)
m = Image.new('L', (N, N), 0); ImageDraw.Draw(m).rounded_rectangle((3, 3, N - 4, N - 4), 34, fill=255); o = Image.new('RGBA', (N, N), (0, 0, 0, 0)); o.paste(im, (0, 0), m); ImageDraw.Draw(o).rounded_rectangle((3, 3, N - 4, N - 4), 34, outline=(214, 128, 60, 255), width=6); o.save(T + 'save_icon.png'); print('icon drawn')
