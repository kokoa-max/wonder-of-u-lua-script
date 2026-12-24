---------------------------------------------------------------------
-- POWER REGISTRY: every button power is one entry made with POWER{ ... } (see 7_powers.lua)
--   id     the button it sits on (also its icon: textures/buttons/<id>.png)
--   label  the text on the button
--   start  function(role) run when the button is pressed or the AI picks it; return false if it could not start
--   act    name of the move it puts in S.act, with step = function(A) run every tick while that move lasts
--   tick   function() run every tick while the stand is out (for powers that keep going, like a barrier)
--   stop   function(hard) ends it at once (stand sent away, RESET, chip switched off)
--   anim   function(P, t) poses the stand while the power is on; return true if it did
--   shield function() return true while the power protects the stand (the AI will not stack defences)
--   spawned function(requestId, entity) return true if a spawned object was its own
--   ai     roles the AI may use it for: defend, escape, chase, approach, surrounded, extra
--   ready  function() return true if the AI may use it now (cooldown, range...)
---------------------------------------------------------------------
local POWERS, POWER_LIST, STEP, POWERS_DO = {}, {}, {}, {}
local function POWER(d)
    if type(d) ~= "table" or type(d.id) ~= "string" then log("[Stand][error] a POWER{} has no id"); return end
    if not POWERS[d.id] then POWER_LIST[seqLen(POWER_LIST) + 1] = d end
    POWERS[d.id] = d
    if d.act and d.step then STEP[d.act] = d.step end
    if d.label then CONFIG.BUTTON_NAMES[d.id] = d.label end
end
function POWERS_DO.each(field, a, b)
    for i = 1, seqLen(POWER_LIST) do
        local f = POWER_LIST[i][field]
        if f then
            local ok, err = pcall(f, a, b)
            if not ok then log("[Stand][error] " .. POWER_LIST[i].id .. "." .. field .. ": " .. tostring(err)) end
        end
    end
end
function POWERS_DO.shielded()
    for i = 1, seqLen(POWER_LIST) do
        local f = POWER_LIST[i].shield
        if f then local ok, on = pcall(f); if ok and on then return true end end
    end
    return false
end
function POWERS_DO.anim(P)
    for i = 1, seqLen(POWER_LIST) do
        local f = POWER_LIST[i].anim
        if f then local ok, did = pcall(f, P, S.t); if ok and did then return true end end
    end
    return false
end
-- the AI asks for a role; the first registered power that has it and is ready is started
local function useRole(role)
    for i = 1, seqLen(POWER_LIST) do
        local d = POWER_LIST[i]
        if d.ai and d.ai[role] and d.start then
            local okR, rdy = true, true
            if d.ready then okR, rdy = pcall(d.ready, role) end
            if okR and rdy then
                local ok, r = pcall(d.start, role)
                if ok and r ~= false then log("[Stand] " .. role .. ": " .. (d.label or d.id)); return true end
            end
        end
    end
    return false
end
function POWERS_DO.spawned(req, e)
    for i = 1, seqLen(POWER_LIST) do
        local f = POWER_LIST[i].spawned
        if f then local ok, mine = pcall(f, req, e); if ok and mine then return true end end
    end
    return false
end

local function lookStep()
    local P = S.P
    if not P then return end
    P.jitter = 0
    if S.veil then
        local T = CONFIG.VEIL_TINT
        local m = 0.08 * sin(S.t * 6)
        P.tint = { T[1] + m, T[2] + m, T[3] }
        P.alpha = CONFIG.STAND_ALPHA
    elseif S.guard then
        P.tint = { 0.75, 0.55, 1.1 }
        P.alpha = 0.3 + 0.25 * abs(sin(S.t * 23))
        P.jitter = 0.05
    else
        P.tint = { 1, 1, 1 }
        P.alpha = CONFIG.STAND_ALPHA
    end
end

---------------------------------------------------------------------
-- 18. FIGHTING BY ITSELF (AUTO): finds the nearest living thing, walks or hops to it, punches;
--     guards (or hops away) when something rushes at it; wanders and poses when there is nobody

---------------------------------------------------------------------
-- 18a. ITS USER: a melon the stand floats behind and fights for. The melon itself is never posed,
--      frozen or moved by the chip; the stand only reads where it is.
---------------------------------------------------------------------
local FL = {}
function FL.shared()
    if type(shared) ~= "table" then return {} end
    if type(shared.stand_users) ~= "table" then shared.stand_users = {} end
    return shared.stand_users
