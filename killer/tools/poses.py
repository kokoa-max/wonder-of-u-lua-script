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
def A(deg, toes=0, tip=0, cross=0):
    """legs like the letter A: both straight, each so many degrees out. toes = angle of the rear shoe. cross = 1: his near leg is the rear one"""
    d = UP * (1 - math.cos(math.radians(deg))); a, b = (round(straight(d, tip), 1), tip, 0), (round(straight(d, toes, -1), 1), toes, 0); return dict(drop=round(d, 1), front=b if cross else a, back=a if cross else b)
def lunge(drop, front, toes=-38):
    """a deep step: the front knee bent, the rear leg stretched out straight behind him on its toes"""
    return dict(drop=drop, front=(front, 0, 0), back=(round(straight(drop, toes, -1), 1), toes, 0))
def wide(deg, lean=0, cross=0, **k):
    """legs wide apart, both straight, both soles flat, the shoes pointing outwards: for the poses with his trunk half turned, where both legs come out of the hem side by side (rig.ROOT). cross = 1: his near leg is the rear one"""
    d = UP * (1 - math.cos(math.radians(deg))); h = UP - d; w = math.radians(-lean * .62)
    def foot(f, way): r = rig.rot((rig.legx(dict(toe=cross), f), rig.ROOT[1]), w); return (round(r[0] + way * math.sqrt(max(0, (LEG - .2) ** 2 - (h - (r[1] + 8)) ** 2)) + 4, 1), 0, 0)
    return dict(drop=round(d, 1), front=foot("", -1 if cross else 1), back=foot("f", 1 if cross else -1), lean=lean, **(dict(toe=1) if cross else dict(toes=1)), **k)
def step(drop, front, lean=0, cross=0, **k):
    """a deep step for the same poses: the front knee bent, the rear leg stretched out straight, both soles flat. cross = 1: his far leg is the front one"""
    r = rig.rot((rig.legx(dict(toe=cross), "" if cross else "f"), rig.ROOT[1]), math.radians(-lean * .62)); rear = (round(r[0] - math.sqrt(max(0, (LEG - .2) ** 2 - (UP - drop - (r[1] + 8)) ** 2)) + 4, 1), 0, 0); a, b = (front, 0, 0), rear
    return dict(drop=drop, front=b if cross else a, back=a if cross else b, lean=lean, **(dict(toe=1) if cross else dict(toes=1)), **k)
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
# (fshort: his open hand is a quarter bigger than it was drawn first; his forearm is seen so much shorter that it still covers the same part of his face)
# the user's three pictures of poses: he stands with one hand in his pocket and the other one on his chest; he runs with a hand over his face; hurt he leans back and covers his face
IDLE = dict(A(5), lean=0, look=.8, grip=(4, 11), aim=45, farm=(46, 219, 5, .56), over=1, open=-1, pocket=1, inside=1)
RUN = dict(drop=30, front=(-27, -74, 45), back=(-91, -58, 0), lean=38, look=.55, grip=(-9, -3), aim=-52, other=eye(38, .55, 4, 1), fhand=-6, fshort=.08, over=1, open=1, pocket=1, inside=1)
def tween(s):
    """his run is one pose, and it is always this pose; it only stretches out (s = 1) and gathers again (s = -1), to the front and to the back. His head stays at its height"""
    lean = RUN["lean"] + 4.5 * s; f, b, g = RUN["front"], RUN["back"], RUN["grip"]
    return dict(RUN, lean=lean, drop=RUN["drop"] - 3.6 * s, front=(f[0] + 9 * s, f[1] + 5 * s, f[2]), back=(b[0] - 15 * s, b[1] - 9 * s, b[2] + (6 if s < 0 else 0)), grip=(g[0] - 7 * s, g[1] + s), other=eye(lean, .55, 4 + 2.5 * s, 1))
