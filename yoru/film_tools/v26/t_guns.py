# HE DELETES ANYTHING: weapons, machines, chips, other creatures made from saves. This test world answers as the real game most likely does: its list names only whole things, the box round a thing
# is told by its middle and its size, whoever was never painted has the colour 0, 0, 0, 0, and what hangs on something that is deleted is gone, too. CASE =
#   lying     weapons and other things lie about, some of them as a bag with the weapon in it (one bag has stayed where it was spawned, far away)
#   held      melons hold weapons: HOW = own (a thing of its own) | child (a part of the hand) | unlisted (not in the list as long as it is held) | refuse (cannot be deleted as long as it is held) | never (cannot be deleted at all)
#   machines  a chip, a trigger, a sound, a button, a camera, a sensor, a panel with buttons stand there, and no creature is on the map
#   crew      a creature of mine stands in the way, its chip and everything round it lie far away      crewfar  the other way round: only its machines are in the way      two  one is in the way, the other is not
#   strange   somebody else's creature: nothing tells what belongs to it      twin  a second Yoru
#   stale     old marks: a melon, a gun and a crate far away have the numbers of pictures that are long gone (they stay), and so has a crate in the way (it goes as any other crate)
#   ground    parts of the map, should the game tell of them: a border, a wall and a floor without any size that nobody can drag; and a weapon without any size
#   box       he stands on a crate      floor  he stands on a floor of small blocks      stop  the white cut is interrupted      hurt  WHITE_DELETE = false      spare  WHITE_SPARE = { "rifle" }
# LAST=1: his last attack instead.   CHIPLIB=none: this game has no functions for chips.   NOPIN=1: the game does not tell which trigger is his
import os, math
CASE, HOW, LAST = os.environ.get("CASE", "lying"), os.environ.get("HOW", "own"), os.environ.get("LAST") == "1"
os.environ["SET"] = "START_PHASE2=true;WHITE_COOLDOWN=0.1;DRAIN=0;LAST_AFTER=%d" % LAST + (";WHITE_DELETE=false" if CASE == "hurt" else "") + (";WHITE_SPARE={ \"rifle\" }" if CASE == "spare" else "")
exec(open('yoru/world.py').read())
NOSIZE, NODRAG = [], []
LOC, SIZE, KEEP, HIDDENLIST, NOPAINT, FROZEN, PADS, CHIPS, MECH, UNSEEN, CLAIMS = {}, {}, {}, {}, [], [], [], {}, [], [], []
DPRE += """
do
  local E9 = Entity
  Entity = function(id) local e = E9(id); if type(e) == "table" and e.setPosition and not e.__w then e.__w = true
      local iv, d0 = e.isValid, e.delete
      e.getLocalizedName = function(self) return __LOC(self._id) end
      e.isValid = function(self) if __GONE(self._id) then return 0 end return iv(self) end
      e.delete = function(self) if __KEEP(self._id) then return 0 end return d0(self) end
      local gs = e.getSize
      e.getSize = function(self) if __NOSIZE(self._id) then return nil end; return gs(self) end
      e.isDraggable = function(self) return __NODRAG(self._id) and 0 or 1 end
      e.getBounds = function(self) if __GONE(self._id) or __NOSIZE(self._id) then return nil end; return __BND(self._id, 1), __BND(self._id, 2), __BND(self._id, 3), __BND(self._id, 4) end
  end return e end
  entity.findAll = function(a) if a ~= nil then return {} end local t = {}; for i = 1, 5000 do local id = __ROOTS(i); if not id then break end; t[i] = Entity(id) end; return t end
  __CLAIM = function(t, id, k) shared[t] = shared[t] or {}; shared[t][id] = { key = k, t = 0 } end
end
"""
def up(e):
    while e is not None: yield e; e = w.entities.get(e.parent_id) if e.parent_id is not None else None
