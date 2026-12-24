---------------------------------------------------------------------
-- 5. THE WALKER: one hidden solid block walks on the floor. Everything you see is drawn around it,
--    so nothing is a ragdoll and nothing can come apart (the method of the working SCP and golem saves).
---------------------------------------------------------------------
local K = {}                        -- Verity's own functions (a table keeps the chip under the local limit)
local D2R = pi / 180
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
local function lerp(a, b, k) return a + (b - a) * k end
local function easeIO(q) q = clamp(q, 0, 1); return q * q * (3 - 2 * q) end
local function frac(v) return v - floor(v) end
local function boneAngle(x1, y1, x2, y2) return math.deg(atan2(x2 - x1, -(y2 - y1))) end
-- sizes the block e to w x h metres (from its own size, so any block works)
function K.sizeBlock(e, w, h)
    local sx, sy = call(e, "getScale")
    local w0, h0 = call(e, "getSize")
    if fin(sx) and fin(sy) and fin(w0) and w0 > 0.005 and fin(h0) and h0 > 0.005 then
        setScale(e, sx * w / w0, sy * h / h0)
        return true
    end
    return false
end
function K.walkerInit()
    if S.walker then return S.walker end
    local id = devId(CONFIG.WALKER_INPUT)
    local e = id and ent(id)
    if not (e and isValid(e)) then return nil end
    S.own[e._id] = true
    local W = CONFIG.WALKER_SIZE
    K.sizeBlock(e, W[1], W[2])
    pcall(e.setVisible, e, 0); pcall(e.setColor, e, 1, 1, 1, 0); pcall(e.setDraggable, e, 0)
    pcall(e.freeze, e, 0); pcall(e.setGravityScale, e, 1)
    if e.freezeRotation then pcall(e.freezeRotation, e, 1) end
    pcall(e.setAngle, e, 0)
    pcall(e.setCollisionEnabled, e, 1)
    local cx, cy = camPos()
    pcall(e.setPosition, e, cx + CONFIG.SPAWN_OFFSET[1], cy + CONFIG.SPAWN_OFFSET[2]); pcall(e.setVelocity, e, 0, 0)
    S.walker = { e = e, x = cx, y = cy, vx = 0, vy = 0, h = W[2], lastX = nil, stillT = 0 }
    S.everBound = true
    log("[Verity] its walker block is ready")
    return S.walker
end
-- where the walker is now; brought back if it fell off the map
function K.walkerRead()
    local W = S.walker
    if not W then return false end
    if not isValid(W.e) then S.walker = nil; log("[Verity] its walker block is gone"); return false end
    local x, y = getPos(W.e)
    local cx, cy = camPos()
    if not (fin(x) and fin(y)) or abs(x - cx) > CONFIG.FALL_LIMIT or abs(y - cy) > CONFIG.FALL_LIMIT then
        pcall(W.e.setPosition, W.e, cx, cy + CONFIG.SPAWN_OFFSET[2]); pcall(W.e.setVelocity, W.e, 0, 0)
        log("[Verity] its walker fell off the map: brought back to the camera")
        return false
    end
    W.x, W.y = x, y
    local vx, vy = getVel(W.e)
    W.vx, W.vy = vx or 0, vy or 0
    -- what is drawn follows the block smoothly, so physics jitter never shakes the body (golem method)
    local fx, fy = x, y - W.h / 2
    if not S.A.x or abs(S.A.x - fx) > 2 or abs(S.A.y - fy) > 2 then S.A.x, S.A.y = fx, fy
    else
        S.A.x = S.A.x + (fx - S.A.x) * perTick(0.5, S.dt)
        S.A.y = S.A.y + (fy - S.A.y) * perTick(0.35, S.dt)
    end
    return true
end
-- the sideways speed it wants (the floor and gravity do the rest); a small hop when it is stuck
function K.walkerDrive(want)
    local W = S.walker
    if not W then return end
    local k = perTick(CONFIG.ACCEL / 60, S.dt)
    local nv = W.vx + (want - W.vx) * min(1, k * 3)
    if abs(want) < 0.05 and abs(W.vx) < 0.15 then nv = 0 end
    local nvy = W.vy
    if abs(want) > 0.5 and W.lastX and abs(W.x - W.lastX) < 0.004 then
        W.stillT = W.stillT + S.dt
        if W.stillT > 0.5 and abs(W.vy) < 0.3 then W.stillT = 0; nvy = CONFIG.STUCK_HOP; S.stuckHops = (S.stuckHops or 0) + 1 end
    else W.stillT = 0 end
    W.lastX = W.x
    if abs(nv - W.vx) > 0.04 or nvy ~= W.vy then setVel(W.e, nv, nvy); W.vx, W.vy = nv, nvy end
