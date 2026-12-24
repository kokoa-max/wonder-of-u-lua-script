
---------------------------------------------------------------------
-- 10. OBJECTS AROUND IT (from the All trigger): what lightning can destroy
---------------------------------------------------------------------
local OBJC = {}               -- id -> { ok = can be destroyed }
local function destroyable(rid, e)
    local c = OBJC[rid]
    if c then return c.ok end
    c = { ok = false }; OBJC[rid] = c
    if S.own[rid] or isDeviceId(rid) then return false end
    if containsAny(lowName(e), CONFIG.NEVER_DESTROY) then return false end
    if call(e, "isVisible") == false then return false end          -- hidden helpers of other saves
    local w, h = call(e, "getSize")
    if not (fin(w) and fin(h)) or w > CONFIG.OBJ_MAX_SIZE or h > CONFIG.OBJ_MAX_SIZE then return false end
    c.ok = true
    return true
end
local function objStep()
    if not CONFIG.DESTROY_OBJECTS or S.t < S.objT then return end
    S.objT = S.t + CONFIG.OBJ_EVERY
    local a = trigArray("inside")
    local list, seen, n = {}, {}, 0
    local living = S.life.roots
    if a then
        for i = 1, min(seqLen(a), CONFIG.TRIG_LIST_MAX) do
            local id = idOf(a[i])
            if id and not S.own[id] then
                local rid = rootIdOf(id) or id
                if rid and not seen[rid] and not S.own[rid] and not living[rid] and not S.dying[rid] and not S.gone[rid] then
                    seen[rid] = true
                    local e = ent(rid)
                    if e and isValid(e) and destroyable(rid, e) then
                        local x, y = getPos(e)
                        if x then
                            n = n + 1
                            list[n] = { id = rid, e = e, x = x, y = y }
                            if n >= CONFIG.OBJ_MAX then break end
                        end
                    end
                end
            end
        end
    end
    S.objs = list
end
local function destroyEnt(e, id)
    if not e then return end
    local ok = pcall(function() if e.delete then e:delete() else error("no delete") end end)
    if not ok and spawn and spawn.destroy then pcall(spawn.destroy, id or e._id) end
end
-- an object hit by lightning: it bursts into shards and is gone a moment later
local function zapObject(o)
    if not (o and o.e and isValid(o.e)) or S.dying[o.id] or S.gone[o.id] then return end
    local x, y = getPos(o.e)
    x, y = x or o.x, y or o.y
    S.dying[o.id] = { e = o.e, at = S.t + 0.12 }
    pcall(setColor, o.e, 1, 0.9, 0.95, 0.6)
    shardsAt(x, y, 8, { 0.85, 0.8, 0.82 }, 1.2)
    flashAt(x, y, 1.0, CONFIG.BOLT_COL)
    playCues(CONFIG.CUE_DESTROY)
end
local function dyingStep()
    for id, d in pairs(S.dying) do
        if S.t >= d.at then
            if d.e and isValid(d.e) then destroyEnt(d.e, id) end
            S.dying[id] = nil
            S.gone[id] = true
            S.destroyed = S.destroyed + 1
            OBJC[id] = nil
        end
    end
end

---------------------------------------------------------------------
-- 11. LIGHTNING: a zigzag of glowing pieces from one point to another
---------------------------------------------------------------------
local function boltAt(ax, ay, bx, by, life, width)
    local n = CONFIG.BOLT_STEPS
    local B = { ax = ax, ay = ay, bx = bx, by = by, t0 = S.t, life = life or CONFIG.BOLT_LIFE,
                w = (width or CONFIG.BOLT_WIDTH) * CONFIG.DRAGON_SIZE, cars = {}, zx = {}, zy = {}, reT = 0 }
    for i = 1, n do
        local c = take("bolt")
        if not c then break end
        B.cars[i] = c
    end
    if seqLen(B.cars) == 0 then return nil end
    S.bolts[seqLen(S.bolts) + 1] = B
    -- a flash where it starts and where it lands
    fx(S.glows, "glow", bx, by, 0, 1.4, 1.4, 0.3)
    fx(S.glows, "glow", ax, ay, 0, 0.6, 0.6, 0.2)
    return B
