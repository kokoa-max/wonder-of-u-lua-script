
---------------------------------------------------------------------
-- 10. SPEECH: your bubbles above his head, with a low raspy voice
---------------------------------------------------------------------
local function talkStart(name)
    local T = S.talk
    if T.cur and T.cur ~= name then sprHide(S.sayCar[T.cur]) end
    T.cur, T.t0, T.last = name, S.t, name
    T.endT = S.t + (CONFIG.SAY_TIME[name] or 1.5)
    playSound(CONFIG.SND_SAY[name])
end
say = function(name)
    if not CONFIG.TALK_ON or not S.sayCar[name] or S.form ~= "emperor" then return end
    local T = S.talk
    if T.cur or #T.q > 0 then
        if #T.q < 2 and T.q[#T.q] ~= name and T.cur ~= name then T.q[#T.q + 1] = name end
        return
    end
    if T.last == name and S.t - T.endT < 3 then return end
    talkStart(name)
end
local function talkStep()
    local T = S.talk
    if not T.cur then
        if #T.q > 0 and S.t - T.endT > 0.25 then talkStart(table.remove(T.q, 1)) end
        return
    end
    local c = S.sayCar[T.cur]
    if S.t > T.endT or not c or S.form ~= "emperor" then if c then sprHide(c) end; T.cur = nil; return end
    local t, K = S.t - T.t0, V.K / 2.2
    local pop = 1
    if t < 0.16 then local q = t / 0.16; pop = 0.6 + 0.4 * q end
    local left = T.endT - S.t
    if left < 0.15 then pop = pop * max(0.2, left / 0.15) end
    local hx, hy = headPos()
    local px = CONFIG.SAY_PX[T.cur] or { 180, 70 }
    local scl = CONFIG.BUBBLE_PX / TEXEL * pop
    if c.sx ~= scl then c.sx, c.sy = scl, scl; setScale(c.e, scl, scl) end
    sprMove(c, hx + S.face * 0.25 * K, hy + S.bob + CONFIG.BUBBLE_UP * K + px[2] * CONFIG.BUBBLE_PX * pop * 0.5, 0)
    sprShow(c)
    if S.skinBase and c.rk ~= 40 then c.rk = 40; pcall(c.e.setSortingLayer, c.e, S.skinBase[1], S.skinBase[2] + 40) end
end

---------------------------------------------------------------------
-- 11. EFFECTS: dust and a roach at each step, a brown haze and flying roaches around him
---------------------------------------------------------------------
trailStep = function(x, y)
    if not CONFIG.TRAIL_ON or S.form ~= "emperor" then return end
    local c = take("dust")
    if c then S.dust[#S.dust + 1] = { c = c, x = x - S.face * 0.2, y = y + 0.1, vx = -S.face * rand(0.5, 1.1), t0 = S.t,
                                      life = rand(1.8, 2.8), s = rand(0.55, 0.85), flip = math.random() < 0.5 } end
    local r = take("trail")
    if r then S.trail[#S.trail + 1] = { c = r, x = x, y = y + 0.03, dir = (math.random() < 0.5) and 1 or -1, t0 = S.t,
                                        life = rand(2.5, 4.5), ph = math.random() * 6 } end
