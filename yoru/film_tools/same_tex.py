# which pictures differ between two texture folders: same_tex.py <old> <new>
import os, sys, numpy as np
from PIL import Image
A, B = sys.argv[1:3]; L = lambda d: {os.path.relpath(os.path.join(r, f), d) for r, _, F in os.walk(d) for f in F if f.endswith('.png')}
a, b = L(A), L(B); print("only old:", sorted(a - b), "| only new:", sorted(b - a)); D = []
for f in sorted(a & b):
    x, y = (np.array(Image.open(os.path.join(d, f)).convert('RGBA')).astype(int) for d in (A, B))
    if x.shape != y.shape: D.append((f, x.shape[:2], y.shape[:2]))
    elif (np.abs(x - y).max(-1) > 0).any(): D.append((f, int((np.abs(x - y).max(-1) > 0).sum())))
print("%d pictures compared, different: %s" % (len(a & b), D if D else "none"))
