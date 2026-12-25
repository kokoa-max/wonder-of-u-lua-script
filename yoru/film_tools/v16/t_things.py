# WHITE CUT AND THINGS: the user's scene at 1:42 - a wooden house beside him, crates on both sides, and a lot of melon pieces lying about
import os
os.environ.setdefault("SET", "START_PHASE2=true;WHITE_COOLDOWN=0.1" + (";LAST_AFTER=0" if "LAST_AFTER " in open(os.environ.get("CHIP", "/home/user/yoru/yoru.lua")).read() else ""))
exec(open('yoru/world.py').read())
BOUNDS = os.environ.get("BOUNDS", "corners")          # corners (as the test world tells them) | middle (as the game does) | none
def thing(name, x, y, wd, hg):
    c = w.spawn_entity("crate", x, y, dynamic=False, scale_x=wd, scale_y=hg); c.name = name; CRATES.append(c); return c
def limb(name, x):
    c = w.spawn_entity("living_melon", x, .08, dynamic=False, scale_x=.4, scale_y=.15); c.name = name; ORD0.append((c.entity_id, 1)); return c
house = thing("2X2 Wooden House", -7, 3.6, 9.0, 7.0); far_house = thing("Big Barn", -25.5, 5.0, 17.0, 10.0); far_far = thing("Barn far away", -40, 5.0, 12.0, 10.0)
boxes = [crate_at(x) for x in (-2.2, -.8, 1.4)]; barrel = thing("Blue Barrel", 3.0, .4, .5, .8); wall = thing("Brick Wall", 5.0, 1.0, .5, 2.0)
floor = thing("Wooden Floor", 0, -.1, 12, .2); cam = thing("Camera", 6, 1.0, .5, .5); chip2 = thing("Lua Chip", 7.5, .5, .4, .4); high = thing("Balloon", 2, 9.0, .6, .6); under = thing("Buried Box", 1, -1.0, .5, .5)
sky = thing("Map border", 0, 30, 200, 60)
limbs = [limb(n, x) for n, x in zip(("Leg Upper", "Arm Lower", "Foot", "Hand", "Head") * 9, [(-1) ** i * (1 + .35 * i) for i in range(45)])]
men = [Living(-4.0), Living(2.4, own=-1), Living(4.4)]
for q in (house, far_house, far_far, floor, sky, high, under): CRATES.remove(q)      # (they stand still)
assert DPRE.count("    local iv = e.isValid") == 1
DPRE = DPRE.replace("    local iv = e.isValid", "    e.getBounds = function(self) if __BOX then return __BOX(self._id) end return __BOX0(self._id) end\n    local iv = e.isValid")
start()
def corners(i):
    e = w.entities.get(int(i)); q = e.real_size(); return (e.position_x - q[0] / 2, e.position_y - q[1] / 2, e.position_x + q[0] / 2, e.position_y + q[1] / 2)
G["__BOX0"] = corners
if BOUNDS != "corners":
    def told(i):
        e = w.entities.get(int(i))
        if e is None: return None
        q = e.real_size(); return (e.position_x, e.position_y, q[0], q[1])
    G["__BOX"] = told if BOUNDS == "middle" else (lambda i: None)
secs(2.6); check("he is in his second phase", St()["phase"] == 2)
frames(30); press("b8", 4); hi = 0
for _ in range(int(3.6 * FPS)): frame(); hi = max(hi, CALLS[-1] if CALLS else 0)
gone = lambda c: not valid(c)
check("the house beside him is gone", gone(house)); check("a big house that only reaches into the way is gone", gone(far_house)); check("a house out of reach stays", not gone(far_far))
check("all crates are gone, also those right beside him", all(gone(b) for b in boxes)); check("the barrel is gone", gone(barrel)); check("a brick wall is gone", gone(wall))
check("the floor under his feet stays", not gone(floor)); check("a camera and another chip are gone, too (he deletes anything)", gone(cam) and gone(chip2)); check("what is high above the cut stays, a small loose thing lower than his feet goes", not gone(high) and gone(under), (gone(high), gone(under)))
check("the map itself stays", not gone(sky)); check("all livings are gone", all(sum(gone(e) for e in m.p.values()) == 14 for m in men))
n = sum(gone(l) for l in limbs); check("the loose pieces are gone (up to 40 of them)", n >= 38, "%d of %d" % (n, len(limbs)))
check("his own things are all there", all(not gone(q) for q in [walker, spare, chip, lampE] + hbs) or St()["walker"] is not None)
print("       ", [l for l in logs() if "white cut" in l][-1:], "| most calls in one picture", hi)
finish("THINGS (%s)" % BOUNDS)
