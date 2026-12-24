---------------------------------------------------------------------
-- 5. THE WALKER: one invisible solid block stands on the floor and slides along it; the drawn wader
--    follows it (the method of the SCP-049 save, whose walker never breaks because it has no bones)
---------------------------------------------------------------------
local function camPos()
    if camera and camera.getPosition then
        local ok, a, b = pcall(camera.getPosition)
        if ok then
            if type(a) == "table" then a, b = a.x or a[1], a.y or a[2] end
            if fin(a) and fin(b) then return a, b end
        end
    end
    return 0, 0
end
local function walkerPlace(e, x, y)
    pcall(e.setPosition, e, x, y); pcall(e.setVelocity, e, 0, 0)
    BUD.n = BUD.n + 2
end
local function walkerInit()
    if S.walker then return S.walker end
    local id = devId(CONFIG.WALKER_INPUT)
    local e = id and ent(id)
    if not (e and isValid(e)) then return nil end
    S.own[e._id] = true
    local Z = CONFIG.WADER_SIZE
    local sx, sy = call(e, "getScale")
    local w, h = call(e, "getSize")
    local W = CONFIG.WALKER_SIZE
    if fin(sx) and fin(w) and w > 0.01 and fin(h) and h > 0.01 then
        setScale(e, sx * W[1] * Z / w, sy * W[2] * Z / h)
    end
    pcall(e.setVisible, e, 0); pcall(e.setColor, e, 1, 1, 1, 0); pcall(e.setDraggable, e, 0)
    pcall(e.freeze, e, 0); pcall(e.setGravityScale, e, 1)
    if e.freezeRotation then pcall(e.freezeRotation, e, 1) end
    pcall(e.setAngle, e, 0)
    pcall(e.setCollisionEnabled, e, 1)
    local cx, cy = camPos()
    walkerPlace(e, cx + CONFIG.SPAWN_OFFSET[1], cy + CONFIG.SPAWN_OFFSET[2])
    S.walker = { e = e, x = cx, y = cy, vx = 0, vy = 0, h = W[2] * Z }
    S.wander.home = cx + CONFIG.SPAWN_OFFSET[1]
    log("[Wader] the walker is ready")
    return S.walker
end
-- where the walker is now and its speed; brought back if it fell off the map
local function walkerRead()
    local W = S.walker
    if not W then return false end
    if not isValid(W.e) then S.walker = nil; return false end
    local x, y = getPos(W.e)
    local cx, cy = camPos()
    if not (fin(x) and fin(y)) or abs(x - cx) > CONFIG.FALL_LIMIT or abs(y - cy) > CONFIG.FALL_LIMIT then
        walkerPlace(W.e, cx, cy + CONFIG.SPAWN_OFFSET[2])
        log("[Wader] the walker was lost: brought back to the camera")
        return false
    end
    W.x, W.y = x, y
    local vx, vy = getVel(W.e)
    W.vx, W.vy = vx or 0, vy or 0
    S.G = y - W.h / 2                       -- the floor under its feet
    return true
end
-- the sideways speed it wants: sent only when it differs (the floor and gravity do the rest)
local function walkerDrive(want)
    local W = S.walker
    if not W then return end
    local k = perTick(CONFIG.ACCEL, S.dt)
    local nv = W.vx + (want - W.vx) * min(1, k * 2)
    if abs(want) < 0.05 and abs(W.vx) < 0.15 then nv = 0 end
    if abs(nv - W.vx) > 0.04 then setVel(W.e, nv, W.vy); W.vx = nv end
end

---------------------------------------------------------------------
-- 6. THE DRAWN WADER: body, tail, a neck that can dip, the head with its beak, the lure on its stalk,
--    the glow (your light picture) and two legs that step with planted feet
---------------------------------------------------------------------
local function rot(x, y, deg)
    local r = math.rad(deg)
    local c, s = cos(r), sin(r)
    return x * c - y * s, x * s + y * c
end
local PARTS = { "thighB", "shinB", "footB", "tail", "body", "neck", "stalk", "head", "lure", "glow",
                "thighF", "shinF", "footF" }
local function bindWader()
    if S.W then return true end
    local W = { c = {}, neckA = CONFIG.NECK_LEAN, headA = 4, tilt = 0, lureA = 0, lureV = 0,
                legs = { dist = 0, gk = 0, lastX = nil, pu = { 0, 0 } } }
    for _, k in ipairs(PARTS) do
        local c = take(k)
        if not c then
            for _, c2 in pairs(W.c) do give(c2) end
            return false
        end
        W.c[k] = c
    end
    local sh = CONFIG.FAR_SHADE
    for _, k in ipairs({ "thighB", "shinB", "footB" }) do sprColor(W.c[k], sh, sh, sh, 1) end
    S.W = W
    log("[Wader] the wader is ready: " .. seqLen(PARTS) .. " drawn pieces")
    return true
end
-- a point given as a fraction of a picture (0..1 from its top left), for a picture centred at (cx, cy),
-- size w x h, turned by `a` degrees (the picture faces right; f = -1 mirrors it)
local function picPoint(cx, cy, w, h, a, fx, fy)
    local f = S.face
    local ox, oy = rot(f * (fx - 0.5) * w, (0.5 - fy) * h, a)
    return cx + ox, cy + oy
