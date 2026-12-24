# the blue robe in a jump: a strip of pictures of one setting (CHIP=..., NAME=...)
exec(open('yoru/world.py').read()); exec(open('yoru/draw.py').read()); start(); secs(2.0); F = []; N_ = os.environ['NAME']
G["__BTN"]["b5"] = True; frames(2); G["__BTN"]["b5"] = False
for i in range(14): frames(7); A = St()["A"]; F.append(show(snap(), 215, 300, 140, A["x"], .12 - A["y"], "%s %d" % (N_, i)))
sheet(F, 14, 'yoru/y2/sh/fall_%s.png' % N_); print(N_, errors()[:2])
