# the same random course for the old and the new version: the sound part takes fixed numbers instead of random ones (only for the comparison of the pictures)
P = '/tmp/claude-0/s/411227670288/scratchpad/yoru/v22/'
def put(src, dst, pairs):
    s = open(src).read()
    for a, b in pairs: assert s.count(a) == 1, (src, a, s.count(a)); s = s.replace(a, b)
    open(dst, 'w').write(s)
put(P + 'v21.lua', P + 'cmp21.lua', [('(math.random() * 2 - 1) * CONFIG.CUE_JITTER', '0')])
put('/home/user/yoru/yoru.lua', P + 'cmp22.lua', [('1 - math.random() * CONFIG.CUE_JITTER', '1')])