LONG, SHORT = tween(1), tween(-1)
PAIN = dict(drop=2, front=(30, 14, 0), back=(8, -34, 34), lean=-15, look=1.6, grip=(17, -9), aim=112, other=eye(-15, 1.6, 2, 0), fhand=-10, fshort=.08, over=1, open=1, inside=1)
# he takes the golden handle out of his breast pocket: his hand is at the pocket (the forearm points half towards us, so it is seen shorter), then he pulls it out. Only his near arm counts
TAKE = dict(lean=2, look=.9, narm=(25, 170, 10, .43), aim=180, reach=1, inside=1)
PULL = dict(lean=2, look=.9, narm=(25, 162, 10, .41), aim=168, reach=1)
# when he only wants to look at it, his other hand does that, the one that lies on his chest anyway: it slides up to the pocket, closes and comes out with the handle in its palm (left = 1). The near one stays where it is
TAKE2 = dict(lean=2, look=.6, grip=(4, 11), aim=186, farm=(46, 178, 12, .46), over=1, pocket=1, inside=1)
PULL2 = dict(lean=2, look=.6, grip=(4, 11), aim=186, farm=(40, 166, 18, .45), over=1, pocket=1, left=1)
RUNIN = dict(drop=29, front=(12, -30, 22), back=(-89, -58, 0), lean=35, look=.9, grip=reach(35, 190, r=62), aim=-62, other=reach(35, 184, True, 58))
HURT = dict(A(17, -14), lean=-15, look=-.8, grip=(-30, 16), aim=10, other=(-3, -70), over=1)
# his health is gone for the first time: he stands there and checks the golden handle like a pocket watch, his near hand in his trouser pocket. Then the burn on his face flares up and his hand closes round the
# handle; then the golden fire comes out of him: his chest forward, his arms spread low
WATCH = dict(A(6, -4), lean=3, look=0, grip=(4, 11), aim=190, farm=(14, 118, -20, .30), over=1, pocket=1, left=1)
SCORCH = dict(A(9, -8), lean=-4, look=.4, grip=(4, 11), aim=170, farm=(20, 92, -6, .34), over=1, pocket=1, left=1)
RISE = dict(A(26, -12), lean=-9, look=.1, grip=reach(-9, 230, r=80), aim=128, other=reach(-9, -46, True, 80), fist=1, left=1)
def ready(deg=36, lean=8, up=-35, aim=65, r=70): return dict(A(deg, -14), lean=lean, look=.75, grip=reach(lean, up, r=r), aim=aim, other=reach(lean, 176, True, 80))      # wide A, a little bent, the weapon low before him, the other arm stretched out straight behind him
# THE USER'S FIVE PICTURES OF POSES, for any weapon; every angle is measured in them. view = 2: half turned to us, -2: half turned away, -1: from behind (rig.VIEW); round = 1: his chest points away from the target. swap = 1: the
# weapon is in his far hand, behind his trunk. nape = 1: he looks away from us, we see the back of his head. toes = 1: the far shoe points backwards, toe = 1: the near one. narm, farm = the arms as angles: upper arm, forearm against it,
# hand, how much shorter the forearm is seen (narm = the arm with the weapon, farm = the other one)
RAISED = dict(wide(19, 9), view=-2, swap=1, nape=1, look=-1.4, narm=(145, -28, 0, 0), aim=200, farm=(11, 64, 0, 0), fist=1, turn=1)          # the axe: half turned away, the weapon over his bowed head, the other fist before his hip
THRUST = dict(step(30, 74, 12, 1), view=-1, look=.9, narm=(91, 0, 0, 0), aim=89, farm=(-65, -92, 0, 0), fist=1)                              # the lance: a deep step, arm and weapon one level line, the other fist up behind him
DRAG = dict(wide(31, 3), view=2, round=1, swap=1, look=-1.5, narm=(-60, -2, 0, 0), aim=-69, farm=(69, 2, -40, 0), open=1)                    # the hammer: it trails behind him, chest half turned to it, his empty hand hangs from the arm that points at the target
SMASH = dict(wide(33, 6), view=2, swap=1, look=.2, narm=(58, 2, 0, 0), aim=66, farm=(-69, -2, 40, 0), open=-1)                               # the same with the target on the other side: the weapon low before him, his empty hand behind him
BLADE = dict(wide(35, -12, 1), view=-2, swap=1, look=.7, narm=(-71, 0, 0, 0), aim=-84, farm=(97, 2, 0, 0), fist=1)                           # the blade: one line from the weapon behind him through both arms to his fist
POINT = dict(wide(35, 13), view=-2, round=1, swap=1, look=.7, narm=(71, 0, 0, 0), aim=84, farm=(-97, -2, 0, 0), fist=1)                      # the same with the target on the other side: he has half turned his back to it, looks over his shoulder, the blade points at it
TOSS = dict(wide(28), view=2, swap=1, over=1, look=0, narm=(30, 207, 0, .3), aim=120, farm=(-72, -133, 0, 0), open=1, nopen=1)               # he tosses the handle from one hand to the other
def side(d, **k):
    """the same pose with something changed (other legs: then the shoe that points backwards changes too)"""
    d = {**d, **k}
    if "toe" in k: d.pop("toes", None)
    elif "toes" in k: d.pop("toe", None)
    return d
