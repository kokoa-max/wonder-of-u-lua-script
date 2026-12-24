"""SPRITE SHEETS for the user to draw on, and the way back.

  sheets.py make <out dir>                    writes the five sheets, the single pictures, and layout.json (where every sprite lies on its sheet)
  sheets.py take <picture> <sheet number> [a,b]   reads a sheet the user changed and keeps every changed sprite in your_changes/. a,b: these were drawn past
                                              their boxes and are taken whole, without my lines and labels
  sheets.py take <picture> <sprite name>      reads one single changed sprite (any size: it is fitted to the old one's size when it differs)
  sheets.py star <picture> <spark|line>       a star with a bright middle for the spark or the cut: any size, its middle becomes the middle of the picture
  sheets.py put effects|buttons               lays the changed effects, afterimages or buttons over the freshly made ones in textures/

Changed body parts and cloths are used by cut_final.py itself (it looks into your_changes/). rebuild.sh runs everything in the right order.
On a sheet one pixel is one pixel of the user's own drawings (only the afterimages have two for one, their parts are turned)."""
import json, os, re, shutil, sys
import numpy as np
from PIL import Image, ImageDraw, ImageFont
Y = "/home/user/yoru/"; TEX, CHG, ART = Y + "textures/", Y + "your_changes/", Y + "sheets/art/"
BOLD = "/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf"
# name, what it is, how many texture pixels one drawn pixel is (0 = a cloth: its whole picture, cut into strips afterwards), a hint
SHEETS = [
    ("effects", 700, [("arc", "the shine of the sword", 1, "bright end up, thin tail down"), ("line", "the cut", 1, "lies flat, the script turns it"), ("spark", "the spark", 2, ""),
                      ("dust", "the dust", 1, ""), ("gore", "the blood cloud", 1, ""), ("blood", "the blood drop", 1, ""), ("sword", "the drawn sword", 2, "the guard stays where it is")]),
    ("afterimages", 1240, [("c_stand", "standing", 1, "the feet stay where they are"), ("c_run", "running", 1, "the feet stay where they are"), ("c_cutA", "first cut", 1, "the feet stay where they are"),
                           ("c_cutB", "second cut", 1, "the feet stay where they are"), ("c_dash", "dash", 1, "the feet stay where they are")]),
    ("buttons", 1220, [("slash", "SLASH", 1, ""), ("dash", "DASH", 1, ""), ("draw", "DRAW", 1, ""), ("storm", "STORM", 1, ""), ("jump", "JUMP", 1, ""), ("auto", "AUTO", 1, ""), ("save_icon", "the picture of the save", 1, "")]),
    ("body", 560, [("head", "head", 2, ""), ("body", "torso", 2, ""), ("uarm", "upper arm", 2, ""), ("fore", "forearm", 2, ""), ("hand", "front hand", 2, ""), ("handC", "hand on the sword", 2, ""), ("handB", "back arm", 2, ""),
                   ("thigh", "upper leg", 2, ""), ("shin", "lower leg", 2, ""), ("foot", "foot", 2, ""), ("scabbard", "scabbard", 2, "")]),
    ("clothes", 420, [("robe", "blue robe", 0, ""), ("skirt", "white cloth", 0, ""), ("sleeve", "sleeve", 0, ""), ("veil", "cloth before the face", 0, ""), ("cord", "cord", 0, "")]),
]
BUTTONS = ("slash", "dash", "draw", "storm", "jump", "auto")
INFO = {n: (k, what, big, hint) for k, (_, _, L) in enumerate(SHEETS, 1) for n, what, big, hint in L}
NUMBER = {n: i for i, n in enumerate((n for _, _, L in SHEETS for n, *_ in L), 1)}


ROOM = {n: (6 if n == "blood" else {1: 12, 4: 8}.get(INFO[n][0], 0)) for n in INFO}; ROOM["sword"] = 8        # free room round a sprite in its box (the cloths bring theirs along)


