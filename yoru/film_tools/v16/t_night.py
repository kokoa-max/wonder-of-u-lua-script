# the dark picture covers the whole screen, however far out the camera is and wherever it goes. env CASE = far | moves | zooms | follow ; EL = the button (b4 STORM, b9 RAMPAGE ...)
import os
CASE = os.environ.get("CASE", "far"); EL = os.environ.get("EL", "b4"); os.environ["SET"] = ("START_PHASE2=true;" if EL in ("b8", "b9", "b10") else "") + os.environ.get("SET", "")
exec(open('yoru/world.py').read())
L = [Living(3.0), Living(-4.0), Living(9.0)]; start(); secs(3.5)
EFF = St; Z = {"far": 14.0, "moves": 4.0, "zooms": 3.0, "follow": 20.0}[CASE]
G["__CAM"][1], G["__CAM"][2], G["__ZOOM"] = 6.0, 5.0, Z; frames(5)
from PIL import Image
im = Image.open('/home/user/yoru/textures/night.png'); W, H = im.size[0] / 51.1, im.size[1] / 51.1; A_ = 2410 / 1080
G["__BTN"][EL] = True; frames(3); G["__BTN"][EL] = False; bad = []; seen = 0; dark = 0; gap = 0
for k in range(int(6 * FPS)):
    if CASE == "moves": G["__CAM"][1] = 6.0 + 7 * math.sin(k / FPS * 3)
    if CASE == "zooms": G["__ZOOM"] = 3.0 + 9 * min(1, k / FPS / 1.5)
    frame(); cx, cy, z = G["__CAM"][1], G["__CAM"][2], G["__ZOOM"]
    n = next((q for q in snap() if q[0] == "night"), None)
    if not n: continue
    al = n[7] if not isinstance(n[7], (list, tuple)) else 1; seen += 1
    hw, hh = abs(n[4]) * W / 2, abs(n[5]) * H / 2
    d = max((cx + A_ * z) - (n[1] + hw), (n[1] - hw) - (cx - A_ * z), (cy + z) - (n[2] + hh), (n[2] - hh) - (cy - z)); gap = max(gap, d)
    if d > 0.02: bad.append((k, round(d, 2), round(al if isinstance(al, (int, float)) else 1, 2)))
check("there was a dark picture", seen > 20, seen); check("it covers the whole screen in every picture", not bad, (len(bad), bad[:4])); print("        worst gap %.2f m" % gap)
finish("NIGHT %s %s" % (CASE, EL))