end
local function updateTrail(dt)
    local keep = {}
    for i = 1, min(#S.dust, CONFIG.N_DUST) do
        local D = S.dust[i]
        local a = (S.t - D.t0) / D.life
        if a >= 1 then give(D.c)
        else
            D.vx = D.vx * (1 - min(1, dt * 1.5))
            D.x = D.x + D.vx * dt
            local g = 1 + 1.4 * a
            local w = D.s * g * (D.flip and -1 or 1)
            if (i + S.frame) % 2 == 0 then sprDraw(D.c, D.x + 0.1 * sin(S.t * 2 + D.t0), D.y + 0.22 * a * a * 2, 0, w, D.s * g * 0.75, 0.9 * (1 - a)) end
            keep[#keep + 1] = D
        end
    end
    for i = CONFIG.N_DUST + 1, #S.dust do give(S.dust[i].c) end
    S.dust = keep
    keep = {}
    for i = 1, min(#S.trail, CONFIG.N_TRAIL) do
        local R = S.trail[i]
        if S.t - R.t0 > R.life then give(R.c)
        else
            R.x = R.x + R.dir * 2.4 * dt
            local L = 0.24
            if (i + S.frame) % 2 == 0 then sprDraw(R.c, R.x, R.y + abs(sin(S.t * 40 + R.ph)) * 0.02, 0, L * R.dir, L * 0.5, 1) end
            keep[#keep + 1] = R
        end
    end
    for i = CONFIG.N_TRAIL + 1, #S.trail do give(S.trail[i].c) end
    S.trail = keep
end
local function auraClear()
    for i = 1, #S.aura do give(S.aura[i].c) end
    for i = 1, #S.flies do give(S.flies[i].c) end
    S.aura, S.flies = {}, {}
end
local function auraStep(dt)
    if not CONFIG.AURA_ON or S.form ~= "emperor" or S.tf then auraClear(); return end
    local Hh = CONFIG.RIG.head[2] * U
    -- haze: puffs rise from his feet to his head and thin out, then start again
    if #S.aura < CONFIG.N_AURA then
        local c = take("aura")
        if c then S.aura[#S.aura + 1] = { c = c, t0 = S.t - rand(0, 4), life = rand(3, 5), side = rand(-1, 1),
                                          s = rand(0.26, 0.42), ph = math.random() * 6 } end
    end
    for i = 1, #S.aura do
        local P = S.aura[i]
        local a = (S.t - P.t0) / P.life
        if a >= 1 then P.t0, a = S.t, 0 end
        local w = Hh * 0.35 * P.side
        local sz = Hh * P.s * (0.8 + 0.6 * a)
        if (i + S.frame) % 3 == 0 then sprDraw(P.c, V.ax + w + 0.15 * sin(S.t * 0.8 + P.ph), V.ay + Hh * a, (S.t * 10 + P.ph * 30) % 360, sz, sz,
                CONFIG.AURA_ALPHA * sin(pi * a)) end
    end
    -- flies: roaches circling around him
    if #S.flies < CONFIG.N_FLY then
        local c = take("fly")
        if c then S.flies[#S.flies + 1] = { c = c, a = math.random() * 2 * pi, r = rand(0.45, 0.8), sp = rand(0.9, 1.8),
                                            h = rand(0.25, 0.95), x = V.ax, y = V.ay } end
    end
    for i = 1, #S.flies do
        local F = S.flies[i]
        F.a = F.a + F.sp * dt
        local tx, ty = V.ax + cos(F.a) * F.r * Hh, V.ay + F.h * Hh + sin(F.a * 2) * 0.15
        local k = min(1, dt * 3)
        F.x, F.y = F.x + (tx - F.x) * k, F.y + (ty - F.y) * k
        local dir = (-sin(F.a) >= 0) and 1 or -1
        local flap = 0.7 + 0.3 * abs(sin(S.t * 38 + F.a))
        if (i + S.frame) % 2 == 0 then sprDraw(F.c, F.x, F.y, 0, 0.28 * dir, 0.28 * 0.66 * flap, 1) end
    end
end

---------------------------------------------------------------------
-- 12. TRANSFORMATION: a cocoon of smoke and roaches; his body builds from the feet up (back: head first)
---------------------------------------------------------------------
local function tfStart(dir)
    if S.tf or not S.melon then return false end
    auraClear()
    local T = { dir = dir, t0 = S.t, hide = (dir < 0), puffs = {}, roaches = {} }
    for k = 1, 6 do
        local c = take("puff")
        if c then T.puffs[#T.puffs + 1] = { c = c, a = k * pi / 3, s = rand(0.8, 1.3) } end
    end
    for k = 1, 12 do
        local c = take("roach")
        if c then T.roaches[#T.roaches + 1] = { c = c, a = k * pi / 6, h = rand(0, 1), sp = rand(2.5, 4) } end
    end
    S.tf = T
    playSound(CONFIG.SND_TF)
    return true
end
local function tfEnd()
    local T = S.tf
    if not T then return end
    for i = 1, #T.puffs do give(T.puffs[i].c) end
    for i = 1, #T.roaches do give(T.roaches[i].c) end
    S.tf = nil
end
local function tfStep()
    local T = S.tf
    if not T then return end
    local q = (S.t - T.t0) / CONFIG.TF_TIME
    if q >= 1 then
        S.form = (T.dir > 0) and "emperor" or "melon"
        tfEnd()
        if S.form == "emperor" then say("march") end
        return
    end
    T.hide = (T.dir > 0 and q >= 0.5) or (T.dir < 0 and q < 0.5)
    local Hh = CONFIG.RIG.head[2] * U
    local close = (q < 0.8) and (1 - 0.5 * q) or (0.6 + 4 * (q - 0.8))       -- closes in, then bursts open
    local fade = (q < 0.8) and min(1, q * 4) or max(0, 1 - (q - 0.8) * 5)
    for i = 1, #T.puffs do
        local P = T.puffs[i]
        local a = P.a + S.t * 2.2
        local r = Hh * 0.34 * close
        local sz = Hh * 0.45 * P.s
        sprDraw(P.c, V.ax + cos(a) * r, V.ay + Hh * (0.25 + 0.5 * ((i % 3) / 2)) + sin(a) * 0.1, a * 40, sz, sz, 0.8 * fade)
    end
    for i = 1, #T.roaches do
        local R = T.roaches[i]
        local a = R.a + S.t * R.sp
        local h = (R.h + S.t * 0.4) % 1
        sprDraw(R.c, V.ax + cos(a) * Hh * 0.3 * close, V.ay + h * Hh, math.deg(a), 0.3 * ((sin(a) > 0) and 1 or -1), 0.15, fade)
    end
end

---------------------------------------------------------------------
-- 13. CONTROLS: buttons and joystick read from the panel, jump, auto
---------------------------------------------------------------------
local PAD = { els = nil, t = -99, dead = false, order = {}, joy = nil }
local function padElements()
    if PAD.els and (next(PAD.els) or S.t - PAD.t < 3) then return end
    PAD.t, PAD.els, PAD.order, PAD.joy = S.t, {}, {}, nil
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
                local t = string.lower((typ or "") .. " " .. nm .. " " .. (eid or ""))
                if string.upper(nm) == string.upper(CONFIG.JOY_NAME) then PAD.joy = key
                elseif string.find(t, "joy", 1, true) or string.find(t, "stick", 1, true) then
                    PAD.joy = PAD.joy or key
                elseif string.find(t, "button", 1, true) then PAD.order[#PAD.order + 1] = key end
            end
        end
    end
end
local function padValue(el, gate)
    local UI = uicontrol or UIControl
    local id = devId(CONFIG.PAD_INPUT)
    if PAD.dead or not el or not id or type(UI) ~= "table" or type(UI.getValue) ~= "function" then return nil end
    local ok, a, b = pcall(UI.getValue, id, el, gate)
    if not ok then PAD.dead = true; log("[Roach] the panel cannot be read: buttons off"); return nil end
    return a, b
end
local function btn(gate)
    local el = PAD.els and PAD.els[string.upper(CONFIG.BUTTON_NAMES[gate] or gate)]
    if not el and PAD.order then
        for i, g in ipairs(CONFIG.BUTTON_ORDER) do if g == gate then el = PAD.order[i]; break end end
    end
    local v = padValue(el, "Button is down")
    local down = (fin(v) and v > 0.5) or v == true
    local was = S.buttons[gate] == true
    S.buttons[gate] = down
    return down and not was
end
local function vec2(a, b)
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
local function joyRead()
    if not PAD.joy then return 0, 0 end
    local x, y = vec2(padValue(PAD.joy, "Joystick Direction"))
    return clamp(x, -1, 1), clamp(y, -1, 1)
end
-- walking: every part of the hidden melon gets the same sideways speed (the legs cannot drag him)
local function drive(want, k)
    local m = S.melon
    if S.frame % 3 ~= 0 then return end            -- a speed lasts: every 3rd tick is enough
    local cvx = getVel(m.core)
    if abs(want - cvx) < 0.08 then return end      -- already at that speed: send nothing
    for i = 1, min(#m.parts, 24) do
        local p = m.parts[i]
        local vx, vy = getVel(p)
        if abs(want - vx) >= 0.08 then setVel(p, vx + (want - vx) * min(1, k * 1.5), vy) end
    end
end
local function doJump()
    if S.air or S.t < S.jumpReady then return false end
    local m = S.melon
    local _, vy = getVel(m.core)
    if abs(vy) > 1.5 then return false end
    for i = 1, min(#m.parts, 24) do
        local p = m.parts[i]
        local pvx = getVel(p)
        setVel(p, pvx, CONFIG.JUMP_SPEED)
    end
    S.air = { t0 = S.t, tuck = 0, fell = false, calm = 0 }
    S.jumpReady = S.t + CONFIG.JUMP_COOLDOWN
    playSound(CONFIG.SND_JUMP)
    return true
end
local function airStep()
    local A = S.air
    if not A then return end
    A.tuck = min(1, A.tuck + S.dt * 6)
    local _, vy = getVel(S.melon.core)
    if vy < -0.5 then A.fell = true end
    if abs(vy) < 0.3 then A.calm = A.calm + S.dt else A.calm = 0 end
    if (A.fell and abs(vy) < 0.6 and S.t - A.t0 > 0.15) or A.calm > 0.5 or S.t - A.t0 > CONFIG.JUMP_MAX_AIR then
        S.air = nil
        playSound(CONFIG.SND_LAND)
    end
end
local function controlStep()
    local x, y = joyRead()
    local J = S.joy
    local up = CONFIG.JOY_UP_JUMPS and y > CONFIG.JOY_UP and abs(y) > abs(x) * 0.8
    if up and not J.up then doJump() end
    J.up = up
    if abs(x) < CONFIG.JOY_DEAD then
        if J.held then J.held = false; J.stopT = S.t + 0.25 end
        if S.t < J.stopT and not S.air then drive(0, 0.4) end
        return
    end
    J.held, S.joyT = true, S.t
    drive(x * CONFIG.JOY_SPEED, perTick(S.air and CONFIG.JOY_ACCEL * 0.4 or CONFIG.JOY_ACCEL, S.dt))
    if not S.stab then S.face = (x > 0) and 1 or -1; S.turnHold = S.t + 0.3 end
end
local function autoStep()
    if not S.auto then return end
    local manual = S.t - S.joyT < CONFIG.JOY_HOLD
    local R, d = nearestLiving()
    if not R then
        S.marchTarget = nil
        if CONFIG.WANDER and not manual then
            local W = S.wander
            if S.t >= W.t then
                W.t = S.t + rand(2.5, 6)
                W.v = (math.random() < 0.3) and 0 or (((math.random() < 0.5) and -1 or 1) * CONFIG.WALK_SPEED * 0.6)
                if W.v ~= 0 and S.t >= S.turnHold then S.face = (W.v > 0) and 1 or -1 end
            end
            drive(W.v, perTick(0.3, S.dt))
        end
        if S.t >= (S.idleSwarmT or 0) then           -- something left to eat (bodies, objects)
            S.idleSwarmT = S.t + 1
            doSwarm()
        end
        return
    end
    if R ~= S.marchTarget and d > CONFIG.KEEP_DIST + 1 then S.marchTarget = R; say("march") end
    local dir = (R.x > V.ax) and 1 or -1
    if not manual then
        if S.t >= S.turnHold and not S.stab and not S.slam then S.face = dir end
        if d > CONFIG.KEEP_DIST and not S.stab and not S.slam then drive(dir * CONFIG.WALK_SPEED, perTick(0.3, S.dt)) end
    end
    doSwarm()
    -- he takes turns: a grab-slam, then a stab
    if not S.stab and not S.slam then
        if S.lastMove ~= "slam" and d < CONFIG.AUTO_SLAM_DIST and S.t >= (S.cd.slam or 0) then
            if startSlam() then S.lastMove = "slam" end
        elseif d < CONFIG.AUTO_STAB_DIST and S.t >= S.cd.stab then
            if startStab() then S.lastMove = "stab" end
        end
    end
    if d < CONFIG.AUTO_SPIT_DIST and not S.stab then doSpray() end
    if d < CONFIG.AUTO_MIASMA_DIST then doCloud() end
end
local function readButtons()
    padElements()
    local B = CONFIG.BUTTONS
    local tf, sw, sb, sp, mi, au, tu, ju =
        btn(B.transform), btn(B.swarm), btn(B.stab), btn(B.spit), btn(B.miasma), btn(B.auto), btn(B.turn), btn(B.jump)
    local sl = btn(B.slam)
    if au then S.auto = not S.auto; playSound(CONFIG.SND_AUTO); log("[Roach] auto " .. (S.auto and "ON" or "OFF")) end
    if not S.melon then return end
    if tf and not S.tf then S.tfPending = false; tfStart((S.form == "emperor") and -1 or 1) end
    if S.form ~= "emperor" or S.tf then return end
    if tu then S.face = -S.face; S.turnHold = S.t + 2 end
    if ju then doJump() end
    if sw and not doSwarm() then log("[Roach] swarm: cooling down or nothing to eat") end
    if sp then doSpray() end
    if mi then doCloud() end
    if sb then startStab(); log("[Roach] stab: " .. tostring(S.stabWhy)) end
    if sl then startSlam(); log("[Roach] slam: " .. tostring(S.slamWhy)) end
end

---------------------------------------------------------------------
-- 14. MAIN LOOP: every system in its own pcall, so one failing part never stops the rest
---------------------------------------------------------------------
local function run(name, f, a)
    local ok, err = pcall(f, a)
    if not ok then
        local E = S.err[name]
        if not E then E = { n = 0, t = -99 }; S.err[name] = E end
        E.n = E.n + 1
        if S.t - E.t >= 5 then
            E.t = S.t
            log("[Roach][error] " .. name .. " (" .. E.n .. "x): " .. tostring(err))
        end
    end
end
local function hideAll()
    auraClear()
    for i = 1, #S.dust do give(S.dust[i].c) end
    for i = 1, #S.trail do give(S.trail[i].c) end
    S.dust, S.trail = {}, {}
end
-- effects and background work: run in turn, each only while the tick still has room (CALL_BUDGET);
-- the starting point rotates, so none of them is always the one left out
local LOW = {
    { name = "roaches", f = function(dt) updateRoaches(dt) end },
    { name = "blood",   f = function(dt) updateBlood(dt) end },
    { name = "spit",    f = function(dt) updateDrops(dt) end },
    { name = "miasma",  f = function() updateClouds() end },
    { name = "auto",    f = function() autoStep() end, every = 0.06, emperor = true },
    { name = "map",     f = function() lifeStep() end },
    { name = "tracking", f = function() lifeUpdate() end },
    { name = "trail",   f = function(dt) updateTrail(dt) end },
    { name = "aura",    f = function(dt) auraStep(dt) end },
}
local LAST = {}
local function runLow(emperor)
    local n = #LOW
    local start = S.frame % n
    for j = 0, n - 1 do
        if over() then S.skipped = (S.skipped or 0) + 1; break end
        local L = LOW[(start + j) % n + 1]
        if emperor or not L.emperor then
            local last = LAST[L.name] or (S.t - 1)          -- never run yet: due now
            if S.t - last >= (L.every or 0) then
                LAST[L.name] = S.t
                S.runs[L.name] = (S.runs[L.name] or 0) + 1
                run(L.name, L.f, clamp(S.t - last, 0.001, 0.25))
            end
        end
    end
end
local function tick()
    BUD.n = 0
    local t = now()
    local prev = S.t
    S.t = t or (S.t + 0.033)
    S.dt = clamp(S.t - prev, 0.001, 0.1)
    if not S.key then S.key = tostring(math.random(1, 1e9)) end
    S.frame = S.frame + 1
    run("sprites", carrierScan)
    run("claims", refreshClaims)
    run("emperors", registerEmperor)
    local have = ensureMelon()
    run("buttons", readButtons)                    -- every tick, so even a quick tap is never missed
    if have then
        local emperor = (S.form == "emperor") and not S.tf
        if S.tfPending and next(S.skin) ~= nil and S.cscan.done then S.tfPending = false; tfStart(1) end
        if emperor then run("joystick", controlStep); run("jump", airStep) else S.air = nil end
        run("frame", frame)
        if S.form == "emperor" or S.tf then run("legs", legPose, S.dt) end
        run("pose", rigPose)
        run("stab", updateStab)
        run("slam", updateSlam)
        run("body", skinDraw)
        run("speech", talkStep)
        run("transform", tfStep)
        runLow(emperor)
        if emperor and S.auto and not S.talk.cur and S.t >= S.talk.nextT then
            S.talk.nextT = S.t + rand(CONFIG.CHATTER[1], CONFIG.CHATTER[2])
            say(CONFIG.SAY_LINES[math.random(1, #CONFIG.SAY_LINES)])
        end
    else
        run("hide", hideAll)
    end
    run("broom", staffStep)
    run("sound", updateSound)
end

function OnInit() log("[Roach] Roach Emperor v2 loaded") end
function OnTick()
    local ok, err = pcall(tick)
    if not ok then log("[Roach][error] tick: " .. tostring(err)) end
end
function OnDestroy()
    pcall(function()
        for i = 1, #S.allCar do pcall(sprHide, S.allCar[i]) end
        local cl = claims()
        for i = 1, #S.allCar do cl[S.allCar[i].e._id] = nil end
        if S.key then emperors()[S.key] = nil end
        for v = 1, 3 do mact(devId(VOICE_INPUTS[v]), false) end
        if S.melon then local r = Entity(S.melon.rootId); pcall(r.delete, r) end
        if S.staff and S.staff.rid then local r = Entity(S.staff.rid); pcall(r.delete, r) end
    end)
end
