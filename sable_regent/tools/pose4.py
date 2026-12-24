# the centaur put together in four poses, to judge the figure before any code is written. Pixels, y up, the ground is 0
import sys, math, os
from PIL import Image, ImageDraw, ImageFont
T = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'textures', ''); Z = 3
P = {'head': ((20.5, 49), (20, 10)), 'chest': ((22, 46), (22, 8)), 'hips': ((21, 21), (21, 5)), 'pad': ((22, 21), (22, 30)), 'uarm': ((13, 8), (13, 33)), 'farm': ((14, 8), (15, 43)), 'sword': ((19, 140), (19, 3)), 'cloak1': ((13, 2), (13, 108)), 'cloak2': ((14, 2), (14, 108)),
     'cloak3': ((12, 2), (12, 108)), 'fur': ((29, 19), (29, 4)), 'barrel': ((78, 48), (122, 48)), 'fup': ((18, 9), (17.5, 50)), 'flow': ((14.5, 7), (15.5, 61)), 'hup': ((22, 9), (22.5, 52)), 'hlow': ((14.5, 7), (15.5, 61)), 'tail': ((33, 7), (12, 88))}
FRONT, BACK, SEAT, TAIL = (122, 48), (34, 42), (121, 15), (12, 26); HIGH = 93                                      # leg joints, the torso's seat and the tail on the barrel's picture; how high its middle is
im = {k: Image.open(T + 'r_' + k + '.png').convert('RGBA') for k in P}
def rot(x, y, a): c, s = math.cos(math.radians(a)), math.sin(math.radians(a)); return x * c - y * s, x * s + y * c
def draw(o, k, X, Y, a, shade=1.0):
    q = im[k]; (ax, ay), _ = P[k]; q = q.resize((q.width * Z, q.height * Z), Image.NEAREST)
    if shade != 1: r, g, b, al = q.split(); q = Image.merge('RGBA', [c.point(lambda v: int(v * shade)) for c in (r, g, b)] + [al])
    dx, dy = rot(im[k].width / 2 - ax, ay - im[k].height / 2, a); q = q.rotate(a, Image.BICUBIC, expand=True); x, y = int(OX + (X + dx) * Z - q.width / 2), int(OY - (Y + dy) * Z - q.height / 2); o.alpha_composite(q, (max(0, x), max(0, y)), (max(0, -x), max(0, -y)))
