---------------------------------------------------------------------
-- 5. THE WALKER: one hidden solid block walks on the floor. Everything you see is drawn around it,
--    so nothing is a ragdoll and nothing can come apart (the method of the working SCP and golem saves).
---------------------------------------------------------------------
local K = {}                        -- the wendigo's own functions (a table keeps the chip under the local limit)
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
    log("[Wendigo] its walker block is ready")
    return S.walker
end
-- where the walker is now; brought back if it fell off the map
function K.walkerRead()
    local W = S.walker
    if not W then return false end
    if not isValid(W.e) then S.walker = nil; log("[Wendigo] its walker block is gone"); return false end
    local x, y = getPos(W.e)
    local cx, cy = camPos()
    if not (fin(x) and fin(y)) or abs(x - cx) > CONFIG.FALL_LIMIT or abs(y - cy) > CONFIG.FALL_LIMIT then
        pcall(W.e.setPosition, W.e, cx, cy + CONFIG.SPAWN_OFFSET[2]); pcall(W.e.setVelocity, W.e, 0, 0)
        log("[Wendigo] its walker fell off the map: brought back to the camera")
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
-- two-bone reaching: from a joint to a target (tx, ty) with bones L1, L2; the middle joint bends to
-- the side `side` (+1: knees forward, -1: elbows back and down)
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
    return S.A.x + S.fs * x * CONFIG.PX, S.A.y + y * CONFIG.PX
end
-- world point -> local pixels (for reaching toward things in the world)
local function toLocal(X, Y)
    local f = (abs(S.fs) > 0.06) and S.fs or S.face
    local x, y = (X - S.A.x) / (f * CONFIG.PX), (Y - S.A.y) / CONFIG.PX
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
local function bAng(x1, y1, x2, y2) return math.deg(atan2(x2 - x1, -(y2 - y1))) end

