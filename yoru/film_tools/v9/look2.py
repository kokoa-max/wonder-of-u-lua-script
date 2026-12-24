# looks at draw_fire.py's own pictures with him in front, on the grey of the user's map:
#   look2.py <out> '<python lines that change draw_fire>|<next variant>|...' <picture numbers 0..6 (7..13 mirrored)> [scale]
import sys, os, json, importlib.util
exec(open('yoru/p10/see.py').read().split("def one(j)")[0].replace("P = 260; W, H = 330, 760", "P = 330; W, H = 420, 960"))
def load(v):
    sp = importlib.util.spec_from_file_location('df', '/home/user/yoru/tools/draw_fire.py'); D = importlib.util.module_from_spec(sp); sp.loader.exec_module(D); exec(v, D.__dict__); return D
def one(j):
    v, n = j; D = load(v); im = D.flow(n % 7); im = im.transpose(Image.FLIP_LEFT_RIGHT) if n >= 7 else im; return compose(np.asarray(im, float) / 255)
if __name__ == '__main__':
    out, VAR, NS = sys.argv[1], sys.argv[2].split('|'), [int(q) for q in sys.argv[3].split(',')]; sc = float(sys.argv[4]) if len(sys.argv) > 4 else 1
    with ProcessPoolExecutor(3) as ex: I = list(ex.map(one, [(v, n) for v in VAR for n in NS]))
    w, h = int(W * sc), int(H * sc); n = len(NS); o = Image.new('RGB', (n * (w + 3), len(VAR) * (h + 3)))
    for i, im in enumerate(I): o.paste(im.resize((w, h), Image.LANCZOS) if sc != 1 else im, ((i % n) * (w + 3), (i // n) * (h + 3)))
    o.save(out); print(o.size)
