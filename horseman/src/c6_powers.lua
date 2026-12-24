---------------------------------------------------------------------
-- 24. FLAMES: a barrage of burning slashes. Every swing of the sword throws a crescent of fire that
--     flies out, burns and throws whatever it passes through, and leaves flames behind it.
---------------------------------------------------------------------
function K.startFlames(R)
    S.act = { kind = "flames", t0 = S.t, R = R, still = false, fired = -1 }
    S.cd.flames = S.t + CONFIG.FLAME_TIME + CONFIG.FLAMES_COOLDOWN
    if R and R.x then K.faceTo(R.x); S.face = S.wantFace or S.face end
end
function K.flamesStep(A)
    local per = CONFIG.FLAME_TIME / CONFIG.FLAME_SLASHES
    local q = S.t - A.t0
    local i = floor(q / per)
    local s = (q - i * per) / per
    if A.R and A.R.x and not A.R.gone then K.faceTo(A.R.x) end
    if i < CONFIG.FLAME_SLASHES then
        -- down, up, down, up: each a full stroke, wound up behind him and thrown with his whole body
        local down = (i % 2 == 0)
        local b0, b1 = down and 208 or 32, down and 32 or 186
        if A.ci ~= i then A.ci = i; A.from = A.b or S.swordAng or CONFIG.SWORD_READY_ANGLE end
        local ang, burn, lean, part = K.stroke(A.from, b0, b1, s, 12, 12)
        A.b = ang
        WANT.sword = ang
        WANT.snap = true
        local sx, sy = K.up(CONFIG.SHOULDER[1], CONFIG.SHOULDER[2])
        K.wantHand(K.handFor(sx, sy, ang, 1.1))
        WANT.lean = down and 0.85 * lean or 12 - 0.55 * lean
        WANT.flare = 1
        A.blade = burn                                          -- (the flame blade flares out of the tip in each stroke)
        -- the slash leaves the sword as it comes past the front
        if A.fired ~= i and (part == 3 or (part == 2 and ((down and ang <= 125) or (not down and ang >= 75)))) then
            A.fired = i
            K.launchWave(A, down)
            K.thump(down and 0.7 or 0.35)
            K.shake(CONFIG.SWING_SHAKE[1] * 0.55, 0.12)
        end
    else
        WANT.flare = 0.5
        A.blade = 0
    end
    if q >= CONFIG.FLAME_TIME + 0.25 then K.endAct() end
end
function K.launchWave(A, down)
    local G = S.G
    if not G then return end
    local ux, uy = S.face, 0
    if A.R and A.R.x and not A.R.gone then
        local dx, dy = A.R.x - G.mid[1], A.R.y - G.mid[2]
        if dx * S.face > 0.5 then
            local a = clamp(math.deg(atan2(dy, abs(dx))), -30, 30) * D2R
            ux, uy = S.face * cos(a), sin(a)
        end
    end
    if seqLen(S.pool.wave) == 0 then
        local W = S.waves
        if seqLen(W) > 0 then give(W[1].c); removeAt(W, 1) end
    end
    local c = take("wave")
    playCues(CONFIG.CUE_SLASH)
    if not c then return end
    S.waves[seqLen(S.waves) + 1] = { c = c, x = G.mid[1], y = G.mid[2], ux = ux, uy = uy, t0 = S.t,
        life = CONFIG.WAVE_RANGE / CONFIG.WAVE_SPEED, hit = {}, tilt = down and -16 or 16, fireT = 0 }
