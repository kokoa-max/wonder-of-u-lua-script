"""Outis with his handle and the liquid weapon in his hand. A pose says where his hand is and where the weapon points; the arms are bent by themselves.
Directions in degrees: 0 = down, 90 = the way he looks, 180 = up, 270 = behind him. Places in his pixels from his hip, y down."""
import math, os
import rig, liquid
from PIL import Image
J, rot, add, sub = rig.J, rig.rot, rig.add, rig.sub
HANDLE = Image.open(os.path.join(rig.T, "handle.png")).convert("RGBA"); HANDLE = HANDLE.crop(HANDLE.getbbox())              # the user's picture: 1 picture pixel = 0.5 of his pixels, opening on top, chain on the side of his knuckles
MID, SMALL = (4, 19), 0.5; REACH = MID[1] * SMALL                                    # middle of the tube = his grip; from there to the opening
def to(d): r = math.radians(d); return (math.sin(r), math.cos(r))
def bend(pose, spot, far=False, hand=0):
    """turns shoulder and elbow so that his grip is at spot"""
    p = dict(rig.ZERO); p.update(pose); h = math.radians(hand); v = add(sub(J["wrist"], J["elbow"]), rot(sub(J["grip"], J["wrist"]), h)); L1, L2 = math.hypot(*sub(J["elbow"], J["shoulder"])), math.hypot(*v); off = math.atan2(v[0], v[1]); f = "f" if far else ""; b = 0.5
    for _ in range(12):
        p[f + "arm"] = math.degrees(b); s = rig.solve(p)["arm_far" if far else "arm"][0]; d = sub(spot, s); D = max(abs(L1 - L2) + .5, min(L1 + L2 - .05, math.hypot(*d))); q = math.atan2(d[0], d[1]); b = .5 * b + .5 * (q - math.acos(max(-1, min(1, (L1 * L1 + D * D - L2 * L2) / (2 * L1 * D))))) if _ < 11 else b
    e = (L1 * math.sin(b), L1 * math.cos(b)); c = math.atan2(D * math.sin(q) - e[0], D * math.cos(q) - e[1]) - off
    p[f + "arm"] = math.degrees(b); p[f + "fore"] = math.degrees(c - b); p[f + "hand"] = hand; return p
def mix(a, b, t):
    """a pose between two entries of POSES (t = 0 to 1): the feet stay on the ground, the hands move from place to place"""
    def full(d):
        e = dict(drop=0, front=(0, 0, 0), back=(0, 0, 0), lean=0, look=.85, hand=0, fhand=0); e.update(d)
        if "grip" not in e: e["grip"] = (-2, 26)
        if "on" in e: u = to(e["aim"]); e["other"] = (e["grip"][0] + u[0] * (REACH + e["on"]), e["grip"][1] + u[1] * (REACH + e["on"])); del e["on"]
        if "other" not in e: e["other"] = (-2, 26)
        return e
    a, b, o = full(a), full(b), {}
    for k in ("drop", "lean", "look", "hand", "fhand", "aim"): o[k] = a[k] + (b[k] - a[k]) * t
    for k in ("front", "back", "grip", "other"): o[k] = tuple(u + (v - u) * t for u, v in zip(a[k], b[k]))
    return o
def make(d):
    """d = one entry of POSES -> all angles"""
    l = d.get("lean", 0); spine = dict(waist=-l * .62, belly=-l * .22, chest=-l * .16, head=l * d.get("look", .85))        # lean = degrees he bends forward; his head keeps looking ahead
    p = rig.feet(d["drop"], d["front"], d["back"], **spine) if "front" in d else dict(depth=0 if d.get("far") is None else 5, **spine)
    if "grip" in d: p = bend(p, d["grip"], False, d.get("hand", 0))
    if "on" in d: a = to(d["aim"]); g = d["grip"]; p = bend(p, (g[0] + a[0] * (REACH + d["on"]), g[1] + a[1] * (REACH + d["on"])), True, d.get("fhand", 0))
    elif "other" in d: p = bend(p, d["other"], True, d.get("fhand", 0))
    p["aim"] = d["aim"]; return p