MOVES = {
    # 1 lance: both arms one line, the lance along it; drawn back until his elbow stands out behind him; one straight thrust in a deep step
    1: dict(carry=side(BLADE, narm=(-80, 0, 0, 0), aim=87),
            wind=dict(step(20, 54, 2, 1), view=-2, look=.9, narm=(-70, 152, 0, 0), aim=88, farm=(90, 0, 0, 0), fist=1),
            hit=THRUST, arc=0),
    # 2 hatchet: from low behind him all the way up over his head; with it he has half turned his back to us
    2: dict(carry=DRAG, wind=side(DRAG, **wide(33, 7), narm=(-66, 0, 0, 0), aim=-78, farm=(62, 0, -20, 0)), hit=RAISED, arc=1),
    # 2 hatchet, the other move: he is suddenly behind the target, the axe over his head; it comes down through the target
    "2b": dict(carry=RAISED, wind=side(RAISED, narm=(158, -24, 0, 0), aim=236), hit=SMASH, arc=-1),
    # 3 stiletto: the blade low behind him, his fist at the target; then one short straight stab, one line from fist to point
    3: dict(carry=BLADE, wind=side(BLADE, **wide(31, 3, 1), narm=(-78, 154, 0, .15), aim=91, farm=(82, 4, 0, 0)), hit=side(POINT, **wide(35, 13, 1)), arc=0),
    # 4 bastard sword: level behind his head, seen from behind; then a deep step and down to the ground
    4: dict(carry=side(RAISED, **wide(26, 6), narm=(140, 10, 0, 0), aim=262, look=-1), wind=side(RAISED, **wide(29, 9), narm=(146, 12, 0, 0), aim=278, look=-.6),
            hit=side(SMASH, **step(44, 60, 22), look=.6, narm=(50, 4, 0, 0), aim=63, farm=(-88, -60, 0, 0), open=0, fist=1), arc=-1),
    # 4 bastard sword, the other move: low through the target with a cut from below up over his head, then he has turned round to it: one line from his front hand over both arms to the point of the sword
    "4b": dict(carry=BLADE, wind=dict(drop=29, front=(-89, -58, 0), back=(12, -30, 22), lean=33, look=.9, grip=reach(33, -52, r=68), aim=70, turn=1, other=reach(33, 176, True, 72)),
            hit=side(BLADE, **wide(37, -6, 1), narm=(-112, 0, 0, 0), aim=-109, farm=(74, 2, 0, 0), turn=1, look=.9), arc=1),
    # 5 rapier: his hand before his eyes and the blade behind him; draws it back like a bow; the thrust in a deep lunge
    5: dict(carry=side(BLADE, **wide(29, -6, 1), narm=(-58, -4, 0, 0), aim=-74, farm=(70, 116, 10, .1), fist=0, open=1),
            wind=side(BLADE, **wide(33, -9, 1), narm=(-84, 158, 0, .2), aim=90),
            hit=side(THRUST, **step(40, 78, 10, 1), farm=(-100, -50, 0, 0)), arc=0),
    # 6 hammer: it trails behind him; he leaps with it over his head and comes down with it
    6: dict(carry=DRAG, wind=side(RAISED, drop=-4, front=(26, -34, 34), back=(-34, -40, 16), toes=0, narm=(150, -4, 0, 0), aim=262, look=-.4),
            hit=side(SMASH, **wide(37, 12), narm=(50, 2, 0, 0), aim=57), arc=-1),
    # 7 greatsword: over his shoulder while he walks up, the other hand in his pocket; then high over his head, seen from behind; one huge cut down to the ground
    7: dict(carry=dict(A(15), toes=1, lean=-3, grip=(18, -49), aim=274, other=POCKET, layer="head"), wind=side(RAISED, **wide(27, 5), narm=(150, -8, 0, 0), aim=256, look=-1),
            hit=side(SMASH, **wide(37, 8), narm=(58, 2, 0, 0), aim=64), arc=-1),
    # 8 whip: his arm goes up and back, the whip follows it in a wave; it snaps out straight; then he pulls whoever it caught to him
    8: dict(wind=side(BLADE, **wide(29, -10, 1), narm=(-128, -8, 0, 0), aim=-98, farm=(84, 4, 0, 0), open=1, fist=0),
            hit=side(THRUST, **step(24, 62, 8, 1), narm=(90, 0, 0, 0), aim=90, pic="8e", farm=(-72, -70, 0, 0)),
            stay=dict(A(30, cross=1), toe=1, lean=-12, grip=(6, -34), aim=92, other=reach(-12, 176, True, 78), pic="8e"), arc=-1),
    # 9 scythe: legs far apart, the scythe over his head in both hands, seen from behind; once all the way round him, and it trails straight behind him at the end of his arm
    9: dict(wind=dict(wide(35, -2, 1), view=-1, nape=1, look=1, narm=(112, 62, 0, 0), aim=246, farm=(-170, 0, 0, 0), fist=1, turn=1),
            hit=side(BLADE, **wide(38, -4, 1), narm=(-84, 0, 0, 0), aim=-102, farm=(80, 4, -20, 0), open=1, fist=0, turn=1), arc=0),
}
# THE USER'S FIVE NEW PICTURES OF POSES (two of them came upside down: his soles stand flat on the ground in them, so they are turned the right way up)
STABS = dict(step(36, 70, 14, 1), view=-1, look=.9, narm=(92, 0, 0, 0), aim=90, farm=(-81, -75, 0, 0), fist=1)                                # the barrage: a deep step, seen from behind, the arm with the weapon stretched out level and there several times over, the other one drawn up behind him
BOTH = dict(step(30, 70, 22), view=2, over=1, look=.8, narm=(-9, 2, 0, 0), aim=67, both=8, fist=1)                               # bent forward over the front knee, both hands on the handle low before him, the blade down to the ground ahead
AIMED = dict(wide(35, 18), view=2, look=.75, narm=(-85, 85, 0, .8), aim=88, farm=(-4, 80, 20, 0), fist=1)                                     # legs wide, bent forward, the weapon drawn back level at the height of his shoulder, his other fist before him
REAPED = dict(wide(39, -8), view=-2, look=1, narm=(46, 4, 0, .45), aim=79, farm=(-78, -92, 0, .3), fist=1, flat=.46)                           # half turned away, one arm down to the front, the scythe lies low before him on its flat side, its other end comes out behind his back
CARRIED = dict(step(36, 80, -3), view=2, look=1, narm=(-75, -2, 0, 0), aim=-75, farm=(78, 102, 0, .5), fist=1, layer="head")                   # chest to us, the arm stretched far back, the blade high behind him, the shaft goes on behind his shoulders and his other fist holds its end before his face
# THE OTHER MOVES: every one is a row of poses. (name, pose, way): way = the way his arm goes to it from the pose before (like arc: 1 = forwards and up, -1 = over his head and down in front of him, 0 = the short one)
AIR = dict(front=(34, -30, 46), back=(-36, -52, 30))                                                                                          # both feet off the ground, one knee pulled up
ROWS = {
    # 1 lance, the other move: up into the air, and down on the target like a hawk, the lance ahead of him
    "1b": [("carry", AIMED, 0), ("up", dict(AIR, drop=-6, lean=14, view=-2, swap=1, look=.6, narm=(-58, 128, 0, .1), aim=54, farm=(64, 10, 0, 0), fist=1), 0),
           ("hit", dict(step(40, 78, 26, 1), view=-1, look=.7, narm=(76, 0, 0, 0), aim=58, farm=(-118, -30, 0, 0), fist=1), 0)],
    # 3 stiletto, the other move: the barrage of the user's first picture. Drawn back, then stab after stab, high and low; the last one with his whole body
    "3b": [("carry", BLADE, 0), ("wind", AIMED, 0), ("back", side(STABS, narm=(-40, 118, 0, .25), aim=88, lean=8), 0), ("mid", STABS, 0), ("top", side(STABS, narm=(112, -8, 0, 0), aim=97, lean=11), 0), ("low", side(STABS, narm=(72, 6, 0, 0), aim=81, lean=18), 0),
           ("draw", side(AIMED, **wide(37, 8), narm=(-100, 100, 0, .6)), 0), ("hit", side(THRUST, **step(42, 80, 16, 1), farm=(-104, -40, 0, 0)), 0)],
    # 5 rapier, the other move: through the target and back and through it again; then he stands there and salutes
    "5b": [("carry", dict(A(6), toes=1, view=2, look=1, lean=0, narm=(50, 96, 0, .1), aim=176, farm=(-26, -52, 0, .3), fist=1), 0), ("wind", AIMED, 0), ("hit", side(THRUST, **step(40, 78, 12, 1), farm=(-100, -50, 0, 0)), 0),
           ("again", side(THRUST, **step(44, 82, 24, 1), narm=(84, 0, 0, 0), aim=84, farm=(-112, -24, 0, 0)), 0), ("stay", dict(A(6), toes=1, view=2, look=1, lean=-2, narm=(50, 96, 0, .1), aim=176, farm=(-26, -52, 0, .3), fist=1), 0)],
    # 6 hammer, the other move: from high behind him down along the ground and up: whoever stands there flies
    "6b": [("carry", DRAG, 0), ("wind", side(RAISED, **wide(33, -6, 1), nape=0, look=.9, narm=(-124, -8, 0, 0), aim=-136, farm=(74, 46, 0, 0), swap=1), 0), ("low", side(SMASH, **wide(37, 10), narm=(14, 58, 0, 0), aim=74, farm=(-60, -20, 0, 0), look=.6), 1),
           ("hit", dict(wide(29, -14, 1), view=-2, swap=1, look=.6, narm=(126, 6, 0, 0), aim=142, farm=(-70, -20, 0, 0), fist=1), 1)],
    # 7 greatsword, the other move: he rolls over in the air, the sword goes round with him like a wheel; it comes down with both hands (the user's second picture)
    "7b": [("carry", side(BOTH, **step(26, 60, 16), narm=(-46, 8, 0, 0), aim=-64, look=1), 0), ("roll", dict(drop=2, front=(20, -10, 62), back=(-6, -30, 54), lean=30, view=2, over=1, look=.2, narm=(126, 4, 0, 0), aim=150, both=8, fist=1), 1),
           ("hit", BOTH, -1)],
    # 8 whip, the other move: lash after lash onto the target, from above, from below, from above again
    "8b": [("carry", MOVES[8]["wind"], 0), ("wind", side(BLADE, **wide(31, -14, 1), narm=(-150, -10, 0, 0), aim=-120, farm=(80, 10, 0, 0), open=1, fist=0), 0), ("one", side(THRUST, **step(26, 62, 14, 1), narm=(78, 4, 0, 0), aim=80, pic="8e", farm=(-88, -50, 0, 0)), -1),
           ("under", side(BLADE, **wide(33, 2, 1), narm=(-74, -6, 0, 0), aim=-86, farm=(66, 30, 0, 0), open=1, fist=0), 0), ("two", side(THRUST, **step(20, 58, 2, 1), narm=(112, 2, 0, 0), aim=104, pic="8e", farm=(-64, -76, 0, 0)), 1),
           ("over", side(RAISED, **wide(27, -8), narm=(172, -10, 0, 0), aim=214, look=-.4), 1), ("hit", side(SMASH, **step(40, 66, 24), look=.6, narm=(62, 4, 0, 0), aim=74, pic="8e", farm=(-88, -60, 0, 0), open=0, fist=1), -1)],
    # 9 scythe, the second move: the user's fifth picture, the blade high behind him; over his head and down before him, and there it lies as in the fourth one
    "9b": [("carry", CARRIED, 0), ("wind", side(CARRIED, **step(40, 84, -10), narm=(-84, -4, 0, 0), aim=-96), 0), ("top", side(RAISED, **wide(30, 2), narm=(158, -6, 0, 0), aim=176, look=-.2), -1), ("hit", REAPED, -1)],
    # 9 scythe, the third move: low before him; he shoots through the target and takes it along with the blade: then it stands high behind him, as in the user's fifth picture
    "9c": [("carry", REAPED, 0), ("wind", side(REAPED, **wide(42, 6), narm=(36, 16, 0, .4), aim=80, flat=.44), 0), ("mid", dict(step(38, 76, 20, 1), view=-1, look=.9, narm=(-20, 0, 0, 0), aim=-24, farm=(70, 20, 0, 0), fist=1, flat=.55), 0), ("hit", CARRIED, 0)],
}
# ON HIS MOTORCYCLE (tools/bike.py says where its seat, its grips, its pegs and the socket for the golden handle are). He sits on it quite normally, seen from the side: both hands on the grips, back nearly upright, his near
# foot on its peg while it drives and on the ground while it stands. His far hand never lets go of its grip; with the other one he pulls the handle out of the flank and whips
SEAT, GRIPS, PEG, PLUG = (-27, 84), ((36, 123), (43, 126.4)), (45, 25), ((-46, 68), 40)          # (the numbers of tools/bike.py; bake_script.py checks that they are the same)
def saddle(lean=7, foot=PEG, **k):
    at = lambda p: (round(p[0] - SEAT[0], 1), round(SEAT[1] - p[1], 1)); f = lambda p: (p[0] - SEAT[0] - 4, 0, p[1])
    return {**dict(drop=121 - SEAT[1], front=f(foot), back=f((foot[0] + 5, foot[1] + 2)), lean=lean, look=.9, grip=at(GRIPS[0]), other=at(GRIPS[1]), aim=PLUG[1], fist=1), **k}