end
function K.wavesStep()
    local W = S.waves
    local dt = S.dt
    local i = 1
    while i <= seqLen(W) do
        local V = W[i]
        local age = S.t - V.t0
        if age >= V.life then
            give(V.c); removeAt(W, i)
        else
            -- (the great slash's crescent has its own size, speed and strength, and runs along the ground)
            local speed = V.speed or CONFIG.WAVE_SPEED
            V.x, V.y = V.x + V.ux * speed * dt, V.y + V.uy * speed * dt
            local k = age / V.life
            local size = lerp(V.s0 or CONFIG.WAVE_SIZE[1], V.s1 or CONFIG.WAVE_SIZE[2], k)
            if V.big then V.y = V.ground + size * 0.42 end
            local dmg, pushK = V.dmg or CONFIG.WAVE_DAMAGE, V.push or CONFIG.WAVE_PUSH
            -- what it passes through: livings (each once), things (each once)
            local hw = max(0.5, size * (V.big and 0.12 or 0.16))
            local hits, n = bodiesIn(V.x, V.y, hw, size * 0.5, 6)
            for j = 1, n do
                local h = hits[j]
                if not V.hit[h.R.rid] then
                    V.hit[h.R.rid] = true
                    K.hurtBody(h.R, dmg)
                    K.ignite(h.p)
                    pushBody(h.R, V.ux * pushK, V.uy * pushK + 1.5)
                    -- a real Energy Saber crosses the body where the slash meets it: it cuts
                    K.bladeFire(CONFIG.BLADE_HIT, h.x - V.ux, h.y - V.uy, h.x, h.y, true)
                    K.bleed(h.x, h.y, 2, (V.ux >= 0) and 1 or -1, 0.4)
                    K.sparkAt(h.x, h.y, 0.6)
                    K.untrance(h.R.rid)
                    S.waveHits = S.waveHits + 1
                    playCues(CONFIG.CUE_BURN)
                end
            end
            local objs, no = objsIn(V.x, V.y, hw, size * 0.5, 3)
            for j = 1, no do
                local O = objs[j]
                if not V.hit[O.rid] then
                    V.hit[O.rid] = true
                    K.hurtObj(O, dmg)
                    K.ignite(O.core)
                    K.pushObj(O, V.ux * pushK * 1.5, 2)
                    -- the giant crescent cuts things too (a real saber through each)
                    if V.big then K.bladeFire(CONFIG.BLADE_HIT, O.x - V.ux, O.y - V.uy, O.x, O.y, true) end
                    S.waveHits = S.waveHits + 1
                end
            end
            -- it leaves flames behind it, across its height (the giant one also sets the ground alight and
            -- throws up dust where it runs); a flame is taken from the oldest if none is free
            if S.t >= V.fireT and not over() then
                V.fireT = S.t + (V.big and 0.12 or CONFIG.WAVE_FLAMES)
                if seqLen(S.pool.fire) + seqLen(S.pool.fire2) == 0 then K.recycleOldest(S.fire) end
                K.flame(V.x - V.ux * 0.3, V.y + rand(-size * 0.35, size * 0.35), V.big and 0.95 or 0.65, 0, CONFIG.FIRE_RISE * 0.6, -V.ux * 5)
                if V.big then
                    if seqLen(S.pool.fire) + seqLen(S.pool.fire2) == 0 then K.recycleOldest(S.fire) end
                    K.flame(V.x - V.ux * 0.6, V.ground + rand(0.1, 0.4), 0.8, 0, CONFIG.FIRE_RISE * 0.8, -V.ux * 3)
                end
            end
            if V.big and S.t >= (V.dustT or 0) and not over() then V.dustT = S.t + 0.25; K.dustAt(V.x, V.ground, 1, 1.8) end
            local f = (V.ux >= 0) and 1 or -1
            local a = math.deg(atan2(V.uy * f, V.ux * f)) + V.tilt
            local px = CONFIG.TEX_PX.wave
            sprScale(V.c, f * size * px[1] / px[2] / (px[1] * TEXEL), size / (px[2] * TEXEL))
            sprMove(V.c, V.x, V.y, f * a)
            sprColor(V.c, 1, 1, 1, clamp((1 - k) / 0.3, 0, 1))
            sprShow(V.c)
            i = i + 1
        end
    end
end

---------------------------------------------------------------------
-- 25. ARMY: he raises the sword, the earth bursts open and skeletons climb out, ARMY_COUNT at a time (one right
--     behind the living nearest in front of him, to cut it off; the rest in front of the horse); as each
--     one crumbles another climbs out, until ARMY_TOTAL have come. They hunt as a
--     pack: the livings are shared out between them (each skeleton already on a living makes it count
--     as SKEL_SHARE metres further away), so none is left alone and none is crowded; on each living they
--     take both sides (the second one leaps clean over it to get behind it); two on one side keep
--     apart; they lead a living that runs; they run when far and stalk when near, leap in from a few
--     metres and land cutting, cut low at a living that is down, and cut faster at one in a trance.
--     With nobody to fight they fall in behind the Horseman and follow him. After SKEL_LIFE seconds
--     they crumble into bones.
---------------------------------------------------------------------
local SPX = CONFIG.SKEL_HEIGHT / 75     -- metres per skeleton picture pixel (75 pixels from the soles to the skull)
local SKN = 0
local BONE_COL = { 1, 0.95, 0.85 }
local SPOTS, SPOTF = {}, {}              -- where an army comes up (made once, refilled)
function K.startArmy()
    S.act = { kind = "army", t0 = S.t, still = true, horse = "rear", rearK = 0, rearAngle = 12 }
    S.cd.army = S.t + CONFIG.ARMY_COOLDOWN
    playCues(CONFIG.CUE_ARMY)
end
function K.armyStep(A)
    local q = S.t - A.t0
    local R0 = CONFIG.ARMY_RAISE
    local e = easeIO(min(1, q / R0))
    local W = K.WRIST_REST
    K.wantHand(K.up(W[1] - 10, W[2] + 30))
    WANT.sword = 180
    WANT.flare = e
    WANT.lean = -4 * e
    A.rearK = (q < R0) and e or max(0, 1 - (q - R0) / 0.5)
    if q >= R0 and not A.raised then
        A.raised = true
        K.raiseDead()
        K.shake(0.09, 0.8)
    end
    if q >= R0 + 0.6 then K.endAct() end
end
function K.raiseDead()
    K.climbTake()
    K.seek(CONFIG.SKEL_SEEK)
    local n = CONFIG.ARMY_COUNT
    local Z = S.skels
    -- those still climbing out, or waiting for their turn, count as the first of the new army
    local rising = 0
    for i = 1, seqLen(Z) do if Z[i].mode == "rise" and not Z[i].ending then rising = rising + 1 end end
    n = max(0, n - rising)
    -- room for the new ones: the oldest crumble now (their pictures come free a moment later)
    local free = seqLen(S.pool.skbody)
    local i = 1
    while free < n and i <= seqLen(Z) do
        if not Z[i].ending and Z[i].mode ~= "rise" then Z[i].ending = S.t; free = free + 1 end
        i = i + 1
    end
    -- the two livings nearest in front of him: a skeleton comes up right behind each (facing back at it)
    local a, ad, b, bd = nil, 1e9, nil, 1e9
    for _, R in pairs(S.life.roots) do
        if R.x and not R.gone and not R.eaten and abs(R.y - S.A.y - 1) < 3 then
            local d = (R.x - S.A.x) * S.face
            if d > 0.5 and d < CONFIG.SKEL_SEEK then
                d = d + (R.piece and 300 or 0) + (R.dead and 1000 or 0)      -- (whole and alive ones first)
                if d < ad then b, bd = a, ad; a, ad = R, d elseif d < bd then b, bd = R, d end
            end
        end
    end
    local tr = CONFIG.ARMY_TRAP
    local m = 0
    if a and n > 0 then m = m + 1; SPOTS[m], SPOTF[m] = a.x + S.face * rand(tr[1], tr[2]), -S.face end
    if b and n > 3 then m = m + 1; SPOTS[m], SPOTF[m] = b.x + S.face * rand(tr[1], tr[2]), -S.face end
    local sp = CONFIG.ARMY_SPREAD
    for k = m + 1, n do
        SPOTS[k] = S.A.x + S.face * (lerp(sp[1], sp[2], (k - m - 1) / max(1, n - m - 1)) + rand(-0.3, 0.3))
        SPOTF[k] = S.face
    end
    local made = 0
    for k = 1, n do
        if K.newSkel(SPOTS[k], S.A.y, SPOTF[k]) then made = made + 1 end
    end
    S.risen = S.risen + made
    -- the rest of the army waits in the ground
    S.reserve, S.reserveT = max(0, CONFIG.ARMY_TOTAL - rising - made), S.t + 1.2
    log("[Horsemen] army: " .. made .. " skeletons climb out" .. ((m > 0) and (" (" .. m .. " behind the livings, to trap them)") or "")
        .. ((S.reserve > 0) and ("; " .. S.reserve .. " more wait in the ground") or ""))
end
function K.newSkel(x, y, face)
    local P = S.pool
    if seqLen(P.skbody) == 0 or seqLen(P.skarmF) == 0 or seqLen(P.skarmB) == 0
       or seqLen(P.sklegF) == 0 or seqLen(P.sklegB) == 0 then return false end
    SKN = SKN + 1
    -- (there is one white-haired skeleton: each one climbs out when the one before it has)
    local delay = max(0, (S.climbEnd or 0) - S.t)
    S.climbEnd = S.t + delay + CONFIG.ARMY_RISE
    S.skels[seqLen(S.skels) + 1] = {
        n = SKN, x = x, y = y, h = 0, t0 = S.t, delay = delay, face = face, side = face, slot = 0, gslot = 0,
        life = CONFIG.SKEL_LIFE * rand(0.75, 1.1),
        ph = rand(0, 1), sy = 0.1, al = 0, lean = 0, legA = 0, armFA = 0, armBA = 0, mode = "rise", sep = 0,
        cutT = S.t + rand(0.2, 0.6), leapT = S.t + rand(0.4, 1.4), seekT = 0, lastT = S.t, tvx = 0,
        body = take("skbody"), armF = take("skarmF"), armB = take("skarmB"), legF = take("sklegF"), legB = take("sklegB") }
    return true
end
function K.skelFree(Z)
    if Z.T and Z.T.skN then Z.T.skN = max(0, Z.T.skN - 1) end
    if Z.body then give(Z.body); Z.body = nil end
    if Z.armF then give(Z.armF); Z.armF = nil end
    if Z.armB then give(Z.armB); Z.armB = nil end
    if Z.legF then give(Z.legF); Z.legF = nil end
    if Z.legB then give(Z.legB); Z.legB = nil end
    if Z.mound then give(Z.mound); Z.mound = nil end
    if S.climber == Z then K.climbHide() end
end
-- bones flying apart (a skeleton crumbling)
function K.bonesAt(x, y, n)
    for _ = 1, n do
        if seqLen(S.pool.bone) == 0 then K.recycleOldest(S.bones) end
        local w = rand(0.13, 0.21)
        fx(S.bones, "bone", x + rand(-0.25, 0.25), y + rand(0.3, 1.3), rand(0, 360), w, w * 0.66,
           rand(1.6, 2.4), rand(-2.2, 2.2), rand(1.0, 3.5), K.X(K.WHITE, 1, rand(-400, 400)))
    end
end
-- choosing its meal: the nearest living, but each skeleton already on one counts SKEL_SHARE metres (so they share
-- the livings out instead of all piling on one), a dead one or a loose piece a few metres more; with no living in
-- sight, the nearest loose thing that is not too big
function K.skelChoose(Z)
    local best, bc = nil, 1e9
    for _, R in pairs(S.life.roots) do
        if R.x and not R.gone and not R.eaten and abs(R.y - Z.y - 0.9) < 2.6 then
            local d = abs(R.x - Z.x)
            if d <= CONFIG.SKEL_SEEK then
                local on = R.skN or 0
                if Z.T == R then on, d = on - 1, d - 0.8 end
                local c = d + CONFIG.SKEL_SHARE * max(0, on) + (R.dead and 4 or 0) + (R.piece and 5 or 0)
                if c < bc then best, bc = R, c end
            end
        end
    end
    if best or not CONFIG.SKEL_EAT_THINGS then return best end
    for _, O in pairs(S.life.objs) do
        if O.x and not O.gone and not O.eaten and (O.r or 9) <= CONFIG.SKEL_THING_SIZE and abs(O.y - Z.y - 0.6) < 1.4 then
            local on = O.skN or 0
            if Z.T == O then on = on - 1 end
            local c = abs(O.x - Z.x) + CONFIG.SKEL_SHARE * max(0, on)
            if c < bc then best, bc = O, c end
        end
    end
    return best
end
-- THE MEAL: every cut also bites. A body is eaten limb by limb, the ends of its limbs first, its trunk and head last
-- (a body's parts are listed from the trunk outward): the limb being eaten rots dark, then it is gone (hidden and no
-- longer solid). When nothing is left, every piece is frozen, so nothing can fall through the map.
function K.eat(R, bites)
    local P = R.parts
    local n = seqLen(P)
    if n == 0 or R.eaten then return end
    local last = (n > 1) and 2 or 1                          -- (1 is the body's own frame: it goes with the last bite)
    local i = R.bi or n
    R.bk = (R.bk or 0) + bites
    while i >= last do
        local p = P[i]
        if S.gone[p._id] then i = i - 1; R.bcol = nil        -- (eaten already, as a loose piece)
        elseif R.bk >= 1 then
            R.bk, R.bcol = R.bk - 1, nil
            K.gnawOff(p, R.living)
            i = i - 1
        else
            -- the rot in the limb that is next
            local C = R.bc
            if not R.bcol then
                local r, g, b = call(p, "getColor")
                C = C or {}
                C[1], C[2], C[3] = fin(r) and r or 1, fin(g) and g or 1, fin(b) and b or 1
                R.bc, R.bcol = C, true
            end
            local T, k = CONFIG.ROT_TINT, 0.25 + 0.75 * R.bk
            setColor(p, lerp(C[1], T[1], k), lerp(C[2], T[2], k), lerp(C[3], T[3], k), 1)
            break
        end
    end
    R.bi = i
    if i < last then
        R.eaten = true
        if n > 1 then K.gnawOff(P[1], false) end
        BUD.n = BUD.n + n
        for j = 1, n do ecall(P[j], "freeze", 1) end
        S.life.cls[R.rid] = "never"
        S.eaten = (S.eaten or 0) + 1
        log("[Horsemen] army: " .. (R.living and "a living" or "a thing") .. " is eaten, nothing is left of it")
    end
end
function K.gnawOff(p, living)
    S.gone[p._id] = true
    BUD.n = BUD.n + 3
    ecall(p, "setVisible", 0)
    ecall(p, "setCollisionEnabled", 0)
    if living then ecall(p, "setHealth", 0) end
    S.limbs = (S.limbs or 0) + 1
end
-- a skeleton piece: its picture pixel (ax, ay) on skeleton point (lx, ly) (pixels from its feet, x the
-- way it faces), turned rot degrees; sh: how bright (the far limbs are darker)
local function sput(Z, c, kind, ax, ay, lx, ly, rot, sh)
    if not c then return end
    local P = PIECE[kind]
    local ox, oy = P.w * 0.5 - ax, ay - P.h * 0.5
    local r = rot * D2R
    local cx, cy = lx + ox * cos(r) - oy * sin(r), ly + ox * sin(r) + oy * cos(r)
    local f = Z.face
    sprScale(c, f * SPX / TEXEL, Z.sy * SPX / TEXEL)
    sprMove(c, Z.x + f * cx * SPX, Z.y + Z.h + cy * SPX * Z.sy, f * rot)
    sprColor(c, sh, sh, sh, Z.al)
    sprShow(c)
end
function K.skelDraw(Z)
    -- (it moves every tick; its limbs turn every other tick)
    if (Z.n + S.frame) % 2 == 0 or not Z.dLeg then
        Z.dLeg, Z.dLean, Z.dAF, Z.dAB = Z.legA or 0, Z.lean, Z.armFA or 0, Z.armBA or 0
    end
    local legA = Z.dLeg
    local hipY = 33 * cos(legA * D2R) - 0.5
    local rot = -Z.dLean
    local shx, shy = K.rotAbout(-1, 26 + hipY, 0, hipY, rot)
    -- the far leg and arm, the body, the near leg, the near arm (the bone blade) in front
    sput(Z, Z.legB, "sklegB", 5, 1, -1, hipY, -legA, 0.7)
    sput(Z, Z.armB, "skarmB", 4, 1, shx - 1, shy, Z.dAB, 0.7)
    sput(Z, Z.body, "skbody", 15, 44, 0, hipY, rot, 1)
    sput(Z, Z.legF, "sklegF", 5, 1, 1, hipY, legA, 1)
    sput(Z, Z.armF, "skarmF", 5, 1, shx + 1, shy, Z.dAF, 1)
end
-- 25b. THE CLIMB: the white-haired skeleton (your pictures) claws its way out of the broken earth: one hand
-- bursts through, then the other; they grope about and slam down on the edge; it heaves its skull out, then its
-- ribs and hips; the near foot steps over the edge, it pushes itself up and drags the other leg out behind it.
-- Then its hair burns away and it is one of the old skeletons. (One set of its pictures: they climb in turn.)
function K.climbRig()                        -- (its own function: the main script may hold at most 200 locals)
    local UNIT = CONFIG.SKEL_HEIGHT / 187     -- metres per pixel of its pictures (187 pixels from the soles to the skull)
    local HIP, FAR = 108.5, 0.66              -- its hips' height over its soles; how bright the far arm and leg are
    local L1, L2, T0, H0 = 43.55, 52.01, atan2(-2, 43.5), atan2(-1, 52)     -- thigh and shin, and how they lean in the picture
    local acos = math.acos
    local PART, SET = {}, {}                  -- each part's measures, and the picture that shows it
    for i = 1, seqLen(CONFIG.WHITE) do
        local d = CONFIG.WHITE[i]
        local px = CONFIG.TEX[d.tex]
        PART[d.k] = { w = px[1], h = px[2], ax = px[1] * 0.5 - d.at[1], ay = d.at[2] - px[2] * 0.5 }
    end
    function K.climbTake() for k in pairs(PART) do if not SET[k] then SET[k] = take(k) end end end
    function K.climbReady() return SET.whtrunk ~= nil and SET.whhead ~= nil end
    function K.climbHide()
        for k in pairs(PART) do if SET[k] then sprHide(SET[k]) end end
        S.climber = nil
    end
    local function seg(q, a, b) return clamp((q - a) / (b - a), 0, 1) end
    local function out(q) return 1 - (1 - q) * (1 - q) end
    -- part k with its joint on (lx, ly) (pixels from the ground under its hips, x the way it faces), turned rot
    -- degrees, long times its length. What is deeper in the ground than the mound can hide is not shown.
    local function put(Z, k, lx, ly, rot, sh, al, long)
        local c, d = SET[k], PART[k]
        if not c then return end
        long = long or 1
        local r = rot * D2R
        local cs, sn = cos(r), sin(r)
        local oy = d.ay * long
        local x, y = (lx + d.ax * cs - oy * sn) * UNIT, (ly + d.ax * sn + oy * cs) * UNIT + Z.wh
        local low = y - (abs(cs) * d.h * long + abs(sn) * d.w) * 0.5 * UNIT
        local e = 1 - x * x / 0.3                -- (the mound is about 0.55 m to each side, deepest in the middle)
        al = al * clamp((low + ((e > 0) and 0.2 * sqrt(e) or 0)) / 0.06, 0, 1)
        if al < 0.03 then sprHide(c); return end
        local f = Z.face
        sprScale(c, f * UNIT / TEXEL, long * UNIT / TEXEL)
        sprMove(c, Z.x + f * x, Z.y + y, f * rot)
        sprColor(c, sh, sh, sh, al)
        sprShow(c)
    end
    -- the near arm's angles that bring the claws to (x, y); s = 1 with the elbow up, -1 with it back
    local function handTo(sx, sy, x, y, s)
        local dx, dy = x - sx, y - sy
        local d = clamp(sqrt(dx * dx + dy * dy), 10, 72.4)
        local u = atan2(dx, -dy) + s * acos(clamp((32.5 * 32.5 + d * d - 40.3 * 40.3) / (65 * d), -1, 1))
        local ex, ey = sx + 32.5 * sin(u), sy - 32.5 * cos(u)
        return u / D2R, atan2(x - ex, ey - y) / D2R - 7
    end
    -- the ankle over a foot at (fx, fy) with its heel lifted p degrees (it stands on its toes)
    local function ankle(fx, fy, p)
        local r = p * D2R
        return fx + 15 - 15 * cos(r) + 13 * sin(r), fy + 15 * sin(r) + 13 * cos(r)
    end
    -- k 0..1: how far the climb is
    function K.climbStep(Z, k)
        -- how far under standing it is (pixels): the burst, the groping, two heaves, the step, standing up
        local h
        if k < 0.11 then h = lerp(-238, -182, out(k / 0.11))
        elseif k < 0.27 then h = lerp(-182, -174, (k - 0.11) / 0.16)
        elseif k < 0.42 then h = lerp(-174, -124, easeIO((k - 0.27) / 0.15))
        elseif k < 0.48 then h = lerp(-124, -128, sin(pi * (k - 0.42) / 0.06))
        elseif k < 0.64 then h = lerp(-124, -46, easeIO((k - 0.48) / 0.16))
        elseif k < 0.78 then h = lerp(-46, -40, (k - 0.64) / 0.14)
        else h = lerp(-40, 0, easeIO((k - 0.78) / 0.15)) end
        Z.wh = h * UNIT
        local ground = -h                                      -- the ground's height in its own pixels
        local al = seg(k, 0.055, 0.085) * (1 - seg(k, 0.94, 0.995))     -- (first the earth bulges)
        local lean, up = easeIO(seg(k, 0.44, 0.62)), easeIO(seg(k, 0.78, 0.93))
        local tor = lerp(lerp(lerp(6, 14, seg(k, 0.27, 0.42)), 40, lean), 10, up)
        local hd = lerp(lerp(lerp(-20, -26, seg(k, 0.27, 0.40)), 2, easeIO(seg(k, 0.46, 0.60))), 4, up)
            + 9 * sin(S.t * 23 + Z.n) * sin(pi * seg(k, 0.36, 0.50))                        -- it shakes the earth off
        local r = -tor * D2R
        local c, s = cos(r), sin(r)
        local hx, hy = 0, HIP + lerp(-12, -4, up)
        local sx, sy = hx - 5 * c - 44 * s, hy - 5 * s + 44 * c                              -- its shoulders
        local g = S.t * 11 + Z.n
        -- the tail hangs down the hole and whips up when it is out
        local tu = easeIO(seg(k, 0.66, 0.88))
        put(Z, "whtail", hx - 9 * c - 13.5 * s, hy - 9 * s + 13.5 * c, -tor + lerp(80, -6, tu) + 7 * sin(S.t * 7), 1, al)
        -- the far arm: up through the ground a moment later, then on the edge, then at its side. One picture,
        -- as long as a bent arm looks from the side; what is still in the ground is left out
        local s2, r2 = seg(k, 0.25, 0.32), easeIO(seg(k, 0.76, 0.90))
        s2 = s2 * s2                                           -- (they come down hard)
        local ax, ay = sx + 4, sy + 1
        local a = (166 + 8 * sin(g * 0.9 + 2)) * D2R
        local px, py = ax + 72.5 * sin(a), ay - 72.5 * cos(a) - 46 * (1 - out(seg(k, 0.05, 0.19)))
        px, py = lerp(px, sx * 0.25 + 15, s2), lerp(py, ground + 10, s2)
        px, py = lerp(px, ax + 27, r2), lerp(py, ay - 60, r2)
        if ay < ground - 14 and py > ground - 14 then ax, ay = lerp(ax, px, (ground - 14 - ay) / (py - ay)), ground - 14 end
        local dx, dy = px - ax, py - ay
        local d = sqrt(dx * dx + dy * dy)
        put(Z, "wharm", ax, ay, atan2(dx, -dy) / D2R - 3.9, FAR, (d > 9 and py > ground) and al or 0, d / 72.7)
        -- the far leg: dragged out as it stands up, lifted over the edge and set down behind
        local dr = seg(k, 0.80, 0.95)
        px, py = ankle(lerp(-6, -14, dr), 34 * (1 - dr) * min(1, dr * 3), 40 * (1 - dr))
        dx, dy = px - hx - 2, py - hy
        d = sqrt(dx * dx + dy * dy)
        put(Z, "whleg", hx + 2, hy, atan2(dx, -dy) / D2R + 1.8, FAR, al * seg(k, 0.76, 0.81), clamp(d / 95.5, 0.4, 1.02))
        put(Z, "whtrunk", hx, hy, -tor, 1, al)
        put(Z, "whhead", hx - c - 52.5 * s, hy - s + 52.5 * c, -hd, 1, al)
        -- the near leg: up over the edge and down on the ground in front of it
        local st = easeIO(seg(k, 0.62, 0.77))
        px, py = ankle(lerp(3, 14, st), ground + lerp(-34, 0, st) + 40 * sin(pi * st), 34 * (1 - st))
        dx, dy = px - hx, py - hy
        d = clamp(sqrt(dx * dx + dy * dy), 14, L1 + L2 - 0.4)
        a = atan2(dx, -dy) + acos(clamp((L1 * L1 + d * d - L2 * L2) / (2 * L1 * d), -1, 1))
        local kx, ky = hx + L1 * sin(a), hy - L1 * cos(a)
        local vf = al * seg(k, 0.61, 0.65)
        put(Z, "whthigh", hx, hy, (a - T0) / D2R, 1, vf)
        put(Z, "whshin", kx, ky, (atan2(px - kx, ky - py) - H0) / D2R, 1, vf)
        -- the near arm: straight up, then on the edge, then out in front like the bone blade it turns into
        local s1, r1 = seg(k, 0.21, 0.28), easeIO(seg(k, 0.80, 0.93))
        s1 = s1 * s1
        local u1, f1 = handTo(sx, sy, sx * 0.25 + 30, ground + 11, lerp(1, -1, seg(k, 0.60, 0.65)))
        local u = lerp(lerp(171 + 8 * sin(g), u1, s1), 62, r1)
        local f = lerp(lerp(186 + 24 * sin(g + 0.8), f1, s1), 80, r1)
        put(Z, "whuarm", sx, sy, u, 1, al)
        put(Z, "whfore", sx + 32.5 * sin(u * D2R), sy - 32.5 * cos(u * D2R), f, 1, al)
        -- earth flies when the claws and the foot come down
        if (not Z.beat and k >= 0.28) or (Z.beat == 1 and k >= 0.77) then
            Z.beat = (Z.beat or 0) + 1
            K.dustAt(Z.x + Z.face * 0.25, Z.y, 1, 0.55)
        end
        -- it is out: its hair burns away, and it is one of the old skeletons
        if k >= 0.89 then
            if not Z.burnt then
                Z.burnt = true
                playCues(CONFIG.CUE_BURN)
                for i = 1, 3 do
                    if seqLen(S.pool.fire) == 0 and seqLen(S.pool.fire2) == 0 then K.recycleOldest(S.fire) end
                    K.flame(Z.x + rand(-0.12, 0.12), Z.y + 0.25 + 0.42 * i, 0.75, 0, 0.6, 0)
                end
            end
            Z.sy, Z.al, Z.legA, Z.lean, Z.armFA, Z.armBA = 1, seg(k, 0.89, 0.95), 0, 10, 72, 18
            K.skelDraw(Z)
        end
    end
end
K.climbRig()
-- walking, running (legs and arms swing, it leans in), or standing ready (feet apart, the blade up and
-- twitching)
function K.skelGait(Z, v, dt, far)
    local sp = abs(v)
    if sp > 0.05 then
        Z.ph = Z.ph + sp * dt / (far and 1.3 or 0.8)
        local w = Z.ph * 2 * pi
        Z.legA = (far and 38 or 24) * sin(w)
        Z.lean = far and 20 or ((v * Z.face < 0) and 4 or 10)
        Z.armBA = -10 + (far and 40 or 18) * sin(w)
        Z.armFA = (far and 75 or 65) - (far and 30 or 12) * sin(w)
        if far and S.t - (S.rattleT or -9) > 1.2 and math.random() < 0.2 then S.rattleT = S.t; playCues(CONFIG.CUE_SKEL_RUN) end
    else
        Z.legA = (Z.legA or 0) + (12 - (Z.legA or 0)) * 0.25
        Z.lean = 10 + 2 * sin(S.t * 2.1 + Z.n)
        Z.armFA = 72 + 8 * sin(S.t * 5.3 + Z.n)
        Z.armBA = 18 + 5 * sin(S.t * 3.1 + Z.n)
    end
end
function K.skelStartLeap(Z, T, vault)
    local dir = (T.x >= Z.x) and 1 or -1
    Z.mode, Z.lt0, Z.lx0, Z.vault = "leap", S.t, Z.x, vault
    if vault then
        Z.lx1, Z.ldur, Z.lhgt = T.x + dir * CONFIG.SKEL_REACH * 0.8, 0.62, 2.1
    else
        Z.lx1, Z.ldur, Z.lhgt = T.x - dir * CONFIG.SKEL_REACH * 0.7, 0.42, 0.8
    end
    Z.face = dir
    Z.leapT = S.t + CONFIG.SKEL_LEAP_GAP * rand(0.8, 1.3)
    S.skelLeaps = S.skelLeaps + 1
    K.dustAt(Z.x, Z.y, 1, 0.6)
    if S.t - (S.skelSndT or -9) > 0.3 then S.skelSndT = S.t; playCues(CONFIG.CUE_SKEL_RUN) end
end
function K.skelLeap(Z)
    local e = clamp((S.t - Z.lt0) / Z.ldur, 0, 1)
    local T = Z.T
    -- a lunge follows the living as it moves (it steers in the air)
    if T and T.x and not Z.vault then
        local dir = (T.x >= Z.lx0) and 1 or -1
        Z.lx1 = lerp(Z.lx1, T.x - dir * CONFIG.SKEL_REACH * 0.7, 0.2)
    end
    Z.x = lerp(Z.lx0, Z.lx1, e)
    Z.h = 4 * Z.lhgt * e * (1 - e)
    Z.legA = 30 * sin(pi * e)
    if Z.vault then Z.lean, Z.armFA, Z.armBA = -10 + 40 * e, 140, 120
    else Z.lean, Z.armFA, Z.armBA = 16, 200, 40 end
    if e >= 1 then
        Z.h = 0
        K.dustAt(Z.x, Z.y, 1, 0.7)
        if Z.vault or not (T and T.x) then Z.mode = "hunt"
        else
            -- it lands cutting
            Z.face = (T.x >= Z.x) and 1 or -1
            Z.mode, Z.ct0, Z.hitDone, Z.low = "cut", S.t - 0.2, false, (T.y - Z.y) < 0.55
        end
    end
end
-- a cut with the bone blade: up and back, then down through whatever is in front of it
function K.skelCut(Z, dt)
    local q = S.t - Z.ct0
    local T = Z.T
    local endA = Z.low and 5 or 40
    local lean = Z.low and 34 or 22
    if q < 0.2 then
        if T and T.x then Z.face = (T.x >= Z.x) and 1 or -1 end
        local e = easeIO(q / 0.2)
        Z.armFA, Z.armBA, Z.lean, Z.legA = lerp(70, 205, e), lerp(20, -30, e), lerp(12, -6, e), 14
    elseif q < 0.32 then
        local e = (q - 0.2) / 0.12
        Z.armFA, Z.armBA, Z.lean, Z.legA = lerp(205, endA, e), lerp(-30, 40, e), lerp(-6, lean, e), 18
        Z.x = Z.x + Z.face * 0.9 * dt               -- a step into it
        if e >= 0.5 and not Z.hitDone then Z.hitDone = true; K.skelHit(Z) end
    else
        local e = easeIO((q - 0.32) / 0.16)
        Z.armFA, Z.armBA, Z.lean, Z.legA = lerp(endA, 70, e), lerp(40, 20, e), lerp(lean, 12, e), 14
    end
    if q >= 0.48 then
        Z.mode = "hunt"
        local g = CONFIG.SKEL_CUT_GAP
        Z.cutT = S.t + rand(g[1], g[2]) * ((T and S.trance[T.rid]) and 0.6 or 1)
    end
end
function K.skelHit(Z)
    local bx = Z.x + Z.face * 0.75
    local by = Z.y + Z.h + (Z.low and 0.35 or 0.95)
    -- the one it is after, if its blade reaches it; else whoever is in the way
    local hits, n = bodiesIn(bx, by, 0.35, 0.25, 4)
    local R, hx, hy = nil, nil, nil
    for i = 1, n do
        local h = hits[i]
        if not h.R.eaten and (not R or h.R == Z.T) then R, hx, hy = h.R, h.x, h.y end
    end
    if not R then
        -- no living there: is it a thing?
        if not CONFIG.SKEL_EAT_THINGS then return end
        local objs, no = objsIn(bx, by, 0.5, 0.7, 4)
        for i = 1, no do
            local O = objs[i]
            if O.r <= CONFIG.SKEL_THING_SIZE and (not R or O == Z.T) then R, hx, hy = O, O.x, O.y end
        end
        if not R then return end
        K.hurtObj(R, CONFIG.SKEL_DAMAGE)
        K.sparkAt(hx, hy, 0.45, BONE_COL)
        K.dustAt(hx, max(Z.y, hy - 0.2), 1, 0.5)
    else
        K.hurtBody(R, CONFIG.SKEL_DAMAGE, true)
        -- a real Energy Saber goes through it with the cut, down and forward, now through one place, now another
        -- (his own sword's cuts come first: only while more than one is ready)
        local B = S.blades
        if S.t >= (S.skSaberT or 0) and B and seqLen(B.ready[CONFIG.BLADE_HIT]) >= 2 then
            S.skSaberT = S.t + CONFIG.SKEL_SABER
            local cy = hy + (Z.low and 0 or rand(-0.45, 0.45))
            if K.bladeFire(CONFIG.BLADE_HIT, hx - Z.face * 0.5, cy + 0.8, hx, cy, true) then S.skSabers = (S.skSabers or 0) + 1 end
        end
        -- it staggers under the blow, but it does not get away
        if not S.trance[R.rid] and not (S.act and S.act.kind == "chain" and S.act.R == R) then pushBody(R, Z.face * 1.5, 1.3) end
        K.bleed(hx, hy, 2, Z.face, 0.6)
        K.sparkAt(hx, hy, 0.45, BONE_COL)
    end
    K.eat(R, CONFIG.SKEL_BITE)
    S.skelCuts = S.skelCuts + 1
    if S.t - (S.skelCutSndT or -9) > 0.15 then S.skelCutSndT = S.t; playCues(CONFIG.CUE_SKEL_CUT) end
end
-- hunting its living
function K.skelHunt(Z, T, dt)
    Z.mode = "hunt"
    -- how fast the living is moving, to lead it
    local tv = (T.x - (Z.ltx or T.x)) / max(dt, 0.001)
    Z.ltx = T.x
    Z.tvx = Z.tvx + (clamp(tv, -12, 12) - Z.tvx) * 0.25
    local dxT = T.x - Z.x
    local dist = abs(dxT)
    local px = T.x + Z.tvx * clamp(dist / CONFIG.SKEL_RUN, 0, 0.7)
    local mySide = (Z.x >= T.x) and 1 or -1
    local lp = CONFIG.SKEL_LEAP
    -- on the wrong side and close: it leaps clean over the living, to take the other side
    if mySide ~= Z.side and dist < lp[2] and S.t >= Z.leapT then K.skelStartLeap(Z, T, true); return end
    -- from a few metres it may leap in and land cutting
    if mySide == Z.side and dist >= lp[1] and dist <= lp[2] and S.t >= Z.leapT and S.t >= Z.cutT
       and math.random() < 2 * dt then K.skelStartLeap(Z, T, false); return end
    -- in reach: a cut (low if the living is down)
    if dist <= CONFIG.SKEL_REACH + 0.2 and S.t >= Z.cutT then
        Z.face = (dxT >= 0) and 1 or -1
        Z.mode, Z.ct0, Z.hitDone, Z.low = "cut", S.t, false, (T.y - Z.y) < 0.55
        return
    end
    -- where it stands: its side of the living, a cut's reach away, behind the others on that side (until
    -- it can leap over, one on the wrong side waits on the side it is on)
    local side = (mySide ~= Z.side and S.t < Z.leapT) and mySide or Z.side
    local gx = px + side * (CONFIG.SKEL_REACH * 0.8 + (Z.slot or 0) * CONFIG.SKEL_SPACE)
    local far = dist > 4
    local sp = far and CONFIG.SKEL_RUN or CONFIG.SKEL_WALK
    local v = clamp((gx - Z.x) * 4, -sp, sp) + Z.sep * 0.6
    Z.sep = 0
    if abs(v) < 0.05 then v = 0 end
    Z.x = Z.x + v * dt
    Z.face = (dxT >= 0) and 1 or -1         -- it keeps its eyes on the living (stalking backwards if it must)
    K.skelGait(Z, v, dt, far)
end
-- nobody to fight: it falls in behind the Horseman and follows him
function K.skelGuard(Z, dt)
    Z.mode = "guard"
    local gx = S.A.x - S.face * (2.2 + 0.7 * Z.gslot)
    local dx = gx - Z.x
    local far = abs(dx) > 4
    local sp = far and CONFIG.SKEL_RUN or CONFIG.SKEL_WALK
    local v = clamp(dx * 3, -sp, sp) + Z.sep * 0.6
    Z.sep = 0
    if abs(v) < 0.08 then v = 0 end
    Z.x = Z.x + v * dt
    if v ~= 0 then Z.face = (v > 0) and 1 or -1 else Z.face = S.face end
    K.skelGait(Z, v, dt, far)
end
function K.skelStep(Z, dt)
    local age = S.t - Z.t0
    if age < Z.delay then return end
    local q = age - Z.delay
    local RISE = CONFIG.ARMY_RISE
    if q < RISE then
        -- climbing out of the broken earth
        local k = q / RISE
        if not Z.cracked then
            Z.cracked = true
            Z.mound = take("mound")
            if not S.climber and K.climbReady() then S.climber = Z end
            K.dustAt(Z.x, Z.y, 2, 0.8)
            if S.t - (S.riseSndT or -9) > 0.25 then S.riseSndT = S.t; playCues(CONFIG.CUE_RISE) end
        end
        -- the earth is pushed up in front of it, and swells with each heave
        if Z.mound then
            local w = CONFIG.MOUND_WIDTH / (CONFIG.TEX_PX.mound[1] * TEXEL) * (0.68 + 0.32 * easeIO(min(1, q / 0.22)))
            local down = 1 - clamp((RISE - q) / CONFIG.MOUND_TIME, 0, 1)        -- it sinks back at the end
            sprScale(Z.mound, w * Z.face, w * (0.92 + 0.12 * sin(3.1416 * k)) * (1 - 0.45 * down))
            sprMove(Z.mound, Z.x, Z.y - 0.01 - 0.05 * down, 0)
            sprColor(Z.mound, 1, 1, 1, min(1, 0.5 + q / 0.1) * (1 - down * down))
            sprShow(Z.mound)
        end
        if S.climber == Z then K.climbStep(Z, k); return end
        -- (without the white-haired one's pictures: it grows up out of the ground, the blade arm first)
        Z.sy = 0.1 + 0.9 * easeIO(min(1, k / 0.7))
        Z.al = clamp(k / 0.4, 0, 1)
        local d = clamp((k - 0.7) / 0.3, 0, 1)
        Z.armFA = lerp(175 + 8 * sin(S.t * 9), 72, d)
        Z.armBA = lerp(165 + 8 * sin(S.t * 8), 18, d)
        Z.legA = 0
        Z.lean = lerp(-6, 10, d)
        K.skelDraw(Z)
        return
    end
    if S.climber == Z then K.climbHide() end
    if Z.mound then give(Z.mound); Z.mound = nil end
    if not Z.ending and q >= Z.life then Z.ending = S.t end
    if Z.ending then
        -- crumbling: it falls apart into bones
        if not Z.crumbled then
            Z.crumbled = true
            K.bonesAt(Z.x, Z.y + Z.h, 1)
            S.crumbled = S.crumbled + 1
            if S.t - (S.crumbleSndT or -9) > 0.3 then S.crumbleSndT = S.t; playCues(CONFIG.CUE_CRUMBLE) end
        end
        local k = clamp((S.t - Z.ending) / 0.8, 0, 1)
        Z.sy, Z.al = 1 - 0.7 * k, 1 - k
        Z.lean = Z.lean + 70 * dt
        Z.armFA = Z.armFA + (-20 - Z.armFA) * 0.2
        Z.h = max(0, Z.h - 3 * dt)
        K.skelDraw(Z)
        if k >= 1 then Z.done = true end
        return
    end
    Z.sy, Z.al = 1, 1
    -- its living: dropped at once when it is gone; chosen again every half second
    local T = Z.T
    if T and (T.gone or T.eaten or not T.x or (S.life.roots[T.rid] ~= T and S.life.objs[T.rid] ~= T)) then T = nil; Z.T = nil end
    if S.t >= Z.seekT or not T then
        Z.seekT = S.t + 0.5 + 0.04 * (Z.n % 5)
        local nt = K.skelChoose(Z)
        if nt ~= T then
            Z.T, T = nt, nt
            if nt then
                -- its side of it: the one it is on, unless more of the pack are on that side already
                local mine = (Z.x >= nt.x) and 1 or -1
                local onMine = (mine > 0) and (nt.skR or 0) or (nt.skL or 0)
                local onOther = (mine > 0) and (nt.skL or 0) or (nt.skR or 0)
                Z.side = (onMine > onOther) and -mine or mine
                Z.tvx, Z.ltx = 0, nt.x
                Z.cutT = max(Z.cutT, S.t + 0.25 + 0.2 * Z.slot)
            end
        end
    end
    if Z.mode == "leap" then K.skelLeap(Z)
    elseif Z.mode == "cut" then K.skelCut(Z, dt)
    elseif T then K.skelHunt(Z, T, dt)
    else K.skelGuard(Z, dt) end
    K.skelDraw(Z)
end
function K.skelsStep()
    -- the rest of the army: when there is room, the next one climbs out near him
    if (S.reserve or 0) > 0 and S.t >= max(S.reserveT or 0, S.climbEnd or 0) and not S.down and seqLen(S.pool.skbody) > 0 then
        S.reserveT = S.t + 0.8
        local d = lerp(CONFIG.ARMY_SPREAD[1], CONFIG.ARMY_SPREAD[2], rand(0, 1))
        if K.newSkel(S.A.x + S.face * d, S.A.y, S.face) then
            S.reserve = S.reserve - 1
            S.risen = S.risen + 1
            log("[Horsemen] army: another skeleton climbs out (" .. S.reserve .. " left in the ground)")
        end
    end
    local Z = S.skels
    local nz = seqLen(Z)
    if nz == 0 then
        if seqLen(S.bones) > 0 then K.fxStep(S.bones, S.dt, 9, 0, true, 2, true) end
        return
    end
    -- the pack: how many are on each living and on which side of it, its place in line on that side,
    -- its place in the column behind the Horseman; and two standing on one spot step apart
    for _, R in pairs(S.life.roots) do R.skN, R.skL, R.skR = 0, 0, 0 end
    for _, O in pairs(S.life.objs) do if O.skN then O.skN, O.skL, O.skR = 0, 0, 0 end end
    local guards = 0
    for i = 1, nz do
        local z = Z[i]
        local T = z.T
        if not z.ending and z.mode ~= "rise" then
            if T then
                T.skN = (T.skN or 0) + 1
                if z.side < 0 then T.skL = (T.skL or 0) + 1; z.slot = T.skL - 1
                else T.skR = (T.skR or 0) + 1; z.slot = T.skR - 1 end
            else z.gslot = guards; guards = guards + 1 end
        end
    end
    for a = 1, nz - 1 do
        local za = Z[a]
        if za.mode == "hunt" or za.mode == "guard" then
            for b = a + 1, nz do
                local zb = Z[b]
                if (zb.mode == "hunt" or zb.mode == "guard") and abs(za.x - zb.x) < 0.35 then
                    local d = (za.x >= zb.x) and 1 or -1
                    za.sep, zb.sep = d, -d
                end
            end
        end
    end
    -- each one moves every tick while the tick's game calls allow it, else every other tick
    local every = BUD.n < BUD.max * 0.6
    local i = 1
    while i <= seqLen(Z) do
        local z = Z[i]
        -- (a hard end too: on ticks with no calls left a skeleton is not moved, so it could never crumble)
        if z.done or S.t - z.t0 > z.delay + CONFIG.SKEL_LIFE + 8 then
            K.skelFree(z)
            removeAt(Z, i)
        else
            if (every or (z.n + S.frame) % 2 == 0) and (not over() or z.mode == "rise") then
                local dt = clamp(S.t - z.lastT, 0.001, 0.2)
                z.lastT = S.t
                K.skelStep(z, dt)
            end
            i = i + 1
        end
    end
    K.fxStep(S.bones, S.dt, 9, 0, true, 2, true)
end

---------------------------------------------------------------------
-- 26. CHARGE: the horse lowers its head and charges; whatever is in front of its chest is rammed,
--     hurt and thrown (livings and things alike). A wall stops it dead.
---------------------------------------------------------------------
function K.startCharge(R)
    if S.sun.on then K.sunDash(R); return end                   -- (burning like the sun: he is there at once)
    S.act = { kind = "charge", t0 = S.t, phase = "runup", still = true, horse = "charge", chargeK = 0, hit = {}, R = R }
    S.cd.charge = S.t + CONFIG.CHARGE_RUNUP + CONFIG.CHARGE_TIME + CONFIG.CHARGE_COOLDOWN
    if R and R.x then K.faceTo(R.x); S.face = S.wantFace or S.face end
    playCues(CONFIG.CUE_CHARGE)
    S.charges = S.charges + 1
end
function K.chargeStep(A)
    local q = S.t - A.t0
    A.chargeK = min(1, q / 0.25)
    WANT.lean = 22 * A.chargeK
    WANT.flare = A.chargeK
    if S.sword then
        local W = K.WRIST_REST
        K.wantHand(K.up(W[1] + 6, W[2] + 2))
        WANT.sword = 100
    end
    if A.phase == "runup" then
        if S.G and S.G.hooves[1] and floor(q / 0.15) ~= A.pawN then
            A.pawN = floor(q / 0.15); K.dustAt(S.G.hooves[1][1], S.A.y, 1, 0.6); playCues(CONFIG.CUE_HOOF)
        end
        if q >= CONFIG.CHARGE_RUNUP then
            A.phase, A.t1, A.still = "run", S.t, false
            if A.R and A.R.x then K.faceTo(A.R.x) end
            K.dustAt(S.A.x - S.face * 0.8, S.A.y, 3, 1.1)
        end
        return
    end
    local s = S.t - A.t1
    A.drive = S.face * CONFIG.CHARGE_SPEED
    local cx, cy = K.HW(58, 62)
    local hits, n = bodiesIn(cx, cy, 0.5, 0.6, 6)
    for i = 1, n do
        local h = hits[i]
        if not A.hit[h.R.rid] then
            A.hit[h.R.rid] = true
            S.ramT = S.t                                        -- (what he runs into himself is no hit on him)
            K.hurtBody(h.R, CONFIG.CHARGE_DAMAGE)
            pushBody(h.R, S.face * CONFIG.CHARGE_THROW[1], CONFIG.CHARGE_THROW[2])
            K.untrance(h.R.rid)
            K.sparkAt(h.x, h.y, 0.8)
            K.bleed(h.x, h.y, 3, S.face, 1)
            K.shake(0.1, 0.18)
            playCues(CONFIG.CUE_RAM)
            S.rammed = S.rammed + 1
            log("[Horsemen] charge: a living is rammed")
        end
    end
    local objs, no = objsIn(cx, cy, 0.8, 1.05, 4)
    for i = 1, no do
        local O = objs[i]
        if not A.hit[O.rid] then
            A.hit[O.rid] = true
            S.ramT = S.t
            K.hurtObj(O, CONFIG.CHARGE_DAMAGE)
            K.pushObj(O, S.face * CONFIG.CHARGE_OBJ[1], CONFIG.CHARGE_OBJ[2])
            K.sparkAt(O.x, O.y, 0.6)
            playCues(CONFIG.CUE_RAM)
            S.rammed = S.rammed + 1
        end
    end
    -- blocked by something it cannot move: it crashes to a stop
    if s > 0.45 and S.walker and abs(S.walker.vx) < 1.5 then
        S.ramT = S.t
        K.shake(0.12, 0.25); playCues(CONFIG.CUE_RAM)
        K.dustAt(cx, S.A.y, 3, 1.0)
        log("[Horsemen] charge: it crashed into something it cannot move")
        K.overcharge()
        return
    end
    if s >= CONFIG.CHARGE_TIME then K.overcharge() end
end

---------------------------------------------------------------------
-- 26b. THE SUN FORM. After a charge the horse OVERCHARGES: it rears up, fire runs over it, and with a burst it is the
--      burning horse of your picture, for SUN_TIME seconds. It leaves a trail of fire as it goes (section 13b) and
--      CHARGE is instant. Then the fire burns down and the dark horse is back.
---------------------------------------------------------------------
do
    local COL_SUN = { 1, 0.82, 0.30 }
    function K.overcharge()
        K.endAct()
        if not CONFIG.SUN_FORM or S.down then return end
        S.act = { kind = "overcharge", t0 = S.t, still = true, horse = "rear", rearK = 0, rearAngle = 24, flameT = 0 }
        playCues(CONFIG.CUE_OVERCHARGE)
        log("[Horsemen] the horse overcharges")
    end
    -- flames that fly off the burning horse to all sides (n of them, this fast)
    local function flare(x, y, n, size, v)
        for i = 1, n do
            if seqLen(S.pool.fire) == 0 and seqLen(S.pool.fire2) == 0 then K.recycleOldest(S.fire) end
            local a = 2 * pi * (i - 0.5) / n + rand(-0.25, 0.25)
            K.flame(x + cos(a) * 0.7, y + sin(a) * 0.45, size, cos(a) * v, 0.5 + sin(a) * v * 0.7, cos(a) * 4)
        end
    end
    -- the living and the things around a point burn (the burst of the overcharge)
    local function blast(x, y, r)
        local hits, n = bodiesIn(x, y + 1, r, 1.2, 4)
        for i = 1, n do
            local R = hits[i].R
            local dir = (R.x >= x) and 1 or -1
            K.ignite(hits[i].p)
            K.hurtBody(R, CONFIG.SUN_BLAST_DAMAGE, true)
            pushBody(R, dir * 5, 4)
            K.untrance(R.rid)
            S.sun.burned = S.sun.burned + 1
        end
        local objs, no = objsIn(x, y + 0.8, r, 1.0, 3)
        for i = 1, no do K.ignite(objs[i].core) end
    end
    function K.overStep(A)
        local N = S.sun
        local q = (S.t - A.t0) / CONFIG.SUN_UP
        if q < 0.38 then A.rearK = easeIO(q / 0.38) elseif q < 0.72 then A.rearK = 1 else A.rearK = 1 - easeIO((q - 0.72) / 0.28) end
        WANT.lean = 15 * A.rearK
        WANT.flare = A.rearK
        if S.sword then
            local W = K.WRIST_REST
            K.wantHand(K.up(W[1] - 6, W[2] + 22))
            WANT.sword = 172
        end
        -- fire runs over it, quicker and quicker
        if S.t >= A.flameT and S.walker then
            A.flameT = S.t + lerp(0.12, 0.05, clamp(q, 0, 1))
            local x, y = K.HW(rand(-40, 50), rand(44, 92))
            if seqLen(S.pool.fire) == 0 and seqLen(S.pool.fire2) == 0 then K.recycleOldest(S.fire) end
            K.flame(x, y, lerp(0.35, 0.65, q), S.walker.vx * 0.3, CONFIG.FIRE_RISE)
        end
        if q < 0.55 then N.k = clamp(q / 0.55, 0, 1) * 0.9
        elseif not A.burst then
            -- the burst: from here on it burns like the sun
            A.burst = true
            N.k, N.on, N.t1 = 1, true, S.t + CONFIG.SUN_TIME
            N.forms = (N.forms or 0) + 1
            S.cd.charge = S.t
            local x, y = K.HW(6, 62)
            K.ringAt(x, y, 1.5, 0.42, COL_SUN)
            flare(x, y, 6, 0.95, 5)
            K.shake(0.12, 0.3)
            playCues(CONFIG.CUE_SUNBURST)
            blast(S.A.x, S.A.y, CONFIG.SUN_BLAST)
            log("[Horsemen] the sun form: it burns like the sun for " .. CONFIG.SUN_TIME .. " s (CHARGE is instant now)")
        end
        if q >= 0.93 and not A.landed then
            -- its hooves come down: the ground catches fire on both sides
            A.landed = true
            playCues(CONFIG.CUE_LAND)
            K.streak(S.A.x - S.face * 0.2, S.A.y, S.face, 2.2, CONFIG.SUN_TRAIL_LIFE)
            K.streak(S.A.x + S.face * 0.2, S.A.y, -S.face, 2.2, CONFIG.SUN_TRAIL_LIFE)
        end
        if q >= 1 then
            local again = A.again
            K.endAct()
            if again then K.startCharge(K.seek(16)) end             -- (CHARGE was pressed while it overcharged)
        end
    end
    -- THE INSTANT CHARGE: in one moment he is at the other end, and only one great line of fire is left. All that was in his
    -- way burns, one after the other. He goes where the joystick points; else through the nearest living; else ahead.
    function K.sunDash(R)
        local N, Wk = S.sun, S.walker
        if not (Wk and S.A.x) then return end
        local x0, floorY = S.A.x, S.A.y
        local dir = S.face
        if not S.auto and abs(S.wantVx or 0) > 0.05 then dir = (S.wantVx > 0) and 1 or -1
        elseif R and R.x and abs(R.x - x0) > 0.4 then dir = (R.x > x0) and 1 or -1 end
        -- how far: through all the livings on that side that are in reach, and out behind the last one
        local D, last, more = CONFIG.SUN_DASH, 0, false
        for _, R1 in pairs(S.life.roots) do
            if R1.x and not (R1.gone or R1.eaten or R1.piece or R1.dead) and abs(R1.y - floorY - 1) < 2.5 then
                local d = (R1.x - x0) * dir
                if d > 0.2 and d + CONFIG.SUN_DASH_PAST <= CONFIG.SUN_DASH_MAX then last = max(last, d)
                elseif d > 0.2 and d < 16 then more = true end
            end
        end
        if last > 0 then D = max(last + CONFIG.SUN_DASH_PAST, CONFIG.SUN_DASH_MIN) elseif more then D = CONFIG.SUN_DASH_MAX end
        local x1 = x0 + dir * D
        -- never to end inside a big thing: past it
        for _ = 1, 3 do
            local free = true
            for _, O in pairs(S.life.objs) do
                if O.x and not O.gone and not O.eaten and O.r > 0.45 and abs(O.y - floorY - 0.6) < O.r + 0.7 and abs(O.x - x1) < O.r + 0.8 then
                    x1 = O.x + dir * (O.r + 0.85); free = false
                end
            end
            if free then break end
        end
        D = abs(x1 - x0)
        -- who and what is in the way (they burn right after: a living and a thing a tick, from the near end on)
        local hits, n = bodiesIn((x0 + x1) / 2, floorY + 1, D / 2 + 1.0, 0.9, 12)
        local Q = N.hits
        for i = 1, n do Q[i] = hits[i].R; Q[i].dashK = dir * Q[i].x end
        for i = seqLen(Q), n + 1, -1 do Q[i] = nil end
        safeSort(Q, "dashK")
        local objs, no = objsIn((x0 + x1) / 2, floorY + 0.8, D / 2 + 0.8, 0.8, 6)
        local T = N.things
        for i = 1, no do T[i] = objs[i] end
        for i = seqLen(T), no + 1, -1 do T[i] = nil end
        N.hi, N.ti, N.dash, N.hitF = 1, 1, dir, S.frame + 1
        -- there he is
        N.back = N.back or {}
        N.back.x, N.back.y, N.back.t = x0, Wk.y, S.t
        call(Wk.e, "setPosition", x1, Wk.y + 0.05)
        setVel(Wk.e, dir * CONFIG.SUN_DASH_SPEED, 0)
        Wk.x, Wk.vx, Wk.vy, Wk.lastX = x1, dir * CONFIG.SUN_DASH_SPEED, 0, nil
        S.A.x = x1
        S.face, S.wantFace, S.fs = dir, dir, dir
        N.dashT, N.trailX, N.goalX, N.goalF = S.t, x1, x1, S.frame
        S.ramT = S.t + 0.3
        N.dashes = N.dashes + 1
        S.cd.charge = S.t + CONFIG.SUN_DASH_COOLDOWN
        K.fireLine(x0, x1, floorY, dir)                     -- one great line of fire, from where he was to where he is
        K.shake(0.09, 0.18)
        playCues(CONFIG.CUE_DASH)
        log(string.format("[Horsemen] instant charge: %.1f m, %d living(s) and %d thing(s) in the way", D, n, no))
    end
    -- the instant charge's safety net: if the game did not move his block at once, he shoots there instead (a few ticks)
    function K.dashMove()
        local N, Wk = S.sun, S.walker
        local n = S.frame - N.goalF
        if n < 1 or not Wk then return n < 1 end
        local left = (N.goalX - Wk.x) * N.dash
        if left < 1.5 or n > 12 or S.down then
            if n > 2 then setVel(Wk.e, N.dash * CONFIG.SUN_DASH_SPEED, 0) end
            N.goalX = nil
            return n > 2
        end
        if n == 1 then return false end                     -- (one more tick: perhaps it only shows late)
        if n == 2 then log("[Horsemen] instant charge: the game did not move him at once, so he shoots there") end
        setVel(Wk.e, N.dash * 60, 0)
        return true
    end
    -- those who were in the way: hurt, alight, thrown up along the trail
    local function dashHits()
        local N = S.sun
        local dir, V = N.dash, CONFIG.SUN_DASH_THROW
        if S.frame < (N.hitF or 0) then return end
        local R = N.hits[N.hi or 1]
        if R then
            N.hi = N.hi + 1
            if not R.gone and not R.eaten then
                K.hurtBody(R, CONFIG.SUN_DASH_DAMAGE)
                pushBody(R, dir * V[1], V[2])
                K.untrance(R.rid)
                K.ignite(K.trunk(R))
                R.sunT = S.t
                if R.x then
                    if seqLen(S.pool.fire) == 0 and seqLen(S.pool.fire2) == 0 then K.recycleOldest(S.fire) end
                    K.flame(R.x, R.y, 0.7, dir * 1.5, CONFIG.FIRE_RISE)
                end
                playCues(CONFIG.CUE_RAM)
                S.rammed, N.burned = S.rammed + 1, N.burned + 1
            end
        end
        local O = N.things[N.ti or 1]
        if O then
            N.ti = N.ti + 1
            if not O.gone and not O.eaten then
                K.hurtObj(O, CONFIG.SUN_DASH_DAMAGE)
                K.pushObj(O, dir * CONFIG.CHARGE_OBJ[1] * 0.8, CONFIG.CHARGE_OBJ[2])
                K.ignite(O.core)
                S.rammed = S.rammed + 1
            end
        end
    end
    -- every tick: how much of it burns, when it ends, and who was in the way
    function K.sunStep()
        local N = S.sun
        if N.hits[N.hi or 1] or N.things[N.ti or 1] then dashHits() end
        if N.k <= 0 and not N.on then N.a = 0; return end
        local over_ = S.act and S.act.kind == "overcharge"
        if N.on and (S.down or S.t >= N.t1) then
            N.on = false
            S.cd.charge = max(S.cd.charge or 0, S.t + 1)
            playCues(CONFIG.CUE_SUNDOWN)
            local x, y = K.HW(6, 62)
            flare(x, y, 4, 0.6, 1.5)
            log("[Horsemen] the sun form is over: " .. (S.down and "the horse went down" or "it has burnt down") .. " (" .. N.dashes .. " instant charges so far)")
        end
        if N.on then N.k = 1
        elseif not over_ then N.k = max(0, N.k - S.dt / CONFIG.SUN_BACK) end
        N.a = clamp(N.k / 0.38, 0, 1)               -- (from 0.38 on the hot horse covers the dark one, which is then hidden)
        -- coming out of an instant charge: he leans low over its neck
        local d = S.t - N.dashT
        if d < 0.4 then
            local k = 1 - easeIO(d / 0.4)
            WANT.lean = max(WANT.lean or 0, 24 * k); WANT.flare = max(WANT.flare or 0, k)
        end
        -- no ground where he came out: he is put back where he was
        local B = N.back
        if B and B.t then
            if S.t - B.t > 2.5 then B.t = nil
            elseif S.walker and S.walker.y < B.y - CONFIG.SUN_DASH_DROP then
                call(S.walker.e, "setPosition", B.x, B.y + 0.1); setVel(S.walker.e, 0, 0)
                B.t = nil
                log("[Horsemen] instant charge: there was no ground, he is back where he was")
            end
        end
    end
end

---------------------------------------------------------------------
-- 27. AUTO: it hunts on its own. It keeps its distance, screams to daze, chains what comes close,
--     charges what is in the open, draws the sword, raises the dead, stabs and throws fire.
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
    if not S.auto or S.down or S.act then return end
    local R = K.findTarget(CONFIG.AUTO_SEEK, true)
    if not R then K.wander(); return end
    local d = abs(R.x - S.A.x)
    K.faceTo(R.x)
    -- keeping the distance it likes
    local keep = CONFIG.AUTO_KEEP
    if d > keep[2] then S.wantVx = S.wantFace * CONFIG.TROT_SPEED
    elseif d < keep[1] * 0.6 then S.wantVx = -S.wantFace * 1.0
    else S.wantVx = 0 end
    if S.t < (S.aiT or 0) then return end
    S.aiT = S.t + rand(0.5, 1.0)
    local cd = S.cd
    local tr = S.trance[R.rid] ~= nil
    if S.sun.on and d < 13 and S.t >= cd.charge and math.random() < 0.7 then K.startCharge(R); return end      -- (burning: straight through them)
    if not tr and d < CONFIG.SCREAM_RANGE * 0.8 and S.t >= cd.scream and math.random() < 0.35 then K.startScream(); return end
    if d < 3.2 and S.t >= cd.chain then K.startChain(R); return end
    if d > 3.5 and d < 12 and S.t >= cd.charge and math.random() < 0.25 then K.startCharge(R); return end
    if not S.sword then
        if math.random() < 0.6 then K.startSword() end
        return
    end
    if S.t >= cd.army and seqLen(S.skels) < 2 and math.random() < 0.3 then K.startArmy(); return end
    if d < CONFIG.STAB_RANGE and S.t >= cd.stab and math.random() < 0.5 then K.startStab(R); return end
    if d < 10 and S.t >= cd.flames and math.random() < 0.45 then K.startFlames(R); return end
end

---------------------------------------------------------------------
-- 28. YOUR PANEL: the joystick and the buttons (read through the game's UI controller)
---------------------------------------------------------------------
local PAD = { els = nil, t = -99, dead = false, joy = nil }
function K.padElements()
    if PAD.els and (next(PAD.els) or S.t - PAD.t < 3) then return end
    PAD.t, PAD.els, PAD.joy = S.t, {}, nil
    local UI = uicontrol or UIControl
    local id = devId(CONFIG.PAD_INPUT)
    if not id or type(UI) ~= "table" or type(UI.getElements) ~= "function" then return end
    local ok, list = pcall(UI.getElements, id)
    if not ok or type(list) ~= "table" then return end
    for i = 1, min(seqLen(list), 32) do
        local v = list[i]
        if type(v) == "string" then
            local nm, typ, eid = string.match(v, "^([^|]*)|([^|]*)|([^|]*)")
            if nm then
                local key = (eid and eid ~= "") and eid or nm
                PAD.els[string.upper(nm)] = key
                local tl = string.lower((typ or "") .. " " .. nm)
                if string.upper(nm) == CONFIG.JOY_NAME then PAD.joy = key
                elseif string.find(tl, "joy", 1, true) or string.find(tl, "stick", 1, true) then PAD.joy = PAD.joy or key end
            end
        end
    end
    if not S.padTold then S.padTold = true; log("[Horsemen] your panel: " .. seqLen(list) .. " controls found") end
end
function K.padValue(el, gate)
    local UI = uicontrol or UIControl
    local id = devId(CONFIG.PAD_INPUT)
    if PAD.dead or not el or not id or type(UI) ~= "table" or type(UI.getValue) ~= "function" then return nil end
    BUD.n = BUD.n + 1
    local ok, a, b = pcall(UI.getValue, id, el, gate)
    if not ok then PAD.dead = true; log("[Horsemen] the panel cannot be read: controls off"); return nil end
    return a, b
end
function K.pressed(name)
    local el = PAD.els and PAD.els[CONFIG.BUTTON_NAMES[name]]
    local v = K.padValue(el, "Button is down")
    local down = (fin(v) and v > 0.5) or v == true
    local was = S.buttons[name] == true
    S.buttons[name] = down
    return down and not was
end
function K.stick()
    local a, b = K.padValue(PAD.joy, "Joystick Direction")
    if fin(a) and fin(b) then return a, b end
    if type(a) == "table" then
        local x, y = a.x or a[1], a.y or a[2]
        if fin(x) and fin(y) then return x, y end
    end
    if type(a) == "string" then
        local x, y = string.match(a, "([%-%d%.eE]+)%s*,%s*([%-%d%.eE]+)")
        x, y = tonumber(x), tonumber(y)
        if fin(x) and fin(y) then return x, y end
    end
    return 0, 0
end
function K.jump()
    local Wk = S.walker
    if not Wk or S.down or S.t - S.jumpT < CONFIG.JUMP_COOLDOWN or (Wk.vy or 0) > 1.0 or (Wk.vy or 0) < -2.5 then return end
    if S.act and S.act.still then return end
    S.jumpT = S.t
    setVel(Wk.e, Wk.vx, CONFIG.JUMP_SPEED); Wk.vy = CONFIG.JUMP_SPEED
    K.dustAt(S.A.x, S.A.y, 2, 0.8); playCues(CONFIG.CUE_JUMP)
end
-- a power that needs the sword: if it is in the scabbard he draws it first, then goes on
function K.startQueued(Q)
    local R = Q.R
    if R and (R.gone or R.eaten) then R = nil end
    if Q.kind == "stab" then K.startStab(R or K.seek(CONFIG.STAB_SEEK))
    elseif Q.kind == "flames" then K.startFlames(R or K.seek(CONFIG.WAVE_RANGE))
    elseif Q.kind == "army" then K.startArmy() end
end
local function ready(name, label)
    if S.t < (S.cd[name] or 0) then
        if S.t - (S.cdLogT or -9) > 0.8 then S.cdLogT = S.t; log(string.format("[Horsemen] %s: not ready yet (%.1f s)", label, S.cd[name] - S.t)) end
        return false
    end
    return true
end
local CTRL_B = {}           -- the buttons pressed this tick (one table, refilled every tick)
function K.controlStep()
    K.padElements()
    local jx, jy = K.stick()
    local B = CTRL_B
    for _, n in ipairs(CONFIG.BUTTONS) do B[n] = K.pressed(n) end
    local moved = abs(jx) > CONFIG.JOY_DEAD or abs(jy) > CONFIG.JOY_DEAD
    if S.down then
        -- he lies there: any button (not the joystick) makes them rise again, and does nothing else
        S.wantVx = 0
        for _, n in ipairs(CONFIG.BUTTONS) do if B[n] then K.rise("a button was pressed"); break end end
        return
    end
    if B.auto then
        S.auto = not S.auto
        S.wantVx = 0
        log("[Horsemen] AUTO " .. (S.auto and "on: it hunts on its own" or "off: you have control"))
    end
    local anyBtn = B.scream or B.chain or B.sword or B.army or B.stab or B.flames or B.charge or B.jump
    if S.auto and (moved or anyBtn) then
        S.auto = false; S.wantVx = 0
        log("[Horsemen] you have control (" .. (moved and "joystick" or "button") .. "). Press AUTO to let it hunt on its own.")
    end
    if B.run then S.running = not S.running; log("[Horsemen] gallop " .. (S.running and "on" or "off")) end
    if S.auto then return end
    -- moving: how far the stick is pushed sets the gait; RUN makes it gallop
    S.wantVx = 0
    if abs(jx) > CONFIG.JOY_DEAD then
        local f = (jx > 0) and 1 or -1
        S.wantFace = f
        local k = clamp((abs(jx) - CONFIG.JOY_DEAD) / (0.85 - CONFIG.JOY_DEAD), 0, 1)
        local sp
        if S.running then sp = lerp(CONFIG.CANTER_FROM + 0.4, CONFIG.GALLOP_SPEED, k)
        elseif k < 0.6 then sp = lerp(0.6, CONFIG.WALK_SPEED, k / 0.6)
        else sp = lerp(CONFIG.WALK_SPEED, CONFIG.TROT_SPEED, (k - 0.6) / 0.4) end
        S.wantVx = f * sp
    end
    if jy > CONFIG.JOY_UP and not S.stickUp then K.jump() end
    S.stickUp = jy > CONFIG.JOY_UP
    if B.jump then K.jump() end
    if S.act then
        if B.charge and S.act.kind == "overcharge" then S.act.again = true; return end       -- (it goes off as soon as it burns)
        if anyBtn and not B.jump and S.t - (S.busyLogT or -9) > 0.8 then S.busyLogT = S.t; log("[Horsemen] busy (" .. S.act.kind .. ")") end
        return
    end
    if B.scream then if ready("scream", "scream") then K.startScream() end
    elseif B.chain then
        if ready("chain", "chain") then
            local R = K.seek(CONFIG.CHAIN_SEEK)
            K.startChain(R)
            if not R then log("[Horsemen] chain: no living near him - he throws it anyway") end
        end
    elseif B.sword then K.startSword()
    elseif B.stab then
        if ready("stab", "stab") then
            local R = K.seek(CONFIG.STAB_SEEK)
            if not S.sword then K.startSword({ kind = "stab", R = R }); log("[Horsemen] stab: he draws the sword first")
            else K.startStab(R); if not R then log("[Horsemen] stab: no living near it (it stabs the air)") end end
        end
    elseif B.flames then
        if ready("flames", "flames") then
            local R = K.seek(CONFIG.WAVE_RANGE)
            if not S.sword then K.startSword({ kind = "flames", R = R }); log("[Horsemen] flames: he draws the sword first")
            else K.startFlames(R) end
        end
    elseif B.army then
        if ready("army", "army") then
            if not S.sword then K.startSword({ kind = "army" }); log("[Horsemen] army: he draws the sword first")
            else K.startArmy() end
        end
    elseif B.charge then
        if ready("charge", "charge") then K.startCharge(K.seek(16)) end
    end
end
function K.actStep()
    local A = S.act
    if S.down then
        if A then K.endAct() end
        K.fallArms()
        return
    end
    if not A then return end
    if A.kind == "scream" then K.screamStep(A)
    elseif A.kind == "chain" then K.chainStep(A)
    elseif A.kind == "sword" then K.swordStep(A)
    elseif A.kind == "stab" then K.stabStep(A)
    elseif A.kind == "flames" then K.flamesStep(A)
    elseif A.kind == "army" then K.armyStep(A)
    elseif A.kind == "charge" then K.chargeStep(A)
    elseif A.kind == "overcharge" then K.overStep(A)
    else K.endAct() end
end
function K.actDraw()
    K.chainDraw()
    K.flameBladeDraw()
    K.trailFire()
    K.headLight()
    K.coatDraw()
    K.arcStep()
end
