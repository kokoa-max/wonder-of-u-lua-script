---------------------------------------------------------------------
-- 5. ITS BODY: 19 pictures on a skeleton that floats. Nothing of it is a ragdoll, so nothing can come apart, burn or fall.
--    A POSE is a row of 16 numbers: how far each piece is turned (0 = as drawn, + = its lower end swings forward).
---------------------------------------------------------------------
local K = {}                        -- the stand's own functions (one table: the game allows only 200 locals)
local D2R = pi / 180
local PXM = CONFIG.PX               -- metres per picture pixel
local SC = PXM / TEXEL              -- the scale at which one picture pixel is PX metres big
local function camPos()
    if camera and camera.getPosition then
        local ok, a, b = pcall(camera.getPosition)
        if ok then
            BUD.n = BUD.n + 1
            if type(a) == "table" then a, b = a.x or a[1], a.y or a[2] end
            if fin(a) and fin(b) then return a, b end
        end
    end
    return 0, 0
end
local function lerp(a, b, k) return a + (b - a) * k end
local function easeIO(q) q = clamp(q, 0, 1); return q * q * (3 - 2 * q) end
local function easeOut(q) q = 1 - clamp(q, 0, 1); return 1 - q * q * q end
-- glides from cur to target, softly at both ends, whatever the tick's length (st = about how long it takes)
local function damp(cur, target, vel, st, dt)
    local om = 2 / max(st, 0.01)
    local x = om * dt
    local e = 1 / (1 + x + 0.48 * x * x + 0.235 * x * x * x)
    local ch = cur - target
    local tmp = (vel + om * ch) * dt
    return target + (ch + tmp) * e, (vel - om * tmp) * e
end

-- hips, middle, chest, head | near arm: upper, elbow | far arm | near leg: thigh, knee, boot | far leg | hips moved x, y (pixels)
local PS = {
    float    = {   0,  -3,  -6,  -2,   -14,  42,    22,  50,    16, -40, -34,    38, -72, -46,    0,  0 },
    folded   = {   3,   2,   5,  -5,    16,  84,    28,  74,    12, -34, -42,    30, -60, -52,    0,  0 },
    proud    = {   8,  10,  16, -12,    64, 112,   -46,  26,    64, -96, -30,    -8, -16, -46,    0,  2 },
    point    = {  -4,  -4,  -2,  -6,   -34,  84,    90,   0,   -14, -30, -44,    46, -70, -30,    0,  0 },
    low      = { -12, -16, -10,   2,   -52,  30,    58,  96,    58, -84, -12,   -26, -44, -52,    0, -4 },
    fists    = {  -4,  -8, -14,  -4,    34,  96,    66,  70,   -16, -26, -24,    44, -58, -20,    0,  0 },
    fly      = { -22, -24, -28,  -2,   -34,  46,    -8,  62,   -34, -26, -62,   -10, -52, -66,    0,  0 },
    jabF     = {  -8, -14, -28, -10,    92,   0,    26, 112,   -30, -28, -36,    50, -62, -16,    4,  0 },
    jabB     = {  -4,  -8,  -8,  -4,    18, 116,    95,   0,   -22, -30, -34,    48, -66, -18,    4,  0 },
    jabBack  = {   2,   3,  10,  -6,   -30, 126,    62,  84,   -10, -34, -28,    42, -62, -22,   -4,  0 },
    kickUp   = {  12,  12,  16, -14,   -40,  50,    46,  90,    60,-118, -20,   -12, -26, -40,   -4,  0 },
    kick     = {  30,  28,  26, -20,   -66,  30,    24, 100,   104,  -4,  70,   -20, -22, -46,    2,  2 },
    dip      = { -18, -22, -26,   2,   -40,  70,    52, 100,    46, -92, -10,    16, -84, -30,    0, -9 },
    upper    = {   6,  10,  22,   6,   158,  14,   -28,  60,   -22, -20, -58,    24, -60, -50,    2,  6 },
    wind     = {   8,  14,  22,  -8,   -66, 150,    84,  20,   -26, -36, -34,    52, -72, -16,   -6, -2 },
    thrust   = { -12, -22, -34, -14,    96,  -4,   -44,  98,   -40, -30, -44,    60, -72, -14,    8,  0 },
    storm    = {  -8, -12, -18,  -8,    60,  70,    70,  70,   -24, -28, -34,    48, -64, -16,    2,  0 },
    throwUp  = {   8,  10,  18,  -8,   128,  88,    56,  20,   -18, -34, -36,    46, -66, -24,   -4,  0 },
    throw    = {  -8, -14, -22,  -8,    78,   0,   -40,  60,   -30, -30, -44,    44, -64, -22,    6,  0 },
    whirl    = {   0,   0,   0,   0,    98,   4,    96,   6,    14, -96, -60,     6, -20, -62,    0,  2 },
    storms   = {   4,   6,  12, -10,   146,  18,   118,  22,   -10, -30, -44,    36, -66, -44,    0,  0 },
    guard    = {   4,   3,   2,   2,    54, 104,    70,  92,    22, -52, -30,   -16, -34, -34,   -2,  0 },
    hurt     = {  12,  14,  22,  16,   -30,  30,    -4,  34,    26, -50, -30,    40, -60, -40,   -6,  0 },
    limp     = { -16, -30, -44, -52,     8,  10,     2,  14,     6, -14, -50,    -6, -10, -56,    0,  0 },
}
K.PS = PS
local CUR, WANT = {}, {}
for i = 1, 16 do CUR[i], WANT[i] = PS.float[i], PS.float[i] end
S.cur, S.want = CUR, WANT
-- the pose it goes for: A, or a mix of A and B (q = 0 .. 1)
function K.pose(A, B, q)
    if B then for i = 1, 16 do WANT[i] = A[i] + (B[i] - A[i]) * q end
    else for i = 1, 16 do WANT[i] = A[i] end end