end
function FL.bind(e)
    if not (e and isValid(e)) then return false end
    local rootId, parts = collectParts(e, CONFIG.MAX_PARTS)
    if not rootId or seqLen(parts) == 0 then return false end
    local core = parts[1]
    for i = 1, seqLen(parts) do
        local nm = lowName(parts[i])
        if nm == "upperbody" then core = parts[i]; break end
        if nm == "middlebody" then core = parts[i] end
    end
    for i = 1, seqLen(parts) do S.own[parts[i]._id] = true end
    S.own[rootId] = true
    S.user = { rootId = rootId, parts = parts, core = core, face = 1 }
    S.userReq, S.engage, S.A.x = nil, nil, nil
    walkerFreeze(true)
    log("[Stand] its user is ready: " .. seqLen(parts) .. " parts")
    return true
end
function FL.ensure()
    if not CONFIG.FOLLOW_USER then return end
    local u = S.user
    if u and not isValid(u.core) and CONFIG.LINK_USER and SYS.die then SYS.die("its user is gone"); return end
    if u and not isValid(u.core) then
        log("[Stand] its user is gone: it fights on its own now")
        S.user, S.engage, S.followAt, S.A.x = nil, nil, nil, nil
        S.userGaveUp = true
        if S.on then walkerFreeze(false) end
        return
    end
    if u then
        -- a heartbeat, so a chip the game restarts can take its user back
        if S.t >= (S.userBeatT or 0) then
            S.userBeatT = S.t + 1
            local T, k = FL.shared(), tostring(u.rootId)
            local q = T[k]
            if type(q) ~= "table" then q = {}; T[k] = q end
            q.beat, q.key = (q.beat or 0) + 1, S.key
        end
        return
    end
    if S.userGaveUp then return end
    -- after a restart: a user whose heartbeat has stopped belongs to this chip's old self
    local T = FL.shared()
    if not S.adoptSeen then
        S.adoptSeen, S.adoptT = {}, S.t + 3
        for k, q in pairs(T) do if type(q) == "table" then S.adoptSeen[k] = q.beat end end
    end
    if S.t < S.adoptT then return end
    if not S.adoptDone then
        S.adoptDone = true
        for k, q in pairs(T) do
            if type(q) == "table" and q.key ~= S.key and S.adoptSeen[k] ~= nil and S.adoptSeen[k] == q.beat then
                T[k] = nil
                local id = tonumber(k)
                if id and FL.bind(ent(id)) then log("[Stand] restarted: took back its user"); return end
            end
        end
    end
    if not (spawn and spawn.create) then S.userGaveUp = true; return end
    if S.userReq and S.t - S.userReqT < CONFIG.USER_SPAWN_RETRY then return end
    if (S.userTries or 0) >= CONFIG.USER_SPAWN_TRIES then
        S.userGaveUp = true
        log("[Stand] the game did not give it a user: it fights on its own")
        return
    end
    S.userTries = (S.userTries or 0) + 1
    local x, y = camPos()
    local ok, req = pcall(spawn.create, CONFIG.MELON_ALIAS, x + CONFIG.USER_SPAWN[1], y + CONFIG.USER_SPAWN[2])
    if ok then S.userReq, S.userReqT = tostring(req), S.t
    else log("[Stand] spawn.create failed: " .. tostring(req)) end
