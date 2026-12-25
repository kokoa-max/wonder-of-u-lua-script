# the game's own sounds in the recordings, measured the same way as the cues (as an ear hears them, loudest 0.1 s)
import sys, numpy as np, wave; sys.path.insert(0, '/tmp/claude-0/s/411227670288/scratchpad/yoru/v22'); import cues
def rd(n): w = wave.open('/tmp/claude-0/s/411227670288/scratchpad/yoru/snd22/rec/%s.wav' % n); return np.frombuffer(w.readframes(w.getnframes()), '<i2').reshape(-1, w.getnchannels()).astype(np.float64).mean(1) / 32768
for n in ('38009', '37968', '37906', '32919', '32949', '32884'):
    y = cues.awt(rd(n)) ** 2; k = 4800; c = np.concatenate([[0], np.cumsum(y)]); L = 10 * np.log10((c[k:] - c[:-k])[::480] / k + 1e-12); t = np.arange(len(L)) * .01; r = []; q = L.copy()
    for _ in range(12):
        i = int(np.argmax(q)); r.append((t[i], L[i])); q[max(0, i - 25):i + 26] = -99
    print('%s: half of the time below %.0f dB, a tenth above %.0f dB | loudest: %s' % (n, np.median(L), np.percentile(L, 90), '  '.join('%.1fs %.0f' % x for x in r)))