end
-- at the start of each tick: nothing asked for yet
function K.poseReset()
    S.snap, S.lunge, S.lean = 0, 0, 0
    S.aim.F.w, S.aim.B.w = 0, 0
    S.fist.F.on, S.fist.B.on = false, false
end
S.aim = { F = { x = 0, y = 0, w = 0 }, B = { x = 0, y = 0, w = 0 } }
S.fist = { F = { x = 0, y = 0, dx = 1, dy = 0, ang = 90 }, B = { x = 0, y = 0, dx = 1, dy = 0, ang = 90 } }
S.head = { x = 0, y = 0 }
-- a hand reaches for a point of the world (w = how much: 1 = all the way)
function K.reach(side, x, y, w)
    local q = S.aim[side]
    q.x, q.y, q.w = x, y, w or 1
end

-- the pictures of the body, claimed once all of them have been found
function K.bind()
    if S.H then return true end
    local H = {}
    for i = 1, seqLen(CONFIG.PIECES) do
        local kind = CONFIG.PIECES[i].kind
        local c = take(kind)
        if not c then
            for _, q in pairs(H) do give(q) end
            S.status = "a picture is missing: " .. kind
            return false
        end
        H[kind] = c
    end
    S.H = H
    log("[Dust Devil] its body is ready")
    return true
end

local B0, B1 = {}, {}               -- each bone's two joints
for nm, d in pairs(CONFIG.BONE) do B0[nm], B1[nm] = d.a, d.b end
local function boneLen(nm) local a, b = B0[nm], B1[nm]; return sqrt((b[1] - a[1]) ^ 2 + (b[2] - a[2]) ^ 2) end
local L1, L2 = boneLen("uarm"), boneLen("farm")
local REST1 = math.deg(atan2(B1.uarm[1] - B0.uarm[1], B1.uarm[2] - B0.uarm[2]))
-- where the picture point p of the piece nm is, when its joint a is at (x, y) and it is turned by ang
local function jp(nm, x, y, ang, p)
    local a = B0[nm]
    local dx, dy = p[1] - a[1], a[2] - p[2]
    local r = ang * D2R
    local c, s = cos(r), sin(r)
    return x + dx * c - dy * s, y + dx * s + dy * c
end
local function fsign() return (S.fs >= 0) and 1 or -1 end
local function fsq() return max(abs(S.fs), 0.06) end
-- its own frame (pixels from the middle of its chest, forward and up) -> the world, and back
local function HW(lx, ly) return S.ox + S.fs * lx * PXM, S.oy + ly * PXM end
local function toLocal(X, Y)
    local f = (abs(S.fs) > 0.06) and S.fs or S.face
    return (X - S.ox) / (f * PXM), (Y - S.oy) / PXM
end
K.HW, K.toLocal = HW, toLocal

-- the order in which its pieces come out of the whirl (0 = first)
local COME = { chest = 0, mid = 0.08, hips = 0.14, head = 0.2, uarmF = 0.26, uarmB = 0.26, wheelF = 0.3, wheelB = 0.3, thighF = 0.34, thighB = 0.34,
               farmF = 0.42, farmB = 0.42, shinF = 0.46, shinB = 0.46, bootF = 0.56, bootB = 0.56, strip1 = 0.6, strip2 = 0.62, strip3 = 0.64 }
