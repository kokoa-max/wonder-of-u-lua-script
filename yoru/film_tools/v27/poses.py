# how he lies after several falls, together in one file: poses.py <film> <film> ...   (the last picture before the button; seen as if he had looked to the right)
import sys, json
HIM = ('foot', 'shin', 'body', 'head', 'uarm', 'fore', 'fist', 'hand', 'scabbard', 'robe', 'skirt', 'sleeve', 'cord'); o = []
for n in sys.argv[1:]:
    F = json.load(open('yoru/film/%s.json' % n)); M = json.load(open('yoru/film/%s.mark.json' % n)); f = F[M['button'] - 2]; d = -1 if n.endswith('left') else 1; X = M['x']
    o.append([[q[0], round((q[1] - X) * d, 4), q[2], round(q[3] * d, 2), round(q[4] * d, 4), round(q[5], 4)] for q in sorted(f['s'], key=lambda q: q[8]) if q[0].startswith(HIM)]); print(n, len(o[-1]), 'pieces, body at', [q[1:4] for q in o[-1] if q[0] == 'body'], 'coat', [q[1:4] for q in o[-1] if q[0] == 'robe_25'], 'head', [q[1:4] for q in o[-1] if q[0] == 'headB'])
json.dump(o, open('/home/user/yoru/tools/fallen_pose.json', 'w'), separators=(',', ':'))
