# HE BLEEDS OUT IN HIS SECOND FORM: t_bleed.py  (CHIP=..., CASE=clock | walk | run | moves | white | die | first | wake | life | auto | off | dodge)
import os as os_; HP2 = int(os_.environ.get("HP2", "3000"))
import os
CASE = os.environ.get("CASE", "clock")
ADD = {"first": "", "wake": "DODGE_ON=false", "die": "START_PHASE2=true", "life": "START_PHASE2=true;DRAIN_EVERY=0.25", "white": "START_PHASE2=true;WHITE_COOLDOWN=0.1", "last": "START_PHASE2=true;WHITE_COOLDOWN=0.1;LAST_AFTER=1", "auto": "START_PHASE2=true;START_AUTO=true;DRAIN_EVERY=1",
       "off": "START_PHASE2=true;" + os.environ.get("HOW", "DRAIN=0")}.get(CASE, "START_PHASE2=true")
if "DRAIN_EVERY" not in open(os.environ.get("CHIP", "/home/user/yoru/yoru.lua")).read(): ADD = ";".join(q for q in ADD.split(";") if "DRAIN" not in q)      # (version 20)
os.environ["SET"] = (os.environ.get("SET", "") + ";" + ADD).strip(";")
os.environ.setdefault("RUB", "14")
exec(open('yoru/world.py').read())
if CASE in ("moves", "auto", "white", "last"): [Living(x, own=1 if i % 2 else -1, name="Living melon") for i, x in enumerate((3.0, 5.0, -4.0))]
start(); S = St
hp = lambda: float(S()["hp"]); now = lambda: float(S()["t"])
def watch(sec, each=None):
    """plays on; gives every loss of health: (his clock, how much)"""
    out, h = [], hp()
    for i in range(int(round(sec * FPS))):
        frame(); q = hp()
        if q != h: out.append((now(), h - q)); h = q
        if each: each(i / FPS)
    return out
def even(L, every, most=.06): return all(abs(L[i][0] - L[i - 1][0] - every) < most for i in range(1, len(L)))
kind = lambda: S()["act"] and S()["act"]["kind"]
if CASE == "clock":
    secs(.5); check("he has %d health" % HP2, hp() == HP2, hp()); L = watch(21)
    check("he loses 20 every 3 seconds", len(L) in (6, 7) and all(d == 20 for _, d in L) and even(L, 3), [(round(t, 2), d) for t, d in L]); check("no dodge is used up", S()["n"]["dodges"] == 0); check("he keeps standing in his own pose", not S()["oneFrame"])
