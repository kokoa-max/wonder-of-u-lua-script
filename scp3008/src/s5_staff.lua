
---------------------------------------------------------------------
-- 11. THE STAFF: up to STAFF_COUNT puppets, each drawn with 13 sprites and carried by its own hidden block
---------------------------------------------------------------------
local K = {}                                   -- the staff's functions live here (the main chunk has few locals left)
local SPARTS = { "farmB", "uarmB", "thighB", "shinB", "footB", "hips", "torso", "head",
                 "thighF", "shinF", "footF", "uarmF", "farmF" }
local function rot(x, y, deg)
    local r = math.rad(deg)
    local c, s = cos(r), sin(r)
    return x * c - y * s, x * s + y * c
end
-- a limb bone from (x1, y1) to (x2, y2): the picture stands upright with its joint at the top
local function bone(c, x1, y1, x2, y2, w)
    local dx, dy = x2 - x1, y2 - y1
    local len = sqrt(dx * dx + dy * dy)
    if len < 0.001 then return end
    sprDraw(c, (x1 + x2) * 0.5, (y1 + y2) * 0.5, math.deg(atan2(dx, -dy)), w, len)
end
-- two-bone reaching: the middle joint for a root at (hx, hy) and a tip at (ax, ay);
-- fwd = true bends it forward (a knee), false backward (an elbow reaching out)
local function solve2(hx, hy, ax, ay, L1, L2, f, fwd)
    local tx, ty = f * (ax - hx), ay - hy
    local d = sqrt(tx * tx + ty * ty)
    local far = (L1 + L2) * 0.999
    if d > far then tx, ty, d = tx / d * far, ty / d * far, far end
    if d < 0.01 then d = 0.01 end
    local c = clamp((L1 * L1 + d * d - L2 * L2) / (2 * L1 * d), -1, 1)
    local base = atan2(tx, -ty)
    local th = fwd and (base + math.acos(c)) or (base - math.acos(c))
    return hx + f * L1 * sin(th), hy - L1 * cos(th), hx + f * tx, hy + ty
end
-- the puppets: one per hidden walker block, made once the sprites are found
function K.bind()
    if S.staffBound then return true end
    local n = 0
    for i = 1, CONFIG.STAFF_COUNT do
        local id = devId("walker" .. i)
        local e = id and ent(id)
        if e and isValid(e) then
            local P = { i = i, e = e, c = {}, active = false, mode = "off" }
            local ok = true
            for _, k in ipairs(SPARTS) do
                local c = take(k)
                if not c then ok = false; break end
                P.c[k] = c
            end
            if not ok then
                for _, c in pairs(P.c) do give(c) end
                break
            end
            blockInit(e, CONFIG.WALKER_SIZE)
            blockPark(e)
            local sh = CONFIG.FAR_SHADE
            for _, k in ipairs({ "farmB", "uarmB", "thighB", "shinB", "footB" }) do sprColor(P.c[k], sh, sh, sh, 1) end
            n = n + 1
            S.staff[n] = P
        end
    end
    S.staffBound = true
    log("[3008] staff puppets ready: " .. n .. "/" .. CONFIG.STAFF_COUNT)
    return true
end
local function rr(r) return rand(r[1], r[2]) end
-- every one of them is built wrong in its own way
function K.shape(P)
    local R = CONFIG.PROP
    local H = rr(R.height)
    local Q = { H = H, legs = rr(R.legs), arms = rr(R.arms), head = rr(R.head), hands = rr(R.hands),
                torso = rr(R.torso), width = rr(R.width) }
    -- never all wrong in the same direction: long arms often come with short legs
    if Q.arms > 1.4 and Q.legs > 1.0 then Q.legs = Q.legs * 0.78 end
    local Z = CONFIG
    Q.L1 = Z.THIGH_SIZE[2] * H * Q.legs; Q.L2 = Z.SHIN_SIZE[2] * H * Q.legs
    Q.ank = Z.FOOT_SIZE[2] * H * 0.6
    Q.hipH = (Q.L1 + Q.L2) * 0.97 + Q.ank
    Q.torL = Z.TORSO_SIZE[2] * H * Q.torso; Q.torW = Z.TORSO_SIZE[1] * H * Q.width
    Q.hipW = Z.HIPS_SIZE[1] * H * Q.width; Q.hipsH = Z.HIPS_SIZE[2] * H
    Q.headW = Z.HEAD_SIZE[1] * H * Q.head; Q.headH = Z.HEAD_SIZE[2] * H * Q.head
    Q.A1 = Z.UARM_SIZE[2] * H * Q.arms; Q.A2 = Z.FARM_SIZE[2] * H * Q.arms
    Q.armW = Z.UARM_SIZE[1] * H; Q.farmW = Z.FARM_SIZE[1] * H * Q.hands
    Q.thW = Z.THIGH_SIZE[1] * H; Q.shW = Z.SHIN_SIZE[1] * H
    Q.footW, Q.footH = Z.FOOT_SIZE[1] * H, Z.FOOT_SIZE[2] * H
    Q.reach = Q.A1 + Q.A2
    Q.shoulderH = Q.hipH + Q.hipsH * 0.2 + Q.torL * 0.88
    Q.tall = Q.hipH + Q.hipsH * 0.2 + Q.torL + Q.headH * 0.95
    P.Q = Q
