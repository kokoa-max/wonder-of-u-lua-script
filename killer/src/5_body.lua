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
    local CHAN = { "drop", "lean", "look", "arm", "fore", "hand", "farm", "ffore", "fhand", "aim", "f1x", "f1y", "f1p", "f2x", "f2y", "f2p", "fshort", "nshort", "st", "deep", "hx" }
    local POSED = 18                                    -- (the first 18 stand in the poses of 2_shapes.lua)
    local RATE = { drop = 0.26, lean = 0.24, look = 0.22, arm = 0.28, fore = 0.28, hand = 0.28, farm = 0.28, ffore = 0.28, fhand = 0.28, aim = 0.28,
                   f1x = 0.32, f1y = 0.32, f1p = 0.32, f2x = 0.32, f2y = 0.32, f2p = 0.32, fshort = 0.28, nshort = 0.28, st = 0.30, deep = 0.30, hx = 0.25 }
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
        T.over, T.behind, T.low, T.turn, T.away, T.open, T.pocket = D.over, D.behind, D.low, D.turn, D.away, D.open, D.pocket
    end
    -- a moment of a swing: q = 0 (pose A) .. 1 (pose B). body: his body is so much earlier or later than his arm (his hips lead, the weapon follows)
    function K.between(A, B, q, body)
        body = body or q
        for i = 1, POSED do local n = CHAN[i]; T[n] = lerp(A[n], B[n], (i <= 3 or (i >= 11 and i <= 16)) and body or q) end
        T.st, T.deep = 1, 5
        local D = (q < 0.5) and A or B
        T.over, T.behind, T.low, T.turn, T.away, T.open, T.pocket = D.over, D.behind, D.low, D.turn, D.away, D.open, D.pocket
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
        local r = CONFIG.RUN_FRAME and easeIO(av / CONFIG.RUN_FROM) or easeIO((av - CONFIG.RUN_BLEND[1]) / (CONFIG.RUN_BLEND[2] - CONFIG.RUN_BLEND[1]))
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
        T.f1x, T.f1y, T.f1p, T.f2x, T.f2y, T.f2p, T.fshort, T.nshort = 0, 0, 0, 0, 0, 0, 0, 0
        T.over, T.behind, T.low, T.turn, T.away, T.open, T.pocket, T.reach = nil, nil, nil, nil, nil, nil, nil, nil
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
        -- (he throws himself into the pose of your picture: far forward, a hand over his face)
        if CONFIG.RUN_FRAME and not S.air and r * w > 0.03 then
            local k = easeIO(min(1, r * w * 1.5))
            K.pose(POSE.run, k)
            if k < 0.9 or S.out then T.pocket = nil end
        end
    end
    -- HOW HE STANDS AROUND: one hand goes into his trouser pocket, the other one lies on his chest. Now and then he lowers or lifts his head a little
    S.idle = { k = 0, still = 0, at = 6, t0 = -99, len = 1, nod = 0 }
    function K.idlePose()
        local I = S.idle
        local calm = CONFIG.IDLE_POSE and not (S.act or S.down or S.air or S.hidden or S.rush or S.out) and S.reach == 0 and S.walk.w < 0.25 and abs(S.wantVx or 0) < 0.1 and S.t - S.painT > CONFIG.HURT_TIME
        I.still = calm and I.still + S.dt or 0
        -- (calmly there, and out again at once when something happens)
        I.k = clamp(I.k + ((I.still > CONFIG.IDLE_AFTER) and S.dt / 0.45 or calm and 0 or -S.dt / 0.13), 0, 1)
        if I.k <= 0 or S.act or S.down then return end
        local breath = T.lean
        K.pose(POSE.idle, easeIO(I.k))
        T.lean = T.lean + breath * easeIO(I.k)
        T.fshort = min(0.84, T.fshort + 0.55 * sin(easeIO(I.k) * pi))       -- (the hand comes up close in front of his chest, not in a wide circle)
        T.pocket, T.over, T.open = I.k > 0.92, I.k > 0.45, I.k > 0.30 and POSE.idle.open or nil      -- (his hand is behind the cloth only when it has got there)
        if S.t > I.at then I.t0, I.len, I.nod = S.t, rand(2.4, 4.2), rand(-6, 9); I.at = S.t + I.len + rand(CONFIG.IDLE_EVERY[1], CONFIG.IDLE_EVERY[2]) end
        local q = (S.t - I.t0) / I.len
        if q < 1 then T.nod = -I.nod * easeIO(min(q, 1 - q) * 4) * I.k end
    end
    -- THE GOLDEN HANDLE. It sits in his breast pocket, and that is where it is while he stands, walks, runs and is hurt. For an attack his hand goes there and pulls it out; when he is done he
    -- puts it back. Only his near arm does that, whatever the rest of him does meanwhile (he can walk).
    -- S.out = it is in his hand. S.reach = 1: he is taking it out, -1: he is putting it back, 0: neither
    S.out, S.reach = false, 0
    local NEAR = { "arm", "fore", "hand", "nshort", "aim" }
    local Rc = { t0 = 0, wait = 0, done = false, arm = 0, fore = 0, hand = 0, nshort = 0, aim = 0 }        -- (where his arm was when he began)
    local function near(a, b, over_) return b + (a - b + over_) % 360 - over_ end                         -- (the way from one angle to another: over the front if both ways are nearly as long)
    local function begin(way)
        S.reach, Rc.t0, Rc.done = way, S.t, false
        for i = 1, 5 do local n = NEAR[i]; Rc[n] = P[n] or T[n] or 0 end
        Rc.arm, Rc.aim = near(Rc.arm, POSE.take.arm, 150), near(Rc.aim, POSE.pull.aim, 180)
        playCues(CONFIG.CUE_REACH)
    end
    -- he needs it: gives how long it takes until he has it in his hand (0: he still has it)
    function K.takeOut()
        if S.out then S.reach = 0; return 0 end             -- (he was just about to put it away: it simply stays in his hand)
        if S.reach ~= 1 then begin(1) end
        return max(0, CONFIG.TAKE_TIME[1] + CONFIG.TAKE_TIME[2] - (S.t - Rc.t0))
    end
    -- after the pose of his action: his near arm on its way to the pocket or away from it
    function K.pocketStep()
        if S.down then S.reach = 0; return end
        if S.hidden or S.rush then                          -- (he shoots off: there is no time for that)
            if S.reach == 1 then S.out = true end
            S.reach, Rc.wait = 0, S.t
            return
        end
        if S.reach == 0 then
            if not S.out or S.act or S.answerAt or S.next then Rc.wait = S.t; return end
            if S.t - Rc.wait < CONFIG.PUT_AFTER then return end
            begin(-1)
        elseif S.reach < 0 and S.act then S.reach = 0; return end
        if not S.act and S.t - S.painT < CONFIG.HURT_TIME then Rc.t0 = Rc.t0 + S.dt; return end                -- (just now he holds his face)
        local L = (S.reach > 0) and CONFIG.TAKE_TIME or CONFIG.PUT_TIME
        local t1, t2 = max(0.01, L[1]), max(0.01, L[2])
        local q = S.t - Rc.t0
        if q < t1 then
            -- to the pocket: with an empty hand, or with the handle in it
            local k, D = easeIO(q / t1), (S.reach > 0) and POSE.take or POSE.pull
            for i = 1, 5 do local n = NEAR[i]; T[n] = lerp(Rc[n], D[n] or 0, k) end
            T.nshort = min(0.6, T.nshort + 0.36 * sin(k * pi))        -- (close to his chest, not in a wide circle in front of him)
            T.reach = k > 0.55
            T.nod = (T.nod or 0) - 9 * k                    -- (he looks down at it)
        else
            if not Rc.done then
                Rc.done, S.out = true, S.reach > 0
                playCues(S.out and CONFIG.CUE_TAKE or CONFIG.CUE_PUT)
            end
            local k, D = easeIO((q - t1) / t2), S.out and POSE.pull or POSE.take
            for i = 1, 5 do local n = NEAR[i]; T[n] = lerp(D[n] or 0, T[n] or 0, k) end
            T.nshort = min(0.6, T.nshort + 0.30 * sin(k * pi))
            T.reach = k < 0.35
            T.nod = (T.nod or 0) - 9 * (1 - k)
            if q >= t1 + t2 then
                S.reach, Rc.wait = 0, S.t
                if S.out and J.ox then local x, y = K.W(J.ox, J.oy); K.star(x, y, 0.12, 0.14) end          -- (the gold glints)
            end
        end
        for i = 1, 5 do local n = NEAR[i]; P[n] = T[n] end  -- (exactly so, not a moment late)
        T.pocket = nil
    end
    -- BEING HURT: one still picture. He leans back with a hand over his face, one knee drawn up, and the liquid runs out of his breast pocket and winds round him (K.painAt); then he is himself
    -- again. In the middle of an attack or in the air only his body jerks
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
        K.pose(POSE.hurt)
        T.snap = true
        if q < 0.11 then T.hx = ((S.pic % 4 < 2) and 2.4 or -2.4) * (1 - q / 0.11) end                -- (the blow goes through him)
        if S.painInk ~= S.painT then S.painInk = S.painT; K.painAt(CONFIG.HURT_TIME, 0.26) end
    end
    -- WALKING AND RUNNING HE IS ONE STILL PICTURE, the pose of yours, that gives a little: with every push his front goes ahead and his rear comes after it (two springs). Forwards and backwards
    -- only. Walking is the same, only slower and softer
    local F = { on = false, a = 0, va = 0, b = 0, vb = 0, v = 0, f = 1, k = 1, high = 1, x = 0, next = 0, late = false, hard = 1, air = 0 }
    local REAR, FRONT = SHAPE.run.at[1] * PXM, (SHAPE.run.w - SHAPE.run.at[1]) * PXM         -- so far it reaches behind his hips and before them (metres)
    local W1, Z1, W2, Z2 = 25, 0.42, 17, 0.36               -- the two springs: how quick, how soon they are still
    local function push(f, hard, v)
        local run = clamp((v - CONFIG.WALK_SPEED) / max(0.1, CONFIG.RUN_SPEED - CONFIG.WALK_SPEED), 0, 1)
        hard = hard * lerp(CONFIG.RUN_HARD[1], CONFIG.RUN_HARD[2], run)
        F.va, F.vb = F.va + f * 8.5 * hard, F.vb - f * 4.2 * hard
        F.late, F.hard, F.next = S.t + 0.10, hard, S.t + lerp(CONFIG.RUN_PUSH[1], CONFIG.RUN_PUSH[2], run)
        K.heelAt(f, hard, run)
    end
    function K.runStep()
        local dt, v, want, f = S.dt, S.vx or 0, S.wantVx or 0, S.face
        F.air = S.air and F.air + dt or 0
        -- is he the picture just now? Not while he does something else, is hurt, jumps or falls; and before he is it for the first time he has to lean into it
        local on = CONFIG.RUN_FRAME and not (S.act or S.down or S.hidden or S.rush or S.spin or S.out) and S.reach == 0 and (S.body or 1) > 0.99 and S.t - S.painT >= CONFIG.HURT_TIME and F.air < 0.14
        if on then
            local fast, wants = abs(v) > CONFIG.RUN_FROM, abs(want) > CONFIG.RUN_FROM
            if F.on then on = fast or wants else on = fast and wants and v * want > 0 and not S.air and (P.lean or 0) > 0.55 * POSE.run.lean end
        end
        if not on then
            F.on, F.a, F.va, F.b, F.vb, F.v, F.late, F.k = false, 0, 0, 0, 0, v, false, 1
            S.runF = nil
            return
        end
        K.pose(POSE.run)
        T.snap = true
        if f ~= F.f then F.f = f; F.a, F.va, F.b, F.vb = F.b, F.vb, F.a, F.va end           -- (he turned round: his front is his rear now)
        if not F.on then F.on, F.v = true, v; push(f, 1.3, abs(v)) end
        -- the two weights: what is behind lags when he gets quicker, and runs on when he gets slower
        local dv = clamp(v - F.v, -4, 4); F.v = v
        if dv * f > 0 then F.vb = F.vb - 0.50 * dv else F.vb, F.va = F.vb - 0.55 * dv, F.va - 0.10 * dv end
        if F.late and S.t >= F.late then F.late = false; F.vb = F.vb + f * 6.6 * F.hard end
        if S.t >= F.next and abs(v) > CONFIG.RUN_FROM and v * f > 0 then push(f, rand(0.9, 1.15), abs(v)) end
        local n = dt > 0.02 and math.ceil(dt / 0.02) or 1
        local s = dt / n
        for _ = 1, n do
            F.va = F.va - (W1 * W1 * F.a + 2 * Z1 * W1 * F.va) * s; F.a = F.a + F.va * s
            F.vb = F.vb - (W2 * W2 * F.b + 2 * Z2 * W2 * F.vb) * s; F.b = F.b + F.vb * s
        end
        -- (he is drawn out much more than he is pushed together: short at the same height he would only look thin)
        local G = CONFIG.RUN_STRETCH
        local k = 1 + G * f * (F.a - F.b) / (REAR + FRONT)
        local most = CONFIG.RUN_MOST
        k = (k > 1) and min(k, 1 + most) or max(1 - 0.5 * most, 1 - 0.40 * (1 - k))
        F.k, F.high = k, k ^ -CONFIG.RUN_SQUASH
        F.x = (G * F.b * f + REAR * (k - 1)) / PXM              -- (the point on the floor under his hips, in his pixels ahead of him)
        S.runF = F
    end
    -- THE SHARP CORNER of a bent knee or elbow: the outer edges of both pieces run on until they meet. (x, y) = the joint, a1, a2 = the angles of the upper and the lower piece (radians),
    -- side = 1: the outside is in front (knee), -1: behind (elbow). Gives the tip, the angle of the small piece of cloth, and how wide and high it has to be
    local BENT = CONFIG.BENT * D2R
    local function corner(Q, s, x, y, a1, a2, side)
        local b = (a1 - a2) * side
        if b < 0 then side, b = -side, -b elseif b > pi then side, b = -side, 2 * pi - b end       -- (bent the other way, or so far that the outside is on the other side now)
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
    local function armAt(Q, a, f, h, cr, deep, short)
        local rel = a * D2R - cr
        local s = sin(rel)
        local ox = TOSH[1] + s * ((s > 0) and CONFIG.SHOULDER[1] or CONFIG.SHOULDER[2]) + deep
        local oy = TOSH[2] + CONFIG.SHOULDER[3] * (1 - cos(rel)) * ((s > 0) and 0.5 or 0.25)
        local c, n = cos(cr), sin(cr)
        Q.sx, Q.sy, Q.a = J.cx + ox * c - oy * n, J.cy + ox * n + oy * c, a
        c, n = cos(a * D2R), sin(a * D2R)
        Q.ex, Q.ey, Q.f = Q.sx + TOEL[1] * c - TOEL[2] * n, Q.sy + TOEL[1] * n + TOEL[2] * c, a + f
        c, n = cos(Q.f * D2R), sin(Q.f * D2R)
        local tx, ty = TOWR[1] * (1 - short), TOWR[2] * (1 - short)                    -- (short: the forearm points towards us and is seen so much shorter)
        Q.wx, Q.wy, Q.h = Q.ex + tx * c - ty * n, Q.ey + tx * n + ty * c, a + f + h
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
        for i = 1, POSED + 3 do
            local n = CHAN[i]
            local a, b = P[n], T[n]
            if a == nil or not fin(a) then P[n] = b
            else P[n] = a + (b - a) * perTick(min(0.95, RATE[n] * quick), dt) end
        end
        P.nod = (P.nod or 0) + ((T.nod or 0) - (P.nod or 0)) * perTick(0.16, dt)
        T.nod = 0
        if T.snap then for i = 1, POSED + 3 do local n = CHAN[i]; P[n] = T[n] end; P.nod = 0 end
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
        armAt(A1, P.arm, P.fore, P.hand, cr, 0, P.nshort)
        armAt(A2, P.farm, P.ffore, P.fhand, cr, P.deep, P.fshort)
        J.sx, J.sy, J.gx, J.gy = A1.sx, A1.sy, A1.gx, A1.gy
        corner(J.elbow, SEL, A1.ex, A1.ey, A1.a * D2R, A1.f * D2R, -1)
        corner(J.elbow_far, SEL, A2.ex, A2.ey, A2.a * D2R, A2.f * D2R, -1)
        c, s = cos(cr), sin(cr)
        J.px, J.py = J.cx + SHAPE.pocket[1] * c - SHAPE.pocket[2] * s, J.cy + SHAPE.pocket[1] * s + SHAPE.pocket[2] * c        -- (his breast pocket)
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
-- 9. TURNING ROUND: for a moment he is drawn narrower, then the other way round. (Never narrower than SLIM: as thin as a line he would be gone for a blink)
---------------------------------------------------------------------
local SLIM = 0.42
function K.turnStep()
    local want = S.face
    if S.spin then
        -- HE SPINS: once all the way round, the same way a card turns; at its end he looks where he looked before
        local q = (S.t - S.spin.t0) / S.spin.T
        if q >= 1 then S.spin = nil; S.fs = want
        elseif S.spin.half then S.fs = want * lerp(1, SLIM, easeIO(q))              -- (a quarter turn: he gets narrow, as narrow as he is from the side. Then that side is shown)
        else
            local c = cos(2 * pi * lerp(q, 1 - (1 - q) ^ 2, 0.5) * (S.spin.n or 1))
            S.fs = ((c < 0) and min(c, -SLIM) or max(c, SLIM)) * want
        end
        return
    end
    if S.fs ~= want then
        local f = S.fs + want * 2 * S.dt / CONFIG.TURN_TIME
        if abs(f) < SLIM then f = SLIM * want end           -- (straight on to the other side: with very short steps he would be stuck halfway otherwise)
        S.fs = clamp(f, -1, 1)
    end
