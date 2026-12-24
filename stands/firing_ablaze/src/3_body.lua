---------------------------------------------------------------------
-- 5. THE WALKER: one invisible solid block stands on the floor and slides along it; the drawn body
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
    local sx, sy = call(e, "getScale")
    local w, h = call(e, "getSize")
    local W = CONFIG.WALKER_SIZE
    if fin(sx) and fin(w) and w > 0.01 and fin(h) and h > 0.01 then
        setScale(e, sx * W[1] * CONFIG.STAND_SIZE / w, sy * W[2] * CONFIG.STAND_SIZE / h)
    end
    pcall(e.setVisible, e, 0); pcall(e.setColor, e, 1, 1, 1, 0); pcall(e.setDraggable, e, 0)
    pcall(e.freeze, e, 0); pcall(e.setGravityScale, e, 1)
    if e.freezeRotation then pcall(e.freezeRotation, e, 1) end
    pcall(e.setAngle, e, 0)
    pcall(e.setCollisionEnabled, e, 1)
    local cx, cy = camPos()
    walkerPlace(e, cx + CONFIG.SPAWN_OFFSET[1], cy + CONFIG.SPAWN_OFFSET[2])
    S.walker = { e = e, x = cx, y = cy, vx = 0, vy = 0, h = W[2] * CONFIG.STAND_SIZE }
    log("[Stand] the walker is ready")
    return S.walker
end
-- where the walker is now, and its speed; brought back if it fell off the map
local function walkerRead()
    local W = S.walker
    if not W then return false end
    if not isValid(W.e) then S.walker = nil; return false end
    local x, y = getPos(W.e)
    local cx, cy = camPos()
    if not (fin(x) and fin(y)) or abs(x - cx) > CONFIG.FALL_LIMIT or abs(y - cy) > CONFIG.FALL_LIMIT then
        walkerPlace(W.e, cx, cy + CONFIG.SPAWN_OFFSET[2])
        log("[Stand] the walker was lost: brought back to the camera")
        return false
    end
    W.x, W.y = x, y
    local vx, vy = getVel(W.e)
    W.vx, W.vy = vx or 0, vy or 0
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
local function walkerFreeze(on)
    local W = S.walker
    if not (W and isValid(W.e)) then return end
    pcall(W.e.freeze, W.e, on and 1 or 0); pcall(W.e.setCollisionEnabled, W.e, on and 0 or 1)
    if not on then
        pcall(W.e.setGravityScale, W.e, 1)
        if W.e.freezeRotation then pcall(W.e.freezeRotation, W.e, 1) end
    end
end

---------------------------------------------------------------------
-- 6. THE DRAWN BODY: every body part is a sprite hung from its joint (no ragdoll, nothing to break).
--    A "puppet" is one drawn body: the stand, or its copy from another world.
---------------------------------------------------------------------
local function rot(x, y, deg)
    local r = math.rad(deg)
    local c, s = cos(r), sin(r)
    return x * c - y * s, x * s + y * c
end
local BODY_KINDS = { "uarmB", "farmB", "thighB", "shinB", "footB", "low", "mid", "chest", "head",
                     "thighF", "shinF", "footF", "uarmF", "farmF" }
local function newPose()
    return { armF = { 18, 70 }, armB = { 10, 60 }, legF = { 14, -38 }, legB = { 4, -30 }, lean = -4, head = 0 }
end
-- takes a body's sprites from the pool (suffix "" = the stand, "2" = its copy)
local function bindPuppet(suffix)
    for i = 1, seqLen(BODY_KINDS) do
        if seqLen(S.pool[BODY_KINDS[i] .. suffix]) == 0 then return nil end
    end
    local body = {}
    for i = 1, seqLen(BODY_KINDS) do
        local k = BODY_KINDS[i]
        local c = take(k .. suffix)
        if not c then
            for _, c2 in pairs(body) do give(c2) end
            return nil
        end
        body[k] = c
        c.shade = (k:sub(-1) == "B") and CONFIG.BACK_SHADE or 1
    end
    return { body = body, A = { x = nil, y = nil }, pose = newPose(), face = 1, alpha = CONFIG.STAND_ALPHA,
             tint = { 1, 1, 1 }, jitter = 0, hidden = false, shownState = nil, walkPh = 0 }
