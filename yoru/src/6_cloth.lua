---------------------------------------------------------------------
-- 11. THE CLOTH. Every cloth is a few strips of links. For every picture each point flies on by itself (its weight, the air, the wind),
--     then the rules pull it back: links keep their length, strips stay beside each other, his legs and arms stay inside.
---------------------------------------------------------------------
local GIVE = 0.3                        -- when a link is too long: the share its upper point moves (the lower one does the rest)
local CLOTH = {}
local B = { x = 0, y = 0, face = 1, vx = 0, vy = 0, wx = 0, floor = 0, speed = 0, wind = 0 }
local LEG = { {}, {} }                  -- each: x1, y1 (hip), dx, dy, len, x2, y2 (knee), ex, ey, len2
local ARM = { {}, {} }                  -- each: x, y (shoulder), dx, dy, len, ex, ey (elbow), gx, gy, len2
local OFF = { CONFIG.SEND_CALM[1], CONFIG.SEND_CALM[2], CONFIG.SEND_CALM[3] }
local deg = math.deg
local function makeCloth(kind, limb, index)
    local H = SHAPE[kind]
    if kind == "sleeveB" then kind = "sleeve" end                                  -- (the far sleeve hangs like the near one)
    local D = CONFIG.CLOTHS[kind]
    local N, M = H.strips, H.links
    local W = M + 1                     -- points of a strip: its top point and the end of each link
    local C = { D = D, H = H, kind = kind, limb = limb, index = index, N = N, M = M, W = W, fresh = true, x = 0, y = 0, ux = 0, uy = 1, mx = 0, my = 0,
        raised = 0, curl = 0, loose = 0, X = {}, Y = {}, U = {}, V = {}, OX = {}, OY = {},
        RX = {}, RY = {}, RDX = {}, RDY = {}, RA = {}, GX = {}, GY = {}, LEN = {}, LOW = {}, FAR = {}, OPENS = {}, HALFS = {}, HALF = {}, L = {}, nL = 0, PIC = {} }
    for q = 1, N * W do C.X[q], C.Y[q], C.U[q], C.V[q], C.OX[q], C.OY[q] = 0, 0, 0, 0, 0, 0 end
    for q = 1, 36 do C.L[q] = 0 end
    -- THE RESTING SHAPE, from the picture: RX, RY = every point from the middle of the top (forward, up); RDX, RDY = the way the link above it
    -- hangs, RA = its angle in the picture, LEN = its length
    local jt = H.joints
    local ax, ay = 0, 0
    for i = 1, N do ax, ay = ax + jt[(i - 1) * W + 1][1] / N, ay + jt[(i - 1) * W + 1][2] / N end
    for q = 1, N * W do C.RX[q], C.RY[q] = (jt[q][1] - ax) * PXM, (jt[q][2] - ay) * PXM end
    -- where the middle of its top is fixed: on the elbow, on the head, or on the trunk (measured from the hips)
    local base = (kind == "sleeve") and RS.elbow or (kind == "veil") and RS.neck or { 0, 0 }
    C.fx, C.fy = ax - base[1], ay - base[2]
    for j = 1, W do
        C.OPENS[j] = (H.wide[j] * PXM + (D.OPEN - H.wide[j]) * PXM * (j - 1) / M) ^ 2      -- (how far the strip beside it can be away, squared)
        C.HALF[j] = (H.wide[j] * 0.5 + H.reach) * PXM
    end
    for j = 1, M do C.HALFS[j] = (C.HALF[j] + C.HALF[j + 1]) * 0.5 end
    for i = 1, N do
        for j = 2, W do
            local q = (i - 1) * W + j
            local dx, dy = C.RX[q] - C.RX[q - 1], C.RY[q] - C.RY[q - 1]
            local d = sqrt(dx * dx + dy * dy)
            C.LEN[q], C.LOW[q], C.FAR[q], C.RDX[q], C.RDY[q], C.RA[q] = d, d * D.SLACK, d * D.STIFF, dx / d, dy / d, deg(atan2(dx, -dy))
        end
        C.LEN[(i - 1) * W + 1] = 0
        -- GX, GY = the pull that makes the whole strip come to rest in just that shape (a link pulls the point above it only
        -- GIVE / (1 - GIVE) as much as the point below it: counted from the hem up)
        local r, below = GIVE / (1 - GIVE), 0
        for j = W, 2, -1 do
            local q, pull = (i - 1) * W + j, 1 + r * below
            C.GX[q], C.GY[q] = C.RDX[q] * pull, C.RDY[q] * pull
            if j < W then C.GX[q], C.GY[q] = C.GX[q] - C.RDX[q + 1] * r * below, C.GY[q] - C.RDY[q + 1] * r * below end
            below = pull
        end
    end
    -- EX, EY = how far every point of the picture is from the middle of the points beside it (at the two edges: from where the two strips next
    -- to it point): the rule that keeps the strips together has to leave that alone, else the cloth would never hang as you drew it
    if N > 2 then
        C.EX, C.EY = {}, {}
        for i = 1, N do
            for j = 1, W do
                local q = (i - 1) * W + j
                local a, b, k = q - W, q + W, 0.5
                if i == 1 then a, b, k = q + W, q + 2 * W, 2 elseif i == N then a, b, k = q - W, q - 2 * W, 2 end
                C.EX[q], C.EY[q] = C.RX[q] - C.RX[a] * k - C.RX[b] * (1 - (k == 2 and 2 or 0.5)), C.RY[q] - C.RY[a] * k - C.RY[b] * (1 - (k == 2 and 2 or 0.5))
            end
        end
    end
    -- the room between the cloth and the leg or arm inside: as in the settings, but never more than the picture itself has (else the cloth
    -- would never hang as you drew it)
    local function room(i, way, x1, y1, x2, y2, most)
        local dx, dy = x2 - x1, y2 - y1
        local d = sqrt(dx * dx + dy * dy)
        dx, dy = dx / d, dy / d
        for j = 2, W do
            local p = jt[(i - 1) * W + j]
            local rx, ry = p[1] - x1, p[2] - y1
            local along = rx * dx + ry * dy
            if along > 0 and along < d + 4 then most = min(most, (-rx * dy + ry * dx) * way - 0.2) end
        end
        return most
    end
    C.front, C.back = D.FRONT, D.BACK
    if kind == "skirt" then
        for k = 1, 2 do
            local a, b = (k == 1) and { 0, 0 } or RS.knee, (k == 1) and RS.knee or RS.ankle
            C.front, C.back = room(N, 1, a[1], a[2], b[1], b[2], C.front), room(1, -1, a[1], a[2], b[1], b[2], C.back)
        end
    elseif kind == "sleeve" then
        C.front, C.back = room(N, 1, RS.elbow[1], RS.elbow[2], RS.grip[1], RS.grip[2], C.front), room(1, -1, RS.elbow[1], RS.elbow[2], RS.grip[1], RS.grip[2], C.back)
    end
    C.front, C.back = C.front * PXM, C.back * PXM
    -- the white robe is wrapped round his legs: how far down the leg every point is in the picture, and how far beside it
    if kind == "skirt" then
        C.HA, C.HO = {}, {}
        local kx, ky = RS.knee[1], RS.knee[2]
        local a, b = sqrt(kx * kx + ky * ky), sqrt((RS.ankle[1] - kx) ^ 2 + (RS.ankle[2] - ky) ^ 2)
        for q = 1, N * W do
            local rx, ry = jt[q][1], jt[q][2]
            local dx, dy, u = kx / a, ky / a, 0
            if ry < ky then rx, ry, dx, dy, u = rx - kx, ry - ky, (RS.ankle[1] - kx) / b, (RS.ankle[2] - ky) / b, a end
            C.HA[q], C.HO[q] = (u + rx * dx + ry * dy) * PXM, (-rx * dy + ry * dx) * PXM
        end
    end
    -- a sleeve goes with the arm inside it: how far along the forearm every point is, and how far beside it
    if kind == "sleeve" then
        C.HA, C.HO = {}, {}
        local dx, dy = RS.grip[1] - RS.elbow[1], RS.grip[2] - RS.elbow[2]
        local d = sqrt(dx * dx + dy * dy)
        for q = 1, N * W do
            local rx, ry = jt[q][1] - RS.elbow[1], jt[q][2] - RS.elbow[2]
            C.HA[q], C.HO[q] = (rx * dx + ry * dy) / d * PXM, (-rx * dy + ry * dx) / d * PXM
        end
    end
    return C