elif CASE in ("walk", "run"):
    secs(2.0)
    if CASE == "run": press("b7")
    stick(1.0); secs(2.0); V = []; F = []; x0 = [S()["A"]["x"]]
    def each(t): x = S()["A"]["x"]; V.append(x - x0[0]); x0[0] = x; F.append(S()["oneFrame"])
    L = watch(10, each); m = sorted(V)[len(V) // 2]
    check("he bleeds while he goes", len(L) >= 3, L); check("it never stops or slows him", min(V) > .75 * m, "slowest picture %.4f m, usual %.4f m" % (min(V), m))
    if CASE == "run": check("his run frame stays", all(f == "run" for f in F), set(map(str, F)))
elif CASE == "moves":
    n = 0
    for b, k in (("b1", "slash"), ("b2", "dash"), ("b9", "rampage"), ("b10", "sit")):
        secs(2.4); S()["drainAt"] = now() + (.35 if k != "dash" else .03); h0 = hp(); press(b, 4); K_ = []
        L = watch(4.8, lambda t: K_.append(kind())); own = [i for i, q in enumerate(K_) if q == k]
        check("%s goes on while he bleeds" % k.upper(), len(L) >= 1 and own and own[-1] - own[0] + 1 == len(own), "%d losses, the move takes %.2f s" % (len(L), len(own) / FPS)); n += len(L)
elif CASE == "white":
    secs(1.0); S()["drainAt"] = now() + .25; press("b8", 4); K_ = []; L = watch(6.5, lambda t: K_.append(kind())); T_ = [i / FPS for i, q in enumerate(K_) if q == "white"]
    check("the white cut plays", len(T_) > 60, "%.2f s" % (len(T_) / FPS)); check("his blood waits until it is over", len(L) >= 1 and K_.count("white") > 0 and L[0][1] == 20, L)
    s = [l for l in L]; print("   white cut until %.2f s after the button, first loss: %s" % (T_[-1], s[:1]))
elif CASE == "last":
    secs(1.0); S()["drainAt"] = now() + .25; press("b8", 4); K_ = []; H_ = []; watch(16, lambda t: (K_.append(kind()), H_.append(hp())))
    a = [i for i, q in enumerate(K_) if q in ("white", "last")]; check("the last attack plays", K_.count("last") > 60, "%.2f s" % (K_.count("last") / FPS))
    check("he loses nothing in the white cut and in the last attack", len({H_[i] for i in a}) == 1, sorted({H_[i] for i in a})); check("...and goes on losing right after it", H_[min(len(H_) - 1, a[-1] + 8)] == H_[a[-1]] - 20, H_[a[-1]:a[-1] + 9])
elif CASE == "die":
    secs(1.0); S()["hp"] = 45.0; L = watch(9.5); check("after three more losses he sinks down", S()["down"] is True and hp() == 0, (hp(), L)); secs(3.0); Z = [q[0] for q in snap() if q[0].startswith(("flow", "whirl"))]; check("then the fire and the whirl are out", not Z, Z)
    secs(4.0); press("b1", 5); secs(2.0); check("a button brings him back in his first form", S()["phase"] == 1 and not S()["down"] and hp() == 300, (S()["phase"], hp())); L = watch(8); check("there he does not bleed out", not L, L)
elif CASE == "first":
    secs(1.0); L = watch(10); check("in his first form he loses nothing", not L and hp() == 300, (hp(), L))
elif CASE == "wake":
    secs(2.0)
    for i in range(14):
        if S()["act"] and kind() == "wake": break
        shot(60, i % 2); frames(24)
    check("at 0 health he changes form", kind() == "wake", kind()); t = 0
    while kind() == "wake" and t < 8 * FPS: frame(); t += 1
    a = now(); check("the second form begins with %d health" % HP2, hp() == HP2 and S()["phase"] == 2, (hp(), S()["phase"])); L = watch(7.5); check("the first loss comes 3 seconds after he stands", len(L) == 2 and abs(L[0][0] - a - 3) < .1, [(round(t - a, 2), d) for t, d in L])
elif CASE == "life":
    secs(.3); a = now(); n = 0
    while not S()["down"] and n < (HP2 / 20 * .25 + 8) * FPS: frame(); n += 1
    check("%d losses and he is down (here 12 times as quick: 0.25 s)" % (HP2 / 20), abs((now() - a) / .25 - HP2 / 20) < 3 + HP2 / 1000, "%.2f s" % (now() - a)); T_ = [l for l in logs() if "bleeds out" in l]; check("the log tells it now and then", HP2 / 125 <= len(T_) <= HP2 / 90, T_[:2] + T_[-1:])
elif CASE == "auto":
    d = [0, 0, None]; WHAT = []
    def each(t):
        k = kind()
        if k: d[0] += 1
        if k and k != d[2]: d[1] += 1
        if k and k != d[2]: WHAT.append("%s@%.0f" % (k, t))
        d[2] = k
    H = [Living(-6.0 - 3 * i, own=1, name="Living melon") for i in range(int(os.environ.get("MORE", "0")))]
    watch(25, each); print("   AUTO: %.1f s in moves, %d moves, health %d, livings left %d | %s" % (d[0] / FPS, d[1], hp(), sum(1 for R in S()["life"]["roots"].values() if R["x"] and not R["gone"] and not R["dead"]), " ".join(WHAT))); check("AUTO played", d[1] >= 2)
elif CASE == "off":
    secs(1.0); L = watch(10); check("switched off (%s) he loses nothing" % ADD, not L and hp() == HP2, (hp(), L))
elif CASE == "dodge":
    secs(4.0); h0 = hp(); S()["drainAt"] = now() + .2; L = watch(.5); c = S()["cd"]["dodge"]; check("a loss is no dodge", S()["n"]["dodges"] == 0 and len(L) == 1, (S()["n"]["dodges"], c)); shot(20, 0); secs(.3); check("a bullet is still dodged right after it", S()["n"]["dodges"] == 1 and hp() == h0 - 20, (S()["n"]["dodges"], h0, hp()))
finish("BLEED (%s)" % CASE)
