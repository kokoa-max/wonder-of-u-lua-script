# a few pictures of a film in large, one below the other: big.py <film> <out.png> <n,n,...> [pixels a metre] [cx] [width] [height] [columns]
import sys
A_ = sys.argv[1:]; sys.argv = ['x']; exec(open('yoru/show/fast.py').read())
F = json.load(open('yoru/film/%s.json' % A_[0])); L = [int(v) for v in A_[2].split(',')]; P = float(A_[3]) if len(A_) > 3 else 500; CX = float(A_[4]) if len(A_) > 4 else .55; VW = int(A_[5]) if len(A_) > 5 else 1200; VH = int(A_[6]) if len(A_) > 6 else 360; cols = int(A_[7]) if len(A_) > 7 else 1
im = []
for n in L:
    f = dict(F[min(n, len(F) - 1)]); f['z'] = P / 1.5; f['cx'] = CX; f['low'] = 70 / P; f.pop('cam', None); q = np.ascontiguousarray((scene(f) * 255).astype(np.uint8)); cv2.putText(q, str(n), (8, 24), cv2.FONT_HERSHEY_SIMPLEX, .8, (255, 220, 60), 2, cv2.LINE_AA); im.append(q)
while len(im) % cols: im.append(np.zeros_like(im[0]))
o = np.concatenate([np.concatenate(im[i:i + cols], 1) for i in range(0, len(im), cols)], 0); cv2.imwrite(A_[1], o[..., ::-1]); print(o.shape)
