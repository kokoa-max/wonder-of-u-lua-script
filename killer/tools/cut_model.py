"""Cuts the back of his head ("nape") out of the user's own drawing of him from the front and from behind (your_pictures/50_front_and_behind.png). The pixels are taken over as they are.
(Head and neck from the front: the same head as from the side; where it sits on the collar was measured in the drawing: 3 pixels ahead of the middle of his collar, 1 above its edge -> rig.VIEW.)
usage: python cut_model.py <the drawing> <textures folder> <shapes.json>"""
import sys, json, os
from PIL import Image
import numpy as np
SHEET, TEX, SHAPES = sys.argv[1:4]
A = np.array(Image.open(SHEET).convert("RGBA")); OX, OY = 73, 117                       # the sheet lies here in the drawing
S = A[OY:OY + 232, OX:OX + 296].copy()
x, y, w, h = 262, 12, 22, 27; a = S[y:y + h, x:x + w].copy(); hip = (11, 25)           # where it lies on the sheet, and the joint of his neck in it
P = json.load(open(SHAPES)); im = Image.fromarray(a); b = im.getbbox(); im = im.crop(b); im.resize((im.width * 3, im.height * 3), Image.NEAREST).save(os.path.join(TEX, "nape.png"))
P["parts"]["nape"] = dict(w=im.width, h=im.height, at=[hip[0] - b[0], hip[1] - b[1]], fine=3); print("nape", im.size, P["parts"]["nape"]); json.dump(P, open(SHAPES, "w"))
