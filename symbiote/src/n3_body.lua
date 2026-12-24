---------------------------------------------------------------------
-- 5. THE FREE BLOB: a hidden block crawls on the floor; the blob is drawn on it
---------------------------------------------------------------------
local K = {}                        -- the symbiote's own functions (a table keeps the chip under the local limit)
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
local function boneAngle(x1, y1, x2, y2) return math.deg(atan2(x2 - x1, -(y2 - y1))) end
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
    S.walker = { e = e, x = cx, y = cy, vx = 0, vy = 0, h = W[2], lastX = nil, stillT = 0, parked = false }
    -- the game tells it whatever its block bumps into (only noted here: handled in the next tick)
    S.touchQ = {}
    local okT = pcall(function()
        e:subscribeCollisionEnter(function(other)
            local q = S.touchQ
            if q and seqLen(q) < 8 then q[seqLen(q) + 1] = other end
        end)
    end)
    log("[Nightgraft] touch sensing " .. (okT and "on" or "not available: it bonds by distance only"))
    log("[Nightgraft] its walker block is ready")
    return S.walker
end
-- the walker is put away (frozen, not solid) while the symbiote rides a host, and woken when it leaves
function K.walkerPark(on, x, y)
    local Wk = S.walker
    if not Wk or Wk.parked == on then return end
    Wk.parked = on
    local e = Wk.e
    if on then
        pcall(e.freeze, e, 1); pcall(e.setCollisionEnabled, e, 0)
    else
        pcall(e.setPosition, e, x, y); pcall(e.setVelocity, e, 0, 0)
        pcall(e.freeze, e, 0); pcall(e.setCollisionEnabled, e, 1)
        Wk.vx, Wk.vy, Wk.lastX = 0, 0, nil
    end
    BUD.n = BUD.n + 3
end
function K.walkerRead()
    local Wk = S.walker
    if not Wk then return false end
    if not isValid(Wk.e) then S.walker = nil; log("[Nightgraft] its walker block is gone"); return false end
    if Wk.parked then return true end
    local x, y = getPos(Wk.e)
    local cx, cy = camPos()
    if not (fin(x) and fin(y)) or abs(x - cx) > CONFIG.FALL_LIMIT or abs(y - cy) > CONFIG.FALL_LIMIT then
        pcall(Wk.e.setPosition, Wk.e, cx, cy + CONFIG.SPAWN_OFFSET[2]); pcall(Wk.e.setVelocity, Wk.e, 0, 0)
        log("[Nightgraft] it fell off the map: brought back to the camera")
        return false
    end
    Wk.x, Wk.y = x, y
    local vx, vy = getVel(Wk.e)
    Wk.vx, Wk.vy = vx or 0, vy or 0
    local fx, fy = x, y - Wk.h / 2
    if not S.A.x or abs(S.A.x - fx) > 2 or abs(S.A.y - fy) > 2 then S.A.x, S.A.y = fx, fy
    else
        S.A.x = S.A.x + (fx - S.A.x) * perTick(0.5, S.dt)
        S.A.y = S.A.y + (fy - S.A.y) * perTick(0.4, S.dt)
    end
    return true
end
function K.walkerDrive(want)
    local Wk = S.walker
    if not Wk or Wk.parked then return end
    local k = perTick(CONFIG.ACCEL / 60, S.dt)
    local nv = Wk.vx + (want - Wk.vx) * min(1, k * 3)
    if abs(want) < 0.05 and abs(Wk.vx) < 0.15 then nv = 0 end
    local nvy = Wk.vy
    if abs(want) > 0.4 and Wk.lastX and abs(Wk.x - Wk.lastX) < 0.003 then
        Wk.stillT = Wk.stillT + S.dt
        if Wk.stillT > 0.5 and abs(Wk.vy) < 0.3 then Wk.stillT = 0; nvy = CONFIG.STUCK_HOP end
    else Wk.stillT = 0 end
    Wk.lastX = Wk.x
    if abs(nv - Wk.vx) > 0.04 or nvy ~= Wk.vy then setVel(Wk.e, nv, nvy); Wk.vx, Wk.vy = nv, nvy end
end

---------------------------------------------------------------------
-- 6. DRAWING WITH YOUR STRINGS: every string picture is a short black line; each one is stretched
--    and turned so its line runs between two points. Tendrils are chains of them; the free symbiote is
--    a tangled knot of them; on a host they lace across its whole body.
---------------------------------------------------------------------
local STR = {}                       -- the line inside each string picture
for i = 1, seqLen(CONFIG.STRINGS) do
    local d = CONFIG.STRINGS[i]
    local px = CONFIG.TEX[d.tex]
    local dx, dy = d.b[1] - d.a[1], -(d.b[2] - d.a[2])
    STR[d.k] = { len = sqrt(dx * dx + dy * dy), ang = math.deg(atan2(dy, dx)), dx = dx, dy = dy, alongX = abs(dx) >= abs(dy), thick = d.thick or CONFIG.STRING_THICK,
                 mx = (d.a[1] + d.b[1]) / 2 - px[1] / 2, my = -((d.a[2] + d.b[2]) / 2 - px[2] / 2) }
end
local SKINDS = {}
for i = 1, seqLen(CONFIG.STRINGS) do SKINDS[i] = CONFIG.STRINGS[i].k end
-- a string carrier (of any of your pictures; `n` picks which one first, so neighbours differ)
function K.takeStr(n)
    local m = seqLen(SKINDS)
    for j = 0, m - 1 do
        local c = take(SKINDS[(n + j) % m + 1])
        if c then return c end
    end
    return nil
