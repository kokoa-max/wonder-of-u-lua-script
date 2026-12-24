# the picture for the user, version 18: six moments of the white cut: still18.py <out>
import sys, json
out = sys.argv[1]; exec(open('yoru/film_draw.py').read().split('LIST = []')[0]); W, H = 1284, 576; F = json.load(open('yoru/film/white.json')); I = []
for n, cap in ((62, '1  the zoom on his face, as it was'), (104, '2  the camera shoots out: one huge brush cut'), (112, '3  black ink in a white world'), (133, '4  the cut shrinks to a thin double line'), (143, '5  the ink tears away with everybody in its way'), (166, '6  an empty, pale world, then the colours come back')):
    f = F[n]; im = picture(f, 60, f.get('cx', 0), f.get('low', 0)).convert('RGB').crop((0, 0, W, H)).resize((960, 960 * H // W), Image.LANCZOS); label(im, cap, small, 12, 10); I.append(im)
h = I[0].height; o = Image.new('RGB', (1926, 3 * h + 12), (15, 15, 20))
for k, i in enumerate(I): o.paste(i, (k % 2 * 966, k // 2 * (h + 6)))
label(o, 'drawn in my test world, not in the game', small, 14, o.height - 44, True); o.save(out); print(o.size)
