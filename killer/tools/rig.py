# the killer as a jointed figure, drawn the way the game draws it (whole pictures, turned). pose = angles in degrees, + = towards the way he looks
import json, math, os
from PIL import Image
HOME = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..'); T = os.path.join(HOME, 'textures', ''); S = json.load(open(os.path.join(HOME, 'shapes.json'))); P = S['parts']; J = S['joint']; BIG = 2
IMG = {k: Image.open(T + k + '.png').convert('RGBA') for k in P}
def rot(v, a): c, s = math.cos(a), math.sin(a); return (v[0] * c + v[1] * s, -v[0] * s + v[1] * c)      # + a turns what hangs down towards +x (forward)
def add(a, b): return (a[0] + b[0], a[1] + b[1])
def sub(a, b): return (a[0] - b[0], a[1] - b[1])
ZERO = dict(depth=0, x=0, y=0, waist=0, belly=0, chest=0, head=0, arm=0, fore=0, hand=0, farm=0, ffore=0, fhand=0, thigh=0, shin=0, foot=0, fthigh=0, fshin=0, ffoot=0)
FREE = dict(fore=6, back=4, up=5)      # how far the shoulder slides on the chest, in his pixels: forward when he reaches out, back when he swings back, up when he lifts the arm. 0 = nailed to the chest
def shoulder(rel):
    """rel = angle of the arm against the chest (0 = it hangs down). Nothing moves while the arm hangs, so standing he looks exactly like the drawing"""
    s = math.sin(rel); return (s * (FREE['fore'] if s > 0 else FREE['back']), -FREE['up'] * (1 - math.cos(rel)) / 2 * (1 if s > 0 else .5))
def solve(pose):
    """gives for every part: where its own joint is (picture pixels, y down) and its angle"""
    p = dict(ZERO); p.update(pose); r = math.radians; o = {}
    hip = (p['x'], p['y'])
    a = r(p['waist']); o['waist'] = (hip, a); up = lambda f, t, base, ang: add(base, rot(sub(J[t], J[f]), ang))
    belly = up('hip', 'belly', hip, a); a2 = a + r(p['belly']); o['belly'] = (belly, a2)
    chest = up('belly', 'chest', belly, a2); a3 = a2 + r(p['chest']); o['chest'] = (chest, a3)
    neck = up('chest', 'neck', chest, a3); o['head'] = (neck, a3 + r(p['head']))
    sh = up('chest', 'shoulder', chest, a3)
    for f, s in (('', ''), ('f', '_far')):
        b = r(p[f + 'arm']) if f + 'arm' in p else 0; b = r(p['arm' if not f else 'farm']); s0 = add(sh, rot(add(shoulder(b - a3), (p['depth'] if f else 0, 0)), a3))
        o['arm' + s] = (s0, b); el = up('shoulder', 'elbow', s0, b); b2 = b + r(p[f + 'fore']); o['fore' + s] = (el, b2); wr = up('elbow', 'wrist', el, b2); o['hand' + s] = (wr, b2 + r(p[f + 'hand']))
        c = r(p[f + 'thigh']); o['thigh' + s] = (hip, c); kn = up('hip', 'knee', hip, c); c2 = c + r(p[f + 'shin']); o['shin' + s] = (kn, c2); an = up('knee', 'ankle', kn, c2); o['foot' + s] = (an, r(p[f + 'foot']))
    return o
ORDER = ['hand_far', 'fore_far', 'arm_far', 'foot_far', 'shin_far', 'thigh_far', 'foot', 'shin', 'thigh', 'waist', 'belly', 'head', 'chest', 'hand', 'fore', 'arm']
def ground(pose):
    """the same pose with his hip so high that the lower one of both feet stands on the ground"""
    p = dict(pose); p['y'] = 0; o = solve(p); low = max(o[f][0][1] + (6 * abs(math.sin(o[f][1])) if o[f][1] < 0 else 16 * abs(math.sin(o[f][1]))) for f in ('foot', 'foot_far')); p['y'] = (J['ankle'][1] - J['hip'][1]) - low + pose.get('y', 0); return p
def feet(drop, front, back, **rest):
    """a pose with both feet where they shall stand: drop = how far his hip sinks, front/back = (steps to the side, angle of the shoe, how high over the ground), in his pixels"""
    p = dict(depth=5); p.update(rest); p['y'] = drop; L = lambda a, b: math.hypot(J[b][0] - J[a][0], J[b][1] - J[a][1]); T = lambda a, b: math.atan2(J[b][0] - J[a][0], J[b][1] - J[a][1])
    l1, l2 = L('hip', 'knee'), L('knee', 'ankle')
    for f, (dx, ang, up) in (('', front), ('f', back)):
        r = math.radians(ang); low = max(rot(v, r)[1] for v in ((22, 10), (-6, 10))); x, y = J['ankle'][0] - J['hip'][0] + dx, J['ankle'][1] - J['hip'][1] - drop - (low - 10) - up
        D = min(math.hypot(x, y), l1 + l2 - .01); q = math.atan2(x, y); a = q + math.acos(max(-1, min(1, (l1 * l1 + D * D - l2 * l2) / (2 * l1 * D)))); kx, ky = l1 * math.sin(a), l1 * math.cos(a)
        b = math.atan2(D * math.sin(q) - kx, D * math.cos(q) - ky); t = a - T('hip', 'knee'); p[f + 'thigh'] = math.degrees(t); p[f + 'shin'] = math.degrees(b - T('knee', 'ankle') - t); p[f + 'foot'] = ang
    return p
def draw(canvas, pose, at, z, flip=False, order=ORDER, extra=None, tint=None, alpha=1.0, look=None):
    """at = where the middle of his soles stands on the canvas (when his hip is at its usual height); z = canvas pixels for one of his pixels"""
    o = solve(pose); stand = J['hip'][1] - S['ground']
    for n in order:
        if extra and n in extra: extra[n](canvas, o, at, z, flip)
        if n not in o: continue
        (jx, jy), a = o[n]; n = (look or {}).get(n, n); q = P[n]; im = IMG[n]; s = -1 if flip else 1
        # canvas -> picture
        ox, oy = at[0] + s * jx * z, at[1] + (jy + stand) * z; c, sn = math.cos(a), math.sin(a); k = BIG / z; px, py = (q['at'][0]) * BIG, (q['at'][1]) * BIG
        m = (c * k * s, -sn * k, px - c * k * s * ox + sn * k * oy, sn * k * s, c * k, py - sn * k * s * ox - c * k * oy)
        t = im.transform(canvas.size, Image.AFFINE, m, Image.NEAREST)
        if alpha < 1: t.putalpha(t.getchannel('A').point(lambda v: int(v * alpha)))
        canvas.alpha_composite(t)
    return o