end

---------------------------------------------------------------------
-- 6. THE SKELETON: joints in texture pixels (x forward, y up, 0 = the floor under the walker).
--    Each tick the pose is worked out here, then turned into world positions for the drawing and the
--    colliders. Legs take planted steps (two-bone reaching for the knees); arms swing or reach.
---------------------------------------------------------------------
local SK = {}                        -- skin pieces by kind, with their length and lean in their picture
for i = 1, seqLen(CONFIG.SKIN) do
    local d = CONFIG.SKIN[i]
    local px = CONFIG.TEX[d.tex]
    SK[d.kind] = { kind = d.kind, a = d.a, b = d.b, w = px[1], h = px[2],
                   len = sqrt((d.b[1] - d.a[1]) ^ 2 + (d.b[2] - d.a[2]) ^ 2),
                   slant = math.deg(atan2(d.b[1] - d.a[1], d.b[2] - d.a[2])) }
end
local L_TH, L_SH = SK.thighF.len, SK.shinF.len
local L_UA, L_FA, L_HA = SK.uarmF.len, SK.foreF.len, SK.handF.len
K.L_UA, K.L_FA, K.L_HA = L_UA, L_FA, L_HA
-- two-bone reaching: from a joint to a target (tx, ty) with bones L1, L2; the middle joint bends to
-- the side `side` (+1: knees forward, -1: elbows back)
local function solve2(tx, ty, L1, L2, side)
    local d = sqrt(tx * tx + ty * ty)
    if d < 1e-4 then tx, ty, d = 0, -1e-4, 1e-4 end
    local far, near = (L1 + L2) * 0.999, abs(L1 - L2) + 0.5
    if d > far then tx, ty, d = tx / d * far, ty / d * far, far
    elseif d < near then tx, ty, d = tx / d * near, ty / d * near, near end
    local c = clamp((L1 * L1 + d * d - L2 * L2) / (2 * L1 * d), -1, 1)
    local a = atan2(ty, tx) + side * math.acos(c)
    return cos(a) * L1, sin(a) * L1, tx, ty
end
K.solve2 = solve2
-- local pixel point -> world (scaled by S.grow, tipped over by S.tilt, mirrored by S.fs)
local function W(lx, ly)
    local k = S.grow
    local x, y = lx * k, ly * k
    local T = S.tilt
    if T ~= 0 then
        local r = T * D2R
        local c, s = cos(r), sin(r)
        x, y = x * c + y * s, -x * s + y * c
        y = y + S.lie
    end
    return S.A.x + (S.offX or 0) + S.fs * x * CONFIG.PX, S.A.y + (S.offY or 0) + y * CONFIG.PX
end
-- world point -> local pixels (for reaching toward things in the world)
local function toLocal(X, Y)
    local f = (abs(S.fs) > 0.06) and S.fs or S.face
    local x, y = (X - S.A.x - (S.offX or 0)) / (f * CONFIG.PX), (Y - S.A.y - (S.offY or 0)) / CONFIG.PX
    local T = S.tilt
    if T ~= 0 then
        y = y - S.lie
        local r = -T * D2R
        local c, s = cos(r), sin(r)
        x, y = x * c + y * s, -x * s + y * c
    end
    return x / S.grow, y / S.grow
end
K.W, K.toLocal = W, toLocal
local function dir(deg) local r = deg * D2R; return sin(r), cos(r) end
-- a point of a piece's picture, in local pixels, when its top joint is at (ax, ay) and its bone points
-- down at `bone` degrees (0 = straight down, + = the bottom swings forward)
local function texLocal(d, ax, ay, bone, px, py)
    local r = (bone - d.slant) * D2R
    local dx, dy = px - d.a[1], -(py - d.a[2])
    return ax + dx * cos(r) - dy * sin(r), ay + dx * sin(r) + dy * cos(r)
end
-- a bone hanging down at `bone` degrees from (x, y), `len` long: where it ends
local function hang(x, y, bone, len)
    local r = bone * D2R
    return x + sin(r) * len, y - cos(r) * len
end
K.hang = hang
local function bAng(x1, y1, x2, y2) return math.deg(atan2(x2 - x1, -(y2 - y1))) end

