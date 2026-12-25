p = '/tmp/claude-0/s/411227670288/scratchpad/yoru/v27/t_fall.py'; s = open(p).read()
for a, b in [("tuple(q[6]) in BASE.get(q[0], ()) or q[0].startswith('head') and max(abs(c - 1) for c in q[6]) < .02) and q[7] > .98 for q in h), [(q[0], q[6], q[7]) for q in h if tuple(q[6]) not in BASE.get(q[0], ()) or q[7] <= .98][:4])",
              "own(q)) and q[7] > .98 for q in h), [(q[0], q[6], q[7]) for q in h if not own(q) or q[7] <= .98][:4])"),
             ("def floor(): return", "FAR = {c for (n, _), c in REF.items() if n in ('uarm', 'foot', 'shin', 'fore')}\ndef own(q): return any(max(abs(a - b) for a, b in zip(q[6], c)) < .03 for c in BASE.get(q[0], {(1, 1, 1)} | FAR) | FAR | {(1, 1, 1)})\ndef floor(): return"),
             ("a == b, [(p, q) for p, q in zip(a, b) if p != q][:2])", "len(a) == len(b) and all(p[0] == q[0] and max(abs(p[i] - q[i]) for i in (1, 2)) < .004 and abs(p[3] - q[3]) < .5 for p, q in zip(a, b)), [(p, q) for p, q in zip(a, b) if p != q][:2])"),
             ("REF[q[0], q[8] % 1000 // 1]", "REF[q[0], q[8]]")]:
    assert s.count(a) == 1, (s.count(a), a[:60]); s = s.replace(a, b)
open(p, 'w').write(s)
