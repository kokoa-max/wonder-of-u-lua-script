# the sound as a picture: hear.py <out.png>  (orange = his sounds, blue = the music; below: which pitches)
import numpy as np, wave, sys
from PIL import Image, ImageDraw
P = '/tmp/claude-0/s/411227670288/scratchpad/yoru/show/'
def load(p): w = wave.open(p); x = np.frombuffer(w.readframes(w.getnframes()), '<i2').reshape(-1, 2).astype(np.float32) / 32768; return x
def rms(x): x = x.mean(1); n = len(x) // 800; return np.sqrt((x[:n * 800].reshape(n, 800) ** 2).mean(1))
S = load(P + 'sound.wav'); A, H, M = [rms(q) for q in (S, load(P + 'part_his.wav'), load(P + 'part_music.wav'))]
def spec(x, a, b, W=1500, H=230):
    SR = 48000; x = x[int(a * SR):int(b * SR)]; n = 4096; hop = max(1, (len(x) - n) // W); fr = np.stack([x[i * hop:i * hop + n] * np.hanning(n) for i in range(W) if i * hop + n <= len(x)]); Z = np.abs(np.fft.rfft(fr, axis=1)) / n * 4; f = np.fft.rfftfreq(n, 1 / SR)
    ys = np.geomspace(45, 16000, H)[::-1]; idx = np.clip(np.searchsorted(f, ys), 1, len(f) - 1); D = np.clip((20 * np.log10(Z[:, idx].T + 1e-7) + 75) / 60, 0, 1)
    return Image.fromarray((np.stack([np.clip(D * 2.2 - .5, 0, 1), np.clip(D * 2 - 1, 0, 1), np.clip(np.where(D < .5, D * 1.6, 1.6 - D * 1.2), 0, 1)], -1) * 255).astype('uint8'))
W = 1500; R = 420; o = Image.new('RGB', (W, 3 * R), (20, 20, 24)); d = ImageDraw.Draw(o); mono = S.mean(1)
for r, (a, b) in enumerate(((0, 28), (28, 56), (56, 82.3))):
    for t in range(int(a), int(b) + 1): x = (t - a) / (b - a) * W; d.line((x, r * R, x, r * R + 180), fill=(50, 50, 56)); d.text((x + 2, r * R + 2), str(t), fill=(150, 150, 150))
    for q, c in ((M, (90, 140, 255)), (H, (255, 170, 60))): s = q[int(a * 60):int(b * 60)]; d.line([(i / 60 / (b - a) * W, r * R + 180 - min(1, v / .4) * 165) for i, v in enumerate(s)], fill=c, width=2)
    o.paste(spec(mono, a, b), (0, r * R + 186))
o.save(sys.argv[1])
