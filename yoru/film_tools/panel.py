# the panel as it is stored in the save: every button with its own picture, place and size
import zipfile, json, sys, io, re
from PIL import Image, ImageDraw
SAVE, OUT = sys.argv[1:3]; z = zipfile.ZipFile(SAVE); D = json.loads(z.read('Data')); M = z.read('MetaData').decode('utf-8', 'ignore')
els = None
def walk(o):
    global els
    if isinstance(o, dict):
        if o.get('key') == 'uicontrol_elements': els = o
        for v in o.values(): walk(v)
    elif isinstance(o, list):
        for v in o: walk(v)
    elif isinstance(o, str) and 'uicontrol_elements' in o and o[:1] in '[{':
        try: walk(json.loads(o))
        except ValueError: pass
walk(D)
E = els.get('stringValue') or els.get('value') or next(v for k, v in els.items() if isinstance(v, str) and v[:1] in '[{'); E = json.loads(E); E = E if isinstance(E, list) else E.get('Elements') or E
S = 1.0; W, H = 2400, 1080; im = Image.new('RGBA', (W, H), (150, 170, 176, 255)); d = ImageDraw.Draw(im); R = []
for e in E:
    s = json.dumps(e); name = e.get('Name') or e.get('name'); T = e.get('Transform') or e
    def num(*ks):
        for k in ks:
            m = re.search(r'"%s": ?(-?[\d.]+)' % k, s)
            if m: return float(m.group(1))
    R.append((name, e))
print(json.dumps(R[0][1])[:900]); json.dump(E, open('yoru/new1/panel.json', 'w'), indent=1); print([n for n, _ in R], [n for n in z.namelist() if 'icon' in n.lower()])