end
-- the colour of the whole body: tint x shade, alpha (sent only when it changes)
local function puppetColor(P)
    local t, a, rv, RO = P.tint, P.alpha, P.reveal, CONFIG.REVEAL_ORDER
    for k, c in pairs(P.body) do
        local sh = c.shade or 1
        local aa = a
        if rv then aa = a * clamp((rv - (RO[k] or 0)) / 0.35, 0, 1) end
        sprColor(c, t[1] * sh, t[2] * sh, t[3] * sh, aa)
    end
end
local function puppetHide(P)
    if not P or P.shownState == false then return end
    P.shownState = false
    for _, c in pairs(P.body) do sprHide(c) end
end
-- one body sprite, centred at (x, y), turned a degrees, w x h metres, mirrored with the facing
local function bodyDraw(P, k, x, y, a, w, h)
    local c = P.body[k]
    if not c or not isValid(c.e) then return end
    local px = CONFIG.TEX_PX[k]
    if P.jitter > 0 then x = x + rand(-P.jitter, P.jitter) end
    sprScale(c, P.face * w / (px[1] * TEXEL), h / (px[2] * TEXEL))
    sprMove(c, x, y, a)
    sprShow(c)
end
-- a bone from joint (jx, jy) along angle a (0 = hanging straight down): returns its tip
local function bone(P, k, jx, jy, a, len, w)
    local dx, dy = rot(0, -len, a)
    bodyDraw(P, k, jx + dx * 0.5, jy + dy * 0.5, a, w, len)
    return jx + dx, jy + dy
end
-- how far below the chest its lowest foot is, for the pose it has now
local function footDrop(P)
    local B, f, K = CONFIG.BODY, P.face, CONFIG.STAND_SIZE
    local lean = f * P.pose.lean
    local low = 0
    for _, L in ipairs({ P.pose.legF, P.pose.legB }) do
        local _, hy = rot(f * B.hip[1] * K, B.hip[2] * K, lean)
        local a1 = f * L[1] + lean
        local _, ty = rot(0, -B.thigh[1] * K, a1)
        local _, sy = rot(0, -B.shin[1] * K, a1 + f * L[2])
        local y = hy + ty + sy - B.foot[2] * K * 0.55
        if y < low then low = y end
    end
    return -low
end
-- the whole body: facing f, chest at P.A, leaning, arm and leg angles from P.pose
local function posePuppet(P)
    if not P or not fin(P.A.x) then return end
    if P.hidden then puppetHide(P); return end
    P.shownState = true
    puppetColor(P)
    local B, Q, f, K = CONFIG.BODY, P.pose, P.face, CONFIG.STAND_SIZE
    local X, Y = P.A.x, P.A.y
    local lean = f * Q.lean
    local function W(x, y)
        local rx, ry = rot(f * x * K, y * K, lean)
        return X + rx, Y + ry
    end
    for _, k in ipairs({ "low", "mid", "chest" }) do
        local q = B[k]
        local x, y = W(q[1], q[2])
        bodyDraw(P, k, x, y, lean, q[3] * K, q[4] * K)
    end
    local function limb(side, arm, th, bend)
        local shift = (side == "B") and B.backShift or 0
        if arm then
            local jx, jy = W(B.shoulder[1] + shift, B.shoulder[2])
            local a1 = f * th + lean
            local ex, ey = bone(P, "uarm" .. side, jx, jy, a1, B.uarm[1] * K, B.uarm[2] * K)
            bone(P, "farm" .. side, ex, ey, a1 + f * bend, B.farm[1] * K, B.farm[2] * K)
        else
            local jx, jy = W(B.hip[1] + shift, B.hip[2])
            local a1 = f * th + lean
            local kx, ky = bone(P, "thigh" .. side, jx, jy, a1, B.thigh[1] * K, B.thigh[2] * K)
            local a2 = a1 + f * bend
            local ax, ay = bone(P, "shin" .. side, kx, ky, a2, B.shin[1] * K, B.shin[2] * K)
            local fx, fy = rot(f * B.foot[1] * K * 0.32, -B.foot[2] * K * 0.35, lean)
            bodyDraw(P, "foot" .. side, ax + fx, ay + fy, lean, B.foot[1] * K, B.foot[2] * K)
        end
    end
    limb("B", true, Q.armB[1], Q.armB[2])
    limb("B", false, Q.legB[1], Q.legB[2])
    limb("F", false, Q.legF[1], Q.legF[2])
    -- the head turns on the neck toward what it looks at
    local hq = B.head
    local hx, hy = W(hq[1], hq[2])
    bodyDraw(P, "head", hx, hy, lean + f * (Q.head or 0), hq[3] * K, hq[4] * K)
    limb("F", true, Q.armF[1], Q.armF[2])
