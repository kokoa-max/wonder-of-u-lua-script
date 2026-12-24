# draws what yoru/world.py saw. exec(open('yoru/draw.py').read())
os.environ['TEXDIR'] = '/home/user/yoru/textures/'
exec(open('out/draw.py').read())
def tinted(t, c): 
    a = np.array(t).astype(float); a[..., :3] *= np.array(c); return Image.fromarray(np.clip(a, 0, 255).astype(np.uint8), 'RGBA')
TINT = {}
def show(items, W, H, ppm, cx, low, cap=None, bg=None, only=None):
    P = ppm * 2; k = (W * 2, H * 2)
    if (k, bg) not in SKY:
        s = Image.new('RGBA', k); q = ImageDraw.Draw(s)
        for y in range(k[1]): u = y / k[1]; q.line((0, y, k[0], y), fill=bg or (int(178 - 22 * u), int(186 - 30 * u), int(200 - 40 * u), 255))
        SKY[(k, bg)] = s
    im = SKY[(k, bg)].copy(); d = ImageDraw.Draw(im); gy = k[1] - low * P; ox = cx - k[0] / P / 2
    if gy < k[1]: d.rectangle((0, gy, k[0], k[1]), fill=(108, 92, 74, 255)); d.rectangle((0, gy, k[0], gy + 4), fill=(140, 122, 98, 255))
    for m in range(int(ox * 2) - 2, int((ox + k[0] / P) * 2) + 2): X = (m / 2 - ox) * P; d.line((X, gy + 8, X - 16, gy + 32), fill=(90, 76, 60, 255), width=4)
    for kind, x, y, a, sx, sy, col, al, o in sorted(items, key=lambda q: q[8]):
        if only and not only(kind): continue
        if al is None or al < 0.02: continue
        t = tex(kind)
        if kind.startswith("melon:"):
            if kind not in BIG: BIG[kind] = grow(t, 8)
            t = BIG[kind]; sx, sy = sx / 8, sy / 8
        elif (isinstance(col, tuple) and col != (1, 1, 1)) or al < .995:
            q = (kind, col, round(al, 2))
            if q not in TINT:
                a_ = np.array(t).astype(float); a_[..., :3] *= np.array(col); a_[..., 3] *= min(1, al); TINT[q] = Image.fromarray(np.clip(a_, 0, 255).astype(np.uint8), 'RGBA')
            t = TINT[q]
        put(im, t, sx, sy, a, (x - ox) * P, gy - y * P, P)
    im = im.convert('RGB').resize((W, H), Image.BOX)
    if cap: d = ImageDraw.Draw(im); w_ = d.textlength(cap, font=font); d.rectangle((6, 6, 20 + w_, 36), fill=(24, 22, 30)); d.text((13, 9), cap, font=font, fill=(240, 226, 196))
    return im