end
local function boltShape(B)
    local n = seqLen(B.cars)
    local dx, dy = B.bx - B.ax, B.by - B.ay
    local len = sqrt(dx * dx + dy * dy)
    if len < 1e-3 then len = 1e-3 end
    local nx, ny = -dy / len, dx / len
    local zig = CONFIG.BOLT_ZIG * len / max(1, n)
    B.zx[1], B.zy[1] = B.ax, B.ay
    for i = 2, n do
        local f = (i - 1) / n
        local o = rand(-zig, zig) * 2
        B.zx[i], B.zy[i] = B.ax + dx * f + nx * o, B.ay + dy * f + ny * o
    end
    B.zx[n + 1], B.zy[n + 1] = B.bx, B.by
end
local function boltStep()
    local i = 1
    while i <= seqLen(S.bolts) do
        local B = S.bolts[i]
        local k = (S.t - B.t0) / B.life
        if k >= 1 then
            for j = 1, seqLen(B.cars) do give(B.cars[j]) end
            S.bolts[i] = S.bolts[seqLen(S.bolts)]; S.bolts[seqLen(S.bolts)] = nil
        else
            if S.t >= B.reT then B.reT = S.t + 0.05; boltShape(B) end    -- it flickers into a new shape
            local C = CONFIG.BOLT_COL
            local al = (k < 0.5) and 1 or (1 - (k - 0.5) * 2)
            if math.random() < 0.15 then al = al * 0.4 end
            local px = CONFIG.TEX_PX.bolt
            for j = 1, seqLen(B.cars) do
                local c = B.cars[j]
                local x1, y1, x2, y2 = B.zx[j], B.zy[j], B.zx[j + 1], B.zy[j + 1]
                if c and x1 and x2 then
                    local l = sqrt((x2 - x1) ^ 2 + (y2 - y1) ^ 2) * 1.1
                    local w = B.w * (1 - 0.45 * (j - 1) / seqLen(B.cars))
                    sprScale(c, l / (px[1] * TEXEL), w / (px[2] * TEXEL))
                    sprMove(c, (x1 + x2) * 0.5, (y1 + y2) * 0.5, math.deg(atan2(y2 - y1, x2 - x1)))
                    sprColor(c, C[1], C[2], C[3], al)
                    sprShow(c)
                end
            end
            i = i + 1
        end
    end
end
-- a living thing struck: the hit part takes the full blow, the rest of the body some; burnt and thrown
local function strikeLiving(R, fromX, fromY, dmg, splash, push0)
    if not (R and R.parts) then return nil end
    local best, bd, bx, by
    for i = 1, min(seqLen(R.parts), CONFIG.MAX_PARTS) do
        local p = R.parts[i]
        local x, y = partPos(p)
        if x then
            local d = (x - fromX) ^ 2 + (y - fromY) ^ 2 + rand(0, 0.3)
            if not bd or d < bd then best, bd, bx, by = p, d, x, y end
        end
    end
    if not best then return nil end
    hurt(best, dmg)
    for i = 1, min(seqLen(R.parts), CONFIG.MAX_PARTS) do
        local p = R.parts[i]
        if p ~= best then hurt(p, splash) end
    end
    local dx, dy = bx - fromX, by - fromY
    local l = max(0.2, sqrt(dx * dx + dy * dy))
    push(best, dx / l * push0, dy / l * push0 * 0.5 + push0 * 0.35)
    pushBody(R, dx / l * push0 * 0.3, push0 * 0.15)
    if CONFIG.BURN_ON then
        local T = CONFIG.BURN_TINT
        pcall(setColor, best, T[1], T[2], T[3], 1)
    end
    sparkAt(bx, by, 0.9)
    motesAt(bx, by, 4, CONFIG.BOLT_COL, 0.5, 2.5)
    bleed(bx, by, 2, (dx >= 0) and 1 or -1)
    S.hits = S.hits + 1
    return bx, by
end
local function nearestLiving(x, y, range, skip, front)
    local best, bd
    for rid, R in pairs(S.life.roots) do
        if R.x and not R.dead and not (skip and skip[rid]) then
            local d = sqrt((R.x - x) ^ 2 + (R.y - y) ^ 2)
            if front and (R.x - x) * S.face < -1.5 then d = d + 6 end       -- what is in front comes first
            if d <= range and (not bd or d < bd) then best, bd = R, d end
        end
    end
    return best, bd
