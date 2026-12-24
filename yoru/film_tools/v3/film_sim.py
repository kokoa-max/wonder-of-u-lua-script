# plays one scene of the film in the test world and writes down what is seen: film_sim.py <scene>
import sys, json, os
SC_ = sys.argv[1]
exec(open('yoru/world.py').read())
SETUP = {"stand": [], "walk": [], "run": [], "jump": [], "slash": [3.2], "dash": [3.2, 5.0], "draw": [3.2, 5.0], "storm": [3.2], "dodge": [3.0], "down": [2.4]}
for i, x in enumerate(SETUP[SC_]): Living(x, own=1 if i % 2 == 0 else -1, name="Living melon")
start(); secs(2.5)
FR = []; CAM = dict(x=None, z=300.0, low=.30, soft=1.0, dx=0.0)
def rec(sec, cap, cx=None, z=None, low=None, each=None):
    for i in range(int(round(sec * FPS))):
        if each: each(i / FPS)
        frame(); A = St()["A"]; want = (A["x"] + CAM["dx"]) if cx is None else cx
        CAM["x"] = want if CAM["x"] is None else CAM["x"] + (want - CAM["x"]) * CAM["soft"]
        if z: CAM["z"] += (z - CAM["z"]) * .06
        FR.append(dict(s=snap(), cap=cap, cx=round(CAM["x"], 4), z=round(CAM["z"], 2), low=low if low is not None else CAM["low"]))
def tap(b): G["__BTN"][b] = True; rec.n = 4
def let(b): G["__BTN"][b] = False
def button(b, sec, cap, **k):
    G["__BTN"][b] = True; n = [0]
    def e(t):
        if t > .08: G["__BTN"][b] = False
    rec(sec, cap, each=e, **k)
if SC_ == "stand": CAM["z"] = 400; rec(1.6, "Yoru")
if SC_ == "walk": CAM.update(z=330, low=.26); stick(.45); secs(.5); CAM["x"] = None; rec(2.6, "Joystick half way: he walks")
if SC_ == "run":
    CAM.update(z=290, low=.26, soft=.35); stick(1.0); secs(.6); CAM["x"] = None; rec(.7, "RUN on: the same walk, far quicker"); G["__BTN"]["b7"] = True; rec(.12, "RUN on: the same walk, far quicker"); G["__BTN"]["b7"] = False
    rec(1.9, "RUN on: the same walk, far quicker"); stick(0); rec(1.0, "Joystick let go: he stops")
if SC_ == "jump": CAM.update(z=215, low=.24); button("b5", 1.9, "JUMP")
if SC_ == "slash": CAM.update(z=250, low=.26); rec(.35, "SLASH: three cuts, his afterimages repeat them", cx=2.5); button("b1", 1.7, "SLASH: three cuts, his afterimages repeat them", cx=2.5)
if SC_ == "dash": CAM.update(z=175, low=.26); rec(.35, "DASH: through everyone in his way", cx=3.6); button("b2", 1.7, "DASH: through everyone in his way", cx=3.6)
if SC_ == "draw": CAM.update(z=175, low=.26); rec(.3, "DRAW: they are cut when the sword clicks shut", cx=3.6); button("b3", 2.9, "DRAW: they are cut when the sword clicks shut", cx=3.6)
if SC_ == "storm": CAM.update(z=215, low=.26); rec(.3, "STORM: it is held still until his last cut", cx=2.8); button("b4", 3.4, "STORM: it is held still until his last cut", cx=2.8)
if SC_ == "dodge":
    CAM.update(z=250, low=.26); rec(.6, "A hit only finds an afterimage, he is behind them", cx=2.0); shot(40, 0); rec(1.4, "A hit only finds an afterimage, he is behind them", cx=2.0)
if SC_ == "down":
    CAM.update(z=250, low=.26); k = 0
    while not St()["down"] and k < 40: shot(60, k % 2); secs(0.25); k += 1
    c = "At 0 health he falls. Any button brings him back"; CAM["x"] = None; X = St()["A"]["x"]; rec(2.1, c, cx=X); secs(.5); button("b1", 1.3, c, cx=X)
json.dump(FR, open('yoru/film/%s.json' % SC_, 'w'))
print(SC_, len(FR), "pictures | errors", errors()[:2], "| he is at %.2f" % St()["A"]["x"])
