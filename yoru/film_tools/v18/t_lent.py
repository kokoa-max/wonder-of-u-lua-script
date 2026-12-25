# the white cut borrows pictures of his fire, whirl, cuts, smoke and blood: does everything go back? env CASE = done | last | near | face | flash | black | white | back | twice
import os
CASE = os.environ.get("CASE", "done")
os.environ["SET"] = "START_PHASE2=true;WHITE_COOLDOWN=0.1;" + ("LAST_AFTER=1;" if CASE == "last" else "LAST_AFTER=0;") + os.environ.get("SET", "")
exec(open('yoru/world.py').read())
L = [Living(x, own=1 if i % 2 == 0 else -1, name="Living melon") for i, x in enumerate((2.8, 4.4, -3.4, -6.0))]
start(SRC + "\n__yoru_k = K\n"); secs(2.5); [crate_at(x) for x in (1.9, 5.6, -2.2)]; secs(1.0)
def carriers():
    a = St()["allCar"]; return [a[i] for i in range(1, len(a) + 1)]
KINDS = ("beam", "wcut", "night", "trail", "arc", "smoke", "shards", "stain1", "stain2", "stain3", "stain4") + tuple("flow%d" % i for i in range(1, 7)) + ("whirlF1", "whirlF2", "whirlB1", "whirlB2")
def depth_of(c):
    v = G["__SL"][c["e"]["_id"]]; return c["ord"] if v is None else (v if not hasattr(v, "keys") else v[2])
def pools(): return {k: len(St()["pool"][k]) for k in ("beam", "wcut", "arc", "smoke", "shards", "night")}
def go(b, n=3): G["__BTN"][b] = True; frames(n); G["__BTN"][b] = False
act = lambda: St()["act"]["kind"] if St()["act"] else None
p0 = pools(); n0 = len(carriers()); check("nothing is lent at the start", not [c for c in carriers() if c["lent"]])
go("b8"); used, frozen_before, stopped = set(), None, False
for k in range(700):
    frame(); a = St()["act"]
    lent = [c["kind"] for c in carriers() if c["lent"]]; used |= set(lent)
    if a is None and k > 20: break
    if a and a["kind"] == "white":
        ph = "flash" if a["phase"] == "face" and a["now"] else a["phase"]
        if CASE == ph and not stopped and (ph != "white" or a["j"] >= 2):
            frames({"near": 8, "face": 20, "flash": 1, "black": 12, "white": 4, "back": 6}[ph]); r._lua.execute("__yoru_state.hp = 0; __yoru_k.die()"); frame(); stopped = True; break
if CASE == "twice":
    for _ in range(3): secs(.6); go("b8"); [frame() for k in range(260)]
check("the moment came", CASE in ("done", "last", "twice") or stopped)
frames(3); bad = [(c["kind"], depth_of(c), c["ord"]) for c in carriers() if c["kind"] in KINDS and depth_of(c) != c["ord"]]; check("every picture lies in its own depth again", not bad, bad[:4]); check("nothing is lent any more", not [c["kind"] for c in carriers() if c["lent"]])
secs(4.5); go("b5"); secs(2.0); p1 = pools(); check("all of them are back in their places", p1 == p0, (p0, p1)); check("not one is lost", len(carriers()) == n0, (n0, len(carriers())))
check("the pictures were really borrowed", CASE in ("near", "face") or {"beam"} <= used, sorted(used))
# all his other moves afterwards: nothing of his light may still be black
dark, seen = {}, {}
if CASE in ("white", "black", "back", "done", "flash", "twice", "last"):
    # (since version 24 a melon cannot come back once he has erased one: it is wiped out in black. His moves are tried on another sort, after that black has been on the screen)
    if St()["ban"] is not None and St()["ban"]["on"]: Living(St()["A"]["x"] + 3.0, own=1, name="Living melon"); secs(1.6); check("a new melon has been wiped out in black", St()["ban"]["wiped"] >= 1)
    for b in ("b1", "b2", "b9", "b10"):
        Living(St()["A"]["x"] + 2.6, own=1, name="Living pumpkin"); secs(.4); go(b)
        for k in range(200 if b != "b10" else 330):
            frame()
            for q in snap():
                n = q[0].split(":")[0]
                if n in KINDS and n != "night" and q[7] and q[7] > .15 and q[6] != 1:
                    seen[n] = seen.get(n, 0) + 1
                    if max(q[6]) < .25: dark[n] = dark.get(n, 0) + 1
    check("his other moves have their own colours (looked at %d kinds)" % len(seen), not dark, dark)
check("no errors", not errors(), errors()[:2])
finish("LENT " + CASE)