end
function K.spawn(P, x, mode)
    K.shape(P)
    local F = S.floor or select(2, camPos())
    blockWake(P.e, x, F + 0.6)
    local cx = camPos()
    P.active, P.mode, P.t0 = true, mode, S.t
    P.f = (x < cx) and 1 or -1
    P.hp = CONFIG.STAFF_HP
    P.run = rr(CONFIG.RUN_SPEED); P.walk = rr(CONFIG.WALK_SPEED)
    P.x, P.y, P.vx, P.vy, P.sentVx, P.lastVx, P.lastVy = x, F + 0.6, 0, 0, 0, 0, 0
    P.legs = { dist = 0, gk = 0, lastX = nil, pu = { 0, 0 } }
    P.T, P.angry, P.stuckT, P.hopT = nil, false, 0, -99
    P.speakT = S.t + rand(0.5, 2.5)
    P.hitCd, P.trigT, P.hitT = {}, 0, 0
    P.twitch, P.twitchT = 0, 0
    P.wanderX, P.waitT = nil, 0
    P.drawn = false
    S.spawned = S.spawned + 1
end
function K.hidePuppet(P)
    for _, c in pairs(P.c) do sprHide(c) end
    P.drawn = false
end
function K.despawn(P)
    K.release(P)
    K.hidePuppet(P)
    blockPark(P.e)
    P.active, P.mode = false, "off"
end
-- lets go of whoever it holds
function K.release(P)
    local T = P.T
    if T and T.R and T.grabbed then
        T.R.grabs = max(0, (T.R.grabs or 1) - 1)
        if T.R.grabs == 0 then T.R.held = nil end
    end
    P.T = nil
end
function K.freeCount()
    local n = 0
    for i = 1, seqLen(S.staff) do if not S.staff[i].active then n = n + 1 end end
    return n
end
function K.activeCount()
    local n = 0
    for i = 1, seqLen(S.staff) do if S.staff[i].active and S.staff[i].mode ~= "fall" then n = n + 1 end end
    return n
end
function K.arrive(mode)
    for i = 1, seqLen(S.staff) do
        local P = S.staff[i]
        if not P.active then
            local cx = camPos()
            local side = (math.random() < 0.5) and -1 or 1
            K.spawn(P, cx + side * (CONFIG.SPAWN_DIST + rand(0, 4)), mode)
            return P
        end
    end
    return nil
end

---------------------------------------------------------------------
-- 12. THE NIGHTS: how many come, and when
---------------------------------------------------------------------
function K.corpsesNear()
    local cx = camPos()
    local n = 0
    for i = 1, seqLen(S.corpses) do if abs(S.corpses[i].x - cx) < 40 then n = n + 1 end end
    return n
end
startNight = function()
    local W = S.wave
    local pull = floor(CONFIG.CORPSE_PULL * K.corpsesNear())
    W.left = min(CONFIG.MAX_PER_NIGHT, CONFIG.FIRST_NIGHT + CONFIG.NIGHT_GROWTH * (S.nights - 1) + pull)
    W.nextT = S.t + rand(1.5, 3.5)
    -- the ones wandering by day go bonkers
    for i = 1, seqLen(S.staff) do
        local P = S.staff[i]
        if P.active and P.mode ~= "fall" then P.mode = "hunt"; P.speakT = S.t + rand(0.2, 1.5) end
    end
    log("[3008] night " .. S.nights .. ": " .. W.left .. " staff are coming" .. ((pull > 0) and (" (" .. pull .. " more for the bodies lying here)") or ""))
end
startDay = function()
    S.wave.left = 0
    for i = 1, seqLen(S.staff) do
        local P = S.staff[i]
        if P.active and P.mode ~= "fall" then
            K.release(P)
            P.angry = false
            if S.daystaff then P.mode = "wander" else P.mode, P.t0 = "leave", S.t end
        end
    end