-- ONE FOOT'S STEP (a human gait). p = where this foot is in its cycle (0..1), st = share of the cycle on
-- the ground. Returns the ankle's offset (forward x, up y) from its stand point, the foot's pitch
-- (+ = toes up) and whether it is swinging.
--   on the ground: the heel lands (toes up), the foot goes flat and slides back under the body as it
--   walks over it, then the heel lifts and the foot rolls onto its toes (the ankle rises)
--   in the air: the foot first trails up behind (the knee bends), then swings forward and reaches out
function K.gait(p, stride, st, lift, kick, toe)
    toe = toe or CONFIG.TOE
    local half = st * stride * 0.5
    if p < st then
        local q = p / st
        local x = half * (1 - 2 * q)
        local pitch, y = 0, 0
        if q < 0.15 then pitch = 14 * (1 - q / 0.15)
        elseif q > 0.62 then
            local r = (q - 0.62) / 0.38
            pitch = -32 * r
            y = toe * sin(32 * r * D2R)
        end
        return x, y, pitch, false
    end
    local q = (p - st) / (1 - st)
    local e = easeIO(q)
    local x = -half + 2 * half * e
    local y = lift * sin(pi * q) + kick * sin(pi * clamp(q / 0.62, 0, 1)) * (1 - q) + toe * sin(32 * D2R) * (1 - q) ^ 3
    local pitch = lerp(-32, 10, easeIO(clamp(q * 1.3, 0, 1)))
    return x, y, pitch, true
end

