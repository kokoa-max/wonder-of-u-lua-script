# the killer as a jointed figure, drawn the way the game draws it (whole pictures, turned). pose = angles in degrees, + = towards the way he looks
import json, math, os
from PIL import Image
HOME = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..'); T = os.path.join(HOME, 'textures', ''); S = json.load(open(os.path.join(HOME, 'shapes.json'))); P = S['parts']; J = S['joint']; BIG = 2
# palm = his far hand when it is open. A pose with open = 1 shows it in place of the closed one; open = -1: turned over, the thumb on the other side
def fine(q): return q.get('fine', BIG)              # so many pixels of its picture are one of his pixels
IMG = {k: Image.open(T + k + '.png').convert('RGBA') for k in P}
def rot(v, a): c, s = math.cos(a), math.sin(a); return (v[0] * c + v[1] * s, -v[0] * s + v[1] * c)      # + a turns what hangs down towards +x (forward)
def add(a, b): return (a[0] + b[0], a[1] + b[1])
def sub(a, b): return (a[0] - b[0], a[1] - b[1])
ZERO = dict(fshort=0, nshort=0, over=0, behind=0, depth=0, x=0, y=0, waist=0, belly=0, chest=0, head=0, arm=0, fore=0, hand=0, farm=0, ffore=0, fhand=0, thigh=0, shin=0, foot=0, fthigh=0, fshin=0, ffoot=0)
FREE = dict(fore=6, back=4, up=5)      # how far the shoulder slides on the chest, in his pixels: forward when he reaches out, back when he swings back, up when he lifts the arm. 0 = nailed to the chest
def shoulder(rel):
    """rel = angle of the arm against the chest (0 = it hangs down). Nothing moves while the arm hangs, so standing he looks exactly like the drawing"""
    s = math.sin(rel); return (s * (FREE['fore'] if s > 0 else FREE['back']), -FREE['up'] * (1 - math.cos(rel)) / 2 * (1 if s > 0 else .5))
BENT = 24      # degrees: from here on a bend gets its sharp corner (below that the fillers inside the joint are enough)
def corner(P, a1, a2, side, edge, most):
    """the sharp corner of a bent joint: the outer edges of both pieces run on until they meet. a1, a2 = angles of the upper and the lower piece, side = 1: outside is in front (knee), -1: behind (elbow).
    gives the tip, the angle of the piece of cloth and its half width and height, or nothing while the joint is nearly straight"""
    b = (a1 - a2) * side
    if b > math.pi: side = -side; a2 -= side * 2 * math.pi; b = (a1 - a2) * side      # bent so far that the outside is on the other side now
    if b < math.radians(BENT): return None
    n = lambda a: (side * math.cos(a), -side * math.sin(a)); t = lambda a: (math.sin(a), math.cos(a)); h1, h2 = edge; n1, n2, t1, t2 = n(a1), n(a2), t(a1), t(a2)
    k = (h2 - h1 * math.cos(b)) / math.sin(b); m = (h1 * n1[0] + k * t1[0], h1 * n1[1] + k * t1[1]); d = math.hypot(*m); q = min(1, most / d); m = (m[0] * q, m[1] * q)
    A, B = (h1 * n1[0], h1 * n1[1]), (h2 * n2[0], h2 * n2[1]); unit = lambda v: (v[0] / max(1e-6, math.hypot(*v)), v[1] / max(1e-6, math.hypot(*v)))
    u1 = unit(sub(A, m)) if k > .2 else (-t1[0], -t1[1]); u2 = unit(sub(B, m)); ax = unit(add(u1, u2)); c = max(.05, u1[0] * ax[0] + u1[1] * ax[1]); g = math.sqrt(max(0, 1 - c * c)) / c
    H = -(m[0] * ax[0] + m[1] * ax[1]) + 1; H = min(H, 16 * c); return (add(P, m), math.atan2(ax[0], ax[1]), H * g, H)
