"""Outis with his handle and the weapon in his hand. A pose says where his hand is and where the weapon points; the arms are bent by themselves.
Directions in degrees: 0 = down, 90 = the way he looks, 180 = up, 270 = behind him. Places in his pixels from his hip, y down."""
import math, os
import rig, weapons, views
views.add()                                                                         # his trunk from the front and from behind
from PIL import Image
J, rot, add, sub = rig.J, rig.rot, rig.add, rig.sub
HANDLE = Image.open(os.path.join(rig.T, "handle.png")).convert("RGBA"); HANDLE = HANDLE.crop(HANDLE.getbbox())              # the user's picture: 1 picture pixel = 0.5 of his pixels, opening on top, chain on the side of his knuckles
MID, SMALL = (4, 19), 0.5; REACH = MID[1] * SMALL                                    # middle of the tube = his grip; from there to the opening
def to(d): r = math.radians(d); return (math.sin(r), math.cos(r))
def bend(pose, spot, far=False, hand=0):
    """turns shoulder and elbow so that his grip is at spot (from his hip, wherever that is: it sinks when he spreads his legs)"""
    p = dict(rig.ZERO); p.update(pose); h = math.radians(hand); v = add(sub(J["wrist"], J["elbow"]), rot(sub(J["grip"], J["wrist"]), h)); L1, L2 = math.hypot(*sub(J["elbow"], J["shoulder"])), math.hypot(*v); off = math.atan2(v[0], v[1]); f = "f" if far else ""; b = 0.5; spot = (spot[0] + p["x"], spot[1] + p["y"])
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
def free(d):
    """his far hand is open when it has nothing to do: not on the weapon, not in his pocket, no fist (1; -1 = the thumb on the other side; 0 = closed)"""
    return d.get("open", 1 if "other" in d and not "both" in d and not ("on" in d or "pic" in d or d.get("fist") or tuple(d["other"]) == (6, 13)) else 0)
def make(d):
    """d = one entry of POSES -> all angles"""
    l = d.get("lean", 0); spine = dict(waist=-l * .62, belly=-l * .22, chest=-l * .16, head=l * d.get("look", .85) + d.get("nod", 0))        # lean = degrees he bends forward; his head keeps looking ahead
    seen = {k: d[k] for k in ("view", "round", "swap", "toes", "toe", "nape") if d.get(k)}; p = rig.feet(d["drop"], d["front"], d["back"], **spine, **seen) if "front" in d else dict(depth=0 if d.get("far") is None else 5, **spine, **seen)
    if "grip" in d: p = bend(p, d["grip"], False, d.get("hand", 0))
    if "on" in d: a = to(d["aim"]); g = d["grip"]; p = bend(p, (g[0] + a[0] * (REACH + d["on"]), g[1] + a[1] * (REACH + d["on"])), True, d.get("fhand", 0))
    elif "other" in d: p = bend(p, d["other"], True, d.get("fhand", 0))
    if "farm" in d: p["farm"], p["ffore"], p["fhand"], p["fshort"] = d["farm"]        # his far arm given as angles: upper arm, forearm, hand, and how much shorter the forearm is seen
    if "fshort" in d: p["fshort"] = d["fshort"]
    if "narm" in d: p["arm"], p["fore"], p["hand"], p["nshort"] = d["narm"]           # the same for his near arm
    if "both" in d: a = to(d["aim"]); (w, r) = rig.solve(p)["hand"]; g = add(w, rot(sub(J["grip"], J["wrist"]), r)); p = bend(p, (g[0] - p.get("x", 0) - a[0] * d["both"], g[1] - p.get("y", 0) - a[1] * d["both"]), True, d.get("fhand", 0))      # both hands on the handle: the other one so far behind the first
    for k in ("aim", "turn", "over", "behind", "open", "pocket", "nohead", "inside", "nopen", "reach", "left"): p[k] = d.get(k, 0)      # left = 1: the handle is in his far hand. inside = 1: the handle is in his breast pocket, not in his hand. nopen = 1: his near hand is open too
    p["open"] = free(d)
    return p