end
local function nearestObject(x, y, range)
    local best, bd
    for i = 1, seqLen(S.objs) do
        local o = S.objs[i]
        if not S.dying[o.id] and not S.gone[o.id] then
            local d = sqrt((o.x - x) ^ 2 + (o.y - y) ^ 2)
            if d <= range and (not bd or d < bd) then best, bd = o, d end
        end
    end
    return best, bd
end
-- LIGHTNING: from its mouth at the nearest living thing (then on to others), else an object
local function busy(why) S.why = why; return false end
local function startLightning()
    if S.t < S.cd.bolt then return busy("lightning cooling down") end
    if not fin(S.A.x) then return busy("no body yet") end
    S.cd.bolt = S.t + CONFIG.BOLT_COOLDOWN
    local mx, my = mouthPos()
    local R = nearestLiving(mx, my, CONFIG.BOLT_RANGE, nil, true)
    S.zaps = S.zaps + 1
    playCues(CONFIG.CUE_BOLT)
    if R then
        if R.x then S.face = (R.x >= S.A.x) and 1 or -1 end
        mx, my = mouthPos()
        local hx, hy = strikeLiving(R, mx, my, CONFIG.BOLT_DAMAGE, CONFIG.BOLT_SPLASH, CONFIG.BOLT_PUSH)
        if hx then
            boltAt(mx, my, hx, hy)
            playCues(CONFIG.CUE_BOLT_HIT)
            -- it jumps on to living things close by
            local hit = { [R.rid] = true }
            local fx0, fy0 = hx, hy
            for _ = 1, CONFIG.BOLT_CHAINS do
                local R2 = nearestLiving(fx0, fy0, CONFIG.CHAIN_RANGE, hit)
                if not R2 then break end
                hit[R2.rid] = true
                local x2, y2 = strikeLiving(R2, fx0, fy0, CONFIG.BOLT_DAMAGE * 0.6, CONFIG.BOLT_SPLASH * 0.6, CONFIG.BOLT_PUSH * 0.7)
                if not x2 then break end
                boltAt(fx0, fy0, x2, y2, CONFIG.BOLT_LIFE * 0.9, CONFIG.BOLT_WIDTH * 0.7)
                fx0, fy0 = x2, y2
            end
            S.why = "lightning hit " .. (lowName(ent(R.rid)) ~= "" and lowName(ent(R.rid)) or "a living thing")
            return true
        end
    end
    local o = CONFIG.DESTROY_OBJECTS and nearestObject(mx, my, CONFIG.BOLT_RANGE)
    if o then
        S.face = (o.x >= S.A.x) and 1 or -1
        mx, my = mouthPos()
        local ox, oy = getPos(o.e)
        boltAt(mx, my, ox or o.x, oy or o.y)
        zapObject(o)
        S.why = "lightning destroyed " .. lowName(o.e)
        return true
    end
    -- nothing to hit: it strikes ahead and down
    boltAt(mx, my, mx + S.face * CONFIG.BOLT_RANGE * 0.6, my - CONFIG.BOLT_RANGE * 0.35)
    S.why = "lightning (nothing in reach)"
    return true
end

---------------------------------------------------------------------
-- 12. STORM: bolts rain from the sky on everything around it
---------------------------------------------------------------------
local function startStorm()
    if S.storm then return busy("the storm is already raging") end
    if S.t < S.cd.storm then return busy("storm cooling down") end
    if not fin(S.A.x) then return busy("no body yet") end
    S.cd.storm = S.t + CONFIG.STORM_COOLDOWN
    S.storm = { t0 = S.t, n = 0, nextT = S.t + 0.25, hit = {} }
    playCues(CONFIG.CUE_STORM)
    ringAt(S.A.x, S.A.y, 0.5, 4, CONFIG.RED)
    S.why = "storm"
    return true