end
for i = 1, seqLen(CONFIG.WORN) do CLOTH[i] = makeCloth(CONFIG.WORN[i][1], CONFIG.WORN[i][2], i) end
-- every hidden object finds its place (by its drawing order). True when all are there
function K.bindPictures()
    local all = true
    for n, Q in pairs(PIECE) do
        if not Q.c then Q.c = take(n); if Q.c then Q.c.sx = nil else all = false end end
    end
    for i = 1, seqLen(CLOTH) do
        local C = CLOTH[i]
        local p = S.pool["cloth" .. i]
        while p and seqLen(p) > 0 do
            local c = take("cloth" .. i)
            if not c then break end
            C.PIC[floor((c.ord - CONFIG.WORN[i][3]) / 10 + 0.5) + 1] = c
        end
        for k = 1, C.N * C.M do if not C.PIC[k] then all = false end end
    end
    if all and not S.bound then K.swordOrder(not S.sword) end        -- (the sword starts in the scabbard: drawn behind it)
    S.bound = all
    return all
end

-- his skeleton in the world, as the cloth sees it
local function setLimb(L, x1, y1, x2, y2, x3, y3)
    local ax, ay = K.W(x1, y1)
    local bx, by = K.W(x2, y2)
    local cx, cy = K.W(x3, y3)
    local dx, dy = bx - ax, by - ay
    local d = max(sqrt(dx * dx + dy * dy), 0.001)
    L.x, L.y, L.dx, L.dy, L.len = ax, ay, dx / d, dy / d, d
    dx, dy = cx - bx, cy - by
    d = max(sqrt(dx * dx + dy * dy), 0.001)
    L.ex, L.ey, L.gx, L.gy, L.len2 = bx, by, dx / d, dy / d, d
end
local function setTop(C)
    local f = B.face
    if C.kind == "robe" or C.kind == "cord" then
        C.x, C.y = K.W(J.hx + C.fx * J.c + C.fy * J.s, J.hy - C.fx * J.s + C.fy * J.c)
        C.ux, C.uy = J.s * f, J.c
    elseif C.kind == "skirt" then
        local a = P.lean * 0.6 * D2R
        local c, s = cos(a), sin(a)
        C.x, C.y = K.W(J.hx + C.fx * c + C.fy * s, J.hy - C.fx * s + C.fy * c)
        C.ux, C.uy = s * f, c
    elseif C.kind == "sleeve" then
        local A = ARM[C.limb]
        C.ux, C.uy = -A.dx, -A.dy
        C.x, C.y = A.ex + (C.uy * C.fx * f + C.ux * C.fy) * PXM, A.ey + (-C.ux * C.fx * f + C.uy * C.fy) * PXM
    else
        local a = J.headA * D2R
        local c, s = cos(a), sin(a)
        C.x, C.y = K.W(J.nx + C.fx * c + C.fy * s, J.ny - C.fx * s + C.fy * c)
        C.ux, C.uy = s * f, c
    end
end
local function topPoint(C, i)
    local q = (i - 1) * C.W + 1
    local fwd, up = C.RX[q] * B.face, C.RY[q]
    return C.x + C.uy * fwd + C.ux * up, max(C.y - C.ux * fwd + C.uy * up, B.floor + C.D.THICK * PXM)
end
-- the cloth as it hangs by itself (when it first appears)
local function hang(C)
    local open = B.face * C.uy
    for i = 1, C.N do
        local k = (i - 1) * C.W
        local x, y = topPoint(C, i)
        for j = 1, C.W do
            local q = k + j
            if j > 1 then x, y = x + C.RDX[q] * C.LEN[q] * open, y + C.RDY[q] * C.LEN[q] end
            C.X[q], C.Y[q], C.U[q], C.V[q] = x, y, 0, 0
        end
    end
    C.lx, C.ly = C.x, C.y
end
-- the limbs inside as lines. C.L holds six numbers for each: x, y, direction x, y, length, hold on the cloth
local function addLine(C, x, y, dx, dy, len, rub)
    local p, L = C.nL * 6, C.L
    L[p + 1], L[p + 2], L[p + 3], L[p + 4], L[p + 5], L[p + 6] = x, y, dx, dy, len, rub
    C.nL = C.nL + 1
end
local function lines(C, k60)
    local D = C.D
    C.nL = 0
    if C.kind == "skirt" then
        -- both legs are inside. (The quick legs of a runner slide in it: if it stuck to them they would pump it up to his knees)
        local rub = 1 - (1 - (D.RUB[1] + (D.RUB[2] - D.RUB[1]) * C.raised) * (1 - D.SLIDE * clamp((B.speed - 1.5) / 2, 0, 1))) ^ k60
        for n = 1, 2 do local L = LEG[n]; addLine(C, L.x, L.y, L.dx, L.dy, L.len, rub) end
        for n = 1, 2 do local L = LEG[n]; addLine(C, L.ex, L.ey, L.gx, L.gy, L.len2 + 4 * PXM, rub) end
        C.nBack = (B.speed > D.SHINS) and 2 or 4                                   -- (running, only his thighs lift it; from the knee on it streams behind)
    elseif C.kind == "cord" then
        C.nBack = 0                                                                -- (it hangs in front of everything)
    elseif C.kind == "veil" then
        addLine(C, C.x, C.y, -C.ux, -C.uy, 0.25, 0)                                -- (his face: the cloth stays in front of it)
        C.nBack = 1
    else
        -- the robe: its back edge stays outside of both legs, its front part goes with the leg that is further in front
        local rub = 1 - (1 - D.RUB[1]) ^ k60
        local U, Q = LEG[1], LEG[2]
        if Q.dx * B.face > U.dx * B.face then U, Q = Q, U end                       -- (U = the thigh that is further in front)
        local u, q = LEG[1], LEG[2]
        if (q.ex + q.gx * q.len2 * 0.5 - u.ex - u.gx * u.len2 * 0.5) * B.face > 0 then u, q = q, u end
        addLine(C, U.x, U.y, U.dx, U.dy, U.len, rub); addLine(C, u.ex, u.ey, u.gx, u.gy, u.len2, rub)
        C.nBack = 2
        addLine(C, Q.x, Q.y, Q.dx, Q.dy, Q.len, rub); addLine(C, q.ex, q.ey, q.gx, q.gy, q.len2, rub)
    end
