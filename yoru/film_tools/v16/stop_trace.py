# picture by picture after a hit: where his block is, where he is drawn
import os
os.environ["SET"] = "DODGE_ON=false"; os.environ.setdefault("RUB", "14")
exec(open('yoru/world.py').read())
start(); secs(2.5)
if os.environ.get("CASE") == "run": press("b7"); secs(.3)
stick(1.0); secs(2.0); shot(20, 0); o = []
x0 = St()["A"]["x"]
for i in range(44):
    frame(); s = St(); e = w.entities[int(s["walker"]["e"]["_id"])]; o.append("%.2f/%.2f" % (s["A"]["x"] - x0, e.position_x - x0))
print(" ".join(o)); print(errors())
