---------------------------------------------------------------------
-- 19. HIS AFTERIMAGES, THE SHINE OF THE SWORD, THE CUTS (the pictures are made with the save: 2_effects.lua has their sizes)
---------------------------------------------------------------------
do
    local MIDDLE = 92 * PXM                                 -- the middle of his body above the floor: an afterimage is tilted about this point
    local function record(c)                                -- every hidden picture keeps one record and uses it again and again
        local q = c.q
        if not q then q = {}; c.q = q end
        q.c, q.t0 = c, S.t
        return q
    end
    -- THE COLOURS OF AN AFTERIMAGE. Its picture is three pictures beside each other: a red one a little to one side, a green one, and a blue one a little to
    -- the other side: together a white figure with coloured edges. It is lit up in blue, white and light blue, one after the other: GLITCH_RGB has the order
    local PLAIN = { 1, 1, 1 }
    local RGB, NRGB = CONFIG.GLITCH_RGB, seqLen(CONFIG.GLITCH_RGB)
    local function tintOf(q, st)
        if q.fix then return q.fix end
        if CONFIG.GLITCH <= 0 then return PLAIN end
        return RGB[(q.hue + st) % NRGB + 1]
    end
    -- THE FIRST MOMENT OF A LIGHT (a cut, a shine): light blue (one in three is red first), then the colours it is painted in. true: that moment is over.
    -- When everything is about to stand still because he has hit somebody, it already has its own colours: that is the picture everybody sees longest
    local LIGHT = CONFIG.GLITCH_LIGHT * min(CONFIG.GLITCH, 2)
    local function light(c, age, al)
        if age >= LIGHT or (S.stop or 0) > 0 or S.allWhite then return true end
        if age < LIGHT * 0.5 and floor((S.t - age) * 60 + 0.5) % 3 == 0 then sprColor(c, 1, 0.34, 0.30, al) else sprColor(c, 0.44, 1, 1, al) end
        return false
    end
    -- HOW A LIGHT GROWS COLD: k = 0 as it is painted, then violet, then magenta, at last a dark red
    local function cold(k)
        if k <= 0 or S.allWhite then return 1, 1, 1 end     -- (his last attack: every cut stays white)
        if k < 0.4 then k = k / 0.4; return lerp(1, 0.72, k), lerp(1, 0.56, k), 1 end
        if k < 0.75 then k = (k - 0.4) / 0.35; return lerp(0.72, 1, k), lerp(0.56, 0.34, k), lerp(1, 0.84, k) end
        k = min(1, (k - 0.75) / 0.25)
        return lerp(1, 0.86, k), lerp(0.34, 0.12, k), lerp(0.84, 0.30, k)
    end
    -- AN AFTERIMAGE of one kind: it stands on the floor at (x, y), facing dir, for `life` seconds. tilt: it dives forward so many degrees; vx, vy: it
    -- glides on; fix: it keeps this one colour. When all pictures of its kind are in use, the oldest one is taken
    -- wide, high: it is stretched so much (his running frame is)
    function K.copyAt(kind, x, y, dir, life, a0, tilt, vx, vy, fix, wide, high)
        if not (fin(x) and fin(y)) then return nil end
        local list = S.copies
        if seqLen(S.pool[kind]) == 0 then
            local bi, bt = nil, 1e9
            for i = 1, seqLen(list) do if list[i].kind == kind and list[i].t0 < bt then bi, bt = i, list[i].t0 end end
            if bi then K.dropFx(list, bi) end
        end
        local c = take(kind)
        if not c then return nil end
        local q, E = record(c), EFFECT[kind]
        q.kind, q.x, q.y, q.dir, q.life, q.a0, q.vx, q.vy = kind, x, y, dir, life, a0 or CONFIG.COPY_ALPHA, vx or 0, vy or 0
        q.rot = -(tilt or 0) * dir
        S.hue = ((S.hue or 0) + 1) % NRGB
        q.hue, q.fix, q.st, q.jx = S.hue, fix, 0, 0
        local m = E.px * PXM                                -- metres for one pixel of it
        wide, high = m * (wide or 1), m * (high or 1)
        local ox, oy = (E[1] / 2 - E.at[1]) * wide * dir, (E.at[2] - E[2] / 2) * high - MIDDLE
        local a = q.rot * D2R
        local co, si = cos(a), sin(a)
        q.ox, q.oy = ox * co - oy * si, ox * si + oy * co + MIDDLE
        list[seqLen(list) + 1] = q
        sprScale(c, wide / TEXEL * dir, high / TEXEL)
        sprMove(c, x + q.ox, y + q.oy, q.rot)
        local t = tintOf(q, 0)
        sprColor(c, t[1], t[2], t[3], q.a0)
        sprShow(c)
        return q
    end
    -- HIS OWN EDGE for a moment: the afterimage that looks like the pose he is in, twice, right behind him and right before him: of the first one its red
    -- and yellow edge is seen, of the second one its light blue one. side: only one of the two (-1 = behind him, 1 = before him)
    function K.ghosts(kind, far, life, side)
        local G = CONFIG.GLITCH
        if G <= 0 or S.hidden then return end
        local d = (far or CONFIG.GLITCH_EDGE) * PXM * min(G, 2) * S.face
        if side ~= 1 then K.copyAt(kind, S.A.x - d, S.A.y, S.face, life or 0.10, 0.95, 0, 0, 0, PLAIN) end
        if side ~= -1 then K.copyAt(kind, S.A.x + d, S.A.y, S.face, life or 0.10, 0.95, 0, 0, 0, PLAIN) end
    end
    local function copiesStep()
        local list, dt = S.copies, S.dt
        local i, n = 1, seqLen(list)
        while i <= n do
            local q = list[i]
            local k = (S.t - q.t0) / q.life
            if k >= 1 then K.dropFx(list, i, n); n = n - 1
            else
                -- (with every new colour it jumps a little aside, and back)
                local st = floor((S.t - q.t0) / CONFIG.GLITCH_STEP)
                local new = st ~= q.st
                if new then
                    q.st = st
                    q.jx = (st % 2 == 1 and not q.fix) and ((st + q.hue) % 4 < 2 and 1 or -1) * rand(0.5, 1) * CONFIG.GLITCH_JUMP * CONFIG.GLITCH * PXM or 0
                end
                local moves = q.vx ~= 0 or q.vy ~= 0
                if moves then
                    q.x, q.y = q.x + q.vx * dt, q.y + q.vy * dt
                    local s = max(0, 1 - 7 * dt)
                    q.vx, q.vy = q.vx * s, q.vy * s
                end
                if moves or new then sprMove(q.c, q.x + q.ox + q.jx, q.y + q.oy, q.rot) end
                if (new or (i + S.pic) % 2 == 0) and not over() then
                    local t = tintOf(q, st)
                    sprColor(q.c, t[1], t[2], t[3], q.a0 * (1 - k * k))
                end
                i = i + 1
            end
        end
    end
    -- THE SHINE OF THE SWORD: a crescent around (x, y) that runs along with the blade from the angle b0 to b1 in T seconds, then it grows cold and fades.
    -- Without x it is his own: it stays at his shoulder. wait: it comes later; k0: so cold it is at once (0..1); dx: so far beside his shoulder; vx: it flies
    -- off that fast (metres a second)
    function K.shine(x, y, dir, b0, b1, T, life, size, a0, wait, k0, dx, vx)
        if seqLen(S.pool.arc) == 0 then recycleOldest(S.arcs) end
        local c = take("arc")
        if not c then return end
        local q = record(c)
        q.x, q.y, q.dir, q.b0, q.b1, q.T, q.life, q.size, q.a0, q.k0, q.dx = x, y, dir, b0, b1, T, T + life, size or 1, a0 or 1, k0 or 0, dx or 0
        q.vx = vx or 0
        q.t0 = S.t + (wait or 0)
        q.left = (b1 > b0) == (dir > 0)                     -- it runs anticlockwise
        q.shown = false
        S.arcs[seqLen(S.arcs) + 1] = q
    end
    local function arcsStep()
        local list, E = S.arcs, EFFECT.arc
        local i, n = 1, seqLen(list)
        while i <= n do
            local q = list[i]
            local age = S.t - q.t0
            if age >= q.life then K.dropFx(list, i, n); n = n - 1
            elseif age < 0 then i = i + 1
            else
                local k = K.swing(clamp(age / q.T, 0, 1))
                local b = lerp(q.b0, q.b1, k)
                local th = (q.dir > 0) and b - 90 or 270 - b
                local flip = q.left and 1 or -1
                local rot = th - (q.left and E.head or 180 - E.head)
                -- (it grows a little as it fades: it flies off the blade)
                local z = clamp((age - q.T) / (q.life - q.T), 0, 1)
                local s = q.size * (0.92 + 0.08 * k + 0.09 * z)
                local m = E.px * PXM * s                    -- metres for one pixel of it
                local ox, oy = (E[1] / 2 - E.at[1]) * m * flip, (E.at[2] - E[2] / 2) * m
                local a = rot * D2R
                local co, si = cos(a), sin(a)
                local x, y = q.x, q.y
                if not x then x, y = K.W(J.sx, J.sy); x = x + q.dx else x = x + q.vx * age end
                local al = (age < q.T) and lerp(0.2, 1, k) or 1 - ((age - q.T) / (q.life - q.T)) ^ 1.5
                sprScale(q.c, m / TEXEL * flip, m / TEXEL)
                sprMove(q.c, x + ox * co - oy * si, y + ox * si + oy * co, rot)
                -- (it only comes when the blade is well on its way: before that it would lie behind his back)
                if not q.shown and k > 0.55 then q.shown, q.f0 = true, S.t; sprShow(q.c) end
                if q.shown and (q.k0 > 0 or light(q.c, S.t - q.f0, q.a0 * al)) then
                    local r, g, b_ = cold(q.k0 + (1 - q.k0) * z)
                    sprColor(q.c, r, g, b_, q.a0 * al)
                end
                i = i + 1
            end
        end
    end
    -- A CUT: your star. Its middle is at (x, y), its long line runs along the cut: ang 0 = level, 90 = upright; len: how long that line is (metres);
    -- wait: it comes later; flat: squeezed (a glint is only this share of it high); col: another colour. It opens in a moment and then closes to a thin line
    function K.cutLine(x, y, ang, len, life, wait, flat, col)
        if not (fin(x) and fin(y)) then return end
        if seqLen(S.pool.line) == 0 then recycleOldest(S.lines) end
        local c = take("line")
        if not c then return end
        local q = record(c)
        q.t0 = S.t + (wait or 0)
        q.x, q.y, q.a, q.len, q.life, q.shown, q.flat, q.col = x, y, ang, len, life, false, flat or 1, col or false
        S.lines[seqLen(S.lines) + 1] = q
    end
    local function linesStep()
        local list, E = S.lines, EFFECT.line
        local i, n = 1, seqLen(list)
        while i <= n do
            local q = list[i]
            local k = (S.t - q.t0) / q.life
            if k >= 1 then K.dropFx(list, i, n); n = n - 1
            else
                if k >= 0 then
                    local long = lerp(0.35, 1, clamp(k / 0.25, 0, 1)) * q.len / ((E.long or E[1]) * TEXEL)
                    local thick = long * q.flat * ((k < 0.4) and 1 or lerp(1, 0.15, (k - 0.4) / 0.6))
                    sprScale(q.c, long, thick)
                    sprMove(q.c, q.x, q.y, q.a)
                    -- (it grows cold too: light blue, then blue and a little violet)
                    if q.col then sprColor(q.c, q.col[1], q.col[2], q.col[3], 1 - k ^ 3)
                    elseif light(q.c, S.t - q.t0, 1 - k ^ 3) then
                        local z = clamp((k - 0.25) / 0.6, 0, 1)
                        sprColor(q.c, lerp(1, 0.50, z), lerp(1, 0.62, z), 1, 1 - k ^ 3)
                    end
                    if not q.shown then q.shown = true; sprShow(q.c) end
                end
                i = i + 1
            end
        end
    end
    -- THE HUGE CUTS: a bundle of light along his way (beam), long cuts through each other (web), his sword once all the way round (ring), needles of light
    -- that fly apart (shards), smoke, your star as a flare that grows along his sword or as a mark that stays on somebody, and the dark blue behind it all
    -- (night). One record for each hidden picture, all in S.big
    S.big = {}
    local STEP = {}                                         -- (how each kind of them moves on: STEP.beam, STEP.web ...)
    local function big(kind, life)
        local list = S.big
        if seqLen(S.pool[kind]) == 0 then
            local bi, bt = nil, 1e9
            for i = 1, seqLen(list) do if list[i].kind == kind and list[i].t0 < bt then bi, bt = i, list[i].t0 end end
            if bi then K.dropFx(list, bi) end
        end
        local c = take(kind)
        if not c then return nil end
        local q = record(c)
        q.kind, q.life, q.snap, q.n, q.shown, q.step = kind, life, nil, -1, false, nil
        list[seqLen(list) + 1] = q
        return q
    end
    function K.big(kind, life, step)                        -- (step: this function draws it instead of its usual one)
        local q = big(kind, life)
        if q then q.step = step end
        return q
    end
    -- from xa to xb at the height y: it opens in a moment, burns for `hold` seconds, falls together to one thin blue line, and that stays `after` seconds
    -- more. two: a second bundle in it as long as it burns
    function K.beam(xa, xb, y, thick, hold, after, two)
        if not (fin(xa) and fin(xb) and fin(y)) then return end
        for i = 1, two and 2 or 1 do
            local q = big("beam", (i == 1) and hold + after or hold + 0.07)
            if not q then return end
            q.x, q.y, q.len, q.thick, q.hold, q.i, q.slash = (xa + xb) / 2, y, abs(xb - xa), thick, hold, i, false
            q.flip = ((xb >= xa) == (i == 1)) and 1 or -1
        end
    end
    -- the thin line that is left of it lights up once more and is gone
    function K.beamSnap()
        for i = 1, seqLen(S.big) do local q = S.big[i]; if q.kind == "beam" and q.i == 1 and not q.snap then q.snap = S.t; q.life = min(q.life, S.t - q.t0 + 0.16); q.life = max(q.life, S.t - q.t0 + 0.05) end end
    end
    function STEP.beam(q, age)
        local E = EFFECT.beam
        if q.slash then                                     -- (the stroke of an afterimage in SLASH: it shoots out, then it closes to a thin blue line that stays a little longer)
            local k = clamp((age - q.hold) / (q.life - q.hold), 0, 1)
            local n = min(1, k / 0.35)
            local th = q.thick * (1 + 0.5 * max(0, 1 - age / 0.05)) * lerp(1, 0.10, n)
            sprColor(q.c, lerp(0.80, 0.26, n), lerp(1, 0.48, n), 1, 1 - k ^ 3)
            sprScale(q.c, q.len * lerp(0.35, 1, 1 - (1 - clamp(age / 0.045, 0, 1)) ^ 2) / (E.long * TEXEL), th / (E.high * TEXEL))
            sprMove(q.c, q.x, q.y, q.ang)
            return
        end
        local open = clamp(age / 0.05, 0, 1)
        local long, thick, al = lerp(0.5, 1, open), lerp(0.35, 1, open), 1
        local n = floor(age / 0.05)
        if n ~= q.n then q.n, q.up, q.big = n, (n % 2 == 0) and 1 or -1, rand(0.90, 1.08) end     -- (as long as it burns it never looks the same)
        if q.i == 2 then long, thick = long * 0.8, thick * 0.7 end
        if q.snap then
            local k = clamp((S.t - q.snap) / 0.16, 0, 1)
            thick, al = 0.07 + 0.35 * sin(k * pi), 1 - k * k
            if light(q.c, S.t - q.snap, al) then sprAlpha(q.c, al) end
        elseif age <= q.hold then
            thick = thick * q.big
            if light(q.c, age, 1) then sprAlpha(q.c, 1) end
        else
            local k = easeIO((age - q.hold) / 0.11)
            thick = lerp(1, (q.i == 1) and 0.075 or 0.02, k)
            al = (q.i == 1) and 1 - 0.75 * clamp((age - q.hold) / (q.life - q.hold), 0, 1) ^ 2 or 1 - k
            sprColor(q.c, lerp(1, 0.50, k), lerp(1, 0.70, k), 1, al)
        end
        sprScale(q.c, q.len * long / (E.long * TEXEL) * q.flip, q.thick * thick / (E.high * TEXEL) * q.up)
        sprMove(q.c, q.x, q.y + ((q.i == 2) and 0.10 * q.thick or 0), 0)
    end
    -- size: metres. They open in three pictures, stand still for `hold` seconds, turn blue and are gone
    function K.web(x, y, size, hold, turn)
        local q = big("web", hold + 0.15)
        if q then q.x, q.y, q.size, q.hold, q.a = x, y, size, hold, turn or 0 end
    end
    function STEP.web(q, age)
        local s = q.size / (EFFECT.web[1] * TEXEL) * lerp(0.45, 1, clamp(age / 0.05, 0, 1))
        local dx = 0
        if age <= q.hold then
            -- (once in between the picture is torn: red to one side, light blue to the other)
            local z = age - q.hold * 0.5
            if CONFIG.GLITCH > 0 and q.hold > 0.3 and z >= 0 and z < 0.07 then
                dx = ((z < 0.035) and -0.06 or 0.06) * min(CONFIG.GLITCH, 2)
                if z < 0.035 then sprColor(q.c, 1, 0.34, 0.30, 1) else sprColor(q.c, 0.44, 1, 1, 1) end
            elseif light(q.c, age, 1) then sprAlpha(q.c, 1) end
        else
            local k = clamp((age - q.hold) / 0.15, 0, 1)
            sprColor(q.c, lerp(0.46, 0.62, k), lerp(0.62, 0.34, k), 1, 0.9 * (1 - k))
        end
        sprScale(q.c, s, s)
        sprMove(q.c, q.x + dx, q.y, q.a)
    end
    -- A RING: his sword once round (x, y). wide: metres; flat: how high it is for that (1 = round, 0.25 = it lies flat round him); tilt: degrees. It burns
    -- for `hold` seconds, then it grows cold for `fade` seconds. turns: thrown over from side to side, as if the sword went round and round; wait: it comes later;
    -- grow: it starts small and has its size after so long
    function K.ring(x, y, wide, flat, tilt, dir, hold, fade, turns, wait, grow)
        if not (fin(x) and fin(y)) then return end
        local q = big("ring", hold + fade)
        if q then q.t0 = S.t + (wait or 0); q.x, q.y, q.size, q.flat, q.a, q.dir, q.hold, q.turns, q.grow = x, y, wide, flat, tilt or 0, dir, hold, turns, grow end
    end
    function STEP.ring(q, age)
        local out = clamp((age - q.hold) / (q.life - q.hold), 0, 1)
        local s = q.size / (EFFECT.ring.wide * TEXEL)
        if q.grow then s = s * lerp(0.06, 1, 1 - (1 - clamp(age / q.grow, 0, 1)) ^ 2.4)          -- (it runs out over the ground from the middle)
        else s = s * (lerp(0.70, 1, clamp(age / 0.05, 0, 1)) + 0.12 * out) end
        local n = q.turns and floor(age / 0.05) or 0
        if light(q.c, age, 1) then local r, g, b = cold(out * 0.9); sprColor(q.c, r, g, b, 1 - out ^ 1.6) end
        sprScale(q.c, s * q.dir * ((n % 2 == 1) and -1 or 1), s * q.flat * ((n % 4 >= 2) and -1 or 1))
        sprMove(q.c, q.x, q.y, q.a)
    end
    -- THE INK CUT, only for SLASH: a razor-thin light that drags torn black ink behind it (tools/draw_ink.py). It comes round in two pictures of the game, stands for `hold` seconds, then its
    -- light turns violet and pink and it is gone after `life` seconds. (x, y) = where he stands; L = how it lies: a row of CONFIG.SLASH_LOOK; k: so much bigger; vx: it flies on
    -- so fast. hairs: what is left of it is the bow once more in the same place, in dark violet
    local Left = { t = false }                              -- (what will be left of the last one, and when)
    function K.sweep(L, x, y, dir, k, hold, life, wait, vx, hairs)
        if not (L and EFFECT[L[1]] and EFFECT[L[1]].r and fin(x) and fin(y)) then return end
        local wild = CONFIG.SLASH_WILD
        local q = big(L[1], life)
        if not q then return end
        x, y, k = x + dir * L[2] * (k or 1), y + L[3], k or 1
        q.t0, q.left = S.t + (wait or 0), false
        q.x, q.y, q.turn, q.torn = x, y, L[4] + (vx and 0 or rand(-8, 8) * wild), L[5] * dir
        if dir < 0 then q.turn = 180 - q.turn end
        q.size, q.deep, q.long = L[6] * k * (1 + rand(-0.05, 0.05) * wild), L[7], L[8]
        q.hold, q.vx, q.flat = hold, vx or 0, min(L[7], L[8]) < 0.5
        if hairs then Left.t, Left.life, Left.x, Left.y, Left.turn, Left.torn, Left.size, Left.deep, Left.long = q.t0 + hold * 0.8, life - hold * 0.4, x, y, q.turn, q.torn, q.size, q.deep, q.long end
    end
    function K.hairsStep()
        if not Left.t or S.t < Left.t then return end
        Left.t = false
        local q = big("inkB", Left.life)
        if q then q.left, q.x, q.y, q.turn, q.torn, q.size, q.deep, q.long, q.hold, q.vx, q.flat = true, Left.x, Left.y, Left.turn, Left.torn, Left.size, Left.deep, Left.long, 0, 0, false end
    end
    function STEP.inkA(q, age)
        local E, ink = EFFECT[q.kind], not q.left
        local open = ink and 1 - (1 - clamp(age / 0.04, 0, 1)) ^ 2 or 1
        local z = clamp((age - q.hold) / (q.life - q.hold), 0, 1)
        local m = q.size / E.r * (0.90 + 0.10 * open + 0.06 * z)                 -- metres for one pixel of it
        -- (it comes round from its torn end; a flat one, seen from the side, shoots out instead)
        local sx, sy, th = m * q.deep, m * q.long, q.turn
        if q.flat then sx = sx * lerp(0.45, 1, open) else th = th + q.torn * 46 * (1 - open) end
        local ox, oy = (E[1] / 2 - E.at[1]) * sx, (E.at[2] - E[2] / 2) * sy * q.torn
        local a = th * D2R
        local co, si = cos(a), sin(a)
        sprScale(q.c, sx / TEXEL * q.torn, sy / TEXEL)
        sprMove(q.c, q.x + q.vx * age + ox * co - oy * si, q.y + ox * si + oy * co, (q.torn > 0) and th or th + 180)
        if not ink then sprColor(q.c, lerp(0.42, 0.62, z), lerp(0.34, 0.16, z), lerp(0.95, 0.60, z), CONFIG.SLASH_HAIRS * min(1, age / 0.05) * (1 - z ^ 2))
        elseif light(q.c, age, 1) then local r, g, b = cold(z * 0.8); sprColor(q.c, r, g, b, (1 - z) ^ 1.3) end
    end
    STEP.inkB = STEP.inkA
    -- he winds up for the next cut: what is still there of the last one is gone within `time` seconds (not what flies)
    function K.sweepOff(time)
        Left.t = false
        for i = 1, seqLen(S.big) do
            local q = S.big[i]
            if (q.kind == "inkA" or q.kind == "inkB") and q.vx == 0 then q.life = min(q.life, max(0, S.t - q.t0) + time) end
        end
    end
    -- WHAT AN AFTERIMAGE CUTS in SLASH: straight through (x, y). "stroke", "back": a ragged stroke of the brush, slanting this way or that way, that closes to a thin blue line; "cross": a
    -- level one and an upright needle; "needle": the needle alone, in a flat ring
    function K.stroke(x, y, ang, len, thick, life)
        if not (fin(x) and fin(y)) then return end
        local q = big("beam", life)
        if q then q.x, q.y, q.ang, q.len, q.thick, q.hold, q.slash, q.i = x, y, ang, len, thick, 0.06, true, 2 end
    end
    function K.echoCut(kind, x, y, dir, k, t)
        local w = rand(-7, 7) * CONFIG.SLASH_WILD
        if kind == "stroke" then K.stroke(x, y, (36 + w) * dir, 4.8 * k, 0.25 * k, 0.34 * t)
        elseif kind == "back" then K.stroke(x, y, (-32 + w) * dir, 4.6 * k, 0.23 * k, 0.34 * t)
        elseif kind == "cross" then K.stroke(x, y, (4 + w * 0.4) * dir, 3.8 * k, 0.20 * k, 0.36 * t); K.cutLine(x, y, 90 + (4 + w * 0.4) * dir, 4.4 * k, 0.40 * t, 0, 0.42)
        else K.cutLine(x, y, 90 + w * 0.5, 5.0 * k, 0.40 * t, 0, 0.42); K.ring(x, y - 0.15, 3.6 * k, 0.17, (-7 + w * 0.5) * dir, dir, 0.05, 0.24) end
    end
    -- SMOKE: size: metres; it swells, drifts on with vx, turns blue and is gone. col: another colour (dust), al: how strong, low: so flat (mist), up: it rises
    function K.smoke(x, y, size, life, vx, col, al, low, up)
        if not (fin(x) and fin(y)) then return end
        local q = big("smoke", life)
        if q then q.x, q.y, q.size, q.a, q.vx, q.flip, q.col, q.al, q.low, q.up = x, y, size, low and 0 or rand(-8, 8), vx or 0, (rand(0, 1) < 0.5) and -1 or 1, col, al or 0.9, low or 1, up or 0.4 end
    end
    function STEP.smoke(q, age)
        local k = age / q.life
        local s = q.size / (EFFECT.smoke[1] * TEXEL) * lerp(0.60, 1.2, 1 - (1 - k) ^ 2.4)
        q.x = q.x + q.vx * (1 - k) * S.dt
        local al, C = min(1, age / ((q.low < 1) and 0.35 or 0.06)) * (1 - k ^ 1.5) * q.al, q.col
        if C then sprColor(q.c, C[1], C[2], C[3], al) else sprColor(q.c, lerp(1, 0.50, k), lerp(1, 0.54, k), 1, al) end
        sprScale(q.c, s * q.flip, s * q.low)
        sprMove(q.c, q.x, q.y + q.up * k, q.a)
    end
    -- THE LIGHT ON HIS SWORD: a glint with long thin rays opens at (x, y), and a thin level line of light grows out of it up to len metres. It trembles like light on steel
    -- and flashes when its time is over. at: "guard" or "tip" = it stays there, wherever the sword goes (when he is suddenly somewhere else it stays where he was)
    function K.lightAt(at)
        if at == "tip" then return K.tip() end
        if not S.sword then return K.W(J.gx or 0, J.gy or 0) end               -- (the sword is in the scabbard: at its mouth)
        local a, n = P.b * D2R, CONFIG.GRIP + 9
        return K.W((J.hx1 or 0) + sin(a) * n, (J.hy1 or 0) - cos(a) * n)
    end
    function K.flare(x, y, len, life, at)
        if not (fin(x) and fin(y)) then return end
        local q = big("line", life)
        if q then q.x, q.y, q.len, q.mark, q.at = x, y, len, nil, at end
        if CONFIG.GLINT <= 0 then return end
        if seqLen(S.pool.spark) == 0 then recycleOldest(S.sparks) end
        local g = big("spark", life)
        if g then g.x, g.y, g.up, g.a, g.flip, g.hit, g.at = x, y, (0.95 + 0.055 * len) * CONFIG.GLINT, rand(-4, 4), (rand(0, 1) < 0.5) and -1 or 1, -9, at end
        S.glint = g
    end
    function K.flashGlint() if S.glint then S.glint.hit = S.t end end           -- (it flashes up once more)
    function K.noGlint()
        for i = 1, seqLen(S.big) do if S.big[i].kind == "spark" then K.dropFx(S.big, i); return end end
    end
    local function onSword(q)
        if not (q.at and J.gx) then return end
        local x, y = K.lightAt(q.at)
        if abs(x - q.x) < 0.7 and abs(y - q.y) < 0.9 then q.x, q.y = x, y end
    end
    function STEP.spark(q, age)
        local k = age / q.life
        local last = clamp((age - q.life + 0.07) / 0.07, 0, 1)
        local s = 0.36 * (1 - (1 - clamp(age / 0.09, 0, 1)) ^ 2) + 0.36 * k ^ 1.4 + 0.28 * last
        s = s * (1 + 0.09 * sin(S.t * 71) + 0.05 * sin(S.t * 43)) * (1 + 0.8 * max(0, 1 - (S.t - q.hit) / 0.16) ^ 2)
        s = s * q.up / (0.90 * EFFECT.spark[2] * TEXEL)
        local b = 0.09 * sin(S.t * 53)                      -- (the level rays get longer when the upright ones get shorter)
        onSword(q)
        sprColor(q.c, 1, 1, 1, min(1, 0.55 + age / 0.10))
        sprScale(q.c, s * (1 - b) * q.flip, s * (1 + b))
        sprMove(q.c, q.x, q.y, q.a + 9 * (k - 0.5) * q.flip)
    end
    -- YOUR STAR AS A MARK: a cut that stays on somebody for `life` seconds and slowly turns blue
    function K.mark(x, y, ang, len, life)
        if not (fin(x) and fin(y)) then return end
        local q = big("line", life)
        if q then q.x, q.y, q.a, q.len, q.mark = x, y, ang, len, true end
    end
    function K.unmark()                                     -- (all of them away: the pictures are needed for something else now)
        for i = seqLen(S.big), 1, -1 do
            local q = S.big[i]
            if q and q.kind == "line" then K.dropFx(S.big, i, seqLen(S.big)) end
        end
    end
    function STEP.line(q, age)
        local k = age / q.life
        local w = (EFFECT.line.long or EFFECT.line[1]) * TEXEL
        if q.mark then
            local long = q.len / w * lerp(0.4, 1, clamp(age / 0.06, 0, 1)) * (0.97 + 0.05 * sin(S.t * 47))
            local al = 1 - clamp((k - 0.7) / 0.3, 0, 1)
            if light(q.c, age, al) then sprColor(q.c, lerp(0.56, 0.40, k), lerp(0.94, 0.52, k), 1, al) end
            sprScale(q.c, long, long * 0.62)
            sprMove(q.c, q.x, q.y, q.a)
        else
            onSword(q)
            local last = clamp((age - q.life + 0.07) / 0.07, 0, 1)
            local long = q.len / w * (0.10 + 0.90 * k ^ 1.7)
            sprColor(q.c, lerp(0.62, 1, last), lerp(0.88, 1, last), 1, min(1, 0.35 + k * 1.3))
            sprScale(q.c, long, (0.22 + 0.30 * k + 0.45 * last) * (1 + 0.22 * sin(S.t * 71)) / w)
            sprMove(q.c, q.x - (EFFECT.line.star or 0) * TEXEL * long, q.y, 0)              -- (its own small star lies under the glint)
        end
    end
    -- THE WHITE CUT: one thin white line from edge to edge. It shoots out to both sides in a moment, burns for `hold` seconds, then it closes in `after` seconds.
    -- len, thick: metres
    function K.white(x, y, len, thick, hold, after, ang)
        if not (fin(x) and fin(y)) then return end
        local q = big("wcut", hold + after)
        if q then q.x, q.y, q.len, q.thick, q.hold, q.flip, q.ang = x, y, len, thick, hold, S.face, ang or 0 end
    end
    function STEP.wcut(q, age)
        local E = EFFECT.wcut
        local long, al = lerp(0.20, 1, 1 - (1 - clamp(age / 0.10, 0, 1)) ^ 2.6), 1
        local thick = (1 + 1.2 * max(0, 1 - age / 0.10)) * (1 + 0.09 * sin(S.t * 83))
        if age > q.hold then local k = (age - q.hold) / (q.life - q.hold); thick, al = thick * (1 - 0.95 * k), 1 - k ^ 3 end
        sprColor(q.c, 1, 1, 1, al)
        sprScale(q.c, q.len * long / (E.long * TEXEL) * q.flip, q.thick * thick / (E.high * TEXEL))
        sprMove(q.c, q.x, q.y, q.ang)
    end
    -- A WHOLE BALL OF CUTS round (x, y), r metres in every direction: the two pictures of tools/draw_balls.py in turns, one behind him, one before him, and every time turned and
    -- mirrored another way. It is there at once and goes out within `life` seconds while it opens a little further. C: its colour (nil = white, as drawn); al: how strong; grow: how much
    -- further it opens (less than 0: it closes); front: how strong the ones before him are (less than 1: he can still be seen in there)
    local balls = 0
    function K.ball(x, y, r, life, C, al, grow, front)
        if not (fin(x) and fin(y) and fin(r)) then return end
        balls = balls + 1
        local before = balls % 2 == 1
        local q = big(before and "ball2" or "ball1", life)
        if q then q.x, q.y, q.r, q.C, q.a, q.flip, q.al, q.grow = x, y, r / (238 * TEXEL), C or PLAIN, rand(0, 360), (rand(0, 1) < 0.5) and -1 or 1, (al or 1) * (before and front or 1), grow or 0.07 end
    end
    function STEP.ball1(q, age)
        local k = age / q.life
        local s, C = q.r * (1 + q.grow * (k - 0.5)), S.negative or q.C
        sprColor(q.c, C[1], C[2], C[3], q.al * (1 - k * k))
        sprScale(q.c, s * q.flip, s)
        sprMove(q.c, q.x, q.y, q.a + 5 * k * q.flip)
    end
    STEP.ball2 = STEP.ball1
    function K.shardsAt(x, y, size, life, wait, col)        -- (col: all of them in this colour)
        if not (fin(x) and fin(y)) then return end
        local q = big("shards", life)
        if q then q.t0 = S.t + (wait or 0); q.x, q.y, q.size, q.a, q.spin, q.col = x, y, size, rand(0, 360), rand(-26, 26), col or false end
    end
    function STEP.shards(q, age)
        local k = age / q.life
        local s = q.size / (EFFECT.shards[1] * TEXEL) * lerp(0.4, 1.15, 1 - (1 - k) ^ 2.4)
        if q.col then sprColor(q.c, q.col[1], q.col[2], q.col[3], 1 - k ^ 2.6)
        elseif light(q.c, age, 1 - k ^ 2.6) then sprColor(q.c, lerp(1, 0.62, k), lerp(1, 0.80, k), 1, 1 - k ^ 2.6) end
        sprScale(q.c, s, s)
        sprMove(q.c, q.x, q.y - 0.3 * k * k, q.a + q.spin * k)
    end
    local function bigStep()
        local list = S.big
        local i, n = 1, seqLen(list)
        while i <= n do
            local q = list[i]
            local age = S.t - q.t0
            if age >= q.life then K.dropFx(list, i, n); n = n - 1
            else
                if age >= 0 then
                    (q.step or STEP[q.kind])(q, age)
                    if not q.shown then q.shown = true; sprShow(q.c) end
                end
                i = i + 1
            end
        end
    end
    -- THE DARKNESS: v = how much of NIGHT (0 = the light comes back); it never stays longer than `most` seconds. Only what lies in front of it keeps its
    -- light: he himself, his afterimages and his cuts. THE FLASH of a huge cut: the same picture, for two pictures of the game it is a pale blue instead (or gold)
    -- (col: "black" or "white" instead of dark blue: v is exactly how much of it; it comes in inT seconds, and goes in outT)
    local Nt = { v = 0, a = 0, till = -9, c = nil, f = 0, ft = -9, up = 0.16, down = 0.34, z = 1, lookT = -9 }
    local DARK, SCREEN = CONFIG.NIGHT_COLOR, { black = { 0, 0, 0 }, white = { 1, 1, 1 } }
    function K.night(v, most, col, inT, outT)
        Nt.v, Nt.till = col and v or v * CONFIG.NIGHT, S.t + (most or 2.5)
        if v > 0 then Nt.col, Nt.up, Nt.down = col, max(0.001, inT or (col and 0.03 or 0.16)), 0.34 end
        if outT then Nt.down = max(0.001, outT) end
    end
    function K.flash(v, gold) Nt.f, Nt.ft, Nt.gold = v * CONFIG.FLASH, S.t, gold end
    -- (the white cut has the same picture for something else: drawn out long and narrow it is the torn black edge of the cut. It says so in every picture of the game)
    function K.ink(x, y, sx, sy, al, turn) Nt.inkT, Nt.ix, Nt.iy, Nt.iw, Nt.ih, Nt.a, Nt.turn = S.t, x, y, sx, sy, al, turn or 0 end
    local function nightStep()
        if Nt.inkT == S.t then
            if not Nt.c then Nt.c = take("night"); if not Nt.c then return end end
            Nt.lookT, Nt.z = -9, 1
            K.fine(Nt.c, Nt.ix, Nt.iy, Nt.turn, Nt.iw, Nt.ih, 0.03, 0.03, 0.03, Nt.a)
            return
        end
        local want = (S.t < Nt.till) and Nt.v or 0
        if Nt.f > 0 and S.t - Nt.ft > 0.03 then Nt.f = 0 end
        if Nt.a < 0.01 and want <= 0 and Nt.f <= 0 then
            if Nt.c then give(Nt.c); Nt.c = nil end
            Nt.a = 0
            return
        end
        local s = S.dt / ((want > Nt.a) and Nt.up or Nt.down)
        Nt.a = Nt.a + clamp(want - Nt.a, -s, s)
        local D = Nt.col and SCREEN[Nt.col] or DARK
        if not Nt.c then Nt.c = take("night"); if not Nt.c then return end end
        -- it lies in the middle of what your camera shows, and it grows until it fills the screen, however far out you look (a few times a second it asks; the picture is solid 3.13 metres to
        -- each side and 1.56 up and down, times its size). Without a camera it lies round him
        local c = Nt.c
        if not c.vis or S.t >= Nt.lookT or S.t < Nt.lookT - 1 then
            Nt.lookT = S.t + ((S.cam and S.cam.on) and 0.03 or 0.12)
            local x, y, h = K.camSee()
            if not c.vis then Nt.z = CONFIG.NIGHT_SIZE end
            if x then Nt.z = max(Nt.z, (2.4 * h + 3) / 3.13, (h + 2) / 1.56) else x, y = S.A.x, S.A.y + 2.5 end
            sprScale(c, Nt.z, Nt.z)
            if not c.vis or abs(x - (c.px or 0)) > 1.2 or abs(y - (c.py or 0)) > 1.0 then sprMove(c, x, y, 0) end
        end
        if Nt.f > 0 and Nt.gold then sprColor(c, 1, 0.88, 0.56, max(Nt.a, Nt.f)) elseif Nt.f > 0 then sprColor(c, 0.80, 0.90, 1, max(Nt.a, Nt.f)) else sprColor(c, D[1], D[2], D[3], Nt.a) end
        sprShow(c)
    end
    -- THE TORN BARS of the glitch flicker over him; while he shoots away they are drawn out along his way
    local bars = nil
    function K.barsAt(p, n)
        if not bars then bars = take("bars"); if not bars then return end end
        local E = EFFECT.bars
        local w, h = rand(0.9, 1.5), rand(1.2, 1.7)
        if S.rush then w, h = rand(2.4, 3.8), rand(0.9, 1.4) elseif S.oneFrame == "run" then w, h = rand(1.7, 2.8), rand(0.7, 1.1) end
        sprScale(bars, ((n % 2 == 0) and 1 or -1) * w / (E[1] * TEXEL), ((n % 3 == 0) and -1 or 1) * h / (E[2] * TEXEL))
        sprMove(bars, S.A.x + rand(-0.14, 0.14) - (S.oneFrame == "run" and S.face * 0.2 or 0), S.A.y + (S.oneFrame == "run" and 0.6 or 0.86) + rand(-0.22, 0.22), 0)
        sprAlpha(bars, clamp(0.35 + 0.35 * p, 0, 0.9))
        sprShow(bars)
    end
    function K.barsOff() if bars then give(bars); bars = nil end end
    -- how a cut goes: quick at once, slower at its end
    function K.swing(q) return 1 - (1 - q) ^ 2.2 end
    -- every picture: all effects move on, and at a full run he leaves faint afterimages behind
    function K.effectsStep()
        local dt = S.dt
        K.hairsStep()
        nightStep(); bigStep(); copiesStep(); arcsStep(); linesStep()
        fxStep(S.sparks, dt, 0, -0.45, true, 1)                  -- (a glint flashes up and closes again)
        fxStep(S.drops, dt, 11, 0, true, 2, true)
        K.goreStep(dt)
        K.shakeStep()
        K.auraStep()
    end
    -- WHAT GOES WITH HIM. Walking: a pale blue shadow of himself follows him, always a moment late, and mist creeps along the ground where he went. Running, thin
    -- lines of light shoot past him (and with every push an afterimage stays behind and smoke is torn off the ground: see 19b)
    local MIST = { 0.62, 0.74, 1 }
    local Sh = { q = nil, x = nil, al = 0 }
    function K.auraStep()
        local Wl, f = S.walk, S.face
        local calm = not (S.act and S.act.kind ~= "sheathe") and not S.down and not S.hidden and not S.air
        local run, v = Wl.q or 0, abs(S.vx or 0)
        -- his shadow: the picture in which he stands. It is taken back whenever something else needs that picture
        local G = CONFIG.WALK_SHADOW
        local want = (calm and v > 0.3 and run < 0.3 and abs(S.fs) > 0.9 and S.phase ~= 2) and G[2] or 0
        local q = Sh.q
        if q and (q.kind ~= "c_stand" or not q.shadow or q.t0 ~= Sh.t0) then q = nil; Sh.q = nil; Sh.al = 0 end
        Sh.al = Sh.al + clamp(want - Sh.al, -S.dt * ((run > 0.3) and 1.6 or 0.7), S.dt * 0.35)
        if not q and Sh.al > 0.02 and want > 0 and seqLen(S.pool.c_stand) > 0 then
            q = K.copyAt("c_stand", S.A.x, S.A.y, f, 9999, 0.02, 0, 0, 0, MIST)
            if q then q.shadow = true; Sh.q, Sh.t0, Sh.x = q, q.t0, S.A.x end
        end
        if q then
            if run < 0.3 then Sh.x = Sh.x + (S.A.x - f * G[1] - Sh.x) * perTick(0.045 * max(1, v), S.dt) end      -- (the quicker he goes, the quicker it follows; when he runs off it stays behind)
            q.x, q.y, q.a0 = Sh.x, S.A.y, Sh.al * (0.85 + 0.15 * sin(S.t * 2.3))
            sprMove(q.c, q.x + q.ox, q.y + q.oy, 0)
            if S.pic % 3 == 0 then sprColor(q.c, MIST[1], MIST[2], MIST[3], q.a0) end
            if Sh.al < 0.02 or q.dir ~= f or not calm then q.life = 0; Sh.q, Sh.al = nil, 0 end
        end
        if v < 0.3 or not calm then S.stepH = nil; return end
        -- mist round his feet as he walks
        if run < 0.4 and Wl.w > 0.5 and S.t > (S.mistT or 0) then
            S.mistT = S.t + rand(0.55, 0.8)
            K.smoke(S.A.x - f * rand(0.05, 0.5), S.A.y + 0.10, rand(1.5, 2.1), 1.5, f * v * 0.45, MIST, CONFIG.WALK_MIST, 0.42, 0.10)
        end
        if run > 0.6 and v > CONFIG.RUN_COPIES[1] and S.t > (S.lineT or 0) then
            S.lineT = S.t + CONFIG.RUN_LINES
            K.cutLine(S.A.x - f * rand(-0.2, 1.4), S.A.y + rand(0.2, 1.4), 0, rand(1.6, 3.0), 0.14, 0, 0.16)
        end
        -- his steps
        if Wl.w > 0.5 and run < 0.5 then
            local h = frac(Wl.ph * 2 + 0.06)                -- (it starts again whenever a foot comes down)
            if h < (S.stepH or 0) and S.t - (S.stepT or -9) > 0.13 then S.stepT = S.t; playCues(CONFIG.CUE_STEP) end
            S.stepH = h
        end
    end