def dead(e): return any(G["__DEL"][q.entity_id] for q in up(e))
gone = lambda e: dead(e)
G0 = start
def start():
    G0(); LIST = []
    G["__LOC"] = lambda i: LOC.get(int(i), w.entities[int(i)].name if int(i) in w.entities else "")
    G["__GONE"] = lambda i: int(i) in w.entities and dead(w.entities[int(i)])
    G["__KEEP"] = lambda i: bool(KEEP.get(int(i)) and KEEP[int(i)]())
    def bnd(i, k):
        e = w.entities[int(i)]; i, k = int(i), int(k); sc = G["__SCL"][i]
        if k == 1: return e.position_x
        if k == 2: return e.position_y
        a = math.radians(G["__ANG"][i] or 0); b, h = SIZE.get(i, (abs(e.scale_x or 1) * (1 if sc is None else abs(sc[1])), abs(e.scale_y or 1) * (1 if sc is None else abs(sc[2]))))
        return abs(b * math.cos(a)) + abs(h * math.sin(a)) if k == 3 else abs(b * math.sin(a)) + abs(h * math.cos(a))
    G["__BND"] = bnd; G["__NOSIZE"] = lambda i: int(i) in NOSIZE; G["__NODRAG"] = lambda i: int(i) in NODRAG
    def roots(n):
        n = int(n)
        if n == 1: LIST[:] = [i for i, e in w.entities.items() if e.parent_id is None and not dead(e) and not (i in HIDDENLIST and HIDDENLIST[i]())]
        return LIST[n - 1] if n <= len(LIST) else None
    G["__ROOTS"] = roots
    for e in NOPAINT: G["__COL"][e.entity_id] = r._lua.table(0, 0, 0, 0)
    for e in FROZEN: G["__FRZ"][e.entity_id] = 1
    for e in UNSEEN: G["__VIS"][e.entity_id] = 0
    for i in PADS: G["__PADS"][i] = True
    for i, n in CHIPS.items(): G["__CHIPS"][i] = n
    for i in MECH: G["__MECH"][i] = True
    for t, i, k in CLAIMS: G["__CLAIM"](t, i, k)
def thing(x, name, loc=None, y=None, size=(.5, .5), frozen=False, seen=True, into=CRATES):
    """something that is not a living: its middle at x, lying on the ground"""
    c = w.spawn_entity("crate", x, size[1] / 2 if y is None else y, dynamic=False, scale_x=1, scale_y=1); c.name = name; LOC[c.entity_id] = loc or name; SIZE[c.entity_id] = size; NOPAINT.append(c)
    ORD0.append((c.entity_id, 1))
    if into is not None: into.append(c)
    if frozen or into is None: FROZEN.append(c)
    if not seen: UNSEEN.append(c)
    return c
def bag(x, name, loc, at, size):
    """an empty bag at (at), and in it the weapon itself, lying at x"""
    b = thing(at[0], name, loc, at[1], (0, 0), into=None); c = thing(x, "Body", "", size=size, into=None); FROZEN.remove(b); FROZEN.remove(c); c.parent_id = b.entity_id; b.children_ids.append(c.entity_id); return b, c
GUNS = [("AutoRifle", "Auto rifle", (.95, .30)), ("Pistol", "Pistol", (.34, .22)), ("Minigun", "Minigun", (1.2, .4)), ("Sniper", "Sniper rifle", (1.5, .28)), ("Tokarev", "TT", (.3, .2)), ("Knife", "Knife", (.45, .06)), ("Spas", "Spas-12", (1.0, .2)), ("RocketLauncher", "Rocket launcher", (1.3, .3))]
# HIS OWN DEVICES are real things in this world, right where he stands
OWN = {"pad": thing(-5.0, "UI Controller", "UI Controller"), "living_trigger": thing(-1, "Trigger", y=1, size=(20, 8), seen=False), "all_trigger": thing(1, "Trigger", y=1, size=(9, 5), seen=False), "cnt1": thing(-4.4, "DamageSensor", "Damage sensor"), "cnt2": thing(-4.0, "DamageSensor", "Damage sensor")}
for i in range(20): OWN["synth" + (str(i + 1) if i else "")] = thing(-7 + .3 * i, "Synthesizer", y=.4 + .3 * (i % 3), size=(.3, .3))
for k, e in OWN.items(): ENT[k] = e.entity_id; CRATES.remove(e); FROZEN.append(e)
if os.environ.get("NOPIN"): del ENT["all_trigger"]
PADS.append(OWN["pad"].entity_id); CHIPS[chip.entity_id] = "Yoru"
MINE = list(OWN.values()) + [walker, spare, chip, lampE] + hbs + [w.entities[i] for i in cars]
def creature(x, title, table, key, at, n=40):
    """a creature made from a save: ten pictures at x that can be seen, the others wait far above, two blocks through which it is hurt; and at (at) its chip, sounds, a panel and a hidden spare block"""
    L = []
    for i in range(n):
        q = thing(x + (i % 5 - 2) * .15 if i < 10 else at + i * .1, "Head", "Melon", y=.25 + .15 * i if i < 10 else 45, size=(.3, .3), seen=i < 10, into=None); L.append(q)
        if table: CLAIMS.append((table, q.entity_id, key))
    L += [thing(x + d, "ResizablePlastic", "Plastic plate", y=.8, size=(.5, 1.2), seen=False, into=None) for d in (-.3, .3)] + [thing(x, "Trigger", y=1, size=(18, 6), seen=False, into=None)]
    c = thing(at, "LuaChip", "Lua chip", size=(.4, .4), into=None); CHIPS[c.entity_id] = title; p = thing(at + 3, "UiPanelThing", "Panel", size=(.4, .6), into=None); PADS.append(p.entity_id)
    return L + [c, p, thing(at - 2, "ResizableMetal", "Metal plate", y=1.5, size=(.5, .5), seen=False, into=None)] + [thing(at + .8 + .5 * i, "Synthesizer", size=(.3, .3), into=None) for i in range(6)], c
