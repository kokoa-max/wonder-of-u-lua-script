"""Cuts the user's horse picture into the pieces the chip draws: the body (with head, neck and tail, legs
removed) and an upper and a lower piece for a front and a back leg. Prints the sizes for the config.
Usage: python cut_photo.py <horse.png> <textures dir>"""
import sys, os
from PIL import Image
src, OUT = sys.argv[1], sys.argv[2]
UP = 4                                        # pieces are enlarged this much (smooth), so they look clean in game
im = Image.open(src).convert("RGBA"); px = im.load(); W, H = im.size
def solid(x, y):
    r, g, b, a = px[x, y]
    return a > 40 and not (r > 235 and g > 235 and b > 235)
GROUND = 138                                  # the bottom of the hooves
LEG_TOP = 101                                 # the body is cut here where the legs hang
HIND = (96, 115, 96, 114)                     # back leg: x from, x to, top (hip joint), hock
FRONT = (151, 171, 97, 118)                   # front leg: x from, x to, top (elbow joint), knee
TAIL_X = 97                                   # left of this is the tail (kept with the body)
def clean(box):
    out = Image.new("RGBA", (box[2] - box[0], box[3] - box[1]), (0, 0, 0, 0)); o = out.load()
    for y in range(box[1], box[3]):
        for x in range(box[0], box[2]):
            if 0 <= x < W and 0 <= y < H and solid(x, y): o[x - box[0], y - box[1]] = px[x, y]
    return out
def save(img, name):
    img = img.resize((img.width * UP, img.height * UP), Image.LANCZOS)
    img.save(os.path.join(OUT, name)); return img.size
# the body: everything above LEG_TOP, the tail all the way down, and a little of each leg's top for overlap
body = Image.new("RGBA", (W, H), (0, 0, 0, 0)); b = body.load()
for y in range(H):
    for x in range(W):
        if solid(x, y) and (y < LEG_TOP or x < TAIL_X): b[x, y] = px[x, y]
bb = body.getbbox(); bodyc = body.crop(bb)
print("body", bb, save(bodyc, "h_body.png"))
cx, cy = (bb[0] + bb[2]) / 2, (bb[1] + bb[3]) / 2
info = {"M": None}
def legcut(name, x0, x1, top, knee):
    # the leg's centre line at its top and at its knee, so each piece hangs straight from its joint
    def centre(y):
        xs = [x for x in range(x0, x1) if solid(x, y)]
        return (min(xs) + max(xs)) / 2 if xs else (x0 + x1) / 2
    ct, ck = centre(top + 2), centre(knee + 2)
    hw = 7
    up = clean((int(ct - hw), top, int(ct + hw) + 1, knee + 2))
    low = clean((int(ck - hw), knee, int(ck + hw) + 1, GROUND))
    print(name, "joint x", ct, "knee x", ck, "upper", save(up, "h_%sup.png" % name), "lower", save(low, "h_%slow.png" % name))
    return ct, top, knee
fr = legcut("f", *FRONT)
hi = legcut("h", *HIND)
M = 0.025                                     # metres per picture pixel: the horse is about 2.7 m long
print("BODY_SIZE = { %.3f, %.3f }" % ((bb[2] - bb[0]) * M, (bb[3] - bb[1]) * M))
print("BODY_Y = %.3f" % ((GROUND - cy) * M))
print("FRONT_AT = { %.3f, %.3f }" % ((fr[0] - cx) * M, (cy - fr[1]) * M))
print("HIND_AT = { %.3f, %.3f }" % ((hi[0] - cx) * M, (cy - hi[1]) * M))
print("front upper len %.3f lower %.3f | hind upper %.3f lower %.3f" % ((fr[2] - fr[1]) * M, (GROUND - fr[2]) * M, (hi[2] - hi[1]) * M, (GROUND - hi[2]) * M))
print("seat over x=132: %.3f, back top there y=" % ((132 - cx) * M), min(y for y in range(H) if solid(132, y)), "-> %.3f above centre" % ((cy - min(y for y in range(H) if solid(132, y))) * M))