def tip(k, X, Y, a, b=None): (ax, ay), t = P[k]; t = b or t; dx, dy = rot(t[0] - ax, ay - t[1], a); return X + dx, Y + dy
def ln(k): (ax, ay), (bx, by) = P[k]; return math.hypot(bx - ax, by - ay)
def hang(k, x0, y0, x1, y1): (ax, ay), (bx, by) = P[k]; return math.degrees(math.atan2(x1 - x0, -(y1 - y0)) - math.atan2(bx - ax, by - ay))
def figure(o, p):
    pi_, bob = p.get('pitch', 0), p.get('bob', 0); bx, by = 0, HIGH + bob
    if pi_: qx, qy = tip('barrel', bx, by, 0, BACK); r = rot(bx - qx, by - qy, pi_); bx, by = qx + r[0], qy + r[1]
    B = lambda pt: tip('barrel', bx, by, pi_, pt)
    def leg(up, low, j, h, bend, sh):
        jx, jy = B(j); L1, L2 = ln(up), ln(low); dx, dy = h[0] - jx, h[1] - jy; d = min(math.hypot(dx, dy), L1 + L2 - .01); base = math.atan2(dy, dx); A = math.acos(max(-1, min(1, (L1 * L1 + d * d - L2 * L2) / (2 * L1 * d))))
        ks = [(jx + L1 * math.cos(base + q), jy + L1 * math.sin(base + q)) for q in (A, -A)]; kx, ky = max(ks, key=lambda k: k[0] * bend); fx, fy = jx + d * math.cos(base), jy + d * math.sin(base); draw(o, low, kx, ky, hang(low, kx, ky, fx, fy), sh); draw(o, up, jx, jy, hang(up, jx, jy, kx, ky), sh)
    lean = p.get('lean', 0) + pi_ * .45; hp, ch, hd = (v + lean for v in p['trunk']); hx, hy = B(SEAT); wx, wy = tip('hips', hx, hy, hp); nx, ny = tip('chest', wx, wy, ch); sx, sy = tip('chest', wx, wy, ch, (21, 16)); c, g = p['cloak'], p['hoof']
    def arm(a, b, sh, hold=None):
        ex, ey = tip('uarm', sx, sy, a); fx, fy = tip('farm', ex, ey, a + b)
        if hold is not None: draw(o, 'sword', fx, fy, hold)
        draw(o, 'uarm', sx, sy, a, sh); draw(o, 'farm', ex, ey, a + b, sh)
    kx, ky = tip('chest', wx, wy, ch, (12, 13)); draw(o, 'cloak3', kx - 3, ky, c[2], .6); draw(o, 'tail', *B(TAIL), p['tail'] + pi_ * .4); leg('hup', 'hlow', (BACK[0] + 7, BACK[1]), g[3], -1, .5); leg('fup', 'flow', (FRONT[0] + 7, FRONT[1]), g[1], 1, .5); arm(*p['armB'], .52)
    draw(o, 'barrel', bx, by, pi_); leg('hup', 'hlow', BACK, g[2], -1, 1); leg('fup', 'flow', FRONT, g[0], 1, 1); draw(o, 'chest', wx, wy, ch); draw(o, 'hips', hx, hy, hp)
    draw(o, 'cloak2', kx, ky, c[1], .86); draw(o, 'cloak1', kx + 6, ky, c[0]); draw(o, 'head', nx, ny, hd); draw(o, 'fur', *tip('chest', wx, wy, ch, (20, 13)), ch - 4); arm(*p['armF'], 1, p['sword']); draw(o, 'pad', sx, sy, ch + (p['armF'][0] - ch) * .3)
POSES = {'He waits, his sword planted': dict(trunk=(0, 0, 0), armF=(34, 34), armB=(42, 30), hoof=((46, 0), (56, 0), (-52, 0), (-36, 0)), sword=180, cloak=(-24, -33, -42), tail=-6),
         'He walks': dict(trunk=(-3, -5, 1), armF=(10, 116), armB=(-14, 34), hoof=((64, 0), (34, 14), (-66, 0), (-22, 9)), sword=44, cloak=(-36, -45, -54), tail=-20, bob=-2),
         'HEAVY VERDICT, lifted': dict(trunk=(6, 12, -4), armF=(150, 34), armB=(142, 44), hoof=((70, 26), (54, 0), (-54, 0), (-34, 0)), sword=40, cloak=(-20, -29, -38), tail=-12),
         'FINAL JUDGEMENT, he rears up': dict(trunk=(-8, -2, -8), pitch=36, armF=(158, 18), armB=(150, 26), hoof=((74, 104), (96, 84), (-52, 0), (-30, 0)), sword=16, cloak=(-30, -40, -50), tail=-26)}
if __name__ == '__main__':
    W, H = 900, 1000; O = Image.new('RGB', (W * 2, H * 2)); f = ImageFont.truetype('/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf', 26); OX, OY = 400, 930
    for i, (n, p) in enumerate(POSES.items()):
        o = Image.new('RGBA', (W, H), (120, 117, 115, 255)); d = ImageDraw.Draw(o); d.rectangle((0, OY, W, H), fill=(96, 92, 88, 255)); figure(o, p); ImageDraw.Draw(o).text((18, 14), n, font=f, fill=(238, 238, 240, 255)); O.paste(o.convert('RGB'), (W * (i % 2), H * (i // 2)))
    O.save(sys.argv[1])