local SPREAD, nSP = {}, 0
for i = 1, seqLen(CONFIG.PIECES) do SPREAD[CONFIG.PIECES[i].kind] = i * 2.4 end
S.look = { r = 1, g = 1, b = 1, a = 1, rev = 1 }
-- draws the piece `kind` (bone nm): its joint at (lx, ly) of its own frame, turned by rot. While it appears, goes away or
-- crumbles (rev < 1) the pieces fly in a spiral.
local function put(kind, nm, lx, ly, rot, shade)
    local c = S.H[kind]
    local a, px = B0[nm], CONFIG.TEX_PX[kind]
    local ox, oy = px[1] * 0.5 - a[1], a[2] - px[2] * 0.5
    local r = rot * D2R
    local X, Y = HW(lx + ox * cos(r) - oy * sin(r), ly + ox * sin(r) + oy * cos(r))
    local f, L = fsign(), S.look
    local al, turn = L.a, 0
    if L.rev < 1 then
        local q = clamp((L.rev * 1.5 - COME[kind]) / 0.6, 0, 1)
        if q <= 0.02 then sprHide(c); return end
        local e = 1 - easeOut(q)
        local th = SPREAD[kind] + e * 6.5
        X, Y = X + cos(th) * e * 1.5, Y + sin(th) * e * 0.9 - (S.dead and e * 0.9 or 0)
        turn, al = e * 420, al * q
    end
    sprScale(c, f * fsq() * SC, SC)
    sprMove(c, X, Y, f * (rot + turn))
    sprColor(c, L.r * shade, L.g * shade, L.b * shade, al)
    sprShow(c)
end
function K.hideBody()
    if not S.H then return end
    for _, c in pairs(S.H) do sprHide(c) end
end

