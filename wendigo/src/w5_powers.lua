---------------------------------------------------------------------
-- 11. ITS LIFE: damage comes from its colliders. At 0 health it falls down; after DOWN_TIME it
--     gets back up. A limb collider that takes LIMB_BREAK damage breaks that limb.
---------------------------------------------------------------------
local LIMBS = { thighF = true, thighB = true, shinF = true, shinB = true, uarmF = true, uarmB = true, foreF = true, foreB = true }
function K.hurtSelf(dmg, x, y, k)
    if S.form ~= "wendigo" or S.down then return end
    dmg = dmg * CONFIG.DAMAGE_TAKEN
    if dmg <= 0 then return end
    S.hp = max(0, S.hp - dmg)
    S.taken = S.taken + dmg
    S.hurtT, S.lastHurtT = S.t, S.t
    K.bleed(x, y, clamp(floor(dmg / 12) + 1, 1, 5))
    if dmg >= CONFIG.STAGGER_DMG then S.flinchT = S.t end
    if S.t - (S.hurtSndT or -9) > 0.45 then S.hurtSndT = S.t; playCues(CONFIG.CUE_HURT) end
    if k and LIMBS[k] and not S.broken[k] then
        S.limbDmg[k] = (S.limbDmg[k] or 0) + dmg
        if S.limbDmg[k] >= CONFIG.LIMB_BREAK then K.breakLimb(k, x, y) end
    end
    if S.t - (S.hurtLogT or -9) > 1 then
        S.hurtLogT = S.t
        log(string.format("[Wendigo] hurt in the %s: -%d (health %d/%d)", tostring(k), floor(dmg + 0.5), floor(S.hp + 0.5), CONFIG.HEALTH))
    end
    if S.hp <= 0 then K.goDown() end
end
function K.breakLimb(k, x, y)
    S.broken[k] = S.t
    S.breaks = S.breaks + 1
    -- a broken upper limb takes the lower piece with it
    if k == "thighF" or k == "thighB" then S.broken["shin" .. string.sub(k, -1)] = nil end
    if k == "uarmF" or k == "uarmB" then S.broken["fore" .. string.sub(k, -1)] = nil end
    playCues(CONFIG.CUE_BREAK)
    K.bleed(x, y, 4)
    K.shake(0.05, 0.15)
    -- an arm that breaks lets go of whatever it held
    if (k == "uarmF" or k == "foreF" or k == "uarmB" or k == "foreB") and S.act and S.act.kind == "rip" then K.ripDone(S.act, false, true) end
    log("[Wendigo] its " .. k .. " breaks: the bone shows")
end
function K.setLimbs(quiet)
    local any = false
    for k in pairs(S.broken) do any = true; S.broken[k] = nil end
    S.limbDmg = {}
    if any and not quiet then playCues(CONFIG.CUE_SET); log("[Wendigo] its bones snap back into place") end
end
function K.legsBroken()
    local n = 0
    for _, s in ipairs({ "F", "B" }) do if S.broken["thigh" .. s] or S.broken["shin" .. s] then n = n + 1 end end
    return n
end
function K.armOk(side) return not (S.broken["uarm" .. side] or S.broken["fore" .. side]) end
function K.goDown()
    if S.down then return end
    S.down, S.downT = true, S.t
    if S.act and S.act.kind == "rip" then K.ripDone(S.act, false, true) end
    S.act, S.meal, S.mealHold = nil, nil, nil
    S.reach.F, S.reach.B = nil, nil
    S.jawWant = 0
    playCues(CONFIG.CUE_DOWN)
    K.shake(0.08, 0.3)
    log("[Wendigo] its health is gone: it falls (it will get back up in " .. CONFIG.DOWN_TIME .. " s)")
end
function K.healthStep()
    -- colliders: half of them are read each tick
    local half = S.frame % 2
    for i = 1, seqLen(CONFIG.HITBOX) do
        local H = S.hb[i]
        if H and (i % 2 == half) and isValid(H.e) then
            local lost = K.blockHp(H.e, H.hp)
            if lost > 0 then K.hurtSelf(lost, H.x, H.y, H.k) end
        end
    end
    -- falling over and getting back up
    local want = 0
    if S.down then
        want = 88
        if S.t - S.downT >= CONFIG.DOWN_TIME then
            S.down = false
            S.hp = CONFIG.HEALTH * CONFIG.REVIVE_HP
            S.revives = S.revives + 1
            K.setLimbs(false)
            S.roarT = S.t; S.act = { kind = "roar", t0 = S.t + 0.5 }
            log("[Wendigo] it gets back up (health " .. floor(S.hp) .. ")")
        end
    elseif K.legsBroken() >= 2 then want = 58
    end
    S.crawl = (not S.down) and K.legsBroken() >= 2
    local k = perTick(S.down and 0.12 or 0.08, S.dt)
    local was = S.tilt
    S.tilt = S.tilt + (want - S.tilt) * k
    if abs(S.tilt - want) < 0.3 then S.tilt = want end
    S.lie = sin(S.tilt * D2R) * 42
    if was < 70 and S.tilt >= 70 and S.A.x then K.dustAt(S.A.x + S.fs * 1.2, S.A.y, 4, 1.2); playCues({ "thud" }) end
    -- healing: slowly when left alone, broken limbs set themselves after a while
    if not S.down and S.hp < CONFIG.HEALTH and S.t - S.lastHurtT > 3 then S.hp = min(CONFIG.HEALTH, S.hp + CONFIG.REGEN * S.dt) end
    for kk, t0 in pairs(S.broken) do
        if S.t - t0 >= CONFIG.LIMB_HEAL then S.broken[kk] = nil; S.limbDmg[kk] = 0; playCues(CONFIG.CUE_SET); log("[Wendigo] its " .. kk .. " snaps back into place") end
    end