def lash(lean, *narm, aim, **k): d = saddle(lean, narm=(*narm, *(0,) * (4 - len(narm))), aim=aim, pic="8e", **k); del d["grip"]; return d
def middle(up=8): r = math.radians(PLUG[1]); return (PLUG[0][0] - SEAT[0] - up * math.sin(r), SEAT[1] - PLUG[0][1] - up * math.cos(r))      # the middle of the handle while it sticks in the bike
BIKE = dict(ride=saddle(), rest=saddle(3, (-12, 0)), grab=saddle(5, grip=middle(), look=.4), race=saddle(21, look=1))       # (race: at full speed he leans to the front)
BROWS = {
    # over his head like a lasso, then forward
    "lasso": [("carry", BIKE["grab"], 0), ("wind", lash(0, 176, -4, aim=268), 1), ("hit", lash(15, 82, 2, aim=80), -1)],
    # over his head to the rear, onto somebody he has already passed: he looks back
    "back": [("carry", BIKE["grab"], 0), ("wind", lash(12, 72, 50, 0, .2, aim=118), 0), ("hit", lash(-4, -92, -4, aim=266, behind=1, look=.2), 1)],
    # from behind him along the ground and up: it throws them high over him
    "low": [("carry", BIKE["grab"], 0), ("wind", lash(13, -64, -6, aim=-76), 0), ("hit", lash(-3, 122, 2, aim=114), 1)],
    # two lashes across: down, and up again
    "cross": [("carry", BIKE["grab"], 0), ("wind", lash(-3, 156, 8, aim=214), 1), ("one", lash(17, 64, 2, aim=75), -1), ("hit", lash(2, 132, 2, aim=130), 1)],
    # it catches somebody, drags them along behind the bike and throws them over his head to the front
    "drag": [("carry", BIKE["grab"], 0), ("wind", lash(0, 160, 6, aim=222), 1), ("catch", lash(16, 78, 2, aim=80), -1), ("drag", lash(15, -76, -8, aim=-84, behind=1, look=.2), 0), ("hit", lash(20, 70, 2, aim=74), -1)],
    # low past his leg to the rear
    "rear": [("carry", BIKE["grab"], 0), ("wind", lash(17, 88, 10, aim=74), 0), ("hit", lash(4, -66, -4, aim=-72, behind=1, look=.2), -1)],
}
def weapon(move): return int(str(move).strip("bc"))      # "2b" = the second move of weapon 2
def row(n):
    """the poses of such a row as angles, each one reached from the one before"""
    o, b = {}, None
    for name, d, way in ROWS[n] if n in ROWS else BROWS[n]:
        c = angles(d, b, way) if b else angles(d)
        if b and n in BROWS: c["farm"] = (c["farm"] - b["farm"] + 180) % 360 - 180 + b["farm"]          # (on his motorcycle only the near arm swings round: the other hand stays at its grip)
        b = o[name] = c
    return o