want, stay, plates, C1, C2 = [], [], [], [], []
if CASE in ("lying", "spare", "hurt", "stop"):
    X = [-6.4, -4.6, -2.2, 2.4, 4.4, 6.0] if LAST else [-16.5, -9, -4.6, -2.2, 2.4, 5, 9.3, 16.2]
    for i, x in enumerate(X): want.append(thing(x, *GUNS[i % len(GUNS)][:2], size=GUNS[i % len(GUNS)][2]))
    want += list(bag(3.4, "Revolver", "Revolver", (3.0, 1.9), (.35, .2))) + list(bag(-3.3, "Crossbow", "Crossbow", (70, 1.0), (.8, .3))) + [thing(1.3, "Box", "Crate"), thing(-1.4, "CameraDevice", "Camera"), thing(5.6, "Lever", "Lever")]
    if CASE != "spare": far = thing(-28, "AutoRifle", "Auto rifle", size=(.95, .3)); stay.append(far)
    if CASE == "spare": stay = [e for e in want if "rifle" in LOC[e.entity_id].lower() and "rifle" in e.name.lower()]; want = [e for e in want if e not in stay]
if CASE == "held":
    M = [Living(-3.6), Living(3.0, own=-1), Living(7.0, own=-1)]
    for i, b in enumerate(M):
        h = b.p["HandF"]; g = thing(h.position_x + b.own * .3, *GUNS[i][:2], y=h.position_y, size=GUNS[i][2], into=None); FROZEN.remove(g); MECH.append(g.entity_id); want.append(g)
        alive = lambda b=b: not dead(b.p["HandF"])
        if HOW == "child": g.parent_id = h.entity_id; h.children_ids.append(g.entity_id)
        if HOW == "unlisted": HIDDENLIST[g.entity_id] = alive
        if HOW == "refuse": KEEP[g.entity_id] = alive
        if HOW == "never": KEEP[g.entity_id] = lambda: True
if CASE == "machines":
    for x, n, l in ((-3.0, "LuaChip", "Lua chip"), (-2.0, "Trigger", "Trigger"), (-1.2, "Synthesizer", "Synthesizer"), (1.5, "ButtonF", "Button toggle"), (2.4, "CameraDevice", "Camera"), (3.3, "DamageSensor", "Damage sensor"), (4.4, "PanelThing", "Panel"), (6.0, "VPchip", "Chip"), (7.0, "ScreenTextDevice", "TextScreen"), (-6.2, "EdisonLamp", "Edison lamp")):
        q = thing(x, n, l); want.append(q)
        if n == "LuaChip": CHIPS[q.entity_id] = "something"
        if n == "PanelThing": PADS.append(q.entity_id)
if CASE == "crew": C1, c1 = creature(4.0, "Verity", "verity_claims", "k1", 26); want += C1
if CASE == "crewfar": C1, c1 = creature(29, "Verity", "verity_claims", "k1", 3.0); stay += C1; want.append(thing(5.0, "Pistol", "Pistol", size=(.3, .2)))
if CASE == "stale":
    C1, c1 = creature(4.0, "Verity", "verity_claims", "k1", 26); want += C1; OLDM = Living(-26.0); g_, b_ = thing(-24, "AutoRifle", "Auto rifle", size=(.95, .3)), thing(-28, "Box", "Crate"); near_ = thing(2.0, "Box", "Crate"); want.append(near_)
    stay += [OLDM.root, g_, b_] + list(OLDM.p.values()); CLAIMS += [("verity_claims", q.entity_id, "k1") for q in (OLDM.root, g_, b_)] + [("horseman_claims", near_.entity_id, "zz")]