end

---------------------------------------------------------------------
-- 12. MOVING: the walker gets the speed; the walk cycle follows the ground it covers
---------------------------------------------------------------------
function K.moveStep()
    local Wk = S.walker
    S.legsOk = K.legsBroken() == 0
    local want = S.wantVx or 0
    if S.down or (S.act and S.act.still) then want = 0 end
    local legs = K.legsBroken()
    if legs == 1 then want = want * CONFIG.LIMP elseif legs >= 2 then want = want * 0.3 end
    K.walkerDrive(want)
    -- facing: turns toward where it wants to go (squeezing through edge-on for a moment)
    if S.wantFace and S.wantFace ~= S.face and S.t - S.turnT > 0.35 and not S.down then S.face, S.turnT = S.wantFace, S.t end
    local rate = S.dt * 2 / CONFIG.TURN_TIME
    if S.fs < S.face then S.fs = min(S.face, S.fs + rate) elseif S.fs > S.face then S.fs = max(S.face, S.fs - rate) end
    -- the walk cycle: how far it went this tick (forward = the way it faces)
    local x = S.A.x
    if x and S.lastAX then
        local d = (x - S.lastAX) * S.face / (CONFIG.PX * S.grow)
        if abs(d) < 60 then
            local stride = lerp(CONFIG.STRIDE[1], CONFIG.STRIDE[2], S.run)
            S.phase = S.phase + d / stride
        end
    end
    S.lastAX = x
    local v = abs(Wk and Wk.vx or 0)
    S.amp = S.amp + (clamp(v / CONFIG.WALK_SPEED, 0, 1) - S.amp) * perTick(0.15, S.dt)
    S.run = S.run + (clamp((v - CONFIG.WALK_SPEED) / (CONFIG.RUN_SPEED - CONFIG.WALK_SPEED), 0, 1) - S.run) * perTick(0.12, S.dt)
end

---------------------------------------------------------------------
-- 13. SLASH: wind-up over its head, a fast swipe forward and down that cuts and throws
---------------------------------------------------------------------
function K.startSlash(side)
    S.act = { kind = "slash", side = side, t0 = S.t, hit = false }
    S.cd.slash = S.t + CONFIG.SLASH_COOLDOWN + CONFIG.SLASH_TIMES[1] + CONFIG.SLASH_TIMES[2] + CONFIG.SLASH_TIMES[3]
    S.lastArm = side
    playCues(CONFIG.CUE_GROWL)
end
function K.slashStep(A)
    local T = CONFIG.SLASH_TIMES
    local k = S.t - A.t0
    local P = S.P
    local sh = P and P["shoulder" .. A.side]
    if not sh then S.act = nil; return end
    local r = (L_UA + L_FA) * 0.92
    local ang
    if k < T[1] then
        local q = easeIO(k / T[1])
        ang = lerp(-60, 115, q)
        S.leanAdd = -6 * q
        S.jawWant = 0.4
    elseif k < T[1] + T[2] then
        local q = (k - T[1]) / T[2]
        ang = lerp(115, -55, q * q)
        S.leanAdd = lerp(-6, 16, q)
        S.wantVx = S.face * CONFIG.SLASH_DASH
        S.jawWant = 1
        if not A.hit and q > 0.45 then A.hit = true; K.slashHit(A.side) end
    elseif k < T[1] + T[2] + T[3] then
        local q = easeIO((k - T[1] - T[2]) / T[3])
        ang = lerp(-55, -60, q)
        S.leanAdd = lerp(16, 0, q)
        S.jawWant = 0.3 * (1 - q)
    else
        S.act, S.reach[A.side], S.leanAdd, S.jawWant = nil, nil, 0, 0
        return
    end
    local rr = ang * D2R
    S.reach[A.side] = { x = sh[1] + cos(rr) * r, y = sh[2] + sin(rr) * r, wrist = -10 }
end
function K.slashHit(side)
    S.swipes = S.swipes + 1
    playCues(CONFIG.CUE_SLASH)
    local B = CONFIG.SLASH_BOX
    local cx, cy = W(95, 150)
    local hits, n = partsIn(cx, cy, B[1], B[2], CONFIG.SLASH_PARTS)
    K.slashFx(cx, cy, S.face * -35, CONFIG.SLASH_FX_SIZE)
    if n > 0 then
        playCues(CONFIG.CUE_HIT)
        local done = {}
        for i = 1, n do
            local h = hits[i]
            hurt(h.p, CONFIG.SLASH_DAMAGE)
            push(h.p, S.face * CONFIG.SLASH_PUSH, 2.5)
            K.bleed(h.x, h.y, 2, S.face)
            done[h.R] = true
        end
        for R in pairs(done) do pushBody(R, S.face * CONFIG.SLASH_PUSH * 0.5, 2) end
        K.shake(0.04, 0.12)
    end
end

