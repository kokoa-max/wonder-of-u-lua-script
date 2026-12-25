# the finished save: does it hold what it should, stored the way the Horsemen save (which works in the real game) stores it?
import sys, zipfile, json, re, io, collections, os
from PIL import Image
import numpy as np
from melon_lua import MelsaveSession
P = sys.argv[1]; REF = '/home/user/Headless Horsemen.melsave'; CODE = open(sys.argv[2], encoding='utf-8').read(); T = '/home/user/yoru/textures/'
def load(p): z = zipfile.ZipFile(p); return z, json.loads(z.read('Data'))
z, d = load(P); zr, dr = load(REF); bad = 0
def deep(o):
    if isinstance(o, str) and o[:1] in '[{':
        try: return deep(json.loads(o))
        except Exception: return o
    if isinstance(o, dict): return {k: deep(v) for k, v in o.items()}
    if isinstance(o, list): return [deep(v) for v in o]
    return o
def strings(o):
    if isinstance(o, str): yield o
    elif isinstance(o, dict):
        for v in o.values(): yield from strings(v)
    elif isinstance(o, list):
        for v in o: yield from strings(v)
A, B = [[deep(c['saveObjects']) for c in q['saveObjectContainers']] for q in (d, dr)]
print('objects by id:', dict(collections.Counter(o['objectId'] for o in A)), '| Horsemen:', dict(collections.Counter(o['objectId'] for o in B)))
chip = next(o for o in A if o['objectId'] == 507707712); ok = any(CODE.strip() in x for x in strings(chip)); print('the chip holds the script as it is:', ok); bad += not ok
rc = next(o for o in B if o['objectId'] == 507707712)
print('chip speed', [re.search(r'lua_chip_tps\W+(\d+)', json.dumps(q)) and re.search(r'lua_chip_tps\W+(\d+)', json.dumps(q)).group(1) for q in (chip, rc)])
def flat(o, pre=''):
    out = {}
    if isinstance(o, dict):
        for k, v in o.items(): out.update(flat(v, pre + '.' + k))
    elif isinstance(o, list): out[pre + '[]'] = len(o)
    else: out[pre] = o if not isinstance(o, str) or len(o) < 60 else '<text>'
    return out
for oid in sorted({o['objectId'] for o in A}):
    a = [flat(o) for o in A if o['objectId'] == oid]; b = [flat(o) for o in B if o['objectId'] == oid]
    if not b: print('no such object in the reference:', oid); bad += 1; continue
    ka, kb = set().union(*a), set().union(*b); vals = lambda L, k: {json.dumps(q.get(k)) for q in L}
    diff = {k: (sorted(vals(a, k))[:2], sorted(vals(b, k))[:2]) for k in ka | kb if not vals(a, k) <= vals(b, k)}
    diff = {k: v for k, v in diff.items() if not re.search(r'(?i)pos|\.x$|\.y$|\.z$|\.w$|angle|rot|uid|guid|\.id$|ID$|Id$|order|constraints|texture|sprite|mechanic', k)}
    print('object', oid, 'x', len(a), '| stored differently from the working save:', diff if diff else 'nothing')
W = [(c['mechCon']['inputID'], c['mechCon'].get('outputID')) for o in A for c in (o.get('constraints') or []) if isinstance(c, dict) and 'mechCon' in c]
to = [q for q in W if q[0] not in ('entity', 'Element shown')]; sw = sorted(q[1] for q in W if q[0] == 'Element shown'); print('wires that switch the buttons:', sw); bad += sw != ['form1'] * 2 + ['form2'] * 3
want = re.findall(r'"(\w+)"', re.search(r"\bSYNTH_INPUTS\s*= \{([^}]*)\}", CODE).group(1)) + ["walker", "spare", "pad", "self_chip", "hb1", "hb2", "dmg1", "dmg2", "hits1", "hits2", "cnt1", "cnt2", "living", "living_trigger", "inside", "all_trigger"] + (["lamp"] if "LAMP_INPUT" in open(sys.argv[2], encoding="utf-8").read() else [])          # (the lamp of his aura: from version 11 on)
print('wires to the chip complete:', sorted(set(q[0] for q in to)) == sorted(want), '| sensor wires', sum(q[0] == 'entity' for q in W)); bad += sorted(set(q[0] for q in to)) != sorted(want)
used = set(re.findall(r'(?:inEnt|readEnt|entIn|inputs\.\w+)\(?\[?"(\w+)"', CODE)); print('inputs named in the script but not wired:', sorted(u for u in used if u not in want))
exec(open('hh/savepics.py').read().replace('def load(', 'def pics(')); G = pics(P)
SHP = json.load(open(T + 'shapes.json')); sec = lambda n: re.search(r"\n    %s\s*= \{(.*?)\n    \}," % n, CODE, re.S).group(1)
PCS = [(t, int(o)) for k, t, o in re.findall(r'\{ "(\w+)", "(\w+)", (\d+) \}', sec("PIECES"))]
for k, l, o in re.findall(r'\{ "(\w+)", (\d), (\d+) \}', sec("WORN")):
    n, m = SHP[k]["strips"], SHP[k]["links"]; PCS += [("%s_%d%d" % (k, i + 1, j + 1), int(o) + (i * m + j) * 10) for i in range(n) for j in range(m)]
for k, t, o, n in re.findall(r'\{ "(\w+)",\s*"(\w+)",\s*(\d+), (\d+) \}', sec("FX")): PCS += [(t, int(o) + i * 10) for i in range(int(n))]
wrong = []
for t, o in PCS:
    im = G.get(o)
    if im is None: wrong.append((t, o, 'no picture')); continue
    a, b_ = np.array(im), np.array(Image.open(T + t + '.png').convert('RGBA'))
    if a.shape != b_.shape or (np.abs(a.astype(int) - b_)[(a[..., 3] > 0) | (b_[..., 3] > 0)] > 0).any(): wrong.append((t, o, a.shape, b_.shape))
print('pictures in the save:', len(G), '| wanted:', len(PCS), '| different from the drawn ones:', wrong[:5] if wrong else 'none'); bad += len(wrong)
print('texture files', sum('exture' in n for n in z.namelist()), '| size', os.path.getsize(P) // 1024, 'KB | bad things found:', bad)
t = MelsaveSession(P).load(); t.run_ticks(300); L = [str(l) for l in t.runner.logs]
ok_ = all(any(w in l for l in L) for w in (' loaded', 'walking block is ready', 'sprites ready', 'synthesizers wired')); er_ = sum('error' in l.lower() for l in L)
print('THE SCRIPT STARTS FROM THE SAVE:', ok_, '| error lines:', er_, '|', 'ALL GOOD' if ok_ and not er_ and not bad else 'NOT GOOD: DO NOT SEND')
for l in L[:12]: print('   ', l[:170])
