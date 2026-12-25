# the blood laid over him as he lies: try_blood.py <out.png> [pixels a metre]
import sys
A_ = sys.argv[1:]; sys.argv = ['x']; exec(open('yoru/show/fast.py').read())
import runpy; P = float(A_[1]) if len(A_) > 1 else 640; VW, VH = 1560, 330
O = '/tmp/claude-0/s/411227670288/scratchpad/yoru/v27/tex/'; os.makedirs(O, exist_ok=True)
Q = json.load(open(TD + 'gored.json')); im = []
for film, n, x0 in (('a_shot', 290, 0.0), ('a_slash', 292, .96)):
    f = dict(json.load(open('yoru/film/%s.json' % film))[n]); f['z'] = P / 1.5; f['cx'] = .82 + x0; f['low'] = 80 / P; f.pop('cam', None)
    s = .0084 * Q['px'] * 51.1; x, y = x0 + (Q['w'] / 2 - Q['at'][0]) * Q['px'] * .0084, (Q['at'][1] - Q['h'] / 2) * Q['px'] * .0084
    for al in (0, 1): g = dict(f); g['s'] = f['s'] + ([['gored', x, y, 0, s, s, 1, al, 100005]] if al else []); im.append(np.ascontiguousarray((scene(g) * 255).astype(np.uint8)))
o = np.concatenate([im[0], im[1], im[3]], 0); cv2.imwrite(A_[0], o[..., ::-1]); print(o.shape)
