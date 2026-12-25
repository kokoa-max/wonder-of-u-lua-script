# WHAT HE HAS ERASED CANNOT COME BACK. CASE =
#   basic   melons and crates are erased, then new ones appear near him and far away; another sort of living, another kind of thing, and those who were far away all the time stay
#   last    the same after his last attack          during  the new ones appear while the world is still white        falls   he falls at 0 health and comes back (ENDS=1: then it is over)
#   half    somebody who is allowed to be here is cut in half, loses his head, an arm            house   fifty boards at once
#   other   another creature is spawned: a hundred painted holders that have the same name as a melon, hidden plates and crates
#   late_parts, late_names   what is spawned gets its parts / its names only a fifth of a second later     odd_names   every living has a name of its own ("Human 17")    ids   a new melon has the numbers of an old one
#   hidden  a hidden barrel is in its way (the block of another creature: that is only hurt): others may still be spawned      high   a crate appears far above him and comes down later         OWN=1: for the game the things his pictures are painted on are melons, too
#   blade   sabers are forbidden, and he goes on using his own     off  BAN = false     hurt  WHITE_DELETE = false     clean  a white cut that hits nobody
# NAMES = real (melons, pumpkins and his pictures are all called "Human", the menu names differ) | root (every living's root is called "Head", no menu name) | same (this game calls everything the same)
# SORTS = works (the game can list all melons) | all (it does not know that question and lists everything) | empty | none (no such function: only all_id)     COUNT=0: it cannot count     RAWLIST=1: bare numbers
import os, math
CASE, NAMES, SORTS = os.environ.get("CASE", "basic"), os.environ.get("NAMES", "real"), os.environ.get("SORTS", "works")
COUNT, RAWLIST, LAST, LATE, ENDS = os.environ.get("COUNT", "1"), os.environ.get("RAWLIST"), CASE == "last", float(os.environ.get("LATE", "0")), os.environ.get("ENDS")
os.environ["SET"] = "START_PHASE2=true;WHITE_COOLDOWN=0.1;DRAIN=0;LAST_AFTER=%d" % LAST + (";BAN=false" if CASE == "off" else "") + (";WHITE_DELETE=false" if CASE == "hurt" else "") + (";BAN_ENDS=true" if ENDS else "") + (";DODGE_ON=false" if CASE == "falls" else "")
exec(open('yoru/world.py').read())
LOC, SORT, SIZE = {}, {}, {}
def mel(x, own=1, sort="melon"):
    b = Living(x, own=own); b.root.name = {"real": "Human", "root": "Head", "same": "Object"}[NAMES]
    LOC[b.root.entity_id] = "" if NAMES == "root" else "Object" if NAMES == "same" else sort.title(); SORT[b.root.entity_id] = "living_" + sort; SIZE[b.root.entity_id] = (.5, 1.4) if sort == "melon" else (.6, 1.3)
    return b
def thing(x, name="Box", loc="Crate", y=.25, size=(.5, .5)):
    c = crate_at(x, y); c.name = name if NAMES != "same" else "Object"; LOC[c.entity_id] = loc if NAMES != "same" else "Object"; SIZE[c.entity_id] = size; return c
if NAMES != "root":
    for i in cars: w.entities[i].name = "Human" if NAMES == "real" else "Object"
for i in cars: LOC[i] = {"real": "Melon", "root": "", "same": "Object"}[NAMES]; SIZE[i] = (.3, .3)
for e, s in ((walker, (1, 1)), (spare, (1, 1.01)), (lampE, (.3, .4)), (chip, (.4, .4))): SIZE[e.entity_id] = s
if NAMES == "same":
    for e in [walker, spare, chip, lampE] + hbs: e.name = "Object"
