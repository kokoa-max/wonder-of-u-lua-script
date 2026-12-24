"""Bright red versions of the horse's and the rider's own pictures, for the moment he is hurt: the same shape, pixel for pixel,
with the same light and shade, only red. usage: draw_red.py <textures dir>"""
import sys
import numpy as np
from PIL import Image
D = sys.argv[1].rstrip('/') + '/'
SRC = {'red_body': 'h_body', 'red_neck': 'h_neck', 'red_tail': 'h_tail', 'red_hup': 'h_hup', 'red_hlow': 'h_hlow', 'red_fup': 'h_fup', 'red_flow': 'h_flow',
       'red_trunk': 'r_trunk', 'red_thigh': 'r_thigh', 'red_shin': 'r_shin', 'red_foot': 'r_foot', 'red_uarm': 'r_uarm', 'red_fore': 'r_fore', 'red_farm': 'r_fararm'}
for out, src in SRC.items():
    im = np.asarray(Image.open(D + src + '.png').convert('RGBA')).astype(float)
    a, L = im[..., 3], im[..., :3].max(axis=2)
    on = a > 40
    lo, hi = np.percentile(L[on], 4), np.percentile(L[on], 97)
    k = np.clip((L - lo) / max(hi - lo, 1), 0, 1) ** 0.9            # its own light and shade, from its darkest to its lightest
    r, g, b = 120 + 130 * k, 6 + 52 * k ** 2, 5 + 40 * k ** 2
    px = np.stack([r, g, b, a], axis=2)
    if src == 'h_neck':                                              # the burning eye stays bright
        eye = (im[..., :3].max(axis=2) > 150) & on
        px[eye, :3] = im[eye, :3]
    Image.fromarray(np.clip(px, 0, 255).astype('uint8'), 'RGBA').save(D + out + '.png')
    print(out, im.shape[1], im.shape[0])