end
-- one string from (x1, y1) to (x2, y2)
function K.str(c, x1, y1, x2, y2)
    local d = STR[c.kind]
    local L = sqrt((x2 - x1) ^ 2 + (y2 - y1) ^ 2)
    if L < 0.01 or not d then sprHide(c); return end
    if over() and c.vis then return end      -- out of game calls this tick: this string catches up next tick
    local s = L / (d.len * TEXEL)
    local sx, sy, ang = s, s, d.ang
    if s > d.thick then
        -- a long string: the picture is stretched along its line only, so it stays thin
        local t, Lp = d.thick, L / TEXEL
        if d.alongX then sy = t; sx = sqrt(max(0, Lp * Lp - (d.dy * t) ^ 2)) / abs(d.dx)
        else sx = t; sy = sqrt(max(0, Lp * Lp - (d.dx * t) ^ 2)) / abs(d.dy) end
        if sx < t or sy < t then sx, sy = s, s
        else ang = math.deg(atan2(d.dy * sy, d.dx * sx)) end
    end
    local A = math.deg(atan2(y2 - y1, x2 - x1)) - ang
    local r = A * D2R
    local ox, oy = d.mx * sx * TEXEL, d.my * sy * TEXEL
    sprScale(c, sx, sy)
    sprMove(c, (x1 + x2) / 2 - (ox * cos(r) - oy * sin(r)), (y1 + y2) / 2 - (ox * sin(r) + oy * cos(r)), A)
    sprShow(c)
end
-- strings through the points pts (x1, y1, x2, y2, ...): n points make n - 1 strings
function K.chain(list, pts, n)
    for i = 1, n - 1 do
        local c = list[i]
        if not c then c = K.takeStr(i + (list.seed or 0)); list[i] = c end
        if c then K.str(c, pts[2 * i - 1], pts[2 * i], pts[2 * i + 1], pts[2 * i + 2]) end
    end
    for i = n, seqLen(list) do give(list[i]); list[i] = nil end
end
function K.chainClear(list)
    for i = 1, seqLen(list) do give(list[i]); list[i] = nil end
end
-- THE KNOT: the free symbiote, a jittering tangle of strings on string legs
local KN = { pts = {}, legs = {}, list = {}, legList = {} }
for i = 1, CONFIG.KNOT_POINTS do
    KN.pts[i] = { a = i / CONFIG.KNOT_POINTS * 2 * pi + math.random() * 0.6, r = rand(0.35, 1), ph = math.random() * 6, sp = rand(2, 5) }
end
function K.drawKnot(x, y, stretch, ang)
    local R = CONFIG.KNOT_SIZE
    local P = {}
    local n = CONFIG.KNOT_POINTS
    local ca, sa = cos(ang or 0), sin(ang or 0)
    for i = 1, n do
        local q = KN.pts[i]
        local a = q.a + sin(S.t * q.sp + q.ph) * 0.35
        local r = R * q.r * (1 + 0.15 * sin(S.t * q.sp * 1.3 + q.ph))
        local lx, ly = cos(a) * r * (stretch or 1), sin(a) * r * 0.8 / (stretch or 1)
        P[2 * i - 1], P[2 * i] = x + lx * ca - ly * sa, y + R * 0.9 + lx * sa + ly * ca
    end
    -- each point is tied to the next and to the one three along: a tangle
    local k = 0
    for i = 1, n do
        for _, j in ipairs({ i % n + 1, (i + 2) % n + 1 }) do
            k = k + 1
            local c = KN.list[k]
            if not c then c = K.takeStr(k); KN.list[k] = c end
            if c and (k % 2 == S.frame % 2 or not c.vis) then K.str(c, P[2 * i - 1], P[2 * i], P[2 * j - 1], P[2 * j]) end
        end
    end
    -- legs: strings from the knot down to feet that step along the floor
    local nl = CONFIG.KNOT_LEGS
    for j = 1, nl do
        local L = KN.legs[j]
        if not L then L = { fx = x + rand(-R, R) }; KN.legs[j] = L end
        local home = x + (j - (nl + 1) / 2) / nl * R * 2.4
        if abs(L.fx - home) > R * 0.9 or L.step then
            L.step = L.step or { from = L.fx, t0 = S.t }
            local q = (S.t - L.step.t0) / 0.12
            L.fx = lerp(L.step.from, home + S.face * R * 0.5, easeIO(q))
            L.lift = sin(pi * clamp(q, 0, 1)) * R * 0.5
            if q >= 1 then L.step, L.lift = nil, 0 end
        end
        local hi = (j * 3) % n + 1
        local c = KN.legList[j]
        if not c then c = K.takeStr(j + 1); KN.legList[j] = c end
        if c then
            local ground = (stretch and stretch > 1.05) and (P[2 * hi] - R) or (S.A.y + (L.lift or 0))
            K.str(c, P[2 * hi - 1], P[2 * hi], L.fx, ground)
        end
    end
    KN.drawn = true
end
function K.hideKnot()
    if not KN.drawn then return end
    KN.drawn = false
    K.chainClear(KN.list); K.chainClear(KN.legList)
    for j = 1, seqLen(KN.legs) do KN.legs[j] = nil end
end
