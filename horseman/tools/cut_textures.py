"""Cuts the user's Headless Horseman pictures into the pieces the chip draws, and prints every joint.
  horse picture -> h_body (no legs, neck or tail), h_neck (neck + head), h_tail, h_fup/h_flow (front leg),
                   h_hup/h_hlow (hind leg)
  rider pictures -> r_head (the flame), r_torso (hood and shoulders), r_cape1..3 (the cape in three pieces
                   that swing), r_middle, r_waist, r_thigh, r_shin, r_foot, r_uarm, r_fore, r_hand
All joints are in each picture's own pixels (x right, y down). The whole picture is the blueprint: every
rider part sits in it unrotated (found by matching), so the rest pose below is exactly the user's picture.
Usage: python cut_textures.py <uploads dir> <textures dir>"""
import sys, os, json
from PIL import Image
U, OUT = sys.argv[1], sys.argv[2]
def load(n): return Image.open(os.path.join(U, n + "-image.png")).convert("RGBA")
def save(im, name):
    im.save(os.path.join(OUT, name + ".png")); return im.size
J = {}
# ---------------- THE HORSE ----------------
hp = load("fa5254e2"); px = hp.load(); W, H = hp.size
def solid(x, y): return 0 <= x < W and 0 <= y < H and px[x, y][3] > 40
GROUND = 109                                   # one below the lowest hoof pixel
FRONT = dict(x0=85, x1=101, top=62, knee=84)  # front leg: elbow ~y 64, knee ~y 84
HIND = dict(x0=21, x1=47, top=57, knee=81)    # hind leg: stifle ~y 59, hock ~y 81
BODY_LEGS = {"front": 67, "hind": 62}          # the body keeps the leg tops down to these rows (overlap)
TAIL = dict(x1=22, y0=47)                      # the tail: x <= 21, below row 47
# the neck: right of a line from the withers (87, 34) down to the chest (104, 66); its pivot is the neck base
NECK_A, NECK_B = (86, 33), (102, 68)
def right_of_neck_line(x, y):
    ax, ay = NECK_A; bx, by = NECK_B
    return (bx - ax) * (y - ay) - (by - ay) * (x - ax) < 0
def is_tail(x, y): return x < TAIL["x1"] and y >= TAIL["y0"]
def is_front(x, y): return FRONT["x0"] <= x < FRONT["x1"] and y >= BODY_LEGS["front"]
def is_hind(x, y): return HIND["x0"] <= x < HIND["x1"] and y >= BODY_LEGS["hind"]
body = Image.new("RGBA", (W, H)); neck = Image.new("RGBA", (W, H)); tail = Image.new("RGBA", (W, H))
b, n, t = body.load(), neck.load(), tail.load()
for y in range(H):
    for x in range(W):
        if not solid(x, y): continue
        p = px[x, y]
        if is_tail(x, y): t[x, y] = p; continue
        if is_front(x, y) or is_hind(x, y): continue
        if right_of_neck_line(x, y) and y < 70:
            n[x, y] = p
            # a strip of the neck stays on the body too, so a nodding neck never shows a gap
            if not right_of_neck_line(x - 4, y): b[x, y] = p
        else:
            b[x, y] = p
def cropped(im):
    bb = im.getbbox(); return im.crop(bb), bb
bodyc, bb = cropped(body); J["h_body"] = {"size": save(bodyc, "h_body"), "box": bb}
neckc, nb = cropped(neck); J["h_neck"] = {"size": save(neckc, "h_neck"), "box": nb}
tailc, tb = cropped(tail); J["h_tail"] = {"size": save(tailc, "h_tail"), "box": tb}
def centre(y, x0, x1):
    xs = [x for x in range(x0, x1) if solid(x, y)]
    return (min(xs) + max(xs)) / 2 if xs else (x0 + x1) / 2
def legcut(name, L):
    top, knee = L["top"], L["knee"]
    ct, ck = centre(top + 3, L["x0"], L["x1"]), centre(knee, L["x0"], L["x1"])
    def piece(y0, y1):
        im = Image.new("RGBA", (L["x1"] - L["x0"], y1 - y0)); o = im.load()
        for y in range(y0, y1):
            for x in range(L["x0"], L["x1"]):
                if solid(x, y) and not is_tail(x, y): o[x - L["x0"], y - y0] = px[x, y]
        return im
    up, low = piece(top, knee + 3), piece(knee - 1, GROUND)
    J["h_%sup" % name] = {"size": save(up, "h_%sup" % name), "box": (L["x0"], top, L["x1"], knee + 3),
                          "a": (ct - L["x0"], 3), "b": (ck - L["x0"], knee - top)}
    hx = centre(GROUND - 3, L["x0"], L["x1"])
    J["h_%slow" % name] = {"size": save(low, "h_%slow" % name), "box": (L["x0"], knee - 1, L["x1"], GROUND),
                           "a": (ck - L["x0"], 1), "b": (hx - L["x0"], GROUND - knee + 1)}
legcut("f", FRONT); legcut("h", HIND)
J["horse"] = {"ground": GROUND, "neck_pivot": (92, 52), "tail_pivot": (19.5, 49)}
# ---------------- THE RIDER ----------------
def keep(im, box, test=None):
    out = Image.new("RGBA", (box[2] - box[0], box[3] - box[1])); o = out.load(); p = im.load()
    for y in range(box[1], box[3]):
        for x in range(box[0], box[2]):
            if p[x, y][3] > 40 and (test is None or test(x, y)): o[x - box[0], y - box[1]] = p[x, y]
    return out
save(load("868b5302"), "r_head")                        # (the flame head of round 10; before: 3ad21665, first: fbd2a426)
tor = load("880b1f54")
def red(x, y):
    r, g, bl, a = tor.load()[x, y]; return r > 120 and g < 70 and bl < 70
# hood and shoulders: rows 0..27; the cape: the red pixels below (x <= 37 next to the chest)
save(keep(tor, (28, 0, 59, 28)), "r_torso")
save(keep(tor, (17, 25, 40, 54), lambda x, y: red(x, y) or (y >= 41 and x == 34)), "r_cape1")
save(keep(tor, (6, 51, 38, 80), red), "r_cape2")
save(keep(tor, (6, 77, 38, 105), red), "r_cape3")
for nm, f in (("r_middle", "c66d4169"), ("r_waist", "a36e18b1"), ("r_thigh", "8f4ebedc"), ("r_shin", "b71cdd93"),
              ("r_foot", "4a76fd65"), ("r_fore", "3b43dcd4"), ("r_hand", "19d1424e")):
    save(load(f), nm)
save(load("f4c15b52").crop((0, 0, 21, 23)), "r_uarm")     # the picture also holds a stray boot below the arm
json.dump(J, open(os.path.join(OUT, "..", "tools", "cut_info.json"), "w"), indent=1)
for k, v in J.items(): print(k, v)
