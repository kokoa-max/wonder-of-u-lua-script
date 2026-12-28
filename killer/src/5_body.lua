---------------------------------------------------------------------
-- 8. HIS BODY: a skeleton of numbers. Everything is measured in picture pixels from the point on the floor under his hips (x = forward, y = up); angles in degrees: 0 = it hangs
--    straight down, 90 = it points forward, 180 = up. An upright part (hips, chest, head) that leans forward has a negative angle. One drawn picture = one pose
---------------------------------------------------------------------
local RS = SHAPE.rest
local HIPY = RS.hip                                     -- how high his hips are when he stands
local ANKLE = { RS.ankle[1], HIPY + RS.ankle[2] }       -- where his ankle is as he stands
local TOE, HEEL = SHAPE.toe, SHAPE.heel                 -- the lowest points of his shoe, from the ankle
-- T = the pose that is wanted, P = the pose now (it goes there softly), J = where every joint is
local T, P, J = {}, {}, {}
if CONFIG.EXPOSE_STATE then __outis_j = J; __outis_p = P end        -- (only for the test world)
do
    local function dist(a, b) return sqrt((a[1] - b[1]) ^ 2 + (a[2] - b[2]) ^ 2) end
    local THIGH, SHIN, WHOLE = dist(RS.leg, RS.knee), dist(RS.knee, RS.ankle), dist(RS.leg, RS.ankle)
    local function way(a, b) return boneAngle(a[1], a[2], b[1], b[2]) end
    local THIGH0, SHIN0, LEG0 = way(RS.leg, RS.knee), way(RS.knee, RS.ankle), way(RS.leg, RS.ankle)
    -- everything a pose consists of, and how quickly he goes there (0..1 in 1/60 s)
    local CHAN = { "drop", "lean", "look", "arm", "fore", "hand", "farm", "ffore", "fhand", "aim", "f1x", "f1y", "f1p", "f2x", "f2y", "f2p", "st", "deep", "hx" }
    local POSED = 16                                    -- (the first 16 stand in the poses of 2_shapes.lua)
    local RATE = { drop = 0.26, lean = 0.24, look = 0.22, arm = 0.28, fore = 0.28, hand = 0.28, farm = 0.28, ffore = 0.28, fhand = 0.28, aim = 0.28,
                   f1x = 0.32, f1y = 0.32, f1p = 0.32, f2x = 0.32, f2y = 0.32, f2p = 0.32, st = 0.30, deep = 0.30, hx = 0.25 }
    S.walk = { ph = 0, w = 0, q = 0 }                   -- where he is in his step; how much he walks (0..1), how much of that is running
    -- what a pose does not name is 0
    local function filled(D) for i = 1, POSED do if D[CHAN[i]] == nil then D[CHAN[i]] = 0 end end end
    for _, D in pairs(POSE) do
        if D.arm then filled(D) else for _, E in pairs(D) do if type(E) == "table" then filled(E) end end end
    end
    -- he goes into the pose D. k = how much of the way (nil = all of it)
    function K.pose(D, k)
        k = k or 1
        for i = 1, POSED do local n = CHAN[i]; T[n] = lerp(T[n], D[n], k) end
        T.st, T.deep = lerp(T.st, 1, k), lerp(T.deep, 5, k)
        T.over, T.behind, T.low, T.turn, T.away = D.over, D.behind, D.low, D.turn, D.away
    end
    -- a moment of a swing: q = 0 (pose A) .. 1 (pose B). body: his body is so much earlier or later than his arm (his hips lead, the weapon follows)
    function K.between(A, B, q, body)
        body = body or q
        for i = 1, POSED do local n = CHAN[i]; T[n] = lerp(A[n], B[n], (i <= 3 or i >= 11) and body or q) end
        T.st, T.deep = 1, 5
        local D = (q < 0.5) and A or B
        T.over, T.behind, T.low, T.turn, T.away = D.over, D.behind, D.low, D.turn, D.away
    end
    -- ONE FOOT in its step: p = 0..1 (0 = it comes down), st = the part of the step it stands, len = the way of a step, lift = how high it goes,
    -- r = 0 walking .. 1 running. Gives the ankle and the pitch of the foot (+ = toes up)
    local function footAt(p, st, len, lift, r)
        local far = st * len
        local half = far * 0.5
        local heel, toes = lerp(CONFIG.HEEL[1], CONFIG.HEEL[2], r), lerp(CONFIG.TOES[1], CONFIG.TOES[2], r)
        if p < st then
            -- it stands: the ground carries it back. First the heel, then the whole foot, at the end only the toes
            local q = p / st
            local x = half - far * q
            local up = clamp((q - 0.62) / 0.38, 0, 1)
            local pitch = heel * (1 - easeIO(q * 5)) - up * up * toes
            local a = pitch * D2R
            local c, s = cos(a), sin(a)
            local F = (pitch < 0) and TOE or HEEL
            -- (it turns about its toes or its heel, which stay where they are)
            return x + F[1] - (F[1] * c - F[2] * s), 1 - (F[1] * s + F[2] * c), pitch
        end
        -- it swings forward: still going back for a moment, then to the front
        local q = (p - st) / (1 - st)
        local q2, q3 = q * q, q * q * q
        local m = -far * (1 - st) / st * 0.35
        local x = (2 * q3 - 3 * q2 + 1) * -half + (q3 - 2 * q2 + q) * m + (3 * q2 - 2 * q3) * half + (q3 - q2) * m
        local pitch = lerp(-toes, heel, smoother01(clamp(q * 1.15, 0, 1)))
        -- (at both ends it is just as high as the standing foot is there)
        local s0, c0 = sin(-toes * D2R), cos(toes * D2R)
        local y0 = 1 - (TOE[1] * s0 + TOE[2] * c0)
        local a1 = heel * D2R
        local y1 = 1 - (HEEL[1] * sin(a1) + HEEL[2] * cos(a1))
        local x0 = TOE[1] - (TOE[1] * c0 - TOE[2] * s0)
        return x + x0 * (1 - smoother01(q)), lerp(y0, y1, smoother01(q)) + lift * sin(pi * q), pitch
    end
    -- THE POSE HE HAS BY HIMSELF: standing (exactly as you drew him), walking, running, in the air. An action changes it afterwards
    function K.basePose()
        local A, W, dt = S.A, S.walk, S.dt
        local v = (S.vx or 0) * S.face                  -- how quickly he goes forward
        local av = abs(v)
        local w = S.air and 0 or clamp(av / 0.55, 0, 1)
        local r = easeIO((av - CONFIG.RUN_BLEND[1]) / (CONFIG.RUN_BLEND[2] - CONFIG.RUN_BLEND[1]))
        W.w = W.w + (w - W.w) * perTick(0.12, dt)
        W.q = (W.q or 0) + (r - (W.q or 0)) * perTick(0.20, dt)     -- how much he runs (0..1)
        r, w = W.q, W.w
        local len = lerp(CONFIG.STRIDE[1] * clamp(av / CONFIG.WALK_SPEED, 0.55, 1.1), CONFIG.STRIDE[2], r)
        W.len = len
        local most = lerp(CONFIG.STEPS[1], CONFIG.STEPS[2], r)      -- (double steps a second)
        if av > 0.05 then W.ph = frac(W.ph + clamp(v / (len * PXM), -most, most) * dt) end
        local br = sin(S.t * 1.5)                       -- his breath: only his chest moves, never his hips
        T.lean = lerp(0, lerp(CONFIG.LEAN[1], CONFIG.LEAN[2], r), w) + 0.4 * br
        T.drop = lerp(0, lerp(CONFIG.CROUCH[1], CONFIG.CROUCH[2], r), w)
        T.look = lerp(CONFIG.LOOK[1], CONFIG.LOOK[2], r * w)
        T.hx, T.st, T.quick, T.snap = 0, 0, 1 + 1.4 * r, false
        T.f1x, T.f1y, T.f1p, T.f2x, T.f2y, T.f2p = 0, 0, 0, 0, 0, 0
        T.over, T.behind, T.low, T.turn, T.away = nil, nil, nil, nil, nil
        -- his arms swing a little, each with the leg of the other side, a moment late; running they trail behind him
        local s1 = -cos(2 * pi * (W.ph - 0.05))
        local k = lerp(CONFIG.ARM_SWING[1], CONFIG.ARM_SWING[2], r) * w
        local back, bend = lerp(CONFIG.ARM_BACK[1], CONFIG.ARM_BACK[2], r) * w, lerp(CONFIG.ARM_BEND[1], CONFIG.ARM_BEND[2], r) * w
        T.arm, T.fore = -back + s1 * k, bend * (1 + 0.5 * s1)
        T.farm, T.ffore = -back * 0.94 - s1 * k, bend * (1 - 0.5 * s1)
        T.hand, T.fhand, T.deep = 0, 0, 4 * w
        T.aim = 45 + T.arm + T.fore                     -- (the handle goes with his hand: 45 degrees down as he stands)
        if S.air then
            -- a jump: one knee up, the other leg behind; falling he stretches his legs for the ground
            local q = 1 - (clamp((S.vy or 0) / 5, -1, 1) + 1) * 0.5
            T.st, T.deep, T.lean, T.look = 1, 5, 6 + 10 * clamp(av / 6, 0, 1), 0.85
            T.f1x, T.f1y, T.f1p = lerp(22, 12, q), lerp(40, 9, q), lerp(-28, 2, q)
            T.f2x, T.f2y, T.f2p = lerp(-24, -16, q), lerp(14, 12, q), lerp(-50, -28, q)
            T.arm, T.fore, T.farm, T.ffore = lerp(-58, -34, q), 22, lerp(38, 58, q), 34
            T.aim = 45 + T.arm + T.fore
        elseif S.landT and S.t - S.landT < 0.28 then
            local q = (S.t - S.landT) / 0.28
            T.drop = T.drop + 24 * sin(pi * min(1, q * 1.4)) * (1 - w * 0.6)
            T.lean = T.lean + 12 * (1 - q)
        end
    end
    -- the small things he does when he stands around: he looks at the handle in his hand, or he puts his other hand in his pocket and looks round
    S.idle = { at = 4, kind = 0, t0 = -99 }
    function K.idlePose()
        local I = S.idle
        if S.act or S.down or S.gold or S.walk.w > 0.05 or S.air or S.t - S.usedT < 2 then I.at = S.t + rand(CONFIG.IDLE_EVERY[1], CONFIG.IDLE_EVERY[2]); I.kind = 0; return end
        if I.kind == 0 then
            if S.t < I.at then return end
            I.kind = (math.random() < 0.5) and 1 or 2
            I.t0, I.len = S.t, rand(2.2, 3.8)
        end
        local q = S.t - I.t0
        if q > I.len then I.kind = 0; I.at = S.t + rand(CONFIG.IDLE_EVERY[1], CONFIG.IDLE_EVERY[2]); return end
        local k = easeIO(min(q / 0.5, (I.len - q) / 0.5))
        if I.kind == 1 then
            T.arm, T.fore, T.aim, T.deep = lerp(T.arm, 14, k), lerp(T.fore, 104, k), lerp(T.aim, 165 + 30 * sin(q * 2.4), k), 3 * k
            T.look = lerp(T.look, 0.85, k)
            T.nod = -12 * k
        else
            T.farm, T.ffore, T.deep = lerp(T.farm, -36, k), lerp(T.ffore, 62, k), 4 * k
            T.nod = 8 * k * sin(q * 1.7)
        end
    end
    -- BEING HURT: he bends back and holds his face for a moment, then he is himself again. In the middle of an attack only his body jerks
    S.painIn = false                                    -- (it hit him in the middle of an attack)
    function K.flinch(x)                                -- x = where the hit came from (nil: he looks where the nearest living is)
        -- (many bullets at once are one hit; under constant fire he is himself again between two of them)
        if S.t - S.painT < CONFIG.HURT_TIME + (S.act and 0 or CONFIG.HURT_AGAIN) then return end
        if not x then local R = K.findTarget(30, true); x = R and R.x end
        S.painT, S.painIn = S.t, S.act ~= nil
        S.painSide = (x and (x - S.A.x) * S.face < -0.2) and -1 or 1
    end
    function K.hurtPose()
        local q = S.t - S.painT
        if q < 0 or q >= CONFIG.HURT_TIME or S.down or S.hidden then return end
        local k = 1 - easeIO(clamp(q / CONFIG.HURT_TIME, 0, 1))
        if S.act then
            T.lean, T.quick = T.lean - 11 * k * S.painSide, max(T.quick or 1, 4)         -- (hit from behind it throws him forward)
            return
        end
        if S.air then T.lean, T.quick = T.lean - 18 * k * S.painSide, 6; return end
        T.quick = 9
        if q > CONFIG.HURT_TIME * 0.7 then return end   -- (the rest of the time he goes back to what he did)
        K.pose(POSE.hurt)
        if S.painSide < 0 then T.lean, T.look = 16, 0.2 end
    end
    -- the way from one angle to another: the short one round (over the front if both are nearly as long)
    local function near(a, b, over_)
        local d = (a - b + over_) % 360 - over_         -- (-over_ .. 360 - over_)
        return b + d
    end
    -- THE SHARP CORNER of a bent knee or elbow: the outer edges of both pieces run on until they meet. (x, y) = the joint, a1, a2 = the angles of the upper and the lower piece (radians),
    -- side = 1: the outside is in front (knee), -1: behind (elbow). Gives the tip, the angle of the small piece of cloth, and how wide and high it has to be
    local BENT = CONFIG.BENT * D2R
    local function corner(Q, s, x, y, a1, a2, side)
        local b = (a1 - a2) * side
        if b < BENT then Q.on = false; return end
        local h1, h2 = s.edge[1], s.edge[2]
        local n1x, n1y, n2x, n2y = side * cos(a1), side * sin(a1), side * cos(a2), side * sin(a2)
        local t1x, t1y = sin(a1), -cos(a1)
        local k = (h2 - h1 * cos(b)) / sin(b)
        local mx, my = h1 * n1x + k * t1x, h1 * n1y + k * t1y
        local q = min(1, s.most / max(0.01, sqrt(mx * mx + my * my)))
        mx, my = mx * q, my * q
        local ux, uy = -t1x, -t1y
        if k > 0.2 then ux, uy = h1 * n1x - mx, h1 * n1y - my end
        local vx, vy = h2 * n2x - mx, h2 * n2y - my
        local d = max(1e-6, sqrt(ux * ux + uy * uy)); ux, uy = ux / d, uy / d
        d = max(1e-6, sqrt(vx * vx + vy * vy)); vx, vy = vx / d, vy / d
        local ax, ay = ux + vx, uy + vy
        d = max(1e-6, sqrt(ax * ax + ay * ay)); ax, ay = ax / d, ay / d
        local c = max(0.05, ux * ax + uy * ay)
        local high = min(1 - (mx * ax + my * ay), 16 * c)
        if high < 1 then Q.on = false; return end
        Q.on, Q.x, Q.y, Q.a = true, x + mx, y + my, atan2(ax, -ay) / D2R
        Q.kx, Q.ky = 2 * high * sqrt(max(0, 1 - c * c)) / c / s.tri[1], high / s.tri[2]
    end
    J.knee, J.knee_far, J.elbow, J.elbow_far = { on = false }, { on = false }, { on = false }, { on = false }
    -- one leg: from its root at (rx, ry) to the ankle at (ax, ay), the knee in front. Nearly stretched it is exactly the straight leg of your picture
    local L1, L2 = { a = 0, b = 0, kx = 0, ky = 0, x = 0, y = 0 }, { a = 0, b = 0, kx = 0, ky = 0, x = 0, y = 0 }
    local function leg(L, rx, ry, ax, ay)
        local dx, dy = ax - rx, ay - ry
        local D = max(sqrt(dx * dx + dy * dy), abs(THIGH - SHIN) + 6)
        local q = atan2(dx, -dy)
        if D > WHOLE - 3 then D = min(WHOLE, WHOLE - 3 + (D - WHOLE + 3) * 2) end
        L.x, L.y = rx + D * sin(q), ry - D * cos(q)
        if D >= WHOLE - 0.01 then
            L.a = q / D2R - LEG0; L.b = L.a
            local a = L.a * D2R
            local c, s, k = cos(a), sin(a), RS.leg
            local x, y = RS.knee[1] - k[1], RS.knee[2] - k[2]
            L.kx, L.ky = rx + x * c - y * s, ry + x * s + y * c
            return
        end
        local a = q + math.acos(clamp((THIGH * THIGH + D * D - SHIN * SHIN) / (2 * THIGH * D), -1, 1))
        L.kx, L.ky = rx + THIGH * sin(a), ry - THIGH * cos(a)
        L.a, L.b = a / D2R - THIGH0, atan2(L.x - L.kx, L.ky - L.y) / D2R - SHIN0
    end
    J.L1, J.L2 = L1, L2
    -- one arm from the shoulder: a = the upper arm, f = the forearm against it, h = the hand against that; cr = the chest's angle (radians), deep = so much further away its shoulder is.
    -- A FREE SHOULDER: it slides on his chest, forward when he reaches out, back when he swings back, up when he lifts the arm. While the arm hangs nothing moves
    local A1, A2 = {}, {}
    J.A1, J.A2 = A1, A2
    local function rv(p, q) return { q[1] - p[1], q[2] - p[2] } end
    local TOSH, TOEL, TOWR, TOGR = rv(RS.chest, RS.shoulder), rv(RS.shoulder, RS.elbow), rv(RS.elbow, RS.wrist), rv(RS.wrist, RS.grip)
    local function armAt(Q, a, f, h, cr, deep)
        local rel = a * D2R - cr
        local s = sin(rel)
        local ox = TOSH[1] + s * ((s > 0) and CONFIG.SHOULDER[1] or CONFIG.SHOULDER[2]) + deep
        local oy = TOSH[2] + CONFIG.SHOULDER[3] * (1 - cos(rel)) * ((s > 0) and 0.5 or 0.25)
        local c, n = cos(cr), sin(cr)
        Q.sx, Q.sy, Q.a = J.cx + ox * c - oy * n, J.cy + ox * n + oy * c, a
        c, n = cos(a * D2R), sin(a * D2R)
        Q.ex, Q.ey, Q.f = Q.sx + TOEL[1] * c - TOEL[2] * n, Q.sy + TOEL[1] * n + TOEL[2] * c, a + f
        c, n = cos(Q.f * D2R), sin(Q.f * D2R)
        Q.wx, Q.wy, Q.h = Q.ex + TOWR[1] * c - TOWR[2] * n, Q.ey + TOWR[1] * n + TOWR[2] * c, a + f + h
        c, n = cos(Q.h * D2R), sin(Q.h * D2R)
        Q.gx, Q.gy = Q.wx + TOGR[1] * c - TOGR[2] * n, Q.wy + TOGR[1] * n + TOGR[2] * c
    end
    -- FROM THE WANTED POSE TO THE JOINTS
    local SHN, SEL = SHAPE.knee, SHAPE.elbow
    function K.solve()
        local dt, W = S.dt, S.walk
        local quick = (T.quick or 1) * S.F.pace
        if P.arm then
            P.arm, P.farm, P.aim = near(P.arm, T.arm, 150), near(P.farm, T.farm, 150), near(P.aim, T.aim, 180)
        end
        for i = 1, 19 do
            local n = CHAN[i]
            local a, b = P[n], T[n]
            if a == nil or not fin(a) then P[n] = b
            else P[n] = a + (b - a) * perTick(min(0.95, RATE[n] * quick), dt) end
        end
        P.nod = (P.nod or 0) + ((T.nod or 0) - (P.nod or 0)) * perTick(0.16, dt)
        T.nod = 0
        if T.snap then for i = 1, 18 do local n = CHAN[i]; P[n] = T[n] end end
        -- the feet: in their step, or where the pose wants them
        local r, w, st = W.q or 0, W.w, P.st
        local stance, lift = lerp(CONFIG.STANCE[1], CONFIG.STANCE[2], r), lerp(CONFIG.STEP_LIFT[1], CONFIG.STEP_LIFT[2], r)
        local len = W.len or CONFIG.STRIDE[1]
        for n = 1, 2 do
            local x, y, pitch = ANKLE[1], ANKLE[2], 0
            if w > 0.01 then
                local gx, gy, gp = footAt(frac(W.ph + (n - 1) * 0.5), stance, len, lift, r)
                x, y, pitch = lerp(x, gx + ANKLE[1], w), lerp(y, gy, w), gp * w
            end
            if st > 0.01 then
                local sx, sy, sp = P[n == 1 and "f1x" or "f2x"], P[n == 1 and "f1y" or "f2y"], P[n == 1 and "f1p" or "f2p"]
                local a = sp * D2R
                local c, s = cos(a), sin(a)
                local ay = 1 - min(TOE[1] * s + TOE[2] * c, HEEL[1] * s + HEEL[2] * c) + sy
                x, y, pitch = lerp(x, ANKLE[1] + sx, st), lerp(y, ay, st), lerp(pitch, sp, st)
            end
            if n == 1 then J.ax1, J.ay1, J.fp1 = x, y, pitch else J.ax2, J.ay2, J.fp2 = x, y, pitch end
        end
        -- the hips: he is highest over the standing leg, and never higher than both legs reach
        local lean = P.lean
        local wr = -lean * 0.62 * D2R
        local lx, ly = -RS.leg[2] * sin(wr), RS.leg[2] * cos(wr)                       -- (where his legs hang, from the hips)
        local hx = P.hx
        local hy = HIPY - P.drop + lerp(CONFIG.BOB[1], CONFIG.BOB[2], r) * (cos(4 * pi * (W.ph - stance * 0.5)) - 1) * w * (1 - st)
        if not S.air then
            for n = 1, 2 do
                local dx = (n == 1 and J.ax1 or J.ax2) - hx - lx
                local most = (n == 1 and J.ay1 or J.ay2) + sqrt(max(400, WHOLE * WHOLE - dx * dx)) - ly
                if hy > most + 1.2 then hy = most + 1.2 end                             -- (a foot may lift its heel by a pixel for that)
            end
        end
        J.hx, J.hy, J.wr = hx, hy, wr / D2R
        J.rx, J.ry = hx + lx, hy + ly
        leg(L1, J.rx, J.ry, J.ax1, J.ay1)
        leg(L2, J.rx, J.ry, J.ax2, J.ay2)
        J.ax1, J.ay1, J.ax2, J.ay2 = L1.x, L1.y, L2.x, L2.y
        corner(J.knee, SHN, L1.kx, L1.ky, L1.a * D2R, L1.b * D2R, 1)
        corner(J.knee_far, SHN, L2.kx, L2.ky, L2.a * D2R, L2.b * D2R, 1)
        -- the trunk leans in three pieces: hips, waist, chest
        local br, cr = -lean * 0.84 * D2R, -lean * D2R
        local c, s, y = cos(wr), sin(wr), RS.belly[2]
        J.bx, J.by, J.br = hx - y * s, hy + y * c, br / D2R
        c, s, y = cos(br), sin(br), RS.chest[2] - RS.belly[2]
        J.cx, J.cy, J.cr = J.bx - y * s, J.by + y * c, -lean
        c, s, y = cos(cr), sin(cr), RS.neck[2] - RS.chest[2]
        J.nx, J.ny = J.cx - y * s, J.cy + y * c
        J.headA = -lean + P.look * lean + P.nod         -- (he keeps looking ahead)
        armAt(A1, P.arm, P.fore, P.hand, cr, 0)
        armAt(A2, P.farm, P.ffore, P.fhand, cr, P.deep)
        J.sx, J.sy, J.gx, J.gy = A1.sx, A1.sy, A1.gx, A1.gy
        corner(J.elbow, SEL, A1.ex, A1.ey, A1.a * D2R, A1.f * D2R, -1)
        corner(J.elbow_far, SEL, A2.ex, A2.ey, A2.a * D2R, A2.f * D2R, -1)
        -- the handle in his hand, and the way his weapon points
        local a = P.aim * D2R
        J.dx, J.dy = sin(a), -cos(a)
        J.ox, J.oy = J.gx + J.dx * SHAPE.open, J.gy + J.dy * SHAPE.open
    end
    -- HE FALLS: everything of him, just as he is there, is turned about the tips of his toes. S.fell = { a = how far (degrees: 0 = upright,
    -- 90 = flat on his face), c, s = its cosine and sine, px = where his toes are, dx = how far they have slipped, dy = how much higher he lies }
    function K.fallen(x, y)
        local F = S.fell
        x = x - F.px
        return F.px + F.dx + x * F.c + y * F.s, F.dy - x * F.s + y * F.c
    end
    -- a point of his body in the world
    function K.W(x, y) return S.A.x + (S.fs < 0 and -1 or 1) * x * PXM, S.A.y + S.up + y * PXM end
    -- a point of his weapon in the world: u = how far out of the handle (0 = its opening, 1 = the tip of the weapon n)
    function K.onWeapon(n, u)
        local L = WEAPON[n] and WEAPON[n].reach * u * S.wp.lx or 0
        return K.W((J.ox or 0) + (J.dx or 0) * L, (J.oy or 0) + (J.dy or 0) * L)
    end