def lay(canvas, im, corner, o, at, z, flip, aim, scale):
    """im into the scene: corner = the picture's corner in weapon coordinates (x along the weapon, 0 = opening), scale = his pixels per picture pixel"""
    (w, a) = o["hand"]; g = add(w, rot(sub(J["grip"], J["wrist"]), a)); d = to(aim); e = (-d[1], d[0]); s = -1 if flip else 1; ox, oy = g[0] + d[0] * REACH, g[1] + d[1] * REACH; X, Y = at[0] + s * ox * z, at[1] + (oy + J["hip"][1] - rig.S["ground"]) * z; k = 1 / (z * scale)
    m = (d[0] * s * k, d[1] * k, -corner[0] / scale - (d[0] * s * X + d[1] * Y) * k, e[0] * s * k, e[1] * k, -corner[1] / scale - (e[0] * s * X + e[1] * Y) * k)
    canvas.alpha_composite(im.transform(canvas.size, Image.AFFINE, m, Image.NEAREST))
LYING = HANDLE.rotate(-90, expand=True)                                             # opening to the right, chain below
CACHE = {}
def picture(n, q, seed=0, flow=0.0):
    key = (n, round(q, 3), seed, round(flow, 2))
    if key not in CACHE: a, o = liquid.form(n, q, seed, None, flow); CACHE[key] = (Image.fromarray(a, "RGBA"), o)
    return CACHE[key]
def show(canvas, pose, at, z, n=0, q=1.0, flip=False, layer="hand", seed=0, flow=0.0, **more):
    """draws him with the handle and, if n, weapon n out of its opening (q = how far it is formed)"""
    aim = pose["aim"]; p = {k: v for k, v in pose.items() if k != "aim"}
    blade = (lambda c, o, a, zz, f: lay(c, *picture(n, q, seed, flow), o, a, zz, f, aim, 1)) if n and q > 0 else None
    def front(c, o, a, zz, f):
        if blade and layer == "hand": blade(c, o, a, zz, f)
        lay(c, LYING, (-HANDLE.height * SMALL, -MID[0] * SMALL), o, a, zz, f, aim, SMALL)
    ex = {"hand": front}
    if blade and layer != "hand": ex[layer] = blade
    return rig.draw(canvas, p, at, z, flip=flip, extra=ex, **more)
POSES = {
    0: dict(aim=45),
    1: dict(drop=7, front=(26, 0, 0), back=(-30, -10, 0), lean=5, grip=(44, -62), aim=150, other=(-24, 16)),
    2: dict(drop=22, front=(46, 0, 0), back=(-58, -26, 0), lean=24, grip=(-50, -20), aim=-78, hand=-6, other=(80, -44)),
    3: dict(drop=26, front=(58, 0, 0), back=(-64, -28, 0), lean=30, grip=(46, -13), aim=92, on=25, hand=14),
    4: dict(drop=0, front=(7, 0, 0), back=(-8, 0, 0), lean=0, grip=(25, -46), aim=181, other=(-13, -1)),
    5: dict(drop=28, front=(66, 0, 0), back=(-62, -28, 0), lean=22, grip=(83, -48), aim=92, hand=20, other=(-50, -10)),
    6: dict(drop=0, front=(12, 0, 0), back=(-10, 0, 0), lean=-3, grip=(20, -45), aim=243, other=(2, 14), layer="head"),
    7: dict(drop=4, front=(20, 0, 0), back=(-24, -5, 0), lean=4, grip=(20, 2), aim=214, other=(-14, 18), layer="head"),
    8: dict(drop=30, front=(48, 6, 5), back=(-74, -50, 0), lean=52, look=.9, grip=(-28, -8), aim=-74, hand=-8, other=(88, 0)),
    9: dict(drop=9, front=(34, 0, 0), back=(-36, -12, 0), lean=-2, grip=(17, -84), aim=233, on=13, layer="head"),
}
