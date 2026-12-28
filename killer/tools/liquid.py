"""How a weapon comes out of the handle: many small balls of liquid shoot out of the opening, run along the shape and melt together.
form(n, q) gives the picture for q = 0 (nothing) to 1 (finished weapon) in his pixels, and where its corner lies in weapon coordinates."""
import heapq, math, functools
import numpy as np, cv2
import weapons, shine
from weapons import SS
num = lambda n: int(str(n).strip("e")) + (30 if str(n).endswith("e") else 0)
G = 2                                                                               # cells per pixel for finding the way through the shape
@functools.lru_cache(None)
def plan(n):
    """for weapon n: the finished shape, and for every ball its way from the opening to its place"""
    s = weapons.make(n); B = np.asarray(s.body) > 127; k = SS // G; h, w = B.shape[0] // k, B.shape[1] // k; M = B[:h * k, :w * k].reshape(h, k, w, k).mean((1, 3)) >= .5; dep = cv2.distanceTransform(M.astype(np.uint8), cv2.DIST_L2, 5) / G
    D = np.full(M.shape, np.inf); prev = {}; Q = []; cy, cx = np.nonzero(M); wx, wy = cx / G + s.o[0], cy / G + s.o[1]
    for px, side in ((1, wx >= 0), (weapons.REAR - .5, wx < weapons.REAR + 1)):     # it starts at the first bit of the shape in front of the opening; the smaller part comes out of the other end of the handle
        if not side.any(): continue
        i = int(np.argmin(np.where(side, np.hypot(wx - px, wy), 1e9)))
        if math.hypot(wx[i] - px, wy[i]) < 6: D[cy[i], cx[i]] = 0; Q.append((0.0, int(cy[i]), int(cx[i])))
    while Q:
        d, y, x = heapq.heappop(Q)
        if d > D[y, x]: continue
        for j, i, c in ((0, 1, 1), (0, -1, 1), (1, 0, 1), (-1, 0, 1), (1, 1, 1.42), (1, -1, 1.42), (-1, 1, 1.42), (-1, -1, 1.42)):
            v, u = y + j, x + i
            if 0 <= v < h and 0 <= u < w and M[v, u]:
                e = d + c * (1 + .8 / (dep[v, u] + .3)) / 1.5                       # it likes to run in the middle
                if e < D[v, u]: D[v, u] = e; prev[(v, u)] = (y, x); heapq.heappush(Q, (e, v, u))
    ok = np.isfinite(D); r = np.random.default_rng(num(n)); ys, xs = np.nonzero(ok); o = r.permutation(len(ys)); T = []; cell = {}
    for i in o:                                                                     # places for the balls: close together where the shape is thin
        y, x = ys[i], xs[i]; sp = float(np.clip(dep[y, x] * .95, 1.1, 3.0)) * G; c = (int(y // 6), int(x // 6))
        if any((y - a) ** 2 + (x - b) ** 2 < sp * sp for dy in (-1, 0, 1) for dx in (-1, 0, 1) for a, b in cell.get((c[0] + dy, c[1] + dx), ())): continue
        cell.setdefault(c, []).append((y, x)); T.append((y, x))
    P = []; far = max(D[t] for t in T)
    for t in T:
        way = [t]
        while way[-1] in prev: way.append(prev[way[-1]])
        way = np.array(way[::-1], float); pt = np.stack([way[:, 1] / G + s.o[0], way[:, 0] / G + s.o[1]], 1)
        if len(pt) > 7: pad = np.pad(pt, ((3, 3), (0, 0)), "edge"); sm = np.stack([np.convolve(pad[:, a], np.ones(7) / 7, "valid") for a in (0, 1)], 1); sm[0], sm[-1] = pt[0], pt[-1]; pt = sm
        L = np.concatenate([[0], np.cumsum(np.hypot(*np.diff(pt, axis=0).T))]) if len(pt) > 1 else np.zeros(1); P.append((pt, L, float(D[t] / far), float(np.clip(dep[t] + .7, 1.2, 3.6)), r.random(4)))
    return s, P, max(p[1][-1] for p in P)
PAD = 16
def form(n, q, seed=0, edge=None, flow=0.0):
    """q = how far it is. Up to .62 the balls are on their way, then the shape settles and the edge gets sharp"""
    s, P, Lmax = plan(n); x0, y0 = s.o[0] - PAD, s.o[1] - PAD; W, H = s.w + 2 * PAD, s.h + 2 * PAD; k = 4; F = np.zeros((H * k, W * k), np.float32); free = max(0.0, 1 - q / .74) ** 1.25
    if q >= 1 and s.pic is not None: a = np.zeros((H, W, 4), np.uint8); a[PAD:PAD + s.h, PAD:PAD + s.w] = s.pic; return a, (x0, y0)      # the user's own picture, just as it was drawn
    full = np.zeros((H * SS, W * SS), np.uint8); full[PAD * SS:(PAD + s.h) * SS, PAD * SS:(PAD + s.w) * SS] = np.asarray(s.body)
    sharp = np.zeros_like(full); sharp[PAD * SS:(PAD + s.h) * SS, PAD * SS:(PAD + s.w) * SS] = np.asarray(s.sharp)
    if q < 1:
        for pt, L, g, rad, z in P:
            a = (q - (1 - g) * .30) / (.20 + .30 * g)
            if a <= 0: continue
            a = min(1, a); a = 1 - (1 - a) ** 2.0; l = L[-1] * a; x, y = np.interp(l, L, pt[:, 0]), np.interp(l, L, pt[:, 1])
            if L[-1] > 0: b = min(l + 1.5, L[-1]); c = max(l - 1.5, 0); dx, dy = np.interp(b, L, pt[:, 0]) - np.interp(c, L, pt[:, 0]), np.interp(b, L, pt[:, 1]) - np.interp(c, L, pt[:, 1]); m = math.hypot(dx, dy) or 1; nx, ny = -dy / m, dx / m
            else: nx, ny = 0, 1
            amp = free * min(1, l / 16); off = amp * (7.5 * math.sin(l / 17 + q * 9 + seed) + 3.5 * math.sin(l / 7.3 - q * 14 + seed * 2)) + (z[0] - .5) * 7 * amp; x += nx * off; y += ny * off; rr = rad * (1 - .25 * amp) * 2.35
            cx, cy, R = (x - x0) * k, (y - y0) * k, rr * k; ax, bx, ay, by = max(0, int(cx - R)), min(W * k, int(cx + R) + 2), max(0, int(cy - R)), min(H * k, int(cy + R) + 2)
            if ax >= bx or ay >= by: continue
            yy, xx = np.ogrid[ay:by, ax:bx]; d2 = ((xx - cx) ** 2 + (yy - cy) ** 2) / (R * R); F[ay:by, ax:bx] += np.where(d2 < 1, (1 - d2) ** 2, 0)
        body = cv2.resize(F, (W * SS, H * SS), interpolation=cv2.INTER_LINEAR) > .42
        if q > .46:                                                                 # the finished shape grows out of the balls, still trembling
            t = max(0.0, (1 - q) / .54); yy, xx = np.mgrid[0:H * SS, 0:W * SS].astype(np.float32); u = xx / SS; v = yy / SS
            wx = np.sin(v / 5.1 + q * 21) * 1.2 * t * SS; wy = (np.sin(u / 9.0 - q * 26 + seed) * 2.8 + np.sin(u / 4.1 + q * 17) * 1.0) * t * SS * np.clip((u - PAD) / 14, 0, 1); full2 = cv2.remap(full, xx + wx, yy + wy, cv2.INTER_LINEAR) > 127; sharp = cv2.remap(sharp, xx + wx, yy + wy, cv2.INTER_LINEAR)
            away = lambda m: cv2.distanceTransform(m.astype(np.uint8), cv2.DIST_L2, 3) - cv2.distanceTransform((~m).astype(np.uint8), cv2.DIST_L2, 3)
            m = min(1.0, (q - .46) / .34); m = m * m * (3 - 2 * m); body = away(body) * (1 - m) + away(full2) * m > 0
        body = body.astype(np.uint8) * 255
    else: body = full
    show = (q > .80) if edge is None else edge; a = shine.wet(body, sharp if show else None, s.lines if q > .7 else (), (x0, y0), seed=num(n), flow=flow)
    return a, (x0, y0)
