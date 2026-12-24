
---------------------------------------------------------------------
-- 5. THE DRAGON'S BODY: the head flies; the body pieces follow the path the head flew along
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
local function rot(x, y, deg)
    local r = math.rad(deg)
    local c, s = cos(r), sin(r)
    return x * c - y * s, x * s + y * c
end
local PATH_STEP = 0.07                  -- a point is kept every this many metres the head flies
local PATH_CAP = 160
-- the path: a ring of the head's past positions, newest at P.h
local function pathReset(D, x, y, face)
    D.px, D.py, D.h, D.n = {}, {}, 0, 0
    local need = min(PATH_CAP, floor((CONFIG.SEG_N * CONFIG.SEG_GAP + 2.5) * CONFIG.DRAGON_SIZE / PATH_STEP) + 4)
    for k = need, 1, -1 do
        D.h = D.h % PATH_CAP + 1
        D.px[D.h], D.py[D.h] = x - face * k * PATH_STEP, y
        D.n = min(PATH_CAP, D.n + 1)
    end
    D.h = D.h % PATH_CAP + 1
    D.px[D.h], D.py[D.h] = x, y
    D.n = min(PATH_CAP, D.n + 1)
end
local function pathPush(D, x, y)
    local lx, ly = D.px[D.h], D.py[D.h]
    if lx and (x - lx) ^ 2 + (y - ly) ^ 2 < PATH_STEP * PATH_STEP then return end
    D.h = D.h % PATH_CAP + 1
    D.px[D.h], D.py[D.h] = x, y
    D.n = min(PATH_CAP, D.n + 1)
end
-- points along the path at the given distances behind the head (distances in increasing order);
-- fills OUTX/OUTY and the direction toward the head (OUTA, degrees)
local OUTX, OUTY, OUTDX, OUTDY = {}, {}, {}, {}
local function pathSample(D, hx, hy, dists, nd)
    local k = 1
    local acc = 0
    local ax, ay = hx, hy
    local i = 0
    while k <= nd and i < D.n do
        local idx = (D.h - 1 - i) % PATH_CAP + 1
        local bx, by = D.px[idx], D.py[idx]
        local seg = sqrt((bx - ax) ^ 2 + (by - ay) ^ 2)
        while k <= nd and seg > 1e-6 and acc + seg >= dists[k] do
            local f = (dists[k] - acc) / seg
            OUTX[k], OUTY[k] = ax + (bx - ax) * f, ay + (by - ay) * f
            OUTDX[k], OUTDY[k] = (ax - bx) / seg, (ay - by) / seg
            k = k + 1
        end
        acc = acc + seg
        ax, ay = bx, by
        i = i + 1
    end
    -- past the end of the path: carry on straight
    local dx, dy = OUTDX[k - 1] or S.face, OUTDY[k - 1] or 0
    while k <= nd do
        local extra = dists[k] - acc
        OUTX[k], OUTY[k] = ax - dx * extra, ay - dy * extra
        OUTDX[k], OUTDY[k] = dx, dy
        k = k + 1
    end
end
-- one sprite along a direction (dx, dy) = toward the head; mirrored when that points left,
-- so the top of the picture always stays on top
local function drawAlong(c, x, y, dx, dy, w, h, alpha)
    if not (c and isValid(c.e)) then return end
    local px = CONFIG.TEX_PX[c.kind]
    local f = (dx >= 0) and 1 or -1
    local a = math.deg(atan2(dy * f, dx * f))
    sprScale(c, f * w / (px[1] * TEXEL), h / (px[2] * TEXEL))
    sprMove(c, x, y, a)
    if alpha then sprAlpha(c, alpha) end
    sprShow(c)
end
local function takeOne(kind)
    local p = S.pool[kind]
    return p and p[1] or nil
end
local function bindDragon()
    if S.D then return true end
    local parts = { head = takeOne("head"), tail = takeOne("tail"), clawF = takeOne("clawF"), clawB = takeOne("clawB"), seg = {} }
    for i = 1, CONFIG.N_SEG do parts.seg[i] = takeOne("seg" .. i) end
    if not (parts.head and parts.tail and parts.seg[1]) then return false end
    for i = 1, seqLen(S.allCar) do
        local c = S.allCar[i]
        if c.kind == "head" or c.kind == "tail" or c.kind == "clawF" or c.kind == "clawB" or string.sub(c.kind, 1, 3) == "seg" then
            c.body = true
        end
    end
    S.D = { parts = parts, hidden = false }
    local cx, cy = camPos()
    S.A.x, S.A.y = cx + CONFIG.START_OFFSET[1], cy + CONFIG.START_OFFSET[2]
    pathReset(S.D, S.A.x, S.A.y, S.face)
    log("[Dragon] the dragon is ready: " .. (CONFIG.N_SEG + 4) .. " drawn pieces")
    return true
