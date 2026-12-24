
---------------------------------------------------------------------
-- 9. POWERS
---------------------------------------------------------------------
-- BLOOD: red drops fly out of a wound, fall, splat on the ground and fade
local function bloodDrop(x, y, vx, vy, gy)
    if not CONFIG.BLOOD_ON then return end
    local c = take("blood")
    if not c then return end
    S.blood[#S.blood + 1] = { c = c, x = x, y = y, vx = vx, vy = vy, gy = gy or (y - 3), t0 = S.t,
                              s = CONFIG.BLOOD_SIZE * rand(0.6, 1.3), st = "fly" }
end
-- the ground under a victim: its lowest part
local function groundUnder(R, y)
    local lo = y
    if R then
        for i = 1, min(#R.parts, CONFIG.MAX_PARTS) do
            local p = R.parts[i]
            if not S.gone[p._id] then local _, py = getPos(p); if py and (not lo or py < lo) then lo = py end end
        end
    end
    return (lo or 0) - 0.1
end
-- a spurt, then the wound keeps pouring for a while
local function bleed(e, R, burst, dir)
    if not CONFIG.BLOOD_ON or not e then return end
    local x, y = getPos(e)
    if not x then return end
    local gy = groundUnder(R, y)
    for k = 1, burst or 0 do
        local a = math.rad(rand(20, 160))
        local sp = CONFIG.BLOOD_SPEED * rand(0.4, 1.1)
        bloodDrop(x, y, cos(a) * sp + (dir or 0) * rand(0.5, 2), sin(a) * sp, gy)
    end
    if #S.bleeds < 4 then S.bleeds[#S.bleeds + 1] = { e = e, gy = gy, untilT = S.t + CONFIG.BLOOD_TIME, nextT = S.t } end
end
local function updateBlood(dt)
    -- wounds that pour
    local keepW = {}
    for i = 1, #S.bleeds do
        local W = S.bleeds[i]
        if S.t < W.untilT and not S.gone[W.e._id] then
            if S.t >= W.nextT then
                W.nextT = S.t + CONFIG.BLOOD_POUR
                local x, y = getPos(W.e)
                if x then
                    local vx, vy = getVel(W.e)
                    bloodDrop(x + rand(-0.06, 0.06), y, vx * 0.5 + rand(-0.8, 0.8), vy * 0.5 + rand(-0.5, 1.2), W.gy)
                end
            end
            keepW[#keepW + 1] = W
        end
    end
    S.bleeds = keepW
    -- the drops
    if #S.blood == 0 then return end
    local keep = {}
    for i = 1, min(#S.blood, CONFIG.N_BLOOD) do
        local B = S.blood[i]
        if over() and i > 4 then keep[#keep + 1] = B else
        local done = false
        if B.st == "fly" then
            B.vy = B.vy - CONFIG.BLOOD_GRAVITY * dt
            B.x, B.y = B.x + B.vx * dt, B.y + B.vy * dt
            if B.y <= B.gy then B.y, B.st, B.t0 = B.gy, "splat", S.t
            elseif S.t - B.t0 > 4 then done = true end
            if not done and (i + S.frame) % 2 == 0 then sprDraw(B.c, B.x, B.y, math.deg(atan2(-B.vx, B.vy)) + 180, B.s * 0.7, B.s, 1) end
        else
            -- a splat: flat on the ground, spreading a little, then fading away
            local a = (S.t - B.t0) / CONFIG.BLOOD_SPLAT
            if a >= 1 then done = true
            elseif (i + S.frame) % 4 == 0 then
                local g = 1 + 0.6 * min(1, a * 4)
                sprDraw(B.c, B.x, B.y + 0.02, 0, B.s * 2.2 * g, B.s * 0.45, 1 - a * a)
            end
        end
        if done then give(B.c) else keep[#keep + 1] = B end
        end
    end
    for i = CONFIG.N_BLOOD + 1, #S.blood do give(S.blood[i].c) end
    S.blood = keep
end
-- ROACH SWARM: roaches pour out under his robe, run to living things, climb on and eat them
local function swarmTargets()
    if S.stF == S.frame then return S.stLive, S.stFood end     -- worked out once per tick at most
    local live, food = {}, {}
    S.stF, S.stLive, S.stFood = S.frame, live, food
    for _, R in pairs(S.life.roots) do
        local d = abs(R.x - V.ax)
        if R.alive then live[#live + 1] = { R = R, d = d }
        elseif #food < 32 then food[#food + 1] = { R = R, d = d } end
    end
    safeSort(live, "d"); safeSort(food, "d")
    return live, food
end
---------------------------------------------------------------------
-- THE GAME'S OWN ROACH STAFF ("Old Broom")
-- One hidden broom is spawned once. For a swarm it is carried above a victim, switched on for
-- STAFF_PULSE seconds (the game then makes its own dissolving roaches there), switched off and
-- parked far away again. Both ways of switching it on are tried and the result is logged.
---------------------------------------------------------------------
local function staffPark()
    local T = S.staff
    if not (T.e and isValid(T.e)) then return end
    call(T.e, "setPosition", V.ax + CONFIG.STAFF_PARK[1], V.ay + CONFIG.STAFF_PARK[2])
    setVel(T.e, 0, 0)
end
local function staffSwitch(on)
    local T = S.staff
    if not (T.e and isValid(T.e)) then return false end
    local v = on and 1 or 0
    local okA = (T.e.activate ~= nil) and pcall(T.e.activate, T.e, v)
    local okM = false
    if mechanic and mechanic.setActivation then okM = pcall(mechanic.setActivation, T.rid, on and true or false) end
    BUD.n = BUD.n + 2
    if on and not T.how then
        T.how = (okA and "activate" or "-") .. "/" .. (okM and "setActivation" or "-")
        log("[Roach] Old Broom switched on with: " .. T.how)
    end
    return okA or okM
end
staffBind = function(first)
    local T = S.staff
    local root = Entity(rootIdOf(first._id))
    if not isValid(root) then root = first end
    T.e, T.rid = root, root._id
    S.own[T.rid] = true
    if CONFIG.STAFF_HIDDEN then call(root, "setVisible", 0) end
    call(root, "setCollisionEnabled", 0)
    call(root, "setGravityScale", 0)
    call(root, "freeze", 1)
    staffPark()
    -- report what the game says about the broom, so the player can tell me what works
    local info = "name " .. tostring(call(root, "getName"))
    if mechanic and mechanic.has then
        local ok, r = pcall(mechanic.has, T.rid); info = info .. ", device " .. tostring(ok and r)
    end
    if mechanic and mechanic.getInputs then
        local ok, r = pcall(mechanic.getInputs, T.rid)
        if ok and type(r) == "table" then
            local g = {}
            for i = 1, min(seqLen(r), 8) do g[#g + 1] = tostring(r[i]) end
            info = info .. ", gates {" .. table.concat(g, "; ") .. "}"
        end
    end
    info = info .. ", can activate " .. tostring(call(root, "canBeActivated"))
    log("[Roach] Old Broom ready: " .. info)
end
local function staffEnsure()
    if not CONFIG.STAFF_ON or not S.melon then return end
    local T = S.staff
    if T.e then
        if isValid(T.e) then return end
        T.e, T.rid = nil, nil          -- something destroyed it: make a new one
    end
    if T.req ~= nil and S.t - T.reqT < 5 then return end
    if T.tries >= 3 then return end
    T.tries = T.tries + 1
    local ok, rid = pcall(spawn.create, CONFIG.STAFF_ALIAS, V.ax + CONFIG.STAFF_PARK[1], V.ay + CONFIG.STAFF_PARK[2])
    if ok then T.req, T.reqT = (rid ~= nil) and rid or "?", S.t
    else log("[Roach] the game would not spawn '" .. CONFIG.STAFF_ALIAS .. "'") end
end
local function staffFire(list)
    local T = S.staff
    if not (CONFIG.STAFF_ON and T.e and isValid(T.e)) or T.on or S.t < T.cd then return false end
    -- the nearest victim far enough from the emperor that the game's roaches will not reach him first
    local best, bd
    for i = 1, #list do
        local R = list[i].R
        local x, y = R and R.x, R and R.y
        if fin(x) and fin(y) then
            local d = math.sqrt((x - V.ax) ^ 2 + (y - V.ay) ^ 2)
            if d >= CONFIG.STAFF_MIN_DIST and (not bd or d < bd) then best, bd = list[i], d end
        end
    end
    if not best then return false end
    call(T.e, "setPosition", best.R.x, best.R.y + CONFIG.STAFF_HEIGHT)
    setVel(T.e, 0, 0)
    local ok = staffSwitch(true)
    T.on, T.cd = S.t + CONFIG.STAFF_PULSE, S.t + CONFIG.STAFF_COOLDOWN
    T.fired = T.fired + 1
    if not ok and T.fired == 1 then log("[Roach] the Old Broom could not be switched on by the chip") end
    return ok
end
local function staffStep()
    local T = S.staff
    if T.on and S.t >= T.on then
        staffSwitch(false)
        T.on = nil
        staffPark()
    end
    if S.form == "emperor" then staffEnsure() end
end

local function doSwarm()
    if S.t < S.cd.swarm then return false end
    local live, food = swarmTargets()
    if #live == 0 and #food == 0 then return false end
    S.cd.swarm = S.t + CONFIG.SWARM_COOLDOWN
    local list = (#live > 0) and live or food
    local broom = staffFire(list)
    if not CONFIG.SPRITE_SWARM and (broom or S.staff.e) then
        playSound(CONFIG.SND_SWARM); say("procreate")
        return true
    end
    local nT = min(#list, CONFIG.SWARM_TARGETS)
    local n = 0
    for k = 1, CONFIG.SWARM_COUNT do
        local c = take("roach")
        if not c then break end
        n = n + 1
        S.roaches[#S.roaches + 1] = { c = c, x = V.ax + (math.random() - 0.5) * 1.2, y = V.ay + 0.05,
            dir = S.face, st = "run", t0 = S.t, wait = S.t + k * 0.04,
            spd = CONFIG.ROACH_SPEED * rand(0.75, 1.25), R = list[(k - 1) % nT + 1].R, ph = math.random() * 6, a = 0 }
    end
    if n > 0 then playSound(CONFIG.SND_SWARM); say("procreate") end
    return n > 0
end
local function updateRoaches(dt)
    if #S.roaches == 0 then return end
    local L = CONFIG.ROACH_SIZE
    local keep = {}
    for i = 1, min(#S.roaches, CONFIG.N_ROACH) do
        local Q = S.roaches[i]
        if over() and i > 4 then keep[#keep + 1] = Q else      -- the tick is full: this one waits for the next
        local done = S.t - Q.t0 > CONFIG.ROACH_LIFE
        if not done and S.t >= Q.wait then
            if Q.st == "run" then
                local R = Q.R
                if not R or not S.life.roots[R.rid] then
                    -- its victim is gone: the nearest thing left, or home
                    local live, food = swarmTargets()
                    local nx = (live[1] or food[1])
                    Q.R = nx and nx.R or nil
                    if not Q.R then Q.st = "back" end
                else
                    Q.dir = (R.x > Q.x) and 1 or -1
                    Q.x = Q.x + Q.dir * Q.spd * dt
                    Q.y = Q.y + (V.ay + 0.04 - Q.y) * min(1, dt * 6)
                    if abs(R.x - Q.x) < 0.4 then
                        local left = partsLeft(R)
                        if #left == 0 then finishRoot(R); Q.R = nil
                        else
                            Q.p = left[#left]               -- the tip of a limb first, the body last
                            Q.ox, Q.oy, Q.oa = rand(-0.1, 0.1), rand(-0.1, 0.1), rand(-60, 60)
                            Q.st, Q.endT, Q.bite = "cling", S.t + CONFIG.ROACH_CLING * rand(0.7, 1.3), S.t + 0.2
                        end
                    end
                end
            elseif Q.st == "cling" then
                local p = Q.p
                local px, py = nil, nil
                if p and not S.gone[p._id] then
                    if Q.lpx and (i + S.frame) % 3 ~= 0 then px, py = Q.lpx, Q.lpy
                    else px, py = getPos(p); Q.lpx, Q.lpy, Q.lpa = px, py, px and getAngle(p) or 0 end
                end
                if not px then Q.st = "run"; Q.lpx = nil    -- what it held is gone: more of it, or something else
                elseif S.t > Q.endT then Q.st = "back"
                else
                    local pa = Q.lpa or 0
                    local r = math.rad(pa)
                    Q.x, Q.y = px + Q.ox * cos(r) - Q.oy * sin(r), py + Q.ox * sin(r) + Q.oy * cos(r)
                    Q.a = pa + Q.oa + sin(S.t * 25 + Q.ph) * 8
                    if S.t >= Q.bite then
                        Q.bite = S.t + CONFIG.ROACH_BITE
                        local living = Q.R and Q.R.kind == "living"
                        if living and CONFIG.BLOOD_BITE then bloodDrop(px, py, rand(-1.5, 1.5), rand(0.5, 2.5), py - 1.6) end
                        if rotPart(p, 1 / CONFIG.DISSOLVE_BITES, living) then Q.st = "run" end
                        if S.t >= (S.chitT or 0) then S.chitT = S.t + 0.25; playSound(CONFIG.SND_BITE) end
                    end
                end
            else
                Q.dir = (V.ax > Q.x) and 1 or -1
                Q.x = Q.x + Q.dir * Q.spd * 1.2 * dt
                Q.y = Q.y + (V.ay + 0.04 - Q.y) * min(1, dt * 5)
                Q.a = Q.a * (1 - min(1, dt * 8))
                if abs(V.ax - Q.x) < 0.5 then done = true end
            end
        end
        if done then give(Q.c)
        else
            if S.t >= Q.wait and (i + S.frame) % 2 == 0 then
                local hop = (Q.st ~= "cling") and abs(sin(S.t * 40 + Q.ph)) * 0.02 or 0
                sprDraw(Q.c, Q.x, Q.y + hop, Q.a, L * ((Q.st == "cling") and 1 or Q.dir), L * 0.5, 1)
            end
            keep[#keep + 1] = Q
        end
        end
    end
    for i = CONFIG.N_ROACH + 1, #S.roaches do give(S.roaches[i].c) end
    S.roaches = keep
end

-- ARM STAB: the arm stretches out to the nearest living thing in reach, impales it, lifts it, throws it
-- the nearest living part in reach of an arm: from his tracking list (live positions), else straight from
-- the Living trigger. wantTrunk = prefer the main body (to grab it whole) instead of a limb.
local function pickTarget(ex, ey, mx, my, reach, wantTrunk)
    local best, bd, bR = nil, reach, nil
    local looked = 0
    for _, R in pairs(S.life.roots) do
        -- where it is NOW (the tracking list can lag behind when the chip is busy)
        local rx = R.x
        if R.alive and looked < 40 then
            local fx, fy = getPos(ent(R.rid))
            if fx then R.x, R.y, rx = fx, fy, fx end
        end
        if R.alive and abs(rx - ex) < reach + 1 and looked < 40 then
            local ps = partsLeft(R)
            for i = 1, min(#ps, CONFIG.MAX_PARTS) do
                looked = looked + 1
                local x, y = getPos(ps[i])
                if x then
                    local d = min(sqrt((x - ex) ^ 2 + (y - ey) ^ 2), sqrt((x - mx) ^ 2 + (y - my) ^ 2))
                    if wantTrunk then
                        if i ~= 1 then d = d + 0.6 end        -- its main body rather than a limb
                    elseif i == 1 then d = d + 0.6 end        -- a limb rather than the trunk, if one is as close
                    if d < bd then best, bd, bR = ps[i], d, R end
                end
            end
        end
    end
    if not best then
        -- nothing in his tracking list: look straight at what the Living trigger sees right now
        local arr = trigArray("living")
        local m = min(seqLen(arr), 80)
        for i = 1, m do
            local id = idOf(arr[i])
            if id and not S.gone[id] and not S.own[id] then
                local rid = rootIdOf(id)
                if rid and not isOwnRoot(rid) then
                    local p = ent((wantTrunk and rid) or id)
                    local x, y = getPos(p)
                    if x then
                        local d = min(sqrt((x - ex) ^ 2 + (y - ey) ^ 2), sqrt((x - mx) ^ 2 + (y - my) ^ 2))
                        if d < bd then best, bd = p, d; bR = S.life.roots[rid] end
                    end
                end
            end
        end
    end
    return best, bd, bR
end
local function startStab()
    if not STAB_SLOT or not S.skin[STAB_SLOT] then S.stabWhy = "no arm texture found"; return false end
    if S.stab then S.stabWhy = "already stabbing"; return false end
    if S.t < S.cd.stab then S.stabWhy = "cooling down"; return false end
    local ex, ey = stabElbow()
    local mx, my = bodyMid()
    if not ex then ex, ey = mx, my end
    local best, bd, bR = pickTarget(ex, ey, mx, my, CONFIG.STAB_REACH, false)
    S.cd.stab = S.t + CONFIG.STAB_COOLDOWN + CONFIG.STAB_WINDUP + CONFIG.STAB_OUT + CONFIG.STAB_HOLD + CONFIG.STAB_BACK
    if best then
        local bx, by = getPos(best)
        if S.t >= S.turnHold then S.face = (bx > V.ax) and 1 or -1 end
        local anchor = toEntity(call(best, "getParent"))
        if anchor and (not isValid(anchor) or anchor._id == best._id) then anchor = nil end
        S.stab = { p = best, R = bR, anchor = anchor, ph = "windup", t0 = S.t, ax = bx, ay = by, blend = 0 }
        S.stabWhy = "going for " .. tostring(call(best, "getName") or "a part") .. string.format(" %.1f m away", bd)
        playSound(CONFIG.SND_STAB_WIND)
        say("consume")
    else
        -- nothing in reach: the arm still lashes out in front of him and comes back
        S.stab = { p = nil, ph = "windup", t0 = S.t, ax = ex + S.face * CONFIG.STAB_MISS, ay = ey + 0.3, blend = 0 }
        S.stabWhy = "nothing alive in reach (it lashed out anyway)"
        playSound(CONFIG.SND_STAB_WIND)
    end
    return true
end
local function stabHit(st)
    local p = st.p
    local hp = call(p, "getHealth")
    if fin(hp) then pcall(p.setHealth, p, max(0, hp - CONFIG.STAB_DAMAGE)) end
    local hp2 = call(p, "getHealth")
    -- the whole victim is hurt too
    if st.R then
        local ps = st.R.parts
        for i = 1, min(#ps, CONFIG.MAX_PARTS) do
            local q = ps[i]
            if q._id ~= p._id and not S.gone[q._id] then
                local h = call(q, "getHealth")
                if fin(h) then pcall(q.setHealth, q, max(0, h - CONFIG.STAB_SPLASH)) end
            end
        end
    end
    rotPart(p, 0.3, false)
    playSound(CONFIG.SND_STAB_HIT)
    bleed(p, st.R, CONFIG.BLOOD_BURST, S.face)
    if st.anchor then
        local ax, ay = getPos(st.anchor)
        local px, py = getPos(p)
        if ax and px then st.d0 = sqrt((px - ax) ^ 2 + (py - ay) ^ 2) end
    end
    log("[Roach] stab HIT " .. tostring(call(p, "getName") or "?") .. ": health " .. tostring(hp) .. " -> " .. tostring(hp2))
end
local function updateStab()
    local st = S.stab
    if not st then return end
    local L0 = armLen()
    local ex, ey = stabElbow()
    if not ex then ex, ey = bodyMid() end
    local px, py = nil, nil
    if st.p then
        if not S.gone[st.p._id] then px, py = getPos(st.p) end
        if not px and (st.ph == "windup" or st.ph == "out") then st.ph, st.t0, st.from = "back", S.t, st.len or L0 end
    else
        px, py = st.ax, st.ay
    end
    local el = S.t - st.t0
    if st.ph == "windup" then
        st.ax, st.ay = px or st.ax, py or st.ay
        local k = min(1, el / CONFIG.STAB_WINDUP)
        st.len, st.blend = L0 * (1 - 0.25 * sin(k * pi * 0.5)), k
        if k >= 1 then st.ph, st.t0 = "out", S.t; playSound(CONFIG.SND_STAB_OUT) end
    elseif st.ph == "out" then
        st.ax, st.ay = px or st.ax, py or st.ay
        local k = 1 - (1 - min(1, el / CONFIG.STAB_OUT)) ^ 2
        local D = sqrt((st.ax - ex) ^ 2 + (st.ay - ey) ^ 2)
        local reach = min(D, CONFIG.STAB_REACH)
        st.len, st.blend = L0 * 0.75 + (reach - L0 * 0.75) * k, 1
        -- the claw tip reached the limb: hit at once, do not wait for the end of the lunge
        if st.p and D <= CONFIG.STAB_REACH + 0.3 and st.len >= D - 0.7 then k = 1 end
        if k >= 1 then
            st.t0 = S.t
            if st.p and D <= CONFIG.STAB_REACH + 0.3 then
                st.ph, st.hx, st.hy = "hold", st.ax, st.ay
                stabHit(st)
            else
                if st.p then log("[Roach] stab missed: it moved out of reach") end
                st.ph, st.from = "back", st.len
            end
        end
    elseif st.ph == "hold" then
        local k = min(1, el / CONFIG.STAB_HOLD)
        local tx, ty = st.hx, st.hy + CONFIG.STAB_LIFT * sin(k * pi * 0.5)
        if px then
            -- held on the claw; and yanked to and fro while the body it hangs from is pushed back, until the joint breaks
            local jx, jy = 0, 0
            if CONFIG.STAB_TEAR and st.anchor and not st.torn then
                local sgn = (floor(el / 0.16) % 2 == 0) and 1 or -1
                jx, jy = S.face * CONFIG.TEAR_SPEED * 0.6, sgn * CONFIG.TEAR_SPEED * 0.5
                local ax, ay = getPos(st.anchor)
                if ax then
                    setVel(st.anchor, -S.face * CONFIG.TEAR_SPEED * 0.5, -CONFIG.TEAR_SPEED * 0.2)
                    local dd = sqrt((px - ax) ^ 2 + (py - ay) ^ 2)
                    if st.d0 and dd > st.d0 + 0.4 then st.far = (st.far or 0) + 1 else st.far = 0 end
                    if (st.far or 0) >= 2 then
                        st.torn = true
                        log("[Roach] stab TORE OFF " .. tostring(call(st.p, "getName") or "a limb"))
                        bleed(st.anchor, st.R, CONFIG.BLOOD_BURST, -S.face)
                        playSound(CONFIG.SND_TEAR)
                    end
                end
            end
            setVel(st.p, (tx - px) * 14 + jx, (ty - py) * 14 + jy)
        end
        st.ax, st.ay = tx, ty
        st.len = min(CONFIG.STAB_REACH + 0.3, sqrt((tx - ex) ^ 2 + (ty - ey) ^ 2))
        if k >= 1 then
            if px then setVel(st.p, S.face * CONFIG.STAB_FLING, CONFIG.STAB_FLING * 0.45) end
            st.ph, st.t0, st.from = "back", S.t, st.len
        end
    else
        local k = min(1, el / CONFIG.STAB_BACK)
        local e = 1 - (1 - k) ^ 2
        st.len, st.blend = st.from + (L0 - st.from) * e, 1 - e
        if k >= 1 then S.stab = nil end
    end
end

---------------------------------------------------------------------
-- GRAB SLAM: the green arm stretches out, grabs a living thing by its body, lifts it high and slams it
-- into the ground SLAM_TIMES times (blood, dust and a crunch at each hit), then throws it away
---------------------------------------------------------------------
local function slamHurt(st, dmg)
    local ps = (st.R and st.R.parts) or { st.p }
    for i = 1, min(#ps, CONFIG.MAX_PARTS) do
        local q = ps[i]
        if q and not S.gone[q._id] then
            local h = call(q, "getHealth")
            if fin(h) then pcall(q.setHealth, q, max(0, h - dmg)) end
        end
    end
end
local function slamImpact(st, px, py)
    slamHurt(st, CONFIG.SLAM_DAMAGE)
    if CONFIG.BLOOD_ON then bleed(st.p, st.R, CONFIG.BLOOD_BURST, S.face) end
    if trailStep then trailStep(px - 0.3, S.gy); trailStep(px + 0.3, S.gy) end
    playSound(CONFIG.SND_SLAM_HIT)
end
local function startSlam()
    if not SLAM_SLOT or not S.skin[SLAM_SLOT] then S.slamWhy = "no green arm texture found"; return false end
    if S.slam then S.slamWhy = "already slamming"; return false end
    if S.t < (S.cd.slam or 0) then S.slamWhy = "cooling down"; return false end
    local ex, ey = slamElbow()
    local mx, my = bodyMid()
    if not ex then ex, ey = mx, my end
    local best, bd, bR = pickTarget(ex, ey, mx, my, CONFIG.SLAM_REACH, true)
    S.cd.slam = S.t + CONFIG.SLAM_COOLDOWN
    playSound(CONFIG.SND_SLAM_GRAB)
    if not best then
        -- nothing in reach: the green arm still swipes out and comes back
        S.slam = { p = nil, ph = "miss", t0 = S.t, ax = ex + S.face * CONFIG.STAB_MISS * 0.7, ay = ey, blend = 0 }
        S.slamWhy = "nothing alive in reach (it swiped anyway)"
        return true
    end
    local bx, by = getPos(best)
    if S.t >= S.turnHold then S.face = (bx > V.ax) and 1 or -1 end
    S.slam = { p = best, R = bR, ph = "reach", t0 = S.t, ax = bx, ay = by, blend = 0, n = 0 }
    S.slamWhy = "grabbing " .. tostring(call(best, "getName") or "a body") .. string.format(" %.1f m away", bd)
    say("consume")
    return true
end
local function updateSlam()
    local st = S.slam
    if not st then return end
    local L0 = reachLen(SLAM_SLOT, CONFIG.SLAM_TIP)
    local ex, ey = slamElbow()
    if not ex then ex, ey = bodyMid() end
    local el = S.t - st.t0
    local px, py = nil, nil
    if st.p then
        if not S.gone[st.p._id] then px, py = getPos(st.p) end
        if not px and st.ph ~= "back" and st.ph ~= "miss" then st.ph, st.t0, st.from, el = "back", S.t, st.len or L0, 0 end
    end
    if st.ph == "miss" then
        local k = min(1, el / 0.5)
        local s = sin(k * pi)
        st.len, st.blend = L0 + (CONFIG.STAB_MISS * 0.7 - L0) * s, s
        if k >= 1 then S.slam = nil end
        return
    end
    if st.ph == "reach" then
        st.ax, st.ay = px, py
        local k = 1 - (1 - min(1, el / CONFIG.SLAM_REACH_T)) ^ 2
        local D = sqrt((px - ex) ^ 2 + (py - ey) ^ 2)
        st.len, st.blend = L0 + (min(D, CONFIG.SLAM_REACH + 1) - L0) * k, k
        if k >= 1 then
            if D <= CONFIG.SLAM_REACH + 1 then
                st.ph, st.t0 = "lift", S.t
                slamHurt(st, CONFIG.SLAM_GRAB_DMG)
                log("[Roach] slam: GRABBED " .. tostring(call(st.p, "getName") or "it"))
            else
                log("[Roach] slam missed: it moved out of reach")
                st.ph, st.t0, st.from = "back", S.t, st.len
            end
        end
    elseif st.ph ~= "back" then
        local hx = ex + S.face * CONFIG.SLAM_SIDE
        local high, low = S.gy + CONFIG.SLAM_HIGH, S.gy + CONFIG.SLAM_LOW
        local tx, ty = hx, high
        if st.ph == "lift" then
            if el >= CONFIG.SLAM_LIFT_T then st.ph, st.t0 = "down", S.t end
        elseif st.ph == "down" then
            tx, ty = hx, low - 1.0                         -- driven into the ground
            if (py and py <= low + 0.15) or el >= CONFIG.SLAM_DOWN_T then
                st.n = st.n + 1
                slamImpact(st, px or hx, py or low)
                log("[Roach] slam " .. st.n .. "/" .. CONFIG.SLAM_TIMES)
                if st.n >= CONFIG.SLAM_TIMES then st.ph, st.t0 = "throw", S.t else st.ph, st.t0 = "up", S.t end
            end
        elseif st.ph == "up" then
            if el >= CONFIG.SLAM_UP_T then st.ph, st.t0 = "down", S.t end
        elseif st.ph == "throw" then
            if px then setVel(st.p, S.face * CONFIG.SLAM_FLING, CONFIG.SLAM_FLING * 0.5) end
            playSound(CONFIG.SND_SLAM_THROW)
            st.ph, st.t0, st.from = "back", S.t, st.len or L0
            tx = nil
        end
        if tx and px and st.ph ~= "back" then
            setVel(st.p, clamp((tx - px) * CONFIG.SLAM_PULL, -45, 45), clamp((ty - py) * CONFIG.SLAM_PULL, -45, 45))
            -- the hand stays on it
            st.ax, st.ay, st.blend = px, py, 1
            st.len = min(CONFIG.SLAM_REACH + 1, sqrt((px - ex) ^ 2 + (py - ey) ^ 2))
        end
    end
    if st.ph == "back" then
        local k = min(1, (S.t - st.t0) / CONFIG.STAB_BACK)
        local e = 1 - (1 - k) ^ 2
        local from = st.from or L0
        st.len, st.blend = from + (L0 - from) * e, 1 - e
        if k >= 1 then S.slam = nil end
    end
end

-- ACID SPIT: green drops from his head that hurt living things they touch
local function doSpray()
    if S.t < S.cd.spray then return false end
    local hx, hy = headPos()
    S.cd.spray = S.t + CONFIG.SPRAY_COOLDOWN
    for k = 1, CONFIG.SPRAY_DROPS do
        local c = take("drop")
        if not c then break end
        local a = math.rad(rand(-1, 1) * CONFIG.SPRAY_SPREAD + 4)
        local sp = CONFIG.SPRAY_SPEED * rand(0.8, 1.2)
        S.drops[#S.drops + 1] = { c = c, x = hx + S.face * (0.35 + k * 0.02), y = hy - 0.15,
            vx = S.face * cos(a) * sp, vy = sin(a) * sp, t0 = S.t, size = CONFIG.DROP_SIZE * rand(0.75, 1.25) }
    end
    playSound(CONFIG.SND_SPIT)
    return true
end
local HITS = {}
local function updateDrops(dt)
    if #S.drops == 0 then return end
    -- the living parts near the drops, read once this tick
    local x0, x1 = 1e9, -1e9
    for i = 1, #S.drops do local d = S.drops[i]; x0 = min(x0, d.x); x1 = max(x1, d.x) end
    local n = 0
    for _, R in pairs(S.life.roots) do
        if R.alive and R.x > x0 - 3 and R.x < x1 + 3 then
            local ps = R.parts
            for i = 1, min(#ps, CONFIG.MAX_PARTS) do
                if n >= 40 then break end
                if not S.gone[ps[i]._id] then
                    local x, y = getPos(ps[i])
                    if x then n = n + 1; local H = HITS[n] or {}; HITS[n] = H; H[1], H[2], H[3] = x, y, ps[i] end
                end
            end
        end
    end
    local keep, r2 = {}, CONFIG.HIT_RADIUS * CONFIG.HIT_RADIUS
    for i = 1, min(#S.drops, CONFIG.N_DROP) do
        local d = S.drops[i]
        d.vy = d.vy - CONFIG.DROP_GRAVITY * dt
        d.x, d.y = d.x + d.vx * dt, d.y + d.vy * dt
        local hit = false
        for j = 1, n do
            local H = HITS[j]
            local dx, dy = H[1] - d.x, H[2] - d.y
            if dx * dx + dy * dy < r2 then
                hit = true
                local hp = call(H[3], "getHealth")
                if fin(hp) then pcall(H[3].setHealth, H[3], max(0, hp - CONFIG.DROP_DAMAGE)) end
                rotPart(H[3], 0.05, false)
                break
            end
        end
        if hit or S.t - d.t0 > CONFIG.DROP_LIFE or d.y < V.ay - 3 then give(d.c)
        else
            if (i + S.frame) % 2 == 0 then sprDraw(d.c, d.x, d.y, math.deg(atan2(d.vx, -d.vy)), d.size * 0.7, d.size, 1) end
            keep[#keep + 1] = d
        end
    end
    S.drops = keep
end

-- MIASMA: a brown cloud in front of him that hurts living things inside it
local function doCloud()
    if S.t < S.cd.cloud then return false end
    S.cd.cloud = S.t + CONFIG.CLOUD_COOLDOWN
    local mx, my = bodyMid()
    local cl = { x = mx + S.face * 1.4, y = my, t0 = S.t, hurtT = S.t + 0.5, puffs = {} }
    for k = 1, CONFIG.CLOUD_PUFFS do
        local c = take("puff")
        if not c then break end
        cl.puffs[#cl.puffs + 1] = { c = c, a = math.random() * 2 * pi, r = math.random() * CONFIG.CLOUD_RADIUS * 0.75,
                                    s = rand(0.9, 1.8), w = rand(-0.4, 0.4), ph = math.random() * 6 }
    end
    S.clouds[#S.clouds + 1] = cl
    playSound(CONFIG.SND_MIASMA)
    return true
end
local function updateClouds()
    if #S.clouds == 0 then return end
    local keep = {}
    for i = 1, min(#S.clouds, 4) do
        local cl = S.clouds[i]
        local age = S.t - cl.t0
        if age > CONFIG.CLOUD_LIFE then
            for k = 1, #cl.puffs do give(cl.puffs[k].c) end
        else
            local fade = min(1, age / 0.6) * min(1, (CONFIG.CLOUD_LIFE - age) / 1.2)
            for k = 1, #cl.puffs do
                local P = cl.puffs[k]
                if (k + S.frame) % 2 == 0 then
                local a = P.a + P.w * age
                local sz = P.s * (1 + age * 0.08)
                sprDraw(P.c, cl.x + cos(a) * P.r, cl.y + sin(a) * P.r * 0.6 + 0.1 * sin(S.t + P.ph), age * 20 * P.w,
                        sz, sz, 0.55 * fade)
                end
            end
            if S.t >= cl.hurtT then
                cl.hurtT = S.t + 0.5
                local R2 = CONFIG.CLOUD_RADIUS + 1
                for _, R in pairs(S.life.roots) do
                    if R.alive and abs(R.x - cl.x) < R2 and abs(R.y - cl.y) < R2 then
                        local ps = R.parts
                        for j = 1, min(#ps, CONFIG.MAX_PARTS) do
                            local p = ps[j]
                            if not S.gone[p._id] then
                                local hp = call(p, "getHealth")
                                if fin(hp) then pcall(p.setHealth, p, max(0, hp - CONFIG.CLOUD_DAMAGE)) end
                            end
                        end
                    end
                end
            end
            keep[#keep + 1] = cl
        end
    end
    for i = 5, #S.clouds do for k = 1, #S.clouds[i].puffs do give(S.clouds[i].puffs[k].c) end end
    S.clouds = keep
end