end
local function stormStep()
    local St = S.storm
    if not St then return end
    if St.n >= CONFIG.STORM_BOLTS or S.t - St.t0 > CONFIG.STORM_TIME + 1 then S.storm = nil; return end
    if S.t < St.nextT then return end
    St.nextT = S.t + CONFIG.STORM_TIME / CONFIG.STORM_BOLTS
    St.n = St.n + 1
    local cx, cy = S.A.x, S.A.y
    -- living things first (each once), then objects, then the ground
    local R = nearestLiving(cx, cy, CONFIG.STORM_RADIUS, St.hit)
    local tx, ty
    if R then
        St.hit[R.rid] = true
        tx, ty = R.x, R.y
        local hx, hy = strikeLiving(R, tx, ty + CONFIG.STORM_HEIGHT, CONFIG.BOLT_DAMAGE, CONFIG.BOLT_SPLASH, CONFIG.BOLT_PUSH)
        tx, ty = hx or tx, hy or ty
    else
        local o = CONFIG.DESTROY_OBJECTS and nearestObject(cx + rand(-4, 4), cy, CONFIG.STORM_RADIUS)
        if o then
            local ox, oy = getPos(o.e)
            tx, ty = ox or o.x, oy or o.y
            zapObject(o)
        else
            tx, ty = cx + rand(-CONFIG.STORM_RADIUS, CONFIG.STORM_RADIUS) * 0.7, cy - rand(2, 4)
        end
    end
    boltAt(tx + rand(-1.5, 1.5), ty + CONFIG.STORM_HEIGHT, tx, ty, CONFIG.BOLT_LIFE * 1.3, CONFIG.BOLT_WIDTH * 1.4)
    fx(S.scorches, "scorch", tx, ty - 0.1, 0, 1.2, 0.6, 3)
    dustAt(tx, ty, 2)
    playCues(CONFIG.CUE_BOLT_HIT)
end

---------------------------------------------------------------------
-- 13. BITE: it lunges, bites the nearest living thing and throws it
---------------------------------------------------------------------
local function startBite()
    if S.act then return busy("busy") end
    if S.t < S.cd.bite then return busy("bite cooling down") end
    if not fin(S.A.x) then return busy("no body yet") end
    local R = nearestLiving(S.A.x, S.A.y, CONFIG.BITE_RANGE, nil, true)
    S.cd.bite = S.t + CONFIG.BITE_COOLDOWN
    S.act = { kind = "bite", t0 = S.t, R = R, ox = S.A.x, oy = S.A.y, done = false }
    if R and R.x then S.face = (R.x >= S.A.x) and 1 or -1 end
    playCues(CONFIG.CUE_BITE)
    S.why = R and "bite" or "bite (nothing in reach: it snaps at the air)"
    return true
end
local function stepBite(A)
    local age = S.t - A.t0
    local T = CONFIG.BITE_TIME
    local R = A.R
    local tx, ty
    if R and R.core and isValid(R.core) then
        local x, y = getPos(R.core)
        if x then tx, ty = x - S.face * 0.45 * CONFIG.DRAGON_SIZE, y + 0.15 end
    end
    tx = tx or (A.ox + S.face * 2.2)
    ty = ty or A.oy
    if age < T * 0.45 then
        -- the lunge: mouth open (head tilted up), then down onto the target
        local k = age / (T * 0.45)
        A.tilt = 20 - 35 * k
        local e = k * k * (3 - 2 * k)
        S.A.x = A.ox + (tx - A.ox) * e
        S.A.y = A.oy + (ty - A.oy) * e
        S.V.x, S.V.y = 0, 0
    elseif not A.done then
        A.done = true
        if R then
            local mx, my = mouthPos()
            local hx, hy = strikeLiving(R, mx, my, CONFIG.BITE_DAMAGE, CONFIG.BITE_SPLASH, 3)
            if hx then
                local Th = CONFIG.BITE_THROW
                pushBody(R, S.face * Th[1], Th[2])
                bleed(hx, hy, 4, S.face)
                ringAt(hx, hy, 0.3, 1.6, CONFIG.RED)
                playCues(CONFIG.CUE_BITE_HIT)
                S.bites = S.bites + 1
            end
        else
            playCues({ "snap" })
        end
    elseif age >= T then
        S.act = nil
        A.tilt = nil
    else
        A.tilt = -10
    end
end

