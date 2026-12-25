---------------------------------------------------------------------
-- 9. HIS SNAKES. Each one is a row of short pieces that grows out of a part of his body. Its line is worked out new for every picture: its own bends, a wave that runs from the
--    root to the head, a swing when he moves (like a spring), and a turn towards whoever he looks at. When he is dead they hang down; nothing ever goes into the ground
---------------------------------------------------------------------
local EYES = { x = 0, y = 0, ok = false }               -- where his eye is, in the world
do
    local SN, N = {}, 0
    local used, bites = {}, {}
    -- the pieces of a snake come from the row of its kind; those on his arm and his leg have rows of their own, because they are drawn in front of other things
    local function nextOf(kind) used[kind] = (used[kind] or 0) + 1; return { kind, used[kind] } end
    for i = 1, seqLen(CONFIG.SNAKES) do
        local q = CONFIG.SNAKES[i]
        local own = (q.on == "HandF" or q.on == "LowerLegF") and "2" or ""
        local s = { q = q, part = ROLE[q.on], n = seqLen(q.bend), l = CONFIG.PIECE[q.kind] * DOT, link = {}, own = own,
            ph = i * 2.1, lx = 0, ly = 0, vx = 0, vy = 0, px = {}, py = {}, biteT = -9, lungeT = -9, bend = q.bend }
        for j = 1, s.n - 1 do s.link[j] = nextOf(q.kind .. "_link" .. own) end
        s.neck = nextOf(q.kind .. "_neck" .. own); s.head = nextOf(q.kind .. "_head" .. own)
        s.hl = texOf(q.kind .. "_head")[1] / 4 * DOT      -- (the length of its head)
        s.bite = q.kind .. "_bite"
        N = N + 1; SN[N] = s
        if q.name == "carrier" then S.carrier = s end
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
    -- the carrier's way to the knot of the bandage: the turn of each piece and of its head when it bites into it (degrees, looking to the right)
    local GRAB = { 150, 215, 285, 370 }
    local function solve(s, m, z, dt)
        local q, p = s.q, s.part
        local X, Y, A = D.x[p], D.y[p], D.a[p]
        local ca, sa = cos(A * D2R), sin(A * D2R)
        local ax, ay = q.at[1] * m * z, q.at[2] * z
        local x, y = X + ax * ca - ay * sa, Y + ax * sa + ay * ca
        -- THE SWING: its root moves, its head stays behind for a moment and swings after it
        local dx, dy = x - (s.rx or x), y - (s.ry or y)
        s.rx, s.ry = x, y
        if dx * dx + dy * dy > 0.25 then dx, dy, s.lx, s.ly, s.vx, s.vy = 0, 0, 0, 0, 0, 0 end      -- (he was put somewhere else)
        s.lx, s.ly = s.lx - dx, s.ly - dy
        s.vx, s.vy = s.vx + (-150 * s.lx - 9 * s.vx) * dt, s.vy + (-150 * s.ly - 9 * s.vy) * dt
        s.lx, s.ly = clamp(s.lx + s.vx * dt, -0.12, 0.12), clamp(s.ly + s.vy * dt, -0.12, 0.12)
        local open, limp = S.off, S.limpK or 0
        local len = s.l * z
        local lunge = 0
        local k = (S.t - s.lungeT) / 0.34
        if k >= 0 and k < 1 then lunge = sin(k * pi) end
        len = len * (1 + 0.22 * lunge)
        local grab = (s == S.carrier) and S.grab or 0
        local a, n = q.dir + q.rise * open, s.n
        local sway = q.sway * (1 - 0.75 * limp) * (1 + 0.25 * open) * (1 - grab)
        local w = S.t * q.speed * (1 + 0.5 * S.alert) + s.ph
        -- how far its head lags behind, as a turn of its whole line (positive = against the clock, seen from the right)
        local hx, hy = (s.px[n + 1] or x) - x, (s.py[n + 1] or y) - y
        local hh = hx * hx + hy * hy
        local swing = hh > 0.001 and clamp((hx * s.ly - hy * s.lx) / hh * 57.3 * CONFIG.SOFT, -50, 50) * m or 0
        s.px[1], s.py[1] = x, y
        local wx, wy, last = 0, 0, a
        for j = 1, n + 1 do                             -- (the last one is its head)
            if j <= n then a = a + s.bend[j] + swing * j / (n * (n + 1) * 0.5) end
            local c = a + sway * (0.35 + 0.65 * j / n) * sin(w - j * 1.05)
            if j >= n and s.aim then c = c + s.aim * (j == n and 0.45 or 1) * (1 - grab) end
            if grab > 0 then c = c + near180(GRAB[j] - c) * grab end
            local lx, ly = m * cos(c * D2R), sin(c * D2R)
            wx, wy = lx * ca - ly * sa, lx * sa + ly * ca
            if limp > 0 then                            -- (it hangs down)
                local u = limp * (0.45 + 0.55 * j / n)
                wx, wy = wx * (1 - u) + 0.15 * m * u, wy * (1 - u) - u
                local r = sqrt(wx * wx + wy * wy)
                if r > 0.05 then wx, wy = wx / r * max(abs(m), 0.3), wy / r end
            end
            last = c
            if j <= n then
                local nx, ny = x + wx * len, y + wy * len
                if S.floor and ny < S.floor + 0.022 * z then
                    ny = S.floor + 0.022 * z            -- (never into the ground: it lies on it)
                    local up = clamp((ny - y) / len, -1, 1)
                    nx = x + sign(wx) * sqrt(1 - up * up) * len * max(abs(m), 0.3)
                end
                x, y = nx, ny
                s.px[j + 1], s.py[j + 1] = x, y
            end
        end
        s.hx, s.hy, s.ang = wx, wy, last                -- which way its head points
        -- it looks at whoever he looks at (only as far as its neck can turn)
        local want = 0
        local T = S.target
        if T and T.hx and open > 0.5 and limp < 0.5 and s.own == "" and s ~= S.carrier then
            local tx, ty = T.hx - x, T.hy - y
            local fx, fy = (tx * ca + ty * sa) * sign(m), ty * ca - tx * sa
            want = clamp(near180(atan2(fy, fx) / D2R - last + (s.aim or 0)), -75, 75) * 0.7
        end
        s.aim = (s.aim or 0) + (want - (s.aim or 0)) * min(1, dt * 5)
        if abs(s.aim) < 0.5 and want == 0 then s.aim = 0 end
    end
    local function drawSnake(s, m, z)
        local n, up = s.n, s.q.up * sign(m)
        local nat = s.l
        for j = 1, n do
            local x1, y1, x2, y2 = s.px[j], s.py[j], s.px[j + 1], s.py[j + 1]
            local dx, dy = x2 - x1, y2 - y1
            local r = sqrt(dx * dx + dy * dy)
            local c = pic(j < n and s.link[j] or s.neck)
            if c then draw(c, (x1 + x2) * 0.5, (y1 + y2) * 0.5, atan2(dy, dx) / D2R, clamp(r / nat, 0.5 * z, 1.35 * z), z * up) end
        end
        -- its head: the open mouth while it hisses, if that picture is free
        local holds = s == S.carrier and S.off > 0.12       -- (this one bites into the bandage)
        local open = nil
        if s.open and s.open.by ~= s then s.open = nil end                                     -- (another one has taken the picture)
        if holds or (S.t < s.biteT and s.own == "") then
            open = s.open
            local P = PIC[s.bite]
            for i = 1, open and 0 or seqLen(P) do if holds or not P[i].by then open = P[i]; break end end
        end
        local shut = pic(s.head)
        if s.open and s.open ~= open then hide(s.open); s.open.by = nil; s.open = nil end
        if open then open.by = s; s.open = open; hide(shut) end
        local c = open or shut
        if c then
            local f = max(sqrt(s.hx * s.hx + s.hy * s.hy), 0.35)
            local l = texOf(c.kind)[1] / 4 * DOT * 0.34 * z
            local x, y = s.px[n + 1] + s.hx * l, s.py[n + 1] + s.hy * l
            if S.floor and y < S.floor + 0.03 * z then y = S.floor + 0.03 * z end
            draw(c, x, y, atan2(s.hy, s.hx) / D2R, z * f, z * up)
        end
        s.mx, s.my = s.px[n + 1] + s.hx * s.hl * 0.86 * z, s.py[n + 1] + s.hy * s.hl * 0.86 * z       -- (the tip of its mouth)
    end
    local function hideSnake(s)
        for j = 1, s.n - 1 do hide(pic(s.link[j])) end
        hide(pic(s.neck)); hide(pic(s.head))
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
        local fm = abs(S.f) < 0.05 and 0.05 * sign(S.f) or S.f
        for i = 1, N do
            local s = SN[i]
            if D.ok[s.part] then
                local m = s.q.on == "Head" and fm or R.face
                solve(s, m, z, dt); drawSnake(s, m, z)
            else hideSnake(s) end
        end
    end