end
-- keeps strip i outside of the lines from .. to (way = 1: on their front side, -1: on their back side), gap metres away from them (less
-- than 0 = it may go that far to the other side). Cloth that lies on a limb goes with it and slides along it only slowly
local function push(C, i, way, gap0, from, to, slides)
    local X, Y, L, OX, OY, k, W = C.X, C.Y, C.L, C.OX, C.OY, (i - 1) * C.W, C.W
    way = way * B.face
    local reach = max(gap0, 0)
    for n = from, to do
        local p = (n - 1) * 6
        local ax, ay, dx, dy, len, rub = L[p + 1], L[p + 2], L[p + 3], L[p + 4], L[p + 5], L[p + 6]
        local nx, ny = -dy * way, dx * way             -- the side of the limb this strip lies on
        for q = k + 2, k + W do
            local x, y = X[q], Y[q]
            local rx, ry = x - ax, y - ay
            local out = rx * nx + ry * ny
            if out < gap0 then
                local along, gap = rx * dx + ry * dy, gap0
                if along >= 0 and along <= len + reach then
                    if along > len then gap = sqrt(max(0, gap * gap - (along - len) * (along - len))) end      -- (round the end)
                    if out < gap then
                        local slide = slides and ((x - OX[q] - C.mx) * dx + (y - OY[q] - C.my) * dy) * rub or 0
                        X[q], Y[q] = x + nx * (gap - out) - dx * slide, y + ny * (gap - out) - dy * slide
                    end
                end
            end
        end
    end
end
-- right under its top the cloth cannot stick out: its first link stays between the limb inside, the way the top points and the way it
-- hangs, and TURN_BACK / TURN_FRONT more. (angles as seen from the top: 0 = straight down, forward = plus)
local function topLimits(C)
    local D, f = C.D, B.face
    local hangs = deg(atan2(C.ux * f, C.uy))
    local lo, hi = min(0, hangs), max(0, hangs)
    C.raised = 0
    if C.kind == "skirt" then
        for n = 1, 2 do
            local L = LEG[n]
            local turn = deg(atan2((L.dx * C.uy - L.dy * C.ux) * f, -(L.dx * C.ux + L.dy * C.uy)))
            lo, hi = min(lo, turn), max(hi, turn)
            C.raised = max(C.raised, clamp((abs(turn) - CONFIG.RAISED[1]) / (CONFIG.RAISED[2] - CONFIG.RAISED[1]), 0, 1))
        end
    end
    C.lo, C.hi, C.limit = (lo - D.TURN_BACK) * D2R, (hi + D.TURN_FRONT) * D2R, C.uy > 0.2
end
local function keepTop(C)
    local X, Y, f, ux, uy, lo, hi, W = C.X, C.Y, B.face, C.ux, C.uy, C.lo, C.hi, C.W
    for i = 1, C.N do
        local q = (i - 1) * W + 2
        local dx, dy = X[q] - X[q - 1], Y[q] - Y[q - 1]
        local fwd, down = (dx * uy - dy * ux) * f, -(dx * ux + dy * uy)
        local a = atan2(fwd, down)
        if a < lo or a > hi then
            local c = (a < lo) and lo or hi
            local d = sqrt(dx * dx + dy * dy)
            fwd, down = sin(c) * d * f, cos(c) * d
            X[q], Y[q] = X[q - 1] + uy * fwd - ux * down, Y[q - 1] - ux * fwd - uy * down
        end
    end
end
-- TANGLED CLOTH: a hem that was curled up would stay curled. C.loose = how far the strips let go of each other (0 .. 1) and are drawn back to where
-- they hang, until nothing is up there any more
local function letGo(C, h)
    local X, Y, LEN, W, M, FREE = C.X, C.Y, C.LEN, C.W, C.M, CONFIG.FREE
    local calm = B.speed < 0.5 and C.uy > 0.7
    local curl = false
    if calm then
        local most = (C.curl > 0) and 0.05 or 0.25
        for k = 0, (C.N - 1) * W, W do
            for q = k + 2, k + W do
                if Y[q] - Y[q - 1] > most * LEN[q] then curl = true; break end
            end
            if curl then break end
        end
    end
    if curl then                                                            -- (cloth that reaches the ground lies there in folds: no tangle)
        for k = 0, (C.N - 1) * W, W do
            local y = Y[k + 1]
            for q = k + 2, k + W do y = y + (C.uy * C.RDY[q] - C.ux * C.RDX[q] * B.face) * LEN[q] end
            if y < B.floor - 0.03 then curl = false; break end
        end
    end
    C.curl = curl and C.curl + h or 0
    C.loose = max(clamp((C.curl - FREE[1]) * 10, 0, 1), C.loose - 5 * h)