end
function K.waveStep()
    local W = S.wave
    if S.night then
        if W.left > 0 and S.t >= W.nextT then
            if K.arrive("hunt") then
                W.left = W.left - 1
                W.nextT = S.t + rr(CONFIG.ARRIVE_EVERY)
            else
                W.nextT = S.t + 0.5           -- all puppets busy: the next one comes when one falls
            end
        end
    elseif S.daystaff and S.t >= W.nextT then
        W.nextT = S.t + 3
        if K.activeCount() < CONFIG.DAY_COUNT then K.arrive("wander") end
    end
end

---------------------------------------------------------------------
-- 13. WHAT EACH ONE DOES
---------------------------------------------------------------------
function K.floorOf(P) return P.y - CONFIG.WALKER_SIZE[2] / 2 end
function K.read(P)
    if not isValid(P.e) then K.despawn(P); return false end
    local x, y = getPos(P.e)
    local cx, cy = camPos()
    if not (fin(x) and fin(y)) or abs(x - cx) > 120 or abs(y - cy) > 120 then
        K.despawn(P); return false
    end
    local vx, vy = getVel(P.e)
    -- a sudden kick to its block that it did not make itself: an explosion, a bullet, a crash
    local dvx = vx - (P.sentVx or 0)
    local kick = max(abs(dvx), (vy > 2) and (vy - P.lastVy) or 0)
    if P.mode ~= "fall" and S.t - P.t0 > 0.6 and kick > CONFIG.KICK_SPEED and abs(P.lastVx - vx) > CONFIG.KICK_SPEED * 0.8 then
        K.hurt(P, (kick - CONFIG.KICK_SPEED) * CONFIG.KICK_DAMAGE, "a blow")
    end
    P.x, P.y, P.vx, P.vy, P.lastVx, P.lastVy = x, y, vx, vy, vx, vy
    P.sentVx = vx
    return true
end
function K.drive(P, want)
    local k = perTick(CONFIG.ACCEL, S.dt)
    local nv = P.vx + (want - P.vx) * min(1, k * 2)
    if abs(want) < 0.05 and abs(P.vx) < 0.2 then nv = 0 end
    if abs(nv - P.vx) > 0.05 then setVel(P.e, nv, P.vy); P.vx = nv end
    P.sentVx = P.vx
    -- something in the way: hop over it
    -- (judged by where it really is: it wants to walk, but has hardly moved for a moment)
    if abs(want) > 1 and abs(P.vy) < 0.6 then
        if not P.stuckX or abs(P.x - P.stuckX) > 0.15 then P.stuckX, P.stuckT = P.x, 0
        else P.stuckT = P.stuckT + S.dt end
        if P.stuckT > 0.45 and S.t - P.hopT > 1.0 then
            P.hopT, P.stuckT, P.stuckX = S.t, 0, nil
            setVel(P.e, (want > 0) and 3.5 or -3.5, CONFIG.HOP_SPEED)
            P.vx = (want > 0) and 3.5 or -3.5
            P.sentVx = P.vx
        end
    else
        P.stuckT, P.stuckX = 0, nil
    end
end
-- the one it goes for: the nearest living thing that still has its head, not already held by two of them
function K.pickTarget(P)
    local best, bd = nil, nil
    for _, R in pairs(S.life.roots) do
        if not R.dead and not S.gone[R.rid] and R.head and R.x and (R.grabs or 0) < CONFIG.TARGET_SHARE then
            local d = abs(R.x - P.x) + abs(R.y - P.y) * 0.5
            if not bd or d < bd then best, bd = R, d end
        end
    end
    return best
end
function K.say(P)
    P.speakT = S.t + rr(CONFIG.SPEAK_EVERY)
    if P.bubble then return end
    local v0 = math.random(1, 4)
    for j = 0, 3 do
        local v = (v0 + j - 1) % 4 + 1
        local c = take("bubble" .. v)
        if c then
            P.bubble = { c = c, t0 = S.t, v = v }
            S.bubbles[seqLen(S.bubbles) + 1] = P
            playCues(CONFIG.CUE_SPEAK)
            return
        end
    end