def stored(n): return TEX + ("buttons/" if n in BUTTONS else "") + n + ".png"
def now(n):
    """the sprite as it is used now, in the size it is drawn in, with the free room round it"""
    if os.path.exists(CHG + n + ".png"): return Image.open(CHG + n + ".png").convert("RGBA")
    big = INFO[n][2]; m = ROOM[n]
    if big == 0: return Image.open(ART + n + ".png").convert("RGBA")              # (cut_final.py writes every whole cloth there)
    im = Image.open(stored(n)).convert("RGBA"); im = im.resize((im.width // big, im.height // big), Image.NEAREST) if big > 1 else im
    o = Image.new("RGBA", (im.width + 2 * m, im.height + 2 * m), (0, 0, 0, 0)); o.paste(im, (m, m)); return Image.fromarray(clean(o), "RGBA")
def clean(im):
    """colour under see-through pixels is nothing the user drew: made black, so that two pictures can be compared"""
    a = np.array(im.convert("RGBA")); a[a[..., 3] == 0] = 0; return a


def make(out):
    os.makedirs(out, exist_ok=True); lay = {}
    for num, (title, wide, L) in enumerate(SHEETS, 1):
        big = wide > 900; f = ImageFont.truetype(BOLD, 20 if big else 11); T = ImageFont.truetype(BOLD, 28 if big else 15); gap, lh = (26, 27) if big else (16, 15); probe = ImageDraw.Draw(Image.new("RGBA", (9, 9)))
        x, y, row, boxes, texts = gap, gap + (44 if big else 26), 0, {}, []
        for n, what, _, hint in L:
            im = now(n); lines = ["%d  %s" % (NUMBER[n], what), "%d x %d" % im.size] + ([hint] if hint and big else []); tw = int(max(probe.textlength(t, font=f) for t in lines)) + 2; w = max(im.width + 8, tw)
            if x + w > wide and x > gap: x, y, row = gap, y + row + gap, 0
            top = y + lh * len(lines) + 5; boxes[n] = [x + 4, top + 4, im.width, im.height]; texts.append((x, y, lines)); row = max(row, top + im.height + 8 - y); x += w + gap
        W, H = max([b[0] + b[2] + 4 for b in boxes.values()] + [int(tx + probe.textlength(t, font=f)) for tx, _, ls in texts for t in ls]) + gap, y + row + gap
        s = Image.new("RGBA", (W, H), (0, 0, 0, 0)); d = ImageDraw.Draw(s); d.fontmode = "1"
        d.text((gap, gap // 2), "YORU sheet %d: %s" % (num, title), font=T, fill=(232, 120, 40, 255))
        for tx, ty, ls in texts:
            for i, t in enumerate(ls): d.text((tx, ty + i * lh), t, font=f, fill=(232, 120, 40, 255) if i == 0 else (118, 130, 160, 255))
        for n, (bx, by, bw, bh) in boxes.items():
            d.rectangle((bx - 4, by - 4, bx + bw + 3, by + bh + 3), outline=(118, 130, 160, 255)); s.paste(now(n), (bx, by))
        s.save(os.path.join(out, "Yoru sheet %d %s.png" % (num, title))); lay[str(num)] = {"title": title, "size": [W, H], "boxes": boxes}
        single = os.path.join(out, "single pictures", "%d %s" % (num, title)); os.makedirs(single, exist_ok=True)
        os.makedirs(Y + "sheets/given", exist_ok=True); s.save(Y + "sheets/given/%d.png" % num)      # (what the user got: a sheet that comes back is compared with it)
        for n, what, *_ in L: now(n).save(os.path.join(single, "%02d %s.png" % (NUMBER[n], what)))
        print("sheet %d %-12s %4d x %-4d %2d sprites" % (num, title, W, H, len(L)))
    for n in INFO:                                                               # an afterimage: where the floor under his hips is in the picture that is given out
        if n.startswith("c_"): shutil.copy((CHG if os.path.exists(CHG + n + ".json") else TEX) + n + ".json", Y + "sheets/given/")
    json.dump(lay, open(Y + "sheets/layout.json", "w"), indent=1)


def see_through(im, back):
    """a picture that came back without see-through parts: its background colour is taken away from the edges inwards"""
    a = np.array(im.convert("RGBA")); same = np.abs(a[..., :3].astype(int) - np.array(back)).max(-1) <= 12; seen = np.zeros(same.shape, bool); h, w = same.shape
    todo = [(y, x) for y in range(h) for x in (0, w - 1)] + [(y, x) for x in range(w) for y in (0, h - 1)]
    while todo:
        y, x = todo.pop()
        if 0 <= y < h and 0 <= x < w and same[y, x] and not seen[y, x]: seen[y, x] = True; todo += [(y + 1, x), (y - 1, x), (y, x + 1), (y, x - 1)]
    a[seen] = 0; return Image.fromarray(a, "RGBA")
def keep(n, im, old=None):
    old = clean(old or now(n)); new = clean(im); diff = int((np.abs(old.astype(int) - new.astype(int)).max(-1) > 6).sum())
    if diff < 1: return False
    os.makedirs(CHG, exist_ok=True); Image.fromarray(new, "RGBA").save(CHG + n + ".png")
    if n.startswith("c_"): shutil.copy(Y + "sheets/given/%s.json" % n, CHG)
    print("  %2d %-24s changed: %d pixels" % (NUMBER[n], INFO[n][1], diff)); return True
REACH = {"arc": (20, 26, 19, 4)}                                              # how far past its box (left, up, right, down); every button gets the same all round, so it stays in the middle
def whole(im, given, n, lay):
    """a sprite drawn past its box, with everything round it. My frame lines and labels are taken out; what is under them is filled in from beside them"""
    x, y, w, h = lay["boxes"][n]; W, H = lay["size"]; l, t, r, b = REACH.get(n, (18, 18, 18, 18)); a = np.array(im.convert("RGBA")).astype(float); g = np.array(given.convert("RGBA")).astype(float)
    mine = g[..., 3] > 0
    for bx, by, bw, bh in lay["boxes"].values(): mine[by:by + bh, bx:bx + bw] = False
    x0, y0, x1, y1 = max(0, x - l), max(0, y - t), min(W, x + w + r), min(H, y + h + b); q, m, G = a[y0:y1, x0:x1], mine[y0:y1, x0:x1], g[y0:y1, x0:x1]
    p = q.copy(); p[..., :3] *= p[..., 3:] / 255; p[m] = 0; e = np.pad(p, ((1, 1), (1, 1), (0, 0))); f = np.pad(m, 1, constant_values=True)
    up, dn, le, ri = (e[:-2, 1:-1], e[2:, 1:-1], e[1:-1, :-2], e[1:-1, 2:]); fu, fd, fl, fr = f[:-2, 1:-1], f[2:, 1:-1], f[1:-1, :-2], f[1:-1, 2:]
    ver, hor = m & ~fu & ~fd, m & ~fl & ~fr & (fu | fd); p[ver] = (up[ver] + dn[ver]) / 2; p[hor] = (le[hor] + ri[hor]) / 2; rest = m & ~ver & ~hor
    for _ in range(400):                                                       # (letters: from all sides inwards)
        e = np.pad(p, ((1, 1), (1, 1), (0, 0)), mode="edge"); p[rest] = ((e[:-2, 1:-1] + e[2:, 1:-1] + e[1:-1, :-2] + e[1:-1, 2:]) / 4)[rest]
    k = m & (q[..., 3] > 250) & (p[..., 3] > 225) & (np.abs(q - G).max(-1) > 8); p[k] = q[k]       # solid colour painted over my line is the user's as it is
    al = p[..., 3:]; p[..., :3] = np.where(al > 0, p[..., :3] * 255 / np.maximum(al, 1e-6), 0); o = np.clip(p + .5, 0, 255).astype("uint8"); o[o[..., 3] == 0] = 0
    return Image.fromarray(o, "RGBA"), [x - x0, y - y0]
def star(path, n):
    """the user's star: its middle is where the whitest column and row meet. The picture is made as big as needed to have that point in its middle (512 at most)"""
    im = Image.open(path).convert("RGBA") if isinstance(path, str) else path; a = np.array(im); a[a[..., 3] < (12 if n == "spark" else 1)] = 0; white = (a[..., 3] > 235) & (a[..., :3].min(-1) > 215)
    cx, cy = int(white.sum(0).argmax()), int(white.sum(1).argmax()); im = Image.fromarray(a, "RGBA"); b = im.getbbox(); half = [min(256, max(cx - b[0] + 1, b[2] - cx)), min(256, max(cy - b[1] + 1, b[3] - cy))]
    o = Image.new("RGBA", (half[0] * 2, half[1] * 2), (0, 0, 0, 0)); o.paste(im, (half[0] - cx, half[1] - cy)); lost = a[..., 3].sum() - np.array(o)[..., 3].sum(); os.makedirs(CHG, exist_ok=True); o.save(CHG + n + ".png")
    line = np.nonzero(np.array(o)[max(0, half[1] - 5):half[1] + 5, :, 3].max(0) > 110)[0]; json.dump({"long": int(line.max() - line.min() + 1)}, open(CHG + n + ".json", "w"))
    print("  %2d %-24s a star, %d x %d, its middle was at (%d, %d), its long line is %d pixels, cut off: %.2f %%" % ((NUMBER[n], INFO[n][1]) + o.size + (cx, cy, line.max() - line.min() + 1, 100 * lost / a[..., 3].sum())))
def take(path, which, past=()):
    im = Image.open(path); solid = "A" not in im.getbands() and "transparency" not in im.info; im = im.convert("RGBA")
    if which in INFO:
        want = now(which).size
        if solid: im = see_through(im, im.getpixel((0, 0))[:3])
        if im.size != want: print("  its size is %s, the old one has %s: it is fitted" % (im.size, want)); im = im.resize(want, Image.NEAREST)
        if not keep(which, im): print("  nothing changed")
        return
    L = json.load(open(Y + "sheets/layout.json"))[which]; W, H = L["size"]; given = Image.open(Y + "sheets/given/%s.png" % which).convert("RGBA")
    if im.size != (W, H):
        print("  the sheet came back as %s, it was %s: brought back to its size" % (im.size, (W, H))); assert abs(im.width / W - im.height / H) < .01, "it was cropped: the boxes cannot be found"; im = im.resize((W, H), Image.NEAREST)
    back = im.getpixel((1, 1)); solid = solid or back[3] == 255; got = 0
    for n, (x, y, w, h) in L["boxes"].items():
        q = im.crop((x, y, x + w, y + h))
        if n in past:
            o, by = whole(im, given, n, L); os.makedirs(CHG, exist_ok=True); o.save(CHG + n + ".png"); json.dump({"past": by}, open(CHG + n + ".json", "w")); got += 1; print("  %2d %-24s changed, and taken whole: %d x %d instead of %d x %d" % ((NUMBER[n], INFO[n][1]) + o.size + (w, h))); continue
        got += keep(n, see_through(q, back[:3]) if solid else q, given.crop((x, y, x + w, y + h)))
    print("  %d of %d sprites changed" % (got, len(L["boxes"])))
def put(kind):
    """effects and afterimages, or buttons and the icon (the drawn sword, the body and the cloths are done by cut_final.py)"""
    lua = Y + "src/2_effects.lua"; txt = open(lua).read()
    for n in INFO:
        if n in ("arc", "line", "spark", "dust", "gore"): continue                  # (2026-12-23: the user wants these replaced by mine; theirs stay in your_changes/)
        if not os.path.exists(CHG + n + ".png") or n == "sword" or INFO[n][0] > 3 or (INFO[n][0] == 3) != (kind == "buttons"): continue
        im = Image.open(CHG + n + ".png").convert("RGBA"); big, m = INFO[n][2], ROOM[n]; w, h = im.width - 2 * m, im.height - 2 * m; b = im.getbbox() or (m, m, m, m)
        more = json.load(open(CHG + n + ".json")) if os.path.exists(CHG + n + ".json") and not n.startswith("c_") else {}; was = Image.open(stored(n)).size
        if more: m = 0
        elif b[0] >= m and b[1] >= m and b[2] <= m + w and b[3] <= m + h: im = im.crop((m, m, m + w, m + h)); m = 0
        im.resize((im.width * big, im.height * big), Image.NEAREST).save(stored(n)); print("your picture is used:", NUMBER[n], INFO[n][1], "(it is bigger than the old one)" if im.width * big > was[0] else "")
        if kind == "effects":                                                      # its size, and the point the script turns it round
            if n.startswith("c_"):
                q = json.load(open(CHG + n + ".json")); txt, k = re.subn(r"\n    %s = \{[^\n]*" % n, "\n    %s = { %d, %d, at = { %g, %g }, px = %g }," % ((n,) + tuple(q)), txt); assert k == 1 and im.size == tuple(q[:2]), n
                continue
            f = re.search(r"\n    %s = \{ (\d+), (\d+),?(?: at = \{ ([-\d.]+), ([-\d.]+) \},?)?( ref = \{ \d+, \d+ \},?)?" % n, txt); assert f, n
            px, py = [ROOM[n] + v for v in more["past"]] if "past" in more else (m, m)
            new = "\n    %s = { %d, %d," % (n, im.width * big, im.height * big) + (" at = { %g, %g }," % (float(f[3]) + px, float(f[4]) + py) if f[3] else "")
            if n == "line": new += " long = %d," % (more.get("long") or im.width)
            elif not f[3] and (im.width * big, im.height * big) != was: new += " ref = { %d, %d }," % was      # (one pixel of it stays as big as before)
            elif f[5]: new += f[5].rstrip(",") + ","                                # (it was already put in before: that stays)
            rest = txt[f.end():]; txt = txt[:f.start()] + new.rstrip(",") + ("" if rest.lstrip().startswith("}") else ",") + rest
    if kind == "effects": open(lua, "w").write(txt)


if __name__ == "__main__":
    {"make": lambda: make(sys.argv[2]), "take": lambda: take(sys.argv[2], sys.argv[3], (sys.argv[4:] or [""])[0].split(",")), "star": lambda: star(sys.argv[2], sys.argv[3]), "put": lambda: put(sys.argv[2])}[sys.argv[1]]()