end

---------------------------------------------------------------------
-- 19b. THE STILL FRAMES: his run and a hit are one single picture each (run, hurt; tools/bake_frame.py put them together out of his own pieces). All his pieces and his clothes are
--      hidden meanwhile, only his head (with or without the cloth before his face) and the blood on his clothes are laid on the picture: so one picture is right in both forms.
--      What moves is the picture. RUN: two weights hang on him as on springs, one in front, one behind, and the picture always reaches from the one to the other. A push throws the
--      front one ahead while the rear one stays back, a moment later the rear one shoots after it. When he starts the rear one is left behind, when he stops it runs into the front
--      one. It only gets longer and shorter, its height stays (RUN_SQUASH), and his head is stretched half as much as his body. HURT: the hit throws it back, tilts and squashes it, and it springs back
---------------------------------------------------------------------
do
    local Z = { c = false, x = 0, y = 0, co = 1, si = 0, tilt = 0, wide = 1, high = 1, f = 1, fs = 1, nu = 0, hs = 1 }      -- how the frame stands just now
    K.frame = Z
    -- a point of the frame (pixels of your picture, from the point on the floor under his hips; + = to his front, up) in the world
    function K.onFrame(u, v)
        local px, py = u * PXM * Z.wide, v * PXM * Z.high
        return S.A.x + (Z.x + Z.f * (px * Z.co - py * Z.si)) * Z.fs, S.A.y + Z.y + px * Z.si + py * Z.co
    end
    function K.onHead(u, v) return K.onFrame(Z.nu + (u - Z.nu) * Z.hs, v) end                -- (the same for a point of his face)
    local function off()
        if Z.c then give(Z.c); Z.c = false end
        S.oneFrame = false
        if S.headTint then S.headTint = false; S.tint.k = -1 end                             -- (his head gets its own colour back)
    end
    -- draws it. x, y = how far the point on the floor is from where he stands (metres); tilt = its front goes up so far (degrees); wide, high = stretched so much; f = which way he looks
    local function place(kind, x, y, tilt, wide, high, f, col)
        if S.oneFrame ~= kind then
            if Z.c then give(Z.c) end
            Z.c = take(kind) or false
            S.oneFrame = Z.c and kind or false              -- (its picture is missing: his jointed body does it)
        end
        if not Z.c then return end
        local E, m = EFFECT[kind], EFFECT[kind].px
        Z.x, Z.y, Z.tilt, Z.co, Z.si, Z.wide, Z.high, Z.f, Z.fs = x, y, tilt, cos(tilt * D2R), sin(tilt * D2R), wide, high, f, max(0.05, abs(S.fs))
        local X, Y = K.onFrame((E[1] / 2 - E.at[1]) * m, (E.at[2] - E[2] / 2) * m)
        local M, sh = m * PXM / TEXEL, clamp(S.shade or 1, 0, 1)
        K.fine(Z.c, X, Y, tilt * f, M * f * wide * Z.fs, M * high, col[1] * sh, col[2] * sh, col[3] * sh, 1)
        -- his head, and where it is now (the cloth of his face hangs from it, and it is what a bullet can hit); his eye: there the red line begins (K.trailStep)
        X, Y = K.onFrame(E.neck[1], E.neck[2])
        Z.nu, Z.hs = E.neck[1], (kind == "run" and wide > 1) and (0.5 + 0.5 * wide) / wide or 1
        K.headOn(X, Y, tilt - E.neck[3], wide * Z.hs * Z.fs, high, f, col[1] * sh, col[2] * sh, col[3] * sh)
        J.nx, J.ny, J.headA = (X - S.A.x) / Z.fs * f / PXM, (Y - S.A.y) / PXM, E.neck[3] - tilt
        S.eyeX, S.eyeY = K.onHead(E.eye[1], E.eye[2]); S.eyeT = S.t
    end
    local WHITE1, BLUE1, BLUE2 = { 1, 1, 1 }, { 0.64, 0.96, 1 }, { 0.84, 0.86, 1 }            -- (in a glitch he flickers bluish; red would look as if he was hurt)
    local JUMPY = { WHITE1, BLUE1, BLUE2 }
    -- RUN
    local E = EFFECT.run
    local REAR, FRONT = E.at[1] * E.px * PXM, (E[1] - E.at[1]) * E.px * PXM                  -- so far it reaches behind his hips and before them (metres)
    local W1, Z1, W2, Z2 = 25, 0.42, 17, 0.36               -- the two springs: how quick, how soon they are still
    local F = { a = 0, va = 0, b = 0, vb = 0, h = 0, vh = 0, v = 0, f = 1, k = 1, next = 0, late = false, hard = 1, air = 0, on = false }
    -- one push; hard: how hard
    local function push(f, hard)
        F.va, F.vb = F.va + f * 8.5 * hard, F.vb - f * 4.2 * hard
        F.late, F.hard, F.next = S.t + 0.10, hard, S.t + CONFIG.RUN_PUSH / S.F.pace
        F.vh = sqrt(18 * CONFIG.RUN_HOP * hard)
        playCues(CONFIG.CUE_RUN)
        K.smoke(S.A.x - f * 0.85, S.A.y + 0.20, 1.5, 0.45, -f * 1.2, nil, 0.55, 0.7)
        local C = CONFIG.RUN_COPIES
        if abs(S.vx or 0) > C[1] and abs(S.fs) > 0.9 then K.copyAt("c_run", S.A.x, S.A.y, f, C[2], C[3], 0, 0, 0, nil, F.k, F.k ^ -CONFIG.RUN_SQUASH) end
    end
    -- HURT: three springs: how far it is thrown aside (x), tilted (t) and squashed (k)
    local H = { t0 = -9, x = 0, vx = 0, t = 0, vt = 0, k = 0, vk = 0 }
    local function hit(f, dt)
        local G, q = CONFIG.HURT_STRETCH, S.t - S.painT
        if H.t0 ~= S.painT then
            H.t0 = S.painT
            H.x, H.t, H.k = -f * S.painSide * 0.05 * G, S.painSide * 2.5 * G, 0.10 * G       -- (it is thrown back at once: the very first picture is already that of a blow)
            H.vx, H.vt, H.vk = -f * S.painSide * 1.9 * G, S.painSide * 120 * G, 2.6 * G
            if S.sword or S.act then
                if S.act then K.endAct() end
                K.swordOut(false)
            end
        end
        local n = dt > 0.02 and math.ceil(dt / 0.02) or 1
        local s = dt / n
        for _ = 1, n do
            H.vx = H.vx - (400 * H.x + 18 * H.vx) * s; H.x = H.x + H.vx * s
            H.vt = H.vt - (400 * H.t + 17 * H.vt) * s; H.t = H.t + H.vt * s
            H.vk = H.vk - (900 * H.k + 20 * H.vk) * s; H.k = H.k + H.vk * s
        end
        local shake = (q < 0.10) and ((S.pic % 2 == 0) and 1 or -1) * 0.030 * G * (1 - q / 0.10) or 0
        local wide = clamp(1 + H.k, 0.7, 1.4)
        local red = clamp(1 - (S.t - S.hurtT) / CONFIG.HURT_FLASH, 0, 1)
        place("hurt", H.x + shake, 0, H.t + 1.5 * min(1, q / CONFIG.HURT_TIME), wide, wide ^ -0.6, f, red > 0 and CONFIG.HURT_RED or S.tear.on and JUMPY[S.gz.n % 3 + 1] or WHITE1)
    end
    function K.frameStep()
        local dt, A, v = S.dt, S.act, S.vx or 0
        local want, f = S.wantVx or 0, (S.fs < 0) and -1 or 1
        F.air = S.air and F.air + dt or 0
        -- (what he does, a dash or an attack, always comes before both of them)
        local free = not (A and A.kind ~= "sheathe") and not (S.down or S.hidden or S.rush or S.spin) and (S.body or 1) > 0.99
        local hurts = free and CONFIG.HURT_FRAME and not S.painIn and S.t - S.painT < CONFIG.HURT_TIME
        -- is he the picture just now? Not while he does something else, is hurt, jumps or falls; and before he is it for the first time he has to lean into it
        local runs = free and CONFIG.RUN_FRAME and S.t - S.painT > CONFIG.HURT_TIME and F.air < 0.14
        if runs then
            if F.on then runs = abs(v) > CONFIG.RUN_FROM or abs(want) > 4
            else runs = abs(v) > CONFIG.RUN_FROM and abs(want) > 4 and v * want > 0 and not S.air and (P.lean or 0) > 0.3 * CONFIG.RUN_POSE.lean end
        end
        if not runs then
            F.a, F.va, F.b, F.vb, F.h, F.vh, F.v, F.late, F.k, F.on = 0, 0, 0, 0, 0, 0, v, false, 1, false
            if hurts then hit(f, dt) elseif Z.c or S.oneFrame then off() end
            return
        end
        if f ~= F.f then F.f = f; F.a, F.va, F.b, F.vb = F.b, F.vb, F.a, F.va end           -- (he turned round: his front is his rear now)
        if not F.on then
            F.on, F.v = true, v
            if S.sword or A then                            -- (the drawn sword is back in the scabbard in the same moment)
                if A then K.endAct() end
                K.swordOut(false); playCues(CONFIG.CUE_SHEATHE)
            end
            push(f, 1.7)
        end
        -- the two weights: what is behind lags when he gets quicker, and runs on when he gets slower
        local dv = clamp(v - F.v, -4, 4); F.v = v
        if dv * f > 0 then F.vb = F.vb - 0.50 * dv else F.vb, F.va = F.vb - 0.55 * dv, F.va - 0.10 * dv end
        if F.late and S.t >= F.late then F.late = false; F.vb = F.vb + f * 6.6 * F.hard end
        if S.t >= F.next and abs(v) > 5 and v * f > 0 then push(f, rand(0.9, 1.15)) end
        local n = dt > 0.02 and math.ceil(dt / 0.02) or 1
        local s = dt / n
        for _ = 1, n do
            F.va = F.va - (W1 * W1 * F.a + 2 * Z1 * W1 * F.va) * s; F.a = F.a + F.va * s
            F.vb = F.vb - (W2 * W2 * F.b + 2 * Z2 * W2 * F.vb) * s; F.b = F.b + F.vb * s
        end
        F.vh = F.vh - 9 * dt; F.h = F.h + F.vh * dt
        if F.h < 0 then F.h, F.vh = 0, 0 end
        local G = CONFIG.RUN_STRETCH
        -- how long, how high, how far tilted. (He is drawn out much more than he is pushed together: short at the same height he would only look thin)
        local k = 1 + G * f * (F.a - F.b) / (REAR + FRONT)
        k = (k > 1) and min(k, 1.75) or max(0.80, 1 - 0.55 * (1 - k))
        local high = k ^ -CONFIG.RUN_SQUASH
        F.k = k
        local tilt = clamp(12 * G * f * F.a, -3.5, 5) * min(1, CONFIG.RUN_SQUASH / 0.6)
        local x0, col = G * F.b + f * REAR * (k - 1), WHITE1                                 -- (the point on the floor under his hips)
        if S.tear.on then col = JUMPY[S.gz.n % 3 + 1]; x0 = x0 + ((S.gz.n % 2 == 0) and 1 or -1) * 1.1 * CONFIG.GLITCH_SHIFT * PXM * S.gz.p end      -- (the glitch: all of him jumps)
        if S.t - S.hurtT < CONFIG.HURT_FLASH then col = CONFIG.HURT_RED end
        place("run", x0, F.h + max(0, tilt) * D2R * REAR * k, tilt, k, high, f, col)         -- (tilted back, his rear foot stays on the ground)
    end
