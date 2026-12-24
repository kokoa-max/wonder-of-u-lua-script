#!/bin/bash
# the same scenes with two scripts, then every picture compared number by number: same_moves.sh <old lua> <new lua> <scenes...>
A=$1; B=$2; shift 2; cd /tmp/claude-0/s/411227670288/scratchpad; mkdir -p yoru/v20/sm
for s in "$@"; do echo "$s|$A|o_$s"; echo "$s|$B|n_$s"; done | xargs -P 4 -I{} bash -c 'IFS="|" read -r s c o <<< "{}"; cd /tmp/claude-0/s/411227670288/scratchpad; if [ "${o:0:2}" = o_ ]; then export SHAPES=/home/user/yoru/previous/before20/textures/shapes.json; fi; CHIP=$c OUT=$o timeout 110 ./venv/bin/python -I yoru/v18/film18.py $s > yoru/v20/sm/$o.txt 2>&1'
./venv/bin/python -I - "$@" <<'PY'
import sys, json
D = '/tmp/claude-0/s/411227670288/scratchpad/yoru/film/'
for s in sys.argv[1:]:
    try: a, b = (json.load(open(D + '%s_%s.json' % (v, s))) for v in ('o', 'n'))
    except Exception as e: print(s, 'no film:', e); continue
    n = bad = 0; first = None
    for i, (f, g) in enumerate(zip(a, b)):
        p, q = [[z for z in v['s'] if not z[0].startswith('cord')] for v in (f, g)]; ok = len(p) == len(q)
        if ok:
            for u, v in zip(p, q):
                n += 1; u, v = list(u), list(v)
                if u[0] == 'beam' and v[0] == 'beam': pass
                same = u[0] == v[0] and u[6] == v[6] and u[8] == v[8] and all(abs(u[k] - v[k]) < (.02 if u[0] == 'beam' else .0015) for k in (1, 2, 3, 4, 5, 7))
                if not same: ok = False; first = first or (i, u, v); break
        bad += not ok
    err = [open('/tmp/claude-0/s/411227670288/scratchpad/yoru/v20/sm/%s_%s.txt' % (v, s)).read().count('errors []') for v in ('o', 'n')]
    print('%-9s %4d / %4d pictures, %6d places compared, pictures that differ: %d %s| without errors: %s' % (s, len(a), len(b), n, bad, ('first: ' + str(first)[:260] + ' ') if bad else '', err == [1, 1]))
PY
