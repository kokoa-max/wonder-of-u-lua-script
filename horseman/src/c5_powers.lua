-- colours used by the powers (made once)
local COL_SCREAM, COL_STEEL, COL_GOLD = { 1, 0.15, 0.1 }, { 0.9, 0.9, 1 }, { 1, 0.8, 0.5 }
---------------------------------------------------------------------
-- 14. HIS HEALTH: 500 (HEALTH). Every hit on his blocks (section 10) takes some of it: he and the horse turn red for a
--     moment and bleed from where they were hit. At 0 the horse breaks down under him and he falls with it. Any button makes
--     them rise again.
---------------------------------------------------------------------
-- a hit on block i
function K.hurtSelf(dmg, i)
    if S.down then return end
    dmg = min(dmg * CONFIG.DAMAGE_TAKEN, CONFIG.HIT_MOST)
    if not (dmg > 0) then return end
    S.hp = max(0, S.hp - dmg)
    S.taken = S.taken + dmg
    S.hurtT, S.lastHurtT = S.t, S.t
    -- blood, from somewhere on the part that was hit (many small hits in a row share it)
    local part = CONFIG.HITBOX[i] and CONFIG.HITBOX[i].k
    local g = part and S.G and S.G.seg[part]
    local big = clamp(dmg / 80, 0, 1)
    if g and S.t - (S.goreT or -9) > ((dmg >= 5) and 0.09 or 0.3) then
        S.goreT = S.t
        local k = rand(0.12, 0.88)
        local x, y = lerp(g[1], g[3], k), lerp(g[2], g[4], k)
        K.gore(x, y, lerp(CONFIG.HURT_BLOOD[1], CONFIG.HURT_BLOOD[2], big))
        K.bleed(x, y, floor(lerp(CONFIG.HURT_DROPS[1], CONFIG.HURT_DROPS[2], big) + 0.5), nil, 0.8 + big)
        if S.sun.k > 0.5 then K.sparkAt(x, y, 0.8, COL_GOLD) end
    end
    if S.t - (S.hurtSndT or -9) > 0.28 then S.hurtSndT = S.t; playCues(CONFIG.CUE_HURT) end
    if S.t - (S.hurtLogT or -9) > 0.8 or S.hp <= 0 then
        S.hurtLogT = S.t
        log(string.format("[Horsemen] hit (%s): -%d, health %d of %d", (part == "rider") and "the rider" or (part == "hneck") and "the horse's neck" or "the horse's body",
            floor(dmg + 0.5), floor(S.hp + 0.5), CONFIG.HEALTH))
    end
    if S.hp <= 0 then K.die() end
end
function K.healthStep()
    if S.down then K.fallStep(); return end
    -- one block a tick, in turn (each ten times a second): what has it lost?
    local i = S.frame % max(1, seqLen(CONFIG.HITBOX)) + 1
    if S.hb[i] and S.hbReady then
        if S.hitFrom == 0 then S.hitFrom = S.t + 1.5 end                 -- (what happens as he appears is no hit)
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
    if CONFIG.REGEN > 0 and S.hp < CONFIG.HEALTH and not S.down and S.t - S.lastHurtT > 4 then S.hp = min(CONFIG.HEALTH, S.hp + CONFIG.REGEN * S.dt) end
end

---------------------------------------------------------------------
-- 14b. THE FALL, AND HOW THEY RISE AGAIN: a little film each, in key poses. The horse is struck and throws up its head; its
--      front legs give way and its chest hits the ground; then its hind legs, and its neck slams down. The rider is thrown
--      back, then forward, and slides off its side to lie next to it; his sword flies off and sticks in the ground. It gets up
--      the way horses do: head and front legs first, then the hindquarters.
---------------------------------------------------------------------
do
    -- t (parts of FALL_TIME / RISE_TIME), the horse's pitch, its height (pixels), its neck, front hooves (x, y from their
    -- joint; y from the floor), hind hooves, the rider's lean, where he slides to (x, y), how far he is down (0..1), and how it
    -- gets to this pose (1 = evenly, 2 = falling, faster and faster)
    local FALL = {
        { 0.00,   3,   0,   8,    8, 0,   -4, 0,   -6, 0, 0,    0.00, 1 },
        { 0.17,   9,   1,  25,   15, 7,   -7, 0,  -22, 0, 1,    0.06, 1 },
        { 0.42, -11, -13,   6,   -5, 0,  -10, 0,    8, 1, 0,    0.35, 1 },
        { 0.62, -21, -26, -15,    1, 0,  -15, 0,   40, 4, -3,   0.62, 2 },
        { 0.86,  -1, -39, -40,   33, 2,  -40, 2,   76, 5, -14,  0.92, 2 },
        { 0.97,  -4, -36, -33,   36, 3,  -43, 4,   74, 6, -13,  0.96, 1 },
        { 1.12,  -2, -39, -38,   36, 2,  -44, 2,   83, 6, -14,  1.00, 1 } }
    local RISE = {
        { 0.00,  -2, -39, -38,   36, 2,  -44, 2,   83, 6, -14,  1.00, 1 },
        { 0.20,   3, -37, -12,   26, 0,  -32, 2,   58, 5, -11,  0.80, 1 },
        { 0.48,  22, -17,  18,   12, 0,  -20, 0,   16, 1, -3,   0.38, 1 },
        { 0.74,  13,  -3,  27,    3, 0,   -7, 0,  -10, 0, 0,    0.10, 1 },
        { 1.00,   0,   0,   6,  STAND.fore, 0, STAND.hind, 0, 0, 0, 0, 0.00, 1 } }
    local FP = {}
    local function pose(KEYS, q)
        local n = seqLen(KEYS)
        local i = 1
        while i < n and q >= KEYS[i + 1][1] do i = i + 1 end
        local A, B = KEYS[i], KEYS[min(n, i + 1)]
        local u = (B[1] > A[1]) and clamp((q - A[1]) / (B[1] - A[1]), 0, 1) or 1
        u = (B[13] == 2) and u * u or easeIO(u)
        FP.pitch, FP.bob, FP.neck = lerp(A[2], B[2], u), lerp(A[3], B[3], u), lerp(A[4], B[4], u)
        FP.fx, FP.fy, FP.hx, FP.hy = lerp(A[5], B[5], u), lerp(A[6], B[6], u), lerp(A[7], B[7], u), lerp(A[8], B[8], u)
        FP.lean, FP.rx, FP.ry, FP.k = lerp(A[9], B[9], u), lerp(A[10], B[10], u), lerp(A[11], B[11], u), lerp(A[12], B[12], u)
        S.fp = FP
    end
    -- the sword flies out of his hand, turning over, and comes down point first a little way ahead
    local function loseSword()
        local G = S.G
        if not (S.sword and G) then return end
        local v = S.walker and abs(S.walker.vx) or 0
        local lean = rand(9, 20) * ((math.random() < 0.7) and 1 or -1)
        local a1 = lean + 360 * floor((G.swordB + 200) / 360)                        -- (one whole turn, back over)
        S.thrown = { x = G.grip[1], y = G.grip[2], a = G.swordB, x0 = G.grip[1], y0 = G.grip[2], a0 = G.swordB,
                     x1 = G.grip[1] + S.face * (rand(1.5, 2.1) + 0.3 * v), y1 = S.A.y + (CONFIG.SWORD_LEN - 0.24) * cos(lean * D2R),
                     a1 = a1 - 360, lean = lean, t0 = S.t + 0.12, T = 0.68 }
    end
    local function swordFlies()
        local D = S.thrown
        if not D or D.back then return end
        local q = (S.t - D.t0) / D.T
        if q < 0 then
            -- (it is still in his hand)
            D.x, D.y, D.a = D.x0, D.y0, D.a0
            return
        elseif q < 1 then
            D.x, D.y = lerp(D.x0, D.x1, q), lerp(D.y0, D.y1, q) + 4.2 * q * (1 - q)
            D.a = lerp(D.a0, D.a1, q)
        else
            if not D.stuck then
                D.stuck = S.t
                playCues(CONFIG.CUE_STICK)
                K.dustAt(D.x1, S.A.y, 1, 0.7)
                K.sparkAt(D.x1, S.A.y + 0.15, 0.6)
            end
            local w = S.t - D.stuck                                                  -- it quivers, then stands still
            D.x, D.y = D.x1, D.y1
            D.a = D.lean + ((w < 0.8) and 8 * math.exp(-5 * w) * sin(46 * w) or 0)
        end
    end
    -- the blood that spreads under them (your blood picture), and dries up as they rise
    local function puddle()
        local q = S.t - S.downT - CONFIG.FALL_TIME * 0.7
        if q < 0 or not S.A.x then return end
        local c = S.puddle
        if not c then
            if S.riseT then return end
            if seqLen(S.pool.pool) == 0 then K.recycleOldest(S.prints) end
            c = take("pool"); S.puddle = c
            if not c then return end
            S.puddleX = S.A.x + S.face * 0.25
        end
        local al = 0.95
        if S.riseT then
            al = 0.95 * (1 - clamp((S.t - S.riseT) / (CONFIG.RISE_TIME * 0.7), 0, 1))
            if al <= 0.02 then give(c); S.puddle = nil; return end
        end
        local w = lerp(0.7, 4.2, 1 - (1 - clamp(q / 6, 0, 1)) ^ 2)
        local px = CONFIG.TEX_PX.pool
        sprDraw(c, S.puddleX, S.A.y + 0.05, 0, w, w * 0.62 * px[2] / px[1], al)
    end
    -- his arms: thrown up as he is hit, then out in front of him; as they rise, back to the reins or to the sword
    function K.fallArms()
        if not S.fp then return end
        local SH = CONFIG.SHOULDER
        local sx, sy = K.up(SH[1], SH[2])
        local W = K.WRIST_REST
        local rx, ry = K.up(W[1], W[2])
        local down = clamp((FP.k - 0.3) / 0.6, 0, 1)
        local ax, ay, bx, by
        if S.riseT then
            local D = S.thrown
            local call_ = (D and D.back) and sin(pi * clamp(D.back, 0, 1)) or 0      -- (he holds out his hand for the sword)
            ax, ay = lerp(rx, sx + 23, call_), lerp(ry, sy + 4, call_)
            bx, by = rx + 3, ry + 1
        else
            local up_ = sin(pi * clamp(FP.k / 0.6, 0, 1))
            ax, ay = lerp(rx, sx - 9, up_), lerp(ry, sy + 23, up_)
            bx, by = lerp(rx, sx + 6, up_), lerp(ry, sy + 25, up_)
        end
        local hx, gx = lerp(ax, sx + 32, down), lerp(bx, sx + 27, down)              -- (stretched out on the floor before him)
        K.wantHand(hx, max(lerp(ay, sy - 7, down), K.floorAt(hx, 5)))
        K.wantHandB(gx, max(lerp(by, sy - 6, down), K.floorAt(gx, 6)))
        K.WANT.flare = S.riseT and sin(pi * clamp((S.t - S.riseT) / CONFIG.RISE_TIME, 0, 1)) or 0
    end
    function K.die()
        if S.down then return end
        S.down, S.downT, S.riseT, S.fallN = true, S.t, nil, 0
        S.deaths = S.deaths + 1
        loseSword()
        K.endAct()
        -- all his powers end: the trance lets go, the army falls to bones, the ground closes over the rest
        for rid in pairs(S.trance) do K.untrance(rid) end
        for i = 1, seqLen(S.skels) do
            local Z = S.skels[i]
            if Z.mode == "rise" then Z.done = true; if S.t - Z.t0 > Z.delay then K.bonesAt(Z.x, Z.y, 1) end
            elseif not Z.ending then Z.ending = S.t end
        end
        S.reserve, S.dieFx = 0, false
        playCues(CONFIG.CUE_DIE)
        K.shake(0.08, 0.3)
        pose(FALL, 0)
        log("[Horsemen] his health is gone: the horse breaks down under him and he falls with it. Press any button (after " .. CONFIG.REVIVE_AFTER .. " s) and they rise again.")
    end
    -- any button: they rise again (not in the first seconds)
    function K.rise(who)
        if not S.down or S.riseT then return end
        if S.t - S.downT < max(CONFIG.REVIVE_AFTER, CONFIG.FALL_TIME * 1.15) then return end
        S.riseT, S.fallN = S.t, 0
        playCues(CONFIG.CUE_REVIVE)
        log("[Horsemen] they rise again (" .. who .. ")")
    end
    function K.fallStep()
        local T = CONFIG.FALL_TIME
        local q = (S.t - S.downT) / T
        if not S.riseT then
            pose(FALL, q)
            local w = S.t - S.downT
            if w > 2.1 and w < 2.7 then FP.hx = FP.hx + 5 * sin((w - 2.1) / 0.6 * 2 * pi) end                      -- (a last kick)
            local g = S.G and S.G.seg.hbody
            if not S.dieFx and w > 0.05 then                                                                        -- (a big cloud of blood, right after the blow)
                S.dieFx = true
                if g then K.gore((g[1] + g[3]) / 2, g[2] + 0.2, 1.7); K.bleed((g[1] + g[3]) / 2, g[2], 5, nil, 1.6) end
            end
            if S.fallN == 0 and q >= 0.62 then                                                                      -- its chest hits the ground
                S.fallN = 1
                playCues(CONFIG.CUE_LAND)
                K.dustAt(S.A.x + S.face * 0.8, S.A.y, 2, 1.1)
                K.shake(0.10, 0.2)
            elseif S.fallN == 1 and q >= 0.86 then                                                                  -- and all of it
                S.fallN = 2
                playCues(CONFIG.CUE_CRASH)
                K.dustAt(S.A.x - S.face * 0.4, S.A.y, 2, 1.6)
                if g then K.gore((g[1] + g[3]) / 2, S.A.y + 0.5, 1.5); K.bleed(S.A.x, S.A.y + 0.5, 4, nil, 1.2) end
                K.shake(0.22, 0.45)
            end
            if CONFIG.REVIVE_TIME > 0 and w >= CONFIG.REVIVE_TIME then K.rise("after " .. CONFIG.REVIVE_TIME .. " s") end
        else
            local r = (S.t - S.riseT) / CONFIG.RISE_TIME
            pose(RISE, r)
            local D = S.thrown
            if D then D.back = clamp((r - 0.34) / 0.40, 0, 1) end
            -- fire runs over them as they get up
            if r < 0.7 and S.t >= (S.riseFireT or 0) then
                S.riseFireT = S.t + 0.07
                if seqLen(S.pool.fire) == 0 and seqLen(S.pool.fire2) == 0 then K.recycleOldest(S.fire) end
                local x, y = K.HW(rand(-38, 46), rand(50, 86))
                K.flame(x, y, 0.55, 0, CONFIG.FIRE_RISE)
            end
            if S.fallN == 0 and r >= 0.5 then S.fallN = 1; playCues(CONFIG.CUE_LAND); K.dustAt(S.A.x + S.face * 0.7, S.A.y, 1, 0.8) end
            if D and D.back >= 1 then
                S.thrown = nil
                playCues(CONFIG.CUE_DRAW)
                if S.G then K.sparkAt(S.G.grip[1], S.G.grip[2], 0.7) end
            end
            if r >= 1 then
                S.down, S.riseT, S.fp, S.thrown = false, nil, nil, nil
                S.hp = CONFIG.HEALTH
                S.revives = S.revives + 1
                S.lastHurtT, S.hitFrom = S.t, S.t + 1
                log("[Horsemen] they ride again: health " .. CONFIG.HEALTH)
            end
        end
        swordFlies()
        puddle()
        if not S.down and S.puddle then give(S.puddle); S.puddle = nil end
    end
