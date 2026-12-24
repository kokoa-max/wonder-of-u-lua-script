# why does AUTO stand still? prints what he knows every two seconds
import os
os.environ["SET"] = "START_PHASE2=true;START_AUTO=true"; os.environ.setdefault("RUB", "14")
exec(open('yoru/world.py').read())
for i, x in enumerate((3.0, 5.0, -4.0)): Living(x, own=1 if i % 2 else -1, name="Living melon")
start(); S = St; X0 = S
H = [Living(-6.0 - 3 * i, own=1, name="Living melon") for i in range(6)]
for n in range(13):
    secs(2.0); s = S(); q = []
    for R in s["life"]["roots"].values():
        if R["x"]: q.append((round(R["x"] - s["A"]["x"], 1), "gone" if R["gone"] else "", "piece" if R["piece"] else "", {k: (str(v)[:12]) for k, v in R.items() if k in ("dead", "hp", "alive", "ko", "kind", "eaten")}))
    q.sort(key=lambda v: abs(v[0]))
    print("%4.1f s auto %s act %s x %.1f want %s target %s | roots %d: %s" % (2 * n + 2, s["auto"], s["act"] and s["act"]["kind"], s["A"]["x"], s["wantVx"], s["target"] and "yes" if "target" in s.keys() else "?", len(q), q[:3]))
print(errors()[:2])