end
-- the tip of an arm (its fist) in the world, from the pose
local function fistPos(P, front)
    P = P or S.P
    if not (P and fin(P.A.x)) then return S.A.x or 0, S.A.y or 0 end
    local B, f, K = CONFIG.BODY, P.face, CONFIG.STAND_SIZE
    local arm = front and P.pose.armF or P.pose.armB
    local lean = f * P.pose.lean
    local sx, sy = rot(f * (B.shoulder[1] + (front and 0 or B.backShift)) * K, B.shoulder[2] * K, lean)
    local a1 = f * arm[1] + lean
    local ux, uy = rot(0, -B.uarm[1] * K, a1)
    local fx, fy = rot(0, -B.farm[1] * K * 0.88, a1 + f * arm[2])
    return P.A.x + sx + ux + fx, P.A.y + sy + uy + fy
end

---------------------------------------------------------------------
-- 7. ANIMATIONS: idle, walking, guarding, the pose, and turning the head
--    (arm angles: 0 = hanging, 90 = straight forward; bend = the forearm's turn)
---------------------------------------------------------------------
local function armSet(arm, th, bend) arm[1], arm[2] = th, bend end
local function legSet(leg, th, bend) leg[1], leg[2] = th, bend end
local function blendTo(Q, T, k)
    for _, n in ipairs({ "armF", "armB", "legF", "legB" }) do
        Q[n][1] = Q[n][1] + (T[n][1] - Q[n][1]) * k
        Q[n][2] = Q[n][2] + (T[n][2] - Q[n][2]) * k
    end
    Q.lean = Q.lean + (T.lean - Q.lean) * k
end
local TGT = newPose()
-- standing: slow breathing, weight shifting, fists loose
local function animIdle(P, t)
    local b = sin(t * 2.1)
    -- Firing Ablaze stands tall with its arms hanging at its sides (as in your reference picture)
    armSet(TGT.armF, 5 + 2 * b, 12); armSet(TGT.armB, 1 + 2 * b, 8)
    legSet(TGT.legF, 4 + 1 * b, -6); legSet(TGT.legB, -2 + 1 * b, -4)
    TGT.lean = -1 + 1 * sin(t * 1.3)
    blendTo(P.pose, TGT, perTick(0.25, S.dt))
end
-- walking, the same way as the Roach Emperor: each foot stays planted on the floor while the body moves over it,
-- then lifts in an arc and swings forward to its next spot. The knees are found by two-bone solving, so the
-- planted foot never slides. The body dips a little at every step and the arms swing against the legs.
local function animWalk(P, speed)
    local B, SZ = CONFIG.BODY, CONFIG.STAND_SIZE
    local L1, L2 = B.thigh[1] * SZ, B.shin[1] * SZ
    local run = clamp(abs(speed) / CONFIG.RUN_SPEED, 0, 1)
    local C = CONFIG.STEP_CYCLE * SZ * (1 + 0.3 * run)        -- metres walked in one full step cycle
    -- the distance it really moved (not the speed it was asked for), so a planted foot never slides
    local x = P.A.x
    local dx = P.gLastX and abs(x - P.gLastX) or abs(speed) * S.dt
    if dx > 0.5 then dx = abs(speed) * S.dt end                 -- a jump in position (teleport, reset): ignore it
    P.gLastX = x
    P.gDist = ((P.gDist or 0) + dx) % (C * 1000)
    local ph = P.gDist / C
    local D = CONFIG.STANCE                                    -- share of the cycle a foot is planted
    local half = D * C * 0.5
    local H = (L1 + L2) * 0.95 - CONFIG.STEP_BOB * SZ * (1 - cos(4 * pi * ph)) * 0.5
    local lean = -2 - 4 * run
    local function leg(T, u)
        local fx, fy
        if u < D then
            fx, fy = half - 2 * half * u / D, 0                -- planted: slides back under the body as it moves
        else
            local q = (u - D) / (1 - D)
            fx = -half + 2 * half * q * q * (3 - 2 * q)          -- lifted: swings forward in an arc
            fy = CONFIG.STEP_LIFT * SZ * sin(pi * q)
        end
        local tx, ty = fx, -H + fy
        local d = sqrt(tx * tx + ty * ty)
        local far = (L1 + L2) * 0.999
        if d > far then tx, ty, d = tx / d * far, ty / d * far, far end
        if d < 0.001 then d = 0.001 end
        local c = clamp((L1 * L1 + d * d - L2 * L2) / (2 * L1 * d), -1, 1)
        local th = math.deg(atan2(tx, -ty)) + math.deg(math.acos(c))      -- the thigh, knee in front
        local kx, ky = L1 * sin(math.rad(th)), -L1 * cos(math.rad(th))
        local sh = math.deg(atan2(tx - kx, -(ty - ky)))                       -- the shin, down to the foot
        legSet(T, th - lean, sh - th)
        return u
    end
    local uF, uB = ph % 1, (ph + 0.5) % 1
    leg(TGT.legF, uF); leg(TGT.legB, uB)
    -- each arm swings back while the leg on its side swings forward
    local sw = CONFIG.ARM_SWING * (1 + 0.5 * run)
    armSet(TGT.armF, 3 - sw * cos(2 * pi * uF), 14 + 8 * run)
    armSet(TGT.armB, 1 - sw * cos(2 * pi * uB), 12 + 8 * run)
    TGT.lean = lean
    blendTo(P.pose, TGT, perTick(0.7, S.dt))
end
-- guarding: arms crossed in front of the face, leaning back
local function animGuard(P, t)
    armSet(TGT.armF, 75, 125); armSet(TGT.armB, 85, 135)
    legSet(TGT.legF, 22, -35); legSet(TGT.legB, -12, -25)
    TGT.lean = 6 + 2 * sin(t * 9)
    blendTo(P.pose, TGT, perTick(0.45, S.dt))
end
-- the pose: leaning back, one hand raised beside the face, the other across the chest, legs crossed
local POSES = {
    { armF = { 150, 55 }, armB = { 70, 125 }, legF = { -14, -18 }, legB = { 22, -12 }, lean = 12 },
    { armF = { 95, 140 }, armB = { 160, 30 }, legF = { 26, -30 }, legB = { -10, -20 }, lean = -12 },
}
local function animPose(P, which)
    local Q = POSES[which] or POSES[1]
    armSet(TGT.armF, Q.armF[1], Q.armF[2]); armSet(TGT.armB, Q.armB[1], Q.armB[2])
    legSet(TGT.legF, Q.legF[1], Q.legF[2]); legSet(TGT.legB, Q.legB[1], Q.legB[2])
    TGT.lean = Q.lean + 1.5 * sin(S.t * 1.7)
    blendTo(P.pose, TGT, perTick(0.18, S.dt))
end
-- crouching (sinking into a rift)
local function animCrouch(P, k)
    armSet(TGT.armF, 40, 110); armSet(TGT.armB, 30, 110)
    legSet(TGT.legF, 55 * k, -95 * k); legSet(TGT.legB, 30 * k, -80 * k)
    TGT.lean = 14 * k
    blendTo(P.pose, TGT, perTick(0.5, S.dt))
end
-- the head turns up or down toward (tx, ty)
local function lookAt(P, tx, ty)
    local want = 0
    if fin(tx) and fin(ty) and fin(P.A.x) then
        local hx, hy = P.A.x, P.A.y + CONFIG.BODY.head[2]
        local dx = abs(tx - hx)
        if dx > 0.05 or abs(ty - hy) > 0.05 then
            want = clamp(math.deg(atan2(ty - hy, max(0.3, dx))) * 0.7, -CONFIG.HEAD_TURN, CONFIG.HEAD_TURN)
        end
    end
    P.pose.head = (P.pose.head or 0) + (want - (P.pose.head or 0)) * perTick(0.2, S.dt)
end
-- the chest sits so the lowest foot touches the floor under the walker
local function standPlace()
    local W, P = S.walker, S.P
    if not (W and P) then return end
    local groundY = W.y - W.h * 0.5
    local ty = groundY + footDrop(P)
    if not fin(S.A.x) or abs(W.x - S.A.x) > 3 then S.A.x, S.A.y = W.x, ty
    else
        S.A.x = W.x
        S.A.y = S.A.y + (ty - S.A.y) * perTick(0.45, S.dt)
    end
    P.A.x, P.A.y, P.face = S.A.x, S.A.y, S.face
end
-- the stand's own body, taken once every sprite is found
local function bindBody()
    if S.P then return true end
    local P = bindPuppet("")
    if not P then return false end
    S.P = P
    log("[Stand] the stand is ready: 14 drawn body parts")
    return true
end