end

---------------------------------------------------------------------
-- 15. MOVING: the walker gets the speed; the horse turns like a card (squashed, then mirrored)
---------------------------------------------------------------------
function K.moveStep()
    local want = S.wantVx or 0
    local A = S.act
    if S.down or (A and A.still) then want = 0 end
    if A and A.drive and not S.down then want = A.drive end
    if S.down then
        -- falling at a gallop, they slide on along the ground until they lie still
        local Wk = S.walker
        S.sun.goalX = nil
        if Wk and abs(Wk.vx) > 0.02 then
            local v = max(0, abs(Wk.vx) - ((S.t - S.downT < CONFIG.FALL_TIME * 0.6) and 3.5 or 11) * S.dt)
            Wk.vx = ((Wk.vx > 0) and 1 or -1) * v
            setVel(Wk.e, Wk.vx, Wk.vy)
        end
    elseif not (S.sun.goalX and K.dashMove()) then K.walkerDrive(want) end
    if S.wantFace and S.wantFace ~= S.face and S.t - S.turnT > 0.3 and not S.down then S.face, S.turnT = S.wantFace, S.t end
    local rate = S.dt * 2 / CONFIG.TURN_TIME
    if S.fs < S.face then S.fs = min(S.face, S.fs + rate) elseif S.fs > S.face then S.fs = max(S.face, S.fs - rate) end
    -- landing from a jump: a thud and dust
    local Wk = S.walker
    if Wk then
        if S.wasAir and not S.air and (S.fallV or 0) < -4 then
            playCues(CONFIG.CUE_LAND); K.dustAt(S.A.x, S.A.y, 3, 1.0)
        end
        if S.air then S.fallV = min(S.fallV or 0, Wk.vy) else S.fallV = 0 end
        S.wasAir = S.air
    end
end

---------------------------------------------------------------------
-- 16. TARGETS: a living's parts by name (Head, UpperBody ...), read once per part
---------------------------------------------------------------------
local NAMES, nNAMES = {}, 0
function K.nameOf(p)
    local n = NAMES[p._id]
    if n then return n end
    n = string.gsub(lowName(p), "[^%a]", "")
    if nNAMES > 1500 then NAMES, nNAMES = {}, 0 end
    NAMES[p._id] = n; nNAMES = nNAMES + 1
    return n
end
function K.partNamed(R, word)
    R.byw = R.byw or {}
    local c = R.byw[word]
    if c ~= nil then return c or nil end
    local found = false
    for i = 1, min(seqLen(R.parts), CONFIG.MAX_PARTS) do
        local p = R.parts[i]
        if string.find(K.nameOf(p), word, 1, true) then found = p; break end
    end
    R.byw[word] = found
    return found or nil
end
function K.trunk(R)
    return K.partNamed(R, "upperbody") or K.partNamed(R, "middlebody") or K.partNamed(R, "torso") or K.partNamed(R, "body") or R.core
end
function K.headOf(R) return K.partNamed(R, "head") or R.core end
-- the living to go for: the nearest in front, then behind (it turns round). A loose piece of a body only if there
-- is no whole one, and one that is surely dead only if there is nobody else (alive: never a dead one)
function K.findTarget(range, alive)
    local best, bc = nil, 1e9
    for _, R in pairs(S.life.roots) do
        if R.x and not R.gone and not R.eaten and not (alive and R.dead) and abs(R.y - S.A.y - 1.0) < 3.5 then
            local dx = (R.x - S.A.x) * S.face
            local c = abs(dx)
            if c < range then
                c = c + ((dx > -0.5) and 0 or 100) + (R.piece and 300 or 0) + (R.dead and 1000 or 0)
                if c < bc then best, bc = R, c end
            end
        end
    end
    return best
end
-- where a living is now (its trunk), asked from the game at most once a tick
function K.aimAt(R)
    if not R then return nil end
    local P = K.trunk(R)
    local x, y = partPos(P)
    if x then R.x, R.y = x, y end
    return x, y, P
end
function K.faceTo(x)
    if x and S.A.x and abs(x - S.A.x) > 0.2 then S.wantFace = (x >= S.A.x) and 1 or -1 end
end

---------------------------------------------------------------------
-- 17. REAL BLADES: the game's own Energy Sabers, spawned hidden and parked high above once he has drawn
--     his sword, then driven through what the sword's cuts, the great slash and the fire waves hit (real
--     wounds, real bleeding). Only BLADE_POOL of them exist at a time.
---------------------------------------------------------------------
function K.bladesInit()
    if S.blades then return end
    S.blades = { ready = {}, live = {}, asked = {} }
end
function K.bladeAsk(alias)
    if not (spawn and spawn.create) or not S.A.x then return end
    local B = S.blades
    B.asked[alias] = (B.asked[alias] or 0) + 1
    BUD.n = BUD.n + 1
    local ok, id = pcall(spawn.create, alias, S.A.x, S.A.y + CONFIG.PARK_Y + 6)
    if ok then S.req[seqLen(S.req) + 1] = { kind = "blade", id = id, alias = alias, t0 = S.t }
    else B.asked[alias] = B.asked[alias] - 1; B.failed = (B.failed or 0) + 1 end
end
function K.bladeTake(alias, e)
    local B = S.blades
    if not B then return end
    B.asked[alias] = max(0, (B.asked[alias] or 1) - 1)
    S.own[e._id] = true
    BUD.n = BUD.n + 5
    ecall(e, "freeze", 1)
    ecall(e, "setCollisionEnabled", 0)
    ecall(e, "setGravityScale", 0)
    ecall(e, "setDraggable", 0)
    if not CONFIG.BLADE_VISIBLE then ecall(e, "setVisible", 0) end
    if CONFIG.SABER_SWITCH and string.find(alias, "saber") then BUD.n = BUD.n + 1; ecall(e, "activate", 0) end
    B.ready[alias] = B.ready[alias] or {}
    local L = B.ready[alias]
    L[seqLen(L) + 1] = e
    if not B.said then
        B.said = true
        local what = (CONFIG.BLADE_STAB == CONFIG.BLADE_HIT) and CONFIG.BLADE_STAB or (CONFIG.BLADE_STAB .. " and " .. CONFIG.BLADE_HIT)
        log("[Horsemen] real blades ready (the game's own " .. what .. ")")
    end