-- works out every joint for this tick into S.P (local pixels)
function K.pose()
    local P = S.P
    if not P then P = {}; S.P = P end
    local C = CONFIG
    local amp, run = S.amp, S.run
    local t = S.t
    local stride = lerp(C.STRIDE[1], C.STRIDE[2], run) * (S.strideK or 1)
    local st = lerp(C.STANCE[1], C.STANCE[2], run)
    local lift = lerp(C.STEP_LIFT[1], C.STEP_LIFT[2], run)
    local kick = lerp(C.HEEL_KICK[1], C.HEEL_KICK[2], run)
    -- the hips: highest over the planted foot when walking, lowest there when running (it springs off it)
    local bc = cos(4 * pi * (S.phase - st * 0.5))
    local bob = (lerp(C.BOB[1], 0, run) * bc - C.BOB[2] * run * bc) * amp
    local air = S.air
    local hipY = C.FOOT_H + (L_TH + L_SH) * C.KNEE_BEND + bob - 5 * run * amp + sin(t * 1.6) * C.BREATHE * 0.4
    local hun = S.hunch or 0
    hipY = hipY + (S.idleHip or 0) - 26 * (S.land or 0) - 8 * (S.crouch or 0) - C.IDLE_SQUAT * hun
    -- fighting: knees bent, bouncing a little with every punch
    local fg = S.fight or 0
    if fg > 0.01 then hipY = hipY - C.FIGHT_SQUAT * fg + 2.5 * fg * sin(t * 37) end
    local hipX = (6 + 6 * run) * amp + C.IDLE_HIPS_BACK * hun
    P.hipX, P.hipY = hipX, hipY
    local swingF = false
    for j = 1, 2 do
        local side = (j == 1) and "F" or "B"
        local p = frac(S.phase + ((j == 1) and 0 or 0.5))
        local gx, gy, pitch, swing = K.gait(p, stride, st, lift, kick)
        local hx = hipX + ((j == 1) and 1 or -1) * C.HIP_SPREAD * 0.5
        local ax, ay = ((j == 1) and 4 or -4) + amp * gx, C.FOOT_H + amp * gy
        pitch = pitch * amp
        if S.stance then
            -- standing still: feet a little apart, the weight on one of them
            ax = ax + S.stance * ((j == 1) and 1 or -1)
        end
        if fg > 0.01 and amp < 0.5 then
            -- fighting stance: feet wide apart, one foot at a time shuffling forward and settling again
            ax = ax + fg * C.FIGHT_STANCE[j]
            local sp = (t / C.FIGHT_SHUFFLE) % 2
            if floor(sp) + 1 == j then
                local u = sin((sp % 1) * pi)
                ay = ay + fg * C.FIGHT_LIFT * u
                ax = ax + fg * 7 * u
                pitch = pitch + fg * 12 * u
            end
        end
        if air > 0 then
            -- in the air: one knee up, the other leg trailing
            ax, ay = lerp(ax, (j == 1) and 28 or -22, air), lerp(ay, hipY - ((j == 1) and 85 or 110), air)
            pitch = lerp(pitch, (j == 1) and 5 or -25, air)
        end
        local LG = S.legGo and S.legGo[side]
        if LG then ax, ay = lerp(ax, LG[1], LG[3]), lerp(ay, LG[2], LG[3]); pitch = lerp(pitch, -30, LG[3]) end
        -- a footstep (dust, and a soft thud) as a foot comes down
        if S.swing and S.swing[j] and not swing and amp > 0.4 and S.form == "verity" and not S.down then
            local wx, wy = W(ax, 0)
            K.stepFx(wx, wy, run)
        end
        S.swing = S.swing or {}; S.swing[j] = swing
        if j == 1 then swingF = swing end
        local kx, ky = solve2(ax - hx, ay - hipY, L_TH, L_SH, 1)
        P["hip" .. side] = { hx, hipY }
        P["knee" .. side] = { hx + kx, hipY + ky }
        P["ankle" .. side] = { ax, ay }
        P["footPitch" .. side] = pitch
    end
    -- the spine: waist, middle, chest, neck (upright; leaning into a run)
    local lean = run * C.RUN_LEAN * amp + (S.leanAdd or 0) + (S.idleLean or 0) - 6 * air + C.IDLE_HUNCH * hun
    local br = sin(t * 1.6) * 0.8
    local ov = C.SPINE_OV
    local x0, y0 = hipX, hipY + 3
    local sx, sy = dir(C.LEAN_WAIST + lean * 0.4)
    local x1, y1 = x0 + sx * (SK.waist.len - ov), y0 + sy * (SK.waist.len - ov)
    sx, sy = dir(C.LEAN_MIDDLE + lean * 0.7)
    local x2, y2 = x1 + sx * (SK.middle.len - ov), y1 + sy * (SK.middle.len - ov)
    sx, sy = dir(C.LEAN_TORSO + lean + br)
    local x3, y3 = x2 + sx * (SK.torso.len - ov), y2 + sy * (SK.torso.len - ov)
    -- the neck leaves the chest picture at NECK_BASE and slants forward of the chest into the back of the skull
    local tb = bAng(x3, y3, x2, y2)
    local nx, ny = texLocal(SK.torso, x3, y3, tb, C.NECK_BASE[1], C.NECK_BASE[2])
    local nsx, nsy = dir(C.LEAN_TORSO + lean + br + C.NECK_ANG + (S.neckAdd or 0) + (S.idleNeck or 0) + C.IDLE_NECK * hun)
    local nL = SK.neck.len * C.NECK_STRETCH
    local x4, y4 = nx + nsx * nL, ny + nsy * nL
    P.waist = { x0, y0, x1, y1 }; P.middle = { x1, y1, x2, y2 }; P.torso = { x3, y3, x2, y2 }; P.neck = { x4, y4, nx, ny }
    -- the head keeps the chest's angle (like your picture), plus where it looks and its small idle moves
    P.head = { x4, y4, C.HEAD_PITCH + (S.headAdd or 0) + (S.look or 0) + br * 0.4 + (S.idleHead or 0) + C.IDLE_HEAD * hun }
    -- shoulders sit on the chest picture
    local fx, fy = texLocal(SK.torso, x3, y3, tb, C.SHOULDER[1], C.SHOULDER[2])
    local bx, by = texLocal(SK.torso, x3, y3, tb, C.SHOULDER_BACK[1], C.SHOULDER_BACK[2])
    P.shoulderF, P.shoulderB = { fx, fy }, { bx, by }
    -- arms: hanging and swinging opposite the legs (pumping when it runs), or reaching for something
    for j = 1, 2 do
        local side = (j == 1) and "F" or "B"
        local sh = P["shoulder" .. side]
        local R = S.reach[side]
        local ex, ey, wx, wy
        P["stretch" .. side] = nil
        if not (R and R.x) and air > 0.03 and run * amp < 0.5 then      -- a jump (a sprint keeps pumping its arms)
            local a1 = 10 + lean * 0.5
            local dx0, dy0 = hang(sh[1], sh[2], a1, L_UA)
            local dwx, dwy = hang(dx0, dy0, a1 + 20, L_FA)
            R = { x = lerp(dwx, sh[1] + ((j == 1) and 70 or -40), air), y = lerp(dwy, sh[2] + ((j == 1) and 30 or -40), air), wrist = 10 }
        end
        if R and R.x then
            local tx, ty = R.x - sh[1], R.y - sh[2]
            local d = sqrt(tx * tx + ty * ty)
            if R.stretch and d > (L_UA + L_FA) * 0.97 then
                -- the arm shoots out: straight, the forearm stretched to the target
                ex, ey = sh[1] + tx / d * L_UA, sh[2] + ty / d * L_UA
                wx, wy = R.x, R.y
                P["stretch" .. side] = (d - L_UA) / L_FA
            else
                local kx, ky, rx, ry = solve2(tx, ty, L_UA, L_FA, -1)
                ex, ey = sh[1] + kx, sh[2] + ky
                wx, wy = sh[1] + rx, sh[2] + ry
            end
        else
            local swA = lerp(C.ARM_SWING[1], C.ARM_SWING[2], run) * amp * cos(2 * pi * S.phase) * ((j == 1) and -1 or 1)
            if swA < 0 then swA = swA * lerp(C.ARM_BACK[1], C.ARM_BACK[2], run) end   -- flung far back behind it
            local a1 = C.ARM_HANG + swA + lean * 0.4 + sin(t * 1.3 + j) * 1.5 + (S.idleArm or 0) * ((j == 1) and 1 or 0.5)
                       + C.IDLE_ARMS[j] * hun - C.IDLE_HUNCH * hun * 0.25
            local a2 = a1 + C.ELBOW_BEND + max(0, swA) * 0.5
            -- running: the arms pump opposite the legs with bent elbows (the forearm comes up as it swings forward)
            local rk = run * amp
            if rk > 0 then
                -- a sprinter's arms: elbows near a right angle, the hand driving up to the chin in front and
                -- back past the hip behind (the elbow opens a little on the back swing)
                local r1 = C.ARM_SPRINT + swA + lean * 0.2
                a1 = lerp(a1, r1, rk)
                a2 = lerp(a2, r1 + C.ARM_PUMP - max(0, -swA) * 0.2 + max(0, swA) * 0.15, rk)
            end
            ex, ey = hang(sh[1], sh[2], a1, L_UA)
            wx, wy = hang(ex, ey, a2, L_FA)
        end
        P["elbow" .. side] = { ex, ey }
        P["wrist" .. side] = { wx, wy }
        local fa = bAng(ex, ey, wx, wy)
        P["handAng" .. side] = fa + ((R and R.wrist) or (6 + (S.idleHand or 0) - run * amp * 30))
    end
    return P
