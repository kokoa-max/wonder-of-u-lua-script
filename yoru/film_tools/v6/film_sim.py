# plays one scene of the film in the test world and writes down what is seen: film_sim.py <scene>
import sys, json, os
SC_ = sys.argv[1]; TWO = SC_.endswith('2') or SC_ == 'white'
if TWO: os.environ['SET'] = (os.environ.get('SET', '') + ';START_PHASE2=true').strip(';')
S1_ = SC_[:-1] if SC_.endswith('2') else SC_
exec(open('yoru/world.py').read())
SETUP = {"stand": [], "walk": [], "run": [], "jump": [], "slash": [3.2], "dash": [3.2, 5.0], "draw": [3.2, 5.0], "storm": [-9.5, -5.6, 2.6, 5.4, 8.0, 10.6], "dodge": [3.0], "down": [2.4], "wake": [2.2, -3.0], "white": [2.8, 4.1, -3.2, -7.0]}
if TWO: SETUP.update(draw=[3.0, 4.6, -2.8], storm=[2.0, 4.6, 7.4, -2.6, -5.4], slash=[3.2, 9.0, 13.0], dash=[4.2, 7.0])
for i, x in enumerate(SETUP[S1_]): Living(x, own=1 if i % 2 == 0 else -1, name="Living melon")
start(); secs(2.5)
FR = []; CAM = dict(x=None, z=300.0, low=.30, soft=1.0, dx=0.0)
def rec(sec, cap, cx=None, z=None, low=None, each=None):
    for i in range(int(round(sec * FPS))):
        if each: each(i / FPS)
        frame(); A = St()["A"]; want = (A["x"] + CAM["dx"]) if cx is None else cx
        CAM["x"] = want if CAM["x"] is None else CAM["x"] + (want - CAM["x"]) * CAM["soft"]
        if z: CAM["z"] += (z - CAM["z"]) * .06
        # what the camera adds: the tremble of a hit, or (white cut) his own camera
        C = St()["cam"]; L = low if low is not None else CAM["low"]; Z = 720 / 2 / CAM["z"]; ox, oy = (0, 0) if C["on"] else (C["ox"], C["oy"])
        if not C["on"]: G["__CAM"][1], G["__CAM"][2], G["__ZOOM"] = CAM["x"] + ox, Z - L + oy, Z
        FR.append(dict(s=snap(), cap=cap, cx=round(CAM["x"] + ox, 4), z=round(CAM["z"], 2), low=round(L - oy, 4), form=2 if G["outputs"]["num"]["form2"] == 1 else 1))
        if C["on"]: FR[-1]["cam"] = [round(G["__CAM"][1], 4), round(G["__CAM"][2], 4), round(G["__ZOOM"], 4)]
def tap(b): G["__BTN"][b] = True; rec.n = 4
def let(b): G["__BTN"][b] = False
def button(b, sec, cap, **k):
    G["__BTN"][b] = True; n = [0]
    def e(t):
        if t > .08: G["__BTN"][b] = False
    rec(sec, cap, each=e, **k)
if S1_ == "stand": CAM["z"] = 400; rec(1.6, "Yoru")
if S1_ == "walk": CAM.update(z=330, low=.26); stick(1.0); secs(.8); CAM["x"] = None; rec(2.6, "He walks, twice as quick as before")
if S1_ == "run":
    CAM.update(z=290, low=.26, soft=.35); stick(1.0); secs(.6); CAM["x"] = None; rec(.7, "RUN on: the same walk, far quicker"); G["__BTN"]["b7"] = True; rec(.12, "RUN on: the same walk, far quicker"); G["__BTN"]["b7"] = False
    rec(1.9, "RUN on: the same walk, far quicker"); stick(0); rec(1.0, "Joystick let go: he stops")
if S1_ == "jump": CAM.update(z=215, low=.24); button("b5", 1.9, "JUMP")
if SC_ == "slash": CAM.update(z=250, low=.26); rec(.35, "SLASH: three cuts, his afterimages repeat them", cx=2.5); button("b1", 1.7, "SLASH: three cuts, his afterimages repeat them", cx=2.5)
if SC_ == "dash": CAM.update(z=175, low=.26); rec(.35, "DASH: through everyone in his way", cx=3.6); button("b2", 1.7, "DASH: through everyone in his way", cx=3.6)
if SC_ == "draw": CAM.update(z=175, low=.26); rec(.3, "DRAW: they are cut when the sword clicks shut", cx=3.6); button("b3", 2.9, "DRAW: they are cut when the sword clicks shut", cx=3.6)
if SC_ == "storm": CAM.update(z=52, low=.24); c = "STORM: everybody within 12 metres"; rec(.35, c, cx=.6); button("b4", 4.6, c, cx=.6)
if S1_ == "dodge":
    CAM.update(z=250, low=.26); rec(.6, "A hit only finds an afterimage, he is behind them", cx=2.0); shot(40, 0); rec(1.4, "A hit only finds an afterimage, he is behind them", cx=2.0)
if SC_ == "down":
    CAM.update(z=250, low=.26); k = 0
    while not St()["down"] and k < 40: shot(60, k % 2); secs(0.25); k += 1
    c = "At 0 health he falls. Any button brings him back"; CAM["x"] = None; X = St()["A"]["x"]; rec(2.1, c, cx=X); secs(.5); button("b1", 1.3, c, cx=X)
if SC_ == "wake":
    CAM.update(z=300, low=.26); k = 0
    while St()["phase"] != 2 and not (St()["act"] and St()["act"]["kind"] == "wake") and k < 40: shot(60, k % 2); secs(0.12); k += 1
    CAM["x"] = None; X = St()["A"]["x"]; rec(4.3, "Health at 0: his second phase", cx=X)
if SC_ == "slash2": CAM.update(z=105, low=.26); c = "SLASH: five cuts, and two more that fly off"; rec(.3, c, cx=6.0); button("b1", 2.3, c, cx=6.0)
if SC_ == "dash2": CAM.update(z=112, low=.26); c = "DASH: through everybody, and back through them again"; rec(.3, c, cx=5.0); button("b2", 1.9, c, cx=5.0)
if SC_ == "draw2": CAM.update(z=120, low=.26); c = "RAMPAGE: back and forth through everybody"; rec(.3, c, cx=1.4); button("b9", 3.2, c, cx=1.4)
if SC_ == "storm2": CAM.update(z=88, low=.24); c = "AIR CUTS: he sits and cuts to both sides"; rec(.3, c, cx=1.0); button("b10", 6.2, c, cx=1.0)
if SC_ == "white": CAM.update(z=128, low=.6); c = "WHITE CUT"; [crate_at(x) for x in (5.3, 5.9, -4.4)]; secs(.5); rec(.3, c, cx=.6); button("b8", 4.6, c, cx=.6)
json.dump(FR, open('yoru/film/%s.json' % SC_, 'w'))
print(SC_, len(FR), "pictures | errors", errors()[:2], "| he is at %.2f" % St()["A"]["x"])