end
local function clothTick(C, h)
    -- (lists and numbers used thousands of times a second are kept close at hand)
    local D, N, M, W = C.D, C.N, C.M, C.W
    local X, Y, U, V, OX, OY, GX, GY, LEN, LOW, FAR, OPENS = C.X, C.Y, C.U, C.V, C.OX, C.OY, C.GX, C.GY, C.LEN, C.LOW, C.FAR, C.OPENS
    local RDX, RDY = C.RDX, C.RDY
    local f, ux, uy, k60 = B.face, C.ux, C.uy, h * 60
    -- (the numbers in the settings are meant for 60 cloth steps a second: k60 fits them to the real length of a step)
    local open, hold = f * uy, 1 - (1 - D.HOLD) ^ k60
    local robe = C.kind == "robe"
    local drop = hold * clamp(0.3 - uy, 0, 1)
    hold = hold * clamp(0.5 + uy, 0, 1)
    local speed = B.wind
    local g, vm = D.GRAVITY, CONFIG.MAX_SPEED + min(B.speed + (B.along or 0), 12)
    if S.air then g = g + CONFIG.FALL_WEIGHT end                        -- (in the air he falls as quickly as his clothes: without this they would weigh nothing)
    local ax = B.vx * D.AIR_ALONG + B.wx                                -- the air round his body. (In a long fall it does not get stronger than FALL:
    local ay = B.vy - clamp(B.vy * (1 - D.AIR_ALONG), -CONFIG.FALL, CONFIG.FALL)  -- his robe lifts, but it never turns inside out over his head)
    local air, fast, breath = D.AIR, D.AIR_FAST, D.WIND
    -- at speed it flaps: waves run down it from the top to the hem, stronger the faster he goes
    local flap = D.FLAP * clamp(speed * (1 - D.AIR_ALONG) - 0.3, 0, 3)
    -- in a fall the air from below gets under it
    local lift = D.LIFT * clamp(-(B.vx * ux + B.vy * uy) - 0.8, 0, 4) * h / W
    local liftX, liftY = -f * uy * lift, f * ux * lift
    C.mx, C.my = C.x - C.lx, C.y - C.ly
    C.lx, C.ly = C.x, C.y
    letGo(C, h)
    local loose = C.loose
    for i = 1, N do
        local k = (i - 1) * W
        local wind = breath * (sin(S.t * 1.3 + i * 0.5) + 0.5 * sin(S.t * 2.9 + i * 0.9)) / W
        for j = 2, W do
            local q = k + j
            local x, y = X[q], Y[q]
            local u, v = U[q] - ax, V[q] - ay
            local keep = 1 / (1 + (air + fast * sqrt(u * u + v * v)) * h)
            u = ax + u * keep + (g * GX[q] * open + wind * j) * h + liftX * j
            v = ay + v * keep + g * GY[q] * h + liftY * j
            if flap > 0 then
                local dx, dy = x - OX[k + 1], y - OY[k + 1]
                local d = sqrt(dx * dx + dy * dy) + 0.0001
                local wave = flap * j / W * sin(S.t * D.FLAP_SPEED - j * D.FLAP_WAVE + i * 0.35) / d * h
                u, v = u - dy * wave, v + dx * wave
            end
            if u > vm then u = vm elseif u < -vm then u = -vm end
            if v > vm then v = vm elseif v < -vm then v = -vm end
            OX[q], OY[q] = x, y
            X[q], Y[q] = x + u * h, y + v * h
        end
        X[k + 1], Y[k + 1] = topPoint(C, i)
        OX[k + 1], OY[k + 1] = X[k + 1], Y[k + 1]
        if loose > 0 then                                                   -- (tangled: see letGo)
            local x, y, back = X[k + 1], Y[k + 1], loose * (1 - (1 - CONFIG.FREE[2]) ^ k60)
            for q = k + 2, k + W do
                x, y = x + (ux * RDY[q] + uy * RDX[q] * f) * LEN[q], y + (uy * RDY[q] - ux * RDX[q] * f) * LEN[q]
                X[q], Y[q] = X[q] + (x - X[q]) * back, Y[q] + (y - Y[q]) * back
            end
        end
        -- the first link leans with the body a little
        local q = k + 2
        local L = LEN[q]
        local cx, cy = ux * RDY[q] + uy * RDX[q] * f, uy * RDY[q] - ux * RDX[q] * f
        X[q] = X[q] + (X[k + 1] + cx * L - X[q]) * hold
        Y[q] = Y[q] + (Y[k + 1] + cy * L - Y[q]) * hold
        if drop > 0 then                                                    -- (on an arm that points up it falls by its own weight)
            X[q] = X[q] + (X[k + 1] - X[q]) * drop
            Y[q] = Y[q] + (Y[k + 1] - L - Y[q]) * drop
        end
    end
    topLimits(C)
    lines(C, k60)
    local nBack, nL = C.nBack, C.nL
    local tog, grip = 1 - (1 - D.TOGETHER) ^ k60, 1 - (1 - CONFIG.GRIP_GROUND) ^ k60
    local edge, raised, stiff, limit = tog * D.EDGE * (1 - loose), C.raised, D.STIFF * 0.5, C.limit
    local apart, tight = (1 + 4 * loose) ^ 2, 1 - loose
    local spread = D.SPREAD * h / CONFIG.ROUNDS * (open + ux)
    local floorY, thick = B.floor, D.THICK * PXM
    local ground = floorY + thick
    local last = (N - 1) * W
    -- THE WIND FILLS THE ROBE: without this its strips would close to one thin line behind him when he runs. side = which way round it opens:
    -- it stays the way it is open now, unless the belt clearly wants it the other way round
    local fill, side, RX = robe and D.BREADTH * clamp(speed * (1 - D.AIR_ALONG) - 0.3, 0, 1) / M or 0, f, C.RX
    if fill > 0 then
        local dx, dy = X[W] - X[1] + X[last + W] - X[last + 1], Y[W] - Y[1] + Y[last + W] - Y[last + 1]
        local d = (sqrt(dx * dx + dy * dy) + 0.0001) * f
        local nx, ny = -dy / d, dx / d
        if ((X[last + W] - X[W]) * nx + (Y[last + W] - Y[W]) * ny) / (RX[last + W] - RX[W]) + (nx * uy - ny * ux) * f < 0 then side = -f end
    end
    for _ = 1, CONFIG.ROUNDS do
        for i = 1, N do
            local a = (i - 1) * W + 1
            local b = a + M
            -- a link never gets longer than it is, but it may go slack (cloth is no rod): only a crumpled one pushes back a little
            local x0, y0 = X[a], Y[a]
            for q = a + 1, b do
                local x1, y1, L = X[q], Y[q], LEN[q]
                local dx, dy = x1 - x0, y1 - y0
                local d = dx * dx + dy * dy
                if d > L * L or d < LOW[q] * LOW[q] then
                    d = sqrt(d)
                    if d < 0.0001 then dx, dy, d = 0, -1, 1 end
                    local m = (d > L) and (d - L) / d or (d - LOW[q]) / d * 0.5
                    if q > a + 1 then
                        X[q - 1], Y[q - 1] = x0 + dx * m * GIVE, y0 + dy * m * GIVE
                        m = m * (1 - GIVE)
                    end
                    x1, y1 = x1 - dx * m, y1 - dy * m
                    X[q], Y[q] = x1, y1
                end
                x0, y0 = x1, y1
            end
            -- it does not fold sharply: a point and the one after the next keep a little apart
            for q = a + 2, b do
                local x2, y2, x1, y1 = X[q - 2], Y[q - 2], X[q], Y[q]
                local dx, dy, far = x1 - x2, y1 - y2, FAR[q] * tight
                local d = dx * dx + dy * dy
                if d < far * far then
                    d = sqrt(d)
                    -- (over a raised limb it is measured on the links as long as they are now: pushed together they gather, they do not stand up)
                    if raised > 0 then
                        local mx, my = X[q - 1], Y[q - 1]
                        far = far + ((sqrt((mx - x2) ^ 2 + (my - y2) ^ 2) + sqrt((x1 - mx) ^ 2 + (y1 - my) ^ 2)) * stiff - far) * raised
                    end
                    if d < far then
                        if d < 0.0001 then dx, dy, d = 0, -1, 1 end
                        local m = (d - far) / d * 0.25
                        X[q], Y[q] = x1 - dx * m, y1 - dy * m
                        if q > a + 2 then X[q - 2], Y[q - 2] = x2 + dx * m, y2 + dy * m end
                    end
                end
            end
        end
        if N > 2 then
            -- a strip between two others is pulled along by them, and the two edges by the cloth beside them (a limb that pushes is stronger)
            -- (each keeps the distance it has in the picture, turned the way its link hangs now)
            local EX, EY = C.EX, C.EY
            for q = W + 2, 2 * last + W do
                -- (first the strips in the middle, then the two edges)
                local e, a, b, k, m = q, q - W, q + W, 0.5, tog
                if q > last then
                    if edge <= 0 then break end
                    e = q - last; m = edge
                    if e > W then e = e - W + last end
                    if e <= W then a, b, k = e + W, e + 2 * W, 2 else a, b, k = e - W, e - 2 * W, 2 end
                    if q > last + 2 * W then break end
                end
                if e % W ~= 1 then
                    local x, y = X[e], Y[e]
                    local dx, dy, rx, ry = x - X[e - 1], y - Y[e - 1], RDX[e] * f, RDY[e]
                    local d = sqrt(dx * dx + dy * dy) + 0.0001
                    local co, si = (dx * rx + dy * ry) / d, (rx * dy - ry * dx) / d
                    local ex, ey = EX[e] * f, EY[e]
                    X[e] = x + (X[a] * k + X[b] * (k == 2 and -1 or 0.5) + co * ex - si * ey - x) * m
                    Y[e] = y + (Y[a] * k + Y[b] * (k == 2 and -1 or 0.5) + si * ex + co * ey - y) * m
                end
            end
        end
        for q = 2, last do
            local j = (q - 1) % W + 1
            if j > 1 then
                local o = q + W
                if fill > 0 then
                    local dx, dy = X[q] - X[q - 1] + X[o] - X[o - 1], Y[q] - Y[q - 1] + Y[o] - Y[o - 1]
                    local d = (sqrt(dx * dx + dy * dy) + 0.0001) * side
                    local nx, ny = -dy / d, dx / d
                    local m = (RX[o] - RX[q]) * fill * (j - 1) - (X[o] - X[q]) * nx - (Y[o] - Y[q]) * ny
                    if m > 0 then
                        m = m * 0.3
                        X[q], Y[q], X[o], Y[o] = X[q] - nx * m, Y[q] - ny * m, X[o] + nx * m, Y[o] + ny * m
                    end
                end
                -- the folds open only so far: then a strip pulls the next one with it
                local dx, dy = X[o] - X[q], Y[o] - Y[q]
                local d = dx * dx + dy * dy
                local most = OPENS[j] * apart
                if d > most then
                    local m = 0.5 - 0.5 * sqrt(most / d)
                    X[q], Y[q], X[o], Y[o] = X[q] + dx * m, Y[q] + dy * m, X[o] - dx * m, Y[o] - dy * m
                end
            end
        end
        if limit then keepTop(C) end
        if robe then
            push(C, 1, -1, D.LEGS * PXM, 1, nL, true)
            for i = 2, N do push(C, i, -1, (D.LEGS + (D.LEGS_FRONT - D.LEGS) * (i - 1) / (N - 1)) * PXM, 1, nBack, true) end
        else
            push(C, N, 1, C.front, 1, nBack, true)
            if N > 1 then push(C, 1, -1, C.back, 1, nBack, true) end
        end
        for q = 2, N * W do
            if Y[q] < ground and q % W ~= 1 then
                -- (a strip that lies flat is drawn half its width above and below its line)
                local dx, dy = X[q] - X[q - 1], Y[q] - Y[q - 1]
                local d = sqrt(dx * dx + dy * dy)
                local low = floorY + thick * clamp((abs(dx) - 0.3 * d) / (0.6 * d + 0.0001), 0, 1)
                if Y[q] < low then
                    Y[q] = low
                    X[q] = X[q] + (OX[q] - X[q]) * grip
                    if d < 0.97 * LEN[q] or dx * spread > 0 then X[q] = X[q] - spread end      -- (as long as it is slack or folded)
                end
            end
        end
    end
    local r = 1 / h
    for q = 2, N * W do
        if q % W ~= 1 then
            local u, v = (X[q] - OX[q]) * r, (Y[q] - OY[q]) * r
            if u > vm then u = vm elseif u < -vm then u = -vm end
            if v > vm then v = vm elseif v < -vm then v = -vm end
            U[q], V[q] = u, v
        end
    end