if CASE == "two":            # (the chip of the one far away lies nearer to the one in the way than its own)
    C1, c1 = creature(4.0, "Verity", "verity_claims", "k1", 27); C2, c2 = creature(-30, "Headless Horsemen", "horseman_claims", "k2", 15); want += C1; stay += C2
if CASE == "strange": C1, c1 = creature(4.0, "", None, None, 26, 12); want += [e for e in C1 if e.entity_id not in [q.entity_id for q in C1[10:12]]]
if CASE == "twin": C1, c1 = creature(-4.0, "Yoru", "yoru_claims", "other", -24, 126); want += C1
if CASE == "ground":
    stay = [thing(10, "RightBorder", "Border", y=10, size=(1, 20), frozen=True), thing(0, "Polygon", "", y=0, frozen=True), thing(4.0, "Edge", "", y=.2, frozen=True), thing(-5, "GroundPiece", "", y=.3, frozen=True)]
    for e in stay[1:3]: NOSIZE.append(e.entity_id); NODRAG.append(e.entity_id)
    want = [thing(2.0, "AutoRifle", "Auto rifle", size=(.95, .3)), thing(-3, "BrickWall", "Brick wall", y=1.5, size=(.4, 3), frozen=True), thing(5.5, "Pistol", "Pistol", size=(.3, .2))]; NOSIZE.append(want[0].entity_id)
if CASE == "box":
    FLOOR = lambda x: .5 if abs(x) < .3 else 0.0; walker.position_y = .9; under = thing(0, "Box", "Crate"); stay.append(under)
    want += [thing(1.4, "Box", "Crate"), thing(-1.3, "AutoRifle", "Auto rifle", size=(.95, .3)), thing(3.0, "Pistol", "Pistol", size=(.3, .2))]
if CASE == "floor":
    FLOOR = lambda x: .5; walker.position_y = .9; stay += [thing(-6 + .5 * i, "Brick", "Brick", frozen=True) for i in range(25)]
    want += [thing(1.4, "Box", "Crate", y=.75, frozen=True), thing(-1.3, "AutoRifle", "Auto rifle", y=.65, size=(.95, .3), frozen=True), thing(3.0, "Knife", "Knife", y=.53, size=(.45, .06), frozen=True)]
start(); secs(2.6)
hold = lambda e: G["__VIS"][e.entity_id] == 0 and e.position_y > 60 and G["__SOL"][e.entity_id] == 0
BLACK, seenA, ph = set(), set(), None
def act(t):
    global ph
    press("b8", 4); hi = 0
    for i in range(int(t * FPS)):
        frame(); hi = max(hi, CALLS[-1]); A = St()["act"]
        if A is not None: ph = A["phase"]; seenA.add(A["kind"])
        for e in want + stay:
            k = G["__COL"][e.entity_id]
            if A is not None and A["phase"] == "black" and k is not None and k[1] + k[2] + k[3] < .01 and k[4] > .5: BLACK.add(e.entity_id)
        if CASE == "stop" and A is not None and A["phase"] == "black" and St()["t"] - A["p0"] > .3: G["__yoru_k"]["endAct"](); break
        if A is None and i > 60: break
    return hi
hi = act(9.5 if LAST else 4.6); secs(.8)
nm = lambda L: sorted({"%s@%.1f" % (e.name, e.position_x) for e in L})
if CASE in ("stop", "hurt"):
    check("nothing is deleted", not [e for e in want + stay if dead(e)]); bad = [e for e in want + stay if (lambda k: k is not None and k[4] > .5 and k[1] + k[2] + k[3] < 2.9)(G["__COL"][e.entity_id])]
    check("everything has its look back", not bad, nm(bad)); check("everything can be seen", not [e for e in want if G["__VIS"][e.entity_id] == 0 and e not in UNSEEN])