-- works out every joint for this tick into S.P (local pixels)
function K.pose()
    local P = S.P
    if not P then P = {}; S.P = P end
    local C = CONFIG
    local amp, run = S.amp, S.run
    local t = S.t
    -- legs and hips
    local stride = lerp(C.STRIDE[1], C.STRIDE[2], run)
    local st = lerp(C.STANCE[1], C.STANCE[2], run)
    local lift = lerp(C.STEP_LIFT[1], C.STEP_LIFT[2], run)
    local bob = -lerp(C.BOB[1], C.BOB[2], run) * amp * 0.5 * (1 - cos(4 * pi * S.phase))
    local quad, crouch, air = S.quad, S.crouch, S.air
    local legLen = lerp(C.KNEE_BEND, C.STALK_HIP, crouch)
    local hipY = C.FOOT_H + (L_TH + L_SH) * legLen + bob + sin(t * 1.7) * C.BREATHE * 0.4
    hipY = lerp(hipY, C.QUAD_HIP + bob * 1.5, quad)
    hipY = hipY + (S.idleHip or 0) - 30 * (S.land or 0)
    local hipX = -8 * run - 10 * quad
    P.hipX, P.hipY = hipX, hipY
    for j = 1, 2 do
        local side = (j == 1) and "F" or "B"
        local p = frac(S.phase + ((j == 1) and 0 or 0.5))
        local x, y, pitch = 0, 0, 0
        local swing = false
        if p < st then
            local q = p / st
            x = st * stride * (0.5 - q)
        else
            local q = (p - st) / (1 - st)
            x = -st * stride * 0.5 + easeIO(q) * st * stride
            y = sin(pi * q) * lift
            pitch = -28 * sin(pi * q)
            swing = true
        end
        local hx = hipX + ((j == 1) and 1 or -1) * C.HIP_SPREAD * 0.5
        local ax, ay = ((j == 1) and 10 or -10) + amp * x - 20 * quad, C.FOOT_H + amp * y
        if air > 0 then
            -- in the air: knees pulled up, feet tucked under it
            ax, ay = lerp(ax, ((j == 1) and 30 or -15), air), lerp(ay, hipY - 75, air)
            pitch = lerp(pitch, -35, air)
        end
        -- footsteps: dust (and a thud when it runs) as a foot comes down
        if S.swing and S.swing[j] and not swing and amp > 0.4 and S.form == "wendigo" and not S.down then
            local wx, wy = W(ax, 0)
            K.stepFx(wx, wy, run)
        end
        S.swing = S.swing or {}; S.swing[j] = swing
        local kx, ky = solve2(ax - hx, ay - hipY, L_TH, L_SH, 1)
        P["hip" .. side] = { hx, hipY }
        P["knee" .. side] = { hx + kx, hipY + ky }
        P["ankle" .. side] = { ax, ay }
        P["footPitch" .. side] = pitch * amp
    end
    -- the spine: waist, middle, chest, neck, each leaning further forward (hunched)
    local lean = run * C.RUN_LEAN * (1 - quad) + (S.leanAdd or 0) + quad * C.QUAD_LEAN + crouch * C.STALK_LEAN
        + (S.idleLean or 0) - 10 * air
    local br = sin(t * 1.7) * 1.2
    local ov = C.SPINE_OV
    local x0, y0 = hipX, hipY + 3
    local sx, sy = dir(C.LEAN_WAIST + lean * 0.3)
    local x1, y1 = x0 + sx * (SK.waist.len - ov), y0 + sy * (SK.waist.len - ov)
    sx, sy = dir(C.LEAN_MIDDLE + lean * 0.6)
    local x2, y2 = x1 + sx * (SK.middle.len - ov), y1 + sy * (SK.middle.len - ov)
    local lt = C.LEAN_TORSO + lean + br
    sx, sy = dir(lt)
    local x3, y3 = x2 + sx * (SK.torso.len - ov), y2 + sy * (SK.torso.len - ov)
    local nx, ny = x3 - sx * 6, y3 - sy * 6
    local nsx, nsy = dir(C.LEAN_NECK + lean * 0.5 - quad * 40 - crouch * 10 + (S.neckAdd or 0) + (S.idleNeck or 0))
    local x4, y4 = nx + nsx * (SK.neck.len - ov), ny + nsy * (SK.neck.len - ov)
    P.waist = { x0, y0, x1, y1 }; P.middle = { x1, y1, x2, y2 }; P.torso = { x3, y3, x2, y2 }; P.neck = { x4, y4, nx, ny }
    P.head = { x4, y4, C.HEAD_PITCH + (S.headAdd or 0) + br * 0.5 + quad * 30 + crouch * 12 + (S.idleHead or 0) }
    -- shoulders sit on the chest picture
    local tb = bAng(x3, y3, x2, y2)
    local fx, fy = texLocal(SK.torso, x3, y3, tb, C.SHOULDER[1], C.SHOULDER[2])
    local bx, by = texLocal(SK.torso, x3, y3, tb, C.SHOULDER_BACK[1], C.SHOULDER_BACK[2])
    P.shoulderF, P.shoulderB = { fx, fy }, { bx, by }
    -- arms: swinging with the walk, or reaching for something (S.reach)
    for j = 1, 2 do
        local side = (j == 1) and "F" or "B"
        local sh = P["shoulder" .. side]
        local R = S.reach[side]
        local ex, ey, wx, wy
        if not (R and R.x) and quad > 0.02 then
            -- on all fours: the hands take steps too (a quarter cycle after the feet)
            local p = frac(S.phase + ((j == 1) and 0.25 or 0.75))
            local st2 = 0.45
            local gx, gy = 0, 0
            if p < st2 then gx = st2 * stride * (0.5 - p / st2)
            else local q = (p - st2) / (1 - st2); gx = -st2 * stride * 0.5 + easeIO(q) * st2 * stride; gy = sin(pi * q) * 40 end
            local sw = lerp(C.ARM_SWING[1], C.ARM_SWING[2], run) * amp * sin(2 * pi * S.phase + ((j == 1) and pi or 0))
            local a1 = 10 + sw + lean * 0.5
            local dx0, dy0 = hang(sh[1], sh[2], a1, L_UA)
            local dwx, dwy = hang(dx0, dy0, a1 + 30, L_FA)
            R = { x = lerp(dwx, sh[1] + 50 + gx * amp, quad), y = lerp(dwy, C.HAND_FLOOR + gy * amp, quad), wrist = lerp(12, 70, quad) }
        elseif not (R and R.x) and air > 0.03 then
            -- in the air: the arms come up and forward
            local a1 = 10 + lean * 0.5
            local dx0, dy0 = hang(sh[1], sh[2], a1, L_UA)
            local dwx, dwy = hang(dx0, dy0, a1 + 30, L_FA)
            R = { x = lerp(dwx, sh[1] + 70, air), y = lerp(dwy, sh[2] - 10, air), wrist = lerp(12, 30, air) }
        end
        if R and R.x then
            local tx, ty = R.x - sh[1], R.y - sh[2]
            local kx, ky, rx, ry = solve2(tx, ty, L_UA, L_FA, -1)
            ex, ey = sh[1] + kx, sh[2] + ky
            wx, wy = sh[1] + rx, sh[2] + ry
        else
            local sw = lerp(C.ARM_SWING[1], C.ARM_SWING[2], run) * amp * sin(2 * pi * S.phase + ((j == 1) and pi or 0))
            local a1 = 10 + sw + lean * 0.5 + sin(t * 1.3 + j) * 2 + (S.idleArm or 0) * ((j == 1) and 1 or 0.4)
            ex, ey = hang(sh[1], sh[2], a1, L_UA)
            local a2 = a1 + 22 + 14 * amp + run * 25
            wx, wy = hang(ex, ey, a2, L_FA)
        end
        P["elbow" .. side] = { ex, ey }
        P["wrist" .. side] = { wx, wy }
        local fa = bAng(ex, ey, wx, wy)
        P["handAng" .. side] = fa + ((R and R.wrist) or 12) + (S.idleHand or 0)
    end
    return P
