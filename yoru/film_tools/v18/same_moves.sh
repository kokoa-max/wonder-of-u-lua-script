#!/bin/bash
# the same scenes with two scripts, then every picture compared number by number: same_moves.sh <old lua> <new lua> <scenes...>
A=$1; B=$2; shift 2; cd /tmp/claude-0/s/411227670288/scratchpad; mkdir -p yoru/v18/sm
for s in "$@"; do echo "$s|$A|sm17_$s"; echo "$s|$B|sm18_$s"; done | xargs -P 4 -I{} bash -c 'IFS="|" read -r s c o <<< "{}"; cd /tmp/claude-0/s/411227670288/scratchpad; CHIP=$c OUT=$o timeout 110 ./venv/bin/python -I yoru/v18/film18.py $s > yoru/v18/sm/$o.txt 2>&1'
./venv/bin/python -I - "$@" <<'PY'
import sys, json
D = '/tmp/claude-0/s/411227670288/scratchpad/yoru/film/'
for s in sys.argv[1:]:
    try: a, b = (json.load(open(D + 'sm%d_%s.json' % (v, s))) for v in (17, 18))
    except Exception as e: print(s, 'no film:', e); continue
    n = bad = 0; first = None
    for i, (f, g) in enumerate(zip(a, b)):
        p, q = f['s'], g['s']; ok = len(p) == len(q)
        if ok:
            for u, v in zip(p, q):
                n += 1; u, v = list(u), list(v)
                if u[0] == 'beam' and v[0] == 'beam': v[5] *= 512 / 176
                same = u[0] == v[0] and u[6] == v[6] and u[8] == v[8] and all(abs(u[k] - v[k]) < (.02 if u[0] == 'beam' else .0015) for k in (1, 2, 3, 4, 5, 7))
                if not same: ok = False; first = first or (i, u, v); break
        bad += not ok
    err = [open('/tmp/claude-0/s/411227670288/scratchpad/yoru/v18/sm/sm%d_%s.txt' % (v, s)).read().count('errors []') for v in (17, 18)]
    print('%-9s %4d / %4d pictures, %6d places compared, pictures that differ: %d %s| without errors: %s' % (s, len(a), len(b), n, bad, ('first: ' + str(first)[:260] + ' ') if bad else '', err == [1, 1]))
PY
