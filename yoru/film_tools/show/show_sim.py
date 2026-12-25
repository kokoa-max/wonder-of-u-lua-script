# plays one scene of the showcase in the test world and writes down what is seen, heard and pressed: show_sim.py <scene>   (result: yoru/show/film/<scene>.json)
import sys, json, os
SC = sys.argv[1]; TWO = SC.endswith('2')
if 'SEED' not in os.environ: os.environ['SEED'] = {'auto': '2', 'dash': '6'}.get(SC, '3')
SETS = {"last2": ";LAST_AFTER=1", "white2": ";WHITE_COOLDOWN=0.1"}.get(SC, "")
os.environ['SET'] = (os.environ.get('SET', '') + (';START_PHASE2=true' if TWO else '') + SETS).strip(';')
if not os.environ['SET']: del os.environ['SET']
exec(open('yoru/world.py').read()); exec(open('yoru/show/show_world.py').read())
#        his health at the start, and the livings: (where, which way they look)
START = {"walk": 300, "run": 300, "jump": 300, "slash": 300, "dash": 300, "draw": 300, "storm": 300, "dodge": 300, "auto": 240, "wake": 70,
         "title2": 1000, "aura2": 1000, "move2": 980, "slash2": 960, "dash2": 940, "rampage2": 920, "air2": 880, "white2": 840, "last2": 820, "dodge2": 780, "down2": 60}
FOLK = {"jump": [(1.8, -1), (2.6, -1)], "slash": [(3.0, -1), (5.8, -1), (8.7, -1)], "dash": [(2.7, -1), (4.1, 1), (5.4, -1)], "draw": [(2.8, -1), (4.4, 1), (6.0, -1)],
        "storm": [(-6.9, 1), (-4.7, 1), (-2.4, 1), (2.4, -1), (4.6, -1), (7.0, -1)], "dodge": [(2.7, -1), (6.3, -1)], "auto": [(5.0, -1), (12.0, -1)],
        "wake": [(2.7, -1), (-2.9, 1)], "slash2": [(3.0, -1), (6.8, -1), (9.4, -1)], "dash2": [(3.0, -1), (4.8, 1), (6.6, -1)], "rampage2": [(2.8, -1), (4.6, -1), (-2.6, 1), (6.4, -1)],
        "air2": [(2.0, -1), (4.1, -1), (6.2, -1), (-2.2, 1), (-4.3, 1), (-6.3, 1)], "white2": [(2.4, -1), (4.4, -1), (-2.7, 1)], "last2": [(-6.4, 1), (-3.6, 1), (2.2, -1), (4.4, -1), (6.7, -1)],
        "dodge2": [(3.0, -1), (6.6, -1)], "down2": [(2.9, -1)]}
WITH_GUN = {"dodge": [0, 1], "wake": [0, 1], "dodge2": [0, 1], "down2": [0]}
if os.environ.get("FOLK"): FOLK[SC] = [(float(q), -1) for q in os.environ["FOLK"].split(",")]
for x, o in FOLK.get(SC, []): Living(x, own=o, name="Living melon")
start(); secs(2.5)
for i in WITH_GUN.get(SC, []): gunner(LIVINGS[i])
S_ = St(); S_["hp"] = START.get(SC, 300)
if TWO: S_["drainAt"] = S_["t"] + {"title2": 99, "aura2": 2.3}.get(SC, 99)
FR = []; CAM = dict(x=None, z=200.0, soft=1.0, dx=0.0, zs=.06); BAND = 170 / 1.5
def rec(sec, cx=None, z=None, each=None):
    for i in range(int(round(sec * FPS))):
        if each: each(i / FPS)
        frame(); S = St(); A = S["A"]; want = (A["x"] + CAM["dx"]) if cx is None else cx
        CAM["x"] = want if CAM["x"] is None else CAM["x"] + (want - CAM["x"]) * CAM["soft"]
        if z: CAM["z"] += (z - CAM["z"]) * CAM["zs"]
        C = S["cam"]; Z = 360 / CAM["z"]; low = BAND / CAM["z"]; ox, oy = (0, 0) if C["on"] else (C["ox"], C["oy"])
        if not C["on"]: G["__CAM"][1], G["__CAM"][2], G["__ZOOM"] = CAM["x"] + ox, Z - low + oy, Z
        f = dict(s=snap() + extras(), cx=round(CAM["x"] + ox, 4), z=round(CAM["z"], 2), low=round(low - oy, 4), form=int(S["phase"]), hp=round(S["hp"], 1), act=S["act"]["kind"] if S["act"] is not None else "",
                 btn=[b for b in range(1, 11) if G["__BTN"]["b%d" % b]], stick=round(G["__JX"], 2) if G["__JA"] == 1 or not KEEPS else 0, snd=voices(), me=round(A["x"], 3), cut=int((S["blades"]["fired"] or 0) if S["blades"] is not None else 0))
        if C["on"]: f["cam"] = [round(G["__CAM"][1], 4), round(G["__CAM"][2], 4), round(G["__ZOOM"], 4)]
        FR.append(f)
