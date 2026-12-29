"""All poses of Outis for the script: standing, the run-in, being hurt, and for each weapon how he gets ready, how he strikes and how he stays.
Places in his pixels from his hip (y down), directions in degrees (0 = down, 90 = the way he looks, 180 = up, 270 or -90 = behind him).
aim may go past 0 or 360, so that a swing knows which way round it goes. turn = 1: he holds the weapon the other way round (its edge leads in an upward swing).
arc = 1 / -1: his hand goes round his shoulder forwards and up / the other way (0: straight from place to place).
over = 1: his far arm is in front of his chest and face. open = 1: his far hand is open, the fingers spread (-1: the thumb on the other side). pocket = 1: his near hand is in his trouser pocket. inside = 1: the golden handle is in his breast pocket, not in his hand. behind = 1: he looks back over his shoulder. away = 1: he has turned his back to the target. layer = "head": the weapon is behind his head and chest.
carry = how he stands ready, a step away from the target, before he snaps forward. wind = the weapon drawn back, hit = the blow, stay = what he does right after it.
How he fights: one hand on the weapon, the other one always says something; legs like a wide A, straight; body upright, chin up. He hops back, stands dead still, snaps through the blow and freezes in it."""
import math
import hold, rig
LEG, UP = 118.0, 118.0                                                              # his leg from the hip to the ankle when it is straight; that is also how high the hip is over the ankle
def heel(ang):
    """how much higher his ankle is when he stands on his toes (ang below 0) or on his heel"""
    r = math.radians(ang); return max(rig.rot(v, r)[1] for v in ((22, 10), (-6, 10))) - 10
def straight(drop, ang=0, side=1): h = UP - drop - heel(ang); return side * math.sqrt(max(0, (LEG - .2) ** 2 - h * h)) + 4
def A(deg, toes=0, tip=0):
    """legs like the letter A: both straight, each so many degrees out. toes = angle of the rear shoe"""
    d = UP * (1 - math.cos(math.radians(deg))); return dict(drop=round(d, 1), front=(round(straight(d, tip), 1), tip, 0), back=(round(straight(d, toes, -1), 1), toes, 0))
def lunge(drop, front, toes=-38):
    """a deep step: the front knee bent, the rear leg stretched out straight behind him on its toes"""
    return dict(drop=drop, front=(front, 0, 0), back=(round(straight(drop, toes, -1), 1), toes, 0))
def shoulder(lean):
    """where his shoulder is (from his hip) when he leans so far and his arm hangs"""
    l = lean; p = dict(rig.ZERO); p.update(waist=-l * .62, belly=-l * .22, chest=-l * .16); o = rig.solve(p); c, a = o["chest"]; return rig.add(c, rig.rot(rig.sub(rig.J["shoulder"], rig.J["chest"]), a))
def reach(lean, up, far=False, r=84):
    """a hand at the end of the stretched arm: up = degrees over level (0 = straight ahead, 90 = up, 180 = straight back, 200 = back and a little down, -30 = ahead and down). r = how far from the shoulder (84 = the arm is straight)"""
    s = shoulder(lean); a = math.radians(up); return (round(s[0] + (5 if far else 0) + r * math.cos(a), 1), round(s[1] - r * math.sin(a), 1))
POCKET = (6, 13)
def eye(lean, look, dx=0, dy=0):
    """where his eye is (from his hip) when he leans so far: a hand goes there to cover his face"""
    p = dict(rig.ZERO); p.update(waist=-lean * .62, belly=-lean * .22, chest=-lean * .16, head=lean * look); c, a = rig.solve(p)["head"]; q = rig.add(c, rig.rot((6, -11), a)); return (round(q[0] + dx, 1), round(q[1] + dy, 1))
