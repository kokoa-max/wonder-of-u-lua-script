# writes down how he lies in the end (every piece of him, from the point on the floor where he stood): pose.py <film> <picture> <out.json>
import sys, json
F = json.load(open('yoru/film/%s.json' % sys.argv[1]))[int(sys.argv[2])]
HIM = ('foot', 'shin', 'body', 'head', 'uarm', 'fore', 'fist', 'hand', 'scabbard', 'robe', 'skirt', 'sleeve', 'cord')
X0 = float(sys.argv[4]) if len(sys.argv) > 4 else 0.0
L = [[q[0], round(q[1] - X0, 4), q[2], q[3], round(q[4], 4), round(q[5], 4)] for q in sorted(F['s'], key=lambda q: q[8]) if q[0].startswith(HIM) or q[0] == 'sword']
json.dump(L, open(sys.argv[3], 'w'), separators=(',', ':')); print(len(L), 'pieces', sorted({q[0] for q in L})[:80])
print([q for q in F['s'] if q[0].startswith(('stain', 'blood'))])
