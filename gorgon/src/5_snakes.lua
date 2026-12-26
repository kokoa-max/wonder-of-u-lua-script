---------------------------------------------------------------------
-- 9. HIS SNAKES. Each one is a row of two or three curved pieces and a head, and grows out of a part of his body. Its line is worked out new for every picture: its own bends, a wave
--    that runs from the root to the head, a swing when he moves (like a spring), and a turn towards whoever he looks at. The curves of the pieces go over into each other, so no
--    corner is to be seen. When he is dead they hang down; nothing ever goes into the ground
---------------------------------------------------------------------
local EYES = { x = 0, y = 0, ok = false }               -- where his eye is, in the world
do
    local SN, N, used = {}, 0, {}
    local function nextOf(kind) used[kind] = (used[kind] or 0) + 1; return { kind, used[kind] } end        -- (the pieces of a snake come from the row of their kind)
    for i = 1, seqLen(CONFIG.SNAKES) do
        local q = CONFIG.SNAKES[i]
        local B = CONFIG.BODY[q.kind]
        local n = seqLen(B) - 1
        local h, half = B[n + 1], 0
        local s = { q = q, part = ROLE[q.on], n = n, long = q.long or 1, link = {}, l = {}, join = {}, hair = q.on == "Head", ph = i * 2.1, up = q.up, turned = 0,
            lx = 0, ly = 0, vx = 0, vy = 0, px = {}, py = {}, dx = {}, dy = {}, biteT = -9, lungeT = -9 }
        for j = 1, n do
            s.link[j] = nextOf(B[j][1]); s.l[j] = B[j][2] * DOT
            s.join[j] = j > 1 and half + B[j][3] / 2 + (q.bend and q.bend[j - 1] or 0) or 0           -- (so much its way turns at this joint: what shows no corner, and its own curl)
            half = B[j][3] / 2
        end
        s.join[n + 1] = half + h[4] + (q.bend and q.bend[n] or 0)
        s.head, s.jx, s.jy, s.mx0, s.my0, s.bite = nextOf(h[1]), h[2] * DOT, h[3] * DOT, h[5] * DOT, h[6] * DOT, h[7]
        N = N + 1; SN[N] = s
        if q.name == "carrier" then S.carrier = s elseif q.name == "gold" then S.gold = s end
    end
    S.snakes = SN
    local function pic(ref) local P = PIC[ref[1]]; return P and P[ref[2]] end
    -- now and then one of them opens its mouth and hisses; while his eyes are bare it also darts forward
    function K.hiss(s, loud)
        s = s or SN[math.random(1, N)]
        s.biteT = S.t + rand(0.35, 0.6)
        if S.off > 0.5 then s.lungeT = S.t end
        S.n.hisses = S.n.hisses + 1
        K.play(CONFIG.CUE_HISS, loud or 0.7)
    end
    local function solve(s, m, z, dt)
        local q, p, n = s.q, s.part, s.n
        local X, Y, A = D.x[p], D.y[p], D.a[p]
        local ca, sa = cos(A * D2R), sin(A * D2R)
        local T, open, limp = S.target, S.off, S.limpK or 0
        -- IS SOMEBODY BEHIND HIM? His real head cannot turn, but his snakes can: some of them swing over to that side
        local back = false
        if q.turns and T and T.hx and limp < 0.5 then
            local d = (T.hx - X) * m
            back = d < -0.1 or (s.turned > 0.5 and d < 0.1)
        end
        s.turned = clamp(s.turned + (back and dt or -dt) / 0.32, 0, 1)
        local u = ease(s.turned)
        local up = q.up * (1 - 2 * u)
        s.up = up
        local ax, ay = q.at[1] * (1 - 2 * u) * m * z, q.at[2] * z
        local x, y = X + ax * ca - ay * sa, Y + ax * sa + ay * ca
        -- THE SWING: its root moves, its head stays behind for a moment and swings after it
        local dx, dy = x - (s.rx or x), y - (s.ry or y)
        s.rx, s.ry = x, y
        if dx * dx + dy * dy > 0.25 then dx, dy, s.lx, s.ly, s.vx, s.vy = 0, 0, 0, 0, 0, 0 end      -- (he was put somewhere else)
        s.lx, s.ly = s.lx - dx, s.ly - dy
        s.vx, s.vy = s.vx + (-150 * s.lx - 9 * s.vx) * dt, s.vy + (-150 * s.ly - 9 * s.vy) * dt
        s.lx, s.ly = clamp(s.lx + s.vx * dt, -0.12, 0.12), clamp(s.ly + s.vy * dt, -0.12, 0.12)
        local lunge = 0
        local k = (S.t - s.lungeT) / 0.34
        if k >= 0 and k < 1 then lunge = sin(k * pi) end
        local stretch = s.long * z * (1 + 0.2 * lunge)
        local grab = (s == S.carrier) and S.grab or 0
        local dir = q.dir + q.rise * open
        local a = dir + (180 - 2 * dir) * u
        local sway = q.sway * (1 - 0.75 * limp) * (1 + 0.25 * open) * (1 - grab) * (S.easy >= 3 and 0.3 or 1)
        local w = S.t * q.speed * (1 + 0.5 * S.alert) + s.ph
        -- how far its head lags behind, as a turn of its whole line (positive = against the clock, seen from the right)
        local hx, hy = (s.px[n + 1] or x) - x, (s.py[n + 1] or y) - y
        local hh = hx * hx + hy * hy
        local swing = hh > 0.001 and clamp((hx * s.ly - hy * s.lx) / hh * 57.3 * CONFIG.SOFT, -50, 50) * m or 0
        s.px[1], s.py[1] = x, y
        local wx, wy, last, aim = 0, 0, a, s.aim or 0
        for j = 1, n + 1 do                             -- (the last one is its head)
            a = a - up * s.join[j] + swing * j / ((n + 1) * (n + 2) * 0.5)
            local c = a + sway * (0.35 + 0.65 * j / (n + 1)) * sin(w - j * 1.2)
            if aim ~= 0 then c = c + aim * (j == n + 1 and 1 or j == n and 0.5 or 0.15) * (1 - grab) end
            if grab > 0 then c = c + near180(CONFIG.GRAB[j] - c) * grab end
            local lx, ly = m * cos(c * D2R), sin(c * D2R)
            wx, wy = lx * ca - ly * sa, lx * sa + ly * ca
            if limp > 0 then                            -- (it hangs down)
                local v = limp * (0.45 + 0.55 * j / (n + 1))
                wx, wy = wx * (1 - v) + 0.15 * m * v, wy * (1 - v) - v
                local r = sqrt(wx * wx + wy * wy)
                if r > 0.05 then wx, wy = wx / r, wy / r end
            end
            last = c
            s.dx[j], s.dy[j] = wx, wy
            if j <= n then
                local len = s.l[j] * stretch
                local nx, ny = x + wx * len, y + wy * len
                if S.floor and ny < S.floor + 0.022 * z then
                    ny = S.floor + 0.022 * z            -- (never into the ground: it lies on it)
                    local v = clamp((ny - y) / len, -1, 1)
                    nx = x + sign(wx) * sqrt(1 - v * v) * len
                end
                x, y = nx, ny
                s.px[j + 1], s.py[j + 1] = x, y
            end
        end
        -- it looks at whoever he looks at (only as far as its neck can turn)
        local want = 0
        if T and T.hx and limp < 0.5 and s.bite and s ~= S.carrier then
            local tx, ty = T.hx - x, T.hy - y
            local fx, fy = (tx * ca + ty * sa) * m, ty * ca - tx * sa
            local d = near180(atan2(fy, fx) / D2R - last + aim)
            if abs(d) < 105 then want = clamp(d, -46, 46) * (open > 0.5 and 0.8 or 0.45) end       -- (whoever is behind its back is not looked at)
        end
        s.aim = aim + (want - aim) * min(1, dt * 5)
        if abs(s.aim) < 0.5 and want == 0 then s.aim = 0 end
    end
    local function drawSnake(s, m, z)
        local n, up = s.n, s.up * m
        if abs(up) < 0.6 then up = 0.6 * sign(up) end                                          -- (it is just turning over: it stays as thick as a snake)
        for j = 1, n do
            local x1, y1, x2, y2 = s.px[j], s.py[j], s.px[j + 1], s.py[j + 1]
            local dx, dy = x2 - x1, y2 - y1
            local r = sqrt(dx * dx + dy * dy)
            draw(pic(s.link[j]), (x1 + x2) * 0.5, (y1 + y2) * 0.5, atan2(dy, dx) / D2R, clamp(r / s.l[j], 0.5 * z, 1.5 * z), z * up)
        end
        -- its head: the open mouth while it hisses, if that picture is free
        local holds = s == S.carrier and S.off > 0.12       -- (this one bites into the bandage)
        local open = nil
        if s.open and s.open.by ~= s then s.open = nil end                                     -- (another one has taken the picture)
        if s.bite and (holds or S.t < s.biteT) then
            open = s.open
            local P = PIC[s.bite]
            for i = 1, open and 0 or seqLen(P) do if holds or not P[i].by then open = P[i]; break end end
        end
        local shut = pic(s.head)
        if s.open and s.open ~= open then hide(s.open); s.open.by = nil; s.open = nil end
        if open then open.by = s; s.open = open; hide(shut) end
        local wx, wy = s.dx[n + 1], s.dy[n + 1]
        local x, y = s.px[n + 1] - (s.jx * wx - s.jy * up * wy) * z, s.py[n + 1] - (s.jx * wy + s.jy * up * wx) * z
        if S.floor and y < S.floor + 0.05 * z then y = S.floor + 0.05 * z end
        draw(open or shut, x, y, atan2(wy, wx) / D2R, z, z * up)
        s.mx, s.my = x + (s.mx0 * wx - s.my0 * up * wy) * z, y + (s.mx0 * wy + s.my0 * up * wx) * z       -- (the tip of its mouth)
    end
    local function hideSnake(s)
        for j = 1, s.n do hide(pic(s.link[j])) end
        hide(pic(s.head))
        if s.open then if s.open.by == s then hide(s.open); s.open.by = nil end s.open = nil end
    end
    function K.snakes()
        local R = S.melon
        if not (R and S.ready and SCAN.done) then return end
        local z, dt = R.size, S.dt
        S.limpK = clamp((S.limpK or 0) + (S.limp and dt / 0.7 or -dt / 0.5), 0, 1)
        S.alert = clamp(S.alert + ((S.off > 0.5 and S.target) and dt * 2 or -dt * 0.8), 0, 1)
        if S.t >= S.hissT and not S.limp then
            local w = (S.off > 0.5 and S.target) and CONFIG.HISS_ALERT or CONFIG.HISS_EVERY
            if S.hissT > 0 then K.hiss(nil, S.target and 0.8 or 0.45) end
            S.hissT = S.t + rand(w[1], w[2])
        end
        for i = 1, N do
            local s = SN[i]
            if D.ok[s.part] then solve(s, R.face, z, dt); drawSnake(s, R.face, z) else hideSnake(s) end
        end
    end

