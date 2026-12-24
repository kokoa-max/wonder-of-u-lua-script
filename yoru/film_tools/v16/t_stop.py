# HIS BODY STOPS WHEN HE IS HURT: t_stop.py  (CHIP=..., CASE=walk | run | push | fire | moves | off, SET ...)
import os
CASE = os.environ.get("CASE", "walk")
os.environ["SET"] = (os.environ.get("SET", "") + ";DODGE_ON=false" + (";HURT_STOP=0" if CASE == "off" else "")).strip(";")
os.environ.setdefault("RUB", "14")
exec(open('yoru/world.py').read())
start(); secs(2.5)
X = lambda: St()["A"]["x"]; S0 = lambda: St()
def go(sec):
    q = []
    for _ in range(int(round(sec * FPS))): frame(); q.append(X())
    return q
if CASE in ("walk", "run", "off"):
    if CASE == "run": press("b7"); secs(.3)
    stick(1.0); go(1.5); a = go(.5); v0 = (a[-1] - a[0]) / .5 / (1 - 1 / len(a)); shot(20, 0); q = go(1.4)
    at = lambda t: q[int(round(t * FPS)) - 1]; v1 = (q[-1] - q[-20]) / (19 / FPS); go_on = next((i / FPS for i in range(int(.1 * FPS), len(q)) if q[i] - at(.30) > .06), None)
    if CASE == "off": check("HURT_STOP = 0: he walks on", at(.38) - at(.10) > .2 * v0, "%.2f m" % (at(.38) - at(.10)))
    else:
        check("he stops at once", at(.38) - at(.08) < .03 and at(.38) - a[-1] < .4, "%.2f m to go before he stands (he was %.2f m/s quick), then %.3f m until 0.38 s" % (at(.08) - a[-1], v0, at(.38) - at(.08))); check("for about 0.38 seconds", go_on is not None and .36 < go_on < .56, "on his way again after %s s" % go_on)
        check("then he goes on by himself (the stick is still held)", v1 > .8 * v0, "%.2f m/s" % v1); check("he took the damage", St()["hp"] < 300, St()["hp"])
elif CASE == "push":
    shot(20, 0); frames(3); x0 = X(); w0 = St()["walker"]["e"]["_id"]
    body = w.entities.get(int(w0)); body.velocity_x = 6.0; G["__VEL"][int(w0)] = r._lua.table(6.0, 0.0); frames(16)
    check("something that pushes him while he is hurt hardly moves him", abs(X() - x0) < .35, "%.2f m after a push of 6 m/s" % (X() - x0))
elif CASE == "fire":
    stick(1.0); go(1.5); a = go(1.0); free = a[-1] - a[0]; x0 = X(); n = 0
    for _ in range(int(4 * FPS)):
        if n % 6 == 0: shot(5, n // 6 % 2)
        n += 1; frame()
        if St()["down"] or St()["phase"] == 2: break
    t = n / FPS; d = X() - x0; check("under constant fire he still gets along", d > .25 * free * t and d < .8 * free * t, "%.1f m in %.1f s (free: %.1f)" % (d, t, free * t))
elif CASE == "moves":
    stick(1.0); go(1.0); shot(20, 0); frames(4); x0 = X(); press("b2", 4); go(.35); check("DASH works while he is hurt", X() - x0 > 3, "%.1f m" % (X() - x0)); stick(0); secs(2.0)
    press("b1", 4); go(.15); k0 = St()["act"] and St()["act"]["kind"]; shot(20, 0); go(.1); k1 = St()["act"] and St()["act"]["kind"]; check("an attack goes on when he is hit", k0 == "slash" and k1 == "slash", (k0, k1)); secs(2.5)
    shot(20, 0); frames(4); press("b1", 4); go(.1); k = St()["act"] and St()["act"]["kind"]; check("an attack can be begun while he is hurt", k == "slash", k); secs(2.5)
    stick(1.0); go(1.0); shot(2, 0); q = go(.5); check("a scratch (2) does not stop him", min(q[i] - q[i - 1] for i in range(1, len(q))) > .004, "%.3f m a picture at least" % min(q[i] - q[i - 1] for i in range(1, len(q))))
finish("STOP (%s)" % CASE)