end

---------------------------------------------------------------------
-- 20. MOVING: his block gets the speed; and how he is somewhere else in a moment
---------------------------------------------------------------------
-- his block is at x1 at once; he is drawn on his way there, for T seconds. If there is no ground, he is put back later
function K.rushTo(x1, T, wind)
    local Wk = S.walker
    if not (Wk and S.A.x and fin(x1)) then return false end
    local x0 = S.A.x
    local B, D = S.back, S.rushR
    if not B then B = {}; S.back = B; D = {}; S.rushR = D end
    if not B.t then B.x, B.y = Wk.x, Wk.y end               -- (several in a row: back to the first one's start)
    B.t = S.t
    BUD.n = BUD.n + 1
    ecall(Wk.e, "setPosition", x1, Wk.y + 0.03)
    setVel(Wk.e, 0, 0)
    Wk.x, Wk.vx, Wk.vy, Wk.lastX = x1, 0, 0, nil
    D.t0, D.T, D.x0, D.x1, D.dir, D.wind = S.t, T, x0, x1, (x1 >= x0) and 1 or -1, wind or 9
    S.rush = D
    S.goal = { x = x1, dir = D.dir, t = S.t, again = 0 }
    S.ramT = S.t + 0.2                                      -- (what he runs into now is his own doing)
    S.usedT = S.t
    return true
end
-- never to end inside a big thing: past it
function K.freeSpot(x1, dir)
    for _ = 1, 3 do
        local free = true
        for _, O in pairs(S.life.objs) do
            if O.x and not O.gone and O.r > 0.4 and abs(O.y - S.A.y - 0.6) < O.r + 0.6 and abs(O.x - x1) < O.r + 0.35 then
                x1 = O.x + dir * (O.r + 0.4); free = false
            end
        end
        if free then break end
    end
    return x1
end
-- after such a jump: is his block really there? (If the game did not do it, he is told once more, then he shoots there.) Is there ground?
local function rushCheck()
    local Go, Wk, B = S.goal, S.walker, S.back
    if Go and Wk then
        local left = (Go.x - Wk.x) * Go.dir
        if left < 1.0 or S.down or S.t - Go.t > 0.6 then S.goal = nil
        elseif S.t - Go.t > 0.07 + 0.06 * Go.again then
            Go.again = Go.again + 1
            if Go.again == 1 then BUD.n = BUD.n + 1; ecall(Wk.e, "setPosition", Go.x, Wk.y + 0.03); Wk.x = Go.x
            else setVel(Wk.e, Go.dir * 50, 0); return true end
        end
    end
    if B and B.t then
        if S.t - B.t > 3 then B.t = nil
        elseif Wk and Wk.y < B.y - CONFIG.DASH_DROP then
            BUD.n = BUD.n + 1
            ecall(Wk.e, "setPosition", B.x, B.y + 0.1); setVel(Wk.e, 0, 0)
            Wk.x, Wk.y, Wk.vx, Wk.vy = B.x, B.y, 0, 0
            B.t = nil
            K.copyAt("c_stand", S.A.x, S.A.y, S.face, CONFIG.FADE)
            log("[Yoru] there was no ground: he is back where he was")
        end
    end
    return false
end
function K.moveStep()
    local A, Wk = S.act, S.walker
    if not Wk then return end
    local want = S.wantVx or 0
    if S.down or S.hidden or (A and A.still) then want = 0 end
    if A and A.drive and not S.down then want = A.drive end
    -- A HIT THAT HURTS STOPS HIM on the spot: he does not walk on, and nothing pushes him along (what he is doing with his sword goes on, and he can dash away)
    local stopped = S.t - S.stopT < CONFIG.HURT_STOP and not S.down and not (A and A.kind ~= "sheathe")
    if stopped then want = 0 end
    if not rushCheck() then
        if stopped then if abs(Wk.vx) > 0.03 then setVel(Wk.e, 0, Wk.vy); Wk.vx = 0 end
        else K.walkerDrive(want) end
    end
    -- (he flickers when he starts to run, stops or turns round)
    local go = (abs(want) > 4 and not A) and ((want > 0) and 1 or -1) or 0
    if go ~= (S.goes or 0) and not A then
        if not S.auto or go ~= 0 then K.glitch(0.5) end
        if go ~= 0 then playCues(CONFIG.CUE_GLITCH) end
    end
    if not A then S.goes = go end
    if S.wantFace and S.wantFace ~= S.face and not S.down and not (A and A.faces) and S.t - S.turnT > 0.12 then S.face, S.turnT = S.wantFace, S.t end
    -- coming down from a jump: a thud, dust, his knees give a little
    if S.wasAir and not S.air and (S.fallV or 0) < -3 then
        S.landT = S.t
        playCues(CONFIG.CUE_LAND); K.dustAt(S.A.x, S.A.y, 2, 1.0); K.glitch(0.4)
    end
    if S.air then S.fallV = min(S.fallV or 0, Wk.vy) else S.fallV = 0 end
    S.wasAir = S.air
end
function K.jump()
    local Wk = S.walker
    if not Wk or S.down or S.hidden or S.t - S.jumpT < CONFIG.JUMP_COOLDOWN or (Wk.vy or 0) > 1.0 or (Wk.vy or 0) < -2.5 then return end
    if S.act and S.act.still then return end
    S.jumpT = S.t
    setVel(Wk.e, Wk.vx, CONFIG.JUMP_SPEED); Wk.vy = CONFIG.JUMP_SPEED
    K.dustAt(S.A.x, S.A.y, 1, 0.8); playCues(CONFIG.CUE_JUMP); K.glitch(0.5)
end

---------------------------------------------------------------------
-- 21. WHO STANDS STILL: a living he holds is frozen (its trunk and its head: its arms and legs hang from them), until he lets go. It is always let
--     go: after its time, when he falls, and when the save is taken away
---------------------------------------------------------------------
do
    local NAME = "yoru_frozen"                              -- (every chip can read this list: if his own chip starts again, it lets them go)
    local function book() if type(shared) ~= "table" then return nil end; if type(shared[NAME]) ~= "table" then shared[NAME] = {} end; return shared[NAME] end
    local function iceOne(H, p)
        if not p or not p._id then return end
        for i = 1, H.n do if H[i] == p then return end end
        H.n = H.n + 1; H[H.n] = p
        BUD.n = BUD.n + 1
        ecall(p, "freeze", 1)
        local ok, b = pcall(book)
        if ok and b then b[p._id] = true end
    end
    function K.hold(R, time)
        local H = S.held[R.rid]
        if H then H.till = S.t + time; return end
        H = { R = R, n = 0, till = S.t + time }
        S.held[R.rid] = H
        S.trance[R.rid] = true
        R.mineT = S.t
        local T3 = K.trunk3(R)
        for i = 1, seqLen(T3) do iceOne(H, T3[i]) end
        iceOne(H, K.headOf(R))
        if R.x then H.x, H.y = R.x, R.y end
    end
    function K.letGo(R)
        local H = S.held[R.rid]
        if not H then return end
        S.held[R.rid], S.trance[R.rid] = nil, nil
        R.mineT = S.t
        local ok, b = pcall(book)
        for i = 1, H.n do
            BUD.n = BUD.n + 1
            ecall(H[i], "freeze", 0)
            if ok and b then b[H[i]._id] = nil end
        end
    end
    function K.letAllGo()
        for _, H in pairs(S.held) do K.letGo(H.R) end
    end
    local first = true
    function K.heldStep()
        if first then
            -- somebody was still frozen when the chip was started again
            first = false
            local ok, b = pcall(book)
            if ok and b then
                for id in pairs(b) do local e = ent(id); if e and isValid(e) then ecall(e, "freeze", 0) end; b[id] = nil end
            end
        end
        for _, H in pairs(S.held) do
            if S.t > H.till or H.R.gone then K.letGo(H.R); break end
        end
    end
end

---------------------------------------------------------------------
-- 22. WHAT HIS SWORD DOES TO SOMEBODY
---------------------------------------------------------------------
-- WHO WAS HIT IS THROWN: right away, or, when the hit is so hard that everything stands still for a moment (the hit stop), as soon as that moment is over
local THROWN = { n = 0 }
local function throw(R, vx, vy)
    local n = THROWN.n + 1
    local q = THROWN[n]
    if not q then q = {}; THROWN[n] = q end
    q.R, q.vx, q.vy, THROWN.n = R, vx, vy, n
end
function K.throwStep()
    if THROWN.n == 0 then return end
    for i = 1, THROWN.n do
        local q = THROWN[i]
        if q.R and not q.R.gone then K.letGo(q.R); pushBody(q.R, q.vx, q.vy) end
        q.R = nil
    end
    THROWN.n = 0
end
-- THE HIT STOP: he and those he has just hit stand still like a picture for so long (HIT_STOP in the settings: how much of it)
function K.hitStop(time)
    time = time * CONFIG.HIT_STOP
    if time < 0.01 then return end
    S.stop = max(S.stop or 0, time)
    for i = 1, THROWN.n do local R = THROWN[i].R; if R and not R.gone then K.hold(R, 0.6) end end
    local Wk = S.walker
    if Wk then setVel(Wk.e, 0, S.air and Wk.vy or 0) end
end
-- it goes through a living at (x, y). ang = the way the blade moves (0 = to the right, 90 = up); push = { along dir, up }; heavy: more blood, and all of
-- the damage counts; saber: one of the game's own blades is driven through it (real wounds, and the game's own sound of it)
function K.cutLiving(R, x, y, dir, dmg, ang, push, heavy, saber)
    if not R or R.gone then return end
    x, y = x or R.x, y or R.y
    if not x then return end
    local mx, my = cos(ang * D2R), sin(ang * D2R)
    K.hurtBody(R, dmg * S.F.dmg, not heavy)
    if push then throw(R, dir * push[1], push[2]) end
    K.bleed(x, y, heavy and 2 or 1, (mx >= 0) and 1 or -1, heavy and 1.6 or 0.8)
    K.gore(x, y, heavy and rand(1.1, 1.25) or rand(0.95, 1.1), ang)
    if heavy then K.gore(x, y, rand(0.9, 1.0), ang + ((mx >= 0) and -1 or 1) * rand(24, 40), 0.07) end
    K.sparkAt(x + rand(-0.08, 0.08), y + rand(-0.15, 0.2), heavy and rand(1.5, 1.9) or rand(0.9, 1.15))
    if saber then K.bladeFire(x - mx, y - my, x, y, true, heavy and CONFIG.BLADE or CONFIG.BLADE_LIGHT) end
    S.n.cuts = S.n.cuts + 1