end

---------------------------------------------------------------------
-- 7. DRAWING YOUR TEXTURES on the skeleton. Broken limbs hang loose with a bone in the gap.
---------------------------------------------------------------------
-- places a picture so that its pixel (px, py) is on the world point (X, Y), turned A degrees
local function placeAt(c, d, px, py, X, Y, A)
    local u = CONFIG.PX * S.grow
    local f = S.fs
    if abs(f) < 0.06 then f = (f < 0) and -0.06 or 0.06 end
    local ox, oy = (px - d.w * 0.5) * u * f, (d.h * 0.5 - py) * u
    local r = A * D2R
    local cx, cy = X - (ox * cos(r) - oy * sin(r)), Y - (ox * sin(r) + oy * cos(r))
    local SC = u / TEXEL
    sprScale(c, SC * f, SC)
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
local function tint(c, kind)
    local back = string.sub(kind, -1) == "B" and kind ~= "jaw"
    local s = back and CONFIG.BACK_SHADE or 1
    local r, g, b = s, s, s
    local h = S.t - S.hurtT
    if h < CONFIG.HURT_FLASH then local k = 1 - h / CONFIG.HURT_FLASH; g, b = g * (1 - 0.6 * k), b * (1 - 0.6 * k) end
    if S.shiftGlow then local k = S.shiftGlow; r, g, b = r * (1 - 0.3 * k), g * (1 - 0.5 * k), b * (1 - 0.5 * k) end
    sprColor(c, r, g, b, 1)
    sprShow(c)
end
-- a piece from its top joint (world WA) to its bottom joint (world WB)
local function piece(kind, ax, ay, bx, by)
    local c = SHOWN[kind]
    if not c then return end
    local d = SK[kind]
    local A = boneAngle(ax, ay, bx, by) - ((S.fs < 0) and -1 or 1) * d.slant
    placeAt(c, d, d.a[1], d.a[2], ax, ay, A)
    tint(c, kind)
    return A
end
-- a bone in the gap between two broken pieces
local function boneIn(i, x1, y1, x2, y2)
    local B = S.bones[i]
    if not B then B = take("bone"); S.bones[i] = B end
    if not B then return end
    local L = CONFIG.BONE_LEN * S.grow
    local A = boneAngle(x1, y1, x2, y2)
    local px = CONFIG.TEX.w12
    local bp = CONFIG.BONE_PX
    -- the bone's own pixels are BONE_PX big inside the picture: scale so they are L long
    local sc = L / (bp[2] * TEXEL)
    sprScale(B, sc * 0.8, sc)
    -- the bone's pixels are at (5..13, 5..12) of a 26 x 22 picture: move the centre onto the gap
    local ox, oy = (9 - px[1] * 0.5) * TEXEL * sc * 0.8, (px[2] * 0.5 - 8.5) * TEXEL * sc
    local r = A * D2R
    sprMove(B, (x1 + x2) / 2 - (ox * cos(r) - oy * sin(r)), (y1 + y2) / 2 - (ox * sin(r) + oy * cos(r)), A)
    sprColor(B, 1, 1, 1, 1); sprShow(B)
