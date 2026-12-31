"""The curtain of smoke behind which his face changes, in five moments: it wells up from his collar, closes over his whole head, and then lifts like a curtain, so that the new face is seen from the chin upwards.
The smoke really flows (a small simulation of moving air); it is drawn in his own pixel size (1 picture pixel = 1 of his pixels) in a few clear tones, thin at its edges."""
import numpy as np, cv2
from PIL import Image
N, W, H, CX, CY = 6, 160, 236, 80, 178                                             # moments; size of the picture; where the middle of his head is in it
AT = (.12, .23, .34, .42, .61, .80)               # when each of them is, in seconds
CLOSED = (3, 4)                                                                     # in these nothing of his head is seen
TONES = [(28, 27, 32), (45, 44, 50), (65, 64, 70), (88, 87, 92), (114, 113, 117), (143, 142, 145), (174, 173, 175)]
S = 2                                                                               # the air is worked out twice as fine
def field(r, cell, h, w): g = r.random((int(h / cell) + 5, int(w / cell) + 5)).astype(np.float32); g = cv2.resize(g, (int(g.shape[1] * cell), int(g.shape[0] * cell)), interpolation=cv2.INTER_CUBIC); return g[:h, :w]
def flow(seed=12):
    """-> how thick the smoke is, moment after moment"""
    h, w = H * S, W * S; r = np.random.default_rng(seed); y, x = np.mgrid[0:h, 0:w].astype(np.float32); cx, base = CX * S, (CY + 25) * S; d, u, v = (np.zeros((h, w), np.float32) for _ in range(3)); fx, fy = np.fft.fftfreq(w)[None, :], np.fft.fftfreq(h)[:, None]; k2 = fx * fx + fy * fy; k2[0, 0] = 1
    dt, out, t, turb = 1 / 100, [], 0.0, [(field(r, c * S, h, w), field(r, c * S, h, w)) for c in (22, 11, 6)]; wave = field(r, 13 * S, 500, w); fine = field(r, 5 * S, 500, w)
    def carry(a, du): return cv2.remap(a, (x - u * du).astype(np.float32), (y - v * du).astype(np.float32), cv2.INTER_LINEAR, borderMode=cv2.BORDER_WRAP)
    while len(out) < N:
        on = float(np.clip(t / .04, 0, 1) * np.clip((.45 - t) / .07, 0, 1)); q = int(t * 170) % 480; lane = np.clip((.60 * wave[q] + .40 * fine[q] - .20) / .60, 0, 1)[None, :]; lip = np.exp(-((y - base) / (5.0 * S)) ** 2)
        d += lip * on * dt * 58 * (.45 + 1.1 * lane); push = np.clip(lip * on, 0, 1); v = v * (1 - .5 * push) - .5 * push * (190 + 420 * lane) * S; u = u * (1 - .4 * push) + .4 * push * 150 * (lane - .5) * S
        v -= np.clip(d, 0, 1.2) * dt * 170 * S                                      # warm smoke rises
        for (a, b), s in zip(turb, (210, 260, 220)): m = int(t * 50 * S) % h; u += (np.roll(a, -m, 0) - .5) * np.clip(d, 0, .8) * dt * s * S * 3; v += (np.roll(b, -m, 0) - .5) * np.clip(d, 0, .8) * dt * s * S * 2.4
        u, v = u.astype(np.float32), v.astype(np.float32); c = cv2.Sobel(v, cv2.CV_32F, 1, 0, scale=.125) - cv2.Sobel(u, cv2.CV_32F, 0, 1, scale=.125); m = np.abs(c); gx, gy = cv2.Sobel(m, cv2.CV_32F, 1, 0), cv2.Sobel(m, cv2.CV_32F, 0, 1); l = np.hypot(gx, gy) + 1e-3; u += gy / l * c * dt * 22; v -= gx / l * c * dt * 22      # curls stay curls
        U, V = np.fft.fft2(u), np.fft.fft2(v); q = (fx * U + fy * V) / k2; u, v = np.real(np.fft.ifft2(U - fx * q)).astype(np.float32), np.real(np.fft.ifft2(V - fy * q)).astype(np.float32); u, v = carry(u, dt) * .99, carry(v, dt) * .99; d = carry(d, dt) * (1 - dt * (.2 if t < .46 else 3.1)); t += dt
        if t >= AT[len(out)]: out.append(cv2.resize(d, (W, H), interpolation=cv2.INTER_AREA))
    return out