---------------------------------------------------------------------
-- 14. RIP IN HALF: one hand grabs the chest, the other the hips; it pulls them apart until the
--     game breaks the living's body there. Then the upper half stays in its claws to be eaten.
---------------------------------------------------------------------
local UPPER = { "Head", "UpperBody", "ArmF", "ArmB", "HandF", "HandB" }
local LOWER = { "LowerBody", "LegF", "LegB", "LowerLegF", "LowerLegB", "FootF", "FootB" }
function K.halves(R)
    local by = {}
    for i = 1, min(seqLen(R.parts), CONFIG.MAX_PARTS) do
        local p = R.parts[i]
        local nm = tostring(call(p, "getName") or "")
        if nm ~= "" and not by[nm] then by[nm] = p end
    end
    local up, lo = {}, {}
    for _, n in ipairs(UPPER) do if by[n] then up[seqLen(up) + 1] = by[n] end end
    for _, n in ipairs(LOWER) do if by[n] then lo[seqLen(lo) + 1] = by[n] end end
    if seqLen(up) == 0 or seqLen(lo) == 0 then
        -- not shaped like a melon: split its parts by height
        up, lo = {}, {}
        local _, cy = partPos(R.core)
        for i = 1, min(seqLen(R.parts), 8) do
            local p = R.parts[i]
            local _, y = partPos(p)
            if y and cy then if y >= cy then up[seqLen(up) + 1] = p else lo[seqLen(lo) + 1] = p end end
        end
    end
    return up, lo, by
end
function K.startRip(R)
    local up, lo, by = K.halves(R)
    if seqLen(up) == 0 or seqLen(lo) == 0 then return false end
    -- the two parts it pulls apart: the chest and the hips (the joint between them is what tears)
    local a = by.UpperBody or up[1]
    local b = by.LowerBody or lo[1]
    local ax, ay = partPos(a); local bx, by2 = partPos(b)
    if not (ax and bx) then return false end
    local rest = min(sqrt((ax - bx) ^ 2 + (ay - by2) ^ 2), 0.35)
    S.act = { kind = "rip", R = R, up = up, lo = lo, a = a, b = b, t0 = S.t, q = 0, rest = rest, far = 0, still = true }
    S.cd.rip = S.t + CONFIG.RIP_COOLDOWN
    K.requestCopy(R)
    playCues(CONFIG.CUE_TEAR)
    log("[Wendigo] it grabs a living and starts to pull it apart")
    return true
end
function K.pullTo(list, tx, ty, gain)
    for i = 1, seqLen(list) do
        local p = list[i]
        local x, y = partPos(p)
        if x then setVel(p, clamp((tx - x) * gain, -16, 16), clamp((ty - y) * gain, -16, 16)) end
    end
end
function K.ripStep(A)
    local k = S.t - A.t0
    local g = CONFIG.RIP_GRAB_TIME
    local q = clamp((k - g) / CONFIG.RIP_TIME, 0, 1)
    A.q = q
    -- where the two hands hold (local pixels), drawn apart as it pulls; the body leans back with it
    local ux, uy = 118, 225 + 85 * q
    local lx, ly = 112, 135 - 60 * q
    local reachQ = easeIO(k / g)
    S.leanAdd = -10 * q
    S.headAdd = 10 * q
    S.jawWant = 0.3 + 0.7 * q
    S.reach.F = { x = lerp(S.P.wristF[1], ux, reachQ), y = lerp(S.P.wristF[2], uy, reachQ), wrist = 40 }
    S.reach.B = { x = lerp(S.P.wristB[1], lx, reachQ), y = lerp(S.P.wristB[2], ly, reachQ), wrist = 40 }
    local UX, UY = W(ux, uy)
    local LX, LY = W(lx, ly)
    K.pullTo(A.up, UX, UY, 10)
    K.pullTo(A.lo, LX, LY, 10)
    if k > g then
        if S.frame % 3 == 0 then hurt(A.a, CONFIG.RIP_DPS * 0.1); hurt(A.b, CONFIG.RIP_DPS * 0.1) end
        if S.frame % 6 == 0 then
            local mx, my = partPos(A.a)
            if mx then K.bleed(mx, my - 0.15, 1, S.face) end
        end
        local ax, ay = partPos(A.a); local bx, by = partPos(A.b)
        local torn = false
        if not (ax and bx) or not isValid(A.a) or not isValid(A.b) then torn = true
        elseif sqrt((ax - bx) ^ 2 + (ay - by) ^ 2) > A.rest + CONFIG.RIP_TORN then
            A.far = A.far + 1; torn = A.far >= 2
        end
        if torn or q >= 1 then K.ripDone(A, torn) end
    end
end
function K.ripDone(A, torn, dropped)
    local R = A.R
    S.act, S.leanAdd, S.headAdd = nil, 0, 0
    S.reach.B = nil
    if dropped then S.reach.F = nil; S.jawWant = 0; return end
    if not torn then hurt(A.a, 200); hurt(A.b, 200) end
    R.ripped, R.dead = true, true
    S.rips = S.rips + 1
    local mx, my = partPos(A.a)
    if mx then K.bleed(mx, my - 0.2, 6, nil, 1) end
    for i = 1, seqLen(A.lo) do push(A.lo[i], S.face * 3, -3) end
    playCues(CONFIG.CUE_RIPPED)
    K.shake(0.1, 0.35)
    log("[Wendigo] it rips the living in half" .. (torn and "" or " (its body held together, so it was crushed in the middle)"))
    S.meal, S.mealHold = R, A.up
end