else:
    left = [e for e in want if not dead(e) and not (HOW == "never" and hold(e))]
    check("everything in the way is gone (%d)" % len(want), not left, nm(left)[:12])
    if HOW == "never": check("...and what cannot be deleted is hidden, far away, and touches nothing", all(hold(e) for e in want), [(e.name, G["__VIS"][e.entity_id], round(e.position_y, 1)) for e in want])
    if stay: check("what is not in the way stays (%d)" % len(stay), not [e for e in stay if dead(e)], nm([e for e in stay if dead(e)])[:12])
    vis = [e for e in want if e not in UNSEEN and e.entity_id not in HIDDENLIST and SIZE[e.entity_id][0] > 0 and not (e.name in ("Synthesizer", "UiPanelThing", "LuaChip") and CASE in ("crew", "two", "strange", "twin"))]
    if not LAST and CASE not in ("floor", "stale"): check("whatever can be seen is black in the white world", not [e for e in vis if e.entity_id not in BLACK], nm([e for e in vis if e.entity_id not in BLACK])[:10])
if CASE in ("crew", "two", "twin", "stale") and os.environ.get("CHIPLIB") != "none": check("its chip was switched off first", G["__CHSW"][c1.entity_id] == 0)
if CASE == "crewfar": check("its chip goes on", G["__CHSW"][c1.entity_id] is None)
if CASE == "stop" and G["__CHSW"] is not None: check("no chip stays switched off", not [i for i in CHIPS if G["__CHSW"][i] == 0])
own = [e for e in MINE if dead(e)]; check("NOTHING OF HIS OWN IS DELETED (%d)" % len(MINE), not own, nm(own)[:12]); check("...and his chip was never switched off", G["__CHSW"][chip.entity_id] != 0)
check("the ground is still there", not any(dead(e) for e in w.entities.values() if e.name.lower() == "ground")); check("it was the %s" % ("last attack" if LAST else "white cut"), ("last" in seenA) == LAST, sorted(seenA))
B = St()["ban"]
if CASE == "lying" or CASE == "held" and HOW != "never":
    # A NEW WEAPON of a kind he has erased is gone at once, a new kind of weapon is not, and a hidden block of the same kind as an erased crate stays: the block of another creature
    new = [thing(2.0, *GUNS[i][:2], size=GUNS[i][2]) for i in range(2)]; ok = thing(-2.0, "Flamethrower", "Flamethrower", size=(.9, .3)); hid = thing(6.5, "Box", "Crate", seen=False, into=None)
    for e in new + [ok, hid]: G["__COL"][e.entity_id] = r._lua.table(0, 0, 0, 0); G["__ORD"][e.entity_id] = 1; G["__FRZ"][e.entity_id] = 0
    G["__VIS"][hid.entity_id] = 0; f0 = CLK["f"]; t_ = {}
    for _ in range(int(2.5 * FPS)):
        frame()
        for e in new + [ok, hid]:
            if dead(e): t_.setdefault(e.name, round((CLK["f"] - f0) / FPS, 2))
    check("a new weapon of an erased kind is gone at once", all(dead(e) for e in new), t_); check("another kind of weapon stays, and so does the hidden block", not dead(ok) and not dead(hid))
if CASE in ("crew", "machines", "strange", "twin", "two"):
    new, cn = creature(9.0, "New", "verity_claims", "k9", 12.0, 16)
    for e in new: G["__COL"][e.entity_id] = r._lua.table(0, 0, 0, 0); G["__ORD"][e.entity_id] = 1; G["__FRZ"][e.entity_id] = 1; G["__VIS"][e.entity_id] = 0 if e in UNSEEN else None
    G["__CHIPS"][cn.entity_id] = "New"; [G["__CLAIM"](t, i, k) for t, i, k in CLAIMS if k == "k9"]
    secs(2.5); check("a creature that is spawned afterwards stays complete", not [e for e in new if dead(e)], nm([e for e in new if dead(e)]))
if CASE == "held": check("the melons are gone", all(dead(e) for b in M for e in b.p.values()))
print("        most calls a picture %d, forbidden: %s" % (hi, sorted(str(k) for k in B["thing"].keys())[:9]))
finish("GUNS (%s%s%s%s%s)" % (CASE, " " + HOW if CASE == "held" else "", ", last attack" if LAST else "", ", no chip functions" if os.environ.get("CHIPLIB") == "none" else "", ", no pin" if os.environ.get("NOPIN") else ""))
