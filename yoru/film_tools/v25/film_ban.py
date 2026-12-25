# films the ban: a white cut, then melons and crates are spawned again and are gone at once. film_ban.py <name of the film> [zoom: pixels a metre]
import sys, os
OUT, Z0 = sys.argv[1], float(sys.argv[2]) if len(sys.argv) > 2 else 215
os.environ['SET'] = 'DRAIN=0;LAST_AFTER=0'; sys.argv = ['x', 'white']
exec(open('yoru/v20/film20.py').read().split('if S1_ == "hurt": CAM.update')[0])
c = ""
CAM.update(z=Z0, low=.42)
for x in (1.7, -1.9): crate_at(x)
CX = 1.0; MARK = {}
def later(L):
    """L: (seconds, what)"""
    todo = list(L)
    def e(t):
        while todo and t >= todo[0][0]:
            q = todo.pop(0); MARK.setdefault(q[2], len(FR)); q[1]()
    return e
def man(x, y=.35, own=-1):
    b = Living(x, own=own); [setattr(e, 'position_y', e.position_y + y) for e in list(b.p.values()) + [b.root]]; return b
secs(.4); rec(.5, c, cx=CX); MARK["cut"] = len(FR); button("b8", 4.0, c, cx=CX)
MARK["back"] = len(FR); rec(.5, c, cx=CX)
rec(1.5, c, cx=CX, each=later([(0, lambda: man(2.9), "one")]))
rec(1.4, c, cx=CX, each=later([(0, lambda: crate_at(-1.6, 1.0), "crate")]))
rec(2.0, c, cx=CX, each=later([(0, lambda: man(2.2), "three"), (.22, lambda: man(-1.7, own=1), "b"), (.44, lambda: man(3.6), "c")]))
json.dump(FR, open('yoru/film/%s.json' % OUT, 'w')); json.dump(MARK, open('yoru/film/%s.mark.json' % OUT, 'w'))
print(len(FR), "pictures", MARK, "| wiped", St()["ban"]["wiped"], "| errors", errors()[:2])
