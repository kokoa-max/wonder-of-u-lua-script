# THE SOUND of the showcase: show_sound.py <out.wav>
#  1. his own sounds: exactly what his script tells the 8 synthesizers of the save in every picture (wave, pitch, volume)   2. gunshots, and a swish for every cut between two shots
#  3. a small piece of music, written for this video: big drums, a plucked string and a low drone; it goes quiet where he goes quiet, and gets out of the way of his sounds
import sys, json, math, wave
import numpy as np
exec(open('yoru/show/show_list.py').read().split('if __name__')[0])
SR, SP = 48000, 800                                          # samples a second, samples a picture
N = len(LINE) * SP; rng = np.random.default_rng(7)
START = []; _n = 0
for k, P in enumerate(PLACES): START.append(_n); _n += len(P) - TR          # (the picture of the video at which each shot begins)
FILM = {}
def film(s):
    if s not in FILM: FILM[s] = [dict(snd=f["snd"], fl=sum(1 for q in f["s"] if q[0].startswith("flash"))) for f in json.load(open('yoru/show/film/%s.json' % s))]
    return FILM[s]
def when(k, p):
    """the second of the video at which picture p of the film of shot k is seen"""
    j = next((j for j, (q, _) in enumerate(PLACES[k]) if q >= p), len(PLACES[k]) - 1); return (START[k] + j) / 60
# ---- noise in every colour
LN = 1 << 19; W = np.fft.rfft(rng.standard_normal((4, LN)), axis=1); FQ = np.fft.rfftfreq(LN, 1 / SR)
def colour(lo, hi, w=.35):
    """noise between two pitches (Hz), soft edges, loudness 1"""
    g = 1 / (1 + (lo / np.maximum(FQ, 1)) ** (2 / w)) / (1 + (FQ / hi) ** (2 / w)); x = np.fft.irfft(W * g, LN, axis=1); return x / x.std()
SPEAKER, DARKN = colour(220, 9500), colour(120, 1700)       # (the game's noise is even noise; a phone's speaker rounds it off) - and the same in slow motion
BANDS = [colour(f / 1.35, f * 1.35, .25) for f in (180, 320, 570, 1000, 1800, 3200, 5600, 9000)]
def add(M, x, t, g=1.0, pan=0.0):
    """puts a sound into the mix at a second; pan -1 = left, 1 = right"""
    i = int(round(t * SR)); x = np.atleast_2d(x)
    if x.shape[0] == 1: x = np.repeat(x, 2, 0)
    a, b = max(0, -i), min(x.shape[1], N - i)
    if b <= a: return
    l, r = math.cos((pan + 1) * math.pi / 4) * 1.414, math.sin((pan + 1) * math.pi / 4) * 1.414; M[0, i + a:i + b] += x[0, a:b] * g * l; M[1, i + a:i + b] += x[1, a:b] * g * r
# ---- 1. HIS OWN SOUNDS
def his(k):
    F = film(SHOTS[k]["s"]); P = PLACES[k]; n = len(P); out = np.zeros((2, n * SP), np.float32)
    for v in range(8):
        w = np.full(n + 1, -1); pi = np.zeros(n + 1); vo = np.zeros(n + 1); sp = np.ones(n + 1)
        for j in range(n + 1):
            p, s = P[min(j, n - 1)]; q = F[min(len(F) - 1, int(p))]["snd"][v]; sp[j] = s
            if q: w[j], pi[j], vo[j] = q[1], q[2], q[3] / 100
        for j in range(1, n + 1):                             # (a voice that has just stopped keeps its pitch while it fades within one picture)
            if w[j] < 0 and w[j - 1] >= 0 and vo[j] == 0: pi[j] = pi[j - 1]
        if (w < 0).all(): continue
        x = np.arange(n * SP) / SP; j0 = x.astype(int); u = (x - j0).astype(np.float32); vol = vo[j0] * (1 - u) + vo[j0 + 1] * u; pit = pi[j0] * (1 - u) + np.where(pi[j0 + 1] > 0, pi[j0 + 1], pi[j0]) * u; s = sp[j0]
        pit = np.where(pi[j0] > 0, pit, pi[np.minimum(n, j0 + 1)]); kind = np.where(w[j0] >= 0, w[j0], w[np.minimum(n, j0 + 1)]); ph = np.cumsum(885 * pit * (.45 + .55 * s) / SR) * 2 * np.pi; vol = vol * (.6 + .4 * s)
        tone = np.zeros(n * SP, np.float32); m = kind == 0; tone[m] = np.sin(ph[m]) * .85; m = kind == 1; tone[m] = np.tanh(4 * np.sin(ph[m])) * .42; m = kind == 2; tone[m] = np.arcsin(np.sin(ph[m])) * .72
        o = (v * 61337 + k * 7919) % (LN - n * SP - 1) if n * SP < LN else 0; d = np.maximum(np.clip((1 - s) / .6, 0, 1), np.clip((.9 - pit) / .9, 0, .7)); m = kind == 3; vol = vol ** 1.35   # (slow motion and his deep gusts: darker noise)
        for c in (0, 1):
            nz = (SPEAKER[c, o:o + n * SP] * (1 - d) + DARKN[c, o:o + n * SP] * d * 1.5) * .36; out[c] += np.where(m, nz, tone) * vol
    fade = np.ones(n * SP, np.float32); f = TR * SP
    if k: fade[:f] = np.linspace(0, 1, f)
    if k + 1 < len(PLACES): fade[-f:] = np.linspace(1, 0, f)
    return out * fade