end
-- a broken limb's hanging pieces: hanging from (x, y) with a gap, swinging a little
local function sway(k) return sin(S.t * 2.3 + k) * 9 end
function K.drawBody()
    local P = K.pose()
    local G = {}                     -- world points, for the colliders
    S.G = G
    local nb = 0
    local gap = CONFIG.BONE_GAP / CONFIG.PX
    local BR = S.broken
    local function wp(p) local x, y = W(p[1], p[2]); return x, y end
    -- LEGS (back first)
    for _, side in ipairs({ "B", "F" }) do
        local hip, knee, ank = P["hip" .. side], P["knee" .. side], P["ankle" .. side]
        local hx, hy = hip[1], hip[2]
        local kx, ky, ax, ay = knee[1], knee[2], ank[1], ank[2]
        local fp = P["footPitch" .. side]
        local seed = (side == "F") and 0 or 2
        if BR["thigh" .. side] then
            -- the whole leg hangs from the hip, the bone shows in the gap
            local b0 = 12 + sway(seed)
            local sx, sy = hang(hx, hy, b0, gap)
            kx, ky = hang(sx, sy, b0, L_TH)
            ax, ay = hang(kx, ky, b0 + 6, L_SH)
            if ay < 4 then ay = 4 end
            fp = -50
            nb = nb + 1; local X1, Y1 = wp({ hx, hy }); local X2, Y2 = wp({ sx, sy }); boneIn(nb, X1, Y1, X2, Y2)
            hx, hy = sx, sy
        elseif BR["shin" .. side] then
            local b0 = 5 + sway(seed + 1)
            local sx, sy = hang(kx, ky, b0, gap)
            nb = nb + 1; local X1, Y1 = wp({ kx, ky }); local X2, Y2 = wp({ sx, sy }); boneIn(nb, X1, Y1, X2, Y2)
            ax, ay = hang(sx, sy, b0, L_SH)
            if ay < 4 then ay = 4 end
            fp = -45
            P["shinTop" .. side] = { sx, sy }
        end
        local HX, HY = wp({ hx, hy })
        local KX, KY = wp({ kx, ky })
        local AX, AY = wp({ ax, ay })
        local stx, sty = KX, KY
        if P["shinTop" .. side] and BR["shin" .. side] then stx, sty = wp(P["shinTop" .. side]) end
        -- the foot is placed flat (or pointed) rather than along a bone
        local c = SHOWN["foot" .. side]
        if c then
            local A = S.fs >= 0 and (fp - S.tilt) or -(fp - S.tilt)
            placeAt(c, SK["foot" .. side], SK["foot" .. side].a[1], SK["foot" .. side].a[2], AX, AY, A)
            tint(c, "foot" .. side)
        end
        piece("shin" .. side, stx, sty, AX, AY)
        piece("thigh" .. side, HX, HY, KX, KY)
        G["thigh" .. side] = { HX, HY, KX, KY }
        G["shin" .. side] = { stx, sty, AX, AY }
        P["shinTop" .. side] = nil
    end
    -- BODY
    local Pw, Pm, Pt, Pn = P.waist, P.middle, P.torso, P.neck
    local x0, y0 = W(Pw[1], Pw[2]); local x1, y1 = W(Pw[3], Pw[4])
    piece("waist", x1, y1, x0, y0)
    local x2, y2 = W(Pm[3], Pm[4])
    piece("middle", x2, y2, x1, y1)
    local x3, y3 = W(Pt[1], Pt[2])
    piece("torso", x3, y3, x2, y2)
    local x4, y4 = W(Pn[1], Pn[2]); local xn, yn = W(Pn[3], Pn[4])
    local neckA = piece("neck", x4, y4, xn, yn) or 0
    G.belly = { x0, y0, x2, y2 }; G.chest = { x2, y2, x3, y3 }
    -- HEAD and JAW: the jaw turns about its hinge
    local hp = P.head[3]
    local HA = (S.fs >= 0 and 1 or -1) * (hp - S.tilt) + neckA * 0.25
    local sk, jw = SK.skull, SK.jaw
    local cs, cj = SHOWN.skull, SHOWN.jaw
    if cs then placeAt(cs, sk, sk.a[1], sk.a[2], x4, y4, HA); tint(cs, "skull") end
    local hx, hy = texWorld(sk, sk.a[1], sk.a[2], x4, y4, HA, CONFIG.JAW_HINGE[1], CONFIG.JAW_HINGE[2])
    if cj then
        local JA = HA - (S.fs >= 0 and 1 or -1) * S.jaw * CONFIG.JAW_OPEN
        placeAt(cj, jw, CONFIG.JAW_HINGE[1], CONFIG.JAW_HINGE[2], hx, hy, JA)
        tint(cj, "jaw")
    end
    local h1x, h1y = texWorld(sk, sk.a[1], sk.a[2], x4, y4, HA, 22, 34)
    local h2x, h2y = texWorld(sk, sk.a[1], sk.a[2], x4, y4, HA, 72, 44)
    G.head = { h1x, h1y, h2x, h2y }
    S.mouthX, S.mouthY = texWorld(sk, sk.a[1], sk.a[2], x4, y4, HA, CONFIG.MOUTH[1], CONFIG.MOUTH[2])
    -- ARMS (back arm was drawn first by sorting order; positions are the same work for both)
    for _, side in ipairs({ "B", "F" }) do
        local sh, el, wr = P["shoulder" .. side], P["elbow" .. side], P["wrist" .. side]
        local sx, sy, ex, ey, wx, wy = sh[1], sh[2], el[1], el[2], wr[1], wr[2]
        local handA = P["handAng" .. side]
        local seed = (side == "F") and 4 or 6
        if BR["uarm" .. side] then
            local b0 = 4 + sway(seed)
            local gx, gy = hang(sx, sy, b0, gap)
            nb = nb + 1; local X1, Y1 = wp({ sx, sy }); local X2, Y2 = wp({ gx, gy }); boneIn(nb, X1, Y1, X2, Y2)
            sx, sy = gx, gy
            ex, ey = hang(sx, sy, b0, L_UA)
            wx, wy = hang(ex, ey, b0 + 3, L_FA)
            handA = b0 + 5
        elseif BR["fore" .. side] then
            local b0 = 3 + sway(seed + 1)
            local gx, gy = hang(ex, ey, b0, gap)
            nb = nb + 1; local X1, Y1 = wp({ ex, ey }); local X2, Y2 = wp({ gx, gy }); boneIn(nb, X1, Y1, X2, Y2)
            P["foreTop" .. side] = { gx, gy }
            wx, wy = hang(gx, gy, b0, L_FA)
            handA = b0 + 5
        end
        local SX, SY = wp({ sx, sy })
        local EX, EY = wp({ ex, ey })
        local WX, WY = wp({ wx, wy })
        local ftx, fty = EX, EY
        if P["foreTop" .. side] then ftx, fty = wp(P["foreTop" .. side]); P["foreTop" .. side] = nil end
        piece("uarm" .. side, SX, SY, EX, EY)
        piece("fore" .. side, ftx, fty, WX, WY)
        -- the hand continues the forearm (turned at the wrist)
        local hx2, hy2 = hang(wx, wy, handA, L_HA)
        local HX2, HY2 = wp({ hx2, hy2 })
        piece("hand" .. side, WX, WY, HX2, HY2)
        G["uarm" .. side] = { SX, SY, EX, EY }
        G["fore" .. side] = { ftx, fty, WX, WY }
        G["tip" .. side] = { HX2, HY2 }
    end
    -- bones no longer needed go back to the pool
    for i = nb + 1, seqLen(S.bones) do give(S.bones[i]); S.bones[i] = nil end