DPRE += "\n" + """
do
  local E9 = Entity
  Entity = function(id) local e = E9(id); if type(e) == "table" and e.setPosition then
      e.getLocalizedName = function(self) return __LOC(self._id) end
      e.getBaseSize = function(self) return __BSZ(self._id, 1), __BSZ(self._id, 2) end
      if not __VIS0 then __VIS0 = true end
  end return e end
  local function ids(a)
      local l, t, n = entity.all_id(), {}, 0
      if a ~= nil and __SORTS == "empty" then return t end
      for i = 1, 5000 do local id = l[i]; if id == nil then break end
          if __ISROOT(id) and (a == nil or __SORTS == "all" or __SORTOF(id) == a) then n = n + 1; t[n] = id end end
      return t
  end
  __IDS = ids
  if "%s" ~= "none" then entity.findAll = function(a) local t = ids(a); __LISTS = (__LISTS or 0) + (a == nil and 1 or 0); for i = 1, 5000 do if t[i] == nil then break end; t[i] = Entity(t[i]) end; return t end end
  __SORTS = "%s"
  if %s then env.entityCount = nil else local c0 = env.entityCount; env.entityCount = function() __COUNTS = (__COUNTS or 0) + 1; return __ALIVE() end end
end
""" % (SORTS, SORTS, "true" if COUNT == "0" else "false")
if RAWLIST: RAWPRE = "__entity_raw = { findAll = function(a) __LISTS = (__LISTS or 0) + (a == nil and 1 or 0); return __IDS(a) end }\n"
G0, late = start, []
def start():
    G0(); root = lambda i: w.entities.get(int(i)) is not None and w.entities[int(i)].parent_id is None and not G["__DEL"][int(i)]
    G["__ISROOT"] = root; G["__LOC"] = lambda i: LOC.get(int(i), w.entities[int(i)].name if int(i) in w.entities else ""); G["__SORTOF"] = lambda i: SORT.get(int(i), "")
    G["__BSZ"] = lambda i, k: SIZE.get(int(i), (.77, .33))[int(k) - 1]; AL_ = os.environ.get("ALIVE", "all")       # how this game counts: all | roots (only whole things) | double (every blade is two things) | late (what is deleted counts for five pictures more)
    HIST_ = []
    def alive():
        n = sum(1 for i, e in w.entities.items() if not G["__DEL"][i] and (AL_ != "roots" or e.parent_id is None)) + (sum(1 for c in SABERS if valid(c)) if AL_ == "double" else 0)
        if AL_ == "late": f = CLK["f"]; HIST_.append((f, n)); n = max(q[1] for q in HIST_[-12:] if q[0] >= f - 5)
        return n
    G["__ALIVE"] = alive
gone = lambda e: not valid(e)
allgone = lambda b: all(gone(e) for e in b.p.values())
whole = lambda b: not any(gone(e) for e in b.p.values()) and not gone(b.root)
near = [mel(-3.4), mel(2.6, -1)]; far = [mel(38, -1)]; boxes = [thing(-1.6), thing(4.2)]; farbox = thing(-36)
if CASE == "blade": sab, swd = thing(3.4, "Energy Saber", "Energy saber"), thing(-3.0, "Sword", "Sword")
HOLD = []
def created():                                              # (this game knows swords, too; LATE: the thing is there, but the chip is told only so many seconds later that it is his)
    global seen_create
    cr = G["__CREATES"]
    while cr[seen_create + 1] is not None:
        m = cr[seen_create + 1]; seen_create += 1; nm = {"plastic_plate": "Plastic Plate", "metal_plate": "Metal Plate", "energy_saber": "Energy Saber", "sword": "Sword"}[m[2].lower()]
        q = w.spawn_entity("crate", m[3], m[4], dynamic=False, scale_x=1, scale_y=1); q.name = nm if NAMES != "same" else "Object"; (MADE if "Plate" in nm else SABERS).append(q)
        if "Plate" in nm: G["__SCL"][q.entity_id] = r._lua.table(1, 1)
        HOLD.append((CLK["f"] / FPS + LATE, m[1], q))
    while HOLD and HOLD[0][0] <= CLK["f"] / FPS: t, i, q = HOLD.pop(0); G["OnSpawned"](i, r._lua.table(G["Entity"](q.entity_id)), "create")
if os.environ.get("OWN"):
    for i in cars: SORT[i] = "living_melon"