STAND = dict(drop=0, front=(0, 0, 0), back=(0, 0, 0), lean=0, grip=(-2, 26), other=(-2, 26), aim=45, open=0)
# the user's three pictures of poses: he stands with one hand in his pocket and the other one on his chest; he runs with a hand over his face; hurt he leans back and covers his face
IDLE = dict(A(5), lean=0, look=.8, grip=(4, 11), aim=45, farm=(46, 219, 5, .56), over=1, open=-1, pocket=1, inside=1)
RUN = dict(drop=30, front=(-27, -74, 45), back=(-91, -58, 0), lean=38, look=.55, grip=(-9, -3), aim=-52, other=eye(38, .55, 4, 1), fhand=-6, over=1, open=1, pocket=1, inside=1)
PAIN = dict(drop=2, front=(30, 14, 0), back=(8, -34, 34), lean=-15, look=1.6, grip=(17, -9), aim=112, other=eye(-15, 1.6, 2, 0), fhand=-10, over=1, open=1, inside=1)
# he takes the golden handle out of his breast pocket: his hand is at the pocket (the forearm points half towards us, so it is seen shorter), then he pulls it out. Only his near arm counts
TAKE = dict(lean=2, look=.9, narm=(25, 170, 10, .43), aim=180, reach=1, inside=1)
PULL = dict(lean=2, look=.9, narm=(25, 162, 10, .41), aim=168, reach=1)
RUNIN = dict(drop=29, front=(12, -30, 22), back=(-89, -58, 0), lean=35, look=.9, grip=reach(35, 190, r=62), aim=-62, other=reach(35, 184, True, 58))
HURT = dict(A(17, -14), lean=-15, look=-.8, grip=(-30, 16), aim=10, other=(-3, -70), over=1)
# his health is gone for the first time: he stands there and checks the golden handle like a pocket watch, the other hand in his trouser pocket. Then the burn on his face flares up and his hand closes round the
# handle; then the golden fire comes out of him: his chest forward, his arms spread low
WATCH = dict(A(7, -4), lean=3, look=0, narm=(14, 118, -20, .30), aim=190, other=POCKET)
SCORCH = dict(A(10, -8), lean=-4, look=.4, narm=(20, 92, -6, .34), aim=152, other=POCKET)
RISE = dict(A(26, -12), lean=-9, look=.1, grip=reach(-9, 230, r=80), aim=8, other=reach(-9, -46, True, 80), open=1, inside=1)
def ready(deg=36, lean=8, up=-35, aim=65, r=70): return dict(A(deg, -14), lean=lean, look=.75, grip=reach(lean, up, r=r), aim=aim, other=reach(lean, 176, True, 80))      # wide A, a little bent, the weapon low before him, the other arm stretched out straight behind him
HOP = dict(drop=8, front=(24, -26, 26), back=(-34, -46, 10), lean=-6, look=.6, grip=reach(-6, 190, r=70), aim=300, other=reach(-6, -6, True, 76))      # the little hop back, away from the target: one knee drawn up, both arms out for balance
MOVES = {
    # 1 lance: both arms spread wide while it takes its shape; drawn back until his elbow stands out behind him; one straight thrust in a deep step, both arms one level line
    1: dict(carry=dict(A(33, -14), lean=-3, look=.9, grip=reach(-3, 196, r=80), aim=84, other=reach(-3, 8, True, 82)),
            wind=dict(A(37, -14), lean=5, grip=(17, -40), aim=88, other=reach(5, 4, True)),
            hit=dict(lunge(33, 50, -42), lean=6, grip=reach(6, -3), aim=88, other=reach(6, 183, True)), arc=0),
    # 2 hatchet: up from low behind him to over his head; while it goes up he turns his back to the target and is already walking on
    2: dict(carry=ready(),
            wind=dict(A(29, -12), lean=-4, grip=reach(-4, 212, r=68), aim=-72, turn=1, other=reach(-4, 6, True, 66)),
            hit=dict(A(18, -14), lean=0, grip=reach(0, 104), aim=207, other=(17, -12), fist=1, away=1), arc=1),
    # 2 hatchet, the other move: he is suddenly behind the target; the axe far behind him; it comes over his head and down through the target, then he stands in one line from fist to axe
    "2b": dict(carry=dict(A(30, -12), lean=-6, look=.9, grip=reach(-6, 171), aim=282, other=reach(-6, -8, True, 80)),
            wind=dict(A(30, -12), lean=-6, look=.9, grip=reach(-6, 171), aim=282, other=reach(-6, -8, True, 80)),
            hit=dict(A(37, -14), lean=4, grip=reach(4, -15), aim=76, other=reach(4, 172, True)), arc=-1),
    # 3 stiletto: the blade low before him, the other arm behind; then one short straight stab, his other fist flat on the buckle of his belt. Nothing else
    3: dict(carry=ready(38, 9, -30, 74, 66), wind=dict(A(33, -14), lean=4, grip=(16, -40), aim=92, other=reach(4, 170, True, 76)),
            hit=dict(A(38, -14), lean=3, grip=reach(3, 0), aim=89, other=(13, -6), fist=1, over=1), arc=0),
    # 4 bastard sword in both hands: level behind his head, then a deep step and down to the ground
    4: dict(carry=dict(A(24, -12), lean=-2, grip=reach(-2, 113, r=74), aim=276, on=13, layer="head"),
            wind=dict(lunge(24, 48, -36), lean=5, grip=reach(5, 113, r=74), aim=283, on=13, layer="head"),
            hit=dict(lunge(47, 46, -50), lean=28, look=.7, grip=reach(28, -57, r=54), aim=63, on=13), arc=-1),
    # 4 bastard sword, the other move: low through the target with a cut from below up over his head, then he has turned round to it: one line from his front hand over both arms to the point of the sword
    "4b": dict(wind=dict(drop=29, front=(12, -30, 22), back=(-89, -58, 0), lean=33, look=.9, grip=reach(33, -52, r=68), aim=70, turn=1, other=reach(33, 176, True, 72)),
            hit=dict(lunge(43, 48, -46), lean=27, look=.9, grip=reach(27, 163), aim=253, turn=1, other=reach(27, -14, True)), arc=1),
    # 5 rapier: walks up with his hand before his eyes and the blade behind him; draws it back like a bow; the thrust in a deep lunge
    5: dict(carry=dict(A(22, -14), lean=-2, grip=(9, 4), aim=250, other=(20, -75), over=1),
            wind=dict(lunge(34, 44), lean=-5, grip=(11, -42), aim=90, other=reach(-5, -4, True)),
            hit=dict(lunge(41, 52, -44), lean=5, grip=reach(5, 1), aim=88, other=reach(5, 136, True, 74)), arc=0),
    # 6 hammer: he leaps, the hammer far behind his head in both hands, and comes down with it
    6: dict(wind=dict(drop=-4, front=(26, -34, 34), back=(-30, -62, 16), lean=-9, grip=reach(-9, 112, r=74), aim=292, on=-26, layer="head"),
            hit=dict(lunge(45, 48, -48), lean=31, look=.8, grip=reach(31, -43, r=72), aim=75, on=-26), arc=-1),
    # 7 greatsword: over his shoulder while he walks up, the other hand in his pocket; one huge cut down to the ground
    7: dict(carry=dict(A(15, -12), lean=-3, grip=(18, -49), aim=274, other=POCKET, layer="head"),
            wind=dict(A(26, -16), lean=5, grip=(20, -51), aim=272, other=POCKET, layer="head"),
            hit=dict(A(36, -12), lean=0, grip=reach(0, -28), aim=65, other=reach(0, 178, True)), arc=-1),
    # 8 whip: upright, one hand in his pocket all the time; his arm goes up and back, the whip follows it in a wave; it snaps out straight; then he pulls whoever it caught to him
    8: dict(wind=dict(A(17, -12), lean=-7, grip=reach(-7, 146, r=78), aim=262, other=POCKET),
            hit=dict(A(29, -14), lean=6, grip=reach(6, 2), aim=90, other=(1, 0), pic="8e"),
            stay=dict(A(24, -10), lean=-12, grip=(6, -34), aim=92, other=(1, 0), pic="8e"), arc=-1),
    # 9 scythe: legs far apart, the scythe over his head in both hands; once all the way round him, and it trails straight behind him at the end of his arm, the other hand before his chin
    9: dict(wind=dict(A(40, -14), lean=-2, look=.7, grip=reach(-2, 99, r=80), aim=236, turn=1, on=-32, layer="head"),
            hit=dict(lunge(34, 54, -44), lean=24, look=1, grip=reach(24, 178), aim=257, turn=1, other=(32, -55), over=1), arc=0),
}
def weapon(move): return int(str(move).strip("b"))      # "2b" = the second move of weapon 2
HIGH = dict(A(38, -12), lean=-4, look=.3, grip=reach(-4, 96), aim=240, turn=1, on=-34, layer="head")      # the finisher: the scythe high over his head, in both hands
FINISH = dict(A(15, -7), grip=(24, 12), aim=70, other=POCKET, layer="head")      # it is over. He is seen from behind then (tools/back_view.py is his picture); of this pose only the place of his body and the way the scythe points are needed
COIL = dict(lunge(30, 56, -40), lean=24, look=.8, grip=reach(24, 236, r=70), aim=-77, on=-40)      # right before it: bent over the shaft, both hands low at his hip
SHOW = {0: STAND, 1: MOVES[1]["hit"], 2: MOVES[2]["hit"], 3: MOVES[3]["hit"], 4: MOVES[4]["wind"], 5: MOVES[5]["carry"], 6: MOVES[6]["hit"], 7: MOVES[7]["carry"], 8: MOVES[8]["wind"], 9: MOVES[9]["wind"]}      # the pose in which each weapon looks best
def polar(d, key):
    s = shoulder(d.get("lean", 0)); g = d[key]; x, y = g[0] - s[0], g[1] - s[1]; return math.degrees(math.atan2(x, y)), math.hypot(x, y)