---------------------------------------------------------------------
-- 15. EATING: holds the kill up, opens its jaw and bites it apart piece by piece (each piece heals it)
---------------------------------------------------------------------
function K.startEat(R)
    local _, _, by = K.halves(R)
    local list = {}
    for _, n in ipairs({ "Head", "UpperBody", "MiddleBody", "ArmF", "ArmB", "HandF", "HandB" }) do
        local p = by[n]
        if p and isValid(p) and seqLen(list) < CONFIG.EAT_PARTS then list[seqLen(list) + 1] = p end
    end
    if seqLen(list) == 0 then
        for i = 1, min(seqLen(R.parts), CONFIG.EAT_PARTS) do if isValid(R.parts[i]) then list[seqLen(list) + 1] = R.parts[i] end end
    end
    if seqLen(list) == 0 then S.meal = nil; return false end
    S.act = { kind = "eat", R = R, list = list, i = 1, chew = 0, t0 = S.t, farT = 0, still = true }
    log("[Wendigo] it opens its jaw to eat")
    return true
end
function K.eatStep(A)
    local p = A.list[A.i]
    S.headAdd, S.leanAdd = -12, 6
    if not p or not isValid(p) then
        A.i, A.chew, A.t0 = A.i + 1, 0, S.t
        if A.i > seqLen(A.list) then K.eatDone(A) end
        return
    end
    local mx, my = S.mouthX, S.mouthY
    if not mx then K.eatDone(A); return end
    -- the front hand brings the piece up to its mouth
    local lx, ly = toLocal(mx, my)
    S.reach.F = { x = lx + 18, y = ly - 30, wrist = 30 }
    S.reach.B = nil
    local x, y = partPos(p)
    if not x then return end
    setVel(p, clamp((mx - x) * 12, -16, 16), clamp((my - y) * 12, -16, 16))
    if S.mealHold then
        local hx, hy = W(lx + 30, ly - 70)
        K.pullTo(S.mealHold, hx, hy, 6)
    end
    local d = sqrt((mx - x) ^ 2 + (my - y) ^ 2)
    if d > 1.8 then
        A.farT = A.farT + S.dt
        if A.farT > 1.2 then K.eatDone(A) end
        return
    end
    local k = (S.t - A.t0) / CONFIG.CHEW_TIME
    S.jawWant = (k % 1 < 0.55) and 1 or 0
    if k >= A.chew + 0.55 and A.chew < CONFIG.CHEWS and d < 0.8 then
        A.chew = A.chew + 1
        hurt(p, 25)
        playCues(CONFIG.CUE_CHEW)
        K.bleed(mx, my, 2, S.face)
        if A.chew >= CONFIG.CHEWS then
            BUD.n = BUD.n + 1; pcall(p.delete, p)
            S.eaten = S.eaten + 1
            S.hp = min(CONFIG.HEALTH, S.hp + CONFIG.EAT_HEAL)
            log("[Wendigo] it eats a piece (" .. S.eaten .. " so far) and heals to " .. floor(S.hp))
            A.i, A.chew, A.t0 = A.i + 1, 0, S.t
            if A.i > seqLen(A.list) then K.eatDone(A) end
        end
    end
end
function K.eatDone(A)
    S.act, S.meal, S.mealHold = nil, nil, nil
    S.jawWant, S.headAdd, S.leanAdd = 0, 0, 0
    S.reach.F, S.reach.B = nil, nil
    A.R.eatenDone = true
    if not S.auto and S.copy and K.copyOk() then log("[Wendigo] it has its kill's shape: press SHIFT to take it") end
    if S.auto and CONFIG.SHAPESHIFT and S.copy and S.copy.from == A.R.rid and K.copyOk() then
        S.act = { kind = "shift", t0 = S.t, still = true }
        playCues(CONFIG.CUE_SHIFT)
        log("[Wendigo] it starts to change shape")
    end
end

---------------------------------------------------------------------
-- 16. SHAPESHIFTING: a copy of the living it grabbed is made (and kept far above the map). After
--     eating, the wendigo shrinks into that shape: the copy walks in its place, a frozen puppet moved
--     by the chip. A living coming close, a hit on the copy, or DISGUISE_TIME ends it: the wendigo
--     bursts out of the copy and grows back.
---------------------------------------------------------------------
function K.requestCopy(R)
    if not CONFIG.SHAPESHIFT or not spawn then return end
    local x, y = R.x or 0, R.y or 0
    local ok, id = false, nil
    if spawn.clone then ok, id = pcall(spawn.clone, R.rid, x, y + CONFIG.COPY_PARK_Y) end
    if not ok and spawn.cloneTemp then ok, id = pcall(spawn.cloneTemp, R.rid, x, y + CONFIG.COPY_PARK_Y) end
    if ok then S.req[seqLen(S.req) + 1] = { kind = "copy", id = id, from = R.rid }
    elseif not S.noCopyTold then S.noCopyTold = true; log("[Wendigo] the game will not copy livings: no shapeshifting") end