end
---------------------------------------------------------------------
-- 11b. THE WHITE ROBE never leaves his legs. It is no loose cloth: strips 1 and 2 lie round the far leg, 3 and 4 round the near one, all the
--      way down to just above the feet, and between the legs it is stretched from one to the other. On top of that it hangs down a little
--      where a leg is raised, streams a little behind them and swings after them, but only so far that the legs stay covered.
--      With both legs side by side it hangs exactly as in the picture.
---------------------------------------------------------------------
local ROW = {}                          -- for each leg and row: x, y of the leg there, its front side nx, ny
for n = 1, 2 do ROW[n] = {}; for j = 1, 8 do ROW[n][j] = { 0, 0, 0, 0 } end end
local BEND, FOLD, BULGE = { 0, 0 }, { 0, 0 }, { {}, {} }
-- THE LINE OF A LEG OR AN ARM AS ITS CLOTH FEELS IT: u metres down from the hip (the shoulder). It has no corner: H metres before the knee (the elbow) it begins
-- to turn, H metres behind it it has the shin's (the forearm's) direction. r gets the point and the direction to its front side
local function legRow(L, r, u, f, H)
    local z = u - L.len
    local dx, dy, gx, gy = L.dx, L.dy, L.gx, L.gy
    if z <= -H then r[1], r[2] = L.x + dx * u, L.y + dy * u
    elseif z >= H then r[1], r[2] = L.ex + gx * z, L.ey + gy * z; dx, dy = gx, gy
    else
        local a, b = H - z, H + z
        r[1], r[2] = L.ex + (gx * b * b - dx * a * a) / (4 * H), L.ey + (gy * b * b - dy * a * a) / (4 * H)
        dx, dy = dx * a + gx * b, dy * a + gy * b
    end
    local d = sqrt(dx * dx + dy * dy)
    if d < 0.0001 then dx, dy, d = gx, gy, 1 end
    r[3], r[4] = -dy / d * f, dx / d * f
end
local function wrapTick(C, h)
    local D, W, X, Y, U, V, OX, OY, HA, HO = C.D, C.W, C.X, C.Y, C.U, C.V, C.OX, C.OY, C.HA, C.HO
    local R, f, floorY = D.WRAP, B.face, B.floor + D.THICK * PXM
    local fast = clamp((B.speed - 1) / 6, 0, 1)
    local round = R.ROUND * PXM
    -- the rows: on a bent leg they lie closer together round the knee, and the cloth goes over it in a bow. BULGE = how far the knee itself sticks out of that
    -- bow: the front of the cloth goes so much further out there
    local knee = (S.act and S.act.kind == "sit") and 0.36 or 0.76       -- (while he sits down and gets up the cloth follows his knees sooner, see FOLD)
    for n = 1, 2 do
        local L = LEG[n]
        local half = sqrt(max(0, (1 - L.dx * L.gx - L.dy * L.gy) * 0.5))         -- (the sine of half the angle it is bent by)
        BEND[n], FOLD[n] = clamp(half / 0.35, 0, 1), clamp((half - knee) / 0.10, 0, 1)     -- (FOLD: from about 100 degrees on, as when he sits on his heels)
        BULGE[n][1] = max(0, half - 0.10)
        for j = 2, W do
            local u = lerp(R.ROWS[j], R.BENT[j], BEND[n]) * PXM
            legRow(L, ROW[n][j], u, f, round)
            local z = (u - L.len) / (round * R.BULGE[1])
            BULGE[n][j] = (z * z < 1) and (1 - z * z) ^ 2 * half * R.ROUND * 0.5 * R.BULGE[2] or 0
        end
    end
    C.mx, C.my = C.x - (C.lx or C.x), C.y - (C.ly or C.y)
    C.lx, C.ly = C.x, C.y
    local first = C.wrapped ~= true
    C.wrapped = true
    local side = C.SIDE
    if not side then side = {}; C.SIDE, C.PULL, C.WRAPPED = side, {}, {} end
    local w2, damp = R.SPRING[1] * R.SPRING[1], 2 * R.SPRING[1] * R.SPRING[2]
    for j = 2, W do
        local A, Q = ROW[2][j], ROW[1][j]                   -- (A = the far leg, Q = the near one)
        local dx, dy = Q[1] - A[1], Q[2] - A[2]
        local far = sqrt(dx * dx + dy * dy) / PXM            -- how far the legs are apart in this row
        local mx, my = A[3] + Q[3], A[4] + Q[4]
        local m = sqrt(mx * mx + my * my) + 0.0001
        local s = (dx * mx + dy * my) / m / PXM              -- the near leg is so far in front of the far one
        local k = clamp(far / R.APART, 0, 1)                 -- 0 = side by side: as in the picture; 1 = each leg is wrapped by itself
        k = k * k * (3 - 2 * k)
        side[j] = s
        for i = 1, 4 do
            local q = (i - 1) * W + j
            local n = (i < 3) and 2 or 1
            local r, L = ROW[n][j], LEG[n]
            local front = i % 2 == 0
            if i == 1 and j == W then                        -- (the very last strip has a ragged hem that hangs lower: it ends a little higher up)
                r = ROW[n][7]
                legRow(L, r, R.RAGGED * PXM, f, round)
            end
            local sg = front and 1 or -1
            local nx, ny = r[3], r[4]
            -- its place beside the leg, wrapped: closer on the front of the knee, wider behind it
            C.WRAPPED[q] = k
            local o = front and R.FRONT[j] + BULGE[n][j] or R.BACK[j]
            local ox, oy = nx * o * sg, ny * o * sg
            -- it hangs down where the leg is raised, and streams on the side away from the wind
            local down, lee = -ny * sg, -nx * sg * f
            if down > 0 then oy = oy - R.SAG[j] * down else ox, oy = ox + nx * sg * R.PRESS * down, oy + ny * sg * R.PRESS * down end
            if lee > 0 and fast > 0 then
                local a = fast * lee * (R.STREAM[j] + R.FLUTTER[j] * sin(S.t * 17 - j * 1.2 + n * 2))
                ox = ox - f * a
            end
            -- between the legs it is stretched from one to the other
            local inner = (front and n == 2 or not front and n == 1) and s or -s
            C.PULL[q] = 0
            if inner > R.WEB[1] then
                local t = clamp((inner - R.WEB[1]) / R.WEB[2], 0, 1)
                C.PULL[q] = t
                local c = min(R.WEB[3], R.WEB[4] / far)
                local wx, wy = dx / PXM * c, dy / PXM * c
                if n == 1 then wx, wy = -wx, -wy end
                ox, oy = ox + (wx - ox) * t, oy + (wy - oy) * t
            end
            local x, y = r[1] + ox * PXM, r[2] + oy * PXM
            if k < 1 then
                -- side by side: the picture's own place. (With both knees bent, as when he lands, the front goes round them)
                legRow(L, ROW[n][8], HA[q], f, round)
                local p, h0 = ROW[n][8], HO[q]
                if front and BULGE[n][1] > 0 then
                    local z = (HA[q] - L.len) / (round * R.BULGE[1])
                    if z * z < 1 then h0 = h0 + (1 - z * z) ^ 2 * BULGE[n][1] * round * R.LAND end
                end
                x, y = lerp(p[1] + p[3] * h0, x, k), lerp(p[2] + p[4] * h0, y, k)
            end
            -- a breath of wind
            x = x + D.WIND * PXM * (sin(S.t * 1.3 + i * 0.5) + 0.5 * sin(S.t * 2.9 + i * 0.9)) * (j - 1) / (W - 1)
            -- it swings after the leg (OX, OY: how far it is behind, U, V: how fast that changes), never further than LAG
            local lx, ly = 0, 0
            if first then U[q], V[q] = 0, 0
            else
                lx, ly = X[q] + C.mx - x, Y[q] + C.my - y
                local u, v = U[q], V[q]
                u, v = u - (w2 * lx + damp * u) * h, v - (w2 * ly + damp * v) * h
                lx, ly = lx + u * h, ly + v * h
                local most, d = R.LAG[j] * PXM, sqrt(lx * lx + ly * ly)
                if d > most then lx, ly, u, v = lx * most / d, ly * most / d, u * 0.5, v * 0.5 end
                U[q], V[q] = u, v
            end
            OX[q], OY[q] = lx, ly
            X[q], Y[q] = x + lx, max(y + ly, floorY)
        end
    end
    -- on his heels: his knees would come out between two rows of the cloth, so both rows are pushed forward by them
    for n = 1, 2 do
        if FOLD[n] > 0 then
            local L, q = LEG[n], ((n == 2) and 1 or 3) * W + 3
            local x, y, x2, y2 = X[q], Y[q], X[q + 1], Y[q + 1]
            local dx, dy = x2 - x, y2 - y
            local d = (sqrt(dx * dx + dy * dy) + 0.0001) * f
            local nx, ny = -dy / d, dx / d
            local m = R.KNEE * PXM - (x - L.ex) * nx - (y - L.ey) * ny
            if m > 0 then
                m = m * FOLD[n]
                X[q], Y[q], X[q + 1], Y[q + 1] = x + nx * m, max(y + ny * m, floorY), x2 + nx * m, max(y2 + ny * m, floorY)
            end
        end
    end
    -- the belt: wrapped, both pairs start in the middle of it
    local k = clamp(sqrt((ROW[1][3][1] - ROW[2][3][1]) ^ 2 + (ROW[1][3][2] - ROW[2][3][2]) ^ 2) / PXM / R.APART, 0, 1)
    side[1] = side[2]
    for i = 1, 4 do
        local q = (i - 1) * W + 1
        -- (a raised thigh lifts the cloth at the belt on that side a little)
        local L, front = LEG[(i < 3) and 2 or 1], i % 2 == 0
        local turn = (L.dx * C.uy - L.dy * C.ux) * f
        local lift = clamp((front and turn or -turn) * 1.6, 0, 1)
        local w = max(k, lift)
        C.WRAPPED[q] = w
        local fwd, up = lerp(C.RX[q], (front and R.FRONT[1] or -R.BACK[1]) * PXM, w) * f, C.RY[q] + lift * R.HIP * PXM
        X[q], Y[q] = C.x + C.uy * fwd + C.ux * up, C.y - C.ux * fwd + C.uy * up
    end