end
function K.hideSkin()
    for k, c in pairs(SHOWN) do sprHide(c) end
    for i = 1, seqLen(S.bones) do give(S.bones[i]); S.bones[i] = nil end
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
    log("[Wendigo] its body is drawn from " .. (seqLen(CONFIG.SKIN) - miss) .. "/" .. seqLen(CONFIG.SKIN) .. " pictures")
end

---------------------------------------------------------------------
-- 8. COLLIDERS: hidden solid blocks over the head, chest, belly, legs and arms, placed on the drawn
--    body every tick. A block's lost health is the wendigo's damage there (topped back up at once).
---------------------------------------------------------------------
function K.hbInit()
    if S.hbReady then return end
    S.hbReady = true
    local n = 0
    for i = 1, seqLen(CONFIG.HITBOX) do
        local H = CONFIG.HITBOX[i]
        local id = devId("hb" .. i)
        local e = id and ent(id)
        if e and isValid(e) then
            K.hbTake(i, e)
            n = n + 1
        end
    end
    log("[Wendigo] colliders ready: " .. n .. "/" .. seqLen(CONFIG.HITBOX))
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
    local hide = S.form ~= "wendigo" or S.down
    local Wk = S.walker
    for i = 1, seqLen(CONFIG.HITBOX) do
        local H = S.hb[i]
        if H then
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
                    local solid = not hide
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
            log("[Wendigo] collider " .. CONFIG.HITBOX[i].k .. " broke: making a new one")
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