def lay(canvas, im, corner, o, at, z, flip, aim, scale, turn=0, which="hand", slide=0):
    """im into the scene: corner = the picture's corner in weapon coordinates (x along the weapon, 0 = opening), scale = his pixels per picture pixel"""
    (w, a) = o[which]; g = add(w, rot(sub(J["grip"], J["wrist"]), a)); d = to(aim); e = (d[1], -d[0]) if turn else (-d[1], d[0]); s = -1 if flip else 1; ox, oy = g[0] + d[0] * (REACH + slide), g[1] + d[1] * (REACH + slide); X, Y = at[0] + s * ox * z, at[1] + (oy + J["hip"][1] - rig.S["ground"]) * z; k = 1 / (z * scale)
    m = (d[0] * s * k, d[1] * k, -corner[0] / scale - (d[0] * s * X + d[1] * Y) * k, e[0] * s * k, e[1] * k, -corner[1] / scale - (e[0] * s * X + e[1] * Y) * k)
    canvas.alpha_composite(im.transform(canvas.size, Image.AFFINE, m, Image.NEAREST))
def fingers(canvas, o, at, z, flip, which="hand"):
    """his back hand holds the golden handle: his fingers and his thumb once more ("grip"), now over the handle that lies in the hollow of that hand"""
    (jx, jy), a = o[which]; q = rig.P["grip"]; b = rig.fine(q); k = b / z; s = -1 if flip else 1; c, sn = math.cos(a), math.sin(a); X, Y = at[0] + s * jx * z, at[1] + (jy + J["hip"][1] - rig.S["ground"]) * z; px, py = q["at"][0] * b, q["at"][1] * b
    canvas.alpha_composite(rig.IMG["grip"].transform(canvas.size, Image.AFFINE, (c * k * s, -sn * k, px - c * k * s * X + sn * k * Y, sn * k * s, c * k, py - sn * k * s * X - c * k * Y), Image.NEAREST))
LYING = HANDLE.rotate(-90, expand=True)                                             # opening to the right, chain below
CACHE = {}
def picture(n):
    if n not in CACHE: CACHE[n] = weapons.finished(n)
    return CACHE[n]
def show(canvas, pose, at, z, n=0, flip=False, layer="hand", **more):
    """draws him with the handle and, if n, weapon n out of its opening"""
    aim, turn = pose["aim"], pose.get("turn", 0); p = {k: v for k, v in pose.items() if k not in ("aim", "turn")}
    blade = (lambda c, o, a, zz, f: lay(c, *picture(n)[:2], o, a, zz, f, aim, 1 / picture(n)[2], turn)) if n else None
    def front(c, o, a, zz, f):
        if blade and layer == "hand": blade(c, o, a, zz, f)
        if pose.get("inside"): return
        lay(c, LYING, (-HANDLE.height * SMALL, -MID[0] * SMALL), o, a, zz, f, aim, SMALL, turn, held, pose.get("slide", 0))      # (slide: so far he has pushed it up out of his hand to look at it)
        if pose.get("swap") or pose.get("left"): fingers(c, o, a, zz, f, held)
    held = "hand_far" if pose.get("left") else "hand"
    ex = {"fore" if pose.get("pocket") else "hand": front}      # (the hand in his pocket: the handle sticks out of it, in front of his trousers)
    if pose.get("swap") or pose.get("left"): row = rig.layers(p); ex = {row[row.index("fore_far" if pose.get("left") else "fore") + 1]: front}      # (in his back hand it lies in front of that hand and of its sleeve)
    if pose.get("swap") and layer == "hand": layer = next(k for k in rig.layers(p) if k in ["head", "hand_far"] + rig.TRUNKS)      # (in his far hand: the weapon lies behind his trunk, in front of his legs)
    if blade and layer != "hand": ex[layer] = blade
    return rig.draw(canvas, p, at, z, flip=flip, extra=ex, **more)
