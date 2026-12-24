"""Cuts the user's 13 Firing Ablaze pictures into the character's textures (only trimmed, never redrawn).
Usage: python cut_textures.py <folder with the uploads> <textures folder>"""
import sys, os, glob
from PIL import Image
src, out = sys.argv[1], sys.argv[2]
def pic(n): return Image.open(glob.glob(os.path.join(src, "%02d_*" % n))[0]).convert("RGBA")
def trim(im, thr=40):
    a = im.split()[3].point(lambda v: 255 if v > thr else 0)
    return im.crop(a.getbbox())
def keep_biggest(im, thr=40):
    # drop stray specks: keep pixels connected to the biggest piece (plus anything touching it)
    import numpy as np
    a = np.array(im); m = a[:, :, 3] > thr
    H, W = m.shape; lab = np.zeros((H, W), int); n = 0; sizes = {}
    for y in range(H):
        for x in range(W):
            if m[y, x] and not lab[y, x]:
                n += 1; st = [(y, x)]; lab[y, x] = n; c = 0
                while st:
                    cy, cx = st.pop(); c += 1
                    for dy in (-1, 0, 1):
                        for dx in (-1, 0, 1):
                            ny, nx = cy + dy, cx + dx
                            if 0 <= ny < H and 0 <= nx < W and m[ny, nx] and not lab[ny, nx]:
                                lab[ny, nx] = n; st.append((ny, nx))
                sizes[n] = c
    big = [k for k, v in sizes.items() if v >= 8]
    a[~np.isin(lab, big) & m] = 0
    return Image.fromarray(a)
info = {}
def save(name, im):
    im.save(os.path.join(out, name + ".png")); info[name] = im.size
# 1 head with its halo
head = trim(pic(1)); save("s_head", head)
# 2 the chest, with the wing on its back: split into two pictures
w2 = pic(2)
chest = trim(w2.crop((126, 34, 158, 78))); save("s_chest", chest)
wing = w2.copy()
clear = Image.new("RGBA", (158 - 126, 78 - 34), (0, 0, 0, 0)); wing.paste(clear, (126, 34))
wing = trim(wing, 10); save("wing", wing)
save("s_mid", trim(pic(3)))
save("s_low", trim(pic(4)))
save("s_thigh", trim(pic(5)))
save("s_shin", trim(keep_biggest(pic(6))))
save("s_foot", trim(keep_biggest(pic(7))))
save("s_uarm", trim(pic(8)))
save("s_farm", trim(keep_biggest(pic(9))))
save("slash", trim(pic(13), 10))
for k, v in info.items(): print(k, v)
