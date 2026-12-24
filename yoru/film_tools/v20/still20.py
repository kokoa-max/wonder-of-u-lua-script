# the picture for the user, version 20: SLASH before and now: still20.py <out>
import sys, json
out = sys.argv[1]; exec(open('yoru/film_draw.py').read().split('LIST = []')[0]);
_open = Image.open                                    # (version 19 had two links more in the cord: their pictures are in its copy)
def _o(p, *k, **w): return _open(p.replace('/home/user/yoru/textures/', '/home/user/yoru/previous/before20/textures/') if isinstance(p, str) and not os.path.exists(p) else p, *k, **w)
import os; Image.open = _o
PPM, CW, CH = 118, 400, 400
def row(name, L, ppm=PPM, off=.95):
    F = json.load(open('yoru/film/%s.json' % name)); r = Image.new('RGB', (len(L) * (CW + 6) - 6, CH), (15, 15, 20))
    for k, n in enumerate(L):
        d, G_, pp = off, F, ppm
        if isinstance(n, tuple):
            if len(n) > 2: G_, pp = json.load(open('yoru/film/%s.json' % n[2])), n[3]
            n, d = n[:2]
        f = dict(G_[n]); f['cap'] = ''; me = ([q[1] for q in f['s'] if q[0] in ('body', 'run', 'hurt')] or [f['cx']])[0]
        im = picture(f, pp, me + d, .16 * ppm / pp).convert('RGB'); x0 = (W - CW) // 2; r.paste(im.crop((x0, H - CH, x0 + CW, H)), (k * (CW + 6), 0))
    return r
R = [("Before (version 19): the same cut again and again", row('o_three', [21, 27, 43, 73])),
     ("Now, 1st SLASH: hook, slanting stroke, bow, flat cut with a hook", row('n_three', [21, 28, 43, 73])),
     ("Now, 2nd SLASH: bowl, stroke the other way, roof, needle in a ring", row('n_three', [118, 126, 140, 149])),
     ("Now, 3rd SLASH: narrow arch, steep hook, cross, wide spin", row('n_three', [215, 236, 247, 268])),
     ("His second form: the last two cuts fly off", row('n_three2', [(21, .95), (55, -.95), (82, -.95), (130, 2.6, 'n_slash2', 62)], 100))]
o = Image.new('RGB', (R[0][1].width, sum(r.height + 46 for _, r in R)), (15, 15, 20)); y = 0
for cap, r in R:
    label(o, cap, small, 8, y + 2); o.paste(r, (0, y + 42)); y += r.height + 46
label(o, 'drawn in my test world, not in the game', small, 14, o.height - 42, True); o.save(out); print(o.size)
