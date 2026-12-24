# the picture for the user: the whirl large, below it the moves, the thin trail and the light on the sword: still15.py <out>
import sys
sys.argv = [sys.argv[0], 'none', sys.argv[1]]
exec(open('yoru/p9/film15.py').read().split('\nLIST = [')[0])
def part(s, i, ppm, cap, dx=0, low=.20, w=440, h=560, top=100):
    f = FILMS[s][i]; im = picture(dict(f), ppm, ([q[1] for q in f['s'] if q[0] == 'body'] or [f['cx']])[0] + dx, low); im = im.crop(((W - w) // 2, top, (W + w) // 2, top + h)); label(im, cap, small, 12, 12); return im
R = [[part("aura2", 218, 262, "the blue aura: a whirl like water round his feet", 0, .10, 1278, 620, 100)],
     [part("draw", 44, 158, "DRAW, before the cut", 0, .20, 636, 430, 290), part("storm2", 112, 158, "AIR CUTS", .15, .20, 636, 430, 290)],
     [part("walk2", 95, 158, "walking, a fine red line behind his eye", -.10, .20, 636, 430, 290), part("slash2", 44, 158, "SLASH", .55, .20, 636, 430, 290)]]
o = Image.new('RGB', (1278, sum(r[0].height + 6 for r in R) - 6), (15, 15, 20)); y = 0
for r in R:
    x = 0
    for i in r: o.paste(i, (x, y)); x += i.width + 6
    y += r[0].height + 6
label(o, "drawn in my test world, not in the game", small, 14, o.height - 44, True); o.save(sys.argv[2]); print(o.size)