# THREE MORE VIEWS OF HIM for his attacks, his trunk is one piece then (tools/views.py). view = 2: half turned to the camera, -2: half turned away from it, -1: from behind.
# Where his neck and both shoulders are (from his hip, y down). round = 1: turned over, his chest points away from his target. The roots of both legs lie close together under the hem. swap = 1: the weapon is in his far hand
VIEW = {2: dict(trunk='turned', neck=(3, -63), near=(-18, -50), far=(16, -50)), -2: dict(trunk='half', neck=(3, -64), near=(5, -50), far=(-16, -50)), -1: dict(trunk='rear', neck=(1, -64), near=(18, -50), far=(-16, -50))}; ROOT = (1.5, -8)
TRUNKS = [v['trunk'] for v in VIEW.values()]
PAD = .30           # so far (radians) his shoulder pads turn with the arm: a square shoulder stays square
SLIDE = (2, 3)      # so far his shoulders give way: to the side the arm points to, and up
SWAP = {'pad': 'pad_far', 'pad_far': 'pad', 'arm': 'arm_far', 'fore': 'fore_far', 'hand': 'hand_far', 'elbow': 'elbow_far', 'arm_far': 'arm', 'fore_far': 'fore', 'hand_far': 'hand', 'elbow_far': 'elbow'}
def viewed(p):
    """solve() for these two views. arm = the arm with the weapon (his far one with swap = 1), farm = the other one"""
    r = math.radians; o = {}; V = VIEW[p['view']]; m = -1 if p.get('round') else 1; hip = (p['x'], p['y']); a = r(p['waist'] + p['belly'] + p['chest']); on = lambda v, dx=0, dy=0: add(hip, rot((v[0] * m + dx, v[1] + dy), a)); o[V['trunk']] = (hip, a); o['head'] = (on(V['neck']), a + r(p['head'])); ar = r(p['waist'])
    for f, s in (('', ''), ('f', '_far')):
        b = r(p['arm' if not f else 'farm']); rel = b - a; s0 = on(V['far' if bool(f) != bool(p.get('swap')) else 'near'], SLIDE[0] * math.sin(rel), -SLIDE[1] * (1 - math.cos(rel)) / 2)
        o['arm' + s] = (s0, b); turn_ = (rel + math.pi) % (2 * math.pi) - math.pi
        if abs(turn_) < 1.9: o['pad' + s] = (s0, a + max(-PAD, min(PAD, turn_ * .22)))      # over his head the arm comes straight out of the corner of the jacket
        el = add(s0, rot(sub(J['elbow'], J['shoulder']), b)); b2 = b + r(p[f + 'fore']); o['fore' + s] = (el, b2); q_ = 1 - p['fshort' if f else 'nshort']; v_ = sub(J['wrist'], J['elbow']); wr = add(el, rot((v_[0] * q_, v_[1] * q_), b2)); o['hand' + s] = (wr, b2 + r(p[f + 'hand']))
        c = r(p[f + 'thigh']); root = add(hip, rot((legx(p, f), ROOT[1]), ar)); o['thigh' + s] = (root, c); kn = add(root, rot(sub(J['knee'], J['leg']), c)); c2 = c + r(p[f + 'shin']); o['shin' + s] = (kn, c2); an = add(kn, rot(sub(J['ankle'], J['knee']), c2)); o['foot' + s] = (an, r(p[f + 'foot']))
        for name, j, one, two, way in (('elbow', el, b, b2, -1), ('knee', kn, c, c2, 1)):
            z = corner(j, one, two, way, P[name + s]['edge'], P[name + s]['most'])
            if z: o[name + s] = z
    return o
def legx(p, f):
    """the root of his near leg lies ahead, that of the far one behind; the other way round when his near leg is the rear one (toe = 1)"""
    return ROOT[0] * (-1 if f else 1) * (-1 if p.get('toe') else 1)
def solve(pose):
    """gives for every part: where its own joint is (picture pixels, y down) and its angle"""
    p = dict(ZERO); p.update(pose); r = math.radians; o = {}
    if p.get('view'): return viewed(p)
    hip = (p['x'], p['y'])
    a = r(p['waist']); o['waist'] = (hip, a); up = lambda f, t, base, ang: add(base, rot(sub(J[t], J[f]), ang))
    belly = up('hip', 'belly', hip, a); a2 = a + r(p['belly']); o['belly'] = (belly, a2)
    chest = up('belly', 'chest', belly, a2); a3 = a2 + r(p['chest']); o['chest'] = (chest, a3)
    neck = up('chest', 'neck', chest, a3); o['head'] = (neck, a3 + r(p['head']))
    sh = up('chest', 'shoulder', chest, a3)
    for f, s in (('', ''), ('f', '_far')):
        b = r(p[f + 'arm']) if f + 'arm' in p else 0; b = r(p['arm' if not f else 'farm']); s0 = add(sh, rot(add(shoulder(b - a3), (p['depth'] if f else 0, 0)), a3))
        o['arm' + s] = (s0, b); el = up('shoulder', 'elbow', s0, b); b2 = b + r(p[f + 'fore']); o['fore' + s] = (el, b2); q_ = 1 - p['fshort' if f else 'nshort']; v_ = sub(J['wrist'], J['elbow']); wr = add(el, rot((v_[0] * q_, v_[1] * q_), b2)); o['hand' + s] = (wr, b2 + r(p[f + 'hand']))
        c = r(p[f + 'thigh']); root = up('hip', 'leg', hip, a); o['thigh' + s] = (root, c); kn = up('leg', 'knee', root, c); c2 = c + r(p[f + 'shin']); o['shin' + s] = (kn, c2); an = up('knee', 'ankle', kn, c2); o['foot' + s] = (an, r(p[f + 'foot']))
        for name, j, one, two, way in (('elbow', el, b, b2, -1), ('knee', kn, c, c2, 1)):
            z = corner(j, one, two, way, P[name + s]['edge'], P[name + s]['most'])
            if z: o[name + s] = z
    return o
