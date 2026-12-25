"""Draws the picture for what is wiped out in WHITE, my own.   usage: draw_wipe.py <textures folder>
wmelon = the outline of a standing living, nothing but white, with a thin soft shine round it. A script can only make things darker, never white: so a living that may not come back is hidden,
         and this stands in its place, just as big and turned just like it, until the white cut goes through"""
import os, sys
import numpy as np
from PIL import Image, ImageFilter
K, SS, PAD = 4, 4, 14                                   # so many pixels of this picture for one pixel of the game; drawn that much bigger; room for the shine
# its parts from the side, measured in the game: middle (metres from the hip), width and height (pixels of the game)
PARTS = [(0, .622, 10, 10), (0, .424, 8, 10), (0, .248, 8, 10), (0, .072, 8, 9), (0, .344, 4, 13), (.01, .086, 5, 13), (0, -.13, 4, 13), (0, -.39, 4, 13), (.015, -.55, 7, 3)]
M = 51.1                                                # pixels of the game in one metre
def figure():
    x0, x1 = min(x * M - w / 2 for x, y, w, h in PARTS), max(x * M + w / 2 for x, y, w, h in PARTS)
    y0, y1 = min(y * M - h / 2 for x, y, w, h in PARTS), max(y * M + h / 2 for x, y, w, h in PARTS)
    W, H = int(np.ceil((x1 - x0) * K)) + 2 * PAD, int(np.ceil((y1 - y0) * K)) + 2 * PAD; W += W % 2; H += H % 2
    cx, cy = (x0 + x1) / 2, (y0 + y1) / 2               # what lies in the middle of the picture
    a = np.zeros((H * SS, W * SS), 'float32'); u = K * SS
    X, Y = (np.arange(W * SS) + .5 - W * SS / 2) / u + cx, (H * SS / 2 - np.arange(H * SS) - .5) / u + cy
    for x, y, w, h in PARTS:
        dx, dy = np.abs(X - x * M)[None, :], np.abs(Y - y * M)[:, None]
        a[(dx <= w / 2 + .35) & (dy <= h / 2 + .35) & ((dx <= w / 2 - .6) | (dy <= h / 2 - .6))] = 1          # (a hair bigger than the real one, its corners are missing, as in the game)
    big = Image.fromarray((a * 255).astype('uint8'))                                                        # (the small notches between its parts are filled)
    k = 4; q = big.resize((big.width // k, big.height // k), Image.NEAREST); r = 2 * int(1.1 * u / k) + 1; q = q.filter(ImageFilter.MaxFilter(r)).filter(ImageFilter.MinFilter(r)).resize(big.size, Image.NEAREST)
    im = Image.fromarray(np.maximum(np.asarray(big), np.asarray(q))).resize((W, H), Image.BOX); s = np.asarray(im).astype(float) / 255
    g = np.asarray(im.filter(ImageFilter.GaussianBlur(5))).astype(float) / 255
    al = np.maximum(s, np.clip(g * .55, 0, .5)); o = np.zeros((H, W, 4)); o[..., :3] = 255; o[..., 3] = np.round(al * 255); o[o[..., 3] < 4] = 0
    return Image.fromarray(o.astype('uint8'), 'RGBA'), cx / M, cy / M
def main(tex):
    im, cx, cy = figure(); im.save(os.path.join(tex, 'wmelon.png'), optimize=True)
    low, head = (0, .072), (0, .622)
    # px: so many of its pixels are one of the game's; low: from the middle of the picture to the middle of the lowest part of the body (metres); long: from there to the middle of the head
    return ('    wmelon = { %d, %d, px = %d, low = { %.3f, %.3f }, long = %.3f },' % (im.size + (K, low[0] - cx, low[1] - cy, head[1] - low[1])))
if __name__ == '__main__': print(main(sys.argv[1]))