end

---------------------------------------------------------------------
-- 7. DRAWING YOUR TEXTURES on the skeleton
---------------------------------------------------------------------
-- places a picture so that its pixel (px, py) is on the world point (X, Y), turned A degrees;
-- k stretches it along its own height (the shooting arm)
local function placeAt(c, d, px, py, X, Y, A, k, kw)
    k = k or 1
    kw = kw or 1
    local u = CONFIG.PX * S.grow
    local f = S.fs
    if abs(f) < 0.06 then f = (f < 0) and -0.06 or 0.06 end
    local ox, oy = (px - d.w * 0.5) * u * f * kw, (d.h * 0.5 - py) * u * k
    local r = A * D2R
    local cx, cy = X - (ox * cos(r) - oy * sin(r)), Y - (ox * sin(r) + oy * cos(r))
    local SC = u / TEXEL
    sprScale(c, SC * f * kw, SC * k)
    sprMove(c, cx, cy, A)
end
-- the world point of pixel (px, py) of a picture placed by placeAt
local function texWorld(d, apx, apy, X, Y, A, px, py)
    local u = CONFIG.PX * S.grow
    local dx, dy = (px - apx) * u * S.fs, -(py - apy) * u
    local r = A * D2R
    return X + dx * cos(r) - dy * sin(r), Y + dx * sin(r) + dy * cos(r)
end
K.texWorld = texWorld
local SHOWN = {}                     -- kind -> carrier
K.SHOWN = SHOWN
local function tint(c, kind)
    local back = string.sub(kind, -1) == "B"
    local s = back and CONFIG.BACK_SHADE or 1
    local r, g, b = s, s, s
    local h = S.t - S.hurtT
    if h < CONFIG.HURT_FLASH then local k = 1 - h / CONFIG.HURT_FLASH; g, b = g * (1 - 0.6 * k), b * (1 - 0.6 * k) end
    if S.down then r, g, b = r * 0.75, g * 0.75, b * 0.75 end
    sprColor(c, r, g, b, S.alpha or 1)
    sprShow(c)
