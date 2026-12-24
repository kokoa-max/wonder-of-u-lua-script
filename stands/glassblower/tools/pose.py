# puts the drawn parts together in a few poses, to judge the figure before any code is written
import sys, math
from PIL import Image
T = '/home/user/stands/glassblower/textures/'
Z = 3                                                            # screen pixels a picture pixel
P = { # part: joint a, joint b (in its picture)
 'head': ((34.5, 40), (34, 10)), 'chest': ((24.5, 40), (25, 6)), 'mid': ((16, 25), (16, 3)), 'hips': ((19, 16), (19, 4)),
 'uarm': ((12, 7), (13, 33)), 'farm': ((15, 7), (15, 56)), 'thigh': ((14, 8), (15, 45)), 'shin': ((13, 9), (13, 51)), 'boot': ((13.5, 4), (13.5, 22)), 'wheel': ((18, 18), (18, 30)),
 'strip1': ((8.5, 1), (8.5, 55)), 'strip2': ((8, 1), (8, 55)), 'strip3': ((7, 1), (7, 55))}
im = {k: Image.open(T + 'g_' + {'wheel': 'round'}.get(k, k) + '.png').convert('RGBA') for k in P}
def rot(x, y, a): c, s = math.cos(math.radians(a)), math.sin(math.radians(a)); return x * c - y * s, x * s + y * c
def draw(o, k, X, Y, a, shade=1.0, kx=1.0):
    """picture k with its joint a at (X, Y) (picture pixels, y up), turned a degrees counter-clockwise"""
    q = im[k]; (ax, ay), _ = P[k]; q = q.resize((round(q.width * Z * kx), q.height * Z), Image.NEAREST)
    if shade != 1: r, g, b, al = q.split(); q = Image.merge('RGBA', [c.point(lambda v: int(v * shade)) for c in (r, g, b)] + [al])
    cx, cy = (im[k].width / 2 - ax) * kx, (ay - im[k].height / 2); dx, dy = rot(cx, cy, a); q = q.rotate(a, Image.BICUBIC, expand=True)
    o.alpha_composite(q, (int(ox + (X + dx) * Z - q.width / 2), int(oy - (Y + dy) * Z - q.height / 2)))
def tip(k, X, Y, a, b=None):
    (ax, ay), t = P[k]; t = b or t; dx, dy = rot(t[0] - ax, ay - t[1], a); return X + dx, Y + dy
def figure(o, p):
    """angles: 0 = as drawn; limbs hang down at 0, + = swings forward (counter-clockwise when it faces right)"""
    hx, hy = p.get('at', (0, 0)); hp, md, ch, hd = p['hips'], p['mid'], p['chest'], p['head']
    wx, wy = tip('hips', hx, hy, hp); mx, my = tip('mid', wx, wy, md); nx, ny = tip('chest', mx, my, ch)
    sF = tip('chest', mx, my, ch, (15, 14)); sB = tip('chest', mx, my, ch, (36, 12)); hF = tip('hips', hx, hy, hp, (14.5, 20)); hB = tip('hips', hx, hy, hp, (24.5, 18))
    def leg(j, a, b, f, sh):
        kx, ky = tip('thigh', *j, a); fx, fy = tip('shin', kx, ky, a + b); draw(o, 'shin', kx, ky, a + b, sh); draw(o, 'thigh', *j, a, sh); draw(o, 'boot', fx, fy, f, sh)
    def arm(j, a, b, sh, w=None):
        ex, ey = tip('uarm', *j, a); draw(o, 'uarm', *j, a, sh); draw(o, 'farm', ex, ey, a + b, sh)
        if w is not None: draw(o, 'wheel', j[0], j[1], w, sh)
    s = p.get('strips', (-6, -14, 6)); bx = tip('hips', hx, hy, hp, (8, 6)); b2 = tip('hips', hx, hy, hp, (11, 6)); b3 = tip('hips', hx, hy, hp, (31, 6))
    arm(sB, *p['armB'], .62, p.get('w', 0) + 20); leg(hB, *p['legB'], .62)
    draw(o, 'strip2', *bx, s[1], .8)
    draw(o, 'hips', hx, hy, hp) if False else None
    draw(o, 'mid', wx, wy, md); leg(hF, *p['legF'], 1); draw(o, 'hips', hx, hy, hp); draw(o, 'strip1', *b2, s[0]); draw(o, 'strip3', *b3, s[2])
    draw(o, 'head', nx, ny, hd); draw(o, 'chest', mx, my, ch)
    arm(sF, *p['armF'], 1, p.get('w', 0))
POSES = {
 'float': dict(hips=0, mid=-3, chest=-6, head=-2, armF=(-14, 42), armB=(22, 50), legF=(16, -40, -34), legB=(38, -72, -46), strips=(-16, -26, -8)),
 'fists up': dict(hips=-4, mid=-8, chest=-14, head=-4, armF=(34, 96), armB=(66, 70), legF=(-16, -26, -10), legB=(44, -58, -6), strips=(-24, -34, -14)),
 'big punch': dict(hips=-10, mid=-18, chest=-28, head=-12, armF=(96, -4), armB=(-40, 100), legF=(-36, -30, -40), legB=(62, -70, -10), strips=(-44, -58, -34)),
}
if __name__ == '__main__':
    W, H = 620, 800; O = Image.new('RGBA', (W * 3, H), (120, 117, 115, 255))
    for i, (n, p) in enumerate(POSES.items()):
        o = Image.new('RGBA', (W, H), (0, 0, 0, 0)); ox, oy = 280, 460; figure(o, p); O.alpha_composite(o, (W * i, 0))
    O.convert('RGB').save(sys.argv[1] if len(sys.argv) > 1 else '/tmp/claude-0/s/411227670288/scratchpad/spin/pose1.png')