def full(d):
    e = dict(drop=0, front=(0, 0, 0), back=(0, 0, 0), lean=0, look=.85, hand=0, fhand=0, turn=0, over=0, behind=0, away=0); e.update(d); return e
def between(a, b, t, arc=0):
    """a moment of a swing from pose a to pose b: like in the script, his hand moves round his shoulder"""
    a, b, o = full(a), full(b), {}
    for k in ("drop", "lean", "look", "hand", "fhand", "aim"): o[k] = a[k] + (b[k] - a[k]) * t
    for k in ("front", "back"): o[k] = tuple(u + (v - u) * t for u, v in zip(a[k], b[k]))
    for k in ("turn", "over", "behind", "away"): o[k] = b[k]
    if b.get("layer"): o["layer"] = b["layer"]
    s = shoulder(o["lean"])
    (p, r), (q, u) = polar(a, "grip"), polar(b, "grip")
    if arc > 0 and q < p: q += 360
    if arc < 0 and q > p: q -= 360
    if arc: w, z = math.radians(p + (q - p) * t), r + (u - r) * t; o["grip"] = (s[0] + z * math.sin(w), s[1] + z * math.cos(w))
    else: o["grip"] = tuple(m + (n - m) * t for m, n in zip(a["grip"], b["grip"]))
    if "on" in a and "on" in b: o["on"] = a["on"] + (b["on"] - a["on"]) * t
    else:
        f = lambda d: d["other"] if "other" in d else tuple(g + v * (hold.REACH + d["on"]) for g, v in zip(d["grip"], hold.to(d["aim"])))
        o["other"] = tuple(m + (n - m) * t for m, n in zip(f(a), f(b)))
    return o