---------------------------------------------------------------------
-- 10. HIS HEAD, HIS EYES AND THE BANDAGE. One of his snakes pulls the bandage off by its knot and keeps it in its mouth; when you want it back it lays it on again.
--     S.off runs from 0 (on) to 1 (off); everything else follows from it, so it can be turned back at any moment
---------------------------------------------------------------------
    local BITE, PULL, SLID = 0.30, 0.38, 0.74             -- it has reached the knot | it pulls | the bandage has left his face
    local TAILS = { { r = 228, p = {}, k = 1 }, { r = 252, p = {}, k = 2 } }
    local TL = 8 * DOT
    local function onHead(q, m, z)                      -- a place on his head, in the world
        local a = D.a[4] * D2R
        local lx, ly = q[1] * m * z, q[2] * z
        local ca, sa = cos(a), sin(a)
        return D.x[4] + lx * ca - ly * sa, D.y[4] + lx * sa + ly * ca
    end
    -- the two loose ends: small chains that hang from the knot, swing, and lie down on the ground
    local function tails(ax, ay, m, z, dt)
        for i = 1, 2 do
            local T = TAILS[i]
            local p = T.p
            if not p[1] or abs(p[1] - ax) + abs(p[2] - ay) > 0.6 then
                for j = 0, 3 do
                    local x, y = ax - m * 0.35 * (i == 1 and 1 or 0.4) * j * TL * z, ay - j * TL * z * 0.9
                    p[j * 4 + 1], p[j * 4 + 2], p[j * 4 + 3], p[j * 4 + 4] = x, y, x, y
                end
            end
            p[1], p[2] = ax, ay
            local wind = (sin(S.t * 1.7 + i * 1.9) * 0.55 - m * 0.55 * (i == 1 and 1 or 0.5)) * (1 - 0.6 * (S.limpK or 0))
            local keep = math.exp(-2.6 * dt)
            for j = 1, 3 do
                local o = j * 4
                local x, y = p[o + 1], p[o + 2]
                local vx, vy = clamp((x - p[o + 3]) * keep, -0.09, 0.09), clamp((y - p[o + 4]) * keep, -0.09, 0.09)
                p[o + 3], p[o + 4] = x, y
                p[o + 1], p[o + 2] = x + vx + wind * j * dt * dt, y + vy - 6.5 * dt * dt
            end
            local L = TL * z
            for _ = 1, 2 do
                for j = 1, 3 do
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
            for j = 1, 3 do
                local o = j * 4
                local dx, dy = p[o + 1] - p[o - 3], p[o + 2] - p[o - 2]
                local c = PIC["tail" .. j][i]
                if c then draw(c, (p[o + 1] + p[o - 3]) * 0.5, (p[o + 2] + p[o - 2]) * 0.5, atan2(dy, dx) / D2R, clamp(sqrt(dx * dx + dy * dy) / TL, 0.6 * z, 1.3 * z), z) end
            end
        end
    end
    -- what he is doing right now: the bandage on its way off or on, his eye, his mouth, and which way his head looks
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
            S.mouthT, S.bareT = S.t + 1.2, S.t
            K.play(CONFIG.CUE_BARE)
            for i = 1, N do if SN[i] ~= S.carrier and SN[i].own == "" then SN[i].biteT = S.t + rand(0.7, 1.1); SN[i].lungeT = S.t + rand(0, 0.18) end end
            K.flash(EYES, 0.9)
        elseif was >= BITE and o < BITE then S.n.on = S.n.on + 1 end
        S.open = clamp((o - 0.62) / 0.30, 0, 1)
        -- WHICH WAY HE LOOKS: to the living he has in mind, else the way his body stands
        local T = S.target
        local to = R.face
        if T and T.hx and D.ok[4] and not S.limp then
            if abs(T.hx - D.x[4]) > 0.12 then S.look = T.hx > D.x[4] and 1 or -1 end
            to = S.look or R.face
        else S.look = nil end
        if S.f ~= to then S.f = clamp(S.f + (to > S.f and 2 or -2) * dt / CONFIG.TURN_HEAD, -1, 1) end
    end
    function K.head()
        local R = S.melon
        if not (R and S.ready and SCAN.done) then return end
        if not D.ok[4] then                             -- (his head is gone)
            hideKind("head"); hideKind("head_hiss"); hideKind("mane"); hideKind("glow"); hideKind("eye"); hideKind("band"); hideKind("knot")
            for j = 1, 3 do hideKind("tail" .. j) end
            EYES.ok = false
            return
        end
        local z, dt, o = R.size, S.dt, S.off
        local m = abs(S.f) < 0.05 and 0.05 * sign(S.f) or S.f
        local a = D.a[4]
        local hiss = S.t < (S.mouthT or 0) and not S.limp
        local X, Y = D.x[4], D.y[4]
        hide(PIC[hiss and "head" or "head_hiss"][1])
        draw(PIC[hiss and "head_hiss" or "head"][1], X, Y, a, z * m, z)
        local x, y = onHead(CONFIG.MANE_AT, m, z)
        draw(PIC.mane[1], x, y, a, z * m, z)
        -- his eye, and the light around it: it opens a little wider than it is for a moment; now and then he blinks
        x, y = onHead(CONFIG.EYE_AT, m, z)
        EYES.x, EYES.y, EYES.ok = x, y, true
        if S.open > 0 then
            local k = S.open
            local wide = k < 1 and k * (1 + 0.55 * sin(k * pi)) or 1
            if S.t >= (S.blinkT or 0) then S.blinkT = S.t + rand(3, 7) end
            if k >= 1 and S.blinkT - S.t < 0.11 and not S.target then wide = 0.12 end
            local g = CONFIG.GLOW_SIZE / (texOf("glow")[1] / 4 * DOT) * z * (0.94 + 0.06 * sin(S.t * 5.1)) * (0.4 + 0.6 * k) * (S.limp and 0.7 or 1)
            draw(PIC.glow[1], x, y, 0, g, g, CONFIG.GLOW_LIGHT * k * (S.limp and 0.6 or 1))
            draw(PIC.eye[1], x, y, a, z * m, z * wide)
        else hideKind("glow"); hideKind("eye") end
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
        tails(kx, ky - 0.003 * z, m, z, dt)
    end
end

