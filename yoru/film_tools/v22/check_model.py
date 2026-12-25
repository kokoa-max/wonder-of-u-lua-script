# does the model sound as loud as the recording? The script's own orders for a move (films of version 21) through the model, against the same move in the user's video
import sys, json, numpy as np, wave; sys.path.insert(0, '/tmp/claude-0/s/411227670288/scratchpad/yoru/v22'); import gen
w = wave.open('/tmp/claude-0/s/411227670288/scratchpad/yoru/snd22/rec/38009.wav'); sr = w.getframerate(); m = np.frombuffer(w.readframes(w.getnframes()), '<i2').reshape(-1, 2).astype(np.float64).mean(1) / 32768
def band(x, lo, hi): X = np.fft.rfft(x); f = np.fft.rfftfreq(len(x), 1 / sr); X[(f < lo) | (f > hi)] = 0; return np.fft.irfft(X, len(x))
def lev(x): n = len(x) // 800; return np.sqrt((x[:n * 800].reshape(n, 800) ** 2).mean(1))
for s, t0, t1 in (('draw', 4.2, 6.0), ('dash', 2.5, 3.9)):
    F = json.load(open('/tmp/claude-0/s/411227670288/scratchpad/yoru/show/film/%s.json' % s)); C = [[(1, q[1], q[2], q[3]) if q and q[3] > 0 else None for q in f['snd']] for f in F]
    x = gen.render(C, 60, 8); r = m[int(t0 * sr):int(t1 * sr)]
    for lo, hi in ((1500, 3000), (3000, 6000), (6000, 10000)):
        a, b = lev(band(r, lo, hi)), lev(band(x, lo, hi)); best = min(((np.median(np.abs(np.log2((a[max(0, -o):][:min(len(a) + min(0, o), len(b) - max(0, o))] + 2e-5) / (b[max(0, o):][:min(len(a) + min(0, o), len(b) - max(0, o))] + 2e-5)))), o) for o in range(-20, max(1, len(b) - 60))), key=lambda q: q[0])
        o = best[1]; k = min(len(a) + min(0, o), len(b) - max(0, o)); p, q = a[max(0, -o):][:k], b[max(0, o):][:k]; g = q > 2e-4
        print('%-5s %5d-%5d Hz: shift %3d pictures, recording / model (middle value) = %.2f   %s' % (s, lo, hi, o, np.median(p[g] / q[g]), ' '.join('%.1f/%.1f' % (1e3 * u, 1e3 * v) for u, v in list(zip(p, q))[::6])))