end
-- a limb bone from (x1, y1) to (x2, y2): the picture stands upright with its joint at the top
local function bone(c, x1, y1, x2, y2, w)
    local dx, dy = x2 - x1, y2 - y1
    local len = sqrt(dx * dx + dy * dy)
    if len < 0.001 then return end
    local a = math.deg(atan2(dx, -dy))                     -- turned from straight down
    sprDraw(c, (x1 + x2) * 0.5, (y1 + y2) * 0.5, a, S.face * w, len)
end
-- two-bone reaching: where the knee goes for a hip at (hx, hy) and an ankle at (ax, ay).
-- A wader's leg bends BACKWARDS (like a heron's), so the knee goes behind the line.
local function solveKnee(hx, hy, ax, ay, L1, L2)
    local f = S.face
    local tx, ty = f * (ax - hx), ay - hy
    local d = sqrt(tx * tx + ty * ty)
    local far = (L1 + L2) * 0.999
    if d > far then tx, ty, d = tx / d * far, ty / d * far, far end
    if d < 0.01 then d = 0.01 end
    local c = clamp((L1 * L1 + d * d - L2 * L2) / (2 * L1 * d), -1, 1)
    local th = atan2(tx, -ty) - math.acos(c)
    return hx + f * L1 * sin(th), hy - L1 * cos(th), hx + f * tx, hy + ty
end
-- the legs' steps: each foot stays planted while the body moves over it, then lifts and swings forward
local function legStep()
    local W, L = S.W, S.W.legs
    local Z = CONFIG.WADER_SIZE
    local x = S.walker and S.walker.x
    if not fin(x) then return end
    local dt = S.dt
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
    local C = CONFIG.STEP_CYCLE * Z
    local D = CONFIG.STANCE
    local half = D * C * 0.5
    local ph = L.dist / C
    L.ph = ph
    L.bob = CONFIG.STEP_BOB * Z * L.gk * (1 - cos(4 * pi * ph)) * 0.5
    L.feet = L.feet or { {}, {} }
    for leg = 1, 2 do
        local u = (ph + ((leg == 1) and 0 or 0.5)) % 1
        local fx, fy, lift
        if u < D then fx, fy, lift = half - 2 * half * u / D, 0, 0
        else
            local q = (u - D) / (1 - D)
            fx = -half + 2 * half * q * q * (3 - 2 * q)
            fy = CONFIG.STEP_LIFT * Z * sin(pi * q)
            lift = q
        end
        local stand = ((leg == 1) and 0.10 or -0.10) * Z
        fx, fy = stand + (fx - stand) * L.gk, fy * L.gk
        L.feet[leg].fx, L.feet[leg].fy, L.feet[leg].lift = fx, fy, lift * L.gk
        if L.gk > 0.5 and L.pu[leg] > 0.75 and u < 0.25 then            -- this foot just came down
            if playCues then playCues(CONFIG.CUE_STEP) end
            L.stepAt = L.stepAt or {}
            L.stepAt[leg] = true
        end
        L.pu[leg] = u
    end
end
local function drawLeg(leg, side)
    local W, Z, f = S.W, CONFIG.WADER_SIZE, S.face
    local L = W.legs
    local F = L.feet and L.feet[leg]
    if not F then return end
    local hx, hy = S.A.x + f * CONFIG.HIP_AT[1] * Z, S.A.y + CONFIG.HIP_AT[2] * Z
    if side == "B" then hx = hx - f * CONFIG.LEG_SPREAD * Z end
    local L1, L2 = CONFIG.THIGH_SIZE[2] * Z, CONFIG.SHIN_SIZE[2] * Z
    local ankH = CONFIG.FOOT_SIZE[2] * Z * 0.75
    local ax, ay = S.A.x + f * F.fx, S.G + ankH + F.fy
    local kx, ky, ax2, ay2 = solveKnee(hx, hy, ax, ay, L1, L2)
    bone(W.c["thigh" .. side], hx, hy, kx, ky, CONFIG.THIGH_SIZE[1] * Z)
    bone(W.c["shin" .. side], kx, ky, ax2, ay2, CONFIG.SHIN_SIZE[1] * Z)
    -- the foot: flat on the floor when planted, toes drooping while it swings
    local fw, fh = CONFIG.FOOT_SIZE[1] * Z, CONFIG.FOOT_SIZE[2] * Z
    local fa = -f * 25 * sin(pi * (F.lift or 0))
    local cx, cy = rot(f * 0.125 * fw, -0.25 * fh, fa)
    sprDraw(W.c["foot" .. side], ax2 + cx, ay2 + cy, fa, f * fw, fh)
    if L.stepAt and L.stepAt[leg] then
        L.stepAt[leg] = nil
        if dustAt then dustAt(ax2, S.G + 0.05, 1) end
    end