end
-- the mouth, where lightning comes from
local function mouthPos()
    local K, f = CONFIG.DRAGON_SIZE, S.face
    local hw, hh = CONFIG.HEAD_SIZE[1] * K, CONFIG.HEAD_SIZE[2] * K
    local ox, oy = rot(f * hw * 0.36, -hh * 0.12, f * (S.tilt or 0))
    return S.A.x + ox, S.A.y + oy
end
local DISTS = {}
local function drawDragon()
    local D = S.D
    if not (D and fin(S.A.x)) then return end
    local P = D.parts
    if D.hidden then
        sprHide(P.head); sprHide(P.tail)
        if P.clawF then sprHide(P.clawF) end
        if P.clawB then sprHide(P.clawB) end
        for i = 1, CONFIG.N_SEG do if P.seg[i] then sprHide(P.seg[i]) end end
        return
    end
    pathPush(D, S.A.x, S.A.y)
    local K, N = CONFIG.DRAGON_SIZE, CONFIG.N_SEG
    local gap = CONFIG.SEG_GAP * K
    for i = 1, N do DISTS[i] = CONFIG.NECK_BACK * K + (i - 1) * gap end
    DISTS[N + 1] = DISTS[N] + gap * 0.5 + CONFIG.TAIL_SIZE[1] * K * 0.42
    pathSample(D, S.A.x, S.A.y, DISTS, N + 1)
    -- a ripple runs down the body
    local W, ws = CONFIG.RIPPLE * K, CONFIG.RIPPLE_SPEED
    for i = 1, N + 1 do
        local o = W * sin(S.t * ws - i * 0.7) * min(1, i / 3)
        OUTX[i], OUTY[i] = OUTX[i] - OUTDY[i] * o, OUTY[i] + OUTDX[i] * o
    end
    local L, T = CONFIG.SEG_SIZE[1] * K, CONFIG.SEG_SIZE[2] * K
    for i = N, 1, -1 do
        local th = 1 - CONFIG.SEG_TAPER * (i - 1) / max(1, N - 1)
        drawAlong(P.seg[i], OUTX[i], OUTY[i], OUTDX[i], OUTDY[i], L, T * th)
    end
    drawAlong(P.tail, OUTX[N + 1], OUTY[N + 1], OUTDX[N + 1], OUTDY[N + 1],
        CONFIG.TAIL_SIZE[1] * K, CONFIG.TAIL_SIZE[2] * K * (1 - CONFIG.SEG_TAPER * 0.8))
    -- the claws hang under two body pieces and paddle the air
    local CW, CH = CONFIG.CLAW_SIZE[1] * K, CONFIG.CLAW_SIZE[2] * K
    for j, c in ipairs({ P.clawF, P.clawB }) do
        local i = CONFIG.CLAW_ON[j]
        if c and isValid(c.e) and OUTX[i] then
            local th = 1 - CONFIG.SEG_TAPER * (i - 1) / max(1, N - 1)
            local dx, dy = OUTDX[i], OUTDY[i]
            local down = T * th * 0.55
            local x, y = OUTX[i] + dy * down * ((dx >= 0) and 1 or -1), OUTY[i] - abs(dx) * down
            local f = (dx >= 0) and 1 or -1
            local swing = 14 * sin(S.t * 3.2 + j * 2.1)
            local px = CONFIG.TEX_PX[c.kind]
            sprScale(c, f * CW / (px[1] * TEXEL), CH / (px[2] * TEXEL))
            sprMove(c, x, y - CH * 0.3, f * swing + math.deg(atan2(dy * f, dx * f)) * 0.35)
            if j == 2 then sprColor(c, 0.62, 0.58, 0.6, 1) end
            sprShow(c)
        end
    end
    -- the head: tilts up as it climbs and down as it dives
    local tilt = clamp(S.V.y / max(0.1, CONFIG.FLY_SPEED), -1, 1) * CONFIG.TILT
    if S.act and S.act.kind == "bite" and S.act.tilt then tilt = S.act.tilt end
    S.tilt = (S.tilt or 0) + (tilt - (S.tilt or 0)) * perTick(0.2, S.dt)
    local f = S.face
    local hp = CONFIG.TEX_PX.head
    sprScale(P.head, f * CONFIG.HEAD_SIZE[1] * K / (hp[1] * TEXEL), CONFIG.HEAD_SIZE[2] * K / (hp[2] * TEXEL))
    sprMove(P.head, S.A.x, S.A.y, f * S.tilt)
    sprShow(P.head)
end
local function hideDragon(on)
    if S.D then S.D.hidden = on end
end