end
---------------------------------------------------------------------
-- 11c. THE SLEEVES go round the elbow in a bow and lie on the forearm; what is on its underside hangs down from it, and it swings after the arm like
--      cloth: the hem most of all. When he throws his arm up they slip back towards the elbow; when the arm goes back behind him the wide part hangs down
--      on the other side of it. With the arm hanging they are just as in the picture
---------------------------------------------------------------------
local AT = { 0, 0, 0, 0 }
local function sleeveTick(C, h)
    local D, N, W, X, Y, U, V, OX, OY, HA, HO = C.D, C.N, C.W, C.X, C.Y, C.U, C.V, C.OX, C.OY, C.HA, C.HO
    local R, f, A = D.WRAP, B.face, ARM[C.limb]
    local turn = deg(atan2(A.gx * f, -A.gy))                                       -- the forearm: 0 = it hangs, 90 = level ahead, 180 = up, -90 = level behind him
    local level = abs(A.gx)
    local bend = sqrt(max(0, (1 - A.dx * A.gx - A.dy * A.gy) * 0.5))
    local up = smoother01(clamp((abs(turn) - R.SLIPS[1]) / (R.SLIPS[2] - R.SLIPS[1]), 0, 1)) * R.SLIPS[3]
    local over = smoother01(clamp((turn - R.OVER[1]) / (R.OVER[2] - R.OVER[1]), 0, 1))
    local round, w2, damp = R.ROUND * PXM, R.SPRING[1] * R.SPRING[1], 2 * R.SPRING[1] * R.SPRING[2]
    C.mx, C.my = C.x - (C.lx or C.x), C.y - (C.ly or C.y)
    C.lx, C.ly = C.x, C.y
    local first = C.wrapped ~= true
    C.wrapped = true
    -- the air: it streams away from where he goes, and flutters when that is fast
    local windX = -clamp(B.felt * R.AIR, -1.5, 1.5) * PXM
    local windY = -clamp(B.vy, -CONFIG.FALL, CONFIG.FALL) * R.AIR * PXM
    local flap = R.FLUTTER * clamp(B.wind / 3 - 0.3, 0, 2) * PXM
    for i = 1, N do
        for j = 1, W do
            local q = (i - 1) * W + j
            local k = (j - 1) / (W - 1)
            -- (the other way round, the strip of the other side takes its place)
            local o = lerp(HO[q], -HO[(N - i) * W + j], over)
            local u = HA[q] * (1 - up) - ((j == 1) and R.CAP * bend * PXM or 0)
            -- (his elbow pushes the outer side of the bow out)
            if (i == 1) == (over < 0.5) then local z = u / (round * 1.35); if z * z < 1 then o = o - (1 - z * z) ^ 2 * bend * round * R.ELBOW end end
            legRow(A, AT, A.len + u, f, round)
            local ox, oy = AT[3] * o, AT[4] * o
            if oy < 0 then
                -- under the arm: it hangs straight down rather than square to it, and a little lower
                local g, d = R.HANG * level * k, abs(o)
                ox, oy = ox * (1 - g), oy * (1 - g) - d * g - R.SAG[j] * level * PXM
            end
            local x = AT[1] + ox + windX * R.STREAM[j] + flap * k * sin(S.t * 19 - j * 1.1 + i * 0.6 + C.limb)
            local y = AT[2] + oy + windY * R.STREAM[j] + D.WIND * PXM * k * sin(S.t * 1.3 + i * 0.5 + C.limb)
            if j == 1 then X[q], Y[q], U[q], V[q] = x, y, 0, 0
            else
                -- it swings after the arm: never further than LAG
                local lx, ly = 0, 0
                if first then U[q], V[q] = 0, 0
                else
                    lx, ly = X[q] + C.mx - x, Y[q] + C.my - y
                    local a, b = U[q], V[q]
                    a, b = a - (w2 * lx + damp * a) * h, b - (w2 * ly + damp * b) * h
                    lx, ly = lx + a * h, ly + b * h
                    local most, d = R.LAG[j] * PXM, sqrt(lx * lx + ly * ly)
                    if d > most then lx, ly, a, b = lx * most / d, ly * most / d, a * 0.6, b * 0.6 end
                    U[q], V[q] = a, b
                end
                OX[q], OY[q] = lx, ly
                X[q], Y[q] = x + lx, max(y + ly, B.floor + D.THICK * PXM)
            end
        end
    end