end
-- drives one blade from just before (x1, y1) through it, along (x0, y0) -> (x1, y1); false if none is ready
-- a real blade from (x0, y0) through (x1, y1): tip first (a thrust), or with sweep edge first across
-- the line (a cut, as a slash passes)
function K.bladeFire(alias, x0, y0, x1, y1, sweep)
    local B = S.blades
    if not (CONFIG.REAL_BLADES and B) then return false end
    local L = B.ready[alias]
    local e
    while L and seqLen(L) > 0 and not e do
        local c = L[seqLen(L)]; L[seqLen(L)] = nil
        if isValid(c) then e = c end
    end
    if not e then return false end
    local dx, dy = x1 - x0, y1 - y0
    local d = sqrt(dx * dx + dy * dy)
    if d < 1e-3 then dx, dy, d = S.face, 0, 1 end
    local ux, uy = dx / d, dy / d
    local back = sweep and CONFIG.SABER_BACK or CONFIG.BLADE_BACK
    local speed = sweep and CONFIG.SABER_SPEED or CONFIG.BLADE_SPEED
    local sx, sy = x1 - ux * back, y1 - uy * back
    -- its picture points up: the tip turned to the target, or the blade across the way it moves
    local a = math.deg(atan2(-ux, uy)) + CONFIG.BLADE_TIP + (sweep and 90 or 0)
    BUD.n = BUD.n + 5
    ecall(e, "setPosition", sx, sy)
    ecall(e, "setAngle", a)
    ecall(e, "setCollisionEnabled", 1)
    ecall(e, "freeze", 0)
    if CONFIG.SABER_SWITCH and string.find(alias, "saber") then BUD.n = BUD.n + 1; ecall(e, "activate", 1) end
    setVel(e, ux * speed, uy * speed)
    K.ownBlade(sx, sy, ux, uy, speed * CONFIG.BLADE_LIFE, 0.8)          -- (what it does to his own blocks is no hit)
    B.live[seqLen(B.live) + 1] = { e = e, t0 = S.t }
    B.fired = (B.fired or 0) + 1
    return true
end
function K.bladesStep()
    if not CONFIG.REAL_BLADES then return end
    if not S.blades and not S.sword then return end
    K.bladesInit()
    local B = S.blades
    for i = seqLen(B.live), 1, -1 do
        local Lv = B.live[i]
        if S.t - Lv.t0 >= CONFIG.BLADE_LIFE then
            BUD.n = BUD.n + 1; ecall(Lv.e, "delete")
            removeAt(B.live, i)
        end
    end
    if (B.failed or 0) > 6 or S.t < (B.askT or 0) or over() then return end
    B.askT = S.t + CONFIG.BLADE_GAP
    for i = 1, 2 do
        local alias = (i == 1) and CONFIG.BLADE_STAB or CONFIG.BLADE_HIT
        local n = seqLen(B.ready[alias]) + (B.asked[alias] or 0)
        local want = (alias == CONFIG.BLADE_HIT) and CONFIG.BLADE_POOL or 2
        if n < want then K.bladeAsk(alias); return end
    end
end
-- something the chip asked the game to make has arrived (first = nil: the game could not make it)
function K.arrived(requestId, first)
    local q = S.req
    local k = nil
    for i = 1, seqLen(q) do if q[i].id ~= nil and q[i].id == requestId then k = i; break end end
    if not first then
        if not k then return end
        local Rq, B = q[k], S.blades
        removeAt(q, k)
        if Rq.kind == "blade" and B then
            B.asked[Rq.alias] = max(0, (B.asked[Rq.alias] or 1) - 1); B.failed = (B.failed or 0) + 1
        end
        return
    end
    if not k then
        -- (the game gave it another number: it is what was asked for, if only one kind of thing was)
        k = 1
        for i = 2, seqLen(q) do if q[i].kind ~= q[1].kind or q[i].slot ~= q[1].slot then k = 0 end end
    end
    local Rq = q[k]
    if not Rq then
        -- nobody asked for it (an old request): it is put away
        if first then BUD.n = BUD.n + 1; ecall(first, "delete") end
        return
    end
    removeAt(q, k)
    if Rq.kind == "hb" or Rq.kind == "spare" then
        local have = S.spare
        if Rq.kind == "hb" then have = S.hb[Rq.slot] and S.hb[Rq.slot].e end
        if have and isValid(have) then BUD.n = BUD.n + 1; ecall(first, "delete")       -- (there is one already)
        else
            S.made[first._id] = first
            if Rq.kind == "hb" then K.hbTake(Rq.slot, first) else K.spareSet(first) end
        end
        return
    end
    if Rq.kind == "blade" then K.bladeTake(Rq.alias, first); return end
end

---------------------------------------------------------------------
-- 18. THE POSE: each tick an action says where the rider's hand goes, how the sword points, how far
--     he leans, how the horse holds its neck and how hard the head burns; the rest is the riding
--     pose. Everything eases there, so nothing jumps.
---------------------------------------------------------------------
local WANT = { hand = nil, handB = nil, sword = nil, lean = 0, neck = 0, flare = 0, snap = false }
function K.poseReset()
    WANT.hand, WANT.handB, WANT.sword, WANT.lean, WANT.neck, WANT.flare, WANT.snap = nil, nil, nil, 0, 0, 0, false
end
-- where the sword hand (near) and the chain hand (far) should go this tick (one table each, reused)
local WH, WHB = { 0, 0 }, { 0, 0 }
function K.wantHand(x, y) WH[1], WH[2] = x, y; WANT.hand = WH end
function K.wantHandB(x, y) WHB[1], WHB[2] = x, y; WANT.handB = WHB end
-- the sword hand for a blade at angle b (0 = down, 90 = ahead, 180 = up): round the shoulder (sx, sy),
-- k times as far out as usual; the blade then points out of the fist the way a swing carries it
function K.handFor(sx, sy, b, k)
    local ha = (b - 25) * D2R
    k = k or 1
    return sx + 5 + sin(ha) * 18 * k, sy - cos(ha) * 13 * k
end
-- the sword's hilt (where it sits in the scabbard), in the horse's frame
function K.hiltLocal()
    local scx, scy, sa, _, out = K.scabbardPose(S.R and S.R.U or 0)
    local r = sa * D2R
    return scx - sin(r) * out, scy + cos(r) * out, sa
end
-- ONE STROKE OF THE SWORD, u = 0..1 through its time, from the angle `from` it was at: the blade is wound up to further back
-- than where it begins (b0) and hangs there for a moment; then it comes over faster and faster, in a tenth of a second;
-- it goes on past where it aimed (b1) and settles there. Returns its angle, how hard its flame burns, how far he leans, and
-- the part of the stroke it is in (1 = winding up, 2 = the stroke, 3 = following through)
function K.stroke(from, b0, b1, u, back, past)
    local w, k, L = CONFIG.SWING_WINDUP, CONFIG.SWING_TIME, CONFIG.SWING_LEAN
    local dir = (b1 < b0) and -1 or 1
    local s0, s1 = b0 - dir * (back or 10), b1 + dir * (past or 15)
    if u < w then
        local e = 1 - (1 - u / w) ^ 3
        return lerp(from, s0, e), 0.2 + 0.25 * e, L[1] * e, 1
    elseif u < w + k then
        local q = (u - w) / k
        return lerp(s0, s1, q ^ 1.7), 1, lerp(L[1], L[2], q ^ 0.7), 2
    end
    local q = clamp((u - w - k) / max(0.01, 1 - w - k), 0, 1)
    return lerp(s1, b1, easeIO(q)), (1 - q) ^ 1.4, L[2] * (1 - 0.55 * easeIO(q)), 3
end
-- a blow lands: the horse is pushed down under it (k: how hard, 1 = a cut)
function K.thump(k) S.thumpT, S.thumpK = S.t, k end
-- AN ARC OF FIRE hangs in the air where the blade went (your slash picture, bent round his shoulder), and burns out.
-- (sx, sy): his shoulder in the horse's frame, mid: the middle of the stroke, up_: a rising stroke, r: how far out (metres)
function K.arcAt(sx, sy, mid, up_, r)
    if CONFIG.SWING_ARC <= 0 or not S.A.x then return end
    local Q = S.arc
    if not Q then Q = {}; S.arc = Q end
    if not Q.c then Q.c = take("wave") end
    if not Q.c then return end
    Q.x, Q.y = K.HW(sx, sy)
    Q.mid, Q.up, Q.r, Q.f, Q.t0 = mid, up_, r * CONFIG.SWING_ARC, S.face, S.t
end
function K.arcStep()
    local Q = S.arc
    if not (Q and Q.c) then return end
    local k = (S.t - Q.t0) / 0.30
    if k >= 1 then give(Q.c); Q.c = nil; return end
    -- (the picture is a bow of 110 degrees whose middle lies 107 of its pixels from the point it bends round, its bright line 140)
    local r = Q.r * (1 + 0.10 * k)
    local a = Q.mid + (Q.up and 9 or -9) * k
    local s = r / 140 / TEXEL
    local rad = a * D2R
    sprScale(Q.c, Q.f * s, Q.up and -s or s)
    sprMove(Q.c, Q.x + Q.f * sin(rad) * r * 0.764, Q.y - cos(rad) * r * 0.764, Q.f * (a - 90))
    sprColor(Q.c, 1, 1 - 0.55 * k, 1 - 0.85 * k, (1 - k) ^ 0.8)
    sprShow(Q.c)
end
-- the riding pose: the hand on the reins; with the sword: gripped by its handle in front of him, the
-- blade up and tilted forward (SWORD_READY), breathing a little
local READY_ANG = CONFIG.SWORD_READY_ANGLE
function K.readyAt()
    local r = CONFIG.SWORD_READY
    return K.up(CONFIG.SHOULDER[1] + r[1], CONFIG.SHOULDER[2] + r[2])
end
function K.readyHand()
    if S.sword then
        local x, y = K.readyAt()
        return x, y, READY_ANG + CONFIG.SWORD_SWAY * sin(S.t * 1.3)
    end
    return nil