end
-- the game made something the chip asked for: a copy of a living, or a new collider
function K.arrived(requestId, first)
    local q = S.req
    local k = nil
    for i = 1, seqLen(q) do if q[i].id ~= nil and q[i].id == requestId then k = i; break end end
    k = k or 1
    local R = q[k]
    if not R then return end
    removeAt(q, k)
    if R.kind == "hb" then
        K.hbTake(R.slot, first)
        return
    end
    if R.kind ~= "copy" then return end
    local rootId, parts = collectParts(first, CONFIG.MAX_PARTS)
    S.own[rootId] = true
    -- every part's place and angle, measured from the copy's lowest point (so its feet go on the floor)
    local minY, cx = nil, nil
    local list = {}
    local core = parts[1]
    for i = 1, seqLen(parts) do
        local p = parts[i]
        S.own[p._id] = true
        local x, y = getPos(p)
        if x then
            list[seqLen(list) + 1] = { p = p, x = x, y = y, a = getAngle(p) or 0, name = tostring(call(p, "getName") or "") }
            if not minY or y < minY then minY = y end
            if list[seqLen(list)].name == "UpperBody" then core = p; cx = x end
        end
    end
    if not minY then return end
    cx = cx or list[1].x
    for i = 1, seqLen(list) do
        local L = list[i]
        L.ox, L.oy = L.x - cx, L.y - minY + 0.06
        pcall(L.p.freeze, L.p, 1); pcall(L.p.setCollisionEnabled, L.p, 0); pcall(L.p.setVisible, L.p, 0)
    end
    if S.copy then K.burstCopy(S.copy, true) end
    S.copy = { rootId = rootId, list = list, core = core, from = R.from, t = S.t }
    log("[Wendigo] it has the shape of what it grabbed ready (" .. seqLen(list) .. " parts)")
end
function K.copyOk()
    local C = S.copy
    if not C then return false end
    for i = 1, seqLen(C.list) do if isValid(C.list[i].p) then return true end end
    return false
end
-- the copy walks: every part placed around the walker; legs and arms swing about their tops
local SWING = { LegF = 1, LowerLegF = 1, FootF = 1, LegB = -1, LowerLegB = -1, FootB = -1,
                ArmF = -1, HandF = -1, ArmB = 1, HandB = 1 }
local PIVOT = { LegF = "LegF", LowerLegF = "LegF", FootF = "LegF", LegB = "LegB", LowerLegB = "LegB", FootB = "LegB",
                ArmF = "ArmF", HandF = "ArmF", ArmB = "ArmB", HandB = "ArmB" }
function K.copyPlace(show)
    local C = S.copy
    local x, y = S.A.x, S.A.y
    if not (C and x) then return end
    local sw = sin(2 * pi * S.phase) * 22 * S.amp
    local tops = {}
    for i = 1, seqLen(C.list) do
        local L = C.list[i]
        if L.name == "LegF" or L.name == "LegB" or L.name == "ArmF" or L.name == "ArmB" then
            local r = L.a * D2R
            local h = (L.name == "LegF" or L.name == "LegB") and 0.11 or 0.13
            tops[L.name] = { L.ox - sin(r) * h, L.oy + cos(r) * h }
        end
    end
    local bob = abs(sin(2 * pi * S.phase)) * 0.03 * S.amp
    for i = 1, seqLen(C.list) do
        local L = C.list[i]
        local p = L.p
        if isValid(p) then
            local ox, oy, a = L.ox, L.oy, L.a
            local pv = PIVOT[L.name]
            local t = pv and tops[pv]
            if t then
                local ang = sw * SWING[L.name]
                local r = ang * D2R
                local dx, dy = ox - t[1], oy - t[2]
                ox, oy = t[1] + dx * cos(r) - dy * sin(r), t[2] + dx * sin(r) + dy * cos(r)
                a = a + ang
            end
            call(p, "setPosition", x + ox, y + oy + bob)
            if abs(a - (L.sa or 1e9)) > 1 then L.sa = a; call(p, "setAngle", a) end
            if show then pcall(p.setVisible, p, 1) end
        end
    end
end
function K.shiftStep(A)
    local q = clamp((S.t - A.t0) / CONFIG.SHIFT_TIME, 0, 1)
    S.grow = 1 - 0.75 * q
    S.shiftGlow = q
    S.jawWant = 1
    if q < 1 then return end
    if not K.copyOk() then S.act, S.grow, S.shiftGlow = nil, 1, nil; return end
    K.hideSkin()
    S.form, S.act, S.shiftGlow = "disguise", nil, nil
    S.disguiseT = S.t
    S.shifts = S.shifts + 1
    K.copyPlace(true)
    local C = S.copy
    C.hp0 = call(C.core, "getHealth")
    log("[Wendigo] it now looks like the living it killed")
end
function K.disguiseStep()
    local C = S.copy
    if not K.copyOk() then K.reveal(); return end
    K.copyPlace(false)
    -- walks slowly toward the nearest living, harmless-looking
    local R = S.life.near
    local why = nil
    if R and R.x then
        local dx = R.x - S.A.x
        S.wantFace = (dx >= 0) and 1 or -1
        S.wantVx = (abs(dx) > CONFIG.REVEAL_RANGE * 0.8) and S.wantFace * CONFIG.DISGUISE_SPEED or 0
        if abs(dx) < CONFIG.REVEAL_RANGE and abs(R.y - S.A.y) < 2 then why = "a living came close" end
    else
        K.wander(CONFIG.DISGUISE_SPEED)
    end
    local h = call(C.core, "getHealth")
    if fin(h) and fin(C.hp0) and h < C.hp0 - 1 then why = "its disguise was hurt" end
    if S.t - S.disguiseT > CONFIG.DISGUISE_TIME then why = "it got hungry again" end
    if why then K.reveal(why) end
end
-- the copy bursts apart (thrown out and killed); its parts are left lying
function K.burstCopy(C, quiet)
    for i = 1, seqLen(C.list) do
        local p = C.list[i].p
        if isValid(p) then
            pcall(p.setVisible, p, 1); pcall(p.freeze, p, 0); pcall(p.setCollisionEnabled, p, 1)
            if not quiet then
                local x, y = getPos(p)
                if x then setVel(p, (x - (S.A.x or x)) * 6 + rand(-3, 3), rand(3, 8)) end
            end
            pcall(p.setHealth, p, 0)
        end
    end
