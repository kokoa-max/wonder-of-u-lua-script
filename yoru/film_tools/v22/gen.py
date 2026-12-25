# THE GAME'S SYNTHESIZER, rebuilt from the recordings of the real game (38009, 37968): at 100 % its wave is +-0.0038 of full scale; a tone's period is a whole number of
# samples (48000 a second); hiss is even noise, a different one in every synthesizer; it starts about 0.05 s late. A real recording and this can be compared directly.
import numpy as np
SR = 48000; A100 = 0.0038; STEP = [True]
class Gen:
    def __init__(s, k): s.rng = np.random.default_rng(1000 + k); s.ph = 0 if STEP[0] else int(s.rng.integers(0, 48))
    def rest(s):
        if STEP[0]: s.ph = 0
    def block(s, on, wave, pitch, vol, n):
        """n samples with these settings (the game changes them once per picture)"""
        if not on or vol <= 0: return None
        a = A100 * vol / 100
        if wave == 3: return s.rng.uniform(-a, a, n)
        P = max(2, int(SR / (880 * max(pitch, .05)))); x = (s.ph + np.arange(n)) % P / P; s.ph = (s.ph + n) % P
        if wave == 1: return np.where(x < .5, a, -a)
        if wave == 0: return a * np.sin(2 * np.pi * x)
        return a * (1 - 4 * np.abs(x - .5))
def render(cmds, fps, N, late=.05):
    """cmds: for every picture a list with (on, wave, pitch, volume) of each synthesizer -> mono sound"""
    G = [Gen(i) for i in range(N)]; T = len(cmds) / fps + .3; out = np.zeros(int(T * SR)); step = SR / fps
    for f, c in enumerate(cmds):
        a, b = int(f * step), int((f + 1) * step); o = a + int(late * SR)
        for i, q in enumerate(c):
            if not (q and q[0]): G[i].rest()
            if q and q[0]:
                x = G[i].block(*q, b - a)
                if x is not None: out[o:o + b - a] += x[:max(0, len(out) - o)]
    return out