end
function K.poseStep()
    local hx, hy, sa = nil, nil, nil
    if WANT.hand then hx, hy = WANT.hand[1], WANT.hand[2]; sa = WANT.sword
    else hx, hy, sa = K.readyHand() end
    if sa == nil then sa = WANT.sword or READY_ANG end
    -- during a move the hand keeps up with it; after one it drifts back to the riding pose
    local k = WANT.snap and 1 or perTick(WANT.hand and 0.5 or CONFIG.POSE_BACK, S.dt)
    -- the first moment of a move blends in from wherever the hand and the sword were
    local fresh = S.act and clamp((S.t - S.act.t0) / 0.14, 0, 1) or 1
    if fresh < 1 then k = min(k, 0.12 + 0.6 * fresh) end
    if hx then
        local H = S.hand
        if not H then H = { hx, hy }; S.hand = H end
        H[1], H[2] = H[1] + (hx - H[1]) * k, H[2] + (hy - H[2]) * k
        S.reach.F = S.reach.F or {}
        S.reach.F.x, S.reach.F.y = H[1], H[2]
    else
        -- back on the reins: the hand eases back to its riding place first
        local H = S.hand
        if H then
            local W = K.WRIST_REST
            local gx, gy = W[1], W[2]
            H[1], H[2] = H[1] + (gx - H[1]) * k, H[2] + (gy - H[2]) * k
            S.reach.F = S.reach.F or {}
            S.reach.F.x, S.reach.F.y = H[1], H[2]
            if abs(H[1] - gx) + abs(H[2] - gy) < 0.6 then S.hand = nil; S.reach.F = nil end
        end
    end
    -- the far hand: the chain when an action wants it, else back on the reins
    local hb, HB = WANT.handB, S.handB
    local kb = perTick(hb and 0.5 or CONFIG.POSE_BACK, S.dt)
    if hb or HB then
        local W = K.WRIST_REST
        local gx, gy = W[1] + 3, W[2] + 1
        if hb then gx, gy = hb[1], hb[2] end
        if not HB then HB = { W[1] + 3, W[2] + 1 }; S.handB = HB end
        HB[1], HB[2] = HB[1] + (gx - HB[1]) * kb, HB[2] + (gy - HB[2]) * kb
        S.reach.B = S.reach.B or {}
        S.reach.B.x, S.reach.B.y = HB[1], HB[2]
        if not hb and abs(HB[1] - gx) + abs(HB[2] - gy) < 0.6 then S.handB = nil; S.reach.B = nil end
    end
    local ks = WANT.snap and 1 or perTick(WANT.hand and 0.45 or CONFIG.POSE_BACK, S.dt)
    if fresh < 1 then ks = min(ks, 0.12 + 0.6 * fresh) end
    S.swordAng = (S.swordAng or sa) + (sa - (S.swordAng or sa)) * ks
    S.swordInHand = S.sword
    S.quick = WANT.snap                                                 -- (in a stroke his whole body goes with the sword)
    S.leanAdd = S.leanAdd + (WANT.lean - S.leanAdd) * perTick(WANT.snap and 0.6 or S.act and 0.25 or CONFIG.POSE_BACK, S.dt)
    S.neckAdd = S.neckAdd + (WANT.neck - S.neckAdd) * perTick(0.3, S.dt)
    local fl = max(WANT.flare, S.flareIdle or 0)
    S.flareK = (S.flareK or 0) + (fl - (S.flareK or 0)) * perTick(0.25, S.dt)
end
K.WANT = WANT
function K.endAct()
    local A = S.act
    S.act = nil
    if A and A.kind == "chain" then K.chainHide(A) end
end

---------------------------------------------------------------------
-- 19. IDLE: standing still, it is never quite still. The horse paws the ground, snorts red smoke,
--     looks about, rests a hind leg; the rider's head flares up.
---------------------------------------------------------------------
local IDLE_DUR = { paw = 1.3, snort = 1.1, flare = 1.4, look = 1.9, shift = 2.8 }
function K.idleStep()
    local moving = S.walker and abs(S.walker.vx) > 0.3
    if S.down or S.act or moving or S.air then
        S.idle = nil; S.flareIdle = 0
        S.idleNext = S.t + rand(CONFIG.IDLE_EVERY[1], CONFIG.IDLE_EVERY[2])
        return
    end
    local I = S.idle
    local G = S.G
    if I then
        local q = (S.t - I.t0) / I.dur
        if I.kind == "paw" then
            -- three scrapes: dust, a clop and a little blood each time
            local n = floor(q * 3 + 0.5)
            if n > (I.n or 0) and n <= 3 and G and G.hooves[1] then
                I.n = n
                playCues(CONFIG.CUE_HOOF)
                K.dustAt(G.hooves[1][1], S.A.y, 1, 0.6)
                if S.sun.k < 0.5 then K.bleed(G.hooves[1][1], S.A.y + 0.1, 1, -S.face, 0.5) end
            end
        elseif I.kind == "snort" then
            if q > 0.45 and not I.done and G then
                I.done = true
                playCues(CONFIG.CUE_SNORT)
                for _ = 1, 3 do
                    fx(S.smoke, "smoke", G.muzzle[1], G.muzzle[2], rand(0, 360), 0.35, 0.35, rand(0.9, 1.3),
                       S.face * rand(0.4, 1.2), rand(-0.4, 0.1), K.X(CONFIG.SMOKE_COL, 0.85, rand(-60, 60), nil, 1.2))
                end
            end
        elseif I.kind == "flare" then
            S.flareIdle = sin(clamp(q, 0, 1) * pi)
            if not I.done then I.done = true; playCues(CONFIG.CUE_FLARE) end
        elseif I.kind == "look" then
            if not I.done then I.done = true; if math.random() < 0.5 then playCues(CONFIG.CUE_NEIGH) end end
        end
        if q >= 1 then
            S.idle = nil; S.flareIdle = 0
            S.idleNext = S.t + rand(CONFIG.IDLE_EVERY[1], CONFIG.IDLE_EVERY[2])
        end
        return
    end
    if S.t >= (S.idleNext or 0) then
        local moves = CONFIG.IDLE_MOVES
        local kind = moves[math.random(1, max(1, seqLen(moves)))]
        if kind == S.lastIdle and seqLen(moves) > 1 then kind = moves[math.random(1, seqLen(moves))] end
        S.lastIdle = kind
        S.idle = { kind = kind, t0 = S.t, dur = IDLE_DUR[kind] or 1.5 }
    end
end

---------------------------------------------------------------------
-- 20. SCREAM: the horse rears up and screams; red rings roll out of its mouth; every living near it
--     falls into a trance: it stands where it is, swaying, a red spiral over its head
---------------------------------------------------------------------
function K.startScream()
    S.act = { kind = "scream", t0 = S.t, still = true, horse = "rear", rearK = 0, rearAngle = 26 }
    S.cd.scream = S.t + CONFIG.SCREAM_TIME + CONFIG.SCREAM_COOLDOWN
    K.seek(CONFIG.SCREAM_RANGE)
    playCues(CONFIG.CUE_SNORT)
end
function K.screamStep(A)
    local q = S.t - A.t0
    local T = CONFIG.SCREAM_TIME
    if q < CONFIG.SCREAM_UP then A.rearK = easeIO(q / CONFIG.SCREAM_UP)
    elseif q < CONFIG.SCREAM_DOWN then A.rearK = 1
    else A.rearK = 1 - easeIO((q - CONFIG.SCREAM_DOWN) / max(0.05, T - CONFIG.SCREAM_DOWN)) end
    WANT.lean = 14 * A.rearK
    WANT.flare = A.rearK
    local W = K.WRIST_REST
    K.wantHand(K.up(W[1] - 6, W[2] + 22))
    WANT.sword = 172
    if q >= CONFIG.SCREAM_UP and not A.screamed then
        A.screamed = true
        playCues(CONFIG.CUE_SCREAM)
        K.shake(0.1, T - q)
        S.screams = S.screams + 1
        A.caught = K.tranceAll(true)
        log("[Horsemen] scream: " .. A.caught .. " living(s) fall into a trance")
    end
    if A.screamed and q < CONFIG.SCREAM_DOWN and S.t >= (A.ringT or 0) and S.G then
        A.ringT = S.t + CONFIG.RING_GAP
        if A.ringN then K.tranceAll(false) end               -- (who comes into earshot while it screams)
        A.ringN = true
        K.ringAt(S.G.muzzle[1], S.G.muzzle[2], 1.1, 0.34, COL_SCREAM, 4.5)
    end
    if q >= T - 0.12 and not A.landed then
        A.landed = true
        playCues(CONFIG.CUE_LAND)
        if S.A.x then K.dustAt(S.A.x + S.face * 0.7, S.A.y, 2, 0.9) end
    end
    if q >= T then K.endAct() end
end
-- every living in earshot falls into the trance (again: one already in it starts afresh); loose pieces of bodies
-- and the surely dead only if there is nobody else
function K.tranceAll(again)
    local n = 0
    for pass = 1, 2 do
        for rid, R in pairs(S.life.roots) do
            if R.x and not R.gone and not R.eaten and R.d and R.d <= CONFIG.SCREAM_RANGE and (pass == 2 or not (R.dead or R.piece)) then
                local Tr = S.trance[rid]
                if Tr then if again then K.trance(R) end; n = n + 1
                elseif (S.nTrance or 0) < CONFIG.TRANCE_MAX and K.trance(R) then n = n + 1 end
            end
        end
        if n > 0 then break end
    end
    return n
end
function K.trance(R)
    local P = K.trunk(R)
    local x, y = partPos(P)
    if not x then return false end
    local Tr = S.trance[R.rid]
    if not Tr then
        Tr = { R = R, ph = rand(0, 6.28), n = S.tranced }
        S.trance[R.rid] = Tr
        S.nTrance = (S.nTrance or 0) + 1
        Tr.c = take("swirl")
        S.tranced = S.tranced + 1
        -- the scream hits it: it is knocked back and off its feet
        local away = (x >= S.A.x) and 1 or -1
        local T, V = K.trunk3(R), CONFIG.SCREAM_THROW
        R.mineT = S.t
        for i = 1, seqLen(T) do setVel(T[i], away * V[1], V[2]) end
        -- it will hang here: a little further away, off the ground (one that was lying down as high as one that stood)
        if y - S.A.y < 0.7 and y > S.A.y - 1 then y = S.A.y + 1.0 end
        Tr.x0, Tr.y0 = x + away * 0.55, y + CONFIG.TRANCE_LIFT
        K.bleed(x, y + 0.2, 1, away, 0.5)
    end
    Tr.p, Tr.t0, Tr.until_ = P, S.t, S.t + CONFIG.TRANCE_TIME
    return true
end
function K.untrance(rid)
    local Tr = S.trance[rid]
    if Tr then
        if Tr.c then give(Tr.c) end
        S.trance[rid] = nil
        S.nTrance = max(0, (S.nTrance or 1) - 1)
    end
end
-- it hangs there, limp, swaying and turning a little, a red spiral over its head (with more than two in a trance
-- they take turns, two a tick)
function K.tranceStep()
    local many = (S.nTrance or 0) > 2
    for rid, Tr in pairs(S.trance) do
        if S.t >= Tr.until_ or Tr.R.gone or Tr.R.eaten or S.life.roots[rid] ~= Tr.R then K.untrance(rid)
        elseif not many or (Tr.n + S.frame) % 2 == 0 then
            local x, y = partPos(Tr.p)
            if not x then K.untrance(rid)
            else
                local q = S.t - Tr.t0
                if q > 0.16 then
                    local k = clamp((q - 0.16) / 0.5, 0.25, 1)
                    local tx = Tr.x0 + CONFIG.TRANCE_SWAY * sin(S.t * 1.7 + Tr.ph)
                    local ty = Tr.y0 + 0.08 * sin(S.t * 2.3 + Tr.ph)
                    K.holdBody(Tr.R, x, y, tx, ty, CONFIG.TRANCE_PULL * k, CONFIG.TRANCE_SPEED)
                end
                if Tr.c and not over() then
                    local fade = clamp((Tr.until_ - S.t) / 0.5, 0, 1) * clamp(q / 0.3, 0, 1)
                    sprDraw(Tr.c, x, y + 0.85, -S.t * 220, 0.6, 0.6)
                    sprColor(Tr.c, 1, 0.25, 0.2, 0.9 * fade)
                end
            end
        end
    end
end