end
-- a piece from its top joint (world ax, ay) to its bottom joint (world bx, by); k = stretched
-- while it climbs into a body, whatever has gone down into the opening is not drawn
local function clipped(kind, y1, y2)
    local Cl = S.clip
    if not Cl then return false end
    local side = string.sub(kind, -1)
    local k4 = string.sub(kind, 1, 4)
    if Cl.body and (k4 == "foot" or k4 == "shin" or k4 == "thig") then return true end   -- both legs are already inside
    if Cl.body and (k4 == "uarm" or k4 == "fore") and y1 < Cl.y then return true end    -- an arm whose root has gone in
    local on = Cl.body or (side == "F" and Cl.F and (string.sub(kind, 1, 4) == "foot" or string.sub(kind, 1, 4) == "shin" or string.sub(kind, 1, 4) == "thig"))
        or (side == "B" and Cl.B and (string.sub(kind, 1, 4) == "foot" or string.sub(kind, 1, 4) == "shin" or string.sub(kind, 1, 4) == "thig"))
    return on and math.max(y1, y2) < Cl.y
end
K.clipped = clipped
local function piece(kind, ax, ay, bx, by, k, kw)
    local c = SHOWN[kind]
    if not c then return end
    if clipped(kind, ay, by) then sprHide(c); return end
    -- a piece half inside: drawn only down to the opening
    local Cl = S.clip
    if Cl and by < Cl.y and ay > Cl.y and (Cl.body or Cl[string.sub(kind, -1)]) and (string.sub(kind, 1, 4) == "shin" or string.sub(kind, 1, 4) == "thig") then
        local f = (ay - Cl.y) / (ay - by)
        bx, by = ax + (bx - ax) * f, ay + (by - ay) * f
        k = (k or 1) * math.max(0.05, f)
    end
    local d = SK[kind]
    local slant = d.slant
    if (k and abs(k - 1) > 0.01) or (kw and abs(kw - 1) > 0.01) then
        k, kw = k or 1, kw or 1
        slant = math.deg(atan2((d.b[1] - d.a[1]) * kw, (d.b[2] - d.a[2]) * k))
    else k, kw = nil, nil end
    local A = boneAngle(ax, ay, bx, by) - ((S.fs < 0) and -1 or 1) * slant
    placeAt(c, d, d.a[1], d.a[2], ax, ay, A, k, kw)
    tint(c, kind)
    return A
