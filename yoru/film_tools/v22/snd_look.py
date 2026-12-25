# the recorded orders through the model of the game: a sound file each, the loudness, and one picture (left: version 21, right: now): snd_look.py <out.png> <scene> ...
import sys, json, numpy as np, wave; sys.path.insert(0, '/tmp/claude-0/s/411227670288/scratchpad/yoru/v22'); import gen, cues
from PIL import Image, ImageDraw
V = '/tmp/claude-0/s/411227670288/scratchpad/yoru/v22/'; SR = 48000; OUT = sys.argv[1]; rows = []
def spec(x, w):
    n = 1024; H = np.hanning(n); T = np.linspace(0, len(x) - n, w).astype(int); S = np.abs(np.fft.rfft(np.stack([x[t:t + n] * H for t in T]), axis=1)) / (n / 4); f = np.fft.rfftfreq(n, 1 / SR)
    y = np.geomspace(300, 20000, 170)[::-1]; D = 20 * np.log10(np.stack([np.interp(y, f, s) for s in S], 1) + 1e-7); return np.clip((D + 104) / 52, 0, 1)
for s in sys.argv[2:]:
    r = []
    for v in ('o', 'n'):
        C = json.load(open(V + 'snd/%s_%s.json' % (v, s))); x = gen.render(C, 60, max(len(f) for f in C)); r.append(x)
        w = wave.open(V + 'snd/%s_%s.wav' % (v, s), 'w'); w.setparams((1, 2, SR, 0, 'NONE', '')); w.writeframes((np.clip(x * 12, -1, 1) * 32767).astype('<i2').tobytes()); w.close()
    L = [cues.awt(x) ** 2 for x in r]; k = 4800; Q = [10 * np.log10(np.convolve(l, np.ones(k) / k, 'valid')[::480] + 1e-12) for l in L]
    print('%-8s loudest 0.1 s: %.1f -> %.1f dB | the loudest tenth of the time: %.1f -> %.1f dB | loudness of the whole scene %+.1f dB' % (s, Q[0].max(), Q[1].max(), np.percentile(Q[0], 90), np.percentile(Q[1], 90), 10 * np.log10(L[1].mean() / L[0].mean())))
    rows.append((s, [spec(x, 560) for x in r], len(r[0]) / SR))
im = Image.new('RGB', (2 * 566 + 6, len(rows) * 190), (24, 24, 28)); d = ImageDraw.Draw(im)
for i, (s, S, T) in enumerate(rows):
    for j, q in enumerate(S):
        c = np.stack([np.clip(q * 2.2, 0, 1), np.clip(q * 2.2 - .7, 0, 1), np.clip(q * 2.2 - 1.3, 0, 1)], 2); im.paste(Image.fromarray((c * 255).astype('uint8')), (3 + j * 569, i * 190 + 16))
        d.text((6 + j * 569, i * 190 + 2), '%s  %s  %.1f s   (300 Hz below, 20000 Hz above)' % (s, 'version 21' if j == 0 else 'NOW', T), fill=(255, 230, 150))
im.save(OUT); print(im.size)