---------------------------------------------------------------------
-- 21. CHAIN: the rider swings the chain in his far hand round the living, hauls it up in front of the
--     horse and holds it there, hanging in the chain, while the sword cuts it again and again (if the
--     sword is in its scabbard he draws it as the chain flies). The last cut flings it off the chain.
--     Every cut hurts it, burns it, bleeds it, and drives a real Energy Saber through it.
---------------------------------------------------------------------
-- the CHAIN button always does something: a living out of the chain's reach is ridden at first, and
-- with nobody near at all he throws it anyway and reels it back in
function K.startChain(R)
    S.act = { kind = "chain", R = R, t0 = S.t, t1 = S.t, still = true, phase = "throw", links = {}, draw = not S.sword,
              cut = 0, blade = 0, miss = (R == nil) }
    S.cd.chain = S.t + CONFIG.CHAIN_THROW + CONFIG.CHAIN_PULL + CONFIG.CHAIN_CUTS * CONFIG.CHAIN_CUT_TIME + CONFIG.CHAIN_COOLDOWN
    if R and R.x then
        K.faceTo(R.x); S.face = S.wantFace or S.face
        if abs(R.x - S.A.x) > CONFIG.CHAIN_RANGE * 0.8 then
            S.act.phase, S.act.still = "chase", false
            S.cd.chain = S.cd.chain + CONFIG.CHAIN_CHASE
            log(string.format("[Horsemen] chain: the living is %.0f m away - he rides at it first", abs(R.x - S.A.x)))
            return
        end
    end
    playCues(CONFIG.CUE_THROW)
end
function K.chainHide(A)
    for i = 1, seqLen(A.links) do give(A.links[i]); A.links[i] = nil end
    A.tipX = nil
end
-- where the caught living hangs for the cuts (in the world): in front of the horse, chest high
function K.chainHold()
    return S.A.x + S.face * CONFIG.CHAIN_HOLD[1], S.A.y + CONFIG.CHAIN_HOLD[2]
end
-- keeps the caught living (its trunk) at (hx, hy): the chain is taut, the rest of it dangles
local function chainHoldTo(A, tx, ty, hx, hy, k)
    if A.R and tx then K.holdBody(A.R, tx, ty, hx, hy, k, 14) end
end
-- the sword hand while the chain flies and hauls: if the sword is in its scabbard it is drawn (hand to
-- the hilt, out with a burst of flame), then it is raised, ready to cut
local function chainSwordHand(A, q)
    local sx, sy = K.up(CONFIG.SHOULDER[1], CONFIG.SHOULDER[2])
    local rx, ry = K.handFor(sx, sy, 200, 1.05)
    if A.draw and not S.sword then
        local hx, hy, sa = K.hiltLocal()
        local e = easeIO(q / 0.28)
        local W = K.WRIST_REST
        K.wantHand(lerp(W[1], hx, e), lerp(W[2], hy, e))
        if q >= 0.28 then
            S.sword = true
            playCues(CONFIG.CUE_DRAW)
            if S.G then K.sparkAt(S.G.scab[1], S.G.scab[2], 0.5) end
            log("[Horsemen] chain: he draws the sword as the chain flies")
            A.drawT = S.t
        end
        return
    end
    local e = easeIO((S.t - (A.drawT or A.t0)) / 0.3)
    local hx, hy = K.readyHand()
    K.wantHand(lerp(hx or rx, rx, e), lerp(hy or ry, ry, e))
    WANT.sword = lerp(READY_ANG, 200, e)
    WANT.flare = 0.5 * e
end
function K.chainStep(A)
    local G = S.G
    if A.phase == "chase" then
        -- riding at a living out of reach (the far hand already swings the chain)
        local R = A.R
        if not R or R.gone or R.eaten or not R.x then
            A.R, A.miss = nil, true
        else
            K.faceTo(R.x)
            A.drive = S.face * CONFIG.GALLOP_SPEED
            WANT.lean = 12
            K.wantHandB(K.up(-4 + 6 * sin(S.t * 14), 100 + 6 * cos(S.t * 14)))
            if abs(R.x - S.A.x) > CONFIG.CHAIN_RANGE * 0.7 and S.t - A.t1 < CONFIG.CHAIN_CHASE then return end
        end
        A.phase, A.drive, A.still, A.t0 = "throw", nil, true, S.t
        playCues(CONFIG.CUE_THROW)
    end
    local q = S.t - A.t0
    local tx, ty, P
    if A.miss then
        -- nobody to catch: it flies out straight ahead, chest high, and is reeled back in
        if not A.mx then A.mx, A.my = S.A.x + S.face * CONFIG.CHAIN_RANGE * 0.75, S.A.y + 1.7 end
        tx, ty = A.mx, A.my
    else
        tx, ty, P = K.aimAt(A.R)
        if A.phase ~= "fling" and A.phase ~= "reel" and (not tx or (A.R and (A.R.gone or A.R.eaten))) then
            if A.phase == "throw" and A.tipX then
                -- it slipped away while the chain flew: the chain falls short and is reeled in
                A.miss, A.mx, A.my = true, A.tipX, A.tipY
                tx, ty = A.mx, A.my
            else
                log("[Horsemen] chain: the living is gone"); K.endAct(); return
            end
        end
    end
    A.P = P or A.P
    if A.phase == "throw" then
        local s = q / CONFIG.CHAIN_THROW
        -- the far arm winds back over his shoulder, then throws
        if s < 0.3 then K.wantHandB(K.up(-8, 104)) else K.wantHandB(K.up(K.WRIST_REST[1] + 8, K.WRIST_REST[2] + 10)) end
        WANT.lean = (s < 0.3) and -6 or 8
        chainSwordHand(A, q)
        local e = easeIO(clamp((s - 0.3) / 0.7, 0, 1))
        A.tipX = lerp(G.handB[1], tx, e)
        A.tipY = lerp(G.handB[2], ty, e) + 0.8 * sin(pi * e)
        A.sag = 0
        if A.miss and s >= 0.6 then
            -- somebody after all (seen only now, or it walked into the chain): he catches it
            local R = K.findTarget(CONFIG.CHAIN_RANGE)
            if R and (R.x - S.A.x) * S.face > 0.3 then
                A.R, A.miss, A.mx, A.t0 = R, false, nil, S.t - CONFIG.CHAIN_THROW * 0.6
                return
            end
        end
        if s >= 1 and A.miss then
            A.phase, A.t1 = "reel", S.t
            K.sparkAt(tx, ty, 0.4, COL_STEEL)
            log("[Horsemen] chain: nobody caught - he reels it in")
        elseif s >= 1 then
            local d = sqrt((tx - G.handB[1]) ^ 2 + (ty - G.handB[2]) ^ 2)
            if d > CONFIG.CHAIN_RANGE * 1.4 then
                A.miss, A.mx, A.my = true, A.tipX, A.tipY
                A.phase, A.t1 = "reel", S.t
                log("[Horsemen] chain: it ran out of reach - he reels it in")
                return
            end
            -- caught: it rings tight round the living
            A.phase, A.t1 = "pull", S.t
            playCues(CONFIG.CUE_CATCH)
            hurt(P, CONFIG.CHAIN_DAMAGE)
            K.sparkAt(tx, ty, 0.5, COL_STEEL)
            K.untrance(A.R.rid)
            S.chained = S.chained + 1
            log("[Horsemen] chain: caught - he hauls it in")
        end
    elseif A.phase == "pull" then
        local s = (S.t - A.t1) / CONFIG.CHAIN_PULL
        -- he hauls the chain in: the living is pulled up to hang in front of the horse
        K.wantHandB(K.up(-2, 86))
        WANT.lean = -8
        chainSwordHand(A, q)
        local hx, hy = K.chainHold()
        local e = easeIO(clamp(s, 0, 1))
        chainHoldTo(A, tx, ty, lerp(tx, hx, e), lerp(ty, hy, e), 9)
        A.tipX, A.tipY, A.sag = tx, ty, 0.25 * (1 - s)
        if s > 0.6 then S.ramT = S.t end                        -- (it may bump into his horse as it comes: that is no hit)
        if s >= 1 and S.sword then A.phase, A.t1, A.cut = "cut", S.t, 0 end
    elseif A.phase == "cut" then
        -- it hangs in the chain (held up in his far hand) while the sword comes down on it, up through it, and down once
        -- more with all he has: that one throws it off the chain
        local hx, hy = K.chainHold()
        if S.t >= (A.slackT or 0) then chainHoldTo(A, tx, ty, hx, hy, 10) end
        A.tipX, A.tipY, A.sag = tx, ty, 0
        local stop = S.t < (A.stopT or 0)
        if stop then A.t1 = A.t1 + S.dt end                     -- (where the blade bites everything stops dead for a moment)
        local T = CONFIG.CHAIN_CUT_TIME
        local i = min(floor((S.t - A.t1) / T), CONFIG.CHAIN_CUTS - 1)
        local u = min(1, ((S.t - A.t1) - i * T) / T)
        if A.ci ~= i then A.ci = i; A.lastB = A.nowB or 200 end
        local last = (i >= CONFIG.CHAIN_CUTS - 1)
        local up = (i % 2 == 1) and not last
        local b0, b1 = 212, 34
        if up then b0, b1 = 34, 184 end
        if last then b0, b1 = 222, 24 end
        local sx, sy = K.up(CONFIG.SHOULDER[1], CONFIG.SHOULDER[2])
        local b, burn, lean, part = K.stroke(A.lastB, b0, b1, u, last and 14 or 10)
        if part == 2 and A.swI ~= i then A.swI = i; playCues(CONFIG.CUE_SWING) end
        -- the cut lands as the blade crosses the living
        if part >= 2 and A.cut <= i then
            local bl = math.deg(atan2((tx - G.grip[1]) * S.face, -(ty - G.grip[2])))
            if part == 3 or (up and b >= bl - 4) or (not up and b <= bl + 4) then
                A.cut = i + 1
                A.biteB = clamp(bl, min(b0, b1), max(b0, b1))
                K.chainCut(A, tx, ty, A.biteB, up, last)
                -- the arc of fire where the blade went, right through it
                local X, Y = K.HW(sx, sy)
                local far = sqrt((tx - X) ^ 2 + (ty - Y) ^ 2)
                K.arcAt(sx, sy, (A.biteB + 95) / 2, up, clamp(far + 0.35, 1.9, 2.8) * (last and 1.3 or 1))
                stop = true
            end
        end
        if stop and A.biteB then b, burn = A.biteB, 1 end
        A.nowB = b
        A.blade = burn
        WANT.snap = part == 2 or stop
        WANT.sword = b
        K.wantHand(K.handFor(sx, sy, b, 1.15))
        K.wantHandB(K.up(K.WRIST_REST[1] - ((part == 1) and 7 or 1), K.WRIST_REST[2] + 7))
        WANT.lean = up and 14 - 0.7 * lean or lean
        WANT.flare = 0.5 + 0.5 * burn
        -- and then the blow throws it back on the chain; the last one throws it off the chain and away
        if A.knock and not stop and S.t >= A.stopT then
            if A.knock == 2 then
                K.chainHide(A)
                pushBody(A.R, S.face * CONFIG.CHAIN_FLING[1], CONFIG.CHAIN_FLING[2])
                K.ringAt(tx, ty, 1.4, 0.35, COL_GOLD, 3)
                log("[Horsemen] chain: the last cut flings it off the chain")
                A.phase, A.t1 = "fling", S.t
            else
                local T3 = K.trunk3(A.R)
                A.R.mineT = S.t
                for j = 1, seqLen(T3) do setVel(T3[j], A.kx * 8, A.ky * 8 + 1) end
                A.slackT = S.t + 0.13
            end
            A.knock = nil
        end
    elseif A.phase == "reel" then
        -- nothing caught: the chain is hauled back to his hand, rattling
        local s = (S.t - A.t1) / CONFIG.CHAIN_REEL
        K.wantHandB(K.up(-2, 86))
        WANT.lean = -6
        chainSwordHand(A, q)
        local e = easeIO(clamp(s, 0, 1))
        A.tipX = lerp(A.mx, G.handB[1], e)
        A.tipY = lerp(A.my, G.handB[2], e) + 0.5 * sin(pi * e)
        A.sag = 0.35 * (1 - e)
        if s >= 1 then K.chainHide(A); K.endAct() end
    elseif A.phase == "fling" then
        -- the sword goes on down past it, and he straightens up again
        local s = (S.t - A.t1) / 0.42
        local sx, sy = K.up(CONFIG.SHOULDER[1], CONFIG.SHOULDER[2])
        local b = lerp(min(A.nowB or 30, 12 + 60 * max(0, 0.15 - s)), 34, easeIO(clamp(s, 0, 1)))
        K.wantHand(K.handFor(sx, sy, b, 1.15))
        WANT.sword = b
        WANT.lean = lerp(CONFIG.SWING_LEAN[2], 2, easeIO(clamp(s, 0, 1)))
        A.blade = max(0, 0.9 - 1.6 * s)
        if s >= 1 then K.endAct() end
    end
