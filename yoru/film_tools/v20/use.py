# how many holders of each effect are really seen at the same time, in every film: use.py <prefix>
import json, sys, glob, os, collections
P = sys.argv[1]; F = sorted(glob.glob('yoru/film/%s_*.json' % P))
most = collections.defaultdict(dict); time = collections.defaultdict(dict)
for f in F:
    name = os.path.basename(f)[len(P) + 1:-5]
    for fr in json.load(open(f)):
        n = collections.Counter()
        for it in fr['s']:
            if len(it) > 7 and it[7] > 0.02: n[it[0]] += 1
        for k, v in n.items():
            if v > most[k].get(name, 0): most[k][name] = v
            time[k].setdefault(name, collections.Counter())[v] += 1
FX = 'night web beam ball1 ball2 smoke ring arc line spark shards bars wcut fig face trail run hurt c_run c_dash c_cutA c_cutB c_stand c_sit blood gore1 gore2 gore3 gore4 stain1 stain2 stain3 stain4 flow1 flow2 flow3 flow4 flow5 flow6 whirlF1 whirlF2 whirlB1 whirlB2'.split()
for k in FX:
    m = max(most[k].values(), default=0)
    print('%-8s most %d  |' % (k, m), '  '.join('%s:%s' % (n, '/'.join('%d' % time[k][n].get(i, 0) for i in range(1, m + 1))) for n in sorted(most[k])))
