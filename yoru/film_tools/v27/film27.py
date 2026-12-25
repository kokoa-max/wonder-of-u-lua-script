# films his end: film27.py <name of the film> [how: shot | bleed | air | left | run | slash] [seconds] [zoom: pixels a metre at 720p]
import sys, os
OUT, HOW = sys.argv[1], sys.argv[2] if len(sys.argv) > 2 else 'shot'; SEC, Z0 = float(sys.argv[3]) if len(sys.argv) > 3 else 6.0, float(sys.argv[4]) if len(sys.argv) > 4 else 250
os.environ['SET'] = (os.environ.get('SET', '') + ';DODGE_ON=false').strip(';'); sys.argv = ['x', 'stand2']
exec(open('yoru/v20/film20.py').read().split('if S1_ == "hurt": CAM.update')[0])
S = G["__yoru_state"]; CAM.update(z=Z0, low=.42); MARK = {}
if HOW == 'left': stick(-1); frames(20); stick(0); frames(25)
if HOW == 'run': press("b7"); stick(1.0); secs(.9)
if HOW == 'air': button("b5", .25, "")
if HOW == 'slash': G["__BTN"]["b1"] = True; frames(3); G["__BTN"]["b1"] = False; frames(16)
A = St()["A"]; F_ = St()["face"]; CX = A["x"] + .55 * F_; FR.clear(); CAM["x"] = CX
if HOW != 'air': rec(.35, "", cx=CX)
S["hp"] = 5; MARK["x"] = A["x"]
if HOW == 'bleed': rec(3.2, "", cx=CX)
else: shot(60, 0)
if HOW == 'run': stick(0)
MARK["shot"] = len(FR)
def note(t):
    if St()["down"] and "down" not in MARK: MARK["down"] = len(FR)
    L = S["lost"]
    if L and "hit" not in MARK: MARK["hit"] = len(FR)
rec(SEC, "", cx=CX, each=note); MARK["x"] = round(St()["A"]["x"], 4)
MARK["button"] = len(FR); button("b1", 1.6, "", cx=CX)
json.dump(FR, open('yoru/film/%s.json' % OUT, 'w')); json.dump(MARK, open('yoru/film/%s.mark.json' % OUT, 'w'))
print(HOW, len(FR), "pictures", MARK, "| down", St()["down"], "health", St()["hp"], "phase", St()["phase"], "| he is at %.2f, before %.2f" % (St()["A"]["x"], A["x"]), "| errors", errors()[:3]); print([l for l in logs() if "health" in l or "back" in l][-4:])
