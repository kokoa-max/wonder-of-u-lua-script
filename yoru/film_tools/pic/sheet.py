# overview sheet of a film: sheet.py <film path without .json> <out.jpg> <n,n,...> [columns] [width]
import sys
A_ = sys.argv[1:]; sys.argv = ['x']; exec(open('yoru/show/fast.py').read())
F = json.load(open('yoru/%s.json' % A_[0])); L = [int(v) for v in A_[2].split(',')]; cols = int(A_[3]) if len(A_) > 3 else 5; w = int(A_[4]) if len(A_) > 4 else 480; h = w * 9 // 16; r = (len(L) + cols - 1) // cols
o = np.zeros((r * (h + 4), cols * (w + 4), 3), np.float32); o[..., 0] = .7
for k, n in enumerate(L):
    f = dict(F[min(n, len(F) - 1)]); f['s'] = [q for q in f['s'] if not q[0].startswith('thing:')]
    im = cv2.resize(scene(f), (w, h), interpolation=cv2.INTER_AREA); im = np.ascontiguousarray((im * 255).astype(np.uint8)); cv2.putText(im, str(n), (6, 20), cv2.FONT_HERSHEY_SIMPLEX, .6, (255, 60, 60), 2, cv2.LINE_AA); y, x = k // cols * (h + 4), k % cols * (w + 4); o[y:y + h, x:x + w] = im.astype(np.float32) / 255
save(o, A_[1]); print(A_[0], len(F), 'pictures')