---------------------------------------------------------------------
-- 10. HIS EYE AND THE BANDAGE. One of his snakes pulls the bandage off by its knot and keeps it in its mouth; when you want it back it lays it on again.
--     S.off runs from 0 (on) to 1 (off); everything else follows from it, so it can be turned back at any moment
---------------------------------------------------------------------
    local BITE, PULL, SLID = 0.30, 0.38, 0.74             -- it has reached the knot | it pulls | the bandage has left his face
    local TAILS = { { p = {} }, { p = {} } }
    local TL, JOINTS = 11 * DOT, 2                        -- (each loose end: two pieces, 11 dots long)
    local function onHead(q, m, z)                        -- a place on his head, in the world
        local a = D.a[4] * D2R
        local lx, ly = q[1] * m * z, q[2] * z
        local ca, sa = cos(a), sin(a)
        return D.x[4] + lx * ca - ly * sa, D.y[4] + lx * sa + ly * ca
    end
    -- the two loose ends: small chains that hang from the knot, swing, and lie down on the ground
    local function tails(ax, ay, m, z, dt)
        for i = 1, 2 do
            local p = TAILS[i].p
            if not p[1] or abs(p[1] - ax) + abs(p[2] - ay) > 0.6 then
                for j = 0, JOINTS do
                    local x, y = ax - m * 0.35 * (i == 1 and 1 or 0.4) * j * TL * z, ay - j * TL * z * 0.9
                    p[j * 4 + 1], p[j * 4 + 2], p[j * 4 + 3], p[j * 4 + 4] = x, y, x, y
                end
            end
            p[1], p[2] = ax, ay
            local wind = (sin(S.t * 1.7 + i * 1.9) * 0.55 - m * 0.55 * (i == 1 and 1 or 0.4)) * (1 - 0.6 * (S.limpK or 0))
            local keep = math.exp(-2.6 * dt)
            for j = 1, JOINTS do
                local o = j * 4
                local x, y = p[o + 1], p[o + 2]
                local vx, vy = clamp((x - p[o + 3]) * keep, -0.09, 0.09), clamp((y - p[o + 4]) * keep, -0.09, 0.09)
                p[o + 3], p[o + 4] = x, y
                p[o + 1], p[o + 2] = x + vx + wind * j * dt * dt, y + vy - 6.5 * dt * dt
            end
            local L = TL * z
            for _ = 1, 2 do
                for j = 1, JOINTS do
                    local o = j * 4
                    local x0, y0, x, y = p[o - 3], p[o - 2], p[o + 1], p[o + 2]
                    local dx, dy = x - x0, y - y0
                    local r = sqrt(dx * dx + dy * dy)
                    if r > 1e-4 then
                        local g = (r - L) / r
                        if j == 1 then x, y = x - dx * g, y - dy * g
                        else p[o - 3], p[o - 2] = x0 + dx * g * 0.35, y0 + dy * g * 0.35; x, y = x - dx * g * 0.65, y - dy * g * 0.65 end
                    end
                    if S.floor and y < S.floor + 0.012 then y = S.floor + 0.012 end
                    p[o + 1], p[o + 2] = x, y
                end
            end
            for j = 1, JOINTS do
                local o = j * 4
                local dx, dy = p[o + 1] - p[o - 3], p[o + 2] - p[o - 2]
                local c = PIC["tail" .. j][i]
                if c then draw(c, (p[o + 1] + p[o - 3]) * 0.5, (p[o + 2] + p[o - 2]) * 0.5, atan2(dy, dx) / D2R, clamp(sqrt(dx * dx + dy * dy) / TL, 0.6 * z, 1.3 * z), z) end
            end
        end
    end
    -- what he is doing right now: the bandage on its way off or on, and the light in his eye
    function K.mind()
        local R = S.melon
        if not (R and S.ready and SCAN.done) then return end
        local dt, was = S.dt, S.off
        if S.off ~= S.want then
            local d = dt / CONFIG.BANDAGE_TIME
            S.off = clamp(S.off + (S.want > S.off and d or -d), 0, 1)
        end
        local o = S.off
        S.grab = o <= BITE and ease(o / BITE) or o < PULL and 1 or o < 0.95 and 1 - ease((o - PULL) / (0.95 - PULL)) or 0
        if was < BITE and o >= BITE then K.play(CONFIG.CUE_OFF) elseif was > SLID and o <= SLID then K.play(CONFIG.CUE_ON) end
        if was < SLID and o >= SLID then                -- HIS EYES ARE BARE
            S.n.off = S.n.off + 1
            S.bareT = S.t
            K.play(CONFIG.CUE_BARE)
            for i = 1, N do if SN[i] ~= S.carrier and SN[i].bite then SN[i].biteT = S.t + rand(0.7, 1.1); SN[i].lungeT = S.t + rand(0, 0.18) end end
            K.flash(EYES, 0.9)
        elseif was >= BITE and o < BITE then S.n.on = S.n.on + 1 end
        S.open = clamp((o - 0.62) / 0.30, 0, 1)
    end
    function K.head()
        local R = S.melon
        if not (R and S.ready and SCAN.done) then return end
        if not D.ok[4] then                             -- (his head is gone)
            hideKind("mane"); hideKind("glow"); hideKind("band"); hideKind("knot"); hideKind("tail1"); hideKind("tail2")
            EYES.ok = false
            return
        end
        local z, m, o, a = R.size, R.face, S.off, D.a[4]
        local x, y = onHead(CONFIG.MANE_AT, m, z)
        draw(PIC.mane[1], x, y, a, z * m, z)
        -- the light in his eye: it grows wider than it is for a moment, and burns a little unsteadily
        x, y = onHead(CONFIG.EYE_AT, m, z)
        EYES.x, EYES.y, EYES.ok = x, y, true
        if S.open > 0 then
            local k = S.open
            local wide = k < 1 and k * (1 + 0.7 * sin(k * pi)) or 1
            local g = CONFIG.GLOW_SIZE / (texOf("glow")[1] / 4 * DOT) * z * (0.95 + 0.05 * sin(S.t * 5.1)) * wide * (S.limp and 0.7 or 1)
            draw(PIC.glow[1], x, y, 0, g, g, CONFIG.GLOW_LIGHT * min(1, k * 1.4) * (S.limp and 0.5 or 1))
        else hideKind("glow") end
        -- THE BANDAGE
        local kx, ky = onHead(CONFIG.KNOT_AT, m, z)
        local C = S.carrier
        local bx, by = C.mx or kx, C.my or ky           -- its mouth
        if not D.ok[C.part] then bx, by = kx, ky end
        local held = clamp((o - PULL) / 0.10, 0, 1)
        kx, ky = kx + (bx - kx) * held, ky + (by - ky) * held
        x, y = onHead(CONFIG.BAND_AT, m, z)
        local u = ease((o - PULL) / (SLID - PULL))
        if u < 1 then                                   -- it slides off over the back of his head and gets narrow
            local turn = 26 * sin(u * pi) * -m
            draw(PIC.band[1], x + (kx - x) * u, y + (ky - y) * u + 0.035 * z * sin(u * pi), a + turn, z * m * (1 - 0.72 * u), z * (1 - 0.35 * u), clamp((1 - u) * 5, 0, 1))
        else hide(PIC.band[1]) end
        draw(PIC.knot[1], kx, ky, a, z * m, z)
        tails(kx, ky - 0.003 * z, m, z, S.dt)
    end
end