end
function K.drawBody()
    local P = K.pose()
    local G = S.G or {}                -- world points, for the colliders and the powers
    S.G = G
    local function wp(p) local x, y = W(p[1], p[2]); return x, y end
    -- LEGS (back first)
    for _, side in ipairs({ "B", "F" }) do
        local HX, HY = wp(P["hip" .. side])
        local KX, KY = wp(P["knee" .. side])
        local AX, AY = wp(P["ankle" .. side])
        local fp = P["footPitch" .. side]
        local c = SHOWN["foot" .. side]
        if c and clipped("foot" .. side, AY + 0.06, AY + 0.06) then sprHide(c); c = nil end
        if c then
            local A = S.fs >= 0 and (fp - S.tilt) or -(fp - S.tilt)
            local d = SK["foot" .. side]
            placeAt(c, d, d.a[1], d.a[2], AX, AY, A)
            tint(c, "foot" .. side)
        end
        piece("shin" .. side, KX, KY, AX, AY)
        piece("thigh" .. side, HX, HY, KX, KY)
        G["thigh" .. side] = { HX, HY, KX, KY }
        G["shin" .. side] = { KX, KY, AX, AY }
    end
    -- BODY
    local Pw, Pm, Pt, Pn = P.waist, P.middle, P.torso, P.neck
    local x0, y0 = W(Pw[1], Pw[2]); local x1, y1 = W(Pw[3], Pw[4])
    piece("waist", x1, y1, x0, y0)
    local x2, y2 = W(Pm[3], Pm[4])
    piece("middle", x2, y2, x1, y1)
    local x3, y3 = W(Pt[1], Pt[2])
    local torsoA = piece("torso", x3, y3, x2, y2) or 0
    G.belly = { x0, y0, x2, y2 }; G.chest = { x2, y2, x3, y3 }
    -- NECK and HEAD: laid on the chest exactly where your picture has them, turning with the chest
    local tk = SK.torso
    local NA, HAT = CONFIG.NECK_AT, CONFIG.HEAD_AT
    local nk = SK.neck
    local cn = SHOWN.neck
    if cn and S.clip and S.clip.body and y3 < S.clip.y then sprHide(cn); cn = nil end
    if cn then
        local cx, cy = nk.w * 0.5, nk.h * 0.5
        local X, Y = texWorld(tk, tk.a[1], tk.a[2], x3, y3, torsoA, NA[1] + cx, NA[2] + cy)
        placeAt(cn, nk, cx, cy, X, Y, torsoA)
        tint(cn, "neck")
    end
    local hk0 = SK.head
    local x4, y4 = texWorld(tk, tk.a[1], tk.a[2], x3, y3, torsoA, HAT[1] + hk0.a[1], HAT[2] + hk0.a[2])
    -- HEAD (it turns a little about the back of the skull: looking at livings, its idle tilts)
    local hp = P.head[3]
    local HA = torsoA + (S.fs >= 0 and 1 or -1) * hp
    local hk = SK.head
    local ch = SHOWN.head
    if ch and S.clip and S.clip.body and y4 + 0.25 * S.grow < S.clip.y then sprHide(ch); ch = nil end
    if ch then placeAt(ch, hk, hk.a[1], hk.a[2], x4, y4, HA); tint(ch, "head") end
    local s1, s2 = CONFIG.HEAD_SPOT[1], CONFIG.HEAD_SPOT[2]
    local h1x, h1y = texWorld(hk, hk.a[1], hk.a[2], x4, y4, HA, s1[1], s1[2])
    local h2x, h2y = texWorld(hk, hk.a[1], hk.a[2], x4, y4, HA, s2[1], s2[2])
    G.head = { h1x, h1y, h2x, h2y }
    -- ARMS
    for _, side in ipairs({ "B", "F" }) do
        local sh, el, wr = P["shoulder" .. side], P["elbow" .. side], P["wrist" .. side]
        local SX, SY = wp(sh)
        local EX, EY = wp(el)
        local WX, WY = wp(wr)
        piece("uarm" .. side, SX, SY, EX, EY)
        piece("fore" .. side, EX, EY, WX, WY, P["stretch" .. side])
        local hx2, hy2 = hang(wr[1], wr[2], P["handAng" .. side], L_HA)
        local HX2, HY2 = wp({ hx2, hy2 })
        if S.clip and S.clip.body and math.max(WY, HY2) < S.clip.y then local c = SHOWN["hand" .. side]; if c then sprHide(c) end
        else piece("hand" .. side, WX, WY, HX2, HY2) end
        G["uarm" .. side] = { SX, SY, EX, EY }
        G["fore" .. side] = { EX, EY, WX, WY }
        G["tip" .. side] = { HX2, HY2 }
        G["grip" .. side] = { (WX + HX2) * 0.5, (WY + HY2) * 0.5 }
    end
end
function K.hideSkin()
    for k, c in pairs(SHOWN) do sprHide(c) end
end
function K.bindSprites()
    if S.skinBound then return end
    local miss = 0
    for i = 1, seqLen(CONFIG.SKIN) do
        local k = CONFIG.SKIN[i].kind
        if not SHOWN[k] then
            local c = take(k)
            if c then SHOWN[k] = c else miss = miss + 1 end
        end
    end
    S.skinBound = true
    log("[Verity] its body is drawn from " .. (seqLen(CONFIG.SKIN) - miss) .. "/" .. seqLen(CONFIG.SKIN) .. " pictures")
end

---------------------------------------------------------------------
-- 8. COLLIDERS: hidden solid blocks over the head, chest, belly, legs and arms, placed on the drawn
--    body every tick. A block's lost health is damage to Verity there (topped back up at once).
---------------------------------------------------------------------
function K.hbInit()
    if S.hbReady then return end
    -- three a tick, so starting up never asks the game for too much at once
    S.hbI = S.hbI or 0
    S.hbN = S.hbN or 0
    for _ = 1, 3 do
        S.hbI = S.hbI + 1
        local i = S.hbI
        if i > seqLen(CONFIG.HITBOX) then
            S.hbReady = true
            log("[Verity] colliders ready: " .. S.hbN .. "/" .. seqLen(CONFIG.HITBOX))
            return
        end
        local id = devId("hb" .. i)
        local e = id and ent(id)
        if e and isValid(e) then K.hbTake(i, e); S.hbN = S.hbN + 1 end
    end