---------------------------------------------------------------------
-- 14. FLYING: the stick steers it; let go and it loops gently; AUTO hunts
---------------------------------------------------------------------
local function flyStep()
    if not fin(S.A.x) then return end
    if S.act and S.act.kind == "bite" then return end
    local manual = S.t - S.joyT < CONFIG.JOY_HOLD
    local wx, wy = 0, 0
    if manual then
        wx, wy = (S.joyX or 0) * CONFIG.FLY_SPEED, (S.joyY or 0) * CONFIG.FLY_SPEED
    elseif S.auto and S.goal then
        local dx, dy = S.goal.x - S.A.x, S.goal.y - S.A.y
        local d = sqrt(dx * dx + dy * dy)
        local sp = min(CONFIG.FLY_SPEED * 0.8, d * 1.8)
        if d > 0.05 then wx, wy = dx / d * sp, dy / d * sp end
        wy = wy + CONFIG.HOVER * 2 * sin(S.t * 2.4)
    else
        -- hovering: a slow figure of eight, so its body keeps curling
        local h = CONFIG.HOVER * 2.2
        wx, wy = h * cos(S.t * 1.1), h * sin(S.t * 2.2)
    end
    local k = perTick(CONFIG.FLY_ACCEL, S.dt)
    S.V.x = S.V.x + (wx - S.V.x) * k
    S.V.y = S.V.y + (wy - S.V.y) * k
    S.A.x = S.A.x + S.V.x * S.dt
    S.A.y = S.A.y + S.V.y * S.dt
    if fin(CONFIG.FLOOR_Y) and S.A.y < CONFIG.FLOOR_Y then S.A.y, S.V.y = CONFIG.FLOOR_Y, max(0, S.V.y) end
    if abs(S.V.x) > 0.6 and not (S.goal and S.goal.face and not manual) then S.face = (S.V.x > 0) and 1 or -1 end
    -- far off the screen: brought back
    local cx, cy = camPos()
    if abs(S.A.x - cx) > 400 or abs(S.A.y - cy) > 400 then
        S.A.x, S.A.y = cx, cy + CONFIG.START_OFFSET[2]
        if S.D then pathReset(S.D, S.A.x, S.A.y, S.face) end
    end
end
local function aiStep()
    S.goal = nil
    if not S.auto or S.t - S.joyT < CONFIG.JOY_HOLD then return end
    local R = nearestLiving(S.A.x, S.A.y, CONFIG.HUNT_RANGE)
    if R then
        local side = (R.x >= S.A.x) and 1 or -1
        S.goal = { x = R.x - side * CONFIG.HUNT_DIST, y = R.y + CONFIG.HUNT_HEIGHT, face = side }
        S.face = side
        if S.act then return end
        local d = sqrt((R.x - S.A.x) ^ 2 + (R.y - S.A.y) ^ 2)
        local many = 0
        for _, R2 in pairs(S.life.roots) do
            if R2.x and not R2.dead and abs(R2.x - S.A.x) < CONFIG.STORM_RADIUS then many = many + 1 end
        end
        if not S.storm and S.t >= S.cd.storm and many >= 3 then startStorm(); log("[Dragon] " .. S.why)
        elseif d < 3 and S.t >= S.cd.bite then startBite(); log("[Dragon] " .. S.why)
        elseif d <= CONFIG.BOLT_RANGE and S.t >= S.cd.bolt + 1.2 then startLightning(); log("[Dragon] " .. S.why) end
        return
    end
    -- nothing alive: it burns down objects around it now and then
    if CONFIG.DESTROY_OBJECTS and S.t >= S.cd.bolt + 2.5 then
        local o = nearestObject(S.A.x, S.A.y, CONFIG.BOLT_RANGE * 0.8)
        if o then startLightning(); log("[Dragon] " .. S.why) end
    end
end
local function resetAll()
    S.act, S.storm, S.goal = nil, nil, nil
    for i = 1, seqLen(S.bolts) do
        local B = S.bolts[i]
        for j = 1, seqLen(B.cars) do give(B.cars[j]) end
    end
    S.bolts = {}
    for k in pairs(S.cd) do S.cd[k] = 0 end
    S.auto, S.face, S.V.x, S.V.y = CONFIG.AUTO_START, 1, 0, 0
    local cx, cy = camPos()
    S.A.x, S.A.y = cx + CONFIG.START_OFFSET[1], cy + CONFIG.START_OFFSET[2]
    if S.D then pathReset(S.D, S.A.x, S.A.y, S.face); S.D.hidden = false end
    log("[Dragon] reset")
end