end
-- how far the picture of link j of strip i has to reach to its back and to its front side, from its middle line (metres). As it hangs in the
-- picture that is how far it does reach (solid: its outline is not straight); wrapped round a leg it must cover all of it
local function wrapReach(C, i, j, x1, y1, x2, y2, nx, ny)
    local X, Y, W, R, S_ = C.X, C.Y, C.W, C.D.WRAP, C.H.solid
    local q = (i - 1) * W + j
    local p = ((i - 1) * C.M + j) * 2
    local sb, sf = S_[p - 1] * PXM, S_[p] * PXM
    local front = i % 2 == 0
    local b = front and q - W or q + W                                             -- the other strip round the same leg
    local g1, g2 = abs((X[b] - x1) * nx + (Y[b] - y1) * ny), abs((X[b + 1] - x2) * nx + (Y[b + 1] - y2) * ny)
    local mine = min(max(g1, g2), R.WIDEST * PXM) * 0.54
    -- (when the other one is stretched over to the other leg, this one covers its leg alone)
    local t = max(C.PULL[b] or 0, C.PULL[b + 1] or 0)
    if t > 0 then
        local r1, r2 = ROW[(i < 3) and 2 or 1][j], ROW[(i < 3) and 2 or 1][j + 1]
        if j == 1 then r1 = r2 end
        g1, g2 = abs((r1[1] - x1) * nx + (r1[2] - y1) * ny), abs((r2[1] - x2) * nx + (r2[2] - y2) * ny)
        mine = max(mine, (max(g1, g2) + R.LEG * PXM) * t)
    end
    -- (its outer edge is always as far from the middle line: so the edges of the links below each other meet, without steps)
    local k = max(C.WRAPPED[q] or 0, C.WRAPPED[q + 1] or 0)
    local other = lerp(front and sf or sb, R.OUT * PXM, min(1, k * 2.5))
    local s = ((C.SIDE[j] or 0) + (C.SIDE[j + 1] or 0)) * 0.5
    if i == 1 or i == 4 then s = -s end
    if s > 0 then                                                                  -- (between the legs: half of the way to the other leg's cloth)
        local o = ((i == 1) and 3 or (i == 2) and 2 or (i == 3) and 1 or 0) * W + j
        g1, g2 = abs((X[o] - x1) * nx + (Y[o] - y1) * ny), abs((X[o + 1] - x2) * nx + (Y[o + 1] - y2) * ny)
        other = max(other, min((g1 + g2) * 0.5, R.WIDEST * PXM) * 0.56 * clamp(s / 8, 0, 1))
    end
    if front then return max(mine, sb), other, sb, sf end
    return other, max(mine, sf), sb, sf
end
function K.mirrorCloth()
    local m = 2 * S.A.x
    for n = 1, seqLen(CLOTH) do
        local C = CLOTH[n]
        if not C.mode then
            for q = 1, C.N * C.W do C.X[q], C.OX[q], C.U[q] = m - C.X[q], m - C.OX[q], -C.U[q] end
            if C.lx then C.lx = m - C.lx end
        end
    end
end
-- one drawn picture: every cloth moves on by the time since the last one
function K.clothStep()
    if S.hidden then S.freshCloth = true; return end
    if S.fell and S.fell.still then return end                          -- (he lies on the ground: nothing of him moves any more)
    B.face = (S.fs < 0) and -1 or 1
    B.vx, B.vy, B.wx = S.vx or 0, S.air and (S.vy or 0) or 0, 0
    if S.rush then B.vx, B.wx = 0, -S.rush.dir * S.rush.wind end                                -- (in a dash it is carried along, and the wind blows it back)
    local along = 0                                                     -- (the air round him is carried along, all but RUN_AIR)
    if not S.rush then
        local felt = clamp(B.vx, -CONFIG.RUN_AIR, CONFIG.RUN_AIR)
        along, B.vx = B.vx - felt, felt
    end
    -- (he is at full speed in a blink: what is more than RUN_PULL of that his cloths get at once with him, else they would fly up)
    local pull = 0
    if not S.rush then
        local d, most = (S.vx or 0) - (B.last or S.vx or 0), CONFIG.RUN_PULL * S.dt
        pull, B.last = d - clamp(d, -most, most), S.vx or 0
    else B.last = nil end
    if S.fell then B.wx = B.wx - B.face * S.fell.v; pull = pull + B.face * (S.fell.jolt or 0); S.fell.jolt = nil end
    -- (as he walks a slow wind goes through his clothes: they stream a little behind him)
    if not S.rush and not S.air then B.vx = B.vx + B.face * CONFIG.WALK_WIND * S.walk.w * (1 - (S.walk.q or 0)) end
    B.speed = sqrt(B.vx * B.vx + B.vy * B.vy) + abs(B.wx)
    B.wind = sqrt(B.vx * B.vx + min(abs(B.vy), CONFIG.FALL) ^ 2) + abs(B.wx)                     -- (what his cloths feel of it: of a fall only FALL)
    B.felt = S.rush and S.rush.dir * S.rush.wind or B.vx + (S.fell and B.face * S.fell.v * 0.6 or 0)       -- (what his sleeves feel of his way)
    B.wx, B.along = B.wx + along, abs(along)
    B.floor = S.air and S.A.y - 1.2 or S.A.y
    setLimb(LEG[1], J.hx, J.hy, J.kx1, J.ky1, J.ax1, J.ay1)
    setLimb(LEG[2], J.hx, J.hy, J.kx2, J.ky2, J.ax2, J.ay2)
    setLimb(ARM[1], J.sx, J.sy, J.ex1, J.ey1, J.lx1, J.ly1)
    setLimb(ARM[2], J.sx, J.sy, J.ex2, J.ey2, J.lx2, J.ly2)
    local jx, jy = S.jx, S.jy
    S.jx = nil
    local parts = (S.dt > CONFIG.CLOTH_STEP) and 2 or 1                               -- (a slow picture: two smaller steps)
    for n = 1, seqLen(CLOTH) do
        local C = CLOTH[n]
        if not C.mode then setTop(C) end
        if jx and C.lx and not C.mode then
            for q = 1, C.N * C.W do C.X[q], C.Y[q] = C.X[q] + jx, C.Y[q] + jy end
            C.lx, C.ly = C.lx + jx, C.ly + jy
        end
        if not C.mode and (S.freshCloth or C.fresh or not fin(C.X[2]) or not fin(C.Y[C.N * C.W])) then C.fresh = false; hang(C) end
        if S.oneFrame and C.kind == "veil" and not C.mode then C.fresh = true         -- (on a still frame of him it is still too, see K.drawCloth; afterwards it hangs anew)
        elseif C.mode then K.veilStep(C)                                                  -- (the cloth of his face, torn off: see 29)
        elseif C.kind == "sleeve" then sleeveTick(C, S.dt)
        elseif C.D.WRAP then wrapTick(C, S.dt)
        else
            if pull ~= 0 then for q = 1, C.N * C.W do C.U[q] = C.U[q] + pull end end
            for _ = 1, parts do clothTick(C, S.dt / parts) end
        end
        -- (as he falls and lies there: no cloth sinks into the ground. All this is reckoned as if he still stood, see K.fallen: the ground comes at him from the front)
        if S.fell and not C.mode then
            local F, X, Y, m, x0, y0 = S.fell, C.X, C.Y, B.face / PXM, S.A.x, S.A.y
            local least = CONFIG.CLOTH_LIES
            for q = 1, C.N * C.W do
                local low = least + ((X[q] - x0) * m - F.px) * F.s - (Y[q] - y0) / PXM * F.c - F.dy
                if low > 0 then X[q], Y[q] = X[q] - low * F.s / m, Y[q] + low * F.c * PXM end
            end
        end
    end
    S.freshCloth = false
end
-- one link of cloth: moved whenever it is a little off; turned and resized only while there is room in the budget
local function sendLink(c, x, y, a, sx, sy)
    if not (fin(x) and fin(y) and fin(a) and fin(sx) and fin(sy)) then SAFE.stopped = SAFE.stopped + 1; return end
    if c.px == nil or abs(x - c.px) > OFF[1] or abs(y - c.py) > OFF[1] then c.px, c.py = x, y; sendPos(c.e, x, y) end
    local first = c.vis ~= true
    if first or not over() then
        if c.pa == nil or abs(a - c.pa) > OFF[2] then c.pa = a; sendAng(c.e, a) end
        if c.sx == nil or abs(sx - c.sx) > abs(c.sx) * OFF[3] + 0.002 or abs(sy - c.sy) > abs(c.sy) * OFF[3] + 0.002 then c.sx, c.sy = sx, sy; setScale(c.e, sx, sy) end
    end
    if first then sprShow(c) end
end
function K.drawCloth()
    if S.hidden or S.oneFrame then                                                    -- (on a still frame of him, see 19b, only the cloth of his face hangs from his head)
        local keep = S.hidden and "nothing" or "veil"
        if S.clothHidden ~= keep then
            S.clothHidden = keep
            for n = 1, seqLen(CLOTH) do local C = CLOTH[n]; for k = 1, (C.kind == keep) and 0 or C.N * C.M do if C.PIC[k] then sprHide(C.PIC[k]) end end end
        end
        local Z, at = K.frame, S.oneFrame and EFFECT[S.oneFrame].veil or nil          -- (there it lies where it belongs in that picture)
        for n = 1, at and seqLen(CLOTH) or 0 do
            local C = CLOTH[n]
            for j = 1, (C.kind == "veil" and C.mode ~= "gone") and C.M or 0 do
                local p, x, y = at[j], 0, 0
                if p and C.PIC[j] and not S.hidden then
                    x, y = K.onHead(p[1], p[2])
                    sendLink(C.PIC[j], x, y, (p[3] + Z.tilt) * Z.f, SC * Z.f * Z.fs * Z.wide * Z.hs * p[4], SC * Z.high * p[5])
                end
            end
        end
        return
    end
    S.clothHidden = false
    local f, squash, ax = B.face, abs(S.fs), S.A.x
    local torn = S.tear.on and K.torn or nil                                          -- (the glitch: stripes of him jump aside)
    for n = 1, seqLen(CLOTH) do
        local C = CLOTH[n]
        local N, M, W, X, Y, HALFS, LEN, RA, PIC = C.N, C.M, C.W, C.X, C.Y, C.HALFS, C.LEN, C.RA, C.PIC
        local lap = 2 * C.H.lap * PXM
        for i = 1, (C.mode == "gone") and 0 or N do
            local k = (i - 1) * W
            for j = 1, M do
                local c = PIC[(i - 1) * M + j]
                if c then
                    local q = k + j
                    local x1, y1, x2, y2 = X[q], Y[q], X[q + 1], Y[q + 1]
                    local dx, dy = x2 - x1, y2 - y1
                    local len = sqrt(dx * dx + dy * dy)
                    if len < 0.001 then
                        if j > 1 then dx, dy = x1 - X[q - 1], y1 - Y[q - 1] end          -- (both ends on one spot: it points where the piece above it points)
                        len = sqrt(dx * dx + dy * dy)
                        if len < 0.001 then dx, dy, len = 0, -1, 1 end
                        dx, dy, len = dx / len * 0.001, dy / len * 0.001, 0.001
                    end
                    -- it gets wider when the way to the strip beside it, measured across the link, is more than their pictures cover
                    local wide, shift = 1, 0
                    if C.kind == "skirt" then
                        local nx, ny = -dy / len * f, dx / len * f
                        local back, front, sb, sf = wrapReach(C, i, j, x1, y1, x2, y2, nx, ny)
                        if torn then                                              -- (the glitch: here a stripe does not jump away, it stretches out to that side: his legs always stay covered)
                            local d = torn((y1 + y2) * 0.5) * f
                            if d > 0 then front = front + d else back = back - d end
                        end
                        wide = (back + front) / (sb + sf)                         -- (its solid part is stretched to just that width)
                        shift = sb * wide - back
                        x1, y1, x2, y2 = x1 + nx * shift, y1 + ny * shift, x2 + nx * shift, y2 + ny * shift
                    elseif N > 2 then
                        if i > 1 and i < N then
                            local r, a, b = 1.03 / (len * HALFS[j]), q - W, q + W
                            local n1, n2 = abs((X[a] - x1) * dy - (Y[a] - y1) * dx) * r, abs((X[a + 1] - x2) * dy - (Y[a + 1] - y2) * dx) * r
                            if n2 > n1 then n1 = n2 end
                            if i == 2 then n1 = n1 - 1 else n1 = n1 * 0.5 end
                            if n1 > wide then wide = n1 end
                            n1, n2 = abs((X[b] - x1) * dy - (Y[b] - y1) * dx) * r, abs((X[b + 1] - x2) * dy - (Y[b + 1] - y2) * dx) * r
                            if n2 > n1 then n1 = n2 end
                            if i == N - 1 then n1 = n1 - 1 else n1 = n1 * 0.5 end
                            if n1 > wide then wide = n1 end
                        end
                    elseif N == 2 then
                        local r, b = 0.52 / (len * HALFS[j]), (i == 1) and q + W or q - W
                        local n1, n2 = abs((X[b] - x1) * dy - (Y[b] - y1) * dx) * r, abs((X[b + 1] - x2) * dy - (Y[b + 1] - y2) * dx) * r
                        wide = max(1, n1, n2)
                    end
                    local a, long = 0, 1
                    if squash < 0.995 then                                        -- (turning round like a card, see put)
                        long = max(0.05, sqrt(dx * dx * squash * squash + dy * dy) / len)
                        wide, a = wide * squash / long, deg(atan2(dx * squash, -dy))
                    else a = deg(atan2(dx, -dy)) end
                    if torn and C.kind ~= "skirt" then local d = torn((y1 + y2) * 0.5); x1, x2 = x1 + d, x2 + d end
                    local cx, cy = ax + ((x1 + x2) * 0.5 - ax) * squash, (y1 + y2) * 0.5
                    if S.fell and not C.mode then
                        cx, cy = K.fallen((cx - ax) * f / PXM, (cy - S.A.y) / PXM)
                        cx, cy, a = ax + cx * f * PXM, S.A.y + cy * PXM, a - S.fell.a * f
                    end
                    sendLink(c, cx, cy, a - RA[q + 1] * f,
                             SC * wide * f, SC * long * (len + lap) / (LEN[q + 1] + lap))
                end
            end
        end
    end
end
function K.tintCloth(r, g, b, al)
    for n = 1, seqLen(CLOTH) do
        local C = CLOTH[n]
        local m = (C.limb == 2) and CONFIG.FAR_SHADE or 1
        for k = 1, C.N * C.M do local c = C.PIC[k]; if c then sprColor(c, r * m, g * m, b * m, al) end end
    end
end
