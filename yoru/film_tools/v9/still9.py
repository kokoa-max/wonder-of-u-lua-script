# the picture for the user: before, now, now with a slash, walking, running: still9.py <out>
import sys
sys.argv = [sys.argv[0], 'none', sys.argv[1]]
exec(open('yoru/p9/film9.py').read().split('\nLIST = [')[0])
def part(s, i, ppm, cap, dx=0.0, w=470):
    f = dict(FILMS[s][i]); im = picture(f, ppm, f['cx'] + dx, .20); im = im.crop(((W - w) // 2, 0, (W + w) // 2, H)); label(im, cap, small, 12, 12); return im
L = [part("aura8", 118, 245, "before"), part("aura2", 163, 245, "now"), part("aura2", 61, 245, "now"), part("walk2", 83, 245, "walking"), part("run2", 75, 245, "running")]
o = Image.new('RGB', (sum(i.width for i in L) + 6 * (len(L) - 1), H), (15, 15, 20)); x = 0
for i in L: o.paste(i, (x, 0)); x += i.width + 6
label(o, "drawn in my test world, not in the game", small, 14, H - 48, True); o.save(sys.argv[2]); print(o.size)
