# the joystick: he walks, stops when it is let go, turns at once, runs only while RUN is on
import sys
exec(open('yoru/world.py').read())
start(); secs(2.5)
X = lambda: St()["A"]["x"]
def speed(sec): a = X(); secs(sec); return (X() - a) / sec
def press7(): G["__BTN"]["b7"] = True; frames(4); G["__BTN"]["b7"] = False; frames(4)
WALK = float(re.search(r"WALK_SPEED\s*=\s*([\d.]+)", SRC).group(1)); stick(1); secs(.5); v = speed(1); check("pushed all the way: he walks", .85 * WALK < v < 1.08 * WALK, "%.2f m/s" % v)
stick(.4); secs(.5); v = speed(1); check("pushed a little: he walks slower", 1.2 < v < 1.75, "%.2f m/s" % v)
stick(1); secs(.5); stick(0); secs(.25); v = speed(.5); check("let go: he stands still after a quarter second", abs(v) < .03, "%.3f m/s" % v)
stick(-1); secs(.25); v = speed(.5); check("the other way: he turns at once", v < -.85 * WALK and St()["face"] == -1, "%.2f m/s" % v)
stick(0); secs(.4); press7(); check("RUN is on", St()["running"] is True, logs()[-1]); v = speed(.4); check("RUN alone does not move him", abs(v) < .03)
stick(1); secs(.4); v = speed(.6); check("pushed all the way with RUN: he runs", 9 < v < 10.5, "%.2f m/s" % v)
stick(.3); secs(.4); v = speed(.6); check("pushed a little with RUN: half as quick", 4.5 < v < 7, "%.2f m/s" % v)
stick(1); secs(.4); a = X(); stick(0); secs(.3); b = X(); v = speed(.5); check("let go at a full run: he stops", abs(v) < .05, "%.2f m to stop, then %.3f m/s" % (b - a, v))
stick(1); secs(.4); stick(-1); secs(.3); v = speed(.4); check("the other way at a full run: he turns", v < -8, "%.2f m/s" % v)
stick(0); secs(.5); press7(); check("RUN again: off", St()["running"] is False, logs()[-1]); stick(1); secs(.6); v = speed(.6); check("he walks again", .85 * WALK < v < 1.08 * WALK, "%.2f m/s" % v)
stick(0); secs(.4); press("b6"); secs(.4); check("AUTO is on", St()["auto"] is True); stick(.6); secs(.2); check("the joystick takes control back", St()["auto"] is False); stick(0)
finish("STICK at %d pictures" % FPS)
