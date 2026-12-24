# the picture for the user, version 17: the run large, below it the run of his second form, both hurt frames, his hand on the scabbard, the blood: still17.py <out>
import sys
sys.argv = [sys.argv[0], 'none', sys.argv[1]]
exec(open('yoru/v17/film17.py').read().split('\nLIST = [')[0])
for q in ('stand', 'slash'): FILMS[q] = json.load(open('yoru/film/%s.json' % q))
def part(s, i, ppm, cap, dx=0, low=.20, w=440, h=560, top=100, side=0):
    f = FILMS[s][i]; im = picture(dict(f), ppm, ([q[1] for q in f['s'] if q[0] in ('body', 'run', 'hurt')] or [f['cx']])[0] + dx, low); im = im.crop(((W - w) // 2 + side, top, (W + w) // 2 + side, top + h)); label(im, cap, small, 12, 12); return im
R = [[part("run", 72, 235, "RUN: one still frame, one knee forward, it stretches as he shoots along", -.45, .16, 1278, 390, 312)],
     [part("run2", 97, 200, "the same in his second form", -.70, .16, 636, 440, 264), part("hurt", 46, 200, "HURT: one still frame", .22, .16, 315, 440, 264), part("hurt2", 48, 200, "...in his second form", .08, .16, 315, 440, 264)],
     [part("walk", 60, 200, "calm arm, the other hand holds the scabbard", -.10, .16, 636, 440, 264), part("slash", 66, 200, "blood flies out in a fan", .6, .16, 636, 440, 264)]]
o = Image.new('RGB', (1278, sum(r[0].height + 6 for r in R) - 6), (15, 15, 20)); y = 0
for r in R:
    x = 0
    for i in r: o.paste(i, (x, y)); x += i.width + 6
    y += r[0].height + 6
label(o, "drawn in my test world, not in the game", small, 14, o.height - 44, True); o.save(sys.argv[2]); print(o.size)
