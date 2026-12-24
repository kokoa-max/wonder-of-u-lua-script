# plays the seven pictures like the game does and compares with the true flow: play.py <out or -> '<changes to K>' <C> <MELT> [from to shown] -> row 1 the true flow, row 2 what the game shows
import sys, json, os
exec(open('yoru/p10/see.py').read().split("if __name__")[0]); from PIL import Image as I_
out, CH, C, MELT = sys.argv[1], json.loads(sys.argv[2]), float(sys.argv[3]), float(sys.argv[4]); A, B, M = (float(sys.argv[5]), float(sys.argv[6]), int(sys.argv[7])) if len(sys.argv) > 7 else (0, 2, 28)
k = dict(rib.K); k.update(CH); N = 7; D = k['L'] / (2 * N)
def pre(p): q = p.astype(np.float32).copy(); q[..., :3] *= q[..., 3:]; return q
def move(im, d, mirror):                                # up by d metres, narrower by exp(-C d)
    a = (-1 if mirror else 1) / np.exp(-C * d); ax = rib.PW / 2
    return np.stack([np.asarray(I_.fromarray(im[..., i], 'F').transform((rib.PW, rib.PH), I_.AFFINE, (a, 0, ax - a * ax, 0, 1, d / rib.PXS), I_.BILINEAR)) for i in range(4)], -1)
def game(t, PIC):
    s = t * N; k0 = int(np.floor(s)); acc = np.zeros((rib.PH, rib.PW, 4), np.float32); G = []
    for q in (k0, k0 + 1): w = np.cos(min(1, abs(s - q)) * np.pi / 2) ** 2; G.append((q % N, min(1, w * (1 + MELT * (1 - w))), (s - q) * D, (q // N) % 2 == 1))
    for n, w, d, m in sorted(G):
        if w > .012: q = move(PIC[n], d, m) * w; acc = q + acc * (1 - q[..., 3:])
    return acc
BG = np.array([125, 123, 118], float) / 255
def on(p): return p[..., :3] + BG * (1 - p[..., 3:])
def true(t): return pre(rib.picture(t % 2, k))
if __name__ == '__main__':
    with ProcessPoolExecutor(4) as ex: PIC = list(ex.map(true, [n / N for n in range(N)]))
    ts = [A + (B - A) * i / M for i in range(M)]
    with ProcessPoolExecutor(4) as ex: T = list(ex.map(true, ts))
    m = rib.picture(1.0, k); z = rib.picture(0.0, k)[:, ::-1]; print('after half the loop it is mirrored: difference %.5f' % np.abs(m - z).max(), end=' | ')
    G = [game(t, PIC) for t in ts]; e = [np.abs(on(a) - on(b)).mean() for a, b in zip(T, G)]; al = np.array([g[..., 3].sum() for g in G])
    print('C %.2f MELT %.2f: game against true flow %.4f, worst %.4f | light varies %.1f %%' % (C, MELT, np.mean(e), max(e), 100 * al.std() / al.mean()))
    if out != '-':
        un = lambda p: np.concatenate([p[..., :3] / np.maximum(p[..., 3:], 1e-4), p[..., 3:]], -1)
        R = [[compose(un(p)) for p in Z] for Z in (T, G)]; o = Image.new('RGB', (M * (W + 3), 2 * (H + 3)))
        for r in range(2):
            for i, im in enumerate(R[r]): o.paste(im, (i * (W + 3), r * (H + 3)))
        o.save(out); print(o.size)
