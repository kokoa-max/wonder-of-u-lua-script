# draws the right half of the panel as stored in the save: panel_draw.py <save> <out>. The canvas is 1920 wide here; the middle is (0, 0)
import zipfile, json, sys, io
from PIL import Image, ImageDraw
z = zipfile.ZipFile(sys.argv[1]); E = json.load(open('yoru/new1/panel.json')); K = 1.5
im = Image.new('RGBA', (int(560 * K), int(1080 * K)), (150, 170, 176, 255)); d = ImageDraw.Draw(im); L = []
for e in E:
    r = e['RectTransformData']; p, s, sc = r['AnchoredPosition'], r['SizeDelta'], (r.get('LocalScale') or {'x': 1, 'y': 1}); w, h = s['x'] * sc['x'], s['y'] * sc['y']; L.append((e['Name'], p['x'], p['y'], w, h))
    key = 'custom_icon_' + e['Id']
    if key not in z.namelist(): continue
    q = Image.open(io.BytesIO(z.read(key))).convert('RGBA'); n = q.size; q = q.resize((round(w * K), round(h * K)), Image.LANCZOS); x, y = (p['x'] - 500) * K - q.width / 2, (540 - p['y']) * K - q.height / 2
    im.alpha_composite(q, (max(0, round(x)), max(0, round(y)))); d.rectangle((x, y, x + q.width, y + q.height), outline=(255, 255, 255, 60)); L[-1] += (n,)
for a in L: print(a)
for i, a in enumerate(L):
    for b in L[i + 1:]:
        ox, oy = min(a[1] + a[3] / 2, b[1] + b[3] / 2) - max(a[1] - a[3] / 2, b[1] - b[3] / 2), min(a[2] + a[4] / 2, b[2] + b[4] / 2) - max(a[2] - a[4] / 2, b[2] - b[4] / 2)
        if ox > 0 and oy > 0: print('squares overlap:', a[0], b[0], round(ox), 'x', round(oy))
im.convert('RGB').crop((0, int(300 * K), im.width, im.height)).save(sys.argv[2]); print(im.size)
