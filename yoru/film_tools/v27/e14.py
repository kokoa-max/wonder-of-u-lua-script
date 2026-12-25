import sys; sys.path.insert(0, '/tmp/claude-0/s/411227670288/scratchpad/yoru/y2')
from ed import rep
rep('8_moves.lua', [
('''        if S.act then K.endAct() end
        K.letAllGo(); K.drawOff()
''', '''        if S.act then K.endAct() end
        K.letAllGo(); K.drawOff(); K.night(0)                   -- (whatever he was doing: it is over, and the light comes back)
'''),
])
rep('8b_second.lua', [
('''        if x and J.nx and CONFIG.BLUE > 0 and not (S.hidden or S.rush or q.free or (S.act and S.act.kind == "white")) then
''', '''        if x and J.nx and CONFIG.BLUE > 0 and not (S.hidden or S.rush or S.down or q.free or (S.act and S.act.kind == "white")) then
'''),
])
p = '/tmp/claude-0/s/411227670288/scratchpad/yoru/v27/t_fall.py'; s = open(p).read()
for a, b in [('''    t = until(lambda: S()["down"] is not True, 8); check("REVIVE_TIME: he comes back by himself", not S()["down"] and S()["hp"] == 300, "%.2f s" % t); secs(1); kill()
    lies()
''', '''    t = until(lambda: S()["down"] is not True, 8); check("REVIVE_TIME: he comes back by himself after 3 seconds on the ground", not S()["down"] and S()["hp"] == 300 and S()["phase"] == 1 and 3.9 < t < 5, "%.2f s" % t); secs(1)
    h = him(); check("he stands there again", len(h) >= 63 and [q for q in h if q[0].startswith('head')][0][2] - floor() > 1.35); check("the blood is gone", not [q for q in snap() if q[0] == 'gored'])
'''), ("\nback()\nif B_ ==", "\nif B_ != \"byhimself\": back()\nif B_ ==")]:
    assert s.count(a) == 1, (s.count(a), a[:60]); s = s.replace(a, b)
open(p, 'w').write(s)