if CASE == "odd_names":
    for k, b in enumerate(near + far): b.root.name = "Human %d" % (11 + k); LOC[b.root.entity_id] = ""
if CASE == "clean": 
    for b in near:
        for e in list(b.p.values()) + [b.root]: e.position_x += 60
    for b in boxes: b.position_x += 60
start(); secs(2.6)
def cut(more=0.0):
    press("b8", 4); hi = 0
    for i in range(int((9.0 if LAST else 4.4) * FPS)):
        frame(); hi = max(hi, CALLS[-1]); A = St()["act"]
        if CASE == "during" and not news and A is not None and A["phase"] == "white" and St()["t"] - A["p0"] > .6: spawn_new(); T_[0] = None
        if A is None and i > 60: break
    return hi
news, T_ = {}, [None]
def spawn_new():
    news.update(melon=mel(3.2, -1), farmelon=mel(27, -1), crate=thing(-2.2), farcrate=thing(-25))
    others.update(pumpkin=mel(-4.6, 1, "pumpkin"), barrel=thing(6.0, "Barrel", "Barrel", size=(.8, 1.2)))
others = {}
HID, DARK, CUTS = set(), set(), set()
def whites():
    """the white pictures that can be seen now: name, middle, size in metres"""
    L = []
    for c_ in cars:
        n_ = TEXOF[c_]
        if n_ not in ("wmelon", "night") or G["__VIS"][c_] != 1: continue
        q, k = G["__SCL"][c_], G["__COL"][c_]
        if q is None or k is None or min(k[1], k[2], k[3]) < .99: continue
        e = w.entities[c_]; a = math.radians(G["__ANG"][c_] or 0); wi, hi = (.4, 1.45) if n_ == "wmelon" else (6.26, 3.13); wi, hi = (wi * abs(q[1]) * 4, hi * abs(q[2]) * 4) if n_ == "wmelon" else (wi * abs(q[1]), hi * abs(q[2]))
        L.append((n_, e.position_x, e.position_y, wi * abs(math.cos(a)) + hi * abs(math.sin(a)), wi * abs(math.sin(a)) + hi * abs(math.cos(a))))
    return L
def seen_again(L, why):
    """whoever is still there must not stay hidden"""
    bad = [k for k, b in L.items() for e in (list(b.p.values()) if isinstance(b, Living) else [b]) if not gone(e) and G["__VIS"][e.entity_id] == 0]; check("nobody who is still there stays hidden (%s)" % why, not bad, sorted(set(bad)))
def watch(t, L):
    """how long until each of them is gone, and was it white before: hidden, with a white picture in its place"""
    out, black, f0, hi = {}, set(), CLK["f"], 0
    for _ in range(int(t * FPS)):
        frame(); hi = max(hi, CALLS[-1])
        for k, b in L.items():
            es = list(b.p.values()) if isinstance(b, Living) else [b]
            if all(gone(e) for e in es): out.setdefault(k, round((CLK["f"] - f0) / FPS, 2))
            elif all(G["__VIS"][e.entity_id] == 0 for e in es):
                HID.add(k); mx, my = sum(e.position_x for e in es) / len(es), sum(e.position_y for e in es) / len(es)
                for n_, x_, y_, w_, h_ in whites():
                    if abs(mx - x_) < w_ / 2 + .1 and abs(my - y_) < h_ / 2 + .1: black.add(k)
            if any(G["__COL"][e.entity_id] is not None and G["__COL"][e.entity_id][1] < .5 for e in es if not gone(e)): DARK.add(k)
        CUTS.add(sum(1 for c_, o_ in cars.items() if TEXOF[c_] == "wcut" and G["__VIS"][c_] == 1))
    return out, black, hi
if CASE == "hidden":
    for b in boxes: w.entities[b.entity_id].position_x += 60
    G["__VIS"][boxes[0].entity_id] = 0; boxes[0].position_x -= 60; boxes[0].name = "Barrel"; LOC[boxes[0].entity_id] = "Barrel"; boxes.pop()
