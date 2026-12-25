# do the buttons change with his form, and does every button do the right move in both forms?
exec(open('yoru/world.py').read())
for x in (3.0, 4.4, -3.4): Living(x)
start(); secs(2.4); out = lambda: (G["outputs"]["num"]["form1"], G["outputs"]["num"]["form2"]); kind = lambda: St()["act"]["kind"] if St()["act"] else None
def go(b, hold=5): G["__BTN"][b] = True; frames(hold); G["__BTN"][b] = False
def heal():
    for b in LIVINGS: b.hp = 100
    for i, b in enumerate(LIVINGS):
        ax = St()["A"]["x"]
        for n, e in b.p.items():
            if valid(e): e.position_x = ax + (3.0, 4.4, -3.4)[i]; G["__VEL"][e.entity_id] = None; G["__FRZ"][e.entity_id] = None
NAMES = {"b1": "SLASH", "b2": "DASH", "b3": "DRAW", "b4": "STORM", "b8": "WHITE CUT", "b9": "RAMPAGE", "b10": "AIR CUTS"}
def all_buttons(want):
    for b, n in NAMES.items():
        heal(); secs(1.2); go(b); frames(2); got = kind(); check("phase %d: %s starts %s" % (St()["phase"], n, want[b]), got == want[b], got); k = 0
        while (kind() or b in ("b8",)) and k < 14: secs(0.6); k += 1
        secs(3.4)
check("first form: DRAW and STORM are shown, the three others are not", out() == (1, 0), out())
all_buttons({"b1": "slash", "b2": "dash", "b3": "draw", "b4": "storm", "b8": None, "b9": "draw", "b10": "storm"})
check("WHITE CUT did not start his second form", St()["phase"] == 1)
k = 0; sw = None
while St()["phase"] != 2 and k < 30:
    shot(60, k % 2); secs(0.3); k += 1
    if kind() == "wake":
        for i in range(300):
            before = out(); frames(1)
            if out() != before: sw = (i, St()["phase"], out()); break
check("the buttons change in the moment the fire bursts out", sw is not None and sw[1] == 2 and sw[2] == (0, 1), sw); secs(3)
all_buttons({"b1": "slash", "b2": "dash", "b3": "rampage", "b4": "sit", "b8": "white", "b9": "rampage", "b10": "sit"})
k = 0
while not St()["down"] and k < 200: shot(60, k % 2); secs(0.3); k += 1          # (3000 health since version 26, and he dodges some of them)
check("he falls in his second form", St()["down"] == True, k); secs(3.0); go("b1"); secs(2.0)
check("back in his first form: DRAW and STORM again", St()["phase"] == 1 and out() == (1, 0), out()); check("no errors", errors() == [], errors()[:2])
print("BUTTONS: %d checks, failed %s" % (len(RES), [n for n, ok in RES if not ok]))