end
function K.reveal(why)
    local C = S.copy
    if S.form ~= "disguise" then return end
    if C then
        K.burstCopy(C, false)
        local x, y = S.A.x, S.A.y
        K.bleed(x, y + 0.8, 6, nil, 1.5)
    end
    S.copy = nil
    S.form = "wendigo"
    S.grow, S.growT = 0.3, S.t
    S.cd.slash = 0
    S.act = { kind = "roar", t0 = S.t }
    K.shake(0.1, 0.35)
    playCues(CONFIG.CUE_ROAR)
    log("[Wendigo] it tears out of its disguise" .. (why and (" (" .. why .. ")") or ""))
end

---------------------------------------------------------------------
-- 17. THE MIND: tracks livings on its own and picks what to do
---------------------------------------------------------------------
function K.wander(speed)
    if not S.goalX or S.t > S.wanderT or abs(S.goalX - S.A.x) < 0.3 then
        S.goalX = (S.home or S.A.x) + rand(-CONFIG.WANDER_RANGE, CONFIG.WANDER_RANGE)
        S.wanderT = S.t + rand(4, 8)
    end
    local dx = S.goalX - S.A.x
    if abs(dx) < 0.3 then S.wantVx = 0 else S.wantFace = (dx > 0) and 1 or -1; S.wantVx = S.wantFace * speed end
end
function K.pickMeal()
    local best, bd = nil, CONFIG.EAT_RANGE
    for _, R in pairs(S.life.roots) do
        if R.dead and not R.eatenDone and R.d and R.d < bd then best, bd = R, R.d end
    end
    return best
end
function K.aiStep()
    S.home = S.home or S.A.x
    if S.auto then S.wantVx = 0 end
    -- growing back after the disguise
    if S.growT then
        local q = clamp((S.t - S.growT) / 0.5, 0, 1)
        S.grow = lerp(0.3, 1, easeIO(q))
        if q >= 1 then S.growT = nil end
    end
    if S.down then return end
    if not S.auto then
        -- you drive it: only what it is doing right now runs here (moving and buttons are in K.controlStep)
        if S.form == "disguise" then K.copyPlace(false); if not K.copyOk() then K.reveal("its disguise was destroyed") end; return end
        if S.act then K.actStep(S.act) end
        return
    end
    if S.form == "disguise" then K.disguiseStep(); return end
    -- a flinch when hit hard
    if S.flinchT and S.t - S.flinchT < 0.25 then S.leanAdd = -12 * (1 - (S.t - S.flinchT) / 0.25) end
    local A = S.act
    if A then K.actStep(A); return end
    -- a kill in its claws: eat it
    if S.meal and CONFIG.EAT_CORPSES then
        if not K.startEat(S.meal) then S.meal = nil end
        return
    end
    K.huntStep()
end
function K.actStep(A)
    do
        if A.kind == "slash" then K.slashStep(A)
        elseif A.kind == "rip" then if not (A.R and isValid(A.a) and isValid(A.b)) then K.ripDone(A, true) else K.ripStep(A) end
        elseif A.kind == "eat" then K.eatStep(A)
        elseif A.kind == "shift" then K.shiftStep(A)
        elseif A.kind == "roar" then
            local k = S.t - A.t0
            S.headAdd, S.neckAdd = 28 * clamp(k * 4, 0, 1), -18 * clamp(k * 4, 0, 1)
            S.jawWant = (k > 0) and 1 or 0
            S.reach.F, S.reach.B = { x = 150, y = 250 }, { x = -90, y = 240 }
            if k > 0 and not A.loud then A.loud = true; playCues(CONFIG.CUE_ROAR); K.shake(0.06, 0.6); log("[Wendigo] it roars") end
            S.idleLean = sin(S.t * 47) * 2.5 * clamp(k * 4, 0, 1)        -- the whole body shakes with it
            if k > 1.0 then S.act, S.headAdd, S.neckAdd, S.jawWant, S.idleLean = nil, 0, 0, 0, 0; S.reach.F, S.reach.B = nil, nil end
        else S.act = nil end
    end
end
function K.huntStep()
    local R = S.life.near
    local tx = R and R.x
    -- a fresh kill nearby and nobody close: go and eat it
    if CONFIG.EAT_CORPSES and (not R or (R.d or 99) > 4) then
        local M = K.pickMeal()
        if M and M.x then
            local dx = M.x - S.A.x
            S.wantFace = (dx >= 0) and 1 or -1
            if abs(dx) > 0.9 then S.wantVx = S.wantFace * CONFIG.WALK_SPEED
            else S.mealHold = nil; K.startEat(M) end
            return
        end
    end
    if not tx or (R.d or 99) > CONFIG.SIGHT then
        S.target = nil
        K.wander(CONFIG.WALK_SPEED * 0.6)
        return
    end
    -- a new target: it stops and roars first
    if S.target ~= R then
        S.target = R
        if S.t - (S.roarT or -99) > 8 then S.roarT = S.t; S.wantFace = (tx >= S.A.x) and 1 or -1; S.act = { kind = "roar", t0 = S.t, still = true }; return end
    end
    local dx = tx - S.A.x
    local adx = abs(dx)
    S.wantFace = (dx >= 0) and 1 or -1
    local close = abs(R.y - S.A.y - 1.4) < 2.2
    local armsOk = K.armOk("F") and K.armOk("B")
    if close and adx < CONFIG.RIP_RANGE and S.t >= S.cd.rip and armsOk and S.face == S.wantFace
       and ((R.hp and R.hp <= CONFIG.RIP_WEAK_HP) or math.random() < CONFIG.RIP_CHANCE * S.dt * 8) then
        if K.startRip(R) then return end
    end
    if close and adx < CONFIG.SLASH_RANGE and S.t >= S.cd.slash and S.face == S.wantFace then
        local side = K.armOk("F") and "F" or (K.armOk("B") and "B" or nil)
        if side then K.startSlash(side); return end
    end
    if adx > CONFIG.SLASH_RANGE * 0.7 then
        S.wantVx = S.wantFace * ((adx > CONFIG.RUN_FROM) and CONFIG.RUN_SPEED or CONFIG.WALK_SPEED)
    end