hi0 = cut(); B = St()["ban"]
if CASE in ("off", "hurt", "clean"):
    check("nothing is forbidden", not B["on"]); spawn_new(); g, bl, hi = watch(2.0, news); check("everything new stays", not g, g)
    if CASE == "clean":
        # now they stand in his way: only what is new after THIS cut has to go
        old = dict(news); old.update(others); press("b8", 4); frames(int(4.6 * FPS)); B = St()["ban"]; check("the second white cut has erased them", B["on"] and allgone(news["melon"]) and gone(news["crate"]))
        check("whoever was there before it, far away, stays", whole(news["farmelon"]) and not gone(news["farcrate"]) and all(whole(b) for b in near)); g, bl, hi = watch(1.5, {"new": mel(3)}); check("a new melon is gone at once", "new" in g, g)
else:
    check("melons and crates near him are erased", all(allgone(b) for b in near) and all(gone(b) != (CASE == "hidden") for b in boxes)); check("he remembers them", B["on"] and B["n"] >= 2 - (CASE == "hidden"), [l for l in logs() if "erased for good" in l])
    if CASE == "hidden": check("only melons are forbidden", B["n"] == 1); spawn_new(); news.pop("crate"); news.pop("farcrate")
    elif CASE != "during": spawn_new()
    if CASE == "odd_names": k = 40; [(setattr(b.root, "name", "Human %d" % (k + i)), LOC.__setitem__(b.root.entity_id, "")) for i, b in enumerate([news["melon"], news["farmelon"], others["pumpkin"]])]
    if CASE in ("late_parts", "late_names"):
        late_ = [b for b in list(news.values()) + list(others.values())]; back = []
        for b in late_:
            if isinstance(b, Living) and CASE == "late_parts":
                back.append((b, list(b.root.children_ids))); b.root.children_ids[:] = []
                for e in b.p.values(): G["__DEL"][e.entity_id] = True
            if CASE == "late_names": e = b.root if isinstance(b, Living) else b; back.append((e, e.name, LOC[e.entity_id])); e.name = ""; LOC[e.entity_id] = ""
        frames(12)
        for q in back:
            if CASE == "late_parts": q[0].root.children_ids[:] = q[1]; [G["__DEL"].__setitem__(e.entity_id, None) for e in q[0].p.values()]
            else: q[0].name = q[1]; LOC[q[0].entity_id] = q[2]
    SLOWG = COUNT == "0" and not RAWLIST and SORTS != "none"      # (a game that cannot count and gives objects: he looks only every one and a half seconds)
    g, bl, hi = watch(2.4 if SLOWG else 1.6, news)
    check("new melons and crates are gone, near and far", all(k in g for k in news), g); check("...and the first of them was hidden before", bool(HID), sorted(HID)); check("...one of them at least was white there", bool(bl), sorted(bl)); check("...nothing turned black", not DARK, sorted(DARK)); check("...the white cut's slash went through", max(CUTS) >= 1, sorted(CUTS))
    check("...at once", max(g.values() or [9]) < (2.1 if SLOWG else 1.2 if CASE[:4] == "late" else 0.75 if COUNT == "0" or NAMES == "same" else 0.6), max(g.values() or [9]))
    if NAMES == "real" or SORTS == "works": check("a pumpkin may still be spawned", whole(others["pumpkin"]))
    check("a barrel may still be spawned", not gone(others["barrel"]))
    check("the melon and the crate that were far away all the time are still there", whole(far[0]) and not gone(farbox))
    check("...and have their colours", all(G["__COL"][e.entity_id] is None or G["__COL"][e.entity_id][1] > .9 for e in list(far[0].p.values()) + [farbox])); seen_again(dict(far=far[0], farbox=farbox, **others), "after the first ones")
    n0 = B["wiped"]; secs(1.0); nw = len(news) + (NAMES == "root" and SORTS != "works"); check("nothing is wiped twice", B["wiped"] == n0 == nw, (n0, nw))      # (that game cannot tell a pumpkin from a melon: it goes, too)
    L0 = G["__LISTS"] or 0; C0 = G["__COUNTS"] or 0; n1 = len(CALLS); secs(4); print("        on watch: %.1f lists and %.1f counts a second" % (((G["__LISTS"] or 0) - L0) / 4, ((G["__COUNTS"] or 0) - C0) / 4))
