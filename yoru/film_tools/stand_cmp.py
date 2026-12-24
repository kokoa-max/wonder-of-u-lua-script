# standing still at the same moment: the version sent before and the new one. stand_cmp.py <chip> <textures> <out.png>
import sys, os
chip, texd, out = sys.argv[1:4]; os.environ['CHIP'] = chip
exec(open('yoru/world.py').read()); exec(open('yoru/draw.py').read().replace("os.environ['TEXDIR'] = '/home/user/yoru/textures/'", "os.environ['TEXDIR'] = %r" % texd))
start(); secs(3.2); im = show(snap(), 700, 1000, 520, St()["A"]["x"], .12); im.save(out); print(out.split('/')[-1], errors()[:2])