-- an arm: as the pose says, or reaching for its point
-- (names made once: building "uarm" .. "F" every tick would fill the game's memory with little texts)
local NAME = { F = { uarm = "uarmF", farm = "farmF", wheel = "wheelF", thigh = "thighF", shin = "shinF", boot = "bootF" },
               B = { uarm = "uarmB", farm = "farmB", wheel = "wheelB", thigh = "thighB", shin = "shinB", boot = "bootB" },
               strip = { "strip1", "strip2", "strip3" } }
local function arm(side, sx, sy, a, b, shade)
    local q = S.aim[side]
    if q.w > 0.01 then
        local tx, ty = toLocal(q.x, q.y)
        local dx, dy = tx - sx, ty - sy
        local d = clamp(sqrt(dx * dx + dy * dy), abs(L2 - L1) + 2, (L1 + L2) * 0.996)
        local cb = clamp((d * d - L1 * L1 - L2 * L2) / (2 * L1 * L2), -1, 1)
        local bb = math.acos(cb)
        local aa = math.deg(atan2(dx, -dy) - atan2(L2 * sin(bb), L1 + L2 * cb)) - REST1
        bb = math.deg(bb) + REST1
        while aa - a > 180 do aa = aa - 360 end
        while aa - a < -180 do aa = aa + 360 end
        a, b = lerp(a, aa, q.w), lerp(b, bb, q.w)
    end
    local N = NAME[side]
    local up, low, wh = N.uarm, N.farm, N.wheel
    local ex, ey = jp("uarm", sx, sy, a, B1.uarm)
    put(up, "uarm", sx, sy, a, shade)
    put(low, "farm", ex, ey, a + b, shade)
    put(wh, "wheel", sx, sy, -S.wheel.a + (side == "B" and 20 or 0), shade)
    -- where its fist is, and which way it points
    local F = S.fist[side]
    local hx, hy = jp("farm", ex, ey, a + b, B1.farm)
    F.lx, F.ly, F.ang = hx, hy, a + b
    F.x, F.y = HW(hx, hy)
    F.dx, F.dy = fsign() * sin((a + b) * D2R), -cos((a + b) * D2R)
end
local function leg(side, x, y, t, k, f, shade)
    local kx, ky = jp("thigh", x, y, t, B1.thigh)
    local fx, fy = jp("shin", kx, ky, t + k, B1.shin)
    local N = NAME[side]
    put(N.shin, "shin", kx, ky, t + k, shade)
    put(N.thigh, "thigh", x, y, t, shade)
    put(N.boot, "boot", fx, fy, f, shade)
    return fy - 18
end

-- 5a. THE THREE TAILS of its coat swing by themselves: they hang, stream back as it flies, and whirl as it turns
local TAILS = { { a = -6, w = 0 }, { a = -14, w = 0 }, { a = 6, w = 0 } }
local function tailsStep(dt)
    local fwd = S.vx * S.face
    for i = 1, 3 do
        local T = TAILS[i]
        local rest = (i == 1) and -8 or (i == 2) and -16 or 4
        local want = rest - clamp(fwd * 17, -70, 70) - clamp(S.vy * 6, -25, 40) + 3.5 * sin(S.t * 1.7 + i * 1.3) - S.lean * 0.4
        if S.whirl then want = 62 * sin(S.t * 19 + i * 0.7) - 20 end
        T.w = T.w + ((want - T.a) * 70 - T.w * 8.5) * dt
        T.a = clamp(T.a + T.w * dt, -112, 98)
    end
end

-- 5b. ONE TICK OF THE BODY: the pose follows what is asked for, the breath and the sway are laid over it, all is drawn
function K.drawBody()
    if not S.H then return end
    local dt, t = S.dt, S.t
    local k = (S.snap >= 1) and 1 or perTick(0.15 + 0.6 * S.snap, dt)
    local C = CUR
    for i = 1, 16 do C[i] = C[i] + (WANT[i] - C[i]) * k end
    -- turning round
    if S.whirl then S.fs = cos(S.whirl) * S.face
    else S.fs = S.fs + clamp(S.face - S.fs, -dt * 12, dt * 12) end
    -- the wheels on its shoulders
    local Wh = S.wheel
    Wh.v = Wh.v + (Wh.want - Wh.v) * min(1, dt * 6)
    Wh.a = (Wh.a + Wh.v * dt) % 360
    tailsStep(dt)
    -- the breath and the sway (less in a fight)
    local calm = S.act and 0.25 or 1
    local br = sin(t * 1.9)
    S.leanK = (S.leanK or 0) + (clamp(-S.vx * S.face * 6, -20, 14) + S.lean - (S.leanK or 0)) * min(1, dt * 8)
    local tl = S.leanK
    local hp, md, ch = C[1] + tl, C[2] + tl + 0.8 * calm * sin(t * 1.9 - 0.5), C[3] + tl + 1.4 * br * calm
    local hd = C[4] + tl * 0.4 + 0.8 * calm * sin(t * 1.9 - 1.1) + (S.headTurn or 0)
    local j = S.jit or 0
    if j > 0.002 then S.jit = j * (1 - min(1, dt * 9)) else S.jit = 0 end
    S.ox, S.oy = S.A.x + S.lunge * S.face + rand(-j, j), S.A.y + rand(-j, j)
    -- trunk and head, from the waist up
    local x, y = C[15], C[16] - CONFIG.CHEST_UP
    local wx, wy = jp("hips", x, y, hp, B1.hips)
    local mx, my = jp("mid", wx, wy, md, B1.mid)
    local nx, ny = jp("chest", mx, my, ch, B1.chest)
    put("mid", "mid", wx, wy, md, 1)
    put("hips", "hips", x, y, hp, 1)
    put("chest", "chest", mx, my, ch, 1)
    put("head", "head", nx, ny, hd, 1)
    S.head.x, S.head.y = HW(nx + 10, ny + 20)
    -- its limbs
    local sh = CONFIG.BACK_SHADE
    local ax, ay = jp("chest", mx, my, ch, CONFIG.SHOULDER.B)
    arm("B", ax, ay, C[7] + tl + 2 * calm * sin(t * 1.9 - 1.6), C[8] + 2 * calm * br, sh)
    ax, ay = jp("chest", mx, my, ch, CONFIG.SHOULDER.F)
    arm("F", ax, ay, C[5] + tl + 2.4 * calm * sin(t * 1.9 - 1.2), C[6] - 2 * calm * br, 1)
    ax, ay = jp("hips", x, y, hp, CONFIG.HIP.B)
    local lowB = leg("B", ax, ay, C[12] + tl + 2.6 * calm * sin(t * 1.4 + 0.8), C[13] - 3 * calm * sin(t * 1.4 + 1.6), C[14] + tl * 0.6, sh)
    ax, ay = jp("hips", x, y, hp, CONFIG.HIP.F)
    local lowF = leg("F", ax, ay, C[9] + tl + 2.6 * calm * sin(t * 1.4), C[10] - 3 * calm * sin(t * 1.4 + 0.9), C[11] + tl * 0.6, 1)
    S.lowest = min(lowB, lowF) * PXM                    -- how far its lowest boot is under the middle of its chest
    for i = 1, 3 do
        local q = CONFIG.STRIP_AT[i]
        ax, ay = jp("hips", x, y, hp, q)
        local nm = NAME.strip[i]
        put(nm, nm, ax, ay, TAILS[i].a, i == 2 and 0.8 or 1)
    end
end