end
-- where it floats: behind its user, in front of the target it fights, or where a hop put it
function FL.place()
    local u = S.user
    local ux, uy = getPos(u.core)
    if not (fin(ux) and fin(uy)) then return end
    if u.lx and S.dt > 0 then
        local v = (ux - u.lx) / S.dt
        if abs(v) > 0.6 then u.face = (v > 0) and 1 or -1 end
    end
    u.lx, u.x, u.y = ux, ux, uy
    local tx, ty
    if S.followAt and S.t < S.followAt.t then
        tx, ty = S.followAt.x, S.followAt.y
    elseif S.engage then
        tx, ty = S.engage.x, S.engage.y
    else
        S.followAt = nil
        tx = ux - u.face * CONFIG.FOLLOW_OFFSET[1]
        ty = uy + CONFIG.FOLLOW_OFFSET[2] + CONFIG.FLOAT_BOB * sin(S.t * 2.1)
        if not S.act then S.face = u.face end
    end
    do  -- it can only float inside a sphere of LEASH metres around its user's chest
        local cy = uy + CONFIG.FOLLOW_OFFSET[2]
        local dx, dy = tx - ux, ty - cy
        local d = sqrt(dx * dx + dy * dy)
        if d > CONFIG.LEASH then tx, ty = ux + dx * CONFIG.LEASH / d, cy + dy * CONFIG.LEASH / d end
    end
    if S.faceHold and S.t < S.faceHold.t and not S.engage then S.face = S.faceHold.f end
    if not fin(S.A.x) or abs(tx - S.A.x) > 25 or abs(ty - S.A.y) > 25 then S.A.x, S.A.y = tx, ty end
    local k = perTick(CONFIG.FOLLOW_SPEED, S.dt)
    S.A.x = S.A.x + (tx - S.A.x) * k
    S.A.y = S.A.y + (ty - S.A.y) * k
    S.P.A.x, S.P.A.y, S.P.face = S.A.x, S.A.y, S.face
end
-- fighting for its user: it goes out to whatever comes close to the user and beats it down
function FL.ai()
    local u = S.user
    if not (u and fin(u.x)) then return end
    local manual = S.t - S.joyT < CONFIG.JOY_HOLD
    if S.threat and not POWERS_DO.shielded() and not (S.act and S.act.safe) then useRole("defend") end
    local function leash(x) return clamp(x, u.x - CONFIG.LEASH, u.x + CONFIG.LEASH) end
    if manual then
        -- the stick sends the stand out from its user
        local jx = S.joyX or 0
        if abs(jx) > 0.2 then
            S.face = (jx > 0) and 1 or -1
            S.engage = { x = leash(S.A.x + jx * 1.5), y = u.y + 0.4 }
        end
        return
    end
    if not S.auto or S.act or (S.queue or 0) > 0 then return end
    -- the target picked with TARGET first, else the nearest living thing to its user
    local best, bd
    local selR = SYS.selected and SYS.selected()
    if selR and selR.x then best, bd = selR, sqrt((selR.x - u.x) ^ 2 + (selR.y - u.y) ^ 2) end
    for _, R in pairs(best and {} or S.life.roots) do
        if R.x and not R.dead then
            local d = sqrt((R.x - u.x) ^ 2 + (R.y - u.y) ^ 2)
            if d <= CONFIG.FOLLOW_ENGAGE and (not bd or d < bd) then best, bd = R, d end
        end
    end
    if best then
        S.lastTarget = best
        local side = (best.x >= u.x) and 1 or -1
        S.face = side
        S.engage = { x = leash(best.x - side * CONFIG.ATTACK_DIST * 0.9), y = best.y + 0.25 }
        local reach = abs(best.x - S.A.x) <= CONFIG.ATTACK_DIST + 0.45 and abs(best.y - S.A.y) < 1.6
        if reach and S.t >= S.cd.attack then
            if (S.life.close or 0) >= 3 and not POWERS_DO.shielded() and useRole("surrounded") then return end
            local L = S.life
            local canCatch = L.near == best and L.nearD and L.nearD <= CONFIG.BARRAGE_CATCH
            if S.t >= S.cd.barrage and canCatch then startBarrage() else startCombo() end
            log("[Stand] " .. S.why)
        end
        return
    end
    S.engage = nil
    if S.lastTarget then
        S.lastTarget = nil
        S.poseT, S.poseN = S.t + CONFIG.POSE_TIME, math.random(1, 2)
        log("[Stand] its target is down")
    end
end
-- floating: legs hang loose, arms folded, it leans into where it is going
local function animFloat(P, t)
    local b = sin(t * 2.1)
    local P2 = P.pose
    armSet(P2.armF, 18 + 6 * b, 70); armSet(P2.armB, 10 + 4 * b, 60)
    legSet(P2.legF, 14 + 3 * b, -38); legSet(P2.legB, 4 + 3 * b, -30)
    local tx = (S.engage and S.engage.x) or S.A.x
    if fin(tx) and fin(S.A.x) then P2.lean = -4 + clamp((tx - S.A.x) * S.face * 6, -4, 10) else P2.lean = -4 end