end
-- hurt: no blood, only a pale puff; at 0 it drops like a normal person and stays there
function K.hurt(P, dmg, why)
    if P.mode == "fall" or not fin(dmg) or dmg <= 0 then return end
    P.hp = P.hp - dmg
    S.hits = S.hits + 1
    local F = K.floorOf(P)
    local y = F + P.Q.hipH + P.Q.torL * 0.5
    local C = CONFIG.SKIN
    for _ = 1, 3 do
        fx(S.dust, "dust", P.x + rand(-0.2, 0.2), y + rand(-0.3, 0.3), rand(0, 90), 0.45, 0.38, rand(0.35, 0.6),
           rand(-1.5, 1.5), rand(0.2, 1.4), { col = C })
    end
    playCues(CONFIG.CUE_HURT)
    if not S.night and not P.angry then P.angry, P.mode = true, "hunt" end   -- by day it only fights back
    if P.hp <= 0 then
        log("[3008] a staff member went down (" .. tostring(why) .. ")")
        K.die(P)
    end
end
function K.die(P)
    K.release(P)
    if P.bubble then give(P.bubble.c); P.bubble = nil end
    K.hidePuppet(P)
    blockPark(P.e)
    S.kills = S.kills + 1
    local F = K.floorOf(P)
    local list = S.corpses
    if seqLen(list) >= 60 then
        if list[1].c then give(list[1].c) end
        removeAt(list, 1)
    end
    list[seqLen(list) + 1] = { x = P.x, y = F, f = P.f, L = P.Q.tall, t0 = S.t, H = P.Q.H }
    playCues(CONFIG.CUE_DIE)
    dustAt(P.x, F + 0.1, 3)
    P.active, P.mode = false, "off"
end
-- what touches it (its own hidden trigger): fast things and blades hurt it
function K.touchStep(P)
    if S.t < P.hitT then return end
    P.hitT = S.t + 0.1
    local tid = devId("hitT" .. P.i)
    if tid then
        if not S.life.trigSet[tid] and mechanic and mechanic.setValue then
            S.life.trigSet[tid] = true
            pcall(mechanic.setValue, tid, "hide", 1)
            if mechanic.setActivation then pcall(mechanic.setActivation, tid, true) end
        end
        local Q = P.Q
        if P.trigH ~= Q.H and mechanic and mechanic.setValue then
            P.trigH = Q.H
            pcall(mechanic.setValue, tid, "sizeX", CONFIG.TRIG_HIT[1] * Q.H)
            pcall(mechanic.setValue, tid, "sizeY", max(CONFIG.TRIG_HIT[2] * Q.H, Q.tall))
        end
        call(ent(tid), "setPosition", P.x, K.floorOf(P) + Q.tall * 0.5)
    end
    local a = trigArray("hit" .. P.i)
    if not a then return end
    local victim = P.T and P.T.R and P.T.R.partSet
    local n = 0
    for j = 1, min(seqLen(a), 24) do
        local id = idOf(a[j])
        if id and not S.own[id] and not (victim and victim[id]) and (P.hitCd[id] or 0) <= S.t then
            n = n + 1
            if n > 10 then break end
            local e = ent(id)
            local vx, vy = getVel(e)
            local sp = sqrt(vx * vx + vy * vy)
            local nm = S.names[id]
            if nm == nil then
                nm = lowName(e)
                S.names[id] = nm; S.nNames = (S.nNames or 0) + 1
                if S.nNames > 400 then S.names, S.nNames = {}, 0 end
            end
            if sp > CONFIG.BLADE_SPEED and containsAny(nm, CONFIG.BLADE_WORDS) then
                P.hitCd[id] = S.t + 0.4
                K.hurt(P, CONFIG.BLADE_DAMAGE, "stabbed")
            elseif sp > CONFIG.HIT_SPEED then
                P.hitCd[id] = S.t + 0.35
                K.hurt(P, (sp - CONFIG.HIT_SPEED) * CONFIG.HIT_DAMAGE, "hit")
            end
            if P.mode == "off" then return end
        end
    end
end
-- the grab: it holds the head and pulls it off while the body is pushed the other way
function K.startGrab(P, R)
    local hx, hy = partPos(R.head)
    local bx, by = partPos(R.core)
    if not (hx and bx) then return end
    K.release(P)
    P.mode, P.T = "grab", { R = R, t0 = S.t, d0 = sqrt((hx - bx) ^ 2 + (hy - by) ^ 2), far = 0, grabbed = true }
    R.grabs = (R.grabs or 0) + 1
    R.held = true
    if not R.partSet then
        R.partSet = {}
        for i = 1, min(seqLen(R.parts), CONFIG.MAX_PARTS) do R.partSet[R.parts[i]._id] = true end
    end
    playCues(CONFIG.CUE_GRAB)
    sparkAt(hx, hy, 0.5)
    if math.random() < 0.6 then K.say(P) end
end
function K.handPoint(P)
    local Q = P.Q
    local F = K.floorOf(P)
    return P.x + P.f * Q.reach * 0.5, F + Q.shoulderH + Q.reach * 0.35
