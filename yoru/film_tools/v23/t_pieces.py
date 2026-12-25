# LOOSE PIECES AND THE WHITE CUT: what is left lying on the ground? CASE = many    110 loose limbs, 3 melons, crates
#   cut     limbs that were cut off melons he already knew: now they are bodies of their own (the chip had asked before who they belong to)
#   dead    the same, and the body they came from is gone
#   named   the game still tells the old body when it is asked for the root of such a limb
#   flat    thin limbs that lie half in the ground      late    limbs that come off only while the world is white
#   small   a knife that lies flat on the floor; a floor board stays, a small loose box lower than his feet goes
# LAST=1: with his last attack
import os
CASE = os.environ.get("CASE", "many"); LAST = os.environ.get("LAST")
os.environ["SET"] = "START_PHASE2=true;WHITE_COOLDOWN=0.1;DRAIN=0;LAST_AFTER=" + ("1" if LAST else "0")
exec(open('yoru/world.py').read())
LOOSE = []
def limb(name, x, y=.08, h=.15, wd=.4):
    c = w.spawn_entity("living_melon", x, y, dynamic=False, scale_x=wd, scale_y=h); c.name = name; ORD0.append((c.entity_id, 1)); LOOSE.append(c); return c
def sever(m, names):
    """the limb comes off: it lies on the ground, and it is the root of what hangs on it"""
    first = None
    for i, n in enumerate(names):
        e = m.p.pop(n); m.root.children_ids.remove(e.entity_id)
        if first is None: first = e; e.parent_id = None
        else: e.parent_id = first.entity_id; first.children_ids.append(e.entity_id)
        e.position_x += .25 * m.own + .2 * i; e.position_y = .08; LOOSE.append(e)
        if CASE == "named": TOLD[e.entity_id] = m.root.entity_id
TOLD = {}
NAMES = ("LegF", "ArmB", "FootF", "HandB", "Head", "LowerLegB", "UpperBody", "MiddleBody")
men = [Living(x, own=1 if x < 0 else -1) for x in (-4.2, -2.4, 2.6, 4.4)]; boxes = [crate_at(x) for x in (-3.2, -1.2, 1.4, 5.5)]
if CASE == "many":
    for i in range(110): limb(NAMES[i % 8], (-1) ** i * (.8 + .15 * i))
if CASE == "flat":
    for i in range(12): limb(NAMES[i % 8], (-1) ** i * (.8 + .5 * i), -.05 - .03 * (i % 4), .08)
if CASE == "small":
    knife = w.spawn_entity("crate", 1.9, .02, dynamic=False, scale_x=.5, scale_y=.05); knife.name = "Knife"
    board = w.spawn_entity("crate", 0, -.02, dynamic=False, scale_x=9, scale_y=.1); board.name = "Wooden Board"; deep = w.spawn_entity("crate", -2, -.6, dynamic=False, scale_x=.5, scale_y=.5); deep.name = "Buried Box"
# the game's own list names only whole bodies and loose things, not each part; and it gives objects, not numbers
OLD = os.environ.get("ALLID")
if not OLD: DPRE += """
entity.findAll = function() local l, t, n = entity.all_id(), {}, 0; for i = 1, 5000 do local id = l[i]; if id == nil then break end; if __ISROOT(id) then n = n + 1; t[n] = Entity(id) end end; return t end
"""
DPRE = DPRE.replace("    local iv = e.isValid", "    if __TOLD then local gr = e.getRoot; e.getRoot = function(self) return __TOLD(self._id) or gr(self) end end\n    local iv = e.isValid", 1)
inside0 = inside
def inside():
    L, I = inside0(); S = St(); ax = S["A"]["x"] if S is not None and S["A"]["x"] is not None else 0
    more = [e.entity_id for e in LOOSE if valid(e) and abs(e.position_x - ax) < 7]
    return L + more, I + more
G0 = start
def start():
    G0(); G["__ISROOT"] = lambda i: w.entities.get(int(i)) is not None and w.entities[int(i)].parent_id is None and not G["__DEL"][int(i)]
    G["__TOLD"] = lambda i: TOLD.get(int(i))
start()
secs(2.6); check("he is in his second phase", St()["phase"] == 2)
if CASE in ("cut", "dead", "named"):
    sever(men[0], ["ArmF", "HandF"]); sever(men[1], ["LegF", "LowerLegF", "FootF"]); sever(men[2], ["Head"]); sever(men[2], ["ArmB", "HandB"]); sever(men[3], ["LegB", "LowerLegB", "FootB"])
    if CASE == "dead":
        for m in men:
            for e in list(m.p.values()) + [m.root]: G["__DEL"][e.entity_id] = True
            LIVINGS.remove(m)
        men = []
    secs(9.5)                                               # (long enough: he has looked at the bodies anew and knows them without these limbs)
frames(20); press("b8", 4); n0, seen, late = len(LOOSE), set(), False
hi, t1, err0 = 0, None, len(errors())
for i in range(int((9.0 if LAST else 4.2) * FPS)):
    frame(); hi = max(hi, CALLS[-1] if CALLS else 0); A = St()["act"]; ph = A["phase"] if A is not None else None
    if ph and ph not in seen: seen.add(ph)
    if CASE == "late" and not late and ph == ("cuts" if LAST else "white"):
        late = True; sever(men[0], ["ArmF", "HandF"]); sever(men[3], ["LegF", "LowerLegF", "FootF"])
    if t1 is None and seen and A is None: t1 = i / FPS
gone = lambda c: not valid(c)
left = [e for e in LOOSE if not gone(e)]
if CASE != "small": check("nothing of the loose pieces is left", LOOSE and not left, "%d of %d are left %s" % (len(left), len(LOOSE), sorted({e.name for e in left})[:5]))
check("all livings are gone", all(gone(e) for m in men for e in m.p.values())); check("all crates are gone", all(gone(b) for b in boxes))
if CASE == "small": check("the knife is gone", gone(knife)); check("the floor board stays; a small loose thing lower than his feet goes, too", not gone(board) and gone(deep), (gone(board), gone(deep)))
check("his own things are all there", all(not gone(q) for q in [chip, lampE] + hbs)); check("the move is over, and in time", t1 is not None and t1 < (8.6 if LAST else 3.5), t1)
print("       ", [l for l in logs() if "white cut" in l or "last attack" in l][-1:], "| most calls in one picture", hi, "| pieces", len(LOOSE))
finish("PIECES (%s%s)" % (CASE, " LAST" if LAST else ""))