ORDER = ['hand_far', 'elbow_far', 'fore_far', 'arm_far', 'foot_far', 'knee_far', 'shin_far', 'thigh_far', 'foot', 'knee', 'shin', 'thigh', 'waist', 'belly', 'head', 'chest', 'hand', 'elbow', 'fore', 'arm']
OVER = ['arm_far', 'foot_far', 'knee_far', 'shin_far', 'thigh_far', 'foot', 'knee', 'shin', 'thigh', 'waist', 'belly', 'head', 'chest', 'hand_far', 'elbow_far', 'fore_far', 'hand', 'elbow', 'fore', 'arm']      # poses with over = 1: forearm and hand of the far side are in front of his chest and face
def layers(pose):
    """which piece lies in front of which. pocket = 1: his near hand is in his pocket, so it lies behind his trousers"""
    o = list(OVER if pose.get('over') else ORDER)
    if pose.get('view'):
        trunk = VIEW[pose['view']]['trunk']; one, two = ['hand', 'elbow', 'fore', 'arm'], ['hand_far', 'elbow_far', 'fore_far', 'arm_far']; near, far = (two, one) if pose.get('swap') else (one, two); legs = [n for n in o if n.split('_')[0] in ('foot', 'knee', 'shin', 'thigh')]
        a, b = ('pad_far', 'pad') if not pose.get('swap') else ('pad', 'pad_far'); behind = pose['view'] == -2      # half turned away from us his far shoulder is behind his back
        o = far[3:] + ([a] if behind else []) + legs if pose.get('over') else far + ([a] if behind else []) + legs; o += [trunk] if pose.get('nape') else ['head', trunk]; o += ([] if behind else [a]) + [b]
        if pose.get('over'): o += far[:3]      # over = 1: the forearm and the hand of his far arm lie in front of his chest
        return o + near + (['head'] if pose.get('nape') else [])      # nape = 1: he looks away from us, his hair lies over his collar
    if pose.get('pocket'): o.remove('hand'); o.insert(o.index('foot'), 'hand')
    if pose.get('reach'): o.remove('arm'); o.insert(o.index('hand'), 'arm')      # reach = 1: he reaches to his breast pocket, so hand and forearm lie in front of his upper arm
    if pose.get('nohead'): o.remove('head')
    return o
def ground(pose):
    """the same pose with his hip so high that the lower one of both feet stands on the ground"""
    p = dict(pose); p['y'] = 0; o = solve(p); low = max(o[f][0][1] + (6 * abs(math.sin(o[f][1])) if o[f][1] < 0 else 16 * abs(math.sin(o[f][1]))) for f in ('foot', 'foot_far')); p['y'] = (J['ankle'][1] - J['hip'][1]) - low + pose.get('y', 0); return p
def feet(drop, front, back, **rest):
    """a pose with both feet where they shall stand: drop = how far his hip sinks, front/back = (steps to the side, angle of the shoe, how high over the ground), in his pixels"""
    p = dict(depth=5); p.update(rest); p['y'] = drop; L = lambda a, b: math.hypot(J[b][0] - J[a][0], J[b][1] - J[a][1]); T = lambda a, b: math.atan2(J[b][0] - J[a][0], J[b][1] - J[a][1])
    l1, l2 = L('leg', 'knee'), L('knee', 'ankle'); whole = L('leg', 'ankle')
    for f, (dx, ang, up) in (('', front), ('f', back)):
        root = rot((legx(p, f), ROOT[1]) if p.get('view') else sub(J['leg'], J['hip']), math.radians(p.get('waist', 0)))
        r = math.radians(ang); low = max(rot(v, r)[1] for v in ((22, 10), (-6, 10))); x, y = J['ankle'][0] - J['hip'][0] + dx - root[0], J['ankle'][1] - J['hip'][1] - drop - (low - 10) - up - root[1]
        D = min(math.hypot(x, y), l1 + l2 - .01); q = math.atan2(x, y)
        if D > whole - 1.5: p[f + 'thigh'] = math.degrees(q - T('leg', 'ankle')); p[f + 'shin'] = 0; p[f + 'foot'] = ang; continue      # nearly stretched: then the leg is exactly the straight one of the picture (the foot moves by a pixel at most)
        a = q + math.acos(max(-1, min(1, (l1 * l1 + D * D - l2 * l2) / (2 * l1 * D)))); kx, ky = l1 * math.sin(a), l1 * math.cos(a)
        b = math.atan2(D * math.sin(q) - kx, D * math.cos(q) - ky); t = a - T('leg', 'knee'); p[f + 'thigh'] = math.degrees(t); p[f + 'shin'] = math.degrees(b - T('knee', 'ankle') - t); p[f + 'foot'] = ang
    return p