end
function K.hbTake(i, e)
    local H = CONFIG.HITBOX[i]
    S.own[e._id] = true
    pcall(e.setVisible, e, 0); pcall(e.setColor, e, 1, 1, 1, 0); pcall(e.setDraggable, e, 0)
    pcall(e.setGravityScale, e, 0); pcall(e.freeze, e, 1); pcall(e.setCollisionEnabled, e, 1)
    S.hb[i] = { e = e, k = H.k, w = H.w, len = nil, hp = {}, solid = true, x = nil, y = nil, a = nil }
end
-- where each collider goes: { x1, y1, x2, y2 } from the drawing
local function hbSeg(k)
    local G = S.G
    if not G then return nil end
    local g = G[k]
    if not g then return nil end
    if k == "shinF" or k == "shinB" then
        -- only the upper part of the shin, so it never touches its own walker block at the feet
        return g[1], g[2], g[1] + (g[3] - g[1]) * 0.65, g[2] + (g[4] - g[2]) * 0.65
    end
    return g[1], g[2], g[3], g[4]
end
function K.hbStep()
    K.hbInit()
    if not S.hbReady then return end
    local Wk0 = S.walker
    local airborne = (Wk0 and abs(Wk0.vy or 0) > 0.6) or S.t - S.jumpT < 0.6
    local hide = S.form ~= "verity" or S.down or airborne or (S.act and S.act.kind == "enter")
    local Wk = S.walker
    -- in a barrage its arms go through the living it holds (their colliders are not solid)
    local armsThrough = S.act and (S.act.kind == "barrage" or S.act.kind == "stab")
    for i = 1, seqLen(CONFIG.HITBOX) do
        local H = S.hb[i]
        local k0 = CONFIG.HITBOX[i].k
        local hideI = hide or (armsThrough and (string.sub(k0, 1, 4) == "uarm" or string.sub(k0, 1, 4) == "fore"))
        if H and (i % 2 == S.frame % 2 or H.solid ~= not hideI) then
            if not isValid(H.e) then
                S.hb[i] = nil
                K.hbReplace(i)
            else
                local x1, y1, x2, y2 = hbSeg(H.k)
                if x1 then
                    local L = max(0.1, sqrt((x2 - x1) ^ 2 + (y2 - y1) ^ 2))
                    if not H.len or abs(L - H.len) > 0.06 then
                        if K.sizeBlock(H.e, H.w, L) then H.len = L end
                    end
                    local cx, cy = (x1 + x2) / 2, (y1 + y2) / 2
                    local a = boneAngle(x1, y1, x2, y2)
                    if not H.x or abs(cx - H.x) + abs(cy - H.y) > CONFIG.HB_SEND_POS then
                        H.x, H.y = cx, cy; call(H.e, "setPosition", cx, cy)
                    end
                    if not H.a or abs(a - H.a) > CONFIG.HB_SEND_ANG then H.a = a; call(H.e, "setAngle", a) end
                    -- not solid while it is hidden, lying down, or right over its own walker block
                    local low = min(y1, y2) - H.w * 0.5
                    local solid = not hideI
                    if solid and Wk and Wk.x and low < Wk.y + Wk.h * 0.5 + CONFIG.HB_FLOOR_GAP and abs(cx - Wk.x) < 0.5 + L * 0.5 then solid = false end
                    if solid ~= H.solid then H.solid = solid; call(H.e, "setCollisionEnabled", solid and 1 or 0) end
                end
            end
        end
    end
end
-- a broken collider is replaced by a copy of another one
function K.hbReplace(i)
    if not (spawn and spawn.clone) then return end
    for j = 1, seqLen(CONFIG.HITBOX) do
        local H = S.hb[j]
        if H and isValid(H.e) then
            local ok, id = pcall(spawn.clone, H.e._id, S.A.x or 0, (S.A.y or 0) + 1)
            if ok then S.req[seqLen(S.req) + 1] = { kind = "hb", id = id, slot = i } end
            log("[Verity] collider " .. CONFIG.HITBOX[i].k .. " broke: making a new one")
            return
        end
    end
end
-- how much health a block lost since last time (then it is filled back up)
function K.blockHp(e, B)
    local hp = call(e, "getHealth")
    if not fin(hp) then return 0 end
    if not B.base then
        call(e, "setHealth", 100000)
        local h2 = call(e, "getHealth")
        B.base = (fin(h2) and h2 > hp) and h2 or hp
        return 0
    end
    local lost = B.base - hp
    if lost > 0.01 then call(e, "setHealth", B.base); return lost end
    return 0
end
