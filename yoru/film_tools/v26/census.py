# CENSUS: the finished save is started; every single object in it must be protected (K.classify(..., false, true) = "never"), also when no name is protected any more: census.py <save> <names 0|1>
import sys, zipfile, json, re, os, tempfile, collections, io
from melon_lua import MelsaveSession
P = sys.argv[1]; keep = sys.argv[2] == '1'
z = zipfile.ZipFile(P); txt = z.read('Data').decode('utf-8')
def swap(t):
    a = t.count('EXPOSE_STATE = false'); assert a, 'EXPOSE_STATE not found'; t = t.replace('EXPOSE_STATE = false', 'EXPOSE_STATE = true')
    if not keep:
        m = re.search(r'WHITE_NEVER\s*= \{[^}]*\}', t); assert m; t = t.replace(m.group(0), 'WHITE_NEVER = {  }')
        m = re.search(r'WHITE_SPARE\s*= \{[^}]*\}', t); assert m; t = t.replace(m.group(0), 'WHITE_SPARE = {  }')
    return t
new = swap(txt); q = tempfile.mktemp(suffix='.melsave', dir=os.path.dirname(os.path.abspath(__file__)))
o = zipfile.ZipFile(q, 'w', zipfile.ZIP_DEFLATED)
for n in z.namelist(): o.writestr(n, new if n == 'Data' else z.read(n))
o.close()
s = MelsaveSession(q).load(); s.run_ticks(400); os.unlink(q)
G = s.runner._lua.globals()
W = s.runner.world
K, S = G['__yoru_k'], G['__yoru_state']
print('errors', [str(l) for l in s.runner.logs if 'rror' in str(l)][:3])
bad = collections.Counter(); ok = collections.Counter(); ex = {}
for i, e in W.entities.items():
    r = K['classify'](i, False, True); r = r[0] if isinstance(r, tuple) else r
    kind = '%s | vis %s' % (getattr(e, 'name', '?'), getattr(e, 'visible', '?'))
    if r == 'never' or S['own'][i]: ok[(kind, 'own' if S['own'][i] else 'pin or name')] += 1
    else: bad[(kind, str(r))] += 1; ex.setdefault(kind, i)
print('entities', len(W.entities)); print('PROTECTED', dict(ok)); print('NOT PROTECTED', dict(bad), ex)
