# one part of him very large at chosen moments: zoom.py <out.png> <scene> <frames,frames,...> <dx> <y> <w> <h> <ppm>    (scene: walk, run, or a list of buttons like b1)
import sys, os
OUT, WHAT, FR = sys.argv[1], sys.argv[2], [int(v) for v in sys.argv[3].split(',')]
DX, Y0, WW, HH, Z = [float(v) for v in sys.argv[4:9]]
exec(open('yoru/world.py').read()); exec(open('yoru/draw.py').read())
start(); secs(2.5); SH = []
FXK = ("arc", "line", "spark", "dust", "gore", "blood", "beam", "web", "ring", "shards", "smoke", "night", "bars", "c_", "burst", "slashfx")
def look(cap):
    A = St()["A"]; it = [i for i in snap() if not i[0].startswith(FXK)]
    SH.append(show(it, int(WW * Z), int(HH * Z), Z, A["x"] + DX * St()["face"], Y0, cap))
if WHAT == "walk": stick(.45); secs(1.2)
elif WHAT == "run": G["__BTN"]["b7"] = True; frames(3); G["__BTN"]["b7"] = False; stick(1); secs(1.0)
elif WHAT.startswith("b"): G["__BTN"][WHAT] = True; frames(2); G["__BTN"][WHAT] = False
n = 0
for f in FR: frames(f - n); n = f; look("%s %d" % (WHAT, f))
co = int(os.environ.get("CO", "4")); w = max(i.width for i in SH); h = SH[0].height; o = Image.new('RGB', (co * w, -(-len(SH) // co) * h))
for k, im in enumerate(SH): o.paste(im, ((k % co) * w, (k // co) * h))
o.save(OUT); print(WHAT, o.size, errors()[:3])