FX = np.zeros((2, N), np.float32)
for k, q in enumerate(SHOTS):
    if "kind" not in q: add(FX, his(k), START[k] / 60, .30)
def follow(x, up, down):
    y = np.zeros(len(x)); c = 0.0
    for i, v in enumerate(x): c = v if v >= c and up == 0 else c + (v - c) * (up if v > c else down); y[i] = c
    return y
q_ = np.abs(FX).max(0)[:N // 120 * 120].reshape(-1, 120).max(1); a_, b_ = follow(q_, 0, .10), follow(q_, .012, .012); g_ = np.clip((a_ / np.maximum(b_, .02)) ** .7, .30, 1.35)
FX *= np.interp(np.arange(N), np.arange(len(g_)) * 120 + 60, g_).astype(np.float32)                                        # (where one cut follows the next, each one can be heard)
l_ = follow(q_ * g_, .006, .006); g_ = np.minimum(1, (.20 / np.maximum(l_, 1e-3)) ** .55); FX *= np.interp(np.arange(N), np.arange(len(g_)) * 120 + 60, g_).astype(np.float32)          # (seconds full of cuts: a little quieter, for the ears)
# ---- 2. guns, and the cut between two shots
def env(n, a, d): t = np.arange(n) / SR; return (np.minimum(1, t / a) * np.exp(-np.maximum(0, t - a) / d)).astype(np.float32)
def sweep(sec, f0, f1, shape, off=0):
    """noise whose pitch runs from one end to the other (0..7 = the bands above)"""
    n = int(sec * SR); u = np.linspace(0, 1, n); pos = f0 + (f1 - f0) * u; x = np.zeros((2, n), np.float32)
    for b, B in enumerate(BANDS): g = np.exp(-((pos - b) / .8) ** 2); x += B[:2, off:off + n] * g * (.9 ** b)
    return x * shape(u)
def gun():
    n = int(.5 * SR); t = np.arange(n) / SR; x = SPEAKER[:2, 5000:5000 + n] * np.exp(-t / .022) * .9 + DARKN[:2, 9000:9000 + n] * np.exp(-t / .085) * .7; return np.tanh((x + np.sin(2 * np.pi * (70 * t + 1.6 * (1 - np.exp(-t / .02)))) * np.exp(-t / .07) * 1.3) * 1.2)
for k, q in enumerate(SHOTS):
    F = film(q["s"])
    for i in range(max(1, q["a"]), min(len(F), q["b"])):
        if F[i]["fl"] > F[i - 1]["fl"]: add(FX, gun(), when(k, i), .55)
def shing(f):
    n = int(.9 * SR); t = np.arange(n) / SR; return sum(np.sin(2 * np.pi * f * r * t + r) * a * np.exp(-t / d) for r, a, d in ((1, .5, .30), (1.504, .42, .24), (2.09, .30, .17), (2.77, .2, .12), (3.61, .12, .08))) * np.minimum(1, t / .002)
CUT = np.zeros((2, N), np.float32)
for k in range(1, len(SHOTS)):
    t = START[k] / 60; way = 1 if (k - 1) % 2 == 0 else -1; s = sweep(.34, 6.6, 3.2, lambda u: np.where(u < .16, u / .16, np.exp(-(u - .16) * 5.5)), 1000 * k); add(CUT, s, t - .012, .30, -.35 * way); add(CUT, shing(2350 * (1.0, 1.06, .94)[k % 3]), t + .02, .10, .3 * way)
s = sweep(.42, 7, 2.6, lambda u: np.where(u < .12, u / .12, np.exp(-(u - .12) * 5)), 77); add(CUT, s, 1.055, .42); add(CUT, shing(2210), 1.07, .16)       # (his name is cut on the first screen)
# ---- 3. THE MUSIC. 120 beats a minute: every cut of the video lies on a beat (4 pictures later the picture falls apart: that is where the drum comes)
BEAT = 30 / 60; LAG = 4 / 60
def drum(f0, f1, dec, slap, n=.9, drive=1.5, seed=0):
    m = int(n * SR); t = np.arange(m) / SR; f = f1 + (f0 - f1) * np.exp(-t / .03); ph = 2 * np.pi * np.cumsum(f) / SR
    x = np.sin(ph) * np.exp(-t / dec) + .42 * np.sin(ph * 1.59 + .4) * np.exp(-t / (dec * .45)) + .26 * np.sin(ph * 2.3 + 1) * np.exp(-t / (dec * .28)); x = x * np.minimum(1, t / .0015)
    return np.tanh((x + DARKN[0, 3000 + seed * 911:3000 + seed * 911 + m] * np.exp(-t / .016) * slap) * drive) / np.tanh(drive)
BIG = [drum(150, 66, .34, .55, 1.3, 1.9, i) for i in range(3)]; MID = [drum(230, 118, .17, .40, .6, 1.6, 3 + i) for i in range(3)]; TIGHT = [drum(430, 300, .055, .5, .25, 1.4, 6 + i) for i in range(3)]; HUGE = drum(175, 58, .46, .9, 2.2, 2.4, 9)
def rim(i): n = int(.12 * SR); t = np.arange(n) / SR; return BANDS[5][0, i * 3000:i * 3000 + n] * np.exp(-t / .011) * .35 + (np.sin(2 * np.pi * 1180 * t) + .6 * np.sin(2 * np.pi * 1870 * t)) * np.exp(-t / .017) * .5
RIM = [rim(i) for i in range(3)]
NOTE = {"C": 0, "D": 2, "Eb": 3, "G": 7, "A": 9, "Bb": 10}
def hz(n): return 440 * 2 ** ((NOTE[n[:-1]] - 9) / 12 + int(n[-1]) - 4)
STR = {}
def string(note, sec=1.6, soft=.5):
    """a plucked string (a burst of noise that runs round a loop and loses its edge)"""
    key = (note, sec, soft)
    if key in STR: return STR[key]
    f = hz(note); L = int(SR / f); n = int(sec * SR); b = rng.uniform(-1, 1, L); b = b * (1 - soft) + soft * (b + np.roll(b, 1) + np.roll(b, 2)) / 3; b = b - np.roll(b, L // 7) * .8; b -= b.mean(); out = [b]; loss = .5 ** (1 / (f * .42 * (220 / f) ** .35))
    while len(out) * L < n * 1.02 + L: q = out[-1]; out.append((q * .62 + np.roll(q, 1) * .38) * loss)
    x = np.concatenate(out); per = L + .38; idx = np.arange(n) * f * per / SR; idx = idx + .012 * .03 * SR * (1 - np.exp(-np.arange(n) / SR / .03)); x = np.interp(idx, np.arange(len(x)), x) * np.minimum(1, (n - np.arange(n)) / (SR * .08)); STR[key] = x / np.abs(x).max(); return STR[key]
def pad(notes, sec, bright=1.0):
    n = int(sec * SR); t = np.arange(n) / SR; x = np.zeros((2, n))
    for i, a in enumerate(notes):
        for h in range(1, 11):
            f = hz(a) * h
            if f < 5000: g = h ** (-1.5 / bright) / len(notes); x[0] += np.sin(2 * np.pi * f * 1.0012 * t + i + h * h) * g; x[1] += np.sin(2 * np.pi * f * .9988 * t + 2 * i + h) * g
    return x
DR, ST, PD = (np.zeros((2, N), np.float32) for _ in range(3))
K = {q["s"] + q.get("kind", ""): k for k, q in enumerate(SHOTS)}
# where a big blow of his is (the drum hits with it), and where everything goes quiet: (film, from, to)
HIT = [("draw", 141), ("storm", 214), ("rampage2", 127), ("air2", 322), ("white2", 105), ("last2", 398)]
QUIET = [("draw", 92, 141), ("storm", 196, 214), ("rampage2", 108, 127), ("air2", 292, 322), ("white2", 36, 105), ("white2", 105, 176), ("last2", 398, 440), ("wake", 26, 196), ("down2", 28, 260)]
hits = [when(K[s], p) for s, p in HIT]; quiet = [(when(K[s], a), when(K[s], b)) for s, a, b in QUIET]; burst = when(K["wake"], 196); fall = when(K["wake"], 30)
def still(t): return any(a - .02 <= t < b - .02 for a, b in quiet) or any(abs(t - h) < .24 for h in hits)
two = K["aura2"]; FIRST = {0: 1.0, 6: .42, 8: .62, 14: .34}; FMID = {10: .34, 12: .5}; FRIM = {4: .5, 7: .22, 12: .45, 15: .25}
SECOND = {0: 1.0, 3: .46, 6: .58, 8: .85, 11: .46, 14: .55}; SMID = {2: .32, 5: .40, 10: .36, 13: .44}; SRIM = {4: .6, 12: .6}
def hit(L, i, t, g, pan=0.0, M=None): add(DR if M is None else M, L[i % len(L)], t, g, pan)
for k in range(len(SHOTS)):
    t0 = START[k] / 60 + LAG; beats = (START[k + 1] - START[k]) // 30 if k + 1 < len(SHOTS) else 1; late = k >= two and k < K["down2"]
    if k == 0: hit([HUGE], 0, 1.067, .95); hit(MID, 0, .567, .30, -.2); hit(MID, 1, .817, .45, .2); [hit(MID, i, 3.067 - .5 + i * .125, .28 + .14 * i, (-.3, .3)[i % 2]) for i in range(4)]; continue
    hit([HUGE], 0, t0, .95 if k in (1, two, len(SHOTS) - 1) else .74)
    if k == len(SHOTS) - 1: continue
    for s in range(1, beats * 4):
        t = t0 + s * BEAT / 4; q = s % 16; end = s >= beats * 4 - 4
        if still(t): continue
        if end: hit(MID if not late else BIG, s, t, (.30, .42, .56, .72)[s % 4] * (1 if late else .8), (-.35, .35)[s % 2]); (hit(TIGHT, s, t, .3) if late else None); continue
        A, B, C = (SECOND, SMID, SRIM) if late else (FIRST, FMID, FRIM)
        if q in A: hit(BIG, s, t, A[q] * .72)
        if q in B: hit(MID, s, t, B[q] * .8, .25)
        if q in C: hit(RIM, s, t, C[q] * .55, -.3)
        if late: hit(TIGHT, s, t, (.10, .22, .15, .26)[s % 4], .15)
for h in hits: hit([HUGE], 0, h, 1.15)
hit([HUGE], 0, burst, 1.25)
for i, t in enumerate(np.arange(fall + .35, burst - .45, .78)): hit([BIG[0]], 0, t, .30 + .05 * i); hit([BIG[1]], 0, t + .2, .20 + .05 * i)                 # (his heart, while he is down)
for a in (when(K["white2"], 44), when(K["white2"], 74)): hit([BIG[0]], 0, a, .5); hit([BIG[1]], 0, a + .18, .34)
for t in (when(K["down2"], 60), when(K["down2"], 104)): hit([BIG[0]], 0, t, .36); hit([BIG[1]], 0, t + .22, .24)
for t1, sec, g in ((burst, 1.5, .26), (when(K["white2"], 105), .7, .24), (when(K["last2"], 398), .9, .14), (when(K["down2"], 262), .9, .14), (3.0667, .8, .10)): add(DR, sweep(sec, 1.5, 6.5, lambda u: u ** 2.6 * (1 - np.clip((u - .985) / .015, 0, 1)), 4242), t1 - sec, g)
# the tune (D, Eb, G, A, Bb: an old Japanese scale), in beats
ONE = [(0, "D4", .8), (1.5, "Eb4", .5), (2, "D4", .7), (3, "A3", .6), (4, "Bb3", .7), (5.5, "A3", .5), (6, "G3", .7), (7, "A3", .4),
       (8, "A3", .7), (9, "D4", .7), (9.5, "Eb4", .5), (10, "G4", .8), (11.5, "Eb4", .5), (12, "D4", .8), (14, "A3", .5), (14.5, "Bb3", .5), (15, "A3", .6),
       (16, "A4", .9), (17.5, "Bb4", .6), (18, "A4", .8), (19, "G4", .6), (20, "Eb4", .7), (21, "D4", .6), (21.5, "Eb4", .5), (22, "D4", .8),
       (24, "G4", .8), (25, "Eb4", .6), (26, "D4", .7), (26.5, "Bb3", .5), (27, "A3", .7), (28, "D4", .9), (30, "A3", .5), (30.5, "D4", .5), (31, "Eb4", .5)]
TWO_LOW = ["D3", "D3", "A3", "D3", "Bb3", "D3", "A3", "Eb3", "D3", "D3", "A3", "D3", "G3", "A3", "Bb3", "Eb3"]
TWO_HIGH = [(0, "D5", .9), (1.5, "Eb5", .6), (2, "D5", .7), (3, "Bb4", .6), (3.5, "A4", .6), (4, "G4", .7), (5, "A4", .7), (6, "Bb4", .7), (7, "A4", .6),
            (8, "A4", .8), (9, "D5", .8), (9.5, "Eb5", .7), (10, "G5", .9), (11.5, "Eb5", .6), (12, "D5", .9), (13, "Bb4", .6), (14, "A4", .8), (15, "Eb4", .6), (15.5, "D4", .7)]
t1, t2, t3 = START[1] / 60 + LAG, START[two] / 60 + LAG, START[K["down2"]] / 60 + LAG
for r in range(3):
    for b, n, v in ONE:
        t = t1 + (r * 32 + b) * BEAT
        if t < fall - .05 and not still(t): add(ST, string(n), t, v * .42, -.12); add(ST, string(n[:-1] + str(int(n[-1]) - 1), 1.6, .8), t + .006, v * .16, .2)
for i in range(int((t3 - t2) / (BEAT / 2))):
    t = t2 + i * BEAT / 2
    if not still(t): add(ST, string(TWO_LOW[i % 16], .7, .7), t, (.34, .22, .28, .22)[i % 4], .22)
for r in range(6):
    for b, n, v in TWO_HIGH:
        t = t2 + (r * 16 + b) * BEAT
        if t < t3 - .05 and not still(t): add(ST, string(n, 1.4, .3), t, v * .34, -.2)
for i, n in enumerate(("D4", "Bb3", "A3", "G3", "Eb3", "D3")): add(ST, string(n, 2.0, .7), when(K["down2"], 44) + i * .5, .34)
e0 = START[-1] / 60 + LAG
for i, n in enumerate(("D3", "A3", "D4", "Eb4", "G4", "A4", "D5")): add(ST, string(n, 3.2, .5), e0 + i * .125, .40, -.3 + .1 * i)
# the drone below everything
def swell(sec, a, b): n = int(sec * SR); t = np.arange(n) / SR; return np.minimum(1, t / a) * np.minimum(1, (sec - t) / b) * (1 + .12 * np.sin(2 * np.pi * t * .23))
for a, b, notes, g, br in ((0, 1.06, ("D3", "A2"), .10, .9), (1.06, fall, ("D2", "A2", "D3"), .13, .95), (fall, burst, ("D2", "Eb3"), .16, .8), (burst, t2, ("D2", "A2", "D3", "A3"), .22, 1.15), (t2, t3, ("D2", "A2", "D3"), .17, 1.1), (t3, e0, ("D2", "A2"), .13, .8), (e0, N / SR + .3, ("D2", "A2", "D3", "A3"), .18, 1.0)):
    sec = b - a + .25; add(PD, pad(notes, sec, br) * swell(sec, .06 if a in (1.06, burst, e0) else .3, 1.6 if a == e0 else .25), a, g)
n = when(K["white2"], 36), when(K["white2"], 105); PD[:, int(n[0] * SR):int(n[1] * SR)] *= .25                                            # (his silence before the white cut)
# the room
def room(x, sec, dark, seed):
    n = int(sec * SR); t = np.arange(n) / SR; m = 1 << (N + n - 1).bit_length(); f = np.fft.rfftfreq(m, 1 / SR); h = np.random.default_rng(seed).standard_normal((2, n)) * np.exp(-t * 6.9 / sec) * np.minimum(1, t / .012)
    y = np.fft.irfft(np.fft.rfft(x, m, axis=1) * np.fft.rfft(h, m, axis=1) / (1 + (f / dark) ** 2) * (f / (f + 160)), m, axis=1)[:, :N]; return y / math.sqrt(sec * SR / 13.8)
MU = DR * .50 + ST * .74 + PD * .34; MU = MU + room(DR * .16 + ST * .40 + CUT * .20, 2.3, 3600, 5).astype(np.float32)
f_ = np.fft.rfftfreq(N, 1 / SR); MU = np.fft.irfft(np.fft.rfft(MU, axis=1) / (1 + (62 / np.maximum(f_, 1)) ** 6) * (1 + .5 / (1 + (1800 / np.maximum(f_, 1)) ** 2)), N, axis=1).astype(np.float32)      # (nothing below what a phone can play, a little more brightness)
FXR = FX + room(FX * .10, .8, 5200, 6).astype(np.float32)
# his own sounds come first: the music makes room for them
e = np.abs(FXR).max(0); m = N // 240; e = e[:m * 240].reshape(m, 240).max(1); g = np.zeros(m); c = 0.0
for i in range(m): c = max(e[i], c * .965); g[i] = c
duck = 1 / (1 + 1.5 * np.interp(np.arange(N), np.arange(m) * 240 + 120, g)); OUT = FXR * .92 + CUT * 1.0 + MU * .84 * duck
end = np.ones(N); f = int(.5 * SR); end[-f:] = np.linspace(1, 0, f) ** 1.5; OUT = OUT * end; OUT = (OUT - np.mean(OUT, axis=1, keepdims=True)) * float(sys.argv[3] if len(sys.argv) > 3 else 1)
# a soft ceiling: loud moments are pressed together a little instead of crackling
pk = np.abs(OUT).max(0)[:m * 240].reshape(m, 240).max(1); want = np.minimum(1, .80 / np.maximum(pk, 1e-6)); want = np.minimum.reduce([np.roll(want, -i) for i in range(3)]); g = np.ones(m); c = 1.0
for i in range(m): c = min(want[i], c + (1 - c) * .035); g[i] = c
OUT = np.tanh(OUT * np.interp(np.arange(N), np.arange(m) * 240 + 120, g) * 1.05) * .93
def level(x): return round(20 * math.log10(max(1e-9, float(np.sqrt(np.mean(np.square(x)))))), 1)
print("seconds", round(N / SR, 2), "| his sounds", level(FXR), "dB, music", level(MU * .84 * duck), "dB, cuts", level(CUT), "dB | all", level(OUT), "dB, highest", round(float(np.abs(OUT).max()), 2))
print("each shot (his sounds / music):", " ".join("%s %.0f/%.0f" % (q["s"], level(FXR[:, START[k] * SP:(START[k + 1] if k + 1 < len(START) else len(LINE)) * SP]), level((MU * .84 * duck)[:, START[k] * SP:(START[k + 1] if k + 1 < len(START) else len(LINE)) * SP])) for k, q in enumerate(SHOTS)))
def save(p, x): w = wave.open(p, 'wb'); w.setnchannels(2); w.setsampwidth(2); w.setframerate(SR); w.writeframes((np.clip(x.T, -1, 1) * 32767).astype('<i2').tobytes()); w.close()
save(sys.argv[1], OUT)
if len(sys.argv) > 2: save(sys.argv[2] + '_his.wav', FXR); save(sys.argv[2] + '_music.wav', MU * .84 * duck)
