---------------------------------------------------------------------
-- 19g. HIS TWO AURAS. tools/aura.py drew all of it: soft light and soft ink without outlines, always behind him.
--      GOLD, in his golden form: a web of light that hugs him and rises without an end. There are eight moments of it (four pictures: the other four are the same ones in a mirror); three of them are always seen at once, each one moves up with the light
--      while it comes and goes, so nothing ever jumps. He stands in a ring of pale violet light, and one of the game's own lamps lights up what is near him. Only in the red skill the world round him gets
--      dark; all the rest of the time the map stays as bright as it is.
--      BLACK, only while he can use the red skill: ribbons of ink grow out of his back to all sides, turn a little, dissolve, and new ones come; ink smoke creeps over the ground, needles fly off,
--      thin pale rays stand between the ribbons. When he shoots off they stay behind and dissolve there
---------------------------------------------------------------------
do
    local pin = K.pin
    local function smooth(a, b, v) v = clamp((v - a) / (b - a), 0, 1); return v * v * (3 - 2 * v) end
    local function off(q) if q.c then give(q.c); q.c = nil end end
    local function on(q) if not q.c then q.c = take(q.kind) end; return q.c end
    -- (soft light must not go up or down in steps: how see-through it is is sent more exactly than for other pictures)
    local function exact(q, al, by) local c = q.c; if c.al and abs(al - c.al) > by then c.al = -1 end end

    -- THE DARK WORLD: a picture behind everybody, thinnest round him. It goes with him, and it is big enough for whatever your camera shows; the lower half once more in front of the ground
    local Du = { a = 0, z = 6, now = 0, goal = 6, need = 0, y = nil, t = -9, see = true, on = false, sky = { kind = "dusk" }, land = { kind = "floor" } }
    local HALF = EFFECT.dusk.at[1] * TEXEL                  -- half as wide as the picture is at its own size
    local function duskStep(dt)
        -- (only while he uses the red skill in his golden form; in his first form only in the silence before the last cut, when he has no light of his own behind him: there the dark closes in on him from all
        --  sides, and he is a black shape in what is left of the daylight. All the rest of the time the map stays as bright as it is)
        local act = S.act
        local deep = act and (S.gold and act.gold or act.grand and act.kind == "golden" and (act.p == "high" or act.p == "shot")) or false
        local want = (deep and not act.free and not act.over and not S.down and S.A.x) and CONFIG.GOLDEN_NIGHT or 0
        if want <= 0 and not Du.on then return end
        if S.real >= Du.t or S.real < Du.t - 1 then
            Du.t = S.real + ((S.cam and (S.cam.on or S.cam.go)) and 0.05 or 0.15)
            local x, y, h = K.camSee()
            if not x then x, y, h = S.A.x or 0, (S.A.y or 0) + 1, 4 end
            local dx, dy = abs((S.A.x or x) - x), abs((S.A.y or y) + 1 - y)
            Du.see = dx < 2.7 * h + 2 and dy < 1.7 * h + 2          -- (you look somewhere else: there the world is as bright as ever)
            Du.need = max((dx + 2.7 * h + 1) / HALF, (dy + 1.6 * h + 1) / HALF)
            Du.goal = max(4.2, 1.95 * h, Du.need)                   -- (where your screen ends it is as dark as it gets, however near or far you look)
            if not Du.on then Du.z = Du.goal end
        end
        if abs(Du.goal - Du.z) > 0.015 * Du.goal then Du.z = Du.z + (Du.goal - Du.z) * perTick(0.07, dt) end
        Du.z = max(Du.z, Du.need)
        if not Du.see then want = 0 end
        Du.a = (act and act.over) and 0 or Du.a + clamp(want - Du.a, -dt * 1.8, dt * (S.gold and 2.6 or 3.4))          -- (over: his last cut is done, and behind the white flash the dark is gone at once)
        if Du.a < 0.01 then
            Du.a = 0
            if Du.on then Du.on = false; off(Du.sky); off(Du.land) end
            return
        end
        Du.on = true
        if not S.air or not Du.y or abs(S.A.y - Du.y) > 4 then Du.y = S.A.y end
        -- (the ground gets dark evenly, with the plain sheet of K.night. While that needs it itself it has it)
        if K.nightOn() then off(Du.land) end
        local A, B = on(Du.sky), not K.nightOn() and on(Du.land) or nil
        if abs(Du.z - Du.now) > 0.012 * Du.now then         -- (size and place always go together, or its upper edge would leave the ground line)
            Du.now = Du.z
            if A then A.sx = nil end
            if B then B.sx, B.px = nil, nil end
        end
        if A then
            if not A.back then A.back = true; BUD.n = BUD.n + 1; ecall(A.e, "setSortingLayer", "Default", CONFIG.DARK_ORDER - 1) end
            exact(Du.sky, Du.a, 0.02)
            sprScale(A, Du.now, Du.now); sprMove(A, S.A.x, Du.y, 0); sprColor(A, 1, 1, 1, Du.a); sprShow(A)
        end
        if B then
            if not B.front then B.front = true; BUD.n = BUD.n + 1; ecall(B.e, "setSortingLayer", "FrontGroundItem", B.ord) end
            local E, dark = EFFECT.night, 0.62 * Du.a
            local z = Du.now * EFFECT.dusk[1] / E[1]
            exact(Du.land, dark, 0.02)
            sprScale(B, z, z); sprMove(B, S.A.x, Du.y + 0.006 - E[2] / 2 * TEXEL * z, 0); sprColor(B, 0, 0, 0, dark); sprShow(B)
        end
    end

    -- THE GOLDEN LIGHT
    local STEPS, DRAWN, LOOP, RISE = 8, 4, 1.96, 171.2      -- (tools/aura.py: so many moments, so many of them are drawn; one round takes so many seconds, and in it the light rises so many of his pixels)
    local G = { a = 0, t = 0, ox = 0, lean = 0, tall = 1, full = 1.35, on = false, i0 = -1 }
    local PIC = {}
    for i = 1, DRAWN do PIC[i] = { kind = "aura" .. i } end
    local function golden(dt)
        local A = S.act
        local want = 0
        if S.gold and J.nx and CONFIG.FLAMES > 0 and not (S.hidden or S.down or S.blank) then want = S.gold.fire * clamp(S.body or 1, 0, 1) end
        if S.blank then G.a = 0 else G.a = G.a + clamp(want - G.a, -dt * (S.hidden and 11 or 3.2), dt * 7) end
        if G.a < 0.02 then
            G.a = 0
            if G.on then G.on = false; for i = 1, DRAWN do off(PIC[i]) end end
            return
        end
        G.on = true
        local now1 = min(1, G.a)
        local high = A and ((A.kind == "golden") and 1.34 or 1.2) or 1              -- (it burns higher while he fights)
        G.t = G.t + dt * (A and 1.35 or 1)
        G.tall = G.tall + (high - G.tall) * perTick(0.08, dt)
        G.full = G.full + (((A and A.kind == "golden") and 2.3 or 1.35) - G.full) * perTick(0.08, dt)
        G.ox = G.ox + ((S.fs or S.face) * (J.hx + J.nx) * 0.4 * PXM - G.ox) * perTick(0.16, dt)
        local v = S.rush and S.rush.dir * 14 or S.vx or 0
        G.lean = G.lean + (clamp(v * 2.2, -26, 26) - G.lean) * perTick(0.16, dt)       -- (when he shoots off it is blown back)
        local tall = G.tall * CONFIG.FLAMES * lerp(0.6, 1, now1) * max(1, G.a)
        local wide = lerp(0.7, 1, now1) * (1 + 0.10 * (tall - 1))
        local x, y, r = S.A.x + G.ox, S.A.y + S.up, G.lean * D2R
        local ux, uy = -sin(r) * PXM * tall, cos(r) * PXM * tall
        local f = G.t / LOOP * STEPS
        local i0, z = floor(f), frac(f)
        if i0 ~= G.i0 then
            G.i0 = i0
            off(PIC[(i0 + 2) % DRAWN + 1])                  -- (the one of the four that is not needed now: in the meantime it can be turned over)
        end
        for d = -1, 1 do
            local n = (i0 + d) % STEPS
            local q, side = PIC[n % DRAWN + 1], (n >= DRAWN) and -1 or 1
            local e = z - 0.5 - d                           -- so many moments it is past its own one (less than 0: it is still to come)
            local w = cos(e * pi / 3)
            if on(q) then
                local al = (1 - math.exp(-G.full * w * w)) * now1
                local up = e * RISE / STEPS
                exact(q, al, 0.012)
                pin(q, x + ux * up, y + uy * up, G.lean, PXM * wide * side, PXM * tall, 1, 1, 1, al)
            end
        end
    end

    -- THE LIGHT AT HIS FEET: a flat ring of pale violet light with a low curtain of rays that flickers
    local F, FOOT = { a = 0, n = -1, flip = 1, high = 1 }, { kind = "feet" }
    local function foot(dt, want)
        if S.hidden or S.down or S.blank then want = 0 elseif S.air or S.up > 0.15 then want = want * 0.35 end
        if S.blank then F.a = 0 else F.a = F.a + clamp(want - F.a, -dt * 8, dt * 6) end
        if F.a < 0.03 then off(FOOT); return end
        local n = floor(S.real / 0.09)
        if n ~= F.n then F.n, F.flip, F.high = n, -F.flip, 1 + 0.22 * sin(1.9 * n) end        -- (one picture: it is turned over all the time, and gets higher and lower)
        if on(FOOT) then pin(FOOT, S.A.x + G.ox * 0.5, S.A.y, 0, PXM * F.flip, PXM * F.high, 1, 1, 1, 0.95 * min(1, F.a)) end
    end

    -- THE BLACK AURA
    local SILK = { "silk1", "silk2", "silk3" }
    local WAY = { -9, 40, 89, 138, 188 }         -- the way each fan of ribbons grows (degrees, 0 = to the right, 90 = up)
    local B = { a = 0, t = 0, on = false, half = 0, rx = 0, ry = 0 }
    local SLOT, INK = {}, { kind = "creep", a = 0 }
    local THORN, RAYS = { kind = "thorn" }, { kind = "rays" }
    for i = 1, seqLen(WAY) do SLOT[i] = { kind = SILK[1], u = 2 } end
    local function sprout(q, i, u)
        local n = math.random(3)
        for _ = 1, 3 do
            q.kind = SILK[n]
            if on(q) then break end
            n = n % 3 + 1
        end
        if not q.c then return end
        q.u, q.T, q.stay = u, rand(1.35, 1.75), false
        q.a0, q.turn = WAY[i] + rand(-9, 9), rand(-12, 12)
        q.k, q.w = rand(0.92, 1.20), ((rand(0, 1) < 0.5) and -1 or 1) * rand(1.25, 1.55)
        q.x, q.y = B.rx, B.ry
    end
    local function ribbons(dt, grow, few)
        local n = seqLen(WAY)
        local quick = abs(S.vx or 0) > 0.4 or S.rush
        local open = lerp(0.35, 1, 1 - (1 - clamp(B.t / 0.42, 0, 1)) ^ 2.4)     -- (at the beginning all of them burst out of him)
        B.half = 1 - B.half
        for i = 1, n do
            local q = SLOT[i]
            if q.c then
                q.u = q.u + dt / q.T * (q.stay and 2.5 or 1)
                if q.u >= 1 then off(q)
                else
                    if not q.stay then
                        q.s = B.a
                        local dx, dy = B.rx - q.x, B.ry - q.y
                        if not B.on or dx * dx + dy * dy > 1.7 then q.stay = true
                        else local k = perTick(0.42 - 0.30 * q.u, dt); q.x, q.y = q.x + dx * k, q.y + dy * k end
                    end
                    -- (while he stands still they take turns: half of them in every picture)
                    if quick or i % 2 == B.half or not q.c.vis then
                        local u = q.u
                        local m = PXM * q.k * (0.60 + 0.55 * u ^ 0.7) * open
                        local al = smooth(0, 0.22, u) * (1 - smooth(0.50, 1, u)) * q.s
                        exact(q, al, 0.03)
                        pin(q, q.x, q.y, q.a0 + q.turn * u, m, m * q.w, 1, 1, 1, al)
                    end
                end
            elseif grow and (not few or i % 2 == 1) then sprout(q, i, 0) end
        end
    end
    local function ink(dt, want)
        local q, m = INK, PXM / EFFECT.creep.fine
        if q.x and (abs(S.A.x - q.x) > 2 or abs(S.A.y - q.y) > 0.6 and not S.air) then q.out = true end      -- (he is somewhere else: there it comes up anew)
        if q.out then want = 0 end
        q.a = q.a + clamp(want - q.a, -dt * (q.out and 4.5 or 2), dt * 2.6)
        if q.a < 0.03 then off(q); q.x, q.out = nil, nil; return end
        if not q.x then q.x, q.y = S.A.x, S.A.y end
        q.x = q.x + (S.A.x - q.x) * perTick(0.06, dt)
        if not S.air then q.y = S.A.y end
        if on(q) then
            exact(q, 0.92 * q.a, 0.03)
            pin(q, q.x, q.y, 0, m * (1 + 0.06 * sin(B.t * 1.1)), m * (0.83 + 0.14 * sin(B.t * 0.8)), 1, 1, 1, 0.92 * q.a)
        end
    end
    local function black(dt)
        local A = S.act
        local rest = not A or A.free
        -- (it bursts out of him as soon as he is through with what he is doing. While he attacks it is thinner)
        local want = 0
        if S.ready and CONFIG.BLACK > 0 and J.hx and S.A.x and not (S.down or S.blank) and not (A and (A.kind == "change" or A.kind == "golden")) then
            want = rest and 1 or B.on and 0.55 or 0
        end
        if want <= 0 and not B.on and B.a <= 0 then return end
        B.rx, B.ry = S.A.x + (S.fs or S.face) * (J.hx - 4) * PXM, S.A.y + S.up + (J.hy + 3) * PXM
        if want > 0 and not B.on then
            B.on, B.t = true, 0
            for i = 1, seqLen(SLOT) do off(SLOT[i]); sprout(SLOT[i], i, (i * 3 % 7) / 7 * 0.62) end      -- (each one is at another point of its life)
            playCues(CONFIG.CUE_READY)
            K.flakesAt(S.A.x, S.A.y + 1.0, 2.6, 0.6)
            K.shake(0.05, 0.22)
        elseif want <= 0 and B.on then B.on = false end      -- (it is over: what is there stays where it is and dissolves)
        B.t = B.t + dt
        B.a = B.a + clamp(want * CONFIG.BLACK - B.a, -dt * 2.4, dt * 5)
        if B.a <= 0 and not B.on then
            B.a = 0
            for i = 1, seqLen(SLOT) do off(SLOT[i]) end
            off(THORN); off(RAYS)
            off(INK); INK.a, INK.x, INK.out = 0, nil, nil
            return
        end
        local here = B.on and not S.hidden
        ink(dt, here and min(1, B.a) or 0)
        ribbons(dt, here, not rest)
        -- needles of ink that fly off to all sides
        local u = B.t / 1.1
        local n = floor(u); u = u - n
        local al = smooth(0, 0.2, u) * (1 - smooth(0.45, 1, u)) * min(1, B.a)
        if here and al > 0.03 and on(THORN) then
            local m = PXM * lerp(0.5, 1.5, 1 - (1 - u) ^ 1.6)
            exact(THORN, al, 0.03)
            pin(THORN, B.rx, B.ry, n * 47 % 360, m, m, 1, 1, 1, al)
        else off(THORN) end
        -- thin pale rays, lit from where the ribbons grow
        if here and on(RAYS) then
            local m = PXM * 0.8 * lerp(0.4, 1, min(1, B.t / 0.3))
            local a1 = (0.62 + 0.20 * sin(B.t * 1.9)) * min(1, B.a) * (S.gold and 0.5 or 1)
            exact(RAYS, a1, 0.03)
            pin(RAYS, B.rx, B.ry, 14 * sin(B.t * 0.45), m, m, 1, 1, 1, a1)
        else off(RAYS) end
    end

    -- THE REAL LIGHT: one of the game's own lamps, hidden in him. It shines while the golden light is there, trembles a little, and is looked after every 2 s in case somebody switched it. While
    -- it is off it also waits far above him, so it can't shine there even if the game should not take the switch
    local La = { on = nil, t = -9 }
    local function lamp(lit, x, y)
        local id = devId(CONFIG.LAMP_INPUT)
        if not id then return end
        lit = lit and CONFIG.GLOW_LIGHT > 0
        if La.on ~= lit or S.real >= La.t or S.real < La.t - 3 then
            La.on, La.t = lit, S.real + 2
            mact(id, lit)
            if not lit then sendPos(ent(id), S.A.x or 0, (S.A.y or 0) + CONFIG.PARK_Y) end
        end
        if lit then local j, t = CONFIG.GLOW_SHAKE, S.real; sendPos(ent(id), x + j * sin(t * 13.7), y + j * sin(t * 19.1 + 1)) end
    end

    function K.auraStep(dt)
        duskStep(dt)
        golden(dt)
        black(dt)
        foot(dt, max(min(1, G.a), B.on and min(1, B.a * 1.5) or 0))
        lamp(G.a > 0.35, S.A.x, S.A.y and S.A.y + S.up + 1.05)
    end
    -- (for the tests: what burns just now)
    function K.auras() return G.a, B.a, B.on, Du.a end
end