end
-- (at once, in the middle of a dash)
function K.turnNow(face) face = face or S.face or 1; S.spin = nil; S.face, S.fs = face, face end

---------------------------------------------------------------------
-- 10. DRAWING HIM: each picture is put with its joint on the joint of the skeleton and turned to its angle. The handle lies in his hand (or it sticks in his breast pocket), the liquid weapon
--     comes out of it
---------------------------------------------------------------------
do
    local PIECE = {}                                    -- name -> { c = its hidden object, ox, oy = its joint from the middle of its picture, sc = the size of the object }
    for i = 1, seqLen(CONFIG.PIECES) do
        local d = CONFIG.PIECES[i]
        local s = SHAPE[d[2]]
        PIECE[d[1]] = { ox = s.at[1] - s.w / 2, oy = s.h / 2 - s.at[2], sc = PXM / TEXEL / (s.fine or 2) }       -- (sc: his pictures are stored twice as big as he is, some three times)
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
        lay(Q.c, x - (ox * co - oy * si), y - (ox * si + oy * co), rot, Q.sc * m * kx, Q.sc * ky)
        -- (a piece that was not there a moment ago gets the colour he has just now)
        local N = S.tint
        if Q.c.al == nil and N.r then local d = Q.dim or 1; sprColor(Q.c, N.r * d, N.g * d, N.b * d, N.al) end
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
    -- HIS HEAD: which side of his face is seen depends on where he looks on the screen (behind: he looks back over his shoulder, the same head turned round on his neck)
    -- In his golden form (S.aged: already behind the smoke on the way there, and still when he lies on the ground afterwards) the burn on it is worse and his hair gets grey
    local HEADS = { head = true, head_m = true, head2 = true, head2_m = true }
    local function drawHead(x, y, rot, wide, high)
        local back = T.behind and -1 or 1
        local left, aged = (S.fs < 0) ~= (back < 0), (S.gold or S.aged) and true or false
        local name = left and (aged and "head2_m" or "head_m") or (aged and "head2" or "head")
        for n in pairs(HEADS) do if n ~= name then putOff(n) end end
        put(name, x, y, rot * back, back, wide, high)
    end
    -- THE RUN: all of him but his head is one picture. His head is stretched only half as much
    local function only(name)
        if S.still == name then return end
        for n, Q in pairs(PIECE) do if Q.c and n ~= name and not HEADS[n] then sprHide(Q.c) end end
        S.still = name
    end
    local function drawRun(F)
        only("run")
        put("run", F.x, 0, 0, 1, F.k, F.high)
        drawHead(F.x + J.nx * F.k, J.ny * F.high, J.headA, 0.5 + 0.5 * F.k, F.high)
        drawWeapon()
    end
    -- FROM BEHIND: at the end of his last attack his back is turned to you; all of him but his head and the scythe is one picture. The scythe lies on the ground on its flat side, its shaft goes
    -- past him on the other side, so it is behind him
    local BH = SHAPE.behind
    local function drawBack()
        only("back")
        put("back", 0, 0, 0); put("back_low", 0, 0, 0)
        drawHead(BH.head[1], BH.head[2], -BH.nod, 1, 1)
        local a = BH.aim * D2R
        P.aim = BH.aim
        J.dx, J.dy, J.gx, J.gy = sin(a), -cos(a), BH.grip[1], BH.grip[2]
        J.ox, J.oy = J.gx + J.dx * SHAPE.open, J.gy + J.dy * SHAPE.open
        drawWeapon()
    end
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
        if S.behind then drawBack(); return end
        if S.runF then drawRun(S.runF); return end
        if S.still then
            putOff(S.still)
            if S.still == "back" then putOff("back_low") end
            S.still = nil
        end
        put("thigh_far", J.rx, J.ry, J.L2.a); put("shin_far", J.L2.kx, J.L2.ky, J.L2.b); put("foot_far", J.L2.x, J.L2.y, J.fp2)
        put("thigh", J.rx, J.ry, J.L1.a); put("shin", J.L1.kx, J.L1.ky, J.L1.b); put("foot", J.L1.x, J.L1.y, J.fp1)
        put("waist", J.hx, J.hy, J.wr); put("belly", J.bx, J.by, J.br)
        put(S.out and "chest" or "chest_in", J.cx, J.cy, J.cr); putOff(S.out and "chest_in" or "chest")
        drawHead(J.nx, J.ny, J.headA, 1, 1)
        local A, B, over_ = J.A1, J.A2, T.over or false
        put("arm_far", B.sx, B.sy, B.a); put("fore_far", B.ex, B.ey, B.f, 1, 1, 1 - P.fshort)
        order(PIECE.fore_far.c, over_); order(PIECE.elbow_far.c, over_)
        -- (his free hand is open, or it is the closed one; behind him it is a little darker, like his whole far arm)
        local free = CONFIG.OPEN_HAND and T.open
        if free then
            local Q, d = PIECE.palm, over_ and 1 or 0.86
            if Q.dim ~= d then Q.dim = d; if Q.c then Q.c.al = nil end end
            put("palm", B.wx, B.wy, B.h, free); order(Q.c, over_); putOff("hand_far")
        else put("hand_far", B.wx, B.wy, B.h); order(PIECE.hand_far.c, over_); putOff("palm") end
        order(PIECE.hand.c, T.pocket); order(PIECE.arm.c, T.reach)
        put("arm", A.sx, A.sy, A.a); put("fore", A.ex, A.ey, A.f, 1, 1, 1 - P.nshort); put("hand", A.wx, A.wy, A.h)
        for i = 1, 4 do putCorner(ALL[i]) end
        local up = S.slide or 0                         -- (so far it is pushed up out of his fist: he looks at it)
        if S.out then put("handle", J.gx + J.dx * up, J.gy + J.dy * up, P.aim - 180, T.turn and -1 or 1) else putOff("handle") end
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
        -- (in his golden form he is a dark shape before his own light while he strikes; then the light comes back to him)
        local dark = 1
        if S.duskT then
            local q = S.t - S.duskT
            if q < 0 then dark = CONFIG.GOLDEN_SHADE elseif q < 0.16 then dark = lerp(CONFIG.GOLDEN_SHADE, 1, q / 0.16) else S.duskT = nil end
        end
        local sh = floor(clamp(min(S.shade or 1, dark), 0, 1) * 6 + 0.5) / 6
        if k == N.k and al == N.al and sh == N.sh then return end
        N.k, N.al, N.sh = k, al, sh
        local R = CONFIG.HURT_RED
        local r, g, b = lerp(1, R[1], k) * sh, lerp(1, R[2], k) * sh, lerp(1, R[3], k) * sh
        N.r, N.g, N.b = r, g, b
        for _, Q in pairs(PIECE) do if Q.c then local d = Q.dim or 1; sprColor(Q.c, r * d, g * d, b * d, al) end end
    end
end