end

---------------------------------------------------------------------
local function aiStep()
    S.move = 0
    if SYS.aiHold and SYS.aiHold() then return end
    if S.on and S.user then FL.ai(); return end
    if not S.on or not fin(S.A.x) then return end
    local manual = S.t - S.joyT < CONFIG.JOY_HOLD
    -- it always defends itself
    if S.threat and not POWERS_DO.shielded() and not (S.act and S.act.safe) then
        if not useRole("defend") and S.auto and not manual then useRole("escape") end
    end
    if manual then
        S.move = (S.joyX or 0) * CONFIG.RUN_SPEED
        if abs(S.move) > 0.2 then S.face = (S.move > 0) and 1 or -1 end
        return
    end
    if not S.auto or S.act or (S.queue or 0) > 0 then return end
    local L = S.life
    local R = L.near
    if R and L.nearD and L.nearD <= CONFIG.ENGAGE_RANGE and R.x then
        S.lastTarget = R
        S.wanderX = nil
        local dx, dy = R.x - S.A.x, R.y - S.A.y
        local adx, side = abs(dx), (dx >= 0) and 1 or -1
        S.face = side
        if adx > CONFIG.ATTACK_DIST + 0.15 then
            if (adx > CONFIG.CHASE_FAR or abs(dy) > CONFIG.CHASE_HIGH) and useRole("chase") then return end
            S.move = side * ((adx > 4) and CONFIG.RUN_SPEED or CONFIG.WALK_SPEED)
            if math.random() < 0.01 then useRole("approach") end
        elseif S.t >= S.cd.attack then
            if (L.close or 0) >= 3 and not POWERS_DO.shielded() and useRole("surrounded") then return end
            if S.t >= S.cd.barrage and (S.combos or 0) >= 2 and math.random() < 0.4 then startBarrage()
            elseif math.random() < 0.25 and useRole("extra") then
            else startCombo() end
            log("[Stand] " .. S.why)
        end
        return
    end
    -- nobody to fight: a pose after a win, a stroll now and then
    if S.lastTarget then
        S.lastTarget = nil
        S.poseT, S.poseN = S.t + CONFIG.POSE_TIME, math.random(1, 2)
        log("[Stand] its target is down")
    end
    if S.t < S.poseT then return end
    if CONFIG.WANDER then
        if not S.wanderX and S.t >= S.wanderT then S.wanderX, S.wander0 = S.A.x + rand(-3.5, 3.5), S.t end
        if S.wanderX then
            local d = S.wanderX - S.A.x
            if abs(d) < 0.25 or S.t - S.wander0 > 6 then
                S.wanderX, S.wanderT = nil, S.t + rand(4, 9)
            else
                S.move = ((d > 0) and 1 or -1) * CONFIG.WALK_SPEED * 0.55
                S.face = (d > 0) and 1 or -1
            end
        end
    end
    if S.move == 0 and S.t - S.lastMoveT > CONFIG.POSE_AFTER and S.t > S.poseT + 4 then
        S.poseT, S.poseN = S.t + CONFIG.POSE_TIME, math.random(1, 2)
    end
end
-- which animation plays when no move is being made
local function animStep()
    local P, W = S.P, S.walker
    if not (P and W) then return end
    local L = S.life
    if L.near and L.nearD and L.nearD < CONFIG.LOOK_RANGE and L.near.x then lookAt(P, L.near.x, L.near.y)
    else lookAt(P, nil, nil) end
    if S.act then return end
    if S.user then
        if POWERS_DO.anim(P) then
        elseif S.t < S.poseT then animPose(P, S.poseN)
        else animFloat(P, S.t) end
        return
    end
    local sp = W.vx or 0
    if abs(sp) > 0.35 then animWalk(P, sp); S.lastMoveT = S.t
    elseif POWERS_DO.anim(P) then
    elseif S.t < S.poseT then animPose(P, S.poseN)
    else animIdle(P, S.t) end
end

