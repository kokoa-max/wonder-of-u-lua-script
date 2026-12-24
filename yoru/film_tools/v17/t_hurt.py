# the hurt frame (since version 17 it is one single picture) under all conditions: env CASE = single | gun | walk | small | dodge | act | down | wake | off | two
import os
CASE = os.environ.get("CASE", "single"); X_ = {"off": "HURT_FRAME=false;", "two": "START_PHASE2=true;", "gun": "HEALTH=4000;", "walk": "HEALTH=4000;", "act": "HEALTH=4000;"}.get(CASE, "")
os.environ["SET"] = ("" if CASE in ("dodge", "gun") else "DODGE_ON=false;") + X_ + os.environ.get("SET", "")
if os.environ.get("CASE") == "walk": os.environ["SET"] = (os.environ.get("SET", "") + ";HURT_STOP=0").strip(";")      # (since version 16 a hit stops him: yoru/v16/t_stop.py; here only the pose is looked at)
exec(open('yoru/world.py').read()); exec(open('yoru/draw.py').read()); exec(open('yoru/naked.py').read())
m = Living(3.0, own=1, name="Living melon"); start(SRC + "\n__yoru_p = function() return P.lean, P.head, P.a1, P.st, S.painT, S.t, (S.oneFrame == 'hurt') and 1 or 0, K.frame.x, K.frame.tilt, K.frame.wide, S.act and 1 or 0 end\n"); secs(2.5)
def go(b): G["__BTN"][b] = True; frames(2); G["__BTN"][b] = False
P_ = lambda: list(r._lua.eval("(function() return { __yoru_p() } end)()").values())
rest = P_()[:3]; worst = 0
skip = 3 if CASE == 'down' else 0      # (the first pictures of the fall are torn by his glitch, as in version 6)
def bare():
    global worst, skip
    if skip: skip -= 1; return
    A = St()['A']; worst = max(worst, naked(snap(), A['x'], A['y'])[0])
def watch(n, each=None):
    o = []
    for k in range(n):
        if each: each(k)
        frame(); o.append(P_()); bare()
    return o
def frames_of(o): return ''.join('H' if q[6] == 1 else '.' for q in o)
if CASE in ("single", "two"):
    shot(40); o = watch(60); s = frames_of(o); n = s.count('H'); k1 = s.index('H') if n else 0; H = [q for q in o if q[6] == 1]
    check("one still frame, in one piece, 0.38 seconds long", s.strip('.') == 'H' * n and 21 <= n <= 25, s); check("it is there right after the hit", k1 <= 2, k1)
    check("the blow throws it back and squashes it at once", H and abs(H[0][7]) > .03 and H[0][9] > 1.05 and max(q[9] for q in H) > 1.08, [round(v, 3) for v in H[0][7:10]] if H else None)
    check("...and then it stands still", H and all(abs(q[7]) < .012 and abs(q[9] - 1) < .03 and abs(q[8]) < 3 for q in H[-8:]), [round(v, 3) for v in H[-1][7:10]] if H else None)
    check("then he stands as before", max(abs(a - b) for a, b in zip(o[-1][:3], rest)) < 3, [round(v, 1) for v in o[-1][:3]])
if CASE == "gun":
    h = St()["hp"]; o = watch(240, lambda k: shot(8, k // 5 % 2) if k % 5 == 0 else None); s = frames_of(o); print("  ", s); check("under fire (12 shots a second) the frame comes again and again, with pauses", s.count('H') > 80 and 4 <= s.count('.H') <= 8, (s.count('H'), s.count('.H'), h - St()["hp"])); check("he still dodges", St()["n"]["dodges"] >= 1, St()["n"]["dodges"])
    secs(1.5); check("afterwards he stands as before", abs(P_()[0] - rest[0]) < 3)
if CASE == "walk":
    stick(1); secs(1); x0 = St()["A"]["x"]; o = watch(120, lambda k: shot(8, 0) if k % 10 == 0 else None); v = (St()["A"]["x"] - x0) / 2; check("he walks on just as fast while he is hit", v > 1.8, round(v, 2)); check("and flinches", 'H' in frames_of(o), frames_of(o)[:60]); check("his legs go on walking", max(q[3] for q in o) < .3, max(q[3] for q in o)); stick(0); secs(.8)
if CASE == "small": shot(2); s = frames_of(watch(40)); check("a hit of 2 does not show it", 'H' not in s, s)
if CASE == "dodge": shot(40); s = frames_of(watch(40)); check("a hit he dodges does not show it", 'H' not in s and St()["hp"] == 300 and St()["n"]["dodges"] == 1, (s, St()["hp"])); shot(40); s = frames_of(watch(40)); check("the next one, too soon after it, does", 'H' in s, s)
if CASE == "act":
    for b, nm, t in (("b1", "slash", 1.3), ("b2", "dash", 1.2), ("b3", "draw", 2.9), ("b4", "storm", 4.2)):
        n0 = St()["n"]["cuts"]; go(b); o = watch(round(t * 60), lambda k: shot(6, k % 2) if k % 6 == 0 else None); secs(1.0); check("%s goes on although he is hit" % nm, St()["act"] is None and (St()["n"]["cuts"] > n0 or nm in ("dash",)), (St()["n"]["cuts"] - n0, frames_of(o).count('H')))
        check("%s: no still frame in the middle of it" % nm, not any(q[6] == 1 and q[10] == 1 for q in o), frames_of(o))
        A = St()["A"]
        for n, e in m.p.items(): e.position_x = A["x"] + 3 + SK[n][0]; e.position_y = .61 + SK[n][1]; G["__VEL"][e.entity_id] = None; G["__FRZ"][e.entity_id] = None; G["__HP"][e.entity_id] = None
        secs(.6)
if CASE == "down": St()["phase"] = 2; St()["hp"] = 5; shot(40); s = frames_of(watch(30)); check("the last hit: he falls, no hurt frame", St()["down"] and 'H' not in s, s)
if CASE == "wake": St()["hp"] = 5; shot(40); s = frames_of(watch(30)); check("the hit that wakes his second form: no hurt frame", 'H' not in s and (St()["act"] and St()["act"]["kind"] == "wake"), s)
if CASE == "off": shot(40); o = watch(40); check("HURT_FRAME = false: his jointed body flinches instead", 'H' not in frames_of(o) and min(q[0] for q in o) < rest[0] - 4 and max(q[1] for q in o) > 12, (min(q[0] for q in o), rest[0], max(q[1] for q in o)))
check("the robe covers his legs all the time", worst < 12, round(worst, 1)); finish("HURT " + CASE)
