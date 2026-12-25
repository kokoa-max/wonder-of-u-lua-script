# pictures of a film as a phone would show them: look18.py <scene> <out> <first,step,count | n,n,n...> [columns] [width] [film folder]
import sys, json
import os, builtins
_o = builtins.open; TEX = os.environ.get('TEX')
def _read(p): t = _o(p).read(); return t.replace('/home/user/yoru/textures/', TEX) if TEX else t
class _F:                                                   # (the tools read each other: every one of them gets the other folder)
    def __init__(s, t): s.t = t
    def read(s): return s.t
src = _read('yoru/film_draw.py').split('LIST = []')[0].replace("exec(open('yoru/draw.py').read())", "exec(_read('yoru/draw.py'))")
exec(src)
W, H = 1284, 576
sc, o, L = sys.argv[1], sys.argv[2], [int(v) for v in sys.argv[3].split(',')]; cols = int(sys.argv[4]) if len(sys.argv) > 4 else 3; w = int(sys.argv[5]) if len(sys.argv) > 5 else 640
F = json.load(open((sys.argv[6] if len(sys.argv) > 6 else 'yoru/film') + '/' + sc + '.json'))
if len(L) == 3 and L[2] <= 60 and L[1] <= 20: L = [L[0] + L[1] * i for i in range(L[2])]
I = []
for n in L:
    if n >= len(F): continue
    f = F[n]; im = picture(f, f['z'], f.get('cx', 0), f.get('low', 0)); im = im.resize((w, H * w // W), Image.LANCZOS); label(im, '%s %d' % (sc, n), small, 8, 8); I.append(im)
r = (len(I) + cols - 1) // cols; s = Image.new('RGB', (cols * (w + 4), r * (I[0].height + 4)), (200, 30, 30))
for k, i in enumerate(I): s.paste(i, (k % cols * (w + 4), k // cols * (i.height + 4)))
s.save(o); print(s.size, len(F))
