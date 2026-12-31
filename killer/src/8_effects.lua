---------------------------------------------------------------------
-- 19. WHAT HIS WEAPONS LEAVE IN THE AIR. tools/light.py and tools/draw_fx.py drew all of it (one pixel of a picture is one pixel of him, 2_effects.lua has the sizes). Each of them is one
--     hidden picture, taken from its small pool and given back.
--     A cut has three moments: a thick white crescent, complete at once and quite still for a moment - only two lines of light left on black ink - torn ink that falls apart.
--     Where it hits: a jagged star, a long needle of light through the one he hit, a ball of fire for a blink of an eye, burning splinters that fly on, chips of light that hang in the air
---------------------------------------------------------------------
S.big = {}                                                  -- everything that is in the air just now
do
    local STEP = {}                                         -- how each kind of them moves on
    local BLUE, DEEP, INKY = CONFIG.GOLDEN_BLUE, CONFIG.GOLDEN_DEEP, { 0.10, 0.11, 0.19 }
    -- (when he hits somebody everything stands still for a moment. These go on meanwhile: the star shoots open, fire flies on, the last beam stands there)
    local GOES_ON = { star = true, needle = true, blast = true, sparks = true, glow = true, flakes = true, smoke = true, giant = true }
    -- light is sent as exactly as possible (in little steps, like his pieces, it would look like paper)
    function K.fine(c, x, y, a, sx, sy, r, g, b, al)
        if not (fin(x) and fin(y) and fin(a) and fin(sx) and fin(sy)) then return end
        if c.px == nil or abs(x - c.px) > 0.004 or abs(y - c.py) > 0.004 then c.px, c.py = x, y; sendPos(c.e, x, y) end
        if c.pa == nil or abs(a - c.pa) > 0.4 then c.pa = a; sendAng(c.e, a) end
        if c.sx == nil or abs(sx - c.sx) > abs(c.sx) * 0.008 or abs(sy - c.sy) > abs(c.sy) * 0.008 then c.sx, c.sy = sx, sy; setScale(c.e, sx, sy) end
        sprColor(c, r, g, b, al)
        if c.vis ~= true then sprShow(c) end
    end
    -- a picture is laid down so that its own point (EFFECT[..].at, or its middle) lies at (x, y). mx, my = metres for one pixel of it (less than 0: mirrored), rot = degrees
    local function pin(q, x, y, rot, mx, my, r, g, b, al)
        local E = EFFECT[q.kind]
        local at = E.at
        if at then
            local ox, oy = (E[1] / 2 - at[1]) * mx, (at[2] - E[2] / 2) * my
            local a = rot * D2R
            local co, si = cos(a), sin(a)
            x, y = x + ox * co - oy * si, y + ox * si + oy * co
        end
        K.fine(q.c, x, y, rot, mx / TEXEL, my / TEXEL, r, g, b, al)
    end
    K.pin = pin
    -- a new one of a kind, for `life` seconds, `wait` seconds from now. When all pictures of that kind are in use the oldest one is taken
    local function new(kind, life, wait)
        local list = S.big
        if seqLen(S.pool[kind]) == 0 then
            -- (what his clone has of it goes first)
            local bi, bt, ci, ct = nil, 1e9, nil, 1e9
            for i = 1, seqLen(list) do
                local q = list[i]
                if q.kind == kind and q.t0 < bt then bi, bt = i, q.t0 end
                if q.c2 and q.k2 == kind and q.t0 < ct then ci, ct = i, q.t0 end
            end
            if ci then give(list[ci].c2); list[ci].c2 = nil elseif bi then K.dropFx(list, bi) elseif kind == "disc" then K.twinPool() elseif kind == "whirlB" then K.tearOff() end
        end
        local c = take(kind)
        if not c then return nil end
        local q = c.q                                       -- (every picture keeps one record and uses it again and again)
        if not q then q = {}; c.q = q end
        q.c, q.kind, q.life, q.real, q.blue, q.step = c, kind, max(0.01, life), GOES_ON[kind] or false, S.gold and true or false, STEP[kind]
        q.t0 = (q.real and S.real or S.t) + (wait or 0)
        list[seqLen(list) + 1] = q
        return q
    end
    -- ITS COLOUR: white (in his golden form pale blue). k = how far it has gone out: 0 = not at all, 0.5 = violet (deep blue), 1 = nearly black
    local function cool(q, k)
        if q.blue then
            local z = clamp(k * 2, 0, 1)
            local r, g, b = lerp(BLUE[1], DEEP[1], z), lerp(BLUE[2], DEEP[2], z), lerp(BLUE[3], DEEP[3], z)
            z = 1 - 0.85 * clamp(k * 2 - 1, 0, 1)
            return r * z, g * z, b * z
        end
        local r, g, b = 1, 1, 1
        if k > 0 and k < 0.5 then k = k * 2; r, g, b = lerp(1, 0.52, k), lerp(1, 0.58, k), lerp(1, 0.95, k)
        elseif k >= 0.5 then k = min(1, k * 2 - 1); r, g, b = lerp(0.52, 0.10, k), lerp(0.58, 0.11, k), lerp(0.95, 0.24, k) end
        return r, g, b
    end
    local function out(k) return 1 - (1 - clamp(k, 0, 1)) ^ 2.4 end      -- (quick at once, then slower)
    -- how a swing goes: quick at once, slower at its end
    function K.swing(q) return 1 - (1 - q) ^ 2.2 end

    -- A CUT ROUND A POINT: it runs with his weapon from the angle b0 to b1 (0 = down, 90 = ahead, 180 = up) in T seconds, stands for `hold` seconds and is gone `fade` seconds later.
    -- r = how far out its sharp edge is (metres)
    function K.arc(kind, x, y, dir, b0, b1, T, hold, fade, r, al, wait)
        if not (fin(x) and fin(y)) then return end
        T = max(0.001, T)
        local q = new(kind, T + hold + fade, wait)
        if not q then return end
        q.x, q.y, q.dir, q.b0, q.b1, q.T, q.hold, q.fade, q.r, q.al, q.left, q.wx = x, y, dir, b0, b1, T, hold, max(0.01, fade), r, al or 1, (b1 > b0) == (dir > 0), nil
        q.n = nil
        if kind ~= "cutM" and kind ~= "cutK" and (al or 1) > 0.4 then q.c2, q.k2, q.M = K.twinTake("cutA"), "cutA", S.twin.M end      -- (his clone cuts at the same moment, in ink; M: the mirror as it stands now. It may move on while the cut still fades)
        return q
    end
    -- the cut of his clone: the same one flipped, black. th = the angle at which the head of HIS cut is, r = how far out it is
    local TW = {}
    local function twinArc(q, x, y, th, left, r, al)
        local M, E, C = q.M, EFFECT.cutA, CONFIG.TWIN_COLOR
        TW.kind, TW.c = "cutA", q.c2
        left = not left
        pin(TW, 2 * M - x, y, 180 - th - (left and E.head or 180 - E.head), left and r / E.r or -r / E.r, r / E.r, C[1], C[2], C[3], al)
    end
    local function arcStep(q, age)
        local E = EFFECT[q.kind]
        if q.n then                                         -- (a wheel: he rolls over in the air. Its head is always at the tip of his weapon n, its middle in the middle of his body)
            local mx, my = K.W(0, S.flip and S.flip.h or 118)
            local tx, ty = K.onWeapon(q.n, 1)
            tx, ty = tx - mx, ty - my
            local m = clamp(sqrt(tx * tx + ty * ty), 1.2, 3.2) / E.r
            local r, g, b = cool(q, 0)
            local th, al = atan2(ty, tx) / D2R, q.al * clamp(age / 0.05, 0, 1) * (1 - clamp((age - q.T) / q.fade, 0, 1))
            pin(q, mx, my, th - (q.left and E.head or 180 - E.head), q.left and m or -m, m, r, g, b, al)
            if q.c2 then twinArc(q, mx, my, th, q.left, m * E.r, al) end
            return
        end
        local k = K.swing(clamp(age / q.T, 0, 1))
        if k < 0.5 then return end                          -- (it comes when the weapon is well on its way: before that it would lie behind his back)
        local b = lerp(q.b0, q.b1, k)
        local th = (q.dir > 0) and b - 90 or 270 - b        -- the angle in the world at which its head is
        local z = clamp((age - q.T - q.hold) / q.fade, 0, 1)
        local m = q.r / E.r * (0.95 + 0.05 * k)
        local x, y, al = q.x, q.y, q.al * (1 - z * z)
        if q.wx then                                        -- (he is still flying: it flies with him until he is there)
            x, y = x + S.A.x - q.wx, y + S.up
            if (abs(S.A.x - q.wx) < 0.03 and S.up < 0.01) or (S.ride and (S.A.x - q.wx) * (S.vx or 0) >= 0) then q.x, q.y, q.wx = x, y, nil end
        end
        if q.kind == "cutK" then
            -- torn ink: it flies off a little and sinks
            m = m * (1 + 0.10 * out(age / q.life)); y = y - 0.10 * z
            pin(q, x, y, th - (q.left and E.head or 180 - E.head), q.left and m or -m, m, 1, 1, 1, al)
            return
        end
        local r, g, b_ = cool(q, (q.kind == "cutM" and q.blue) and 0.35 + 0.3 * z or 0.45 * z)      -- (in his golden form the two lines that are left of it are deep blue)
        pin(q, x, y, th - (q.left and E.head or 180 - E.head), q.left and m or -m, m, r, g, b_, al)
        if q.c2 then twinArc(q, x, y, th, q.left, m * E.r, al) end
    end
    STEP.cutA, STEP.cutB, STEP.cutM, STEP.cutK = arcStep, arcStep, arcStep, arcStep
    -- A whole cut of his, all its three moments. thin: the slim, quick one; ink: how much of it is left behind (0 = none)
    -- wait: it starts so many seconds from now (less than 0: it has been running for a moment). land: he is in the middle of a leap or a dash that ends at this x
    function K.slash(x, y, dir, b0, b1, T, r, thin, hold, ink, wait, land)
        ink, wait = ink or 1, wait or 0
        local over_ = wait + T + hold
        local q = K.arc(thin and "cutB" or "cutA", x, y, dir, b0, b1, T, hold, thin and 0.12 or 0.03, r, 1, wait)
        if q then q.wx = land end
        if ink <= 0 then return end
        if not thin then q = K.arc("cutM", x, y, dir, b0, b1, 0, 0.08, 0.05, r, 1, over_); if q then q.wx = land end end
        q = K.arc("cutK", x, y, dir, b0, b1, 0, 0.06, 0.28, r, ink, over_ + (thin and 0.02 or 0.08))
        if q then q.wx = land end
        local b = lerp(b0, b1, rand(0.62, 0.88)) * D2R
        local way = ((b1 > b0) and 1 or -1)                 -- (the way the weapon goes there)
        local vx, vy = cos(b) * way * dir * 1.6, sin(b) * way * 1.6
        K.ribbon(x + sin(b) * dir * r * 0.84, y - cos(b) * r * 0.84, 0.50 + 0.24 * r, dir, 0.42, vx, vy, over_ + 0.10)
        b = lerp(b0, b1, 0.97) * D2R
        K.flakesAt(x + sin(b) * dir * r * 0.90, y - cos(b) * r * 0.90, 0.75 + 0.36 * r, 0.50, vx * 0.6, wait + T + hold * 0.6)
    end
    -- THE SAME CUT LYING IN THE AIR, seen flat, turned any way (the scythe in his golden form): (x, y) = the middle of its circle, rot = how it is turned (degrees), flat = how round it is seen
    -- (1 = a circle), side = 1 or -1: which way round it runs
    local function sickleStep(q, age)
        local m = q.r / EFFECT[q.kind].r * lerp(0.84, 1, out(age / 0.05))
        local r, g, b = cool(q, (q.kind == "cutM" and q.blue) and 0.35 or 0)
        pin(q, q.x, q.y, q.rot, m * q.side, m * q.flat, r, g, b, (q.kind == "cutM") and 1 - (age / q.life) ^ 2 or 1)
    end
    function K.sickle(x, y, r, flat, rot, side, hold, wait)
        if not (fin(x) and fin(y)) then return end
        for i = 1, 2 do
            local q = new((i == 1) and "cutA" or "cutM", (i == 1) and hold or 0.12, (wait or 0) + ((i == 1) and 0 or hold))
            if q then q.step, q.x, q.y, q.r, q.flat, q.rot, q.side = sickleStep, x, y, r, flat, rot, side end
        end
    end

    -- A STAB: a spear of light that starts at (x, y) and has its tip `len` metres further; up = degrees above the ground. k: 1 = as thick as it is painted. When it goes out a thin one gets as thin as
    -- a hair, a thick one trembles and falls apart
    function K.stab(x, y, dir, up, len, k, hold, fade, wait)
        if not (fin(x) and fin(y)) then return end
        k = k or 1
        if k < 0.6 and K.twinHere() and seqLen(S.pool.thrust) == 0 then return end      -- (his clone has the second picture just now)
        local q = new("thrust", hold + fade, wait)
        if not q then return end
        q.x, q.y, q.a, q.len, q.k, q.hold, q.flip, q.thin = x, y, (dir > 0) and up or 180 - up, len, k, hold, (rand(0, 1) < 0.5) and -1 or 1, k < 0.6
        if k >= 0.4 then q.c2, q.k2, q.M = K.twinTake("thrust"), "thrust", S.twin.M end
    end
    function STEP.thrust(q, age)
        local z = clamp((age - q.hold) / (q.life - q.hold), 0, 1)
        local r, g, b = cool(q, z * 0.6)
        local x, y = q.x, q.y
        local mx, my = q.len / EFFECT.thrust.long * lerp(0.45, 1, out(age / 0.04)), PXM * q.k * q.flip * lerp(1, 0.25, z)
        if z > 0 and not q.thin then                        -- (it flies on a little)
            local a, go = q.a * D2R, 0.35 * out(z)
            x, y = x + cos(a) * go, y + sin(a) * go
            if floor(age / 0.034) % 2 == 1 then my = -my * 0.6 end
        end
        pin(q, x, y, q.a, mx, my, r, g, b, 1 - z * z)
        if q.c2 then local C = CONFIG.TWIN_COLOR; TW.kind, TW.c = "thrust", q.c2; pin(TW, 2 * q.M - x, y, 180 - q.a, mx, my, C[1], C[2], C[3], 1 - z * z) end
    end

    -- THE ARMS OF THE BARRAGE: his forearm with the stiletto, torn off in lines of speed (tools/jab.py; two of its pixels are one of his). (x, y) = his shoulder, up = degrees above the ground (90 = level)
    local jabs = 0
    function K.jabAt(x, y, dir, aim, life)
        if not (fin(x) and fin(y)) then return end
        local q = new("jab", life)
        jabs = jabs + 1
        local his = K.twinHere() and jabs % 2 == 0          -- (every other one belongs to his clone)
        if his then x, dir = 2 * S.twin.M - x, -dir end
        if q then q.x, q.y, q.dir, q.a, q.i, q.ink = x, y, dir, (aim - 90) * dir, rand(0.16, 0.30), his end
    end
    function STEP.jab(q, age)
        local k = age / q.life
        local a, go = q.a * D2R, q.i + 0.10 * out(k)        -- (it still flies a little)
        local B = q.ink and CONFIG.TWIN_COLOR or q.blue and CONFIG.WEAPON_BLUE
        pin(q, q.x + cos(a) * go * q.dir, q.y + sin(a) * go * q.dir, q.a, PXM / 2 * q.dir, PXM / 2, B and B[1] or 1, B and B[2] or 1, B and B[3] or 1, 1 - k ^ 3)
    end

    -- THE STAR on the one he hit. size = metres from one point to the other
    function K.star(x, y, size, life, wait)
        if not (fin(x) and fin(y)) then return end
        local q = new("star", life, wait)
        if q then q.x, q.y, q.size, q.a, q.flip = x, y, size, rand(-24, 24), (rand(0, 1) < 0.5) and -1 or 1 end
    end
    function STEP.star(q, age)
        -- (it goes out from its points inwards, white, then violet: a star that only got paler would hang there like a grey sheet. In his golden form it is pure white too, then it goes blue)
        local z = clamp((age / q.life - 0.55) / 0.45, 0, 1)
        local m = q.size / EFFECT.star.long * lerp(0.50, 1, out(age / 0.045)) * lerp(1, 0.36, z * z)
        local r, g, b = cool(q, 0.5 * z)
        if q.blue then r, g, b = lerp(1, r, z), lerp(1, g, z), 1 end
        pin(q, q.x, q.y, q.a, m * q.flip, m, r, g, b, 1 - z ^ 4)
    end
    -- ...and the long needle of light through him (ang: degrees in the world, len: metres, k: 1 = as thick as it is painted). It stands for a moment, then it gets as thin as a hair
    function K.needle(x, y, ang, len, life, wait, k)
        if not (fin(x) and fin(y)) then return end
        local q = new("needle", life, wait)
        if q then q.x, q.y, q.a, q.len, q.k = x, y, ang, len, k or 1 end
    end
    function STEP.needle(q, age)
        local k = age / q.life
        local z = clamp((k - 0.36) / 0.24, 0, 1)
        local r, g, b = cool(q, 0.42 * z)
        pin(q, q.x, q.y, q.a, q.len / EFFECT.needle.long * lerp(0.40, 1, out(age / 0.05)), PXM * q.k * lerp(1, 0.12, z), r, g, b, 1 - clamp((k - 0.72) / 0.28, 0, 1) ^ 2)
    end

    -- INK: a torn ribbon of it that flies on and falls, and a cloud of flakes that opens
    function K.ribbon(x, y, size, dir, life, vx, vy, wait)
        if not (fin(x) and fin(y)) then return end
        local q = new("rib1", life, wait)
        if q then q.x, q.y, q.size, q.dir, q.vx, q.vy, q.a, q.spin = x, y, size, dir * ((rand(0, 1) < 0.5) and -1 or 1), vx or 0, vy or 0, rand(-50, 50), rand(-90, 90) end
    end
    function STEP.rib1(q, age)
        local k = age / q.life
        local s = q.size * lerp(0.55, 1.08, out(k)) * PXM / TEXEL
        local far = (1 - (1 - k) ^ 2) * 0.5 * q.life
        K.fine(q.c, q.x + q.vx * far, q.y + q.vy * far - 1.3 * age * age, q.a + q.spin * age, s * q.dir, s * lerp(1, 0.45, k * k), 1, 1, 1, 1 - k ^ 2.4)
    end
    local function cloud(kind, x, y, size, life, vx, vy, wait)
        if not (fin(x) and fin(y)) then return end
        local q = new(kind, life, wait)
        if q then q.x, q.y, q.size, q.vx, q.vy, q.a, q.spin = x, y, size, vx or 0, vy or 0, rand(0, 360), rand(-40, 40) end
    end
    function K.flakesAt(x, y, size, life, vx, wait) cloud("flakes", x, y, size, life, vx, -0.35, wait) end
    function STEP.flakes(q, age)
        local k = age / q.life
        local s = q.size / (EFFECT.flakes[1] * TEXEL) * lerp(0.35, 1.12, out(k))
        K.fine(q.c, q.x + q.vx * (age - 0.5 * k * age), q.y + q.vy * age, q.a + q.spin * age, s, s, 1, 1, 1, 1 - k ^ 2.4)
    end
    -- CHIPS OF LIGHT: they are there at once, hang in the air, glitter, and sink a little
    function K.glowAt(x, y, size, life, wait) cloud("glow", x, y, size, life, 0, -0.10, wait) end
    function STEP.glow(q, age)
        local k = age / q.life
        local s = q.size / (EFFECT.glow[1] * TEXEL) * lerp(0.40, 1, out(age / 0.18)) * (1 + 0.12 * k)
        K.fine(q.c, q.x, q.y + q.vy * age, q.a + q.spin * 0.2 * age, s, s, 1, 1, 1, (1 - clamp((k - 0.45) / 0.55, 0, 1) ^ 1.6) * (0.80 + 0.20 * sin(S.real * 37 + q.a)))
    end

    -- FIRE: a ball of it for a blink of an eye, and burning splinters that fly on the way the weapon went (ang: degrees in the world. size = metres)
    function K.blastAt(x, y, size, life, wait) if fin(x) and fin(y) then local q = new("blast", life, wait); if q then q.x, q.y, q.size, q.a, q.flip = x, y, size, rand(-40, 40), (rand(0, 1) < 0.5) and -1 or 1 end end end
    function STEP.blast(q, age)
        local k = age / q.life
        local s = q.size / (EFFECT.blast[1] * TEXEL) * lerp(0.45, 1.08, out(k))
        local z = clamp((k - 0.45) / 0.55, 0, 1)
        K.fine(q.c, q.x, q.y, q.a, s * q.flip, s, 1, lerp(1, 0.55, z), lerp(1, 0.35, z), 1 - z * z)
    end
    function K.embersAt(x, y, ang, size, life, wait)
        if not (fin(x) and fin(y)) then return end
        local q = new("sparks", life, wait)
        if q then q.x, q.y, q.a, q.size, q.flip = x, y, ang, size, (rand(0, 1) < 0.5) and -1 or 1 end
    end
    function STEP.sparks(q, age)
        local k = age / q.life
        local go, E = out(k), EFFECT.sparks
        local m = q.size / (E[1] - E.at[1])
        local z = clamp((k - 0.4) / 0.6, 0, 1)
        local a = q.a * D2R
        pin(q, q.x + cos(a) * q.size * 0.30 * go, q.y + sin(a) * q.size * 0.30 * go - 0.7 * age * age, q.a, m * lerp(0.35, 1, go), m * q.flip * lerp(0.45, 1, go), 1, lerp(1, 0.45, z), lerp(1, 0.25, z), 1 - z ^ 1.6)
    end
    function K.sparksAt(x, y, size, life, wait) K.embersAt(x, y, rand(0, 360), size, life, wait) end
    function K.sparkAt(x, y, size) K.sparksAt(x, y, 0.9 * (size or 1), 0.17) end

    -- A FLAT RING of light round the point (x, y): its far half lies behind him, its near half in front of him. r = metres; flat: 1 = as it is painted, less = seen more from the side; tilt: degrees;
    -- grow: it starts small and has its size after so many seconds; turns: it spins; side: where its thick bright end is (1 = right, -1 = left)
    function K.ring(x, y, r, flat, tilt, hold, fade, grow, turns, wait, side)
        if not (fin(x) and fin(y)) then return end
        for i = 1, 2 do
            local q = new((i == 1) and "ringB" or "ringF", hold + fade, wait)
            if q then q.x, q.y, q.r, q.flat, q.tilt, q.hold, q.grow, q.turns, q.side = x, y, r, flat, tilt or 0, hold, grow or 0, turns or false, side or 1 end
        end
    end
    local function ringStep(q, age)
        local z = clamp((age - q.hold) / (q.life - q.hold), 0, 1)
        local m = q.r / EFFECT[q.kind].r * (1 + 0.06 * z)
        if q.grow > 0 then m = m * lerp(0.08, 1, out(age / q.grow)) else m = m * lerp(0.78, 1, clamp(age / 0.05, 0, 1)) end
        local n = q.turns and floor(age / 0.045) or 0
        local r, g, b = cool(q, z * 0.85)
        pin(q, q.x, q.y, q.tilt + (q.turns and ((n % 4 < 2) and 4 or -4) or 0), m * ((n % 2 == 1) and -q.side or q.side), m * q.flat, r, g, b, 1 - z ^ 1.6)
    end
    STEP.ringF, STEP.ringB = ringStep, ringStep
    -- THE WHIRL OF INK round his waist while the liquid takes its shape: torn strokes that run round him, the near half in front of him, the far half behind him. It goes with him; after T seconds
    -- it flies apart
    function K.whirl(T)
        for i = 1, 2 do local q = new((i == 1) and "whirlB" or "whirlF", T + 0.12); if q then q.T, q.out, q.x, q.y = T, 0.12, nil, nil end end
    end
    -- he shoots off: it bursts at once, and where he was
    function K.whirlEnd()
        for i = 1, seqLen(S.big) do
            local q = S.big[i]
            if (q.kind == "whirlF" or q.kind == "whirlB") and not q.x then
                q.x, q.y = S.A.x, S.A.y + S.up
                q.T, q.out = min(q.T, S.t - q.t0), 0.09
                q.life = q.T + q.out
            end
        end
    end
    local function whirlStep(q, age)
        local z = clamp((age - q.T) / q.out, 0, 1)
        local n = floor(age / 0.038)
        local m = PXM * CONFIG.WHIRL * lerp(0.30, 1, out(age / max(0.01, q.T * 0.7))) * (1 + 0.26 * out(z))
        pin(q, q.x or S.A.x, (q.y or S.A.y + S.up) + 0.98 + 0.05 * sin(n * 2.1), (n % 3 - 1) * 5, m * ((n % 2 == 1) and -1 or 1), m * (1 + 0.22 * sin(n * 1.7)) * (1 + 0.15 * z), 1, 1, 1, 1 - z)
    end
    STEP.whirlF, STEP.whirlB = whirlStep, whirlStep
    -- THE CURTAIN OF SMOKE behind which his face changes, in three moments (tools/veil.py): it wells up from his collar, is closed from 0.24 to 0.60 s, and lifts, so that his face is seen from the chin
    -- upwards. Each moment fades away in front of the next one. (x, y) = the middle of his head
    local VEIL, COLLAR = { 0, 0.20, 0.60, 1.30 }, 22        -- when each of them begins (the second one is the closed one); the last number: when it is all over. His collar is so many of his pixels lower
    function K.veil(x, y, side)
        if not (fin(x) and fin(y)) then return end
        for i = 1, 3 do
            local q = new("veil" .. i, VEIL[i + 1] - VEIL[i] + 0.12, VEIL[i])
            if q then q.x, q.y, q.n, q.side = x - S.A.x, y - S.A.y, i, side end
        end
    end
    local function veilStep(q, age)
        local own = VEIL[q.n + 1] - VEIL[q.n]
        local k = age / own
        local m, al, high, up = PXM * (0.97 + 0.07 * k), clamp(1 - (age - own) / 0.12, 0, 1), 1, 0.05 * k
        if q.n == 1 then local e = easeIO(min(1, k)); m, high = m * lerp(0.55, 1, e), lerp(0.75, 1.40, e)      -- (a small puff first)
        elseif q.n == 2 then high = 0.80 + 0.20 * easeIO(age / 0.16)
        else
            -- (it opens, and at the end it is drawn upwards and is gone)
            al = al * (1 - 0.92 * clamp((k - 0.28) / 0.72, 0, 1))
            high, up = 1 + 0.22 * k * k, 0.05 * k + 0.14 * k * k
        end
        if q.n < 3 then up = up + COLLAR * PXM * (high - 1) end      -- (it grows upwards from his collar)
        pin(q, S.A.x + q.x, S.A.y + q.y + up, 0, m * q.side, m * high, 1, 1, 1, al)
    end
    for i = 1, 3 do STEP["veil" .. i] = veilStep end
    -- THE INK DISC in which he sinks away: it opens, spins and closes to nothing
    function K.discAt(x, y, r, life, wait)
        if not (fin(x) and fin(y)) then return end
        local q = new("disc", life, wait)
        if q then q.x, q.y, q.r = x, y, r end
    end
    function STEP.disc(q, age)
        local k = age / q.life
        local s = q.r / (EFFECT.disc[1] * 0.5 * TEXEL) * ((k < 0.22) and lerp(0.35, 1, k / 0.22) or lerp(1, 0.12, ((k - 0.22) / 0.78) ^ 1.8))
        local n = floor(age / 0.032)
        K.fine(q.c, q.x, q.y, (n % 4 - 1.5) * 1.6, s * ((n % 2 == 1) and -1 or 1), s * ((k < 0.22) and 1 or lerp(1, 0.55, k)), 1, 1, 1, 1 - clamp((k - 0.8) / 0.2, 0, 1))
    end
    -- A POOL OF INK on the ground, seen from a little above: it spreads, stays as long as it is needed (K.poolGone), then it draws together and is gone
    local pool
    local function poolStep(q, age)
        local k = 1 - (1 - clamp(age / 1.6, 0, 1)) ^ 3
        if q.goT then k = k * (1 - easeIO((S.t - q.goT) / 0.5)); if S.t - q.goT > 0.5 then q.life = age end end
        local s = q.r / (EFFECT.disc[1] * 0.5 * TEXEL)
        K.fine(q.c, q.x, q.y, 0, max(0.02, s * k), max(0.02, s * 0.32 * (0.4 + 0.6 * k)), 1, 1, 1, min(1, k * 4))
    end
    function K.poolAt(x, y, r)
        if r <= 0 or not (fin(x) and fin(y)) then return end
        local q = new("disc", 1e6)
        if q then q.x, q.y, q.r, q.goT, q.step = x, y, r, nil, poolStep; pool = q end
    end
    function K.poolGone() if pool and pool.step == poolStep and not pool.goT then pool.goT = S.t end; pool = nil end
    -- PRESSED AIR: an upright ring, torn like a flame, seen half from the side; it opens, flies on and goes grey
    function K.shockAt(x, y, size, dir, life, vx, wait)
        if not (fin(x) and fin(y)) then return end
        local q = new("shock", life, wait)
        if q then q.x, q.y, q.size, q.dir, q.vx, q.flip = x, y, size, dir, vx or 0, (rand(0, 1) < 0.5) and -1 or 1 end
    end
    function STEP.shock(q, age)
        local k = age / q.life
        local m = q.size / EFFECT.shock.long * lerp(0.45, 1.06, out(k))
        local z = clamp((k - 0.35) / 0.65, 0, 1)
        local r, g, b = cool(q, 0)
        pin(q, q.x + q.vx * out(k) * q.life * 0.5, q.y, 0, m * q.dir * lerp(1.05, 0.8, k), m * q.flip, r * lerp(1, 0.62, z), g * lerp(1, 0.66, z), b * lerp(1, 0.78, z), 1 - z ^ 1.4)
    end
    -- LIGHTNING like water, in flat pools with long tails that point backwards: round his legs (it goes with him), or at a fixed place (x, y). dir = the way he goes
    function K.boltAt(size, life, wait, x, y, dir)
        for i = 1, (x and 1 or 2) do
            local q = new("bolt", life, (wait or 0) + (i - 1) * 0.03)
            if q then q.size, q.n, q.x, q.y, q.dir, q.i = size, -1, x or false, y or false, dir or false, i end
        end
    end
    function STEP.bolt(q, age)
        local n = floor(age / 0.05)
        if n ~= q.n then q.n = n; q.dx, q.dy, q.a, q.flip, q.k = rand(-0.12, 0.12), rand(-0.08, 0.08), rand(-5, 5), (rand(0, 1) < 0.5) and -1 or 1, rand(0.85, 1.1) end
        local z = clamp((age / q.life - 0.55) / 0.45, 0, 1)
        local m = q.size * PXM * q.k
        local x, y = q.x, q.y
        if not x then x, y = S.A.x + (q.i - 1.5) * 0.24, S.A.y + S.up + 0.48 end
        pin(q, x + q.dx, y + q.dy, q.a, m * (q.dir or S.face) * (1 + 0.35 * z), m * q.flip * lerp(1, 0.35, z), 1, 1, 1, 1 - z * z)
    end
    -- THE LAST CUT: a beam of light from edge to edge. It shoots out, stands, and falls together to a hair
    function K.giantAt(x, y, ang, len, thick, hold, after)
        if not (fin(x) and fin(y)) then return end
        local q = new("giant", hold + after)
        if q then q.x, q.y, q.a, q.len, q.k, q.hold = x, y, ang, len, thick, hold end
    end
    function STEP.giant(q, age)
        local z = clamp((age - q.hold) / (q.life - q.hold), 0, 1)
        local r, g, b = cool(q, z * 0.45)
        pin(q, q.x, q.y, q.a, q.len * lerp(0.25, 1, out(age / 0.07)) / EFFECT.giant.long, q.k * PXM * (1 + 0.8 * max(0, 1 - age / 0.09)) * lerp(1, 0.05, z), r, g, b, 1 - z ^ 2.5)
    end
    -- SMOKE AND DUST: size: metres; it swells, drifts on and is gone. col: its colour; al: how strong; up: how far it rises
    function K.smoke(x, y, size, life, vx, col, al, low, up)
        if not (fin(x) and fin(y)) then return end
        local q = new("smoke", life)
        if q then q.x, q.y, q.size, q.a, q.vx, q.flip, q.col, q.al, q.low, q.up = x, y, size, low and 0 or rand(-8, 8), vx or 0, (rand(0, 1) < 0.5) and -1 or 1, col or INKY, al or 0.9, low or 1, up or 0.4 end
    end
    function STEP.smoke(q, age)
        local k = age / q.life
        local s = q.size / (EFFECT.smoke[1] * TEXEL) * lerp(0.60, 1.2, 1 - (1 - k) ^ 2.4)
        local C = q.col
        K.fine(q.c, q.x + q.vx * (age - 0.5 * k * age), q.y + q.up * k, q.a, s * q.flip, s * q.low, C[1], C[2], C[3], min(1, age / 0.05) * (1 - k ^ 1.5) * q.al)
    end

    -- A PALE GHOST OF HIM stays behind where he was: kind = c_run. It stands on the floor at (x, y) and glides on with vx;
    -- with: it goes where he goes (all that is seen of him on a long way)
    function K.copyAt(kind, x, y, dir, life, a0, vx, with)
        if not (fin(x) and fin(y)) then return end
        local q = new(kind, life)
        if q then q.x, q.y, q.dir, q.a0, q.vx, q.with = x, y, dir, a0 or CONFIG.COPY_ALPHA, vx or 0, with or false end
    end
    local function copyStep(q, age)
        local k, E, C = age / q.life, EFFECT[q.kind], q.blue and CONFIG.COPY_BLUE or CONFIG.COPY_INK
        local wide = 1 + 0.10 * k * k                       -- (it is drawn out a little as it goes)
        local high = 1
        if q.with then q.x, q.y, k, wide, high = S.A.x, S.A.y, 0, 1 + 0.42 * CONFIG.STRETCH, 1 - 0.08 * CONFIG.STRETCH end      -- (all that is seen of him in a dash: drawn out the way he goes)
        K.fine(q.c, q.x + (E[1] / 2 - E.at[1]) * PXM * wide * q.dir + q.vx * (age - 0.5 * k * age), q.y + (E.at[2] - E[2] / 2) * PXM * high, 0, PXM / TEXEL * wide * q.dir, PXM / TEXEL * high,
               C[1], C[2], C[3], q.a0 * (1 - k ^ 1.6))
    end
    STEP.c_run = copyStep
    -- HE IS HURT: the liquid runs out of his handle and winds round behind him down to the ground. It springs out at once and goes where he goes; then it lets go, falls and is gone
    function K.painAt(hold, after)
        local q = new("pain", hold + after)
        if q then q.hold, q.x, q.y, q.dir = hold, S.A.x, S.A.y + S.up, S.face end
    end
    function STEP.pain(q, age)
        if age < q.hold and not S.hidden and not S.act then q.x, q.y, q.dir = S.A.x, S.A.y + S.up, S.face end
        local z = clamp((age - q.hold) / (q.life - q.hold), 0, 1)
        local pop = 1 - 0.30 * math.exp(-age * 20) * cos(age * 46)
        pin(q, q.x, q.y - 0.10 * z * z, 0, PXM * q.dir * pop * (1 + 0.08 * z), PXM * (0.5 + 0.5 * pop) * (1 - 0.45 * z * z), 1, 1, 1, 1 - z ^ 1.6)
    end

    -- every picture: all of them move on (in the hit stop only those that do not stand still in it)
    local function bigStep(stopped)
        local list = S.big
        local i, n = 1, seqLen(list)
        while i <= n do
            local q = list[i]
            local age = (q.real and S.real or S.t) - q.t0
            if stopped and not q.real then i = i + 1
            elseif age >= q.life or not q.step then K.dropFx(list, i, n); n = n - 1
            else
                if age >= 0 then q.step(q, age) end
                i = i + 1
            end
        end
    end
    function K.lightStep() bigStep(true) end
    -- everything that is still in the air is over (kind: only that kind)
    function K.clearFx(kind)
        for i = seqLen(S.big), 1, -1 do local q = S.big[i]; if q and (not kind or q.kind == kind) then K.dropFx(S.big, i) end end
    end

    ---------------------------------------------------------------------
    -- 19b. THE DARK: one picture behind him. K.night(how dark, for how long at most, colour, how quickly it comes, how quickly it goes, whole)
    --      It lies behind everybody, so only the map gets dark. whole: 1 = it lies in front of everything but him and his cuts, 2 = in front of everything (the last cut)
    ---------------------------------------------------------------------
    local Nt = { v = 0, a = 0, till = -9, c = nil, up = 0.16, down = 0.30, z = 1, lookT = -9, col = nil, f = nil, fy = 0, whole = 0 }
    local SCREEN = { black = { 0, 0, 0 }, red = { 0.34, 0.02, 0.04 }, white = { 1, 1, 1 } }
    function K.nightOn() return Nt.a > 0 or (Nt.v > 0 and S.t < Nt.till) end
    function K.night(v, most, col, inT, outT, whole)
        Nt.v, Nt.till = v, S.t + (most or 2.5)
        if v > 0 then Nt.whole = whole or 0 end
        if v > 0 then Nt.col, Nt.up = SCREEN[col or "black"], max(0.001, inT or 0.12) end
        Nt.down = max(0.001, outT or 0.30)
    end
    local function nightStep()
        local want = (S.t < Nt.till) and Nt.v or 0
        if Nt.a < 0.01 and want <= 0 then
            if Nt.c then give(Nt.c); Nt.c = nil end
            if Nt.f then give(Nt.f); Nt.f = nil end
            Nt.a = 0
            return
        end
        local s = S.dt / ((want > Nt.a) and Nt.up or Nt.down)
        Nt.a = Nt.a + clamp(want - Nt.a, -s, s)
        if not Nt.c then Nt.c = take("night"); if not Nt.c then return end end
        -- (it lies in the middle of what your camera shows and is so big that it fills the screen, however far out you look. Without a camera it lies round him)
        local c = Nt.c
        if c.front ~= Nt.whole then c.front = Nt.whole; BUD.n = BUD.n + 1; ecall(c.e, "setSortingLayer", "Default", (Nt.whole == 2) and CONFIG.WHOLE_ORDER or (Nt.whole == 1) and c.ord or CONFIG.DARK_ORDER) end
        if not c.vis or S.t >= Nt.lookT or S.t < Nt.lookT - 1 then
            Nt.lookT = S.t + ((S.cam and (S.cam.on or S.cam.go)) and 0.03 or 0.12)
            local x, y, h = K.camSee()
            if not c.vis then Nt.z = 4 end
            if x then
                local need = max((2.4 * h + 3) / 3.13, (h + 2) / 1.95)
                if need > Nt.z then                         -- (size and place always go together, or its upper edge would leave the ground line)
                    Nt.z, c.sx = need * 1.12, nil
                    if Nt.f then Nt.f.sx, Nt.f.px = nil, nil end
                end
            else x, y = S.A.x, S.A.y + 2.5 end
            sprScale(c, Nt.z, Nt.z)
            if not c.vis or abs(x - (c.px or 0)) > 1.2 or abs(y - (c.py or 0)) > 1.0 then sprMove(c, x, y, 0) end
        end
        local D = Nt.col or SCREEN.black
        sprColor(c, D[1], D[2], D[3], Nt.a)
        sprShow(c)
        -- the ground lies in front of all these pictures. So a second one, in the layer in front of it, makes it just as dark: from where he stands down to the edge of the screen
        local F = Nt.f
        if not F then
            F = take("floor")
            if not F then return end
            Nt.f, Nt.fy = F, S.A.y
            if not F.front then F.front = true; BUD.n = BUD.n + 1; ecall(F.e, "setSortingLayer", "FrontGroundItem", F.ord) end
        end
        if not S.air then Nt.fy = S.A.y end
        sprScale(F, Nt.z, Nt.z)
        sprMove(F, c.px or S.A.x, Nt.fy + 0.006 - 1.957 * Nt.z, 0)
        sprColor(F, D[1], D[2], D[3], Nt.a)
        sprShow(F)
    end

    ---------------------------------------------------------------------
    -- 19c. HE COUNTS HIS WEAPONS in French: Un, Deux, Trois ... Neuf, white letters on a black strip (tools/words.py) at the top of your screen: a part of the panel, so it can be read however near or far your
    --      camera is, and it costs no picture in the world. K.say(n) shows a word, K.hush() takes it away. The tenth is PRESCRIPT_: a new one has come
    ---------------------------------------------------------------------
    local WORD = { "word1", "word2", "word3", "word4", "word5", "word6", "word7", "word8", "word9", "news" }
    local Say = { n = 0, t0 = 0, stays = 0 }
    function K.hush()
        if Say.n > 0 then K.padSet(WORD[Say.n], "Element shown", 0); Say.n = 0 end
    end
    function K.say(n, silent)
        if not WORD[n] or (n < 10 and not CONFIG.COUNTS) then return end
        if n ~= Say.n and not S.window and K.padHas(WORD[n]) then                  -- (the debug window lies in the same place: while it is open he only says it)
            local old = Say.n
            K.padSet(WORD[n], "Element shown", 1); Say.n = n
            if old > 0 then K.padSet(WORD[old], "Element shown", 0) end           -- (first the new one, then away with the old one: the strip never blinks)
        end
        Say.t0, Say.stays = S.real, n < 10 and CONFIG.WORD_STAYS or CONFIG.SCREEN_STAYS
        if not silent then playCues(CONFIG.CUE_COUNT) end
    end
    function K.sayStep()
        if Say.n > 0 and (S.down or S.window or S.real - Say.t0 > Say.stays or S.real < Say.t0) then K.hush() end
    end

    ---------------------------------------------------------------------
    -- 19c2. THE LITTLE SCREEN OF THE GOLDEN HANDLE: it lights up before his eyes, right over the handle he holds up, and says CLEAR_. With the three beeps it blinks. It never covers him
    ---------------------------------------------------------------------
    local Sc = { c = nil, t0 = -9, x = nil, y = 0 }
    local function dark() if Sc.c then give(Sc.c); Sc.c = nil end end
    function K.screen(what)
        if CONFIG.SCREEN_STAYS <= 0 then return end
        if what == "new" then dark(); K.say(10, true); return end
        if CONFIG.SCREEN_SIZE <= 0 or Sc.c and S.real - Sc.t0 < 0.6 then return end          -- (it says so already)
        if not Sc.c then Sc.c, Sc.x = take("clear") or nil, nil end
        Sc.t0 = S.real
    end
    function K.screenStep(dt)
        local c = Sc.c
        if not c then return end
        local age = S.real - Sc.t0
        if S.down or S.blank or age < 0 or age > CONFIG.SCREEN_STAYS or not S.A.x then dark(); return end
        local E = EFFECT[c.kind]
        local cx, cy, cz = K.camGoal()
        if not cx then cx, cy, cz = K.camSee() end
        local tall = clamp(0.115 * (cz or 3), 0.17, 0.62) * CONFIG.SCREEN_SIZE
        local m = tall / E[2]
        -- it begins just in front of his face and goes away from him; its lower edge is as high as his collar
        local hx, hy = K.W(J.nx or 0, J.ny or 183)
        local x, y = hx + (S.fs or S.face) * (CONFIG.SCREEN_AWAY + m * E[1] / 2), hy - 0.02 + tall / 2
        if not Sc.x then Sc.x, Sc.y = x, y end
        local k = perTick(0.38, dt)
        Sc.x, Sc.y = Sc.x + (x - Sc.x) * k, Sc.y + (y - Sc.y) * k
        x, y = Sc.x, Sc.y
        if cx and abs(S.A.x - cx) < max(5 * cz + 4, 30) then
            y = min(y, cy + 0.95 * cz - tall / 2)
            local side = max(0, 1.5 * cz - m * E[1] / 2)
            x = clamp(x, cx - side, cx + side)
        end
        -- it opens like an eye; CLEAR_ goes on and off with each of the three beeps; at the end it blinks once more and is gone
        local e, on = clamp(age / 0.07, 0, 1), true
        if age < 0.39 then on = age % 0.13 < 0.085 end
        local rest = CONFIG.SCREEN_STAYS - age
        if rest < 0.36 then on = rest % 0.18 > 0.08 end
        local z = m / TEXEL
        K.fine(c, x, y, 0, z * (0.5 + 0.5 * e), z * (0.25 + 0.75 * e), 1, 1, 1, on and 1 or 0.02)
    end

    ---------------------------------------------------------------------
    -- 19d. HIS MARK: a blue flower with six petals above the one living he goes for
    ---------------------------------------------------------------------
    local Mk = { c = nil, R = nil, t0 = 0, x = 0, y = 0, a = 0 }
    local function markStep()
        local R = S.mark
        if not (CONFIG.MARK_ON and R and not R.gone) or S.down then R = nil end
        if not R then
            Mk.a = Mk.a - S.dt / 0.2
            if Mk.a <= 0 then if Mk.c then give(Mk.c); Mk.c = nil end; Mk.R, Mk.a = nil, 0; return end
        else
            local x, y = K.aimAt(R)
            if not x then x, y = R.x, R.y end
            if not x then return end
            y = y + 0.92
            if Mk.R ~= R then
                -- (a new one: it opens big above that living and closes to its size)
                Mk.R, Mk.t0, Mk.x, Mk.y, Mk.a = R, S.t, x, y, 0
                K.glowAt(x, y, 1.0, 0.5)
            end
            local k = perTick(0.35, S.dt)
            Mk.x, Mk.y, Mk.a = Mk.x + (x - Mk.x) * k, Mk.y + (y - Mk.y) * k, min(1, Mk.a + S.dt / 0.12)
        end
        if not Mk.c then Mk.c = take("mark"); if not Mk.c then return end end
        local q = S.t - Mk.t0
        local s = CONFIG.MARK_SIZE / (EFFECT.mark[1] * TEXEL) * (1 + 1.4 * max(0, 1 - q / 0.22) ^ 2) * (1 + 0.03 * sin(S.t * 3.1)) * (1 + 0.35 * max(0, 1 - (S.t - (S.markHit or -9)) / 0.18))
        K.fine(Mk.c, Mk.x, Mk.y + 0.03 * sin(S.t * 2.3), 7 * sin(S.t * 1.3) + 90 * max(0, 1 - q / 0.22) ^ 2, s, s, 1, 1, 1, Mk.a)
    end

    ---------------------------------------------------------------------
    -- 19f. HIS STEPS, and everything together
    ---------------------------------------------------------------------
    -- one push of his run (K.basePose): the step is heard, dust flies up at his heels. run = 0 walking .. 1 running
    function K.heelAt(f, hard, run)
        playCues((run > 0.4) and CONFIG.CUE_RUN or CONFIG.CUE_STEP)
        K.smoke(S.A.x - f * 0.70, S.A.y + 0.12, lerp(0.75, 1.15, run) * hard, 0.40, -f * lerp(0.9, 2.2, run), DUSTY, 0.5, 0.65)
    end
    -- THE WIND OF HIS RUN: pale streaks tear off behind him, and pale ghosts of him stay behind, more and clearer ones the quicker he is.
    -- (one picture that looks different eighteen times a second: upside down, a little longer or shorter, a little further ahead or back. So it never stands still)
    local Wn = { a = 0, i = 1, t = 0, g = 0, body = 96, d = 1, q = 0 }
    local WIND = { { 1, 1, 0 }, { -1, 0.90, 7 }, { 1, 1.14, -5 }, { -1, 1.05, 3 }, { 1, 0.86, 9 }, { -1, 1.18, -8 } }      -- { which way up, how long, how far ahead (his pixels) }
    local function windStep()
        local vx = S.vx or 0
        local v = abs(vx)
        local free = v > 1.5 and not (S.act or S.ride or S.down or S.hidden or S.rush or S.blank) and S.t - S.painT > CONFIG.HURT_TIME
        if free then Wn.d, Wn.q = (vx < 0) and -1 or 1, clamp((v - CONFIG.WALK_SPEED) / max(0.1, CONFIG.RUN_SPEED - CONFIG.WALK_SPEED), 0, 1) end      -- (when he stops, what is left of it stays as it was and fades)
        local d, q = Wn.d, Wn.q
        local want = free and lerp(CONFIG.RUN_WIND[1], CONFIG.RUN_WIND[2], q) * clamp((v - 1.5) / 1.5, 0, 1) or 0
        Wn.a = Wn.a + (want - Wn.a) * perTick((want > Wn.a) and 0.22 or 0.16, S.dt)
        if free and S.t >= Wn.g and vx * S.face > 0 then
            Wn.g = S.t + lerp(CONFIG.RUN_GHOST_EVERY[1], CONFIG.RUN_GHOST_EVERY[2], q)
            K.copyAt("c_run", S.A.x - d * 0.12, S.A.y, d, lerp(0.30, 0.26, q), lerp(CONFIG.RUN_GHOST[1], CONFIG.RUN_GHOST[2], q), 0)
        end
        if Wn.a < 0.02 then
            Wn.a = 0
            if Wn.c and Wn.c.vis then sprHide(Wn.c) end
            return
        end
        if S.t >= Wn.t then
            Wn.t, Wn.i = S.t + 0.055, Wn.i % 6 + 1
        end
        local c = Wn.c
        if not c then c = take("wind"); Wn.c = c; if not c then return end end
        local E, L = EFFECT.wind, WIND[Wn.i]
        local m, long = L[1], lerp(0.62, 1.30, q) * L[2]
        K.fine(c, S.A.x + d * ((E[1] / 2 - E.at[1]) * long + L[3]) * PXM, S.A.y + (Wn.body + (E.at[2] - E[2] / 2 - Wn.body) * m) * PXM, 0, PXM / TEXEL * long * d, PXM / TEXEL * m, 1, 1, 1, Wn.a)
    end
    -- ON HIS MOTORCYCLE the wind tears the black liquid off it: the tangle of ink of K.whirl trails behind it (where it begins is hidden behind the bike). It is turned over all the time, so it flutters
    local Tr = { a = 0, kind = "whirlB" }
    function K.tearOff() if Tr.c then give(Tr.c); Tr.c = nil end; Tr.a = 0 end
    local function tearStep()
        local R, v = S.ride, (S.vx or 0) * S.face
        local want = R and R.p == "on" and CONFIG.BIKE_TEAR > 0 and not (S.hidden or S.blank) and clamp((v - 3) / 3, 0, 1) or 0
        Tr.a = Tr.a + clamp(want - Tr.a, -6 * S.dt, 5 * S.dt)
        if Tr.a < 0.03 then if Tr.c then K.tearOff() end; return end
        if not Tr.c then Tr.c = take("whirlB"); if not Tr.c then Tr.a = 0; return end end
        local q, n = clamp((v - 3) / 11, 0, 1), floor(S.t / 0.062)
        local m = PXM * CONFIG.BIKE_TEAR * lerp(0.80, 1.15, q)
        local long, high = m * (1 + 0.12 * sin(n * 2.3)), m * (1 + 0.25 * sin(n * 1.7)) * ((n % 2 == 1) and -1 or 1)
        pin(Tr, S.A.x - S.face * (104 * PXM + EFFECT.whirlB[1] / 2 * (long - PXM)), S.A.y + S.up + (56 + 4 * sin(n * 2.9)) * PXM - (EFFECT.whirlB.at[2] - EFFECT.whirlB[2] / 2) * high, (n % 3 - 1) * 2.5, long * S.face, high, 1, 1, 1, Tr.a)
    end
    -- WHERE IT BITES: a jagged star, a long needle of light through the one he hit (along the cut; at a stab it stands across it), a ball of fire for a blink of an eye. Then burning splinters fly on,
    -- ink bursts out behind the one he hit, and chips of light hang in the air
    local lean = 1
    function K.bite(x, y, dir, ang, heavy)
        lean = -lean
        local across = abs(cos(ang * D2R)) > 0.9
        local k = S.finish and 1.35 or 1.15                 -- (the last blow of a row flashes up biggest)
        K.star(x, y, (heavy and 2.15 or 1.55) * k, heavy and 0.22 or 0.17)
        K.needle(x, y, across and ang + lean * rand(42, 58) or ang + rand(-10, 10), (heavy and rand(5.2, 6.0) or rand(3.9, 4.6)) * k, 0.46, 0, heavy and 1.35 or 1)
        K.blastAt(x, y, (heavy and 2.3 or 1.4) * k, 0.13)
        K.glowAt(x, y, (heavy and 3.1 or 2.3) * k, 0.60)
        K.embersAt(x, y, ang, heavy and 2.7 or 2.0, 0.32, 0.05)
        K.flakesAt(x + dir * 0.35, y, heavy and 2.4 or 1.6, 0.52, dir * 2.4, 0.04)
    end
    function K.effectsStep()
        local dt = S.dt
        nightStep(); bigStep(); markStep(); windStep(); tearStep()
        fxStep(S.drops, dt, 11, 0, true, 2, true)
        K.goreStep(dt)
        K.shakeStep()
        K.sayStep(dt)                                       -- (after the camera, so that the word stays in the picture)
    end
end
