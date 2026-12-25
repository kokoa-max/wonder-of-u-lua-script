# plays a scene in the test world and writes down what the chip tells its synthesizers, picture by picture: CHIP=... snd_rec.py <scene> <out.json>
import sys
OUTS = sys.argv[2]
s = open('yoru/v18/film18.py').read(); a = "        if C[\"on\"]: FR[-1][\"cam\"]"; assert s.count(a) == 1
s = s.replace(a, "        SND.append(voices())\n" + a); a = "FR = []; CAM ="; assert s.count(a) == 1
s = s.replace(a, '''SND = []; NS = 20; VOI = {1000 + i: {"on": 0, "wave type": 0, "pitch": .5, "volume": 0} for i in range(NS)}; SVN = [0]; NC = [0, 0]
def voices():
    sv = G["__SV"]; n = 0
    while sv[SVN[0] + 1] is not None:
        SVN[0] += 1; i, q = str(sv[SVN[0]]).split(":", 1); k, v = q.split("=", 1)
        try: i = int(float(i))
        except ValueError: continue
        if i in VOI and k in VOI[i]: VOI[i][k] = float(v); n += 1
    NC[0] = max(NC[0], n); NC[1] += n
    for i, V in VOI.items(): V["on"] = 1 if G["__SWITCH"][i] in (1, True) else 0
    return [[1, int(V["wave type"]), round(V["pitch"], 3), round(V["volume"], 1)] if V["on"] else None for V in VOI.values()]
''' + a)
exec(s)
import json
json.dump(SND, open(OUTS, 'w')); print('sound orders a picture: most', NC[0], 'mean %.1f' % (NC[1] / max(1, len(SND))), '| most synthesizers at once', max(sum(q is not None for q in f) for f in SND))