end
-- one sword cut through the living hanging in the chain (b: where the blade is, up: a rising cut)
function K.chainCut(A, tx, ty, b, up, last)
    if not (A.P and tx) then return end
    -- the way the blade moves through it (down and forward, or up and forward)
    local r = b * D2R
    local mx, my = -S.face * cos(r), -sin(r)
    if up then mx, my = -mx, -my end
    local dmg = CONFIG.CHAIN_CUT_DAMAGE * (last and 1.5 or 1)
    if A.R then K.hurtBody(A.R, dmg, not last) else hurt(A.P, dmg, not last) end
    K.ignite(A.P)
    -- a real Energy Saber crosses the body edge first, the way the cut goes
    K.bladeFire(CONFIG.BLADE_STAB, tx - mx, ty - my, tx, ty, true)
    K.bleed(tx, ty, last and 5 or 3, (mx >= 0) and 1 or -1, 1.4)
    K.sparkAt(tx, ty, last and 1.6 or 1.1)
    for _ = 1, 2 do K.flame(tx + rand(-0.2, 0.2), ty + rand(-0.3, 0.3), 0.6, mx * 2, CONFIG.FIRE_RISE * 0.6) end
    S.chainCuts = S.chainCuts + 1
    -- everything stops dead for a moment; then the blow throws it (chainStep)
    A.stopT, A.kx, A.ky, A.knock = S.t + CONFIG.SWING_STOP[last and 2 or 1], mx, my, last and 2 or 1
    playCues(last and CONFIG.CUE_FLING or CONFIG.CUE_CUT)
    K.shake(CONFIG.SWING_SHAKE[last and 2 or 1], last and 0.4 or 0.2)
    K.thump(last and 1.4 or up and 0.5 or 1)
