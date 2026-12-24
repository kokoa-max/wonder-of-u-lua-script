# how the joystick is stored in several of my saves
import zipfile, json, sys
def walk(o, path=''):
    if isinstance(o, dict):
        yield path, o
        for k, v in o.items(): yield from walk(v, path + '.' + k)
    elif isinstance(o, list):
        for i, v in enumerate(o): yield from walk(v, path + '[%d]' % i)
    elif isinstance(o, str) and o[:1] in '{[' and len(o) > 2:
        try: yield from walk(json.loads(o), path + '<json>')
        except ValueError: pass
for f in sys.argv[1:]:
    try: d = json.loads(zipfile.ZipFile(f).read('Data').decode('utf-8', 'replace'))
    except Exception as e: print(f, 'not readable', e); continue
    print('=====', f.split('/')[-1]); n = 0
    for p, o in walk(d):
        t = o.get('ElementType', o.get('Type', o.get('type')))
        if t == 22 or (isinstance(t, str) and 'oystick' in t):
            n += 1
            if n < 3: print(json.dumps(o)[:1500])