HIGH = dict(A(38, -12), lean=-4, look=.3, grip=reach(-4, 96), aim=240, turn=1, on=-34, layer="head")      # the finisher: the scythe high over his head, in both hands
FINISH = dict(A(15, -7), grip=(24, 12), aim=70, other=POCKET, layer="head")      # it is over. He is seen from behind then (tools/back_view.py is his picture); of this pose only the place of his body and the way the scythe points are needed
COIL = dict(lunge(30, 56, -40), lean=24, look=.8, grip=reach(24, 236, r=70), aim=-77, on=-40)      # right before it: bent over the shaft, both hands low at his hip
SHOW = {0: STAND, 1: MOVES[1]["hit"], 2: MOVES[2]["hit"], 3: MOVES[3]["hit"], 4: MOVES[4]["wind"], 5: MOVES[5]["carry"], 6: MOVES[6]["hit"], 7: MOVES[7]["carry"], 8: MOVES[8]["wind"], 9: MOVES[9]["wind"]}      # the pose in which each weapon looks best
# ---------------------------------------------------------------------------------------------- the poses as the script has them: every joint an angle
FLAGS = ("turn", "over", "behind", "away", "pocket", "swap", "round", "toes", "toe", "nape")      # (flat: the weapon lies on its flat side and is seen so much narrower)
KEYS = ("drop", "lean", "look", "arm", "fore", "hand", "farm", "ffore", "fhand", "aim", "f1x", "f1p", "f1y", "f2x", "f2p", "f2y", "fshort", "nshort", "flat")
def angles(d, before=None, way=0):
    """before = the pose he comes from: his arms take the short way from there (way = 1: his arm swings forwards and up, -1: over his head and down in front of him)"""
    e = full(d); p = {**rig.ZERO, **hold.make(d)}; lo = -100 if "farm" in d else -20; near = -180 if "narm" in d else -20; o = dict(drop=e["drop"], lean=e["lean"], look=e["look"], hand=e["hand"], fhand=e["fhand"], aim=e["aim"]); turn = lambda a, lo: (a - lo) % 360 + lo
    for f in ("", "f"): o[f + "arm"] = turn(p[f + "arm"], -135); o[f + "fore"] = turn(p[f + "fore"], lo if f else near)
    o["fhand"] = p["fhand"]; o["hand"] = p["hand"] if "narm" in d else o["hand"]; o["fshort"] = p.get("fshort", 0); o["nshort"] = p.get("nshort", 0)
    if before:
        for f in ("", "f"): o[f + "arm"] = turn(o[f + "arm"], before[f + "arm"] - 180)
        o["aim"] = turn(o["aim"], before["aim"] - 180)
        if way > 0: o["arm"] = turn(o["arm"], before["arm"]); o["aim"] = turn(o["aim"], before["aim"])
        if way < 0:
            for f in ("", "f"): o[f + "arm"] = turn(o[f + "arm"], before[f + "arm"] - 360)
            o["aim"] = turn(o["aim"], before["aim"] - 360)
    o.update(f1x=e["front"][0], f1p=e["front"][1], f1y=e["front"][2], f2x=e["back"][0], f2p=e["back"][1], f2y=e["back"][2]); o["flags"] = [k for k in FLAGS if e.get(k)] + (["low"] if e.get("layer") == "head" else [])
    o["open"] = hold.free(d); o["nopen"] = d.get("nopen", 0); o["view"] = d.get("view", 0); o["flat"] = 1 - d["flat"] if d.get("flat") else 0; return o