end
function K.finish(P, R, how)
    S.gone[R.rid] = true
    for i = 1, min(seqLen(R.parts), CONFIG.MAX_PARTS) do
        local p = R.parts[i]
        BUD.n = BUD.n + 1
        pcall(p.setHealth, p, 0)
    end
    S.heads = S.heads + 1
    log("[3008] " .. how)
end
function K.grabStep(P)
    local T = P.T
    local R = T and T.R
    if not (R and R.head and R.core) or S.gone[R.rid] then K.release(P); P.mode = "hunt"; return end
    local hx, hy = partPos(R.head)
    local bx, by = partPos(R.core)
    if not (hx and bx) then K.release(P); P.mode = "hunt"; return end
    local Q = P.Q
    P.f = (hx >= P.x) and 1 or -1
    if abs(hx - P.x) > Q.reach * 1.5 + 0.5 then K.release(P); P.mode = "hunt"; return end
    K.drive(P, 0)
    local el = S.t - T.t0
    local k = (el > CONFIG.TEAR_TIME) and CONFIG.TEAR_HARDER or 1
    local TS = CONFIG.TEAR_SPEED * k
    local sgn = (floor(el / 0.14) % 2 == 0) and 1 or -1
    local tx, ty = K.handPoint(P)
    ty = ty + CONFIG.TEAR_LIFT * min(1, el)
    -- the head: held up in its hand, wrenched to and fro; the body: pushed down and the other way
    setVel(R.head, clamp((tx - hx) * 10, -12, 12) + sgn * TS * 0.6, clamp((ty - hy) * 10, -12, 12) + TS * 0.45)
    setVel(R.core, -sgn * TS * 0.35, -TS * 0.5)
    local h = call(R.head, "getHealth")
    if fin(h) then BUD.n = BUD.n + 1; pcall(R.head.setHealth, R.head, max(0, h - CONFIG.TEAR_DAMAGE * S.dt)) end
    -- has the neck given way?
    local dd = sqrt((hx - bx) ^ 2 + (hy - by) ^ 2)
    if dd > T.d0 + 0.4 then T.far = T.far + 1 else T.far = 0 end
    if T.far >= 2 then
        K.finish(P, R, "a staff member pulled a head off")
        bleed((hx + bx) / 2, (hy + by) / 2, 6, P.f)
        playCues(CONFIG.CUE_TEAR)
        P.mode, P.carryT, P.carried = "carry", S.t, R.head
        K.release(P)
        return
    end
    if el > CONFIG.TEAR_GIVE_UP then
        K.finish(P, R, "the head would not come off (the game kept the joint): the body was finished off")
        bleed(hx, hy, 4, P.f)
        playCues(CONFIG.CUE_TEAR)
        K.release(P)
        P.mode = "hunt"
    end
end
-- holds the torn head up for a moment, then drops it and looks for the next one
function K.carryStep(P)
    K.drive(P, 0)
    local h = P.carried
    local hx, hy
    if h then hx, hy = partPos(h) end
    if not hx or S.t - P.carryT > CONFIG.HOLD_HEAD then
        if hx then setVel(h, P.f * 1.5, 1) end
        P.carried, P.mode = nil, (S.night or P.angry) and "hunt" or "wander"
        P.angry = false
        return
    end
    local tx, ty = K.handPoint(P)
    ty = ty + CONFIG.TEAR_LIFT
    setVel(h, clamp((tx - hx) * 10, -10, 10), clamp((ty - hy) * 10, -10, 10))
end
function K.huntStep(P)
    local R = P.T and P.T.R
    if not R or R.dead or S.gone[R.rid] or not R.x then
        K.release(P)
        R = K.pickTarget(P)
        if R then P.T = { R = R } end
    end
    local cx = camPos()
    if not R then
        -- nobody found: it roams the aisles near the camera, searching
        if not P.wanderX or abs(P.x - P.wanderX) < 0.5 then P.wanderX = cx + rand(-10, 10) end
        local dx = P.wanderX - P.x
        P.f = (dx >= 0) and 1 or -1
        K.drive(P, P.f * P.walk * 1.6)
        return
    end
    local hx, hy = partPos(R.head)
    if not hx then hx, hy = R.x, R.y end
    -- its target is gone (its head taken, or deleted): look for another
    if not (hx and hy) then P.T = nil; K.drive(P, 0); return end
    local Q = P.Q
    local dx = hx - P.x
    P.f = (dx >= 0) and 1 or -1
    local shY = K.floorOf(P) + Q.shoulderH
    local close = abs(dx) <= Q.reach * CONFIG.REACH_K + 0.2
    if close and abs(hy - shY) <= Q.reach * 0.95 + 0.2 and (R.grabs or 0) < CONFIG.TARGET_SHARE then
        K.startGrab(P, R)
        return
    end
    if abs(dx) > CONFIG.STOP_DIST then K.drive(P, P.f * P.run) else K.drive(P, 0) end
    if S.t >= P.speakT and abs(P.x - cx) < CONFIG.VIEW then K.say(P) end
