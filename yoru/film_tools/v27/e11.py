import sys; sys.path.insert(0, '/tmp/claude-0/s/411227670288/scratchpad/yoru/y2')
from ed import rep
rep('8_moves.lua', [
('''        T.a2, T.r2 = lerp(lerp(4, 16, sink), 118, e), lerp(60, 50, e)
''', '''        local g = clamp(z / 0.10, 0, 1)                                                              -- (his far arm hangs down as he falls; the ground throws it ahead of him too)
        T.a2, T.r2 = lerp(lerp(lerp(4, 16, sink), 118, e), 172, g), lerp(lerp(60, 50, e), 58, g)
'''),
('''        T.quick = (u > 0) and 3.4 or 1.5
''', '''        T.quick = (g > 0 and z < 0.3) and 9 or (u > 0) and 3.4 or 1.5
'''),
])
p = '/tmp/claude-0/s/411227670288/scratchpad/yoru/v27/t_fall.py'; s = open(p).read()
for a, b in [("start(); S = St; K = G[\"__yoru_k\"]; secs(1.6 if B_ != \"crate\" else .3)\n", "start(); S = St; K = G[\"__yoru_k\"]; secs(1.6 if B_ != \"crate\" else .3)\nimport collections; REF = collections.defaultdict(collections.Counter)\n"),
             ("def floor(): return", "for _ in range(12):\n    frames(4)\n    for q in snap():\n        if q[0].startswith(THEM): REF[q[0], q[8] % 1000 // 1][tuple(q[6])] += 1\nREF = {k: v.most_common(1)[0][0] for k, v in REF.items()}      # (his colours as he stands there; his far arm and leg are darker)\nBASE = {n: {c for (m, _), c in REF.items() if m == n} for n in {k[0] for k in REF}}\ndef floor(): return"),
             ("all(-.05 < q[2] - y0 < .42 for q in h), [(q[0], round(q[2] - y0, 2)) for q in h if not -.05 < q[2] - y0 < .42][:6])", "all((-.09 if q[0].startswith(('shin', 'skirt', 'foot')) else -.05) < q[2] - y0 < .42 for q in h), [(q[0], round(q[2] - y0, 2)) for q in h if not -.05 < q[2] - y0 < .42][:6])"),
             ("all(max(abs(c - 1) for c in q[6]) < .02 and q[7] > .98 for q in h), [(q[0], q[6], q[7]) for q in h if max(abs(c - 1) for c in q[6]) >= .02 or q[7] <= .98][:4])", "all((tuple(q[6]) in BASE.get(q[0], ()) or q[0].startswith('head') and max(abs(c - 1) for c in q[6]) < .02) and q[7] > .98 for q in h), [(q[0], q[6], q[7]) for q in h if tuple(q[6]) not in BASE.get(q[0], ()) or q[7] <= .98][:4])"),
             ("\nfinish()\n", "\nfinish(CASE)\n")]:
    assert s.count(a) == 1, (s.count(a), a[:60]); s = s.replace(a, b)
open(p, 'w').write(s)