def draw(canvas, pose, at, z, flip=False, order=None, extra=None, tint=None, alpha=1.0, look=None):
    """at = where the middle of his soles stands on the canvas (when his hip is at its usual height); z = canvas pixels for one of his pixels"""
    o = solve(pose); stand = J['hip'][1] - S['ground']; order = order or layers(pose)
    for n in order:
        if extra and n in extra: extra[n](canvas, o, at, z, flip)
        if n not in o: continue
        if len(o[n]) == 4:                                           # a sharp corner: the triangle is stretched to the size it needs
            pic = SWAP.get(n, n) if pose.get('swap') else n; (jx, jy), a, wide, high = o[n]; q = P[pic]; im = IMG[pic]; s = -1 if flip else 1; X, Y = at[0] + s * jx * z, at[1] + (jy + stand) * z; c, sn = math.cos(a), math.sin(a); kx, ky = BIG * q['tri'][0] / (2 * wide * z), BIG * q['tri'][1] / (high * z); px, py = q['at'][0] * BIG, q['at'][1] * BIG
            t = im.transform(canvas.size, Image.AFFINE, (c * kx * s, -sn * kx, px - c * kx * s * X + sn * kx * Y, sn * ky * s, c * ky, py - sn * ky * s * X - c * ky * Y), Image.NEAREST)
            if alpha < 1: t.putalpha(t.getchannel('A').point(lambda v: int(v * alpha)))
            canvas.alpha_composite(t); continue
        (jx, jy), a = o[n]; own = n; n = SWAP.get(n, n) if pose.get('swap') else n; n = (look or {}).get(n, n); n = 'palm' if own == 'hand_far' and pose.get('open') or own == 'hand' and pose.get('nopen') else n
        if n == 'chest' and pose.get('inside'): n = 'chest_in'                                          # inside = 1: the golden handle is in his breast pocket
        if n == 'head' and pose.get('nape'): n = 'nape'
        elif n == 'head' and flip != bool(pose.get('behind')): n = 'head_m'                              # he looks to the left: the other side of his face
        q = P[n]; im = IMG[n]; s = -1 if flip else 1
        # canvas -> picture
        ox, oy = at[0] + s * jx * z, at[1] + (jy + stand) * z; c, sn = math.cos(a), math.sin(a); b_ = fine(q); k = b_ / z; px, py = (q['at'][0]) * b_, (q['at'][1]) * b_
        m = (c * k * s, -sn * k, px - c * k * s * ox + sn * k * oy, sn * k * s, c * k, py - sn * k * s * ox - c * k * oy)
        if own == 'foot_far' and pose.get('toes') or own == 'foot' and pose.get('toe'): m = (-m[0], -m[1], 2 * px - m[2], m[3], m[4], m[5])      # toes = 1: his rear shoe points backwards
        if own in ('pad', 'pad_far') and jx * math.cos(o[VIEW[pose['view']]['trunk']][1]) < o['head'][0][0] - 0: m = (-m[0], -m[1], 2 * px - m[2], m[3], m[4], m[5])      # the seam is on the side of his neck
        if own in TRUNKS and pose.get('round'): m = (-m[0], -m[1], 2 * px - m[2], m[3], m[4], m[5])
        if own == 'head' and pose.get('behind'): m = (-m[0], -m[1], 2 * px - m[2], m[3], m[4], m[5])      # behind = 1: he looks back over his shoulder (the same head, turned round on his neck)
        if own in ('fore', 'fore_far') and pose.get('fshort' if own != 'fore' else 'nshort'): q_ = 1 / (1 - pose['fshort' if own != 'fore' else 'nshort']); m = m[:3] + (m[3] * q_, m[4] * q_, py + (m[5] - py) * q_)      # fshort = 0.5: his far forearm points half towards us, so it is seen only half as long
        if n == 'palm' and pose['open' if own == 'hand_far' else 'nopen'] < 0: m = (-m[0], -m[1], 2 * px - m[2], m[3], m[4], m[5])
        t = im.transform(canvas.size, Image.AFFINE, m, Image.NEAREST)
        if n == 'palm' and own == 'hand_far' and not pose.get('over') and not pose.get('swap'): r_, g_, b_, a_ = t.split(); t = Image.merge('RGBA', [c_.point(lambda v: int(v * .86)) for c_ in (r_, g_, b_)] + [a_])      # behind him it is a little darker, like his whole far arm
        if alpha < 1: t.putalpha(t.getchannel('A').point(lambda v: int(v * alpha)))
        canvas.alpha_composite(t)
    return o
