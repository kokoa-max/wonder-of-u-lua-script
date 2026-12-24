# the solid middle of the dark picture covers the whole screen in every dark move; in the white cut the pale world does, and the ink lies over everything in front of him.
# env CASE = far | moves | zooms | follow | still ; EL = the button
import os
CASE = os.environ.get("CASE", "far"); EL = os.environ.get("EL", "b4"); os.environ["SET"] = ("START_PHASE2=true;LAST_AFTER=0;" if EL in ("b8", "b9", "b10") else "") + os.environ.get("SET", "")
exec(open('yoru/world.py').read())
L = [Living(3.0), Living(-4.0), Living(9.0)]; start(); secs(3.5)
Z = {"far": 14.0, "moves": 4.0, "zooms": 3.0, "follow": 20.0, "still": 2.75}[CASE]
G["__CAM"][1], G["__CAM"][2], G["__ZOOM"] = (6.0, 5.0, Z) if CASE != "still" else (1.25, 2.4, Z); frames(5)
A_ = 2410 / 1080; TX = 51.1
G["__BTN"][EL] = True; frames(3); G["__BTN"][EL] = False; bad, seen, gap, edge = [], 0, -99, []
for k in range(int(6 * FPS)):
    if CASE == "moves": G["__CAM"][1] = 6.0 + 7 * math.sin(k / FPS * 3)
    if CASE == "zooms": G["__ZOOM"] = 3.0 + 9 * min(1, k / FPS / 1.5)
    frame(); cx, cy, z = G["__CAM"][1], G["__CAM"][2], G["__ZOOM"]; a = St()["act"]; ph = a["phase"] if a else None; S_ = snap()
    if EL == "b8":
        if ph not in ("black", "white"): continue
        n = next((q for q in S_ if q[0] == "beam" and q[8] == 7890), None); half = (195 / TX, 23 / TX)                    # (the pale world: its solid part)
        i = next((q for q in S_ if q[0] == "night"), None); t = secs_ = (k)
        if i and ph == "black": edge.append((round(i[1] - 160 / TX * abs(i[4]) - St()["A"]["x"], 2), round(i[1] + 160 / TX * abs(i[4]) - (cx + A_ * z), 2), round(i[2] + 80 / TX * i[5] - (cy + z), 2), round(i[2] - 80 / TX * i[5], 2)))
    else: n = next((q for q in S_ if q[0] == "night"), None); half = (160 / TX, 80 / TX)
    if not n: continue
    seen += 1; hw, hh = abs(n[4]) * half[0], abs(n[5]) * half[1]
    d = max((cx + A_ * z) - (n[1] + hw), (n[1] - hw) - (cx - A_ * z), (cy + z) - (n[2] + hh), (n[2] - hh) - (cy - z)); gap = max(gap, d)
    if d > 0.02: bad.append((k, ph, round(d, 2), round(n[7], 2)))
check("there was a picture that covers it", seen > 20, seen); check("its solid middle covers the whole screen, always", not bad, (len(bad), bad[:3], bad[-2:])); print("        nearest to the edge of the screen: %.2f m (minus = outside)" % gap)
if edge: print("        the ink's solid part: from his x %s | past the right edge %s | above the top %s | its low edge %s" % tuple("%.1f..%.1f" % (min(e[j] for e in edge), max(e[j] for e in edge)) for j in range(4)))
finish("DARK %s %s" % (CASE, EL))