end
function K.cutThing(O, dir, dmg, push)
    if not O or O.gone or not O.x then return end
    K.hurtObj(O, dmg * S.F.dmg)
    if push then K.pushObj(O, dir * push[1] * 0.8, push[2]) end        -- (the first cuts of a SLASH do not push)
    K.sparkAt(O.x, O.y, 0.9)
end
-- the tip of his sword ploughs through the ground
function K.scrape(x, dir, size)
    K.sparkAt(x, S.A.y + 0.05, 0.55 * size)
    K.smoke(x + dir * 0.25, S.A.y + 0.24 * size, 1.5 * size, 0.55, dir * 2.4, { 0.80, 0.80, 0.86 }, 0.8)
end
-- everybody and everything between x0 and x1 at his height, in the order in which he comes past them (a list that is used again)
local LANE = { n = 0, things = {}, nt = 0 }
function K.lane(x0, x1, most)
    local dir = (x1 >= x0) and 1 or -1
    local hits, n = bodiesIn((x0 + x1) / 2, S.A.y + 1, abs(x1 - x0) / 2 - 0.3, 0.7, 12)
    n = min(n, most)
    for i = 1, n do LANE[i] = hits[i].R; LANE[i].laneK = dir * hits[i].x end
    for i = seqLen(LANE), n + 1, -1 do LANE[i] = nil end
    safeSort(LANE, "laneK")
    LANE.n = n
    local objs, no = objsIn((x0 + x1) / 2, S.A.y + 0.8, abs(x1 - x0) / 2, 0.8, 4)
    for i = 1, no do LANE.things[i] = objs[i] end
    LANE.nt = no
    return n
end
-- his sword in front of him now: everybody it reaches is cut
function K.frontCut(x, y, dir, reach, dmg, ang, push, heavy, saber)
    reach = reach * S.F.reach
    local hits, n = bodiesIn(x + dir * reach * 0.5, y + 1.0, reach * 0.5, 0.95, 6)
    local fired = 0
    for i = 1, n do
        local h = hits[i]
        K.cutLiving(h.R, h.x, h.y, dir, dmg, ang + rand(-8, 8), push, heavy, saber and fired < (heavy and 3 or 2))
        fired = fired + 1
    end
    local objs, no = objsIn(x + dir * reach * 0.5, y + 0.8, reach * 0.5, 0.9, 3)
    for i = 1, no do K.cutThing(objs[i], dir, dmg, push) end
    if n + no > 0 then playCues(CONFIG.CUE_BITE) end
    return n + no
end

---------------------------------------------------------------------
-- 23. THE SWORD IN HIS HANDS: out of the scabbard, back into it
---------------------------------------------------------------------
-- the scabbard is pulled back while the long blade goes in or out (his far hand holds it): S.pull pixels
local PULL = 36
local BLADE0 = 0.27                                         -- so far the blade is in already when he can reach the handle
-- his near hand on the handle of the sword that is `slide` in the scabbard (0 = only its tip .. 1 = all of it); k = how far his hand is there
function K.handOnHilt(slide, k)
    if not J.gx then return end
    local out = BLADE_LEN * (1 - slide)
    local s, h = J.sheathA * D2R, J.hiltA * D2R
    local hx, hy = J.gx - sin(s) * out + sin(h) * CONFIG.GRIP, J.gy + cos(s) * out - cos(h) * CONFIG.GRIP
    local b, r = boneAngle(J.sx, J.sy, hx, hy), sqrt((hx - J.sx) ^ 2 + (hy - J.sy) ^ 2)
    if b < -90 then b = b + 360 end
    T.a1, T.r1, T.gk = lerp(T.a1, b, k), lerp(T.r1, r, k), max(T.gk, k)
end
-- how he stands ready to fight: near foot f1, far foot f2 (pixels from under his hips), so much lower, leaning so far
local function stance(f1, f2, drop, lean, k)
    k = k or 1
    T.st = k
    T.f1x, T.f1y, T.f1p, T.f2x, T.f2y, T.f2p = f1, 0, 0, f2, 0, (f2 < -44) and -14 or 0
    T.drop, T.lean = lerp(T.drop, drop, k), lerp(T.lean, lean, k)
end
K.stance = stance
-- SHEATHING: q = 0..1 of it. First the blade turns down and back to the mouth of the scabbard, then it slides in. true: it has clicked
function K.sheathe(q, turn)
    local k = clamp(q / turn, 0, 1)
    if q < turn then
        S.pull = PULL * easeIO(k)
        T.b = lerp(T.b, J.sheathA or -50, easeIO(k))
        K.handOnHilt(BLADE0, easeIO(k))
        K.handToSheath(easeIO(k))
        T.quick = 1.5
        return false
    end
    if S.sword then S.sword = false; K.swordOrder(true) end
    k = (q - turn) / (1 - turn)
    S.slide = min(1, lerp(BLADE0, 1, k))
    S.pull = PULL * (1 - clamp(k, 0, 1))
    K.handOnHilt(S.slide, 1); K.handToSheath(1)
    T.snap = true
    if q >= 1 then S.slide, S.pull = nil, 0; return true end
    return false
end
function K.endAct()
    local A = S.act
    S.act = nil
    if A and (A.kind == "draw" or A.kind == "storm") then K.night(0) end
    if A and A.kind == "storm" then K.stormOff() end
    if A and A.kind == "sit" then K.sitOff() end
    if A and A.kind == "wake" then S.stuck = nil end
    if A and A.kind == "rampage" then K.night(0); K.rampageOff() end
    if A and A.kind == "white" then K.whiteOff(A) end
    if A and A.kind == "last" then K.lastOff(A) end
    S.pull, S.long, S.slide = 0, 0, nil
    if A and (A.kind == "storm" or A.kind == "white") and not S.down then S.hidden = false end
    if A then S.usedT = S.t end
end
-- when he has not used it for a while he puts it away, also while he walks (anything else he does interrupts that)
function K.startSheathe()
    S.act = { kind = "sheathe", t0 = S.t, free = true }
    playCues(CONFIG.CUE_SLIDE)
end
local function sheatheStep(A)
    if K.sheathe((S.t - A.t0) / 0.62, 0.45) then
        playCues(CONFIG.CUE_SHEATHE)
        if J.gx then local x, y = K.W(J.gx, J.gy); K.sparkAt(x, y, 0.6) end
        K.glitch(0.35)
        K.endAct()
    end
end

---------------------------------------------------------------------
-- 24. SLASH: three wide, loose cuts with one hand: up out of the scabbard while the tip ploughs through the ground, down from far behind his head, and a
--     third one for which he spins round once with his arm stretched out. Every cut: he winds up, the blade is through in three pictures, everything stands
--     still for a moment if it hit somebody, then his arm swings out. A moment after each one an afterimage does it again. In his second phase there are
--     five of them (P2.SLASHES says which one comes when), and in the middle of it he is suddenly on the other side
---------------------------------------------------------------------
-- HOW A SWING GOES: it starts slowly, tears through the middle, and the blade comes a little behind the arm, like a whip
local function whip(c, late)
    c = clamp((c - late) / (1 - late), 0, 1)
    return lerp(c * c * (3 - 2 * c), 1 - (1 - c) ^ 2.2, 0.35)
end
-- one swing D at the moment c (0..1 of the cut itself), then at the moment o (0..1 of its swinging out). Every value: before, at the end of the cut, swung out
local function swingPose(D, c, o)
    local e, l = whip(c, 0), whip(c, 0.10)
    local z = 1 - (1 - clamp(o, 0, 1)) ^ 2.6
    local function at(v, k) return lerp(lerp(v[1], v[2], k), v[3], z) end
    T.a1, T.r1, T.b = at(D.a, e), at(D.r, min(1, e * 1.5)), at(D.b, l)
    T.a2, T.r2, T.gs, T.gk = at(D.a2, e), 60, 0, 1
    K.stance(D.f1, D.f2, at(D.drop, e), at(D.lean, e))
    T.head = -0.35 * T.lean                                 -- (he keeps looking at what he cuts)
    T.snap, T.quick = true, 2.2
    S.long = CONFIG.SWING_LONG * sin(pi * clamp(c, 0, 1)) * (o > 0 and 0 or 1)
