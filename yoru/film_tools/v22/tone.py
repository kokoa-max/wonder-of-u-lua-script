# the tone of a slash: how strong each band is beside the 2-4 kHz band, how fast it starts and dies. The cuts in the user's reference clips (studied only) against my recipes
import sys, os, glob, numpy as np, wave; sys.path.insert(0, '/tmp/claude-0/s/411227670288/scratchpad/yoru/v22'); import cues, gen
B = [(300, 1000), (1000, 2000), (2000, 4000), (4000, 8000), (8000, 16000)]
def rd(p): w = wave.open(p); return w.getframerate(), np.frombuffer(w.readframes(w.getnframes()), '<i2').reshape(-1, w.getnchannels()).astype(np.float64).mean(1) / 32768
def bands(x, sr):
    P = np.abs(np.fft.rfft(x * np.hanning(len(x)))) ** 2; f = np.fft.rfftfreq(len(x), 1 / sr); return np.array([10 * np.log10(P[(f >= a) & (f < b)].sum() + 1e-12) for a, b in B])
def flat(x, sr):                                    # 1 = even hiss, 0 = pure tones (2-14 kHz)
    n = 2048; S = [np.abs(np.fft.rfft(x[i:i + n] * np.hanning(n))) ** 2 for i in range(0, len(x) - n, n // 2)]; f = np.fft.rfftfreq(n, 1 / sr); m = (f > 2000) & (f < 14000); return np.mean([np.exp(np.log(s[m] + 1e-14).mean()) / (s[m].mean() + 1e-14) for s in S])
if __name__ == '__main__':
    print('beside the 2-4 kHz band (dB):   0.3-1k   1-2k   2-4k   4-8k  8-16k | hiss 0..1')
    for n in sys.argv[1:]:
        sr, m = rd(n); k = int(.02 * sr); E = np.array([(m[i:i + k] ** 2).sum() for i in range(0, len(m) - k, k)]) + 1e-9; up = E[3:] / np.maximum.reduce([E[2:-1], E[1:-2], E[:-3]]); T = []; q = up * np.sqrt(E[3:])
        for _ in range(7):
            i = int(np.argmax(q)); T.append((i + 3) * .02); q[max(0, i - 20):i + 21] = 0
        R = [(bands(m[int(t * sr):int((t + .15) * sr)], sr), flat(m[int(t * sr):int((t + .15) * sr)], sr)) for t in T if t + .15 < len(m) / sr]; b = np.median([r[0] - r[0][2] for r in R], 0)
        print('%-28s' % os.path.basename(n)[:28], ' '.join('%6.1f' % v for v in b), '|  %.2f   (%d sudden sounds: %s)' % (np.median([r[1] for r in R]), len(R), ' '.join('%.1f' % t for t in sorted(T))))
    for n in ('CUT1', 'CUT2', 'CUT3', 'QUICK1', 'QUICK2', 'BITE', 'DASH', 'HUGE', 'WHITE', 'FLY'):
        for nm, Tb, new in (('21', cues.OLD, 0), ('22', cues.NEW, 1)):
            if Tb['CUE_' + n] is None: continue
            F = cues.cmds(Tb, 'CUE_' + n, new); x = gen.render(F, cues.TPS, len(F[0]))[int(.05 * 48000):int(.2 * 48000)]; b = bands(x, 48000)
            print('%-28s' % (n + ' of version ' + nm), ' '.join('%6.1f' % v for v in b - b[2]), '|  %.2f' % flat(x, 48000))