end

---------------------------------------------------------------------
-- 9. TURNING ROUND: for a moment he is drawn narrower and narrower, then the other way round
---------------------------------------------------------------------
function K.turnStep()
    local want = S.face
    if S.spin then
        -- HE SPINS: once all the way round, the same way a card turns; at its end he looks where he looked before
        local q = (S.t - S.spin.t0) / S.spin.T
        if q >= 1 then S.spin = nil; S.fs = want
        else
            local c = cos(2 * pi * lerp(q, 1 - (1 - q) ^ 2, 0.5) * (S.spin.n or 1))
            S.fs = ((c < 0) and min(c, -0.14) or max(c, 0.14)) * want
        end
        return
    end
    if S.fs ~= want then
        local f = S.fs + want * 2 * S.dt / CONFIG.TURN_TIME
        if abs(f) < 0.08 then f = 0.08 * want end           -- (never thinner than this, and straight on to the other side: with very short steps he would be stuck halfway otherwise)
        S.fs = clamp(f, -1, 1)
    end
end
-- (at once, in the middle of a dash)
function K.turnNow(face) face = face or S.face or 1; S.spin = nil; S.face, S.fs = face, face end

---------------------------------------------------------------------
-- 10. DRAWING HIM: each picture is put with its joint on the joint of the skeleton and turned to its angle. The handle lies in his hand, the liquid weapon comes out of it
---------------------------------------------------------------------
do
    local PIECE = {}                                    -- name -> { c = its hidden object, ox, oy = its joint from the middle of its picture }
    for i = 1, seqLen(CONFIG.PIECES) do
        local d = CONFIG.PIECES[i]
        local s = SHAPE[d[2]]
        PIECE[d[1]] = { ox = s.at[1] - s.w / 2, oy = s.h / 2 - s.at[2] }
    end
    local WP = {}                                       -- the pictures of his weapons: WP[number][moment]
    for n = 1, 9 do WP[n] = {} end
    -- the hidden objects for his body and his weapons are his for good
    function K.bindPictures()
        if S.bound then return end
        local all = true
        for n, Q in pairs(PIECE) do
            if not Q.c then Q.c = take(n); if Q.c then Q.c.sx = nil else all = false end end
        end
        for n = 1, 9 do
            for i = 1, seqLen(WEAPON[n]) do
                if not WP[n][i] then
                    local c = take("w" .. n .. ("abcde"):sub(i, i))
                    if c then WP[n][i] = c; c.sx = nil else all = false end
                end
            end
        end
        S.bound = all
    end
    -- a picture with its middle at (x, y) of his body, turned by rot. along: it is a long thing that lies along its picture (a weapon)
    local function lay(c, x, y, rot, wide, long, along)
        if S.fell then x, y = K.fallen(x, y); rot = rot - S.fell.a end
        local fs, f = S.fs, (S.fs < 0) and -1 or 1
        if fs * fs < 0.99 then
            -- (he turns round like a card: everything gets narrower from left to right, however the picture itself is turned)
            local a, s = rot * D2R, abs(fs)
            local co, si = cos(a), sin(a)
            if along then
                local d = max(0.05, sqrt(s * s * co * co + si * si))
                rot, wide, long = atan2(si, s * co) / D2R, wide * d, long * s / d
            else
                local d = max(0.05, sqrt(s * s * si * si + co * co))
                rot, wide, long = atan2(s * si, co) / D2R, wide * s / d, long * d
            end
        end
        sprScale(c, wide * f, long)
        sprMove(c, S.A.x + x * PXM * fs, S.A.y + S.up + y * PXM, rot * f)
        sprShow(c)
    end
    -- the piece with its joint at (x, y); m = -1: the picture is mirrored; kx, ky: so much wider and higher
    local function put(name, x, y, rot, m, kx, ky)
        local Q = PIECE[name]
        if not Q.c then return end
        m, kx, ky = m or 1, kx or 1, ky or 1
        local a = rot * D2R
        local co, si, ox, oy = cos(a), sin(a), Q.ox * m * kx, Q.oy * ky
        lay(Q.c, x - (ox * co - oy * si), y - (ox * si + oy * co), rot, SC * m * kx, SC * ky)
    end
    local function putOff(name) local c = PIECE[name].c; if c then sprHide(c) end end
    local function putCorner(name) local Q = J[name]; if Q.on then put(name, Q.x, Q.y, Q.a, 1, Q.kx, Q.ky) else putOff(name) end end
    -- the drawing order: second = the other one of its two (behind his head / in front of his chest)
    local function order(c, second)
        if c and c.lowO and (c.low or false) ~= (second or false) then
            c.low = second or false
            call(c.e, "setSortingLayer", "Default", second and c.lowO or c.ord)
        end
    end
    -- HIS WEAPON. n = which one, st = 1..4 the moment in which it takes its shape (4 = finished, 5 = the whip stretched out), al = how much of it can be seen
    -- lx, ly = how far it is drawn out just now along itself and across (1 = just as it is drawn)
    S.wp = { n = 0, st = 0, al = 1, lx = 1, ly = 1, ax = 0, ay = 0, t0 = -9 }
    -- STRETCHED BY ITS SPEED: it is liquid. While it moves it is drawn out the way it goes; as soon as he lets it go it springs back, swings a little past its size and stands still in its own shape.
    -- ax, ay = by how much (0.4 = 40 % longer, -0.2 = 20 % shorter). hold = true: it stays like that until the next call
    function K.stretch(ax, ay, hold)
        local Q = S.wp
        Q.ax, Q.ay, Q.t0 = ax * CONFIG.STRETCH, ay * CONFIG.STRETCH, hold and 1e9 or S.t
    end
    local function stretchStep()
        local Q = S.wp
        if Q.ax == 0 and Q.ay == 0 then Q.lx, Q.ly = 1, 1; return end
        local age = S.t - Q.t0
        local k = 1
        if age > 0 then
            k = math.exp(-age * 13) * cos(age * 42)
            if age > 0.40 then Q.ax, Q.ay, k = 0, 0, 0 end
        end
        Q.lx, Q.ly = 1 + Q.ax * k, 1 + Q.ay * k
    end
    local shown = { n = 0, st = 0 }
    local function drawWeapon()
        local Q = S.wp
        if shown.n ~= Q.n or shown.st ~= Q.st then
            local c = shown.st > 0 and WP[shown.n][shown.st]
            if c then sprHide(c) end
            shown.n, shown.st = Q.n, Q.st
        end
        if Q.st < 1 or Q.n < 1 then return end
        local c, D = WP[Q.n][Q.st], WEAPON[Q.n][Q.st]
        if not c then return end
        order(c, T.low)
        -- (its sharp side is on the lower side of its picture; turned over it is on the other one)
        local up = T.turn and -1 or 1
        stretchStep()
        local mx, my = (D[3] + D[1] / 2) * Q.lx, (D[4] + D[2] / 2) * up * Q.ly
        local k = PXM / TEXEL
        local x, y, rot = J.ox + J.dx * mx + J.dy * my, J.oy + J.dy * mx - J.dx * my, P.aim - 90
        if up < 0 then lay(c, x, y, rot + 180, -k * Q.lx, k * Q.ly, true) else lay(c, x, y, rot, k * Q.lx, k * Q.ly, true) end
        local G = S.gold and CONFIG.WEAPON_BLUE
        if G then sprColor(c, G[1], G[2], G[3], Q.al) else sprAlpha(c, Q.al) end
    end
    local ALL = { "knee", "knee_far", "elbow", "elbow_far" }
    function K.drawBody()
        if S.hidden then
            if not S.isHidden then
                for _, Q in pairs(PIECE) do if Q.c then sprHide(Q.c) end end
                local c = shown.st > 0 and WP[shown.n][shown.st]
                if c then sprHide(c) end
                shown.st = 0
                S.isHidden = true
            end
            return
        end
        S.isHidden = false
        put("thigh_far", J.rx, J.ry, J.L2.a); put("shin_far", J.L2.kx, J.L2.ky, J.L2.b); put("foot_far", J.L2.x, J.L2.y, J.fp2)
        put("thigh", J.rx, J.ry, J.L1.a); put("shin", J.L1.kx, J.L1.ky, J.L1.b); put("foot", J.L1.x, J.L1.y, J.fp1)
        put("waist", J.hx, J.hy, J.wr); put("belly", J.bx, J.by, J.br); put("chest", J.cx, J.cy, J.cr)
        -- (behind: he looks back over his shoulder, the same head turned round on his neck)
        put("head", J.nx, J.ny, T.behind and -J.headA or J.headA, T.behind and -1 or 1)
        local A, B, over_ = J.A1, J.A2, T.over or false
        put("arm_far", B.sx, B.sy, B.a); put("fore_far", B.ex, B.ey, B.f); put("hand_far", B.wx, B.wy, B.h)
        order(PIECE.fore_far.c, over_); order(PIECE.hand_far.c, over_); order(PIECE.elbow_far.c, over_)
        put("arm", A.sx, A.sy, A.a); put("fore", A.ex, A.ey, A.f); put("hand", A.wx, A.wy, A.h)
        for i = 1, 4 do putCorner(ALL[i]) end
        put("handle", J.gx, J.gy, P.aim - 180, T.turn and -1 or 1)
        drawWeapon()
    end
    -- red for a moment when he was hurt; thin air while he shoots through somebody
    S.tint = { k = -1 }
    function K.tintStep()
        local N = S.tint
        if S.hidden then N.k = -1; return end
        local k = clamp(1 - (S.t - S.hurtT) / CONFIG.HURT_FLASH, 0, 1)
        k = floor(k * 3 + 0.99) / 3
        local al = floor(clamp(S.body or 1, 0, 1) * 8 + 0.5) / 8
        local sh = floor(clamp(S.shade or 1, 0, 1) * 6 + 0.5) / 6       -- (in the dark before the last cut only his outline is left)
        if k == N.k and al == N.al and sh == N.sh then return end
        N.k, N.al, N.sh = k, al, sh
        local R = CONFIG.HURT_RED
        local r, g, b = lerp(1, R[1], k) * sh, lerp(1, R[2], k) * sh, lerp(1, R[3], k) * sh
        for _, Q in pairs(PIECE) do if Q.c then sprColor(Q.c, r, g, b, al) end end
    end
end
