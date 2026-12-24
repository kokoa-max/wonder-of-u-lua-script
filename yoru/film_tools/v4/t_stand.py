# he stands still in the test world: is it the user's assembled picture (21), pixel for pixel?
exec(open('yoru/world.py').read()); exec(open('yoru/draw.py').read())
start(); secs(float(os.environ.get('T', '3.2'))); S = St(); print('pictures', S['nCar'], 'of', len(PICS), '| status', S['status'], '| errors', errors()[:4])
PXM = float(re.search(r"\bPX\s*=\s*([\d.]+)", SRC).group(1)); K = 4; ppm = K / PXM
M = Image.open('/home/user/yoru/your_pictures/final/21_all_together.png').convert('RGBA'); HIPX, GROUND = 79, 245
W, H = 150 * K, 230 * K; BG = (150, 158, 172, 255); low = 12 * K / ppm
def flat(items, dx=0.0):
    o = Image.new('RGBA', (W * 2, H * 2), BG); P = ppm * 2; cx = S['A']['x'] + dx; gy = H * 2 - low * P - S['A']['y'] * P
    for kind, x, y, a, sx, sy, col, al, od in sorted(items, key=lambda q: q[8]):
        if al is None or al < .02 or kind.startswith('melon'): continue
        put(o, tex(kind), sx, sy, a, (x - cx) * P + W, H * 2 - low * P - (y - S['A']['y']) * P, P)
    return o.convert('RGB').resize((W, H), Image.BOX)
got = flat(snap())
want = Image.new('RGBA', (W, H), BG); big = M.resize((M.width * K, M.height * K), Image.NEAREST); want.alpha_composite(big.crop((max(0, HIPX * K - W // 2), max(0, GROUND * K - (H - 12 * K)), big.width, big.height)), (max(0, W // 2 - HIPX * K), max(0, H - 12 * K - GROUND * K))); want = want.convert('RGB')
a, b = np.array(got).astype(int), np.array(want).astype(int); d = np.abs(a - b).max(2); bad = d > 60
print('clearly different: %.1f picture pixels of %d; mean difference %.2f' % (bad.sum() / K / K, (np.abs(b - np.array(BG[:3])).max(2) > 3).sum() / K / K, d.mean()))
o = Image.new('RGB', (W * 3 + 20, H), (20, 20, 24)); o.paste(want, (0, 0)); o.paste(got, (W + 10, 0)); o.paste(Image.fromarray(np.where(bad[..., None], [255, 40, 40], [60, 64, 74]).astype(np.uint8)), (W * 2 + 20, 0)); o.save(os.environ.get('OUTP', 'yoru/stand.png'))
