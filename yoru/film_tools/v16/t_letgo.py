# THE JUMPS BY HIMSELF: what happened in the user's video, played again. The stick keeps its last direction after it is let go (KEEPS=1), the floor has friction (RUB=13).
# CASE: act = the game tells whether the stick is held; fingers = it does not, but it tells how many fingers are down; none = it tells neither
import os
os.environ.setdefault("KEEPS", "1"); os.environ.setdefault("RUB", "14")
exec(open('yoru/world.py').read())
CASE = os.environ.get("CASE", "act")
start(); secs(2.5)
if CASE != "act": G["__JA"] = None
if CASE == "none": r._lua.execute("input = nil")
X = lambda: St()["A"]["x"]
def watch(sec):
    """how high he gets, how far he goes, how often he leaves the ground"""
    x0, hi, ups, was = X(), 0, 0, False
    for _ in range(int(sec * FPS)):
        frame(); y = St()["walker"]["y"] - St()["walker"]["h"] / 2; hi = max(hi, y); up = y > .05
        if up and not was: ups += 1
        was = up
    return hi, abs(X() - x0), ups
def wiggle(x, y, sec):
    """a thumb is never quite still"""
    for i in range(int(sec * FPS)): stick(x + .01 * math.sin(i * .9), y + .01 * math.cos(i * 1.3)); frame()
lim = .7 if CASE == "none" else .1
wiggle(-.30, -.95, .5); stick(0); secs(lim); hi, far, ups = watch(6)
check("0:27.9 pulled down and a little left, let go: he stays on the ground", hi < .02 and ups == 0, "highest %.2f m, %d jumps, went %.2f m" % (hi, ups, far))
wiggle(-.6, -.55, .4); stick(0); secs(lim + .25); hi, far, ups = watch(5)
check("0:49.4 pushed left for a moment, let go: he stops", far < .05 and hi < .02, "highest %.2f m, %d jumps, went %.2f m" % (hi, ups, far))
wiggle(.24, .05, .3); hi, far, ups = watch(.01); a = X()
for i in range(int(3 * FPS)): stick(.24 + .01 * math.sin(i * .9), .05); frame()
check("pushed only a little: he walks slowly instead of standing there", .8 < abs(X() - a) < 4.5 and St()["walker"]["y"] < .2, "%.2f m/s" % (abs(X() - a) / 3)); stick(0); secs(1)
a = X(); wiggle(1, .0, 2.0); print("        all the way with this friction: %.2f m/s" % ((X() - a) / 2.0)); stick(0); secs(1)
wiggle(.45, .88, .8); stick(0); secs(lim); hi, far, ups = watch(1.5); check("pushed up: no jump either", hi < .02, "highest %.2f m" % hi)
b0 = St()["jumpT"]; press("b5"); hi, far, ups = watch(1.6); check("the JUMP button: he jumps", 1.5 < hi < 3.2 and ups == 1, "highest %.2f m, %d jump" % (hi, ups))
# a wall in front of him, and the stick held against it
WALL.append((X() + 1.2, X() + 3.0)); hi = ups = 0; was = False
for i in range(int(6 * FPS)):
    stick(.97 + .01 * math.sin(i * .9), 0); frame(); y = St()["walker"]["y"] - St()["walker"]["h"] / 2; hi = max(hi, y); up = y > .05; ups += up and not was; was = up
check("he walks against a wall for 6 s: only a tiny step, twice at most", hi < .2 and ups <= 2, "highest %.2f m, %d times" % (hi, ups)); stick(0); WALL.clear(); secs(1)
finish("LET GO, case %s" % CASE)