---------------------------------------------------------------------
-- 19. STAND (out / away) and RESET
---------------------------------------------------------------------
-- STAND: it never pops in or out. Summoning: its parts fade in one after another from the chest out,
-- dismissing: the reverse. It will not go away in the middle of a move: it waits for the move to end.
local function setOn(on)
    if S.dead then return end
    if S.summon then return end                     -- already appearing or going away
    if on then
        if S.on then return end
        S.on = true
        if not S.user then walkerFreeze(false) end
        S.P.hidden, S.P.alpha, S.P.reveal = false, CONFIG.STAND_ALPHA, 0
        S.summon = { dir = 1, t0 = S.t }
        if fin(S.A.x) then
            riftAt(S.A.x, S.A.y - 0.15, CONFIG.SUMMON_TIME + 0.3, 2.5)
            motesAt(S.A.x, S.A.y - 0.2, 8, CONFIG.PURPLE, 0.8, 1.2)
            ringAt(S.A.x, S.A.y - 0.2, 0.5, 2.4, CONFIG.PURPLE)
        end
        playCues(CONFIG.CUE_SUMMON)
        log("[Stand] summoning")
    else
        if not S.on then return end
        if S.act or (S.queue or 0) > 0 or S.queueHeavy then
            S.dismissWanted = true
            log("[Stand] it will go away when this move ends")
            return
        end
        S.dismissWanted, S.pending, S.queue, S.queueHeavy = nil, nil, 0, false
        POWERS_DO.each("stop", false)
        S.summon = { dir = -1, t0 = S.t }
        if fin(S.A.x) then riftAt(S.A.x, S.A.y - 0.15, CONFIG.DISMISS_TIME + 0.2, 2.5) end
        playCues({ "riftClose" })
        log("[Stand] going away")
    end
end
local function summonStep()
    if S.dismissWanted and not S.act and (S.queue or 0) == 0 and not S.queueHeavy then setOn(false) end
    local M = S.summon
    if not M then return end
    local T = (M.dir > 0) and CONFIG.SUMMON_TIME or CONFIG.DISMISS_TIME
    local k = clamp((S.t - M.t0) / max(T, 0.01), 0, 1)
    local P = S.P
    local a = (M.dir > 0) and k or (1 - k)
    P.reveal = a * 1.4
    P.jitter = 0.05 * (1 - a)
    if fin(S.A.x) and S.frame % 3 == 0 then
        motesAt(S.A.x + rand(-0.3, 0.3), S.A.y + rand(-1.0, 0.5), 1, CONFIG.PURPLE, 0.4, 1.2)
    end
    if k < 1 then return end
    S.summon, P.jitter, P.reveal = nil, 0, nil
    if M.dir < 0 then
        S.on = false
        P.hidden = true
        posePuppet(P)
        walkerFreeze(true)
        log("[Stand] the stand is away")
    else
        if fin(S.A.x) then flashAt(S.A.x, S.A.y, 1.4, CONFIG.PURPLE) end
        log("[Stand] the stand is out")
    end
end
local function resetAll()
    if S.dead then
        -- a dead stand comes back only with a living user: a dead or missing one is let go and a new melon spawns
        S.dead = nil
        if S.user then S.user = nil end
        S.userGaveUp, S.userTries, S.userReq, S.adoptDone = nil, 0, nil, true
    end
    S.act, S.queue, S.queueHeavy, S.pending, S.summon, S.dismissWanted, S.clash, S.sel = nil, 0, false, nil, nil, nil, nil, nil
    if S.P then S.P.alpha, S.P.reveal, S.P.jitter, S.P.tint = CONFIG.STAND_ALPHA, nil, 0, { 1, 1, 1 } end
    POWERS_DO.each("stop", true)
    for k in pairs(S.cd) do S.cd[k] = 0 end
    S.face, S.auto, S.poseT, S.wanderX, S.combos = 1, CONFIG.AUTO_START, 0, nil, 0
    if S.P then S.P.pose, S.P.hidden = newPose(), false end
    S.on = false
    setOn(true)
    local W = S.walker
    if W and isValid(W.e) then
        local cx, cy = camPos()
        walkerPlace(W.e, cx + CONFIG.SPAWN_OFFSET[1], cy + CONFIG.SPAWN_OFFSET[2])
        W.x, W.y, W.vx, W.vy = cx, cy + CONFIG.SPAWN_OFFSET[2], 0, 0
        S.A.x = nil
    end
    S.engage, S.followAt = nil, nil
    if S.user then walkerFreeze(true) end
    log("[Stand] reset")
end
