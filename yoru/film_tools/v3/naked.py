# HOW MUCH OF HIS TROUSERS SHOWS? Every picture is drawn once more with the trousers in plain red (the lowest FREE pixels above the ankle in
# green: "a little above the feet"), everything else black. Counted: red picture pixels. exec after world.py and draw.py
FREE = float(os.environ.get('FREE', 12))
SHAPES = json.load(open('/home/user/yoru/textures/shapes.json')) if os.path.exists('/home/user/yoru/textures/shapes.json') else {}
FLAT = {}
ANKLE = SHAPES['shin']['to'][1] if 'shin' in SHAPES else 74
def flat(kind):
    if kind not in FLAT:
        a = np.array(tex(kind)).copy(); m = a[..., 3] > 110
        a[...] = 0; a[m] = (0, 0, 0, 255)
        if kind == 'thigh': a[m] = (255, 0, 0, 255)
        if kind == 'shin':
            a[m] = (255, 0, 0, 255); y = int((ANKLE - FREE) * a.shape[0] / Image.open('/home/user/yoru/textures/shin.png').height * 2)
            low = m.copy(); low[:y] = False; a[low] = (0, 255, 0, 255)
        FLAT[kind] = Image.fromarray(a, 'RGBA')
    return FLAT[kind]
NPPM = 238                      # (2 pixels for each picture pixel of 0.0084 m)
def naked(items, cx, floor=0):
    W, H = 760, 620; im = Image.new('RGBA', (W, H), (0, 0, 0, 255)); ox = cx - W / NPPM / 2; gy = H - 0.3 * NPPM + floor * NPPM
    for kind, x, y, a, sx, sy, col, al, o in sorted(items, key=lambda q: q[8]):
        if al is None or al < 0.5 or kind.startswith('melon'): continue
        put(im, flat(kind), sx, sy, a, (x - ox) * NPPM, gy - y * NPPM, NPPM)
    p = np.array(im)[..., :3].astype(int); r = (p[..., 0] > 128) & (p[..., 1] < 128)
    return int(r.sum()) / (NPPM * 0.0084) ** 2, r