end
function K.wanderStep(P)
    local cx = camPos()
    if S.t < P.waitT then K.drive(P, 0); return end
    if not P.wanderX or abs(P.x - P.wanderX) < 0.4 then
        if P.wanderX then P.waitT = S.t + rand(1.5, 5) end
        P.wanderX = cx + rand(-15, 15)
        return
    end
    local dx = P.wanderX - P.x
    P.f = (dx >= 0) and 1 or -1
    K.drive(P, P.f * P.walk)
end
function K.leaveStep(P)
    local cx = camPos()
    local dir = (P.x >= cx) and 1 or -1
    P.f = dir
    K.drive(P, dir * CONFIG.LEAVE_SPEED)
    if abs(P.x - cx) > CONFIG.VIEW + 4 or S.t - P.t0 > 8 then K.despawn(P) end
end
function K.think(P)
    if not K.read(P) then return end
    K.touchStep(P)
    if not P.active then return end
    local m = P.mode
    if m == "hunt" then
        if not S.night and not P.angry then P.mode = S.daystaff and "wander" or "leave"; P.t0 = S.t; return end
        K.huntStep(P)
    elseif m == "grab" then K.grabStep(P)
    elseif m == "carry" then K.carryStep(P)
    elseif m == "wander" then
        if S.night then P.mode = "hunt"; return end
        K.wanderStep(P)
    elseif m == "leave" then K.leaveStep(P)
    end
end

---------------------------------------------------------------------
-- 14. DRAWING THEM: planted-foot steps, a body that leans into the run, arms that swing or reach
---------------------------------------------------------------------
function K.legStep(P)
    local L, Q = P.legs, P.Q
    local x, dt = P.x, S.dt
    if L.lastX then
        local dx = abs(x - L.lastX)
        if dx < 0.5 then
            L.dist = L.dist + dx
            L.spd = (L.spd or 0) + (dx / max(dt, 0.001) - (L.spd or 0)) * min(1, dt * 8)
        end
    end
    L.lastX = x
    if L.dist > 1e5 then L.dist = L.dist % 1000 end
    L.gk = L.gk + (clamp((L.spd or 0) / 0.25, 0, 1) - L.gk) * min(1, dt * 5)
    local C = CONFIG.STEP_CYCLE * Q.H * Q.legs * 1.1
    local D = CONFIG.STANCE
    local half = D * C * 0.5
    local ph = L.dist / C
    L.ph = ph
    L.bob = CONFIG.STEP_BOB * Q.H * L.gk * (1 - cos(4 * pi * ph)) * 0.5
    L.feet = L.feet or { {}, {} }
    for leg = 1, 2 do
        local u = (ph + ((leg == 1) and 0 or 0.5)) % 1
        local fx2, fy, lift
        if u < D then fx2, fy, lift = half - 2 * half * u / D, 0, 0
        else
            local q = (u - D) / (1 - D)
            fx2 = -half + 2 * half * q * q * (3 - 2 * q)
            fy = CONFIG.STEP_LIFT * Q.H * Q.legs * sin(pi * q)
            lift = q
        end
        local stand = ((leg == 1) and 0.07 or -0.07) * Q.H
        fx2, fy = stand + (fx2 - stand) * L.gk, fy * L.gk
        L.feet[leg].fx, L.feet[leg].fy, L.feet[leg].lift = fx2, fy, lift * L.gk
        if L.gk > 0.5 and L.pu[leg] > 0.75 and u < 0.25 then
            L.stepAt = L.stepAt or {}
            L.stepAt[leg] = true
        end
        L.pu[leg] = u
    end