def moments():
    F = flow(); y, x = np.mgrid[0:H, 0:W].astype(np.float32); head = np.clip(1.6 - np.hypot((x - CX) / 24, (y - CY + 1) / 25) ** 4, 0, 1); g = np.random.default_rng(3); wool = .5 * field(g, 9, H, W) + .3 * field(g, 5, H, W) + .2 * field(g, 3, H, W); out = []
    for i, d in enumerate(F, 1):
        if i in CLOSED: d = np.maximum(d, head * (.75 + .9 * np.roll(wool, -4 * i, 0)))                                                                   # (where the air happens to be clear just there: it is not)
        al = 1 - np.exp(-3.0 * np.maximum(d - .04, 0)); s = cv2.GaussianBlur(np.minimum(d, 2.2), (0, 0), 1.1); b = cv2.GaussianBlur(np.minimum(d, 2.2), (0, 0), 3.2)
        light = (np.roll(s, -1, 0) - np.roll(s, 1, 0)) * .50 + (np.roll(b, -2, 0) - np.roll(b, 2, 0)) * .42 + (np.roll(s, -1, 1) - np.roll(s, 1, 1)) * .16                            # lit from above
        q = .40 + light + .34 * (s - b) + .16 * (wool - .5) - .10 * np.clip((y - CY) / 40, -1, 1); idx = np.digitize(q, (.08, .22, .35, .48, .62, .78)); a = np.zeros((H, W, 4), np.uint8); a[..., :3] = np.array(TONES, np.uint8)[idx]
        low = CY + 27 + 26 * (wool - .5) - 14 * (np.abs(x - CX) / 46) ** 2; far = np.hypot((x - CX) / 1.0, np.maximum(0, y - CY) * .8) - (44 + 1.6 * i) - 46 * (np.roll(wool, -5 * i, 0) - .5); z = np.round(np.clip(al * 1.12, 0, 1) * np.clip((low + 7 - y) / 13, 0, 1) * np.clip(.5 - far / 16, 0, 1) * np.clip((y - 2 - 10 * wool) / 22, 0, 1) * 6) / 6; z[z < .16] = 0; n, lab, st, _ = cv2.connectedComponentsWithStats((z > 0).astype(np.uint8), connectivity=4); keep = np.zeros(n, bool); keep[1:] = st[1:, 4] >= 9; z = z * keep[lab]; a[..., 3] = (z * 255).round(); out.append(a)
    return out
SHOWN = (2, 4, 5)                                                                     # these are in the save: it wells up, is closed, opens (the script lets each of them grow)
def pictures(save):
    for i, a in enumerate((a for k, a in enumerate(moments(), 1) if k in SHOWN), 1):
        im = Image.fromarray(a, "RGBA"); b = im.getbbox() or (0, 0, 4, 4); b = (max(0, b[0] - 1), max(0, b[1] - 1), min(W, b[2] + 1), min(H, b[3] + 1)); save("veil%d" % i, im.crop(b), at=(CX - b[0], CY - b[1]))
if __name__ == "__main__":
    import sys, time
    t0 = time.time(); P = []; pictures(lambda n, im, at: P.append((n, im, at)) or print(n, im.size, at, end=" | ")); print("%.1f s" % (time.time() - t0)); Z = 2; o = Image.new("RGB", (6 * W * Z, 2 * H * Z), (52, 50, 47)); Y_ = "/home/user/killer/your_pictures/"
    def hd(n): h = Image.open(Y_ + n).convert("RGBA"); return h.crop(h.getbbox()).resize((44, 52), Image.NEAREST)
    h1, h2 = hd("36_new_head_mirrored.png"), hd("47_head_golden_burnt_side_2.png")
    for k, (n, im, at) in enumerate(P[:N]):
        X, Y = k % 6 * W * Z, k // 6 * H * Z; g = h1 if k + 1 <= CLOSED[0] else h2; o.paste(g, (X + (CX - 11) * Z, Y + (CY - 13) * Z), g); b = im.resize((im.width * Z, im.height * Z), Image.NEAREST); o.paste(b, (X + (CX - at[0]) * Z, Y + (CY - at[1]) * Z), b)
    o.save(sys.argv[1]); print(o.size)
