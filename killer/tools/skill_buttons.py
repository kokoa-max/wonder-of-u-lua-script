"""The user's own skill icons -> button pictures for the save: skill_buttons.py <folder with the icons> <textures folder> [sheet.png]
There are two sets: the first form's four, and five for the golden form (*2, the yellow one is used in both forms). Nothing in the icons is redrawn. Only the specks that were left over from cutting them out are taken away (LEFT_OVER), and all four frames are brought to the same size and place:
the seven-sided frame is always FRAME pixels wide in the middle of the picture, flames, water and feathers may stand out over it."""
import os, sys
import numpy as np, cv2
from PIL import Image
IN, OUT = sys.argv[1:3]; FRAME = 256
# file, name of the button, top edge of the frame, its lowest point (x, y)
ICONS = [("39_icon_green", "skill_green", 115, (178, 428)), ("40_icon_blue", "skill_blue", 50, (190, 361)), ("41_icon_light_blue", "skill_light_blue", 100, (174, 412)), ("42_icon_red_nine_weapons", "skill_red", 131, (206, 444)),
         ("57_icon2_green", "skill_green2", 115, (178, 428)), ("56_icon2_blue", "skill_blue2", 50, (190, 361)), ("54_icon2_light_blue", "skill_light_blue2", 100, (174, 412)), ("53_icon2_red", "skill_red2", 131, (206, 444)),
         ("55_icon2_yellow", "skill_yellow", 27, (207, 338))]
def corner(a, box, mid):
    """repairs the lower right corner of the frame, where something had been rubbed out: the frame is the same on both sides, so the clean lower left corner is put there, mirrored"""
    x0, y0, x1, y1 = box; best = min(range(2 * mid - 6, 2 * mid + 7), key=lambda s: int(np.abs(a[y0 - 60:y0 - 14, x1 - 18:x1, 3].astype(int) - a[y0 - 60:y0 - 14, s - x1 + 1:s - x1 + 19, 3][:, ::-1]).sum()
                                 + np.abs(a[y1:y1 + 30, x0 - 50:x0, 3].astype(int) - a[y1:y1 + 30, s - x0 + 1:s - x0 + 51, 3][:, ::-1]).sum()))
    b = a.copy(); b[y0:y1, x0:x1] = a[y0:y1, best - x1 + 1:best - x0 + 1][:, ::-1]; print("    mirrored round", best / 2); return b
def clean(name, a):
    b = a.copy(); name = name.rstrip("2")                                            # (the same crumbs are in both sets: the frames lie in the same place)
    if name == "skill_green": b = corner(a, (250, 358, 326, 394), 178)
    if name == "skill_blue": b = corner(a, (278, 288, 338, 322), 190); b[73, 68] = 0
    if name == "skill_yellow": b = corner(a, (290, 262, 356, 300), 207)
    if name == "skill_blue":
        for y in range(73, 89):                                                      # the small black block beside the feathers: the outline runs straight on instead
            e = 311.5 + (y - 72) * 7 / 16.0
            for x in range(308, 322): k = min(1.0, max(0.0, e - x + .5)); b[y, x, 3] = int(b[y, x, 3] * k)
    if name == "skill_red": b[407, 215] = b[407, 214]
    f = np.pad((b[..., 3] < 60).astype(np.uint8), 1, constant_values=1); m = np.zeros((f.shape[0] + 2, f.shape[1] + 2), np.uint8); cv2.floodFill(f, m, (0, 0), 2); out = f[1:-1, 1:-1] == 2
    near = cv2.dilate(out.astype(np.uint8), np.ones((5, 5), np.uint8)) > 0; seam = ~near & (b[..., 3] >= 60) & (b[..., 3] < 255); b[..., 3][seam] = 255      # (thin seams inside that let a little of the background through)
    return b
S = []
for f, name, top, tip in ICONS:
    a = np.asarray(Image.open(os.path.join(IN, f + ".png")).convert("RGBA")).copy(); b = clean(name, a); n = int((np.abs(a.astype(int) - b).max(2) > 6).sum())
    h = tip[1] - top; cx, cy = tip[0] + .5, top + h / 2; r = 222; q = np.zeros((2 * r, 2 * r, 4), np.float32); H, W = b.shape[:2]; ox, oy = int(round(cx - r)), int(round(cy - r))
    for y in range(max(0, -oy), min(2 * r, H - oy)): q[y, max(0, -ox):min(2 * r, W - ox)] = b[y + oy, max(0, ox):min(W, ox + 2 * r)]
    assert int((b[..., 3] > 0).sum()) == int((q[..., 3] > 0).sum()), name                       # (nothing is cut off)
    q[..., :3] *= q[..., 3:] / 255; m = int(round(2 * r * FRAME / (h + .5) / 2)) * 2; q = cv2.resize(q, (m, m), interpolation=cv2.INTER_AREA); q[..., :3] /= np.maximum(q[..., 3:], 1e-3) / 255
    im = Image.fromarray(np.clip(q + .5, 0, 255).astype(np.uint8), "RGBA"); os.makedirs(os.path.join(OUT, "buttons"), exist_ok=True); im.save(os.path.join(OUT, "buttons", name + ".png")); S.append((a, b, im)); print(name, im.size, "frame", h, "| pixels cleaned:", n)
# all of them in gray: the red one is shown like that as long as it is locked, all of them while he sits on his motorcycle. The same pictures, only without their colours and darker
for i, name in enumerate(q[1] + "_gray" for q in ICONS):
    im = np.asarray(S[i][2]).astype(np.float32); v = im[..., :3].max(2) * .55 + im[..., :3] @ np.array([.30, .59, .11], np.float32) * .45; v = 24 + v * .52
    g = np.dstack([v * .97, v * .985, v * 1.03, im[..., 3]]); g[..., :3][im[..., 3] == 0] = 0
    gray = Image.fromarray(np.clip(g + .5, 0, 255).astype(np.uint8), "RGBA"); gray.save(os.path.join(OUT, "buttons", name + ".png")); print(name, gray.size)
if len(sys.argv) > 3:
    Z = 6; o = Image.new("RGB", (5 * 370, 380 * 2 + 2 * 250), (125, 123, 118))
    for k, (a, b, im) in enumerate(S): o.paste(im, ((k % 4 if k < 8 else 4) * 370 + 3, 6 + (k // 4 if k < 8 else 1) * 380), im)
    for k, (i, box) in enumerate([(4, (253, 348, 313, 388)), (5, (265, 278, 325, 318)), (5, (296, 62, 356, 102)), (8, (285, 256, 345, 296)), (7, (185, 385, 245, 425))]):
        for j in (0, 1): im = Image.fromarray(S[i][j]).crop(box).resize((360, 240), Image.NEAREST); o.paste((200, 60, 200), (k * 370 + 3, 760 + j * 250, k * 370 + 363, 1000 + j * 250)); o.paste(im, (k * 370 + 3, 760 + j * 250), im)
    o.save(sys.argv[3])