end
do
    -- for each cut: seconds to wind up, to cut, to swing out; the blade's angle b, his arm's angle a at the shoulder and how far from it his hand is (r), his lean,
    -- how low he is, his far arm a2 (each: before, at the end of the cut, swung out); his feet; the size of the shine
    local CUTS = {
        { ready = 0.085, cut = 0.055, out = 0.14, b = { -46, 190, 214 }, a = { 16, 132, 158 }, r = { 46, 69, 67 }, lean = { 22, -5, -9 }, drop = { 24, 6, 3 }, a2 = { -20, -58, -66 },
          f1 = 30, f2 = -40, step = 7, size = 1.36, stop = 0.05, cue = "CUE_CUT1", copy = "c_cutA" },
        { ready = 0.10, cut = 0.055, out = 0.15, b = { 246, 58, 44 }, a = { 186, 40, 20 }, r = { 56, 68, 66 }, lean = { -12, 25, 28 }, drop = { 1, 23, 26 }, a2 = { 34, -62, -72 },
          f1 = 42, f2 = -44, step = 8, size = 1.42, stop = 0.055, cue = "CUE_CUT2", copy = "c_cutB" },
        { ready = 0.13, cut = 0.075, out = 0.24, b = { -104, 94, 132 }, a = { -72, 88, 104 }, r = { 60, 70, 68 }, lean = { 24, 14, 9 }, drop = { 24, 24, 20 }, a2 = { 46, -78, -70 },
          f1 = 50, f2 = -52, step = 12, size = 1.60, stop = 0.10, cue = "CUE_CUT3", copy = "c_dash" },
    }
    local HOLD = 0.10                                       -- after the last cut he stays in its pose for so long; then he lets the sword fall
    -- the looks of each kind of cut take turns (see SLASH_LOOK), and those of the afterimages too
    local LOOK, looks, echoes = CONFIG.SLASH_LOOK, { 0, 0, 0, 0, 0 }, -1
    local function look(c)
        local n = LOOK and LOOK[c] and seqLen(LOOK[c]) or 0
        if n == 0 then return nil end
        looks[c] = looks[c] + 1
        return LOOK[c][(looks[c] - 1) % n + 1]
    end
    -- R: the living to cut (or nobody: he cuts the air). one: only the first cut (his answer after a dodge)
    function K.startSlash(R, one)
        -- (i = the how manieth it is, c = which of the three cuts)
        local Q = (S.phase == 2 and not one) and CONFIG.P2.SLASHES or nil
        local A = { kind = "slash", t0 = S.t, c0 = S.t, i = 1, c = Q and Q[1] or 1, seq = Q, last = one and 1 or Q and seqLen(Q) or 3, still = true, faces = true, R = R }
        if R and R.x then
            local dx = R.x - S.A.x
            local d, dir = abs(dx), (dx >= 0) and 1 or -1
            K.turnNow(dir)
            if d > CONFIG.SLASH_NEAR + 0.45 and d <= CONFIG.SLASH_SEEK + 0.5 then
                -- a few metres away: in a moment he is in front of it
                K.copyAt("c_stand", S.A.x, S.A.y, dir, CONFIG.FADE, CONFIG.COPY_ALPHA)
                K.copyAt("c_dash", lerp(S.A.x, R.x, 0.45), S.A.y, dir, CONFIG.FADE * 0.7, 0.55)
                K.rushTo(R.x - dir * (CONFIG.SLASH_NEAR + 0.30), 0.07)
                K.glitch(0.7)
                playCues(CONFIG.CUE_BLINK)
                A.c0 = S.t + 0.02
            end
        end
        S.act = A
        log("[Yoru] slash" .. ((R and R.x) and "" or ": nobody near, he cuts the air"))
    end
    -- the afterimages that do the cuts again
    function K.echoStep()
        local E = S.echo
        for i = 1, 3 do
            local q = E and E[i]
            if q and q.on and S.t >= q.t then
                q.on = false
                local D = CUTS[q.cut]
                K.copyAt(D.copy, q.x, q.y, q.dir, 0.36, CONFIG.COPY_ALPHA)
                -- (after the last cut he has stepped forward: the afterimage's cut would go through his own head, so it has none)
                if q.cut < 3 then
                    local E = CONFIG.SLASH_ECHO_LOOK
                    local n = E and seqLen(E) or 0
                    echoes = echoes + 1
                    if n > 0 then K.echoCut(E[echoes % n + 1], q.x + q.dir * CONFIG.SLASH_NEAR, q.y + 1.05, q.dir, S.F.reach, 1 / S.F.swift) end
                end
                playCues(CONFIG.CUE_ECHO)
                local n = K.frontCut(q.x, q.y, q.dir, CONFIG.SLASH_REACH, CONFIG.SLASH_DAMAGE[q.cut] * CONFIG.SLASH_ECHO[2], (D.b[2] > D.b[1]) and 60 or -50, nil, false, false)
                S.n.echoes = S.n.echoes + 1
                if n > 0 then S.echoHits = (S.echoHits or 0) + 1 end
            end
        end
    end
    local function echo(i, cut, x, dir)
        if not S.echo then S.echo = { {}, {}, {} } end
        local q = S.echo[(i - 1) % 3 + 1]
        q.on, q.t, q.cut, q.x, q.y, q.dir = true, S.t + CONFIG.SLASH_ECHO[1] / S.F.swift, cut, x, S.A.y, dir
    end
    function K.slashStep(A)
        local D = CUTS[A.c]
        local q = max(0, S.t - A.c0)
        local f, wide = S.face, S.F.reach
        if not A.blue and S.t - A.t0 > ((A.c0 > A.t0) and 0.075 or 0) then A.blue = true; if A.last > 1 then K.blue(0.50) end end       -- (where he stands when he begins)
        if q < D.ready then
            local R = A.R
            if A.wipe ~= A.i then A.wipe = A.i; K.sweepOff(D.ready * 0.9) end
            if A.seq and A.i == CONFIG.P2.SLASH_BLINK and not A.over and R and R.x and not R.gone and abs(R.x - S.A.x) < 5 then
                -- (his second phase: suddenly he is on the other side of it)
                A.over = true
                local side = (R.x >= S.A.x) and 1 or -1
                K.copyAt("c_cutB", S.A.x, S.A.y, f, 0.34, CONFIG.COPY_ALPHA)
                K.rushTo(K.freeSpot(R.x + side * CONFIG.SLASH_NEAR, side), 0.05, 4)
                K.turnNow(-side); f = -side
                K.glitch(1.0); playCues(CONFIG.CUE_BLINK)
            end
            if A.seq and A.i > A.last - CONFIG.P2.SLASH_FLY and A.look ~= A.i then
                -- (the cuts that fly off: he turns round for one of them if somebody stands on the other side, or if nobody is left before him)
                A.look = A.i
                local front, back = 0, 0
                for _, R in pairs(S.life.roots) do
                    if R.x and not (R.gone or R.piece or R.dead) and abs(R.y - S.A.y - 1) < 3 and abs(R.x - S.A.x) < CONFIG.FLY_FAR then
                        if (R.x - S.A.x) * f > 0 then front = front + 1 else back = back + 1 end
                    end
                end
                if back > 0 and (front == 0 or A.i == A.last) and not A.turned then A.turned = true; f = -f; K.turnNow(f); K.glitch(0.6); A.R = nil end
            end
            -- HE WINDS UP: his hand on the handle, or the sword goes far back to where the cut begins
            T.quick, T.snap = 2.7, false
            K.stance(D.f1, D.f2, D.drop[1], D.lean[1])
            if A.i == 1 and not S.sword then
                S.pull = PULL * 0.6 * easeIO(q / D.ready)
                K.handToHilt(1); K.handToSheath(1)
            else
                T.a1, T.r1, T.b, T.a2, T.r2, T.gs = D.a[1], D.r[1], D.b[1], D.a2[1], 60, 0
                T.head = -0.35 * D.lean[1]
            end
            -- (after it, so that it is not out of reach)
            if A.i > 1 and R and R.x and not R.gone and (R.x - S.A.x) * f > CONFIG.SLASH_NEAR + 0.25 and (R.x - S.A.x) * f < 4.5 then A.drive = f * 9 else A.drive = nil end
            return
        end
        if A.done ~= A.i then
            -- NOW
            A.done, A.bit = A.i, false
            if not S.sword then K.swordOut(true); S.pull = 0; playCues(CONFIG.CUE_DRAWN) end
            -- (the light with its ink; the ones that fly off have it with them)
            if A.c < 3 then
                if not (A.seq and A.i > A.last - CONFIG.P2.SLASH_FLY) then
                    K.sweep(look(A.c), S.A.x, S.A.y, f, wide, 0.11, 0.30, 0.018, nil, CONFIG.SLASH_HAIRS > 0)
                end
            else
                -- the last one: he spins, and the blade goes round flat; right after it a big one over the living before him; the ground smokes
                S.spin = { t0 = S.t, T = 0.17 }
                K.ring(S.A.x + f * 0.55, S.A.y + 0.92, 4.9 * wide, 0.20, f * 5, f, 0.10, 0.20, true)
                K.sweep(look(3), S.A.x, S.A.y, f, wide, 0.08, 0.20, 0.01)
                K.sweep(look(4), S.A.x, S.A.y, f, wide, 0.13, 0.36, 0.06, nil, CONFIG.SLASH_HAIRS > 0)
                K.shardsAt(S.A.x + f * 1.4, S.A.y + 1.0, 4.4, 0.5, 0.05)
                K.smoke(S.A.x + f * 1.2, S.A.y + 0.42, 3.4, 0.8, f * 2.2); K.smoke(S.A.x - f * 0.8, S.A.y + 0.34, 2.6, 0.7, -f * 1.6)
            end
            if A.seq and A.i == A.last then K.blue(0.50, 1.05) end
            playCues(CONFIG[D.cue], (A.c == 3) and 1 or 0.92)
            K.glitch((A.c == 3) and 0.9 or 0.5)
            A.drive = f * D.step
            if A.seq and A.i > A.last - CONFIG.P2.SLASH_FLY then
                -- (his second phase: this one flies off, far along the ground)
                A.drive = nil
                K.fly(S.A.x + f * 0.5, S.A.y, f, CONFIG.FLY_FAR, CONFIG.FLY_SIZE * (1 + 0.15 * (A.i - A.last)), CONFIG.FLY_DAMAGE, CONFIG.FLY_PUSH, (A.c == 1) and 34 or -20, look(5))
                K.kick(f * 0.16, 0)
            end
            -- the echo stands where he stands now; the second one on the other side of the living, looking back at him
            local R = A.R
            if A.c == 2 and R and R.x and abs(R.x - S.A.x) < 3 then echo(A.i, 2, R.x + f * CONFIG.SLASH_NEAR, -f) else echo(A.i, A.c, S.A.x - f * 0.25, f) end
        end
        local c, o = clamp((q - D.ready) / D.cut, 0, 1), clamp((q - D.ready - D.cut) / D.out, 0, 1)
        swingPose(D, c, o)
        if A.c < 3 and c >= 0.3 and A.scr ~= A.i and (A.c == 1 or c >= 0.8) then A.scr = A.i; K.scrape((K.tip()), (A.c == 1) and f or -f * 0.4, 1.0) end
        if c >= 0.6 and A.c < 3 and A.out ~= A.i then A.out = A.i; K.ghosts(D.copy) end
        if c >= 0.55 and not A.bit then
            -- IT BITES
            A.bit = true
            local big = A.c == 3
            local up = D.b[2] > D.b[1]
            local ang = (big and 8 or up and 52 or -48) * f + ((f < 0) and 180 or 0)
            local n = K.frontCut(S.A.x - f * 0.1, S.A.y, f, CONFIG.SLASH_REACH + (big and 0.5 or 0), CONFIG.SLASH_DAMAGE[A.c], ang, CONFIG.SLASH_PUSH[A.c], big or A.i == A.last, true)
            if big then n = n + K.frontCut(S.A.x, S.A.y, -f, CONFIG.SLASH_REACH, CONFIG.SLASH_DAMAGE[3], 180 - ang, CONFIG.SLASH_PUSH[3], true, true) end
            local k = (big and 0.34 or 0.17) * ((n > 0) and 1 or 0.35)
            K.kick(cos(ang * D2R) * k, sin(ang * D2R) * k)
            if n > 0 then
                A.hit = true
                K.shake(big and 0.10 or 0.045, big and 0.24 or 0.14)
                if A.c < 3 then K.shardsAt(S.A.x + f * CONFIG.SLASH_NEAR, S.A.y + 1.0, 2.6, 0.36) else playCues(CONFIG.CUE_SLAM) end
                K.hitStop(D.stop)
            end
        end
        if c >= 1 then
            A.drive = (o < 0.35) and f * D.step * 0.25 or nil
            if A.i < A.last then
                if o >= 1 then A.i, A.c0 = A.i + 1, S.t; A.c = A.seq and A.seq[A.i] or A.i; S.long = 0 end
                return
            end
            -- after the last one he stays like that for a moment; then he lets the sword fall down beside him, and it throws off the blood
            local after = q - D.ready - D.cut - D.out
            A.free = after > -0.06                           -- (from now on he can do something else)
            if after > HOLD then
                local k = (after - HOLD) / 0.22
                K.flick(A, k)
                if k >= 1 then S.cd.slash = S.t + CONFIG.SLASH_COOLDOWN; K.endAct() end
            end
        end
    end
end
-- HE LETS THE SWORD FALL to where it hangs when he does nothing (k = 0..1 of it): a short hiss; the blood on it flies off
function K.flick(A, k)
    if not A.flicked then
        A.flicked = true
        playCues(CONFIG.CUE_FLICK)
        S.long = 0
    end
    T.snap, T.quick = false, 2.6
    T.st = 1 - easeIO(k)
    local a, b = CONFIG.READY[1], CONFIG.READY[3]
    if k < 0.45 then T.a1, T.r1, T.b = a + 22, CONFIG.READY[2] - 2, b - 16 else T.a1, T.r1, T.b = a, CONFIG.READY[2], b end      -- (it swings a little too far)
    T.gk = 1
    if k > 0.22 and not A.drops then
        A.drops = true
        local x, y = K.tip()
        y = max(y, S.A.y + 0.15)
        K.shine(nil, nil, S.face, 118, 40, 0.07, 0.10, 1.05, 0.5, 0, 0.2)
        if A.hit then K.bleed(x, y, 2, S.face, 0.6, 0.12); K.gore(x, y + 0.12, 0.8, (S.face > 0) and -6 or 186) end
    end
end

---------------------------------------------------------------------
-- 25. DASH CUT: a moment low on his heels, then he is several metres further, and everybody in between has been cut. They stand still for a moment
--     before they know it. In his second phase he comes back through them, and only then they fly
---------------------------------------------------------------------
do
    -- how far, and which way: where the joystick points; else through the nearest living; else ahead
    -- (back = he comes back: this way, and hardly a moment low on his heels)
    function K.startDash(R, back)
        local x0, dir = S.A.x, S.face
        if back then dir = back
        elseif not S.auto and abs(S.wantVx or 0) > 0.05 then dir = (S.wantVx > 0) and 1 or -1
        elseif R and R.x and abs(R.x - x0) > 0.3 then dir = (R.x > x0) and 1 or -1 end
        K.turnNow(dir)
        S.act = { kind = "dash", t0 = back and S.t - 0.06 or S.t, still = true, faces = true, dir = dir, again = back }
        S.cd.dash = S.t + ((S.phase == 2) and CONFIG.P2.DASH_WAIT or CONFIG.DASH_COOLDOWN)
        playCues(CONFIG.CUE_COIL)
    end
    -- the pose at the end of such a dash: low, one leg far behind, his arm and the sword stretched out ahead; k = 0..1: his arm swings on, up and behind him
    local function through(k)
        K.stance(54, -58, lerp(27, 17, k), lerp(35, 10, k))
        T.a1, T.r1, T.b, T.gk = lerp(80, 112, k), 69, lerp(116, 168, k), 1
        T.a2, T.r2, T.gs = lerp(-74, -58, k), 64, 0
        T.head = -8
    end
    K.throughPose = through
    function K.dashStep(A)
        local q, dir = S.t - A.t0, A.dir
        local ready = 0.12
        local comesBack = S.phase == 2 and CONFIG.P2.DASH_BACK and not A.again
        local Z = S.phase == 2 and CONFIG.P2 or nil         -- (his second phase: further, harder, thicker)
        local power = Z and Z.DASH_DAMAGE or 1
        if q < ready then
            -- (a flat glint runs along the sword)
            if not A.glint and J.gx and q > 0.02 then A.glint = true; local x, y = K.lightAt("guard"); K.flare(x, y, 5.0, ready - q, "guard"); K.blue(0.45) end
            T.quick = 2.8
            K.stance(28, -48, 36, 34)
            T.head = -8
            if S.sword then T.a1, T.r1, T.b, T.a2 = -52, 62, -92, 30 else K.handToHilt(1); K.handToSheath(1); S.pull = 14 end
            return
        end
        if not A.gone then
            -- NOW
            A.gone = true
            local x0 = S.A.x
            local last, more = 0, false
            local most = CONFIG.DASH_MAX * (Z and Z.DASH_FAR or 1)
            for _, R1 in pairs(S.life.roots) do
                if R1.x and not (R1.gone or R1.piece) and abs(R1.y - S.A.y - 1) < 2.2 then
                    local d = (R1.x - x0) * dir
                    if d > 0.1 and d + CONFIG.DASH_PAST <= most then last = max(last, d) elseif d > 0.1 and d < most + 3 then more = true end
                end
            end
            local D = CONFIG.DASH_FAR * (Z and Z.DASH_FAR or 1)
            if last > 0 then D = max(last + CONFIG.DASH_PAST * (Z and 1.3 or 1), CONFIG.DASH_MIN) elseif more then D = most end
            local x1 = K.freeSpot(x0 + dir * D, dir)
            A.n = K.lane(x0, x1, 8)
            A.i, A.x0, A.x1 = 1, x0, x1
            if not S.sword then K.swordOut(true); S.pull = 0; playCues(CONFIG.CUE_DRAWN) end
            -- what stays behind: three of him, one after the other (and one picture is left for his own edge, see below)
            for i = 1, 3 do K.copyAt((i == 1) and "c_cutB" or "c_dash", x0 + (x1 - x0) * (0.02 + 0.29 * (i - 1)), S.A.y, dir, CONFIG.FADE * (0.95 + 0.22 * i), CONFIG.COPY_ALPHA - 0.04 * (3 - i)) end
            -- his cut: one bundle of light along the whole way; a thin blue line of it stays for a moment, and smoke
            K.beam(x0 - dir * (Z and 2.2 or 0.8), x1 + dir * CONFIG.BEAM_PAST[2] * (Z and 2 or 1), S.A.y + 0.98, CONFIG.BEAM[2] * (Z and Z.DASH_BEAM or 1), Z and 0.16 or 0.12, 0.34, Z ~= nil)
            if Z then
                -- (the ground breaks open along the way, a ring stands upright where he starts)
                K.ring(x0 + dir * 0.6, S.A.y + 1.1, 5.4, 0.30, 90 - dir * 14, dir, 0.06, 0.24, false)
                K.smoke(lerp(x0, x1, 0.8), S.A.y + 0.5, 5.0, 1.1, dir * 5); K.scrape(x0, dir, 1.6)
                K.flash(0.6); K.shake(0.14, 0.24); K.kick(dir * 0.30, 0.04)
            end
            K.shardsAt(lerp(x0, x1, 0.55), S.A.y + 1.0, max(3.6, abs(x1 - x0) * 0.7), 0.6)
            K.smoke(lerp(x0, x1, 0.06), S.A.y + 0.46, 3.4, 0.9, -dir * 1.6); K.smoke(lerp(x0, x1, 0.45), S.A.y + 0.46, 3.4, 1.0, dir * 2.0)
            K.glitch(1.0)
            K.rushTo(x1, CONFIG.DASH_TIME)
            P.a1, P.r1, P.b, P.gk = 80, 69, 116, 1
            K.shake(0.05, 0.12)
            K.kick(dir * 0.22, 0)
            playCues(CONFIG.CUE_DASH)
            S.n.dashes = S.n.dashes + 1
            log(string.format("[Yoru] dash cut: %.1f m, %d living(s) in the way", abs(x1 - x0), A.n))
        end
        T.quick = 2.6
        T.snap = true
        S.long = S.rush and CONFIG.SWING_LONG or 0
        local after = S.rush and 0 or q - (A.at or q)
        through(1 - (1 - clamp((after - 0.05) / 0.22, 0, 1)) ^ 2.4)
        -- he comes past them, one after the other
        while A.i <= A.n do
            local R = LANE[A.i]
            if not R or (S.A.x - (R.x or S.A.x)) * dir > -0.1 or not S.rush then
                A.i = A.i + 1
                if R and R.x then
                    local x, y = R.x, R.y
                    A.hit = true
                    K.cutLine(x, y, rand(-14, 14), Z and 5.2 or 3.6, 0.42)
                    if comesBack then K.hold(R, 0.5) end        -- (it stands still until he has come back)
                    K.cutLiving(R, x, y, dir, CONFIG.DASH_DAMAGE * power, (dir > 0) and 6 or 174, not comesBack and (Z and { CONFIG.DASH_PUSH[1] * Z.DASH_PUSH, CONFIG.DASH_PUSH[2] * Z.DASH_PUSH } or CONFIG.DASH_PUSH) or nil, true, A.i <= 4)
                    playCues(CONFIG.CUE_BITE)
                end
            else break end
        end
        if not S.rush then
            if not A.at then
                -- HE IS THERE: a ring round him, and everything stands still
                A.at = q
                K.ring(S.A.x - dir * 0.2, S.A.y + 0.92, 4.8, 0.25, dir * -4, dir, 0.12, 0.20, true)
                K.ghosts("c_dash", nil, 0.06, 1)
                for i = 1, LANE.nt do K.cutThing(LANE.things[i], dir, CONFIG.DASH_DAMAGE * power, CONFIG.DASH_PUSH) end
                LANE.nt = 0
                if Z and not (comesBack and A.hit) then
                    -- (the cut itself does not stop where he stops: it flies on)
                    K.fly(S.A.x + dir * 0.6, S.A.y, dir, CONFIG.FLY_FAR * 0.6, CONFIG.FLY_SIZE, CONFIG.FLY_DAMAGE, CONFIG.FLY_PUSH, 6)
                    K.shardsAt(S.A.x, S.A.y + 1.0, 5.0, 0.6)
                end
                if A.hit then K.hitStop(Z and 0.12 or 0.09); K.shake(Z and 0.16 or 0.09, Z and 0.30 or 0.22); K.kick(dir * (Z and 0.42 or 0.30), 0.05); playCues(CONFIG.CUE_SLAM) end
            elseif not A.there2 and after > 0.05 then A.there2 = true; K.ghosts("c_dash", nil, 0.06, -1) end
            if comesBack and A.hit then
                if after > 0.12 then K.startDash(nil, -dir) end
                return
            end
            A.free = after > 0.08
            if after > 0.36 then
                K.flick(A, (after - 0.36) / 0.22)
                if after > 0.58 then K.endAct() end
            end
        end
    end
end

---------------------------------------------------------------------
-- 26. QUICK DRAW, HIS BIG CUT: he stands still with a hand on the sword, a flat glint on it, and it gets dark. Then he is behind everybody: one huge
--     bundle of light all along his way, and long cuts through each other across the whole picture. For DRAW_FREEZE seconds all of it stands still, and
--     nobody moves. It falls together to one thin blue line while he puts the sword away; when it clicks, everybody is cut at once and the light is back
---------------------------------------------------------------------
do
    local MARK = {}                                         -- those who have been cut and do not know it yet
    function K.startDraw(R)
        local x0, dir = S.A.x, S.face
        if not S.auto and abs(S.wantVx or 0) > 0.05 then dir = (S.wantVx > 0) and 1 or -1
        elseif R and R.x and abs(R.x - x0) > 0.3 then dir = (R.x > x0) and 1 or -1 end
        K.turnNow(dir)
        S.act = { kind = "draw", t0 = S.t, still = true, faces = true, dir = dir, phase = "stance" }
        S.cd.draw = S.t + CONFIG.DRAW_COOLDOWN + CONFIG.DRAW_STANCE + CONFIG.DRAW_FREEZE + CONFIG.DRAW_SHEATHE
        K.night(0.5, CONFIG.DRAW_STANCE + 0.3)
        K.glitch(0.5)
        if S.sword then K.swordOut(false); playCues(CONFIG.CUE_SHEATHE) end
        playCues(CONFIG.CUE_STANCE); playCues(CONFIG.CUE_STILL)
        log("[Yoru] quick draw: a hand on the sword")
    end
    local function release(dir)
        for i = seqLen(MARK), 1, -1 do local R = MARK[i]; if R then K.letGo(R) end; MARK[i] = nil end
    end
    function K.drawStep(A)
        local dir = A.dir
        local q = S.t - A.t0
        if A.phase == "stance" then
            -- low and quiet, his hand on the handle, his thumb at the guard
            local k = easeIO(q / 0.22)
            T.quick = 1.6
            stance(34, -50, 34, 33, 1)
            T.head = -10
            K.handToHilt(1); K.handToSheath(1)
            S.pull = 4 * k
            -- the flare: flat, it grows along his sword until it goes across the whole picture; half way his thumb pushes the guard up
            if not A.gleam and q > CONFIG.DRAW_STANCE * 0.18 and J.gx then
                A.gleam = 1
                local x, y = K.W(J.gx, J.gy)
                K.flare(x, y, 11, CONFIG.DRAW_STANCE - q, "guard"); K.blue(0.62)
            elseif A.gleam == 1 and q > CONFIG.DRAW_STANCE * 0.62 and J.gx then
                A.gleam = 2
                K.flashGlint(); K.glitch(0.45); playCues(CONFIG.CUE_THUMB)
            end
            -- (the air is drawn in to him: mist runs along the ground)
            if q > (A.mistT or 0) then A.mistT = q + 0.2; K.smoke(S.A.x + rand(-1.6, 1.6), S.A.y + 0.2, 2.8, 0.7, rand(-1, 1), nil, 0.45, 0.45, 0.2) end
            if q < CONFIG.DRAW_STANCE then return end
            -- NOW: how far? Behind the last one he can reach
            local x0, last = S.A.x, 0
            for _, R1 in pairs(S.life.roots) do
                if R1.x and not (R1.gone or R1.piece) and abs(R1.y - S.A.y - 1) < 2.2 then
                    local d = (R1.x - x0) * dir
                    if d > 0.1 and d <= CONFIG.DRAW_FAR then last = max(last, d) end
                end
            end
            local x1 = K.freeSpot(x0 + dir * ((last > 0) and last + CONFIG.DRAW_PAST or CONFIG.DRAW_EMPTY), dir)
            local n = K.lane(x0, x1, CONFIG.DRAW_MOST)
            for i = 1, n do MARK[i] = LANE[i]; K.hold(LANE[i], CONFIG.DRAW_FREEZE + CONFIG.DRAW_SHEATHE + 0.6) end
            for i = seqLen(MARK), n + 1, -1 do MARK[i] = nil end
            LANE.nt = 0
            A.n, A.x0, A.x1, A.y0, A.phase, A.p0 = n, x0, x1, S.A.y, "through", S.t
            local far = CONFIG.BEAM_PAST[1]
            K.flash(0.8)
            K.night(1, CONFIG.DRAW_FREEZE + CONFIG.DRAW_SHEATHE + 0.6)
            K.beam(x0 - dir * far, x1 + dir * far, S.A.y + 1.0, CONFIG.BEAM[1], CONFIG.DRAW_FREEZE, CONFIG.DRAW_SHEATHE + 0.4, true)
            K.glitch(1.2)
            K.swordOut(true); S.pull = 0
            K.copyAt("c_cutB", x0, S.A.y, dir, CONFIG.FADE * 1.2, CONFIG.COPY_ALPHA)
            K.copyAt("c_dash", lerp(x0, x1, 0.35), S.A.y, dir, CONFIG.FADE * 0.8, 0.45)
            K.copyAt("c_dash", lerp(x0, x1, 0.7), S.A.y, dir, CONFIG.FADE * 0.9, 0.35)
            K.rushTo(x1, 0.06)
            P.a1, P.r1, P.b, P.gk = 80, 69, 116, 1
            K.smoke(x0, S.A.y + 0.45, 3.6, 0.9, -dir * 2.4)
            K.kick(dir * 0.45, 0.06)
            playCues(CONFIG.CUE_DRAWCUT)
            S.n.draws = S.n.draws + 1
            log(string.format("[Yoru] quick draw: he is behind %d living(s), nobody moves", n))
        end
        q = S.t - A.p0
        if A.phase == "through" then
            -- he stands behind them, the sword stretched out, and everything stands still
            T.quick, T.snap = 2.6, q < 0.1
            S.long = S.rush and CONFIG.SWING_LONG or 0
            K.throughPose(clamp((q - 0.10) / 0.3, 0, 1) * 0.35)
            if not A.web and q > 0.045 then
                A.web = true
                local mx, wide, still = lerp(A.x0, A.x1, 0.5), abs(A.x1 - A.x0), CONFIG.DRAW_FREEZE - q
                K.web(mx, A.y0 + 1.5, max(CONFIG.WEB, wide * 1.3), still, rand(-7, 7))
                K.ring(A.x1 - dir * 0.2, A.y0 + 0.90, 5.4, 0.25, dir * -3, dir, still, 0.20)
                K.ring(mx, A.y0 + 1.2, 5.2, 0.90, dir * 30, dir, still * 0.5, 0.28, false, 0.04)
                K.shardsAt(mx, A.y0 + 1.6, max(7.5, wide), 1.25)
                K.smoke(lerp(A.x0, A.x1, 0.2), A.y0 + 0.5, 3.4, 1.3, dir * 0.8); K.smoke(lerp(A.x0, A.x1, 0.65), A.y0 + 0.55, 3.8, 1.5, dir * 1.0)
                for i = 1, min(3, seqLen(MARK)) do
                    local R = MARK[i]
                    -- (a mark of light on everybody who has been cut: it stays until the sword is back)
                    if R and R.x then K.mark(R.x, R.y, rand(18, 42) * ((i % 2 == 0) and 1 or -1), 2.7, still + CONFIG.DRAW_SHEATHE + 0.05) end
                end
                K.shake(0.16, 0.30)
                playCues(CONFIG.CUE_HUGE)
            end
            if not A.torn and q > CONFIG.DRAW_FREEZE * 0.5 then A.torn = true; K.glitch(0.7) end
            -- (he stands still like the others, only his edge flickers)
            local n = floor(q / 0.055)
            if n ~= A.edge then A.edge = n; if n % 3 ~= 2 then K.ghosts("c_dash", nil, 0.05, (n % 2 == 0) and 1 or -1) end end
            if q > CONFIG.DRAW_FREEZE then
                A.phase, A.p0 = "sheathe", S.t
                K.night(0.6, CONFIG.DRAW_SHEATHE + 0.5)
                playCues(CONFIG.CUE_SLIDE)
            end
            return
        end
        if A.phase == "sheathe" then
            local k = q / CONFIG.DRAW_SHEATHE
            local e = easeIO(k * 1.1)
            K.throughPose(0.35)
            stance(lerp(54, 26, e), lerp(-58, -30, e), lerp(24, 7, e), lerp(26, 5, e))
            T.a2, T.r2 = ARM0[1], ARM0[2]
            T.quick = 1.2
            -- slowly at first; the last bit goes in with one push
            local p = (k < 0.86) and k * 0.96 / 0.86 or (k < 0.94) and 0.96 or 1
            if K.sheathe(p, 0.40) then
                A.phase, A.p0 = "click", S.t
                playCues(CONFIG.CUE_CLICK)
                if J.gx then local x, y = K.W(J.gx, J.gy); K.sparkAt(x, y, 0.9) end
                -- ALL AT ONCE
                K.beamSnap(); K.night(0); K.glitch(1.0); K.unmark()
                local n = seqLen(MARK)
                for i = 1, n do
                    local R = MARK[i]
                    MARK[i] = nil
                    if i == 1 then K.shardsAt(R.x, R.y, 4.0, 0.6) end
                    if R.x and not R.gone then
                        local a = rand(-38, 38)
                        K.cutLine(R.x, R.y + rand(-0.1, 0.15), a, 4.2, 0.42, 0.02 * i)
                        K.cutLiving(R, R.x, R.y, dir, CONFIG.DRAW_DAMAGE, a + ((dir > 0) and 0 or 180), CONFIG.DRAW_PUSH, true, i <= 3)
                    else K.letGo(R) end
                end
                if n > 0 then
                    playCues(CONFIG.CUE_CUTS)
                    K.shake(0.18, 0.30); K.kick(-dir * 0.30, 0.10)
                    K.web(lerp(A.x0, A.x1, 0.5), S.A.y + 1.2, max(CONFIG.WEB * 0.7, abs(A.x1 - A.x0) * 0.9), 0.05, rand(-20, 20))
                    K.hitStop(0.10)
                else K.cutLine(lerp(A.x0, A.x1, 0.5), S.A.y + 0.95, rand(-10, 10), 4.0, 0.32) end
            end
            return
        end
        -- he stands up again
        stance(26, -30, 7, 5, 1 - easeIO(q / 0.3))
        K.handToHilt(1 - easeIO(q / 0.3))
        A.free = true
        if q > 0.3 then K.endAct() end
    end
    function K.drawOff() release(1) end
end

---------------------------------------------------------------------
-- 27. SHADOW STORM, over a whole area: a ring runs out over the ground as far as it reaches, it gets dark, and everybody in it is lifted off the ground
--     and cannot move any more. He himself is gone: his afterimages are everywhere and cut them all, one after the other, quicker and quicker. Then
--     nothing moves and nothing can be heard. And then comes his own cut: one, through everybody
---------------------------------------------------------------------
do
    -- how his afterimages come: { the way it goes (degrees, 0 = to the right, 90 = up), which afterimage }
    local FROM = {
        { 8, "c_dash" }, { 172, "c_cutB" }, { -42, "c_cutB" }, { 180, "c_dash" }, { 62, "c_cutA" }, { -138, "c_cutB" }, { 0, "c_dash" }, { 122, "c_cutA" }, { -160, "c_dash" },
        { -20, "c_cutB" }, { 200, "c_cutA" }, { 30, "c_dash" }, { 90, "c_cutA" },
    }
    -- the rings of light: { how high for its width, its tilt }: flat, slanting, round, upright
    local RINGS = { { 0.24, -6 }, { 0.50, 28 }, { 0.96, 0 }, { 0.58, 94 }, { 0.22, 5 }, { 0.78, -38 } }
    local IN = { n = 0 }                                    -- everybody who is caught in it (the same list each time)
    local LIFT = 0.30                                       -- so long they fly up before they hang still
    local function off()                                    -- (it is over, or it was interrupted: nobody stays behind frozen)
        for i = 1, IN.n do local R = IN[i]; if R then K.letGo(R) end; IN[i] = nil end
        IN.n = 0
    end
    K.stormOff = off
    -- who is in it? From the nearest one on, at most `most`
    function K.catch(x, y, area, high, most)
        off()
        local n = 0
        for _, R in pairs(S.life.roots) do
            if R.x and not (R.gone or R.piece) and n < 24 then
                local dx, dy = abs(R.x - x), R.y - y
                if dx < area and dy > -2.5 and dy < high then n = n + 1; R.stormK = dx; IN[n] = R end
            end
        end
        safeSort(IN, "stormK")
        for i = n, most + 1, -1 do IN[i] = nil end
        IN.n = min(n, most)
        return IN.n
    end
    -- they fly up, then they hang still for `time` seconds (two of them in one picture: it is a lot of work for the game). q = since it began, A.held = how far this is
    function K.lift(A, q, time)
        if q <= 0.06 or A.held >= IN.n * 2 then return end
        for _ = 1, 2 do
            local i = A.held + 1
            if i <= IN.n then
                local R = IN[i]
                A.held = i
                if R and not R.gone then pushBody(R, rand(-0.4, 0.4), sqrt(2 * 9.8 * CONFIG.STORM_LIFT) * rand(0.85, 1.2)) end
            elseif i <= IN.n * 2 and q > LIFT then
                local R = IN[i - IN.n]
                A.held = i
                if R and not R.gone then K.hold(R, time); K.aimAt(R) end
            end
        end
    end
    function K.startStorm()
        local A = { kind = "storm", t0 = S.t, still = true, faces = true, i = 0, phase = "gather", x = S.A.x, y = S.A.y, dir = S.face, held = 0 }
        S.cd.storm = S.t + CONFIG.STORM_COOLDOWN + CONFIG.STORM_TIME + CONFIG.STORM_HUSH + 1.2
        if S.sword then K.swordOut(false); playCues(CONFIG.CUE_SHEATHE) end
        K.catch(A.x, A.y, CONFIG.STORM_AREA, CONFIG.STORM_HIGH, CONFIG.STORM_MOST)
        S.act = A
        -- the ring that shows how far it reaches
        K.ring(A.x, A.y + 0.16, CONFIG.STORM_AREA * 2, 0.055, 0, 1, 0.30, 0.55, false, 0, 0.26)
        K.ring(A.x, A.y + 0.30, CONFIG.STORM_AREA * 0.8, 0.12, 0, -1, 0.16, 0.40, false, 0.05, 0.20)
        K.smoke(A.x + 1.8, A.y + 0.32, 4.6, 0.9, 4, nil, 0.8, 0.55); K.smoke(A.x - 1.8, A.y + 0.32, 4.6, 0.9, -4, nil, 0.8, 0.55)
        K.night(0.85, CONFIG.STORM_TIME + CONFIG.STORM_HUSH + 2.0)
        K.glitch(1.0); K.shake(0.06, 0.25)
        playCues(CONFIG.CUE_STORM)
        S.n.storms = S.n.storms + 1
        log("[Yoru] shadow storm: " .. ((IN.n > 0) and (IN.n .. " living(s) cannot move any more") or "nobody near, his afterimages cut the air"))
    end
    -- a place in the area where something can be cut: the next living in turn, or (blank) somewhere in the air
    local function spot(A, blank)
        if IN.n > 0 and not blank then
            for _ = 1, IN.n do
                A.who = (A.who or 0) % IN.n + 1
                local R = IN[A.who]
                if R and R.x and not R.gone then return R.x, R.y, R end
            end
        end
        A.side = -(A.side or 1)
        return A.x + A.side * rand(0.10, 0.92) * CONFIG.STORM_AREA, A.y + rand(0.7, 4.6), nil
    end
    -- one cut of an afterimage. flash: only light, far away, without an afterimage
    local function cutOne(A, flash)
        local x, y, R = spot(A, flash)
        local th = flash and rand(0, 180) or FROM[(A.i - 1) % seqLen(FROM) + 1][1]
        local ux, uy = cos(th * D2R), sin(th * D2R)
        local side = (ux >= 0) and 1 or -1
        if flash then
            A.far = (A.far or 0) + 1
            if A.far % 3 == 0 then K.cutLine(A.x + rand(-3, 3), A.y + rand(1.2, 3.2), rand(-24, 24), CONFIG.STORM_AREA * rand(1.3, 1.9), 0.22, 0, 0.55)
            else K.cutLine(x, y, th, rand(6.5, 12), 0.20, 0) end
            return
        end
        -- it starts on one side and glides through to the other
        K.copyAt(FROM[(A.i - 1) % seqLen(FROM) + 1][2], x - ux * 1.25, max(A.y - 0.1, y - 0.95 - uy * 0.9), side, 0.42, CONFIG.COPY_ALPHA, clamp(-uy * 62, -50, 50), ux * 15, uy * 10)
        K.cutLine(x + rand(-0.06, 0.06), y + rand(-0.25, 0.3), th + rand(-10, 10), rand(5.0, 7.5), 0.24, 0.02)
        local k = A.i % 4
        if k == 1 then K.shine(x - ux * 1.3, y - uy * 0.8, side, -30, 150, 0.06, 0.20, 2.5, 0.95, 0, 0.1)
        elseif k == 2 then local O = RINGS[floor(A.i / 4) % seqLen(RINGS) + 1]; K.ring(x, y, rand(6.5, 9), O[1], O[2] * side, side, 0.05, 0.20, O[1] < 0.3)
        elseif k == 3 then K.shine(x + ux * 0.8, y, -side, 160, -20, 0.06, 0.20, 2.2, 0.95, 0, 0.35)
        else K.shardsAt(x, y, 6.0, 0.45) end
        if A.i % 5 == 0 then K.web(x, y, rand(9, 13), 0.06, rand(0, 180)) end
        if A.i % 3 == 0 then K.smoke(x - ux * 0.8, A.y + 0.5, 5.0, 0.8, -ux * 2.0) end
        if R then
            K.cutLiving(R, x, y, side, CONFIG.STORM_DAMAGE, th, nil, false, true)
            playCues(CONFIG.CUE_BITE)
        end
        playCues((A.i % 3 == 0) and CONFIG.CUE_QUICK3 or (A.i % 3 == 1) and CONFIG.CUE_QUICK1 or CONFIG.CUE_QUICK2)
        if A.i % 3 == 1 then K.kick(ux * 0.10, uy * 0.10) end
        K.shake(0.025 + 0.055 * A.i / CONFIG.STORM_CUTS, 0.10)
    end
    function K.stormStep(A)
        local q = S.t - A.t0
        -- HE GATHERS: low, a hand on the sword. They fly up, then they hang still
        K.lift(A, q, CONFIG.STORM_TIME + CONFIG.STORM_HUSH + 2.5)
        if A.phase == "gather" then
            T.quick = 2.2
            stance(36, -54, 36, 32, 1)
            T.head = -10
            K.handToHilt(1); K.handToSheath(1); S.pull = 8
            if q < LIFT + 0.06 then return end
            -- HE IS GONE
            A.phase = "cuts"
            S.hidden = true
            K.copyAt("c_stand", S.A.x, S.A.y, A.dir, 0.5, 1, 0, 0, 1.2)
            K.copyAt("c_dash", S.A.x, S.A.y, A.dir, 0.4, 0.9, 0, 16, 0); K.copyAt("c_dash", S.A.x, S.A.y, -A.dir, 0.4, 0.9, 0, -16, 0)
            K.shardsAt(S.A.x, S.A.y + 1, 4.5, 0.5)
            playCues(CONFIG.CUE_BLINK)
            return
        end
        if A.phase == "cuts" then
            -- the time between two cuts gets shorter and shorter
            local N, z = CONFIG.STORM_CUTS, q - LIFT - 0.08
            if A.i < N then
                if z >= CONFIG.STORM_TIME * (1 - (1 - A.i / N) ^ 1.7) then
                    A.i = A.i + 1
                    cutOne(A)
                elseif z > (A.flashT or 0) then
                    -- (in between: light in other places of the area)
                    A.flashT = z + lerp(0.16, 0.07, A.i / N)
                    cutOne(A, true)
                end
                return
            end
            if z < CONFIG.STORM_TIME + 0.05 then return end
            -- THE HUSH: he stands in the middle again, upright, his sword is out; nothing else moves, nothing can be heard
            A.phase, A.p0 = "hush", S.t
            S.hidden, S.body = false, 1
            for i = 1, IN.n do local R = IN[i]; if R and not R.gone then K.aimAt(R) end end
            K.swordOut(true); S.pull = 0
            P.a1, P.r1, P.b, P.gk, P.lean, P.drop = 176, 66, 182, 1, -4, 2
            K.night(1, CONFIG.STORM_HUSH + 1.6)
            K.hushSound(CONFIG.STORM_HUSH)
            K.copyAt("c_stand", S.A.x, S.A.y, A.dir, 0.30, 0.8)
            return
        end
        if A.phase == "hush" then
            q = S.t - A.p0
            -- (his arm straight up, the blade points at the sky; a glint runs along it)
            T.quick, T.snap = 2.0, q < 0.03
            stance(26, -34, 4, -5, 1)
            T.a1, T.r1, T.b, T.gk, T.a2, T.r2, T.gs = 178, 68, 184, 1, -24, 62, 0
            T.head = -4
            if not A.glint and q > CONFIG.STORM_HUSH * 0.45 then A.glint = true; local x, y = K.tip(); K.flare(x, y, 8, CONFIG.STORM_HUSH - q, "tip"); K.blue(0.70, 1.1) end
            if q < CONFIG.STORM_HUSH then return end
            -- HIS OWN CUT: down, and through everybody
            A.phase, A.p0, A.j = "last", S.t, 0
            local W, y = CONFIG.STORM_AREA, S.A.y
            K.night(1, 0.8)
            K.flash(1)
            K.beam(S.A.x - W * 1.15, S.A.x + W * 1.15, y + 1.15, CONFIG.BEAM[3], 0.24, 0.55, true)
            K.web(S.A.x, y + 1.7, W * 1.7, 0.20, rand(-8, 8))
            K.ring(S.A.x, y + 0.2, W * 2.1, 0.06, 0, 1, 0.22, 0.60, false, 0, 0.10); K.ring(S.A.x, y + 1.0, 6.4, 0.30, A.dir * -6, A.dir, 0.18, 0.35, true)
            K.shardsAt(S.A.x, y + 1.4, W * 1.3, 1.1)
            K.smoke(S.A.x + 3, y + 0.6, 7, 1.3, 7); K.smoke(S.A.x - 3, y + 0.6, 7, 1.3, -7)
            K.shine(nil, nil, A.dir, 210, 40, 0.05, 0.26, 1.9, 1)
            K.glitch(1.4)
            K.shake(0.22, 0.50); K.kick(A.dir * 0.20, -0.50)
            playCues(CONFIG.CUE_LAST); playCues(CONFIG.CUE_SLAM)
            return
        end
        -- everybody is hit, from him outwards, three in a picture; then all stands still, and then they fly
        q = S.t - A.p0
        T.quick, T.snap = 2.8, true
        local c, o = clamp(q / 0.05, 0, 1), clamp((q - 0.05) / 0.25, 0, 1)
        stance(48, -52, lerp(6, 34, c), lerp(-6, 36, c), 1)
        T.a1, T.r1, T.b, T.gk = lerp(178, 34, c) - 14 * o, 69, lerp(184, 52, c) - 8 * o, 1
        T.a2, T.r2, T.gs, T.head = lerp(-24, -84, c), 64, 0, -12
        S.long = CONFIG.SWING_LONG * sin(pi * c)
        if q >= 0.03 and A.j < IN.n then
            for _ = 1, 3 do
                if A.j < IN.n then
                    A.j = A.j + 1
                    local R = IN[A.j]
                    if R and R.x and not R.gone then
                        local d = (R.x >= S.A.x) and 1 or -1
                        K.cutLiving(R, R.x, R.y, d, CONFIG.STORM_LAST, (d > 0) and rand(-14, 24) or 180 - rand(-14, 24), CONFIG.STORM_PUSH, true, A.j <= 3)
                        if A.j <= 3 then K.cutLine(R.x, R.y, rand(-30, 30), 5.0, 0.4) end
                    end
                end
            end
            if A.j >= IN.n then
                for i = 1, IN.n do IN[i] = nil end
                IN.n, A.hit = 0, true
                local objs, no = objsIn(S.A.x, S.A.y + 1.5, CONFIG.STORM_AREA, 2.5, 6)
                for i = 1, no do K.cutThing(objs[i], (objs[i].x >= S.A.x) and 1 or -1, CONFIG.STORM_LAST, CONFIG.STORM_PUSH) end
                playCues(CONFIG.CUE_CUTS)
                K.hitStop(0.16)
            end
            return
        end
        if not A.crack and q > 0.05 then A.crack = true; local x = K.tip(); K.scrape(x, A.dir, 2.0) end
        if q < 0.42 then return end
        A.free = q > 0.50
        K.flick(A, (q - 0.42) / 0.24)
        if q > 0.66 then K.night(0); K.endAct() end
    end
end

---------------------------------------------------------------------
-- 28. HIS HEALTH AND THE DODGE. A hit on one of his blocks (15) first asks: can he dodge? Then it goes through an afterimage and he is behind the
--     nearest living. If not, it takes some of his health: he turns red for a moment and bleeds
---------------------------------------------------------------------
do
    -- true: the hit went through an afterimage
    local function dodge()
        if not CONFIG.DODGE_ON or S.t < S.cd.dodge or S.down or S.hidden then return false end
        local A = S.act
        S.cd.dodge = S.t + S.F.dodge
        S.n.dodges = S.n.dodges + 1
        if A and (A.kind == "dash" or A.kind == "draw" or A.kind == "storm" or A.kind == "rampage" or A.kind == "sit" or A.kind == "white") then
            -- (he is quicker than that already: it only goes through a shadow of him, and he goes on)
            K.copyAt("c_stand", S.A.x - S.face * 0.22, S.A.y, S.face, 0.3, 0.6)
            K.glitch(0.8)
            return true
        end
        if A then K.endAct() end
        local x0, y0, f0 = S.A.x, S.A.y, S.face
        local R = K.findTarget(CONFIG.DODGE_SEEK, true)
        local x1, face
        if R and R.x then
            local d = (R.x >= x0) and 1 or -1
            x1, face = K.freeSpot(R.x + d * CONFIG.DODGE_BEHIND, d), -d
        else x1, face = K.freeSpot(x0 - f0 * CONFIG.DODGE_AWAY, -f0), f0 end
        K.copyAt(S.oneFrame == "run" and "c_run" or "c_stand", x0, y0, f0, CONFIG.FADE * 1.3, 1)          -- (the hit finds him as he was: running or standing)
        K.glitch(1.2); playCues(CONFIG.CUE_GLITCH)
        K.rushTo(x1, 0.05, 2.5)                             -- (his robe does not fly about)
        if S.phase == 2 then S.ramT = S.t - 0.12 end        -- (he dodges so often now that he would never be hurt again if he ignored
                                                            --  what he runs into as long as after a dash: 0.18 seconds are enough here)
        K.turnNow(face); S.wantFace = face
        playCues(CONFIG.CUE_BLINK)
        log("[Yoru] dodge: it hits an afterimage" .. (R and ", he is behind the living" or ""))
        if R and (S.phase == 2 or (S.auto and CONFIG.DODGE_STRIKE_AUTO) or (not S.auto and CONFIG.DODGE_STRIKE)) then K.startSlash(R, true); S.act.c0 = S.t + 0.06 end
        return true
    end
    -- a hit on block i
    function K.hurtSelf(dmg, i, x)                          -- (x = where it came from, when he knows)
        if S.down or S.hidden or S.rush then return end
        if S.act and (S.act.kind == "last" or S.act.kind == "white" and S.act.phase == "near") then return end        -- (nothing can stop the white cut any more, and nothing gets through his last attack)
        dmg = min(dmg * CONFIG.DAMAGE_TAKEN, CONFIG.HIT_MOST)
        if not (dmg > 0) or S.t < (S.safeT or -9) then return end
        if dodge() then S.safeT = S.t + 0.18; return end     -- (the rest of the same burst goes through it as well)
        S.hp = max(0, S.hp - dmg)
        S.taken = S.taken + dmg
        S.hurtT, S.lastHurtT = S.t, S.t
        if dmg >= CONFIG.HURT_LEAST and S.hp > 0 then
            K.flinch(x)
            -- (his body stops; under constant fire he can take a step between two stops)
            if S.t - S.stopT > CONFIG.HURT_STOP + CONFIG.HURT_STOP_AGAIN then S.stopT = S.t end
        end
        K.glitch(0.7)
        -- blood, from somewhere on the part that was hit (many small hits in a row share it)
        local part = CONFIG.HITBOX[i] and CONFIG.HITBOX[i].k
        local g = part and S.G and S.G.seg[part]
        local big = clamp(dmg / 80, 0, 1)
        if g and S.t - (S.goreT or -9) > ((dmg >= 5) and 0.09 or 0.3) then
            S.goreT = S.t
            local k = rand(0.12, 0.88)
            local x, y = lerp(g[1], g[3], k), lerp(g[2], g[4], k)
            -- (it flies out on the side the hit came from, away from him: so he himself can be seen)
            local d = S.face * S.painSide
            if S.painT == S.t and not S.act then x = x - d * 0.12 end
            K.gore(x, y, lerp(0.8, 1.25, big), (d > 0) and rand(-15, 45) or rand(135, 195))
            K.bleed(x, y, floor(lerp(1, 3, big) + 0.5), nil, 0.8 + big)
        end
        if S.t - (S.hurtSndT or -9) > 0.28 then S.hurtSndT = S.t; playCues(CONFIG.CUE_HURT) end
        if S.t - (S.hurtLogT or -9) > 0.8 or S.hp <= 0 then
            S.hurtLogT = S.t
            log(string.format("[Yoru] hit: -%d, health %d of %d", floor(dmg + 0.5), floor(S.hp + 0.5), K.fullHealth()))
        end
        if S.hp <= 0 then if S.phase ~= 2 and CONFIG.PHASE2 then K.startWake() else K.die() end end
    end
    function K.healthStep()
        if S.down then return end
        -- one block each time, in turn (each fifteen times a second): what has it lost?
        local i = S.frame % max(1, seqLen(CONFIG.HITBOX)) + 1
        if S.hb[i] and S.hbReady then
            if S.hitFrom == 0 then S.hitFrom = S.t + 1.5 end             -- (what happens as he appears is no hit)
            local B = S.hb[i]
            local dmg = K.readHit(i, B)
            if dmg > 0 then
                -- (a blow he felt himself just now counts once: as the bigger of the two)
                local k = (S.t - B.bT < 0.4) and min(dmg, B.bD) or 0
                B.bD = B.bD - k
                B.gT, B.gD = S.t, dmg - k
                if dmg - k >= 0.5 then K.hurtSelf(dmg - k, i) end
            end
        end
        if S.frame % 30 == 5 then K.sensorCare() end
        if CONFIG.REGEN > 0 and S.hp < K.fullHealth() and S.t - S.lastHurtT > 4 then S.hp = min(K.fullHealth(), S.hp + CONFIG.REGEN * S.dt) end
        K.drainStep()
    end
    -- HE BLEEDS OUT in his second form: every P2.DRAIN_EVERY seconds he loses P2.DRAIN health. It looks like a hit (he turns red, blood bursts out of him), but it never stops him or
    -- breaks off what he is doing, and it is nothing he could dodge. While he gets up, during the white cut and in his last attack his blood waits until that is over
    function K.drainStep()
        local n, every, A = CONFIG.P2.DRAIN or 0, CONFIG.P2.DRAIN_EVERY or 0, S.act
        if S.phase ~= 2 or S.down or n <= 0 or every <= 0 or (A and A.kind == "wake") then S.drainAt = nil; return end
        if not S.drainAt then S.drainAt = S.t + every; return end
        if S.t < S.drainAt or S.hidden or S.rush or (A and (A.kind == "white" or A.kind == "last")) then return end
        S.drainAt = (S.t - S.drainAt < 0.5) and S.drainAt + every or S.t + every
        local old = S.hp
        S.hp = max(0, old - n)
        S.taken = S.taken + n
        S.hurtT, S.lastHurtT, S.drainT = S.t, S.t, S.t
        -- standing, walking and running he coughs it up; in the middle of a move it bursts out of his body
        local f, h = S.face, (J.headA or 0) * D2R
        local x, y = K.W(J.nx + 9 * cos(h) + 2 * sin(h), J.ny - 9 * sin(h) + 2 * cos(h))
        local a = rand(-28, 8)
        local g = A and S.G and S.G.seg.upper
        if g then local k = rand(0.15, 0.8); x, y, a = lerp(g[1], g[3], k), lerp(g[2], g[4], k), rand(110, 200) end
        K.gore(x, y, rand(0.75, 0.95), (f > 0) and a or 180 - a)
        K.bleed(x, y, 2, g and -f or f, 0.2)
        K.glitch(0.5)
        playCues(CONFIG.CUE_DRAIN)
        if floor(S.hp / 100) ~= floor(old / 100) then log(string.format("[Yoru] he bleeds out: health %d of %d", floor(S.hp + 0.5), K.fullHealth())) end
        if S.hp <= 0 then K.die() end
    end
end

---------------------------------------------------------------------
-- 29. AT 0 HEALTH (in his second phase, see 33) HE FALLS FLAT ON HIS FACE. He still stands for a moment and coughs up blood, his head sinks, then he tips over his toes like a
--     felled tree (all of him is turned as he stands there, see K.fallen: so his clothes stay on him). He hits the ground, blood bursts out of him everywhere, the sword slips out of
--     his hand. There is blood all over him, he spits some more, then nothing moves any more. He stays lying there until any button brings him back
---------------------------------------------------------------------
do
    local D = { a = 0, c = 1, s = 0, px = 14, dx = 0, dy = 0, v = 0 }     -- how far he has fallen; v = how quickly the air passes him
    local Q = { q = 0, hit = nil, cough = 0, tw = 0, n = 0 }              -- the clock of the fall, when he hit the ground, his coughs, how much he twitches
    local FLAT = 90.6                                                     -- (the front of him is a straight line: like this his face touches the ground first)
    local FRONT = { { 14, 0 }, { 14, 60 }, { 14, 118 }, { 13, 150 } }     -- the points of his front that can touch the ground (his face and his hand come to it)
    local function mouth()
        local h = J.headA * D2R
        local x, y = J.nx + 13 * cos(h) + 3 * sin(h), J.ny - 13 * sin(h) + 3 * cos(h)
        if S.fell then x, y = K.fallen(x, y) end
        return K.W(x, max(y, 2))
    end
    -- THE BLOOD ALL OVER HIM (tools/draw_fallen.py drew it on him just as he lies there) and the pool under him: one picture, in front of him and of the edge of the ground
    local soak
    local function soaked(al)
        if al < 0.02 or CONFIG.DIE_SOAK <= 0 then
            if soak then ecall(soak.e, "setSortingLayer", "Default", soak.ord); give(soak); soak = nil end
            return
        end
        if not soak then
            soak = take("gored")
            if not soak then return end
            BUD.n = BUD.n + 1
            ecall(soak.e, "setSortingLayer", "FrontGroundItem", soak.ord)
        end
        local E, f = EFFECT.gored, S.face
        local m = E.px * PXM
        K.fine(soak, S.A.x + f * (E[1] / 2 - E.at[1]) * m, S.A.y + (E.at[2] - E[2] / 2) * m, 0, f * m / TEXEL, m / TEXEL, 1, 1, 1, al)
    end
    -- a point of his body, wherever it is now
    local function at(x, y)
        if S.fell then x, y = K.fallen(x, y) end
        return K.W(x, max(y, 2))
    end
    local function fan(x, y, size, up, late)                              -- (up: degrees from straight ahead; it is mirrored with him)
        if CONFIG.DIE_BLOOD > 0 then K.gore(x, y, size * CONFIG.DIE_BLOOD, (S.face > 0) and up or 180 - up, late) end
    end
    function K.die()
        if S.down then return end
        if S.act then K.endAct() end
        K.letAllGo(); K.drawOff(); K.night(0)                   -- (whatever he was doing: it is over, and the light comes back)
        S.down, S.downT, S.backT, S.fell, S.lost = true, S.t, nil, false, nil
        Q.q, Q.hit, Q.cough, Q.tw, Q.n = 0, nil, 0, 0, 0
        D.a, D.c, D.s, D.dx, D.dy, D.v, D.still, D.jolt = 0, 1, 0, 0, 0, 0, false, nil
        S.wantVx = 0
        K.fire(0)                                               -- (the fire goes out)
        if CONFIG.BAN_ENDS then K.banEnd() end
        S.n.deaths = S.n.deaths + 1
        if J.nx then local x, y = mouth(); fan(x, y, 1.05, 14); K.bleed(x, y, 1, S.face, 0.6, 0.07) end
        K.hitStop(0.09); K.shake(0.10, 0.25); K.glitch(1.0)
        playCues(CONFIG.CUE_DOWN)
        log("[Yoru] his health is at 0: he falls flat on his face. Press any button to bring him back")
    end
    function K.revive(why)
        if not S.down or S.backT or not Q.hit or Q.q < Q.hit + CONFIG.REVIVE_AFTER then return end
        S.backT = S.t
        -- his afterimages come together again
        local x, y, f = S.A.x, S.A.y, S.face
        K.copyAt("c_cutB", x - 1.0, y, 1, 0.5, 0.6, 0, 7, 0)
        K.copyAt("c_cutA", x + 1.0, y, -1, 0.5, 0.6, 0, -7, 0)
        K.copyAt("c_stand", x, y, f, 0.6, 0.9)
        playCues(CONFIG.CUE_BACK)
        log("[Yoru] he is back (" .. why .. ")")
    end
    -- the pose, and how far he has fallen; called each picture while he is down
    function K.downStep()
        if S.backT then
            local k = (S.t - S.backT) / 0.45
            K.glitch(1.0)
            soaked(1 - k / 0.35)
            if k < 0.35 then S.body = clamp(1 - k / 0.35, 0.05, 1); T.quick = 0; return end        -- what lies there breaks up...
            if S.bare or S.fell then                                                                 -- ...and he stands there, as he was at the start, with the cloth before his face
                S.fell, S.lost, S.freshCloth = nil, nil, true
                K.headUp(false)
                K.setPhase(1); K.swordOut(false)
            end
            T.quick = 9
            S.body = clamp((k - 0.35) / 0.5, 0.05, 1)
            if k >= 1 then
                S.down, S.backT, S.hidden, S.body = false, nil, false, 1
                S.hp, S.hurtT, S.safeT = CONFIG.HEALTH, -99, S.t + 1.0
                S.n.revives = S.n.revives + 1
                S.usedT = S.t
            end
            return
        end
        local dt, f = S.dt, S.face
        local F1, F2 = CONFIG.DIE_FALL[1], max(0.05, CONFIG.DIE_FALL[2])
        local q = Q.q + dt
        if S.air and q > F1 + 0.6 * F2 and not Q.hit then q = F1 + 0.6 * F2 end                     -- (in the air he only turns over halfway: the rest when he has the ground under him)
        Q.q = q
        local sink = easeIO(q / F1)                                                                  -- his head and his arms sink
        local u = clamp((q - F1) / F2, 0, 1)                                                         -- how far he is in his fall
        local a = FLAT * (0.10 * u + 0.90 * u ^ 2.5)                                                 -- (slowly over the edge, then quicker and quicker)
        local z = Q.hit and q - Q.hit or -1                                                          -- since he hit the ground
        if z >= 0 then a = FLAT - ((z < 0.17) and 3.6 * sin(pi * z / 0.17) or (z < 0.29) and 1.1 * sin(pi * (z - 0.17) / 0.12) or 0) end
        -- THE POSE, as if he still stood: first he sways with his head low, then he is stretched out, his near arm flung ahead of him
        local e = easeIO(u * 1.05)
        Q.tw = Q.tw * max(0, 1 - 7 * dt)
        K.stance(lerp(22, 5, e), lerp(-26, -7, e), lerp(lerp(2, 9, sink), 0, e), lerp(lerp(2, 13, sink), 0, e) - 5 * Q.tw, 1)
        T.f1p, T.f2p = -46 * e, -58 * e
        T.head = lerp(26 * sink, -2, e) - 9 * Q.tw
        T.a1, T.r1 = lerp(lerp(14, 26, sink), 166, e), lerp(66, 65, e)
        local g = clamp(z / 0.10, 0, 1)                                                              -- (his far arm hangs down as he falls; the ground throws it ahead of him too)
        T.a2, T.r2 = lerp(lerp(lerp(4, 16, sink), 118, e), 172, g), lerp(lerp(60, 50, e), 58, g)
        T.b, T.gk = lerp(lerp(50, 30, sink), 89, e) + a, S.lost and 0 or 1
        T.sc = 38 * e
        T.quick = (g > 0 and z < 0.3) and 9 or (u > 0) and 3.4 or 1.5
        if u > 0 or z >= 0 then
            if not S.fell then K.headUp(S.bare) end                                                  -- (his head lies on his sleeve, not under it)
            S.fell = D
            D.a, D.c, D.s = a, cos(a * D2R), sin(a * D2R)
            D.dx = -CONFIG.DIE_SLIDE / PXM * easeIO(u)
            D.v = (z < 0) and 5.5 * u * u or lerp(-3.0 * min(1, z / 0.08), -1.15, clamp((z - 0.12) / 0.25, 0, 1))     -- (then his clothes come down on him by their own weight)
            -- he lies on whatever of him is the lowest
            local low = 99
            for i = 1, 4 do low = min(low, -(FRONT[i][1] - D.px) * D.s + FRONT[i][2] * D.c) end
            if J.nx then
                local h = J.headA * D2R
                low = min(low, -(J.nx + 14 * cos(h) + 12 * sin(h) - D.px) * D.s + (J.ny - 14 * sin(h) + 12 * cos(h)) * D.c)
            end
            D.dy = D.dy + (max(0, -low) - D.dy) * perTick(0.5, dt)
        end
        -- BLOOD: he coughs it up, it runs out of him as he falls
        if Q.n == 0 and q > 0.26 then Q.n = 1; local x, y = mouth(); fan(x, y, 0.75, -24); K.bleed(x, y, 1, f, -0.4, 0.07); playCues(CONFIG.CUE_SPIT) end
        if Q.n == 1 and u > 0.30 then Q.n = 2; local x, y = at(-6, 150); fan(x, y, 0.8, 128) end
        if Q.n == 2 and u > 0.66 then Q.n = 3; local x, y = at(4, 100); fan(x, y, 0.7, 96) end
        if u >= 1 and not Q.hit then
            -- HE HITS THE GROUND
            Q.hit = q
            D.jolt, D.v = 0.9, 0
            local x, y = S.A.x, S.A.y
            K.hitStop(0.07); K.shake(0.17, 0.40); K.kick(0, -0.12)
            for i = -1, 1 do K.dustAt(x + f * (0.55 + 0.75 * i), y, 1, 1.1) end
            local mx, my = mouth()
            fan(mx, my, 1.15, 38); K.bleed(mx, my, 1, f, 1.4, 0.09)
            local bx, by = at(8, 142); fan(bx, by, 1.0, 76, 0.05)
            bx, by = at(8, 84); fan(bx, by, 0.9, 112, 0.11)
            playCues(CONFIG.CUE_FALL)
            -- the sword slips out of his hand
            if S.sword and not S.slide then
                local gx, gy, b = K.guardAt()
                gx, gy = K.fallen(gx, gy)
                S.lost = { x = gx, y = gy, b = b - D.a, vx = 330, vy = 90, vb = -160 }
            end
        end
        local L = S.lost
        if L and not L.rests then
            -- (it jumps once, slides a little and lies flat: its guard keeps it a bit off the ground)
            L.vy = L.vy - 1170 * dt
            L.x, L.y, L.b = L.x + L.vx * dt, L.y + L.vy * dt, L.b + L.vb * dt
            local tip = L.y - 111 * cos(L.b * D2R)
            if L.y < 6 then
                L.y = 6
                if L.vy < -90 then L.vy = -0.38 * L.vy; playCues(CONFIG.CUE_CLACK) else L.vy = 0 end
            end
            if tip < 2 then L.b = L.b + min(4, (2 - tip) * 0.5); L.vb = max(L.vb, 30) elseif tip > 4 and L.y <= 6.5 then L.vb = L.vb - 900 * dt end
            L.vx, L.vb = L.vx * max(0, 1 - 5.5 * dt), L.vb * max(0, 1 - 5 * dt)
            if z > 1.3 then L.rests = true end
        end
        -- he spits some more, and his body jerks each time
        local C = CONFIG.DIE_COUGHS
        local w = C[Q.cough + 1]
        if z >= 0 and w and z >= w then
            Q.cough = Q.cough + 1
            Q.tw = 1 / Q.cough
            local x, y = mouth()
            fan(x + f * 0.05, y + 0.04, 1.02 - 0.14 * Q.cough, 52); fan(x + f * 0.05, y + 0.02, 0.70 - 0.10 * Q.cough, 24, 0.05); K.bleed(x, y, 1, f, 1.3, 0.09)
            playCues(CONFIG.CUE_SPIT)
        end
        if z > 0.45 then local k = clamp((z - 0.45) / max(0.01, CONFIG.DIE_SOAK), 0, 1); soaked(k * k * (3 - 2 * k)) end     -- (as soon as his coat has come down on him)
        if not w and z > 1.2 and Q.tw < 0.02 then D.still = true end                              -- (from now on nothing of him moves)
        if CONFIG.REVIVE_TIME > 0 and z > CONFIG.REVIVE_TIME then K.revive("by himself") end
    end
end

---------------------------------------------------------------------
-- 30. WHICH ACTION GOES ON, AND WHAT COMES NEXT
---------------------------------------------------------------------
function K.actStep()
    K.echoStep(); K.flyStep()
    if S.down then K.downStep(); return end
    local A = S.act
    if not A then
        -- the sword goes back when nothing happens for a while
        if S.phase == 2 and not CONFIG.P2.SHEATHE then return end
        if S.sword and S.t - S.usedT > CONFIG.SHEATHE_AFTER and not S.air and not S.auto then K.startSheathe(); A = S.act
        elseif S.sword and S.auto and S.t - S.usedT > CONFIG.SHEATHE_AFTER * 2 and not S.air then K.startSheathe(); A = S.act end
        if not A then return end
    end
    local k = A.kind
    local more = S.dt * (S.F.swift - 1)
    if more > 0 and k ~= "wake" and k ~= "sit" and k ~= "rampage" and k ~= "white" and k ~= "last" then
        -- (his second phase: the time of everything he does goes by quicker)
        A.t0 = A.t0 - more
        if A.c0 then A.c0 = A.c0 - more end
        if A.p0 then A.p0 = A.p0 - more end
    end
    if k == "slash" then K.slashStep(A)
    elseif k == "dash" then K.dashStep(A)
    elseif k == "draw" then K.drawStep(A)
    elseif k == "storm" then K.stormStep(A)
    elseif k == "sheathe" then sheatheStep(A)
    elseif k == "sit" then K.sitStep(A)
    elseif k == "rampage" then K.rampageStep(A)
    elseif k == "white" then K.whiteStep(A)
    elseif k == "last" then K.lastStep(A)
    elseif k == "wake" then K.wakeStep(A)
    else K.endAct() end
end
do
    -- (in his second phase RAMPAGE stands in the place of DRAW and AIR CUTS in the place of STORM, see 36 and 37)
    local START = {
        slash = function(R) K.startSlash(R) end, dash = function(R) K.startDash(R) end,
        draw = function(R) if S.phase == 2 then K.startRampage(R) else K.startDraw(R) end end,
        storm = function(R) if S.phase == 2 then K.startSit(R) else K.startStorm() end end,
        white = function(R) K.askWhite(R) end,
    }
    local SEEK = { slash = CONFIG.SLASH_SEEK, dash = CONFIG.DASH_MAX * CONFIG.P2.DASH_FAR, draw = CONFIG.RAMPAGE_FAR, storm = CONFIG.SIT_FAR, white = CONFIG.WHITE_FAR }
    -- begins a move if he is free for it; else it is kept for a moment and comes right after
    function K.ask(name)
        local A = S.act
        if (A and not A.free) or S.air and name ~= "slash" and name ~= "dash" then S.next, S.nextT = name, S.t; return end
        if S.t < (S.cd[name] or 0) then
            if S.cd[name] - S.t < 0.6 then S.next, S.nextT = name, S.t
            elseif S.t - (S.cdLogT or -9) > 0.8 then S.cdLogT = S.t; log(string.format("[Yoru] %s: not ready yet (%.1f s)", name, S.cd[name] - S.t)) end
            return
        end
        S.next = nil
        if A then K.endAct() end
        START[name](K.seek(SEEK[name]))
    end
    function K.nextStep()
        local n = S.next
        if not n then return end
        if S.t - S.nextT > 0.75 then S.next = nil; return end
        local A = S.act
        if (A and not A.free) or S.t < (S.cd[n] or 0) or (S.air and n ~= "slash" and n ~= "dash") then return end
        S.next = nil
        K.ask(n)
    end
end

---------------------------------------------------------------------
-- 31. AUTO: he fights on his own. Calm: he walks up to somebody, waits a moment with a hand on the sword, and is suddenly somewhere else
---------------------------------------------------------------------
function K.wander()
    S.home = S.home or S.A.x
    if not S.goalX or S.t > (S.wanderT or 0) or abs(S.goalX - S.A.x) < 0.4 then
        S.goalX = S.home + rand(-6, 6)
        S.wanderT = S.t + rand(5, 9)
    end
    local dx = S.goalX - S.A.x
    if abs(dx) < 0.4 then S.wantVx = 0 else S.wantFace = (dx > 0) and 1 or -1; S.wantVx = S.wantFace * CONFIG.WANDER_SPEED end
end
function K.aiStep()
    if not S.auto or S.down or (S.act and S.act.kind ~= "sheathe") then return end
    local R = K.findTarget(CONFIG.AUTO_SEEK, true)
    if not R then K.wander(); return end
    S.home = S.A.x
    local d = abs(R.x - S.A.x)
    K.faceTo(R.x)
    if d > 8 then S.wantVx = (S.wantFace or S.face) * CONFIG.RUN_SPEED * S.F.pace
    elseif d > 3.4 then S.wantVx = (S.wantFace or S.face) * CONFIG.WALK_SPEED * S.F.pace
    else S.wantVx = 0 end
    if S.t < (S.aiT or 0) or d > CONFIG.DRAW_FAR then return end
    local z = math.random()
    local W = (S.phase == 2) and CONFIG.P2.AUTO_WAIT or CONFIG.AUTO_WAIT
    S.aiT = S.t + rand(W[1], W[2])
    -- (his second phase: the white cut only now and then)
    if S.phase == 2 and S.t >= (S.cd.white or 0) and S.t - (S.whiteT or 0) > CONFIG.WHITE_AUTO and math.random() < 0.4 then S.whiteT = S.t; K.ask("white"); return end
    if d > 3.4 then
        if z < 0.30 and S.t >= S.cd.draw then K.ask("draw")
        elseif (z < 0.45 or (z < 0.75 and S.life.n > 2)) and S.t >= S.cd.storm then K.ask("storm")      -- (more often when there are many of them)
        elseif z < 0.75 then K.ask("dash")
        elseif d < CONFIG.SLASH_SEEK then K.ask("slash") end
    elseif z < 0.62 then K.ask("slash")
    elseif z < 0.84 then K.ask("dash")
    elseif S.t >= S.cd.draw then K.ask("draw") end
end

---------------------------------------------------------------------
-- 32. YOUR CONTROL: the joystick and the buttons
---------------------------------------------------------------------
do
    local B = {}                                            -- the buttons pressed just now (one table, filled again each time)
    local MOVES = { "slash", "dash", "draw", "storm", "white" }
    local FORM = CONFIG.BUTTON_FORM
    function K.controlStep()
        K.padElements()
        local jx, jy = K.stick()
        local any = false
        for i = 1, seqLen(CONFIG.BUTTONS) do
            local n = CONFIG.BUTTONS[i]
            -- (a button that is not on your screen now is only looked at now and then: should the game show it all the same, it does what stands in its place)
            if not FORM[n] or FORM[n] == S.phase or S.frame % 3 == i % 3 then B[n] = K.pressed(n) else B[n] = false end
            any = any or B[n]
        end
        if B.rampage then B.draw = true end
        if B.aircuts then B.storm = true end
        if S.down then
            S.wantVx = 0
            if any then K.revive("a button was pressed") end
            return
        end
        local moved = abs(jx) > CONFIG.JOY_DEAD or abs(jy) > CONFIG.JOY_DEAD
        if B.run then
            -- (you see and hear it: he flickers for a moment)
            S.running = not S.running
            K.glitch(0.8)
            playCues(CONFIG.CUE_GLITCH); playCues(CONFIG.CUE_BLINK)
            log("[Yoru] RUN " .. (S.running and "on: the joystick makes him run" or "off: he walks"))
        end
        if B.auto then
            S.auto = not S.auto
            S.wantVx, S.next = 0, nil
            K.glitch(0.8); playCues(CONFIG.CUE_GLITCH)
            log("[Yoru] AUTO " .. (S.auto and "on: he fights on his own" or "off: you have control"))
        elseif S.auto and (moved or any) then
            S.auto, S.wantVx = false, 0
            log("[Yoru] you have control. Press AUTO to let him fight on his own")
        end
        if not S.auto then
            -- he walks, slowly or at his own pace; with RUN on he runs. The joystick let go: he stops
            S.wantVx = 0
            if abs(jx) > max(CONFIG.JOY_DEAD, CONFIG.JOY_FLAT * abs(jy)) then
                local f = (jx > 0) and 1 or -1
                local p = clamp((abs(jx) - CONFIG.JOY_DEAD) / (CONFIG.JOY_FULL - CONFIG.JOY_DEAD), 0, 1)
                local v
                if S.running then v = lerp(CONFIG.RUN_SPEED * CONFIG.RUN_LEAST, CONFIG.RUN_SPEED, p) else v = lerp(CONFIG.WALK_LEAST, CONFIG.WALK_SPEED, p) end
                S.wantVx, S.wantFace = f * v * S.F.pace, f
            end
            if B.jump or (CONFIG.JOY_JUMP and jy > CONFIG.JOY_UP and not S.stickUp) then K.jump() end
            S.stickUp = jy > CONFIG.JOY_UP
            for i = 1, 5 do if B[MOVES[i]] then K.ask(MOVES[i]); break end end
        end
        K.nextStep()
    end
end
