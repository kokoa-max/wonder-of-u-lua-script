# the picture for the user, version 16: the last attack large, below it the fire, AIR CUTS, the white cut with things in its way, the walk: still16.py <out>
import sys
sys.argv = [sys.argv[0], 'none', sys.argv[1]]
exec(open('yoru/p9/film16.py').read().split('\nLIST = [')[0])
def part(s, i, ppm, cap, dx=0, low=.20, w=440, h=560, top=100, side=0):
    f = FILMS[s][i]; im = picture(dict(f), ppm, ([q[1] for q in f['s'] if q[0] == 'body'] or [f['cx']])[0] + dx, low); im = im.crop(((W - w) // 2 + side, top, (W + w) // 2 + side, top + h)); label(im, cap, small, 12, 12); return im
R = [[part("last2", 360, 90, "every third WHITE CUT: his last attack, he stands in the middle of it", 0, .6, 1278, 600, 0)],
     [part("aura2", 66, 235, "the golden aura burns like fire", 0, .12, 636, 560, 160), part("storm2", 122, 158, "AIR CUTS: right around him", .15, .20, 636, 560, 160)],
     [part("last2", 146, 90, "WHITE CUT: all of this is gone, crates too", 0, .6, 636, 330, 210, 40), part("walk2", 41, 150, "his arm swings along when he walks", -.10, .20, 636, 330, 390)]]
o = Image.new('RGB', (1278, sum(r[0].height + 6 for r in R) - 6), (15, 15, 20)); y = 0
for r in R:
    x = 0
    for i in r: o.paste(i, (x, y)); x += i.width + 6
    y += r[0].height + 6
label(o, "drawn in my test world, not in the game", small, 14, o.height - 44, True); o.save(sys.argv[2]); print(o.size)
