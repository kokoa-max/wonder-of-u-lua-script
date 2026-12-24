# how thick is a thin white cut drawn with the old and with the new picture, for several sizes (pixels on a phone, brightness summed across it)
import numpy as np
from PIL import Image
T = 1 / 51.1
old, new = [Image.open(p + 'wcut.png').convert('RGBA') for p in ('/home/user/yoru/previous/before18/textures/', '/home/user/yoru/textures/')]
def line(im, high, thick, ppm, length):
    w = max(1, round(length * ppm)); h = max(1, round(im.height * T * thick / (high * T) * ppm))
    a = np.array(im.getchannel('A').resize((w, h), Image.BOX if h < im.height else Image.BILINEAR)).astype(float) / 255
    m = a[:, w // 4: 3 * w // 4]; return m.sum(0).mean(), (m > .5).sum(0).mean(), m.max(0).mean()
for what, thick, ppm, L in (('eye line', .011 * .38, 1420, 1.9), ('last cut thin', .05, 60, 20), ('last cut thick', .09, 60, 30), ('old white cut', .12, 85, 30)):
    o = line(old, 16, thick, ppm, L); print('%-15s old: light %.2f  over half %.2f  peak %.2f' % ((what,) + o))
    for hi in (44, 30, 24, 20, 18, 16): n = line(new, hi, thick, ppm, L); print('     new, high %2d: light %.2f  over half %.2f  peak %.2f' % ((hi,) + n))