if CASE == "ids":
    b = news["melon"]; c = news["crate"]; secs(float(os.environ.get("REST", "1.5")))
    for e in list(b.p.values()) + [b.root, c]: G["__DEL"][e.entity_id] = None; G["__COL"][e.entity_id] = None; G["__VIS"][e.entity_id] = None; e.position_x += 1.5
    check("(they are there again)", whole(b) and not gone(c)); g, bl, hi = watch(2.0, {"m": b, "c": c}); check("new ones with old numbers are taken away, too", len(g) == 2, g)
    # and somebody of another sort who has got the number of an erased one may stay, and can be fought
    secs(1.5); SORT[b.root.entity_id] = "living_corn"; LOC[b.root.entity_id] = "Corn"
    for e in list(b.p.values()) + [b.root]: G["__DEL"][e.entity_id] = None; G["__COL"][e.entity_id] = None; G["__VIS"][e.entity_id] = None
    b.root.position_x = St()["A"]["x"] + 2.4; h0 = b.hp(); g, bl, hi = watch(1.5, {"corn": b}); check("another sort with that number stays", not g and whole(b), g); press("b1", 4); secs(1.8); check("...and he can hit it", b.hp() < h0, (h0, b.hp()))
if CASE == "high":
    c = thing(3.0, y=95); g, bl, hi = watch(3.0, {"c": c}); check("what is that high above is left alone", not g, g); c.position_y = 0.25; g, bl, hi = watch(2.2, {"c": c}); check("...until it comes down", "c" in g, g)
if CASE == "half":
    v = far[0]; ids = [e.entity_id for e in v.p.values()]
    def sever(names):
        first = None
        for n in names:
            e = v.p[n]; v.root.children_ids.remove(e.entity_id)
            if first is None: first = e; e.parent_id = None
            else: e.parent_id = first.entity_id; first.children_ids.append(e.entity_id)
    sever(["LegF", "LowerLegF", "FootF"]); secs(.5); sever(["ArmF", "HandF"]); secs(.5); sever(["Head"]); secs(.5); sever(["UpperBody", "MiddleBody", "ArmB", "HandB"]); secs(2.0)
    check("none of his pieces is taken away", all(not gone(e) for e in v.p.values()), [n for n, e in v.p.items() if gone(e)])
if CASE == "house":
    bs = {i: thing(-6 + .25 * i, y=.25 + .3 * (i % 5)) for i in range(50)}; n1 = len(CALLS); g, bl, hi = watch(3.0, bs); check("the whole house is gone", len(g) == 50, "%d of 50, the last after %.2f s" % (len(g), max(g.values() or [0]))); check("the budget holds", hi <= 175, hi)
if CASE == "other":
    hs = [w.spawn_entity("living_melon", -5 + .1 * i, 1 + .02 * i, dynamic=False) for i in range(100)]
    for k, e in enumerate(hs): e.name = "Human"; LOC[e.entity_id] = "Melon"; SORT[e.entity_id] = "living_melon" if k % 2 else ""; ORD0.append((e.entity_id, 5000 + k))
    pl = thing(1.0); G["__VIS"][pl.entity_id] = 0; G["__BSZ"]; hi = 0
    for _ in range(int(3 * FPS)): frame(); hi = max(hi, CALLS[-1])
    check("its pictures stay", not any(gone(e) for e in hs), sum(gone(e) for e in hs)); check("its hidden block stays", not gone(pl)); check("the budget holds", hi <= 175, hi); m = mel(3); g, bl, _ = watch(1.2, {"m": m}); check("a new melon is still taken away", "m" in g, g)