end
-- the beak tip and the lure, kept for the powers
local function drawWader()
    local W = S.W
    if not W or not S.walker or not fin(S.G) then return end
    local Z, f = CONFIG.WADER_SIZE, S.face
    legStep()
    local t = S.t
    S.A.x = S.walker.x
    S.A.y = S.G + CONFIG.BODY_HEIGHT * Z - (W.legs.bob or 0) + 0.02 * sin(t * 1.7)
    local tilt = W.tilt
    local function toWorld(lx, ly)
        local rx, ry = rot(f * lx * Z, ly * Z, -f * tilt)
        return S.A.x + rx, S.A.y + ry
    end
    drawLeg(2, "B")
    -- tail and body
    local tx, ty = toWorld(CONFIG.TAIL_AT[1], CONFIG.TAIL_AT[2])
    local sway = 4 * sin(t * 2.3) + 6 * (W.legs.gk or 0) * sin(2 * pi * (W.legs.ph or 0))
    sprDraw(W.c.tail, tx, ty, -f * tilt + f * sway, f * CONFIG.TAIL_SIZE[1] * Z, CONFIG.TAIL_SIZE[2] * Z)
    sprDraw(W.c.body, S.A.x, S.A.y, -f * tilt, f * CONFIG.BODY_SIZE[1] * Z, CONFIG.BODY_SIZE[2] * Z)
    -- the neck: its bottom on the body, leaning forward (it dips right down to eat)
    local nx, ny = toWorld(CONFIG.NECK_AT[1], CONFIG.NECK_AT[2])
    local nA = W.neckA + tilt + 2 * sin(t * 1.3)
    local NL, NW = CONFIG.NECK_SIZE[2] * Z, CONFIG.NECK_SIZE[1] * Z
    local cx, cy = rot(0, NL * 0.5, -f * nA)
    sprDraw(W.c.neck, nx + cx, ny + cy, -f * nA, f * NW, NL)
    local topx, topy = rot(0, NL * 0.93, -f * nA)
    topx, topy = nx + topx, ny + topy
    -- the head: its joint on the top of the neck, the beak pointing forward (down to eat)
    local HW, HH = CONFIG.HEAD_SIZE[1] * Z, CONFIG.HEAD_SIZE[2] * Z
    local hA = W.headA + 2 * sin(t * 1.1 + 1)
    local J = CONFIG.HEAD_JOINT
    local ox, oy = rot(f * (0.5 - J[1]) * HW, (J[2] - 0.5) * HH, -f * hA)
    local hx, hy = topx + ox, topy + oy
    sprDraw(W.c.head, hx, hy, -f * hA, f * HW, HH)
    W.beakX, W.beakY = picPoint(hx, hy, HW, HH, -f * hA, 0.97, 0.53)
    W.eyeX, W.eyeY = picPoint(hx, hy, HW, HH, -f * hA, 0.25, 0.40)
    -- the stalk grows from its forehead and bends a little as it walks
    local sbx, sby = picPoint(hx, hy, HW, HH, -f * hA, CONFIG.STALK_JOINT[1], CONFIG.STALK_JOINT[2])
    local SW, SH = CONFIG.STALK_SIZE[1] * Z, CONFIG.STALK_SIZE[2] * Z
    local sA = hA * 0.6 + 5 * sin(t * 1.6) + 6 * (W.legs.gk or 0) * sin(4 * pi * (W.legs.ph or 0))
    local scx, scy = rot(f * (0.5 - 0.075) * SW, (0.964 - 0.5) * SH, -f * sA)
    scx, scy = sbx + scx, sby + scy
    sprDraw(W.c.stalk, scx, scy, -f * sA, f * SW, SH)
    local tipx, tipy = picPoint(scx, scy, SW, SH, -f * sA, 0.925, 0.07)
    -- the lure hangs from the tip and swings like a pendulum (it lags behind when the wader moves)
    local acc = (S.walker.vx - (W.lastVx or 0)) / max(S.dt, 0.001)
    W.lastVx = S.walker.vx
    W.lureV = W.lureV + (-W.lureA * 30 - W.lureV * 3 - clamp(acc, -20, 20) * 4) * S.dt
    W.lureA = clamp(W.lureA + W.lureV * S.dt, -40, 40)
    local LW, LH = CONFIG.LURE_SIZE[1] * Z, CONFIG.LURE_SIZE[2] * Z
    local lx, ly = rot(0, -LH * 0.5, W.lureA)
    W.lureX, W.lureY = tipx + lx, tipy + ly
    sprDraw(W.c.lure, W.lureX, W.lureY, W.lureA, f * LW, LH, S.light and 1 or 0.5)
    -- the glow: your light picture around the lure, pulsing while it shines
    if S.light then
        local g = CONFIG.GLOW_SIZE * Z * (1 + CONFIG.GLOW_PULSE * sin(t * 3.1)) * (W.glowBoost or 1)
        sprDraw(W.c.glow, W.lureX, W.lureY - LH * 0.1, (t * 12) % 360, g, g * 244 / 256, 0.95)
    else
        sprHide(W.c.glow)
    end
    drawLeg(1, "F")
end
local function hideWader()
    if not S.W then return end
    for _, c in pairs(S.W.c) do sprHide(c) end
end