end
function K.drawLeg(P, leg, side, G, hx, hy)
    local Q, f, L = P.Q, P.f, P.legs
    local F = L.feet and L.feet[leg]
    if not F then return end
    if side == "B" then hx = hx - f * 0.05 * Q.H end
    local ax, ay = P.x + f * F.fx, G + Q.ank + F.fy
    local kx, ky, ax2, ay2 = solve2(hx, hy, ax, ay, Q.L1, Q.L2, f, true)
    bone(P.c["thigh" .. side], hx, hy, kx, ky, f * Q.thW)
    bone(P.c["shin" .. side], kx, ky, ax2, ay2, f * Q.shW)
    local fa = f * 20 * sin(pi * (F.lift or 0))
    local ox, oy = rot(f * 0.22 * Q.footW, -0.2 * Q.footH, fa)
    sprDraw(P.c["foot" .. side], ax2 + ox, ay2 + oy, fa, f * Q.footW, Q.footH)
    if L.stepAt and L.stepAt[leg] then
        L.stepAt[leg] = nil
        if P.onScreen and S.t - (S.stepSndT or 0) > 0.11 then S.stepSndT = S.t; playCues(CONFIG.CUE_STEP) end
    end
end
-- an arm: from the shoulder to a hand point (reaching), elbow bent back
function K.drawArm(P, side, sx, sy, hx, hy)
    local Q, f = P.Q, P.f
    local ex, ey, tx, ty = solve2(sx, sy, hx, hy, Q.A1, Q.A2, f, false)
    bone(P.c["uarm" .. side], sx, sy, ex, ey, f * Q.armW)
    bone(P.c["farm" .. side], ex, ey, tx, ty, f * Q.farmW)
end
function K.draw(P)
    local Q, f = P.Q, P.f
    local cx = camPos()
    P.onScreen = abs(P.x - cx) < CONFIG.VIEW + Q.reach
    if not P.onScreen then
        if P.drawn then K.hidePuppet(P) end
        K.legStep(P)
        return
    end
    K.legStep(P)
    P.drawn = true
    local G = K.floorOf(P)
    local L = P.legs
    local m = P.mode
    local run = L.gk * clamp(abs(P.vx) / 3, 0, 1)
    local lean = 2 + 16 * run
    if m == "grab" then lean = 10 elseif m == "carry" then lean = -4 end
    -- an unnatural twitch of the head now and then
    if S.t >= P.twitchT then P.twitchT, P.twitch = S.t + rand(0.4, 2.5), rand(-14, 14) end
    local hipX, hipY = P.x, G + Q.hipH - (L.bob or 0)
    local function at(lx, ly)
        local rx, ry = rot(f * lx, ly, -f * lean)
        return hipX + rx, hipY + ry
    end
    -- the far arm and leg
    local sxB, syB = at(-0.04 * Q.H, Q.hipsH * 0.2 + Q.torL * 0.88)
    local sxF, syF = at(0.04 * Q.H, Q.hipsH * 0.2 + Q.torL * 0.88)
    local u = (L.ph or 0) % 1
    local sw = (25 + 25 * run) * L.gk
    local function swing(sx, sy, a, bend)
        -- a hanging/swinging arm: angle a from straight down (forward +), the elbow bent by `bend`
        local ex, ey = sx + f * Q.A1 * sin(math.rad(a)), sy - Q.A1 * cos(math.rad(a))
        local a2 = a + bend
        return ex + f * Q.A2 * sin(math.rad(a2)), ey - Q.A2 * cos(math.rad(a2))
    end
    local hBx, hBy, hFx, hFy
    if m == "grab" or m == "carry" then
        local T = P.T
        local R = T and T.R
        local tx, ty = K.handPoint(P)
        if m == "carry" and P.carried then
            local x2, y2 = partPos(P.carried)
            if x2 then tx, ty = x2, y2 end
        elseif R and R.head then
            local x2, y2 = partPos(R.head)
            if x2 then tx, ty = x2, y2 end
        end
        hFx, hFy = tx, ty
        if m == "grab" and R and R.core then
            local x3, y3 = partPos(R.core)
            if x3 then hBx, hBy = x3, y3 end
        end
        if not hBx then hBx, hBy = swing(sxB, syB, 40, 60) end
    elseif m == "hunt" and run > 0.3 then
        -- charging: the long arms thrown forward, grabbing at the air
        hFx, hFy = swing(sxF, syF, 70 + 18 * sin(2 * pi * u), 20)
        hBx, hBy = swing(sxB, syB, 55 - 18 * sin(2 * pi * u), 25)
    else
        hFx, hFy = swing(sxF, syF, -sw * cos(2 * pi * u), 12 + 10 * L.gk)
        hBx, hBy = swing(sxB, syB, sw * cos(2 * pi * u), 12 + 10 * L.gk)
    end
    K.drawArm(P, "B", sxB, syB, hBx, hBy)
    K.drawLeg(P, 2, "B", G, hipX, hipY)
    local hx, hy = at(0, -Q.hipsH * 0.3)
    sprDraw(P.c.hips, hx, hy, -f * lean * 0.4, f * Q.hipW, Q.hipsH)
    local tcx, tcy = at(0, Q.hipsH * 0.2 + Q.torL * 0.5)
    sprDraw(P.c.torso, tcx, tcy, -f * lean, f * Q.torW, Q.torL)
    local nx, ny = at(0, Q.hipsH * 0.2 + Q.torL)
    local ha = -f * (lean + P.twitch)
    local ox, oy = rot(0, Q.headH * 0.46, ha)
    P.headX, P.headY = nx + ox, ny + oy
    sprDraw(P.c.head, P.headX, P.headY, ha, f * Q.headW, Q.headH)
    K.drawLeg(P, 1, "F", G, hipX, hipY)
    K.drawArm(P, "F", sxF, syF, hFx, hFy)
