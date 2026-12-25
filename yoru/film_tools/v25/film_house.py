# films the ban with boards: a white cut takes a board and a melon; then a tilted board, a melon and a crate at once, and a whole house are spawned. film_house.py <name> [zoom]
import sys, os
OUT, Z0 = sys.argv[1], float(sys.argv[2]) if len(sys.argv) > 2 else 150
os.environ['SET'] = 'DRAIN=0;LAST_AFTER=0'; sys.argv = ['x', 'white']
ENV = """
do local E9 = Entity                 -- the size of a board as the real game tells it: the box round it (centre, width, height), and its own size
  Entity = function(id) local e = E9(id); if type(e) == "table" and e.setPosition then
    local gb, gs = e.getBounds, e.getBaseSize
    e.getBounds = function(self) local x = __BOX(self._id, 1); if x then return x, __BOX(self._id, 2), __BOX(self._id, 3), __BOX(self._id, 4) end return gb(self) end
    e.getBaseSize = function(self) if __BOX(self._id, 1) then return 1, 1 end return gs(self) end
  end return e end
end
"""
BOARD = {}
def box_of(i, k):
    if int(i) not in BOARD: return None
    e, wi, hi, a = BOARD[int(i)]; c_, s_ = abs(math.cos(math.radians(a))), abs(math.sin(math.radians(a))); return (e.position_x, e.position_y, wi * c_ + hi * s_, wi * s_ + hi * c_)[int(k) - 1]
import math
SRC20 = open('yoru/v20/film20.py').read().split('if S1_ == "hurt": CAM.update')[0]; a_ = "exec(open('yoru/world.py').read())\n"; assert SRC20.count(a_) == 1
exec(SRC20.replace(a_, a_ + "DPRE += ENV\nG0_ = start\ndef start(): G0_(); G['__BOX'] = box_of\n"))
c = ""; CAM.update(z=Z0, low=.42); CX = 2.2; MARK = {}
def board(x, y, wide, high, a=0, name="Wooden Plank"):
    e = w.spawn_entity("crate", x, y, dynamic=False, scale_x=wide, scale_y=high); e.name = name; CRATES.append(e); ORD0.append((e.entity_id, 1)); G["__ORD"][e.entity_id] = 1; G["__ANG"][e.entity_id] = a; G["__SCL"][e.entity_id] = r._lua.table(wide, high); BOARD[e.entity_id] = (e, wide, high, a); return e
def later(L):
    todo = list(L)
    def e(t):
        while todo and t >= todo[0][0]: q = todo.pop(0); MARK.setdefault(q[2], len(FR)); q[1]()
    return e
def house(x0):
    for k in range(5): board(x0 + .4 + .8 * k, .06, .8, .12)
    for s in (0, 4.0):
        for k in range(6): board(x0 + s, .3 + .4 * k, .14, .4)
    for k in range(5): board(x0 + .4 + .8 * k, 2.56, .8, .12)
    for k in range(4): board(x0 + .25 + .5 * k, 2.85 + .37 * k, .72, .1, 36); board(x0 + 3.75 - .5 * k, 2.85 + .37 * k, .72, .1, -36)
def both(): man(3.4); crate_at(1.8, .25)
def man(x, y=0, own=-1):
    b = Living(x, own=own); [setattr(e, 'position_y', e.position_y + y) for e in list(b.p.values()) + [b.root]]; return b
crate_at(1.6); board(3.0, .3, 1.2, .14, 0); man(-1.8)
secs(.4); rec(.3, c, cx=CX); button("b8", 4.0, c, cx=CX); rec(.4, c, cx=CX)
rec(1.0, c, cx=CX, each=later([(0, lambda: board(3.0, 1.2, 1.4, .14, 24), "board")]))
rec(1.0, c, cx=CX, each=later([(0, both, "both")]))
rec(1.6, c, cx=CX, each=later([(0, lambda: house(1.4), "house")]))
json.dump(FR, open('yoru/film/%s.json' % OUT, 'w')); json.dump(MARK, open('yoru/film/%s.mark.json' % OUT, 'w'))
print(len(FR), "pictures", MARK, "| wiped", St()["ban"]["wiped"], "| still there", sum(1 for e in CRATES if valid(e)), "hidden", sum(1 for e in CRATES if valid(e) and G["__VIS"][e.entity_id] == 0), "| errors", errors()[:2])
