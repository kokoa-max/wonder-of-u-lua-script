import math
# draws the film's pictures: film_draw.py <outdir> <part> <parts>   |  film_draw.py sheet <out.png>
import sys, json, os
exec(open('yoru/draw.py').read())
W, H = 1280, 720
BOLD = '/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf'
big, small, post = ImageFont.truetype(BOLD, 32), ImageFont.truetype(BOLD, 18), ImageFont.truetype(BOLD, 15)
# scene -> pixels a metre, where the camera looks (None = it follows him), metres of ground below his feet, slow repeat (from second, to second, times)
VIEW = { "last2": (90, .6, .6, "LAST ATTACK"),"stand": (330, None, .32, None), "walk": (300, None, .32, None), "run": (262, None, .34, None), "slash": (222, 2.25, .36, None), "dash": (134, 3.6, 1.55, (.35, 1.15, 4)),
        "draw": (134, 3.6, 1.55, None), "storm": (176, 2.75, .6, None), "dodge": (215, 2.05, .36, (.55, 1.05, 4)), "jump": (126, None, .52, None), "down": (240, None, .34, None), "wake": (250, None, .34, None), "stand2": (250, None, .32, None), "walk2": (230, None, .32, None), "run2": (210, None, .34, None), "slash2": (190, 2.25, .36, None),
        "dash2": (120, 3.6, 1.2, None), "draw2": (120, 3.6, 1.2, None), "storm2": (150, 2.75, .6, None), "dodge2": (190, 2.05, .36, None), "white": (128, .6, .6, None)}
ORDER = ["stand", "walk", "run", "slash", "dash", "draw", "storm", "dodge", "jump", "down"]
def posts(cx, ppm, low):
    """a plain grey room with a line at every metre (as grey as the map he will really stand on), so that his speed and his fire can be judged"""
    im = Image.new('RGB', (W, H), (125, 123, 118)); d = ImageDraw.Draw(im); gy = H - low * ppm
    k0 = int(cx - W / ppm / 2) - 2
    for m in range(k0, int(cx + W / ppm / 2) + 3):
        X = W / 2 + (m - cx) * ppm; five = m % 5 == 0; d.line((X, 0, X, gy), fill=(108, 106, 102) if five else (117, 115, 110), width=2)
        if five: t = "%d m" % m; w_ = d.textlength(t, font=post); d.text((X + 6, gy - 22), t, font=post, fill=(96, 94, 91))
    for k in range(0, int(gy / ppm) + 2): Y = gy - k * ppm; d.line((0, Y, W, Y), fill=(117, 115, 110), width=2)
    return im, gy
PIC = {}
FRONT = 100000                                              # (orders from here on: pictures in the layer in front of the ground)
def lay(im, items, P, cx, gy, wcut=False):
    for kind, x, y, a, sx, sy, col, al, o in items:
        if al is None or al < .02: continue
        if kind == "box":
            q = [int(v * (col[i] if col != 1 else 1)) for i, v in enumerate((150, 104, 58))]; e = [int(v * .7) for v in q]; X, Y, r_ = W / 2 + (x - cx) * P, gy - y * P, .25 * P
            d = ImageDraw.Draw(im); lw = max(1, int(P * .03))
            if a or abs(sx) != 1 or abs(sy) != 1:            # (a board: as big as it is, and turned)
                c_, s_ = math.cos(math.radians(a)), math.sin(math.radians(a)); C = [(X + u * r_ * sx * c_ - v * r_ * sy * s_, Y - u * r_ * sx * s_ - v * r_ * sy * c_) for u, v in ((-1, -1), (1, -1), (1, 1), (-1, 1))]
                d.polygon(C, fill=tuple(q) + (255,)); d.line(C + [C[0]], fill=tuple(e) + (255,), width=lw); continue
            d.rectangle((X - r_, Y - r_, X + r_, Y + r_), fill=tuple(q) + (255,), outline=tuple(e) + (255,), width=lw); d.line((X - r_, Y - r_, X + r_, Y + r_), fill=tuple(e) + (255,), width=max(1, int(P * .03))); continue
        t = tex(kind)
        if kind.startswith("melon:"):
            if kind not in BIG: BIG[kind] = grow(t, 8)
            t = BIG[kind]; sx, sy = sx / 8, sy / 8
        if col != 1 and (tuple(col) != (1, 1, 1) or al < .995):
            q = (kind, tuple(col), round(al, 2))
            if q not in PIC:
                if len(PIC) > 900: PIC.clear()
                a_ = np.array(t).astype(float); a_[..., :3] *= np.array(col); a_[..., 3] *= min(1, al); PIC[q] = Image.fromarray(np.clip(a_, 0, 255).astype(np.uint8), 'RGBA')
            t = PIC[q]
        put(im, t, sx, sy, a, W / 2 + (x - cx) * P, gy - y * P, P)
def picture(fr, ppm, cx, low):
    """as the game draws it: the ground lies in front of all pictures in the usual layer. When the chip has taken the camera (white cut) its place and its zoom are used"""
    if fr.get("cam"): cx, cy, z_ = fr["cam"]; ppm = H / 2 / z_; low = H / 2 / ppm - cy
    im, gy = posts(cx, ppm, low); P = ppm; im = im.convert('RGBA'); L = sorted(fr["s"], key=lambda q: q[8])
    lay(im, [q for q in L if q[8] < FRONT], P, cx, gy); d = ImageDraw.Draw(im)
    if gy < H: d.rectangle((0, gy, W, H), fill=(47, 47, 48)); d.rectangle((0, gy, W, gy + max(1, .02 * P)), fill=(38, 38, 39))
    lay(im, [q for q in L if q[8] >= FRONT], P, cx, gy)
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