end
function K.jawStep()
    local w = S.jawWant or 0
    S.jaw = S.jaw + (w - S.jaw) * perTick(0.35, S.dt)
end

---------------------------------------------------------------------
-- 19. HOW IT CARRIES ITSELF: idle twitches, sniffing and staring; stalking low; all fours at speed;
--     tucked in the air and a heavy landing. (Original animations built on traits horror games often
--     give the wendigo; no game's animations are copied.)
---------------------------------------------------------------------
function K.idleStep()
    local busy = S.act ~= nil or S.down or S.form ~= "wendigo"
    local Wk = S.walker
    -- in the air: the walker is rising or falling
    local inAir = Wk and (abs(Wk.vy or 0) > 1.2 or S.t - S.jumpT < 0.15)
    if inAir then S.airT = S.t end
    S.air = S.air + (((inAir and not S.down) and 1 or 0) - S.air) * perTick(0.25, S.dt)
    if S.wasAir and not inAir then
        local fall = S.airFall or 0
        if fall > 3 then
            S.land = clamp(fall / 12, 0.3, 1)
            K.dustAt(S.A.x, S.A.y, 3, 1.3); playCues({ "thud" }); K.shake(0.04 * S.land, 0.15)
        end
    end
    S.airFall = inAir and max(S.airFall or 0, -(Wk.vy or 0)) or 0
    S.wasAir = inAir
    S.land = max(0, S.land - S.dt * 3)
    -- all fours when it runs fast, low when stalking
    local wantQ = (S.run > CONFIG.QUAD_FROM and not busy and S.air < 0.5 and S.legsOk) and 1 or 0
    S.quad = S.quad + (wantQ - S.quad) * perTick(0.12, S.dt)
    local wantC = ((S.stalk or S.stickDown) and not busy) and 1 or 0
    S.crouch = S.crouch + (wantC - S.crouch) * perTick(0.1, S.dt)
    -- idle: now and then a twitch of the head, a sniff at the air, or a long still stare
    local I = S.idle
    if busy or S.amp > 0.35 then
        S.idle = nil; I = nil
        S.idleNext = max(S.idleNext, S.t + 0.8)
    elseif not I and S.t >= S.idleNext then
        local r = math.random()
        if r < 0.5 then I = { kind = "twitch", t0 = S.t, dur = rand(0.25, 0.7), head = rand(-22, 22), neck = rand(-12, 12), hand = rand(-25, 25) }
        elseif r < 0.8 then I = { kind = "sniff", t0 = S.t, dur = CONFIG.SNIFF_TIME }
        else I = { kind = "stare", t0 = S.t, dur = rand(1.5, 2.5), head = rand(-8, 6) } end
        S.idle = I
    end
    local h, n, hand, lean, arm, hip = 0, 0, 0, 0, 0, 0
    if I then
        local k = S.t - I.t0
        if k >= I.dur then
            S.idle = nil
            local E = CONFIG.TWITCH_EVERY
            S.idleNext = S.t + rand(E[1], E[2])
        elseif I.kind == "twitch" then
            -- snaps to a new angle almost at once, holds, snaps back
            local q = clamp(k / CONFIG.TWITCH_SNAP, 0, 1) * clamp((I.dur - k) / CONFIG.TWITCH_SNAP, 0, 1)
            h, n, hand = I.head * q, I.neck * q, I.hand * q
            arm = 6 * q
            if k < 0.02 and math.random() < 0.3 then playCues({ "snap" }) end
        elseif I.kind == "sniff" then
            -- the head goes up and takes short quick breaths, the jaw a little open
            local up = clamp(k * 4, 0, 1) * clamp((I.dur - k) * 4, 0, 1)
            h = 18 * up + sin(k * 26) * 3 * up
            n = -10 * up
            S.jawWant = 0.18 * up
            if not I.told and k > 0.3 then I.told = true; playCues({ "growl" }) end
        elseif I.kind == "stare" then
            -- goes completely still and leans in, head low
            local q = clamp(k * 2, 0, 1) * clamp((I.dur - k) * 2, 0, 1)
            h, lean, hip = I.head * q, 8 * q, -6 * q
        end
    end
    -- a constant small tremor in the hands and a slow weight shift
    S.idleHead, S.idleNeck, S.idleHand = h, n, hand + sin(S.t * 9.3) * 2
    if not (S.act and S.act.kind == "roar") then S.idleLean = lean end
    S.idleArm, S.idleHip = arm, hip + sin(S.t * 0.9) * 2
end

---------------------------------------------------------------------
-- 20. YOUR CONTROLS: the joystick and buttons are read straight from the panel (one wire)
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
    if not S.padTold then S.padTold = true; log("[Wendigo] your panel: " .. seqLen(list) .. " controls found") end
end
function K.padValue(el, gate)
    local UI = uicontrol or UIControl
    local id = devId(CONFIG.PAD_INPUT)
    if PAD.dead or not el or not id or type(UI) ~= "table" or type(UI.getValue) ~= "function" then return nil end
    local ok, a, b = pcall(UI.getValue, id, el, gate)
    if not ok then PAD.dead = true; log("[Wendigo] the panel cannot be read: controls off"); return nil end
    return a, b
end
-- true on the tick a button goes down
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
function K.takeControl(why)
    if S.auto then
        S.auto = false
        S.wantVx = 0
        if S.act and S.act.kind == "roar" then S.act = nil end
        log("[Wendigo] you have control (" .. why .. "). Press AUTO to let it hunt on its own.")
    end
end
function K.jump()
    local Wk = S.walker
    if not Wk or S.down or S.t - S.jumpT < CONFIG.JUMP_COOLDOWN or abs(Wk.vy or 0) > 0.8 then return end
    if K.legsBroken() >= 2 then return end
    S.jumpT = S.t
    setVel(Wk.e, Wk.vx, CONFIG.JUMP_SPEED); Wk.vy = CONFIG.JUMP_SPEED
    K.dustAt(S.A.x, S.A.y, 2, 1); playCues({ "whoosh" })
end
-- the living in front of it, nearest first (for your SLASH / RIP / EAT buttons)
function K.inFront(range, deadOk)
    local best, bd = nil, range
    for _, R in pairs(S.life.roots) do
        if R.x and ((R.dead and deadOk) or (not R.dead and not deadOk)) then
            local dx = (R.x - S.A.x) * S.face
            if dx > -0.4 and dx < bd and abs(R.y - S.A.y - 1.4) < 2.4 then best, bd = R, dx end
        end
    end
    return best
end
function K.controlStep()
    K.padElements()
    local jx, jy = K.stick()
    local B = {}
    for _, n in ipairs(CONFIG.BUTTONS) do B[n] = K.pressed(n) end
    local moved = abs(jx) > CONFIG.JOY_DEAD or abs(jy) > CONFIG.JOY_DEAD
    if B.auto then
        S.auto = not S.auto
        S.wantVx = 0
        log("[Wendigo] AUTO " .. (S.auto and "on: it hunts on its own" or "off: you have control"))
        playCues({ "growl" })
    end
    local anyBtn = B.slash or B.rip or B.eat or B.shift or B.roar or B.jump or B.stalk
    if S.auto and (moved or anyBtn) then K.takeControl(moved and "joystick" or "button") end
    S.stickDown = false
    if S.auto then return end
    if B.stalk then S.stalk = not S.stalk; log("[Wendigo] stalking " .. (S.stalk and "on" or "off")) end
    if S.down then S.wantVx = 0; return end
    -- moving: the stick sets the speed and the facing (pushed all the way: runs)
    local busy = S.act and S.act.still
    S.wantVx = 0
    if abs(jx) > CONFIG.JOY_DEAD and not busy then
        local f = (jx > 0) and 1 or -1
        S.wantFace = f
        local sp = (abs(jx) >= CONFIG.JOY_RUN) and CONFIG.RUN_SPEED or CONFIG.WALK_SPEED * clamp(abs(jx) / CONFIG.JOY_RUN, 0.35, 1)
        if S.stalk or jy < CONFIG.JOY_DOWN then sp = min(sp, CONFIG.STALK_SPEED) end
        if S.form == "disguise" then sp = min(sp, CONFIG.DISGUISE_SPEED * 1.5) end
        S.wantVx = f * sp
    end
    S.stickDown = jy < CONFIG.JOY_DOWN
    if jy > CONFIG.JOY_UP and not S.stickUp then K.jump() end
    S.stickUp = jy > CONFIG.JOY_UP
    if B.jump then K.jump() end
    -- buttons (an attack already going on finishes first)
    if B.shift then
        if S.form == "disguise" then K.reveal("you pressed SHIFT")
        elseif S.act then log("[Wendigo] shift: busy")
        elseif S.copy and K.copyOk() then S.act = { kind = "shift", t0 = S.t, still = true }; playCues(CONFIG.CUE_SHIFT); log("[Wendigo] it starts to change shape")
        else log("[Wendigo] shift: it has no shape yet (rip a living first)") end
    end
    if S.form ~= "wendigo" or S.act then return end
    if B.slash then
        local side = K.armOk("F") and "F" or (K.armOk("B") and "B" or nil)
        if side then K.startSlash(side) else log("[Wendigo] slash: both arms are broken") end
    elseif B.rip then
        local R = K.inFront(CONFIG.RIP_RANGE + 0.4, false)
        if not (K.armOk("F") and K.armOk("B")) then log("[Wendigo] rip: it needs both arms")
        elseif not R then log("[Wendigo] rip: nobody in front of it")
        elseif not K.startRip(R) then log("[Wendigo] rip: could not get a grip") end
    elseif B.eat then
        if S.meal then K.startEat(S.meal)
        else
            local R = K.inFront(2.2, true)
            if R and not R.eatenDone then S.mealHold = nil; K.startEat(R) else log("[Wendigo] eat: nothing to eat in front of it") end
        end
    elseif B.roar then
        S.act = { kind = "roar", t0 = S.t, still = true }
    end
end
