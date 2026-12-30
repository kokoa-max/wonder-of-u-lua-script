"""The wind behind Outis while he runs: long thin streaks of pale light that tear off behind him, brightest and thickest close to him, broken into short pieces at their ends.
The script turns the picture upside down, shifts it and stretches it with his speed, so it never stands still. Hard edges, in his own pixel size (1 picture pixel = 1 of his pixels)."""
import numpy as np
from PIL import Image
W, H, X0, Y0 = 300, 200, 286, 198                                                   # size of a picture; where the point on the floor under his hips is in it (he runs to the right)
TONES = [(96, 122, 176), (150, 178, 222), (206, 228, 250), (255, 255, 255)]
# where the air tears off him: (height above the floor, how far ahead of or behind his hips it begins). He leans far forward, so high up it begins further ahead
EDGE = ((186, 34), (174, 6), (160, -18), (148, -34), (130, -40), (112, -36), (96, -30), (78, -34), (58, -44), (40, -52), (24, -46), (10, -40))
def streaks(seed, n):
    r = np.random.default_rng(seed); t = np.full((H, W), -1, int); hs = np.array([e[0] for e in EDGE][::-1], float); xs = np.array([e[1] for e in EDGE][::-1], float)
    places = np.linspace(12, 186, n) + r.uniform(-5, 5, n)
    for i, h in enumerate(places):
        x1 = float(np.interp(h, hs, xs)) + r.uniform(-26, 2); long = r.uniform(70, 235) * (1 if i % 3 else .55); w = r.choice((1.0, 1.6, 2.4, 3.4), p=(.34, .32, .22, .12)); drift = r.uniform(-.018, .018); gaps = r.uniform(0, 1, 40)
        for k in range(int(long)):
            q = k / long; x = int(round(X0 + x1 - k)); y = Y0 - h + drift * k
            if not 0 <= x < W: continue
            if q > .42 and gaps[int(k / 9) % 40] < (q - .42) * 1.25: continue       # (towards its end it is torn into pieces)
            half = w * min(1, q * 9 + .25) * (1 - q) ** .8; y0, y1 = int(round(y - half)), int(round(y + half)) + 1
            tone = 3 if q < .20 else 2 if q < .48 else 1 if q < .78 else 0
            t[max(0, y0):min(H, y1), x] = np.maximum(t[max(0, y0):min(H, y1), x], tone)
            if half > 1.5 and q < .6: t[max(0, y0), x] = max(tone - 1, 0); t[min(H, y1) - 1, x] = max(tone - 1, 0)
    o = np.zeros((H, W, 4), np.uint8); on = t >= 0; o[on, :3] = np.array(TONES, np.uint8)[t[on]]; o[on, 3] = np.array((120, 170, 215, 240), np.uint8)[t[on]]; return Image.fromarray(o, "RGBA")
def pictures(save):
    im = streaks(4, 13); b = im.getbbox(); save("wind", im.crop(b), at=(X0 - b[0], Y0 - b[1]))
if __name__ == "__main__":
    import sys
    o = Image.new("RGB", (W * 3, H * 3), (125, 123, 118)); p = streaks(4, 13).resize((W * 3, H * 3), Image.NEAREST); o.paste(p, (0, 0), p)
    o.save(sys.argv[1]); print(o.size)
