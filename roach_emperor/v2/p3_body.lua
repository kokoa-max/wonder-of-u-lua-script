
---------------------------------------------------------------------
-- 5. THE MELON HE LIVES IN
---------------------------------------------------------------------
local function setMelonVisible(on)
    local m = S.melon
    if not m or S.melonHidden == (not on) then return end
    S.melonHidden = not on
    for i = 1, #m.parts do pcall(m.parts[i].setVisible, m.parts[i], on and 1 or 0) end
end
local function bindMelon(e)
    local rootId, parts, set = collectParts(e, 24)
    local core, bm = parts[1], -1
    local byName = {}
    for i = 1, #parts do
        local p = parts[i]
        local m = call(p, "getMass")
        if fin(m) and m > bm then core, bm = p, m end
        S.own[p._id] = true
        byName[tostring(call(p, "getName") or "")] = p
    end
    S.own[rootId] = true
    for name, alts in pairs(PART_ALIASES) do
        if not byName[name] then
            for k = 1, #alts do if byName[alts[k]] then byName[name] = byName[alts[k]]; break end end
        end
    end
    S.melon = { rootId = rootId, parts = parts, set = set, core = core, byName = byName }
    if CONFIG.KEEP_UPRIGHT then pcall(core.freezeRotation, core, 1); pcall(core.setAngle, core, 0) end
    S.legs.lastX, S.gy, S.air, S.melonHidden = nil, nil, nil, false
    S.form, S.tfPending = "melon", CONFIG.TRANSFORM_ON_SPAWN
    if not CONFIG.TRANSFORM_ON_SPAWN then S.form = "emperor" end
    log("[Roach] the melon is ready: " .. #parts .. " parts")
end
function OnSpawned(requestId, entities, reason)
    local ok, err = pcall(function()
        local n = seqLen(entities)
        local first = n > 0 and toEntity(entities[1])
        if S.staff.req ~= nil and requestId == S.staff.req then
            S.staff.req = nil
            if first then staffBind(first) else log("[Roach] the game made no Old Broom (" .. tostring(reason) .. ")") end
            return
        end
        if S.spawnPending <= 0 or not first then return end
        S.spawnPending = S.spawnPending - 1
        if S.melon then
            -- a late second melon: remove it
            local r = Entity(rootIdOf(first._id))
            pcall(r.delete, r)
            return
        end
        bindMelon(first)
    end)
    if not ok then log("[Roach][error] OnSpawned: " .. tostring(err)) end
end
local function ensureMelon()
    local m = S.melon
    if m and S.t < (S.melonOkT or -1) then return true end
    if m and isValid(m.core) then S.melonOkT = S.t + 0.5; return true end
    if m then log("[Roach] the melon is gone"); S.melon = nil end
    -- the game restarted this chip (after an overload): take back the melon it was using, never spawn a second one.
    -- A melon whose chip has stopped reporting for 2.5 s is an orphan; while one may still turn into an orphan, wait.
    if type(shared) == "table" and type(shared.roach_emperors) == "table" then
        S.bootT = S.bootT or S.t
        local waiting = false
        for k, v in pairs(shared.roach_emperors) do
            if k ~= S.key and type(v) == "table" and fin(v.t) and v.rid then
                local e = Entity(v.rid)
                if not isValid(e) then shared.roach_emperors[k] = nil
                elseif abs(S.t - v.t) > 2.5 then
                    shared.roach_emperors[k] = nil
                    bindMelon(e)
                    if v.form == "emperor" then S.form, S.tfPending, S.melonHidden = "emperor", false, true end
                    log("[Roach] restarted: took back its melon")
                    return true
                else waiting = true end
            end
        end
        if waiting and S.t - S.bootT < 4 then return false end
    end
    if spawn and spawn.create and S.spawnTries < CONFIG.SPAWN_TRIES and S.t - S.spawnAt >= CONFIG.SPAWN_RETRY then
        S.spawnTries = S.spawnTries + 1; S.spawnAt = S.t
        local x, y = 0, 0
        if camera and camera.getPosition then
            local ok, cx, cy = pcall(camera.getPosition)
            if ok and fin(cx) and fin(cy) then x, y = cx, cy end
        end
        local ok = pcall(spawn.create, CONFIG.MELON_ALIAS, x + CONFIG.SPAWN_OFFSET[1], y + CONFIG.SPAWN_OFFSET[2])
        if ok then S.spawnPending = S.spawnPending + 1 else log("[Roach] spawn.create failed") end
    end
    return false
end

---------------------------------------------------------------------
-- 6. HIS BODY: your textures on a skeleton (texture pixels), standing on the melon's feet
---------------------------------------------------------------------
local V = { ax = 0, ay = 0, K = 1, f = 1 }
local U = CONFIG.SKIN_SCALE / CONFIG.SKIN_PPU     -- world units per texture pixel
local function frame()
    local m = S.melon
    local ax = getPos(m.core)
    local lo
    local fF, fB = m.byName.FootF, m.byName.FootB
    if (fF or fB) and S.frame % 15 ~= 0 then
        local _, y1 = getPos(fF); local _, y2 = getPos(fB)
        lo = (y1 and y2) and min(y1, y2) or y1 or y2
    else
        for i = 1, min(#m.parts, 24) do
            local _, y = getPos(m.parts[i])
            if y and (not lo or y < lo) then lo = y end
        end
    end
    lo = lo or (S.gy or 0)
    if not S.gy or S.air or lo < S.gy or abs(lo - S.gy) > 2 then S.gy = lo
    else S.gy = S.gy + (lo - S.gy) * min(1, S.dt * 2.5) end
    V.ax, V.ay, V.K, V.f = ax or V.ax, S.gy, CONFIG.SIZE, S.face
end
local function rigPoint(lx, ly) return V.ax + S.face * lx * U, V.ay + ly * U end
local RJ = {}
local function rigPose()
    local R, L = CONFIG.RIG, S.legs
    local ph = (L.C > 0) and (L.dist / L.C) or 0
    local br = R.breathe * sin(S.t * 1.7)
    local f = S.face
    local function P(q, dy, a)
        local X, Y = rigPoint(q[1], q[2] + (dy or 0) + br)
        return { X, Y + S.bob, f * (a or 0) }
    end
    local sw = sin(2 * pi * ph) * L.gk
    RJ.lower = P(R.lower)
    RJ.middle = P(R.middle)
    RJ.neck = P(R.neck, 0, R.robeSway * sw)
    RJ.head = P(R.head, 0.6 * sin(S.t * 2.3), 1.5 * sin(S.t * 0.9))
    for k = 1, 2 do
        local side = (k == 1) and "F" or "B"
        local sh = (k == 1) and R.shoulderF or R.shoulderB
        local th = R.armHang[k] + ((k == 1) and 1 or -1) * R.armSwing * sw
        local s0 = P(sh, 0, th)
        local ex, ey = s0[1] + f * sin(math.rad(th)) * R.upperArm * U, s0[2] - cos(math.rad(th)) * R.upperArm * U
        local fa = th + R.forearmHang[k] + ((k == 1) and 1 or -1) * 0.5 * R.armSwing * sin(2 * pi * ph - 0.6) * L.gk
        RJ["up" .. side] = s0
        RJ["fore" .. side] = { ex, ey, f * fa }
    end
end
local RIG_OF = { Head = "head", UpperBody = "neck", MiddleBody = "middle", LowerBody = "lower",
                 ArmF = "upF", HandF = "foreF", ArmB = "upB", HandB = "foreB" }
local function headPos()
    if RJ.head then return RJ.head[1], RJ.head[2] end
    return V.ax, V.ay + CONFIG.RIG.head[2] * U
end
local function bodyMid() return V.ax, V.ay + CONFIG.RIG.middle[2] * U end

-- WALKING: feet stay planted, lift in an arc and swing forward; knees by two-bone solving
local function solveKnee(tx, ty, L1, L2)
    local d = sqrt(tx * tx + ty * ty)
    if d < 1e-4 then tx, ty, d = 0, -1e-4, 1e-4 end
    local far, near = (L1 + L2) * 0.999, abs(L1 - L2) + 0.01
    if d > far then tx, ty, d = tx / d * far, ty / d * far, far
    elseif d < near then tx, ty, d = tx / d * near, ty / d * near, near end
    local c = clamp((L1 * L1 + d * d - L2 * L2) / (2 * L1 * d), -1, 1)
    local a = atan2(ty, tx) + math.acos(c)
    return cos(a) * L1, sin(a) * L1, tx, ty
end
local function easeIO(q) return q * q * (3 - 2 * q) end
local function boneAngle(x1, y1, x2, y2) return math.deg(atan2(x2 - x1, -(y2 - y1))) end
local LEG_ROLE = { LegF = { "hip", 1 }, LowerLegF = { "knee", 1 }, FootF = { "sole", 1 },
                   LegB = { "hip", 2 }, LowerLegB = { "knee", 2 }, FootB = { "sole", 2 } }
local trailStep                         -- section 12: dust and a roach at each footstep
local function legPose(dt)
    local L, m = S.legs, S.melon
    local K = V.K / 2.2
    local x = getPos(m.core)
    if not x then return end
    if L.lastX then
        local dx = abs(x - L.lastX)
        if S.air then L.spd = L.spd * (1 - min(1, dt * 8))
        elseif dx < 1.5 then L.dist = L.dist + dx; L.spd = L.spd + (dx / max(dt, 0.001) - L.spd) * min(1, dt * 8) end
    end
    if L.dist > 1e5 then L.dist = L.dist % 1000 end
    L.lastX = x
    L.gk = L.gk + (clamp(L.spd / 0.35, 0, 1) - L.gk) * min(1, dt * 6)
    local L1, L2, AH = CONFIG.THIGH_PX * U, CONFIG.SHIN_PX * U, CONFIG.ANKLE_PX * U
    local C = CONFIG.STRIDE * K
    L.C = C
    local D = CONFIG.STANCE
    local half = D * C * 0.5
    local ph = L.dist / C
    local ground = V.ay - 0.05
    local f, R = S.face, CONFIG.RIG
    for leg = 1, 2 do
        local hx, hy = rigPoint(R.hip[1] + ((leg == 1) and R.hipSpread or -R.hipSpread), R.hip[2])
        hy = hy + S.bob
        local u = (ph + ((leg == 1) and 0 or 0.5)) % 1
        local fx, fy
        if u < D then fx, fy = half - 2 * half * u / D, 0
        else local q = (u - D) / (1 - D); fx, fy = -half + 2 * half * easeIO(q), CONFIG.STEP_LIFT * K * sin(pi * q) end
        local touch = L.gk > 0.5 and L.pu[leg] > 0.75 and u < 0.25
        L.pu[leg] = u
        local st = CONFIG.STAND_FEET[leg] * K
        fx, fy = st + (fx - st) * L.gk, fy * L.gk
        if S.air then fy = fy + CONFIG.JUMP_TUCK * U * (S.air.tuck or 0) * ((leg == 1) and 1 or 0.75) end
        local sx, sy = V.ax + f * fx, ground + fy
        local kx, ky, ax, ay = solveKnee(f * (sx - hx), (sy + AH) - hy, L1, L2)
        local J = L.J[leg] or {}
        J.hx, J.hy = hx, hy
        J.kx, J.ky = hx + f * kx, hy + ky
        J.ax, J.ay = hx + f * ax, hy + ay
        J.sx, J.sy = J.ax, J.ay - AH
        L.J[leg] = J
        if touch then
            playSound(CONFIG.SND_STEP)
            if trailStep then trailStep(J.sx, ground) end
        end
    end
    S.bob = -CONFIG.BOB * K * L.gk * (1 - cos(4 * pi * ph)) * 0.5
end
local function anchorOf(d)
    local role = LEG_ROLE[d.part]
    if role then
        local J = S.legs.J[role[2]]
        if not J or not J.kx then return nil end
        if role[1] == "hip" then return J.hx, J.hy, boneAngle(J.hx, J.hy, J.kx, J.ky) end
        if role[1] == "knee" then return J.kx, J.ky, boneAngle(J.kx, J.ky, J.ax, J.ay) end
        return J.sx, J.sy, boneAngle(J.kx, J.ky, J.ax, J.ay) * CONFIG.FOOT_TILT
    end
    local j = RJ[RIG_OF[d.part] or ""]
    if not j then return nil end
    return j[1], j[2], j[3]
end
-- puts a texture with its pin on (X, Y), turned A degrees, at scale SCL (u = world units per pixel)
local function placeSprite(c, d, X, Y, A, SCL, u)
    local ox, oy = (d.pin[1] - d.w * 0.5) * u * V.f, (d.h * 0.5 - d.pin[2]) * u
    local r = math.rad(A)
    local cx, cy = X - (ox * cos(r) - oy * sin(r)), Y - (ox * sin(r) + oy * cos(r))
    if c.sx ~= SCL * V.f or c.sy ~= SCL then c.sx, c.sy = SCL * V.f, SCL; setScale(c.e, SCL * V.f, SCL) end
    sprMove(c, cx, cy, A)
end

-- ARM STAB drawing: the stab arm stretches from its elbow to the target (state in section 9)
local STAB_SLOT, SLAM_SLOT = nil, nil
for i = 1, #SKIN do
    if SKIN[i].part == CONFIG.STAB_PART then STAB_SLOT = i end
    if SKIN[i].part == CONFIG.SLAM_PART then SLAM_SLOT = i end
end
local function reachLen(slot, tip)
    local d = SKIN[slot]
    local dx, dy = (tip[1] - d.pin[1]) * U, (tip[2] - d.pin[2]) * U
    return sqrt(dx * dx + dy * dy)
end
local function armLen()
    local d = SKIN[STAB_SLOT]
    local dx, dy = (CONFIG.STAB_TIP[1] - d.pin[1]) * U, (CONFIG.STAB_TIP[2] - d.pin[2]) * U
    return sqrt(dx * dx + dy * dy)
end
-- an arm stretched from its elbow towards st.ax, st.ay, st.len long (the stab arm and the green slam arm)
local function drawReach(c, d, X, Y, A, SCL, st, tip)
    local f = V.f
    local dxp, dyp = tip[1] - d.pin[1], tip[2] - d.pin[2]
    local r0 = math.rad(A)
    local nx, ny = dxp * f, -dyp
    local nxr, nyr = nx * cos(r0) - ny * sin(r0), nx * sin(r0) + ny * cos(r0)
    local nl = max(1e-4, sqrt(nxr * nxr + nyr * nyr))
    nxr, nyr = nxr / nl, nyr / nl
    local tx, ty = (st.ax or X) - X, (st.ay or Y) - Y
    local tl = sqrt(tx * tx + ty * ty)
    if not (tl > 0.01) then tx, ty, tl = nxr, nyr, 1 end
    tx, ty = tx / tl, ty / tl
    local b = st.blend or 1
    local dx, dy = nxr + (tx - nxr) * b, nyr + (ty - nyr) * b
    local len = st.len or sqrt((dxp * U) ^ 2 + (dyp * U) ^ 2)
    local wx = dxp * U
    local k = clamp(sqrt(max(0, len * len - wx * wx)) / max(0.001, dyp * U), 0.3, 12)
    local lx, ly = dxp * U * f, -dyp * U * k
    local Ad = math.deg(atan2(dy, dx) - atan2(ly, lx))
    local ox, oy = (d.pin[1] - d.w * 0.5) * U * f, (d.h * 0.5 - d.pin[2]) * U * k
    local r = math.rad(Ad)
    local cx, cy = X - (ox * cos(r) - oy * sin(r)), Y - (ox * sin(r) + oy * cos(r))
    local sx, sy = SCL * f, SCL * k
    if c.sx ~= sx or c.sy ~= sy then c.sx, c.sy = sx, sy; setScale(c.e, sx, sy) end
    sprMove(c, cx, cy, Ad)
end
local function slamElbow()
    if not SLAM_SLOT then return nil end
    local X, Y = anchorOf(SKIN[SLAM_SLOT])
    return X, Y
end
local function stabElbow()
    if not STAB_SLOT then return nil end
    local X, Y = anchorOf(SKIN[STAB_SLOT])
    return X, Y
end

-- TRANSFORMATION: how much of each texture shows (feet first going up, head first going back)
local TF_LEVEL = { FootF = 0, FootB = 0, LowerLegF = 0.1, LowerLegB = 0.1, LegF = 0.2, LegB = 0.2,
                   LowerBody = 0.35, MiddleBody = 0.45, UpperBody = 0.55, ArmB = 0.65, HandB = 0.7,
                   ArmF = 0.75, HandF = 0.8, Head = 1 }
local function slotReveal(slot)
    local T = S.tf
    if not T then return (S.form == "emperor") and 1 or 0 end
    local q = clamp((S.t - T.t0) / CONFIG.TF_TIME, 0, 1)
    local L = TF_LEVEL[SKIN[slot].part] or 0.5
    if T.dir > 0 then return clamp((q - 0.15 - L * 0.55) / 0.25, 0, 1) end
    return 1 - clamp((q - 0.15 - (1 - L) * 0.55) / 0.25, 0, 1)
end
local function skinDraw()
    local m = S.melon
    local SCL = U / TEXEL
    for slot, c in pairs(S.skin) do
        local d = SKIN[slot]
        if S.t >= (c.okT or -1) then
            c.okT = S.t + 1
            if not isValid(c.e) then S.skin[slot] = nil end
        end
        local rev = S.skin[slot] and slotReveal(slot) or 0
        if rev <= 0 then
            sprHide(c)
        else
            local X, Y, A = anchorOf(d)
            if X then
                if slot == STAB_SLOT and S.stab then
                    drawReach(c, d, X, Y, A, SCL, S.stab, CONFIG.STAB_TIP)
                elseif slot == SLAM_SLOT and S.slam then
                    drawReach(c, d, X, Y, A, SCL, S.slam, CONFIG.SLAM_TIP)
                else
                    local g = (rev < 1) and (0.5 + 0.5 * (1 - (1 - rev) ^ 2)) or 1
                    placeSprite(c, d, X, Y, A, SCL * g, U * g)
                end
                local al = (rev < 1) and rev or 1
                if c.tfa ~= al then c.tfa = al; setColor(c.e, 1, 1, 1, al) end
                if c.vis ~= true then
                    sprShow(c)
                    if not S.skinBase then
                        local ln, o = call(m.core, "getSortingLayer")
                        S.skinBase = { (type(ln) == "string" and ln ~= "") and ln or c.layer, fin(o) and o or 0 }
                    end
                end
                local rk = ((slot == STAB_SLOT and S.stab) or (slot == SLAM_SLOT and S.slam)) and 15 or d.rank
                if c.rk ~= rk and S.skinBase then
                    c.rk = rk
                    pcall(c.e.setSortingLayer, c.e, S.skinBase[1], S.skinBase[2] + floor(rk * 2))
                end
            end
        end
    end
    local covered = (S.form == "emperor" and not S.tf) or (S.tf and S.tf.hide)
    local want = CONFIG.HIDE_MELON and next(S.skin) ~= nil and covered and true or false
    if want ~= S.melonHidden then setMelonVisible(not want) end
end
