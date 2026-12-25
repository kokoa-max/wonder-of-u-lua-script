import os
os.environ["SET"] = "START_PHASE2=true;WHITE_COOLDOWN=0.1;DRAIN=0;LAST_AFTER=0"
exec(open('yoru/world.py').read())
m = Living(2.0, own=-1); start(); secs(2.6)
def show(t):
    B = St()["blades"]
    if B is None: print(t, "no blades yet"); return
    print(t, "fired", B["fired"], "failed", B["failed"], "ready", {k: len(list(v.values())) for k, v in B["ready"].items()}, "asked", dict(B["asked"].items()), "live", len(list(B["live"].values())), "sabers made", len(SABERS), "there", sum(valid(c) for c in SABERS), "hp", m.hp())
show("start"); press("b1", 4); secs(1.6); show("slash 1"); press("b1", 4); secs(1.6); show("slash 2"); press("b2", 4); secs(1.6); show("dash")
print(errors()[:3])
