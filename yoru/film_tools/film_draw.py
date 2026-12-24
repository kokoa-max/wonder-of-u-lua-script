# draws the film's pictures: film_draw.py <outdir> <part> <parts>   |  film_draw.py sheet <out.png>
import sys, json, os
exec(open('yoru/draw.py').read())
W, H = 1280, 720
BOLD = '/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf'
big, small, post = ImageFont.truetype(BOLD, 32), ImageFont.truetype(BOLD, 18), ImageFont.truetype(BOLD, 15)
# scene -> pixels a metre, where the camera looks (None = it follows him), metres of ground below his feet, slow repeat (from second, to second, times)
VIEW = {"stand": (330, None, .32, None), "walk": (300, None, .32, None), "run": (262, None, .34, None), "slash": (222, 2.25, .36, None), "dash": (134, 3.6, 1.55, (.35, 1.15, 4)),
        "draw": (134, 3.6, 1.55, None), "storm": (176, 2.75, .6, None), "dodge": (215, 2.05, .36, (.55, 1.05, 4)), "jump": (126, None, .52, None), "down": (240, None, .34, None)}
ORDER = ["stand", "walk", "run", "slash", "dash", "draw", "storm", "dodge", "jump", "down"]
def posts(cx, ppm, low):
    """a clean background with a post at every metre, so that his speed can be seen"""
    im = Image.new('RGB', (W, H)); d = ImageDraw.Draw(im); gy = H - low * ppm
    for y in range(H): u = y / H; d.line((0, y, W, y), fill=(int(184 - 22 * u), int(192 - 28 * u), int(206 - 38 * u)))
    k0 = int(cx - W / ppm / 2) - 2
    for m in range(k0, int(cx + W / ppm / 2) + 3):
        X = W / 2 + (m - cx) * ppm; five = m % 5 == 0; h = (.55 if five else .22) * ppm; b = 4 if five else 2
        d.rectangle((X - b, gy - h, X + b, gy), fill=(150, 156, 168) if five else (160, 166, 178))
        if five: t = "%d m" % m; w_ = d.textlength(t, font=post); d.text((X - w_ / 2, gy - h - 20), t, font=post, fill=(120, 126, 140))
    return im, gy
PIC = {}
def picture(fr, ppm, cx, low):
    im, gy = posts(cx, ppm, low); P = ppm; d = ImageDraw.Draw(im)
    d.rectangle((0, gy, W, H), fill=(108, 92, 74)); d.rectangle((0, gy, W, gy + 3), fill=(140, 122, 98)); im = im.convert('RGBA')
    for kind, x, y, a, sx, sy, col, al, o in sorted(fr["s"], key=lambda q: q[8]):
        if al is None or al < .02: continue
        t = tex(kind)
        if kind.startswith("melon:"):
            if kind not in BIG: BIG[kind] = grow(t, 8)
            t = BIG[kind]; sx, sy = sx / 8, sy / 8
        elif col != 1 and (tuple(col) != (1, 1, 1) or al < .995):
            q = (kind, tuple(col), round(al, 2))
            if q not in PIC:
                if len(PIC) > 900: PIC.clear()
                a_ = np.array(t).astype(float); a_[..., :3] *= np.array(col); a_[..., 3] *= min(1, al); PIC[q] = Image.fromarray(np.clip(a_, 0, 255).astype(np.uint8), 'RGBA')
            t = PIC[q]
        put(im, t, sx, sy, a, W / 2 + (x - cx) * P, gy - y * P, P)
    return im.convert('RGB')
def label(im, t, f, x, y, right=False):
    d = ImageDraw.Draw(im); w = d.textlength(t, font=f); p = 14
    if right: x = im.width - x - w - 2 * p
    d.rounded_rectangle((x, y, x + w + 2 * p, y + f.size + 18), 8, fill=(24, 22, 30)); d.text((x + p, y + 6), t, font=f, fill=(242, 228, 198))
def frame_of(s, fr, slow=False):
    ppm, cx, low, _ = VIEW[s]; im = picture(fr, ppm, fr["cx"] if cx is None else cx, low)
    label(im, fr["cap"] + ("   (slow motion)" if slow else ""), big, 24, 20); label(im, "my test world, not the game", small, 20, H - 56, True); return im
LIST = []
for s in ORDER:
    F = json.load(open('yoru/film/%s.json' % s)); sl = VIEW[s][3]
    LIST += [(s, i, False) for i in range(len(F))]
    if sl: LIST += [(s, i, True) for i in range(int(sl[0] * 60), int(sl[1] * 60)) for _ in range(sl[2])]
FILMS = {s: json.load(open('yoru/film/%s.json' % s)) for s in ORDER}
if __name__ == "__main__":
    if sys.argv[1] == "sheet":
        T = {"stand": 40, "walk": 80, "run": 110, "slash": 48, "dash": 34, "draw": 140, "storm": 110, "dodge": 50, "jump": 45, "down": 140}
        o = Image.new('RGB', (2 * 900, 5 * 510), (30, 28, 34))
        for k, s in enumerate(ORDER): o.paste(frame_of(s, FILMS[s][T[s]]).resize((896, 504)), ((k % 2) * 900, (k // 2) * 510))
        o.save(sys.argv[2]); print(len(LIST), "pictures in the film =", len(LIST) / 60, "s")
    else:
        out, a, n = sys.argv[1], int(sys.argv[2]), int(sys.argv[3]); os.makedirs(out, exist_ok=True); last, im = None, None
        for k, (s, i, slow) in enumerate(LIST):
            if (k // 8) % n != a: continue
            if last != (s, i, slow): im = frame_of(s, FILMS[s][i], slow); last = (s, i, slow)
            im.save('%s/%05d.jpg' % (out, k), quality=93)
