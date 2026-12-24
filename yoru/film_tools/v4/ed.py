# single-match edits: from ed import rep
S = '/home/user/yoru/src/'
def rep(f, pairs):
    p = f if f.startswith('/') else S + f; s = open(p, encoding='utf-8').read()
    for a, b in pairs:
        assert s.count(a) == 1, (f, s.count(a), a[:110]); s = s.replace(a, b)
    open(p, 'w', encoding='utf-8').write(s)
