# pictures of a film side by side, with my own weapons in it: look26.py <film> <out.png> <n,n,...> <columns> <width>
import sys, json
A_ = sys.argv[1:]
exec(open('yoru/film_draw.py').read().split('LIST = []')[0]); exec(open('yoru/v26/things_art.py').read().split('from PIL import Image, ImageDraw')[1]); W, H = 1284, 576
tex0 = tex; TH = {}
def tex(k):
    if not k.startswith('thing:'): return tex0(k)
    if k not in TH: q = art(k[6:]); TH[k] = q.resize((q.width * 8, q.height * 8), Image.NEAREST)
    return TH[k]
def things(f):
    """(my weapons are kept 8 times as large, so that their pixels stay sharp)"""
    f = dict(f); f['s'] = [q if not q[0].startswith('thing:') else q[:4] + [q[4] / 8, q[5] / 8] + q[6:] for q in f['s']]; return f
if __name__ == '__main__' and A_ and A_[0] not in ('count', 'still') and len(A_) == 5:
    F = json.load(open('yoru/film/%s.json' % A_[0])); N = [int(v) for v in A_[2].split(',')]; C, wd = int(A_[3]), int(A_[4]); hg = wd * H // W
    o = Image.new('RGB', (C * (wd + 6), (len(N) + C - 1) // C * (hg + 6)), (20, 20, 26))
    for i, n in enumerate(N):
        f = things(F[n]); im = picture(f, f['z'], f.get('cx', 0), f.get('low', 0)).convert('RGB'); label(im, str(n), small, 8, 6); o.paste(im.resize((wd, hg), Image.LANCZOS), (i % C * (wd + 6), i // C * (hg + 6)))
    o.save(A_[1]); print(o.size)