def plan(*todo):
    """does things at their time: (second, what)"""
    L = sorted(todo, key=lambda q: q[0])
    def e(t):
        while L and t >= L[0][0]: L.pop(0)[1]()
    return e
def tap(b, at, hold=.09): return [(at, lambda: G["__BTN"].__setitem__(b, True)), (at + hold, lambda: G["__BTN"].__setitem__(b, False))]
def shots(i, dmg, at, part=0): return [(at, lambda: fire(LIVINGS[i], dmg, part))]
X = St()["A"]["x"]
if SC == "title2": CAM.update(z=205, zs=.010); rec(4.0, cx=X - 1.45, z=228)
if SC == "walk": CAM.update(z=262, soft=.09, dx=.5); rec(3.9, each=plan((.45, lambda: stick(1.0)), (3.1, lambda: stick(0))))
if SC == "run": CAM.update(z=205, soft=.17, dx=.0); rec(4.1, each=plan(*tap("b7", .35), (.75, lambda: stick(1.0)), (2.0, lambda: stick(-1.0)), (3.1, lambda: stick(0))))
if SC == "jump": CAM.update(z=122, soft=.12, dx=.6); stick(1.0); secs(.5); rec(2.7, each=plan(*tap("b5", .35), (1.9, lambda: stick(0))))
if SC == "slash": CAM.update(z=170, soft=.10, dx=1.3); rec(5.2, each=plan(*tap("b1", .4), *tap("b1", 1.95), *tap("b1", 3.5)))
if SC == "dash": CAM.update(z=128); rec(2.3, cx=X + 3.9, each=plan(*tap("b2", .45)))
if SC == "draw": CAM.update(z=130); rec(4.3, cx=X + 3.9, each=plan(*tap("b3", .4)))
if SC == "storm": CAM.update(z=80); rec(5.3, cx=X + .1, each=plan(*tap("b4", .4)))
if SC == "dodge": CAM.update(z=172); rec(3.5, cx=X + 2.75, each=plan(*shots(0, 40, .5), *shots(1, 45, 1.9)))
if SC == "auto": CAM.update(z=132, soft=.08, dx=.8); rec(7.0, each=plan(*tap("b6", .4)))
if SC == "wake":
    CAM.update(z=205, zs=.02); St()["cd"]["dodge"] = St()["t"] + 3; rec(1.0, cx=X, each=plan(*shots(0, 40, .3), *shots(1, 40, .75))); rec(5.0, cx=X, z=232)
if SC == "aura2": CAM.update(z=345, zs=.016); rec(4.4, cx=X + .1, z=216)
if SC == "move2": CAM.update(z=205, soft=.15); rec(4.0, each=plan((.3, lambda: stick(1.0)), *tap("b7", 1.5), (3.2, lambda: stick(0))))
if SC == "slash2": CAM.update(z=116); rec(3.0, cx=X + 4.6, each=plan(*tap("b1", .4)))
if SC == "dash2": CAM.update(z=107); rec(2.7, cx=X + 4.5, each=plan(*tap("b2", .4)))
if SC == "rampage2": CAM.update(z=101); rec(4.0, cx=X + .5, each=plan(*tap("b9", .4)))
if SC == "air2": CAM.update(z=93); rec(6.9, cx=X, each=plan(*tap("b10", .4)))
if SC == "white2": CAM.update(z=128); [crate_at(X + q) for q in (1.5, 3.4, 5.5, -1.7, -4.4)]; secs(.5); rec(5.3, cx=X + .6, each=plan(*tap("b8", .4)))
if SC == "last2":
    CAM.update(z=128); [crate_at(X + q) for q in (1.2, 3.3, 5.6, -1.6, -4.9, -7.2)]; secs(.5); rec(10.2, cx=X + .3, each=plan(*tap("b8", .3)))
if SC == "dodge2": CAM.update(z=146); rec(3.0, cx=X + 3.1, each=plan(*shots(0, 40, .5), *shots(1, 40, 1.55)))
if SC == "down2":
    CAM.update(z=200); St()["cd"]["dodge"] = St()["t"] + 3; rec(5.6, cx=X, each=plan(*shots(0, 80, .4), *tap("b1", 3.9)))
os.makedirs('yoru/show/film', exist_ok=True); json.dump(FR, open('yoru/show/film/%s.json' % (os.environ.get('OUT') or SC), 'w'))
print('\n'.join('LOG ' + l for l in logs()[-40:]))
print(SC, len(FR), "pictures = %.1f s" % (len(FR) / 60), "| errors", errors()[:2], "| he is at %.2f" % St()["A"]["x"], "| health", FR[0]["hp"], "->", FR[-1]["hp"], "| form", FR[-1]["form"], "| cut apart", [getattr(getattr(b, "doll", None), "n", 0) for b in LIVINGS], "| acts", [k for k in dict.fromkeys(f["act"] for f in FR) if k])