WAY = {2: 1, 4: -1, 6: -1, 7: -1, "2b": -1, "4b": 1}
def move(n):
    """the four poses of a move as angles, each one reached from the one before"""
    m = MOVES[n]; a = {}; a["wind"] = angles(m["wind"]); a["hit"] = angles(m["hit"], a["wind"], WAY.get(n, 0))
    if "carry" in m: a["carry"] = angles(m["carry"], a["wind"])
    if "stay" in m: a["stay"] = angles(m["stay"], a["hit"])
    return a
def frame(o, b=None, q=0, body=None):
    """such angles as a pose for hold.show(). With b: a moment between o and b (q = 0..1; body = his body is earlier or later than his arms), like K.between in the script"""
    body = q if body is None else body; b = b or o; early = ("drop", "lean", "look", "f1x", "f1p", "f1y", "f2x", "f2p", "f2y"); v = {k: o[k] + (b[k] - o[k]) * (body if k in early else q) for k in KEYS}; F = o if q < .5 else b; l = v["lean"]
    seen = {k: 1 for k in ("swap", "round", "toes", "toe", "nape") if k in F["flags"]}
    if F["view"]: seen["view"] = F["view"]
    p = rig.feet(v["drop"], (v["f1x"], v["f1p"], v["f1y"]), (v["f2x"], v["f2p"], v["f2y"]), waist=-l * .62, belly=-l * .22, chest=-l * .16, head=l * v["look"], **seen); p.update({k: v[k] for k in ("arm", "fore", "hand", "farm", "ffore", "fhand", "fshort", "nshort", "aim", "flat")})
    p.update(open=F["open"], nopen=F["nopen"], turn=int("turn" in F["flags"]), over=int("over" in F["flags"]), pocket=int("pocket" in F["flags"]), behind=int("behind" in F["flags"])); return p
def full(d):
    e = dict(drop=0, front=(0, 0, 0), back=(0, 0, 0), lean=0, look=.85, hand=0, fhand=0, turn=0, over=0, behind=0, away=0, aim=45); e.update(d); return e
