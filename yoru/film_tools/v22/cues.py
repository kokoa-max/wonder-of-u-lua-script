# every cue of the old and of the new recipes through the model of the game's synthesizers: how loud (as an ear hears it), how bright, how long. cues.py [out.wav]
import sys, re, json, numpy as np, wave; sys.path.insert(0, '/tmp/claude-0/s/411227670288/scratchpad/yoru/v22'); import gen
from lupa.lua52 import LuaRuntime
SR = 48000; TPS = 61; W = {'sine': 0, 'square': 1, 'triangle': 2, 'noise': 3}
def table(src):
    L = LuaRuntime(); return L.execute('local nil_ = nil; return {' + src + '}')
old = open('/home/user/yoru/previous/before22/src/1_config.lua').read(); i = old.index('    SOUND_ON        = true'); j = old.index('    -- PICTURES: each drawn piece'); OLD = table(old[i:j])
NEW = table(open('/tmp/claude-0/s/411227670288/scratchpad/yoru/v22/recipes.lua').read())
def shape(k, a, h, r, n=1): return (k / a if a > 0 else 1) if k < a else 1 if k < a + h else max(0, min(1, 1 - (k - a - h) / max(r, 1e-4))) ** n
RNG = np.random.default_rng(5)
def cmds(T, name, new, mul=.98):
    C = T.CUE; L = [C[T[name][i + 1]] for i in range(len(T[name]))]; F = []
    for f in range(TPS * 2):
        k0 = (f + 1) / TPS; row = []
        for c in L:
            if new:
                k = k0 - (c[7] or 0); v = c[3] * shape(k, c[4], c[5], c[6], 2) if 0 <= k < c[4] + c[5] + c[6] else 0
                if c[8]: v *= 1 - c[8] * (.5 + .5 * np.sin(k * c[9]))
                n = c[2]; m = int(n) if isinstance(n, (int, float)) else len(n); row += [(1, W[c[1]], (n[g + 1] * mul * (1 - (c[10] or 0) * abs(np.sin((f + 1) * 12.9898 + (n[g + 1] if not isinstance(n, (int, float)) else 1) * 78.233) * 4375.85) % 1) if not isinstance(n, (int, float)) else 1), v) if v > 1 else None for g in range(m)]
            else:
                k = k0 - (c[13] or 0); v = min(100, c[9]) * shape(k, c[10], c[11], c[12]) if 0 <= k < c[1] else 0; p = min(3, max(.05, min(c[6], max(c[5], c[3] + c[4] * k + c[7] * np.sin(k * c[8]))) * mul))
                row.append((1, W[c[2]], p, v) if v > 1 else None)
        F.append(row)
    return F
def awt(x):
    X = np.fft.rfft(x); f = np.maximum(np.fft.rfftfreq(len(x), 1 / SR), 1); f2 = f * f
    A = 1.2589 * 12194 ** 2 * f2 * f2 / ((f2 + 20.6 ** 2) * np.sqrt((f2 + 107.7 ** 2) * (f2 + 737.9 ** 2)) * (f2 + 12194 ** 2)); hp = f2 * f2 / (f2 * f2 + 380. ** 4); return np.fft.irfft(X * A * hp, len(x))      # (and a phone's small speaker plays nothing low)
def loud(x, win):
    y = awt(x) ** 2; n = int(win * SR); c = np.concatenate([[0], np.cumsum(y)]); return 10 * np.log10(((c[n:] - c[:-n]) / n).max() + 1e-12)
def centre(x): P = np.abs(np.fft.rfft(x)) ** 2; f = np.fft.rfftfreq(len(x), 1 / SR); return (P * f).sum() / P.sum()
if __name__ == '__main__':
    names = [n for n in re.findall(r'\bCUE_(\w+)\s*= \{', open('/tmp/claude-0/s/411227670288/scratchpad/yoru/v22/recipes.lua').read())]; out = []
    print('%-10s %28s   %28s   louder by' % ('', 'version 21: loudest 0.1 s, centre', 'version 22'))
    for n in names:
        r = []
        for T, new in ((OLD, 0), (NEW, 1)):
            if T['CUE_' + n] is None: r.append(None); continue
            F = cmds(T, 'CUE_' + n, new); size = len(F[0]); gen.STEP[0] = False; lo = loud(gen.render(F, TPS, size), .1); gen.STEP[0] = True; x = gen.render(F, TPS, size); r.append((loud(x, .1), centre(x), lo)); out.append(x[:int(1.6 * SR)])
        a, b = r; print('%2d %-10s %s   %6.1f dB  %5.0f Hz (by chance %6.1f dB)  %s' % (size, n, '%6.1f dB  %5.0f Hz' % a[:2] if a else ' ' * 20, *b, '%+5.1f dB = %.1f times' % (b[0] - a[0], 10 ** ((b[0] - a[0]) / 20)) if a else ''))