end
-- the chain: long pictures (CHAIN_PIC links each) end to end from his far (chain) hand to the end of the
-- chain, sagging while it hauls; as many as its length needs, then stretched a little to fit
function K.chainDraw()
    local A = S.act
    if not (A and A.kind == "chain") then return end
    if not A.tipX or not S.G then if seqLen(A.links) > 0 then K.chainHide(A) end; return end
    local hx, hy = S.G.handB[1], S.G.handB[2]
    local dx, dy = A.tipX - hx, A.tipY - hy
    local d = sqrt(dx * dx + dy * dy)
    local px = CONFIG.TEX_PX.chain
    local n = clamp(floor(d / (CONFIG.CHAIN_PIC * CONFIG.CHAIN_LINK * 1.3)) + 1, 1, 3)
    for i = seqLen(A.links), n + 1, -1 do give(A.links[i]); A.links[i] = nil end
    local sag = A.sag or 0
    local x0, y0 = hx, hy
    for i = 1, n do
        local k = i / n
        local x1, y1 = hx + dx * k, hy + dy * k - sag * 4 * k * (1 - k)
        local c = A.links[i]
        if not c then c = take("chain"); A.links[i] = c end
        if c then
            local ex, ey = x1 - x0, y1 - y0
            local L = max(0.08, sqrt(ex * ex + ey * ey))
            -- (its last link reaches over the next picture's first one)
            sprDraw(c, (x0 + x1) / 2, (y0 + y1) / 2, math.deg(atan2(ey, ex)) - 90, CONFIG.CHAIN_WIDTH, L * px[2] / (CONFIG.CHAIN_PIC * 10), 1)
        end
        x0, y0 = x1, y1
    end
end

---------------------------------------------------------------------
-- 22. THE SWORD: drawn from the scabbard at his hip with a burst of flame, or put back
---------------------------------------------------------------------
function K.startSword(after)
    S.act = { kind = "sword", t0 = S.t, still = false, draw = not S.sword, after = after }
end
function K.swordStep(A)
    local q = (S.t - A.t0) / CONFIG.SWORD_DRAW
    local hx, hy, sa = K.hiltLocal()
    local W = K.WRIST_REST
    local rs = READY_ANG
    local rx, ry = K.readyAt()
    if A.draw then
        if q < 0.4 then
            local e = easeIO(q / 0.4)
            K.wantHand(lerp(W[1], hx, e), lerp(W[2], hy, e))
        else
            if not S.sword then
                S.sword = true
                playCues(CONFIG.CUE_DRAW)
                if S.G then K.sparkAt(S.G.scab[1], S.G.scab[2], 0.5) end
                log("[Horsemen] the sword is drawn")
            end
            local e = easeIO((q - 0.4) / 0.6)
            K.wantHand(lerp(hx, rx, e), lerp(hy, ry, e) + 8 * sin(pi * e))
            WANT.sword = lerp(sa, rs, e)
            WANT.flare = sin(pi * e)
        end
    else
        if q < 0.6 then
            local e = easeIO(q / 0.6)
            K.wantHand(lerp(rx, hx, e), lerp(ry, hy, e) + 6 * sin(pi * e))
            WANT.sword = lerp(rs, sa, e)
        else
            if S.sword then
                S.sword = false
                playCues(CONFIG.CUE_SHEATHE)
                log("[Horsemen] the sword is put away")
            end
            local e = easeIO((q - 0.6) / 0.4)
            K.wantHand(lerp(hx, W[1], e), lerp(hy, W[2], e))
        end
    end
    if q >= 1 then
        K.endAct()
        local nxt = A.after
        if nxt and S.sword then K.startQueued(nxt) end
    end
end

---------------------------------------------------------------------
-- 23. STAB: ONE HUGE SLASH. He raises the sword high behind his head and its flame grows into a giant
--     blade; one swing brings it down in front of the horse and cuts everything in its arc (livings and
--     things), a real Energy Saber going through each; the cut flies on as a giant crescent of fire that
--     cuts everything in its path. A living further away than STAB_RANGE is ridden at first.
---------------------------------------------------------------------
function K.startStab(R)
    S.act = { kind = "stab", R = R, t0 = S.t, phase = "raise", still = true, cut = {}, blade = 0, horse = "rear",
              rearK = 0, rearAngle = 17 }
    S.cd.stab = S.t + CONFIG.STAB_COOLDOWN + CONFIG.STAB_TIMES[1] + CONFIG.STAB_TIMES[2] + CONFIG.STAB_TIMES[3]
    if R and R.x then
        K.faceTo(R.x); S.face = S.wantFace or S.face
        if abs(R.x - S.A.x) > CONFIG.STAB_RANGE then S.act.phase, S.act.still = "chase", false end
    end
    S.act.t1 = S.t
end
function K.stabStep(A)
    local T, ARC = CONFIG.STAB_TIMES, CONFIG.STAB_ARC
    if A.R and (A.R.gone or A.R.eaten or not A.R.x) then A.R = nil end
    local q = S.t - A.t1
    if A.phase == "chase" then
        if not A.R then A.phase, A.t1, A.drive, A.still = "raise", S.t, nil, true; return end
        K.faceTo(A.R.x)
        A.drive = S.face * CONFIG.GALLOP_SPEED
        WANT.lean = 12
        K.wantHand(K.readyAt())
        WANT.sword = READY_ANG - 10
        if abs(A.R.x - S.A.x) <= CONFIG.STAB_RANGE * 0.75 or q >= CONFIG.STAB_CHASE then
            A.phase, A.t1, A.drive, A.still = "raise", S.t, nil, true
        end
        return
    end
    local sx, sy = K.up(CONFIG.SHOULDER[1], CONFIG.SHOULDER[2])
    if A.phase == "raise" then
        -- the sword goes up behind his head, the horse half rears, the flame blade grows out of the tip
        -- (quickly up, then it hangs there, far behind him, for one breath)
        if A.R then K.faceTo(A.R.x) end
        local e = 1 - (1 - clamp(q / T[1], 0, 1)) ^ 3
        local b = lerp(READY_ANG, ARC[1], e)
        WANT.sword = b
        local hx, hy = K.handFor(sx, sy, b, 1.0 + 0.15 * e)
        local rx, ry = K.readyAt()
        local e1 = min(1, e * 2)
        K.wantHand(lerp(rx, hx, e1), lerp(ry, hy, e1))
        WANT.lean = -24 * e
        WANT.flare = e
        A.rearK = 0.95 * e
        A.blade = e
        if not A.told then A.told = true; playCues(CONFIG.CUE_RAISE) end
        if q >= T[1] then
            A.phase, A.t1, A.lastB = "swing", S.t, nil
            playCues(CONFIG.CUE_GREAT)
        end
    elseif A.phase == "swing" then
        -- the swing: from behind his head, over, down in front, faster and faster, with the horse coming down under it
        local e = clamp(q / T[2], 0, 1)
        local b = lerp(ARC[1], ARC[2] - 6, e ^ 1.7)
        WANT.sword = b
        WANT.snap = true
        K.wantHand(K.handFor(sx, sy, b, 1.15))
        WANT.lean = lerp(-24, 32, e ^ 0.7)
        WANT.flare = 1
        A.rearK = 0.95 * (1 - e)
        A.blade = 1
        A.nowB = b + K.pitchNow()                                   -- (it cuts what the blade passes, as it passes it)
        K.greatCut(A)
        if e > 0.45 and not A.arced then A.arced = true; K.arcAt(sx, sy, 98, false, 4.9) end
        if q >= T[2] then
            -- it hits the ground: everything stops dead for a moment
            K.greatCut(A, true)
            A.phase, A.t1 = "follow", S.t + CONFIG.SWING_STOP[2]
            K.greatWave(A)
            playCues(CONFIG.CUE_SLAM)
            K.shake(CONFIG.SWING_SHAKE[2], 0.55)
            K.thump(1.5)
        end
    elseif A.phase == "follow" then
        local e = easeIO(q / T[3])
        local b = lerp(ARC[2] - 6, READY_ANG, e)
        WANT.sword = b
        local hx, hy = K.handFor(sx, sy, ARC[2] - 6, 1.15)
        local rx, ry = K.readyHand()
        K.wantHand(lerp(hx, rx or hx, e), lerp(hy, ry or hy, e))
        WANT.snap = q < 0
        WANT.lean = 32 * (1 - e)
        WANT.flare = 1 - e
        A.rearK = 0
        A.blade = 1 - e
        if q >= T[3] then K.endAct() end
    end
end
-- how far the flame blade reaches from the grip now (metres), and the way it points
function K.bladeReach()
    local G = S.G
    local dx, dy = G.tip[1] - G.grip[1], G.tip[2] - G.grip[2]
    local d = sqrt(dx * dx + dy * dy)
    if d < 1e-3 then return 0, S.face, 0 end
    local ux, uy = dx / d, dy / d
    local L = S.flameLen or 0
    return d + L, ux, uy
end
-- everything the flame blade swept through since the last tick: between its angle then and now, as far
-- as it reaches (each living and each thing once). final: the rest of the arc down to its end.
function K.greatCut(A, final)
    local G = S.G
    if not (G and G.swordB) then return end
    local bNow = A.nowB or G.swordB
    local bPrev = A.lastB or (CONFIG.STAB_ARC[1] + 8)
    if final then bNow = min(bNow, CONFIG.STAB_ARC[2]) end
    A.lastB = bNow
    local reach = K.bladeReach() + 0.35
    local px, py = G.grip[1], G.grip[2]
    local f = S.face
    local cx, cy = px + f * reach * 0.5, py
    local hits, n = bodiesIn(cx, cy, reach * 0.5 + 0.6, reach + 0.3, 8)
    local made = 0
    for k = 1, n do
        local h = hits[k]
        local rid = h.R.rid
        if not A.cut[rid] then
            local dx, dy = (h.x - px) * f, h.y - py
            local d = sqrt(dx * dx + dy * dy)
            local bp = math.deg(atan2(dx, -dy))
            if bp < -60 then bp = bp + 360 end
            -- (a body is as wide as this many degrees at this distance)
            local wide = math.deg(atan2(0.6, max(0.6, d)))
            if d <= reach + 0.3 and d > 0.25 and bp - wide <= bPrev + 5 and bp + wide >= bNow - 5 then
                A.cut[rid] = true
                K.greatHit(h.p, h.R, h.x, h.y, bp)
                made = made + 1
            end
        end
    end
    local objs, no = objsIn(cx, cy, reach * 0.5 + 0.6, reach + 0.3, 6)
    for k = 1, no do
        local O = objs[k]
        if not A.cut[O.rid] then
            local dx, dy = (O.x - px) * f, O.y - py
            local d = sqrt(dx * dx + dy * dy)
            local bp = math.deg(atan2(dx, -dy))
            if bp < -60 then bp = bp + 360 end
            if d <= reach + O.r and bp <= bPrev + 8 and bp >= bNow - 8 then
                A.cut[O.rid] = true
                local r = bp * D2R
                local mx, my = -f * cos(r), -sin(r)
                K.hurtObj(O, CONFIG.STAB_DAMAGE)
                K.ignite(O.core)
                K.pushObj(O, (mx * 0.5 + f * 0.5) * CONFIG.STAB_PUSH, my * 0.5 * CONFIG.STAB_PUSH + 3)
                K.bladeFire(CONFIG.BLADE_HIT, O.x - mx, O.y - my, O.x, O.y, true)
                K.sparkAt(O.x, O.y, 0.8)
                S.stabCuts = S.stabCuts + 1
                made = made + 1
            end
        end
    end
    if made > 0 then K.shake(0.14, 0.2) end
end
-- one living the great swing cuts (bp: where on the arc it was)
function K.greatHit(p, R, x, y, bp)
    local f = S.face
    local r = bp * D2R
    local mx, my = -f * cos(r), -sin(r)            -- the way the blade moves there
    local ox, oy = f * sin(r), -cos(r)             -- and out from his hand
    K.hurtBody(R, CONFIG.STAB_DAMAGE)
    K.ignite(p)
    pushBody(R, (mx * 0.5 + ox * 0.5) * CONFIG.STAB_PUSH, (my * 0.5 + oy * 0.5) * CONFIG.STAB_PUSH + 3)
    K.bladeFire(CONFIG.BLADE_HIT, x - mx, y - my, x, y, true)
    K.bleed(x, y, 4, (mx >= 0) and 1 or -1, 1.4)
    K.sparkAt(x, y, 1.4)
    K.untrance(R.rid)
    S.stabCuts = S.stabCuts + 1
    playCues(CONFIG.CUE_BURN)
    if S.t - (S.greatLogT or -9) > 0.5 then S.greatLogT = S.t; log("[Horsemen] stab: the great slash cuts through a living") end
end
-- the cut flies on: a giant crescent of fire along the ground
function K.greatWave(A)
    if seqLen(S.pool.wave) == 0 then
        local W = S.waves
        if seqLen(W) > 0 then give(W[1].c); removeAt(W, 1) end
    end
    local c = take("wave")
    S.stabs = S.stabs + 1
    if not c then log("[Horsemen] stab: the great slash (no crescent: no picture free)"); return end
    local s0 = CONFIG.STAB_WAVE_SIZE[1]
    local x0 = S.A.x + S.face * 2.4
    S.waves[seqLen(S.waves) + 1] = { c = c, x = x0, y = S.A.y + s0 * 0.42, ux = S.face, uy = 0, t0 = S.t,
        life = CONFIG.STAB_WAVE_RANGE / CONFIG.STAB_WAVE_SPEED, hit = {}, tilt = 0, fireT = 0, dustT = 0,
        big = true, ground = S.A.y, s0 = s0, s1 = CONFIG.STAB_WAVE_SIZE[2], speed = CONFIG.STAB_WAVE_SPEED,
        dmg = CONFIG.STAB_WAVE_DAMAGE, push = CONFIG.STAB_PUSH }
    K.dustAt(x0, S.A.y, 2, 1.8)
    K.ringAt(x0, S.A.y + 1.2, 2.2, 0.4, COL_GOLD, 3)
    log("[Horsemen] stab: the great slash - its crescent flies on")
end

---------------------------------------------------------------------
-- 23b. THE FLAME BLADE: in the big swings the fire picture grows out of the sword's tip, as long as the
--      action says, never into the ground (it stops where it meets the floor: dust and sparks there)
---------------------------------------------------------------------
function K.flameBladeDraw()
    local A, G = S.act, S.G
    local k, len = 0, 0
    if A and G and S.sword and S.swordInHand then
        if A.kind == "stab" and A.phase ~= "chase" then k, len = A.blade or 0, CONFIG.FLAME_BLADE[2]
        elseif A.kind == "flames" then k, len = A.blade or 0, CONFIG.FLAME_BLADE[1]
        elseif A.kind == "chain" then k, len = A.blade or 0, CONFIG.FLAME_BLADE[1] * 0.65 end
    end
    if k < 0.03 then
        S.flameLen = 0
        if S.gashC then give(S.gashC); S.gashC = nil end
        return
    end
    if not S.gashC then S.gashC = take("gash") end
    local c = S.gashC
    if not c then return end
    local dx, dy = G.tip[1] - G.grip[1], G.tip[2] - G.grip[2]
    local d = sqrt(dx * dx + dy * dy)
    if d < 1e-3 then return end
    local ux, uy = dx / d, dy / d
    local L = len * k * (1 + 0.07 * sin(S.t * 37) + 0.04 * sin(S.t * 61))
    -- not into the ground
    local fy = S.A.y + 0.04
    local tx, ty = G.tip[1], G.tip[2]
    if uy < -0.02 and ty + uy * L < fy then
        L = max(0, (ty - fy) / -uy)
        local gx = tx + ux * L
        if S.t - (S.bladeDustT or -9) > 0.09 then
            S.bladeDustT = S.t
            K.dustAt(gx, S.A.y, 1, 0.9)
            K.sparkAt(gx, S.A.y + 0.1, 0.7)
        end
    end
    S.flameLen = L
    if L < 0.06 then sprHide(c); return end
    local W = L * CONFIG.FLAME_BLADE_WIDTH * (1 + 0.08 * sin(S.t * 23))
    -- the picture's wide end sits on the sword's tip, its point outward
    sprDraw(c, tx + ux * L * 0.5, ty + uy * L * 0.5, math.deg(atan2(uy, ux)) - 90, W, L)
    sprColor(c, 1, 1, 1, min(1, 0.35 + k))
end

---------------------------------------------------------------------
-- 23b. FIRE BEHIND THE SWORD, FIRE FROM THE HORSE'S EYE.
--     Two pictures of flames along the back of the blade lick in turn: each grows and slides toward the tip, then
--     fades while the other takes over. The faster the air passes the blade (a swing, a gallop) the longer they are,
--     and they always stream off the side the air blows to: behind the blade. A fast swing also leaves a few loose
--     flames in the air behind it. One picture of fire sits on the horse's eye and streams back as it runs.
---------------------------------------------------------------------
do
    local KIND = { "swfire1", "swfire2" }
    local F = { sw = {}, p = { 9, 9 }, r = { 1, 1 }, k = {}, d = {}, q = 0, side = 1, nextT = 0 }
    local AT, EA = CONFIG.SWORD_FIRE_AT, CONFIG.EYE_FIRE_AT
    local EPX = CONFIG.TEX.fire_eye
    function K.trailFire()
        local G, H = S.G, S.H
        if not (G and H) then return end
        local t, dt = S.t, S.dt
        local vx = S.walker and S.walker.vx or 0
        local w = clamp(abs(vx) / CONFIG.GALLOP_SPEED, 0, 1)
        local live = 1 - H.deadK
        -- the eye
        local e = F.eye
        if not e then e = take("eyefire"); F.eye = e end
        if e then
            local np = CONFIG.NECK_POS
            local ex, ey = K.rotAbout(CONFIG.EYE[1], CONFIG.EYE[2], np[1], np[2], H.neck)
            local X, Y = K.HW(ex, ey)
            if S.frame % 2 == 0 or not F.eL then
                local hot = 1 + 0.35 * (S.flareK or 0)
                F.eL = lerp(CONFIG.EYE_FIRE[1], CONFIG.EYE_FIRE[2], w) * (1 + 0.15 * sin(t * 17.3) + 0.09 * sin(t * 29.7)) * hot
                F.eH = lerp(CONFIG.EYE_FIRE_HIGH[1], CONFIG.EYE_FIRE_HIGH[2], w) * (1 + 0.2 * sin(t * 21.1 + 1)) * hot
                F.eA = -lerp(CONFIG.EYE_FIRE_RISE[1], CONFIG.EYE_FIRE_RISE[2], w) - 5 * sin(t * 6.7)
            end
            K.putW(e, "eyefire", EA[1], EA[2], X, Y, F.eA, F.eL / (EPX[1] * K.PXM), F.eH / (EPX[2] * K.PXM))
            sprColor(e, 1, 1, 1, floor(live * 8 + 0.5) / 8)
            sprShow(e)
        end
        -- the sword
        local on = S.swordInHand and live > 0.3
        for i = 1, 2 do if not F.sw[i] then F.sw[i] = take(KIND[i]) end end
        if not on then
            for i = 1, 2 do if F.sw[i] then sprHide(F.sw[i]) end end
            F.b = nil
            return
        end
        local gx, gy = K.toLocal(G.grip[1], G.grip[2])
        local ang = G.swordB - K.pitchNow()                         -- (as the drawing has it: 0 = down, 90 = ahead, 180 = up)
        local b = ang * D2R
        local turn = F.b and clamp(((ang - F.b + 180) % 360 - 180) / dt, -1800, 1800) or 0
        F.b = ang
        -- how fast the air passes the blade toward its back (+) or its front (-): the ride, the rising heat, the swing
        local q = -vx * S.face * cos(b) + 1.2 * sin(b) - turn * D2R * CONFIG.SWORD_LEN * 0.6
        F.q = F.q + (q - F.q) * perTick((abs(q) > abs(F.q)) and 0.5 or 0.16, dt)
        if F.q * F.side < -0.25 then F.side = -F.side end
        local fast = clamp((abs(F.q) - 1) / 11, 0, 1)
        local len = lerp(CONFIG.SWORD_FIRE[1], CONFIG.SWORD_FIRE[2], fast) * (1 + 0.25 * (S.flareK or 0))
        local ky = CONFIG.SWORD_LEN / (K.BN.sword.len * K.PXM)
        local blade = CONFIG.SWORD_GUARD - K.BN.sword.b[2]                              -- guard to tip, in the sword's picture
        local guard = K.BN.sword.a[2] - CONFIG.SWORD_GUARD
        local kf = ky * blade / (AT[3] - AT[2])
        for i = 1, 2 do
            local c = F.sw[i]
            if c then
                if (S.frame + i) % 2 == 0 or not F.k[i] or F.k[i] * F.side < 0 then
                    local p = t * lerp(1.8, 3.2, fast) + 0.5 * i
                    p = p - floor(p)
                    if p < F.p[i] then F.r[i] = rand(0.85, 1.2) end                     -- (each lick is a little different)
                    F.p[i] = p
                    F.d[i] = (guard + lerp(-9, 3, p)) * ky
                    F.k[i] = F.side * ky * len * lerp(0.7, 1.15, p) * F.r[i]
                    local hot = sqrt(max(0, sin(pi * p)))
                    sprColor(c, 1, 0.5 + 0.5 * hot, 0.2 + 0.8 * hot, live * hot)      -- (it cools to red as it fades)
                end
                local d = F.d[i]
                K.put(c, KIND[i], AT[1], AT[3], gx + sin(b) * d, gy - cos(b) * d, ang - K.BN.sword.rest, F.k[i], kf)
                sprShow(c)
            end
        end
        -- a fast swing leaves fire in the air behind it
        if abs(turn) > 260 and t >= F.nextT and not over() then
            F.nextT = t + 0.05
            if seqLen(S.pool.fire) == 0 and seqLen(S.pool.fire2) == 0 then K.recycleOldest(S.fire) end
            local k = rand(0.5, 1)
            K.flame(lerp(G.grip[1], G.tip[1], k), lerp(G.grip[2], G.tip[2], k), 0.42, vx * 0.2, CONFIG.FIRE_RISE * 0.4, -cos(b) * S.face * F.side * -2)
        end
    end
end

---------------------------------------------------------------------
-- 23e. THE LIGHT OF HIS HEAD, two things together: a soft warm glow round the flame (a picture just behind it, so it
--      shows on every map), and the game's own lamp, hidden and carried in the flame: a real light on what is near him,
--      seen best in the dark. Both tremble like a fire; the glow flares up with the flame and dies down when he falls,
--      and the lamp goes out then, until he rises again.
---------------------------------------------------------------------
do
    local L = { careT = 0 }
    function K.headLight()
        local G, H = S.G, S.H
        if not (G and H) then return end
        local t, live = S.t, 1 - H.deadK
        local x, y = G.flameMid[1], G.flameMid[2]
        if not (fin(x) and fin(y)) then return end
        -- the glow
        if CONFIG.HEAD_GLOW > 0 then
            if not L.c then L.c = take("halo") end
            if L.c then
                if S.frame % 2 == 0 or not L.d then
                    L.d = CONFIG.HEAD_GLOW_SIZE * (0.4 + 0.6 * live) * (1 + 0.05 * sin(t * 9.7) + 0.035 * sin(t * 23.3) + 0.3 * (S.flareK or 0))
                end
                local q, HR = floor((S.redK or 0) * 5 + 0.5) / 5, CONFIG.HURT_RED_FIRE      -- (red when he is hurt, like the flame)
                sprColor(L.c, lerp(1, HR[1], q), lerp(1, HR[2], q), lerp(1, HR[3], q), CONFIG.HEAD_GLOW * (0.3 + 0.7 * live))
                sprDraw(L.c, x, y, 0, L.d, L.d)
            end
        end
        -- the lamp
        local id = devId(CONFIG.LAMP_INPUT)
        if id then
            local on = CONFIG.HEAD_LIGHT > 0 and live > 0.35
            if L.on ~= on or t >= L.careT then              -- (looked after every 2 s, in case somebody switched it)
                L.on, L.careT = on, t + 2
                mact(id, on)
            end
            if on then
                local j = CONFIG.HEAD_LIGHT_SHAKE
                call(ent(id), "setPosition", x + j * sin(t * 13.7), y + j * sin(t * 19.1 + 1))
            end
        end
    end
end

---------------------------------------------------------------------
-- 23c. THE COAT OF FIRE of the sun form: flames stream off ALL of the burning horse, up and back. Two pictures on its body
--      and two on its neck and head lick in turn: each grows outward, slides up and back and fades while the other takes
--      over, so the fire never stands still and never stops. One on its tail and one on each leg flicker, and go with every
--      step. The faster it runs, the quicker they lick and the further back they stream.
---------------------------------------------------------------------
do
    local AT = CONFIG.COAT_AT
    local LICK = { { k = "coatB1", p = 0 }, { k = "coatB2", p = 0.5 }, { k = "coatN1", p = 0.25, neck = true }, { k = "coatN2", p = 0.75, neck = true } }
    local FLICK = { { k = "coatL", leg = 1 }, { k = "coatL", leg = 2 }, { k = "coatF", leg = 3 }, { k = "coatF", leg = 4 }, { k = "coatT" } }
    local on, clock = false, 0
    local function tint(c, r, g, b, a)
        local q, HR = S.redK or 0, CONFIG.HURT_RED_FIRE                 -- (red when he is hurt, like the rest of him)
        sprColor(c, lerp(r, HR[1], q), lerp(g, HR[2], q), lerp(b, HR[3], q), a)
    end
    function K.coatDraw()
        local N, H, G = S.sun, S.H, S.G
        if not (H and G) then return end
        local a = N.a * clamp((N.k - 0.2) / 0.6, 0, 1) * CONFIG.COAT_STRENGTH * (1 - 0.4 * (N.on and N.low or 0)) * (1 - H.deadK)
        if a <= 0.03 then
            if on then
                on = false
                for i = 1, 4 do if LICK[i].c then sprHide(LICK[i].c) end end
                for i = 1, 5 do if FLICK[i].c then sprHide(FLICK[i].c) end end
            end
            return
        end
        on = true
        local t = S.t
        local w = clamp(abs(S.walker and S.walker.vx or 0) / CONFIG.GALLOP_SPEED, 0, 1)
        local LK, GR, SL, FC = CONFIG.COAT_LICKS, CONFIG.COAT_GROW, CONFIG.COAT_SLIDE, CONFIG.COAT_FAR
        clock = clock + S.dt * lerp(LK[1], LK[2], w) * 0.5
        local bp, np = CONFIG.BODY_POS, CONFIG.NECK_POS
        for i = 1, 4 do
            local d = LICK[i]
            if not d.c then d.c = take(d.k) end
            local c = d.c
            if c then
                local p = frac(clock + d.p)
                local grow = lerp(GR[1], GR[2], p)
                local back, rise = lerp(SL[1], SL[3], w) * p, SL[2] * p
                local at, J = AT[d.k], d.neck and np or bp
                if not d.g or (S.frame + i) % 3 == 0 then d.g = grow end                -- (its size in small steps: it saves the game work)
                put(c, d.k, at[1], at[2], J[1] - back, J[2] + rise, d.neck and H.neck or 0, d.g * (1 + 0.12 * w), d.g)
                if (S.frame + i) % 2 == 0 or c.vis ~= true or (S.redK or 0) > 0 then
                    tint(c, 1, 1 - 0.22 * p, 1 - 0.30 * p, a * sqrt(max(0, sin(pi * p))))
                end
                sprShow(c)
            end
        end
        for i = 1, 5 do
            local d = FLICK[i]
            if not d.c then d.c = take(d.k) end
            local c = d.c
            if c then
                if (S.frame + i) % 3 == 0 or not d.kx then
                    d.kx = 1 + 0.09 * sin(t * 15.7 + i * 1.9) + 0.06 * sin(t * 27.1 + i) + 0.12 * w
                    d.ky = 1 + 0.15 * sin(t * 12.3 + i * 2.3) + 0.05 * sin(t * 31 + i)
                end
                local at = AT[d.k]
                if d.leg then
                    local Lw = H.lowAt[d.leg]
                    if Lw then put(c, d.k, at[1], at[2], Lw[1], Lw[2], Lw[3], d.kx, d.ky) end
                else K.putW(c, d.k, at[1], at[2], G.rump[1], G.rump[2], H.tailA or 0, d.kx, d.ky) end
                if d.k == "coatF" then tint(c, FC[1], FC[2], FC[3], a) else tint(c, 1, 0.97, 0.94, a) end
                sprShow(c)
            end
        end
    end
end

---------------------------------------------------------------------
-- 23d. THE SOUND OF FIRE. He burns all the time: a crackle now and then as he stands there, more with the sword in his hand;
--      in the sun form a steady roar and quick crackling. Only on synthesizers that have nothing else to play.
---------------------------------------------------------------------
do
    local nextT = 0
    function K.fireSound()
        if not CONFIG.SOUND_ON then return end
        local N, C = S.sun, CONFIG.CRACKLES
        local m = S.down and C.down or N.k > 0.5 and C.sun or S.sword and C.sword or C.idle
        if S.t >= nextT then
            nextT = S.t + rand(m[1], m[2])
            local v, L = nextVoice(true), CONFIG.CRACKLE_CUES
            if v then playCue(v, L[math.random(1, max(1, seqLen(L)))], m[3]) end
        elseif nextT > S.t + m[2] then nextT = S.t + rand(m[1], m[2]) end           -- (it has just caught fire: at once)
        -- the steady fire
        local V = N.voice and VOICES[N.voice]
        local mine = V ~= nil and V.steady and V.cue ~= nil
        if N.on and not S.down then
            if not mine and S.t >= (N.voiceT or 0) then
                N.voiceT = S.t + 0.7
                local v = nextVoice(true)
                if v then playCue(v, "burning"); VOICES[v].steady = true; N.voice = v end
            end
        elseif mine then
            V.ck = max(V.ck, V.cue[10] + V.cue[11])                                 -- (it dies down)
            V.steady, N.voice = false, nil
        end
    end
end