end
function K.staffStep()
    local vis = 0
    for i = 1, seqLen(S.staff) do
        local P = S.staff[i]
        if P.active then K.think(P) end
        if P.active and P.onScreen then vis = vis + 1 end
    end
    -- many on screen: each is redrawn every other tick (the work limit)
    for i = 1, seqLen(S.staff) do
        local P = S.staff[i]
        if P.active then
            if vis <= 3 or (S.frame + i) % 2 == 0 or not P.drawn then K.draw(P) end
        end
    end
end

---------------------------------------------------------------------
-- 15. BODIES AND SPEECH BUBBLES
---------------------------------------------------------------------
function K.corpseStep()
    local cx = camPos()
    for i = 1, seqLen(S.corpses) do
        local B = S.corpses[i]
        local inView = abs(B.x - cx) < CONFIG.VIEW + 3
        if inView and not B.c and not over() then
            B.c = take("corpse")
            if not B.c then
                -- all bodies in use: take the one furthest from the camera
                local far, fd = nil, -1
                for j = 1, seqLen(S.corpses) do
                    local B2 = S.corpses[j]
                    if B2.c and abs(B2.x - cx) > fd then far, fd = B2, abs(B2.x - cx) end
                end
                if far and fd > abs(B.x - cx) then B.c, far.c = far.c, nil; B.c.px = nil end
            end
            B.done = false
        elseif not inView and B.c then
            give(B.c); B.c = nil
        end
        if B.c and not B.done then
            local k = clamp((S.t - B.t0) / CONFIG.FALL_TIME, 0, 1)
            local e = k * k
            local a = B.f * 90 * (1 - e)
            local h = B.L * 56 / 200
            local ox, oy = rot(B.f * B.L / 2, 0, a)
            sprDraw(B.c, B.x + ox, B.y + h * 0.45 + oy * (1 - 0.0), a, B.f * B.L, h)
            if k >= 1 then
                B.done = true
                if not B.thud then B.thud = true; dustAt(B.x + B.f * B.L * 0.6, B.y + 0.1, 2) end
            end
        end
    end
end
function K.bubbleStep()
    local i = 1
    while i <= seqLen(S.bubbles) do
        local P = S.bubbles[i]
        local Bb = P.bubble
        if not Bb or S.t - Bb.t0 > CONFIG.BUBBLE_TIME or not P.active or not P.drawn then
            if Bb then give(Bb.c); P.bubble = nil end
            S.bubbles[i] = S.bubbles[seqLen(S.bubbles)]; S.bubbles[seqLen(S.bubbles)] = nil
        else
            local px = CONFIG.TEX_PX["bubble" .. Bb.v]
            local w = px[1] / 128
            local h = w * px[2] / px[1]
            local hx, hy = P.headX or P.x, P.headY or P.y
            local y = hy + P.Q.headH * 0.5 + h * 0.5 + 0.08
            sprDraw(Bb.c, hx + w * 0.5 - 0.15, y, 0, w, h)
            i = i + 1
        end
    end
end
function K.resetAll()
    for i = 1, seqLen(S.staff) do if S.staff[i].active then K.despawn(S.staff[i]) end end
    for i = 1, seqLen(S.corpses) do if S.corpses[i].c then give(S.corpses[i].c) end end
    S.corpses = {}
    for i = 1, seqLen(S.bubbles) do local P = S.bubbles[i]; if P.bubble then give(P.bubble.c); P.bubble = nil end end
    S.bubbles = {}
    S.gone = {}
    S.life.roots = {}
    S.night, S.nights, S.clock, S.chimed, S.dawnT = false, 0, 0, false, S.t
    S.wave.left = 0
    S.seed = S.seed + 7
    decoClear()
    playCues(CONFIG.CUE_LIGHTS)
    log("[3008] RESET: morning, no staff, no bodies, a new store")
end