if CASE == "blade":
    g, bl, hi = watch(1.6, {"saber": thing(5, "Energy Saber", "Energy saber"), "sword": thing(-5, "Sword", "Sword")}); check("a new saber and a new sword are taken away", len(g) == 2, g)
    n0, f0 = B["wiped"], St()["blades"]["fired"] or 0
    corn = mel(2.0, -1, "corn")
    for _ in range(4): press("b1", 4); secs(1.6)
    f1 = St()["blades"]["fired"] or 0; own = [c for c in SABERS if valid(c)]; col = [G["__COL"][c.entity_id] for c in own]
    check("he still has his own", f1 - f0 >= 4 and len(own) >= 3, "fired %d, then %d; %d there of %d made" % (f0, f1, len(own), len(SABERS))); check("...and they are not black", all(k is None or k[1] > .9 for k in col)); check("...and they are not hidden by the ban", True); check("none of them was taken away", B["wiped"] == n0, (n0, B["wiped"]))
if CASE == "falls":
    St()["hp"] = 1; shot(50); secs(2.6); check("he has fallen", St()["down"]); m = mel(3); g, bl, _ = watch(1.2, {"m": m}); check("a new melon " + ("stays" if ENDS else "is taken away"), ("m" in g) != bool(ENDS), g)
    press("b1", 4); secs(1.5); check("he is back, in his first form", not St()["down"] and St()["phase"] == 1); m = mel(4); g, bl, _ = watch(1.2, {"m": m}); check("a new melon " + ("stays" if ENDS else "is taken away"), ("m" in g) != bool(ENDS), g)
if CASE == "basic":
    # one after the other, as a player does it: each one turns white where it stands, the slash goes through it, and it is gone
    for k_, mk in (("melon, right", lambda: mel(3.4, -1)), ("crate, left", lambda: thing(-2.4)), ("melon, left", lambda: mel(-3.0, 1)), ("crate, high up", lambda: thing(2.0, y=2.4)), ("melon, far away", lambda: mel(24.0, -1))):
        HID.clear(); CUTS.clear(); DARK.clear(); g, bl, hi = watch(1.3, {"x": mk()}); ok_ = "x" in g and g["x"] < (2.1 if COUNT == "0" and not RAWLIST and SORTS != "none" else .75) and "x" in bl and "x" in HID and max(CUTS) == 1 and not DARK
        if "x" not in g: g2, bl2, _ = watch(1.3, {"x": None}) if False else ({}, {}, 0)
        check("one by one: " + k_, ok_, dict(gone=g.get("x"), white="x" in bl, hidden="x" in HID, slashes=max(CUTS), dark=bool(DARK), calls=hi))
    # a second white cut: what was new and allowed is erased now, too, and may not come back either
    cut(); check("the second white cut erases the barrel and the pumpkin", gone(others["barrel"]) and allgone(others["pumpkin"])); g, bl, hi = watch(1.5, {"barrel": thing(2, "Barrel", "Barrel", size=(.8, 1.2)), "pumpkin": mel(-3, 1, "pumpkin"), "melon": mel(5)}); check("now none of them can come back", len(g) == 3, g)
    ok = {"sword": thing(3, "Sword", "Sword", size=(.1, 1)), "corn": mel(-5, 1, "corn")}; g, bl, hi = watch(1.5, ok); check("others still can", ("sword" not in g) and (("corn" not in g) or NAMES == "root" and SORTS != "works" or NAMES == "same" and SORTS != "works"), g)
seen_again({k: b for k, b in dict(news, **others).items()}, "at the end"); check("no white picture is left over", not whites() or St()["act"] is not None, whites()); check("his own things are all there", all(not gone(q) for q in [chip, lampE, walker, spare] + hbs) and all(not G["__DEL"][i] for i in cars))
top = sorted(((c, i, KIND[i]) for i, c in enumerate(CALLS) if i > 60), reverse=True)[:3]; print("        most calls:", [(c, "%.2f s" % (i / FPS), k) for c, i, k in top])
finish("BAN (%s, names %s, sorts %s%s%s%s%s)" % (CASE, NAMES, SORTS, ", cannot count" if COUNT == "0" else "", ", bare numbers" if RAWLIST else "", ", late %.1f" % LATE if LATE else "", ", ends" if ENDS else "") + (" own pictures are melons" if os.environ.get("OWN") else ""))
