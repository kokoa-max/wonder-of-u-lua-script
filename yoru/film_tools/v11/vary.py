# different glows in the real scene, beside version 10: vary.py <out> <scene:picture,scene:picture> '<python lines that change draw_fire>|<next>' [pixels a metre]
import sys, importlib.util
OUT, WHAT, VARS = sys.argv[1], [q.split(':') for q in sys.argv[2].split(',')], sys.argv[3].split('|'); PPM = float(sys.argv[4]) if len(sys.argv) > 4 else 245
sys.argv = [sys.argv[0], 'none', 'x']; exec(open('yoru/p9/film11.py').read().split('\nLIST = [')[0])
from concurrent.futures import ProcessPoolExecutor
def load(v):
    sp = importlib.util.spec_from_file_location('df', '/home/user/yoru/tools/draw_fire.py'); m = importlib.util.module_from_spec(sp); sp.loader.exec_module(m); exec(v, m.__dict__); return m
def draw(j): v, k = j; return j, load(VARS[v]).flow(k)
def part(s, i, cap, v=None, w=430):
    global NIGHT, PIC
    PIC.clear(); f = dict(FILMS[s][int(i)]); NIGHT = s == 'night'
    if v is not None:
        for k in range(7): TEX['flow%d' % (k + 1)] = GOT.get((v, k)) or TEX['old_flow1']
    im = picture(f, PPM, f['cx'], .20); im = im.crop(((W - w) // 2, 0, (W + w) // 2, H)); label(im, cap, small, 12, 12); return im
if __name__ == '__main__':
    need = sorted({int(q[0][4:]) - 1 for s, i in WHAT for q in FILMS[s][int(i)]['s'] if q[0].startswith('flow')})
    with ProcessPoolExecutor(4) as ex: GOT = dict(ex.map(draw, [(v, k) for v in range(len(VARS)) for k in need]))
    R = []
    for s, i in WHAT: R.append([part('before', i, 'before') if s == 'aura2' else part(s, i, s, 0)] * (s == 'aura2') + [part(s, i, '%s %d' % (s, v + 1), v) for v in range(len(VARS))])
    n = max(len(r) for r in R); o = Image.new('RGB', (n * 434, len(R) * (H + 4)))
    for y, r in enumerate(R):
        for x, im in enumerate(r): o.paste(im, (x * 434, y * (H + 4)))
    o.save(OUT); print(o.size)
