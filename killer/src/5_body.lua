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
    local CHAN = { "drop", "lean", "look", "arm", "fore", "hand", "farm", "ffore", "fhand", "aim", "f1x", "f1y", "f1p", "f2x", "f2y", "f2p", "fshort", "nshort", "flat", "deep", "hx" }
    local POSED = 19                                    -- (the first 19 stand in the poses of 2_shapes.lua)
    local RATE = { drop = 0.26, lean = 0.24, look = 0.22, arm = 0.28, fore = 0.28, hand = 0.28, farm = 0.28, ffore = 0.28, fhand = 0.28, aim = 0.28,
                   f1x = 0.32, f1y = 0.32, f1p = 0.32, f2x = 0.32, f2y = 0.32, f2p = 0.32, fshort = 0.28, nshort = 0.28, flat = 0.28, deep = 0.30, hx = 0.32 }
    -- what else a pose says (yes, no or a kind): the forearm in front of his chest, which way he is turned, in which hand the weapon is ... (see 2_shapes.lua)
    local FLAG = { "over", "behind", "low", "turn", "open", "pocket", "view", "swap", "round", "toe", "toes", "nape" }
    local FLAGS = 12
    function K.flags(D) for i = 1, FLAGS do local n = FLAG[i]; T[n] = D and D[n] or nil end end          -- (nil: he stands as you drew him)
    S.walk = { ph = 0, w = 0, q = 0, x = 0, vx = 0, v = 0, on = 0 }        -- where he is in his beat (0..1); how much he is in the pose of his run (0..1), 0 = walking .. 1 = running; his weight (see below)
    -- he goes into the pose D. k = how much of the way (nil = all of it)
    function K.pose(D, k)
        k = k or 1
        for i = 1, POSED do local n = CHAN[i]; T[n] = lerp(T[n], D[n], k) end
        T.deep = lerp(T.deep, 5, k)
        K.flags(D)
    end
    -- a moment of a swing: q = 0 (pose A) .. 1 (pose B). body: his body is so much earlier or later than his arm (his hips lead, the weapon follows)
    function K.between(A, B, q, body)
        body = body or q
        for i = 1, POSED do local n = CHAN[i]; T[n] = lerp(A[n], B[n], (i <= 3 or (i >= 11 and i <= 16)) and body or q) end
        T.deep = 5
        K.flags((q < 0.5) and A or B)
    end
    -- WALKING AND RUNNING HE IS THE POSE OF YOUR PICTURE, and it is always this one pose. But it lives: with every push he stretches out to the front, his rear comes after it a moment later, and he
    -- gathers again. Only to the front and to the back: his head stays at its height. Walking is the same, only slower and softer
    local W = S.walk
    local function stretched(D, a, b, k)                    -- the numbers a..b of a pose: k = 1 all the way to D, 0 = the run pose itself
        local R = POSE.run
        for i = a, b do local n = CHAN[i]; T[n] = T[n] + (D[n] - R[n]) * k end
    end
    -- HOW HE STANDS AROUND: one hand is in his trouser pocket, the other one lies on his chest. Now and then he lowers or lifts his head a little. This is his pose whenever he has nothing else to do,
    -- also behind his walk and his run: they go straight into it and come straight out of it (one hand stays in its pocket, the other one goes from his face to his chest). His arms hang down only
    -- while the golden handle is in his hand
    S.idle = { k = 0, at = 6, t0 = -99, len = 1, nod = 0 }
    local I = S.idle
    local function idlePose()
        -- (when his near hand takes the handle out, the other one leaves his chest at once: it would stick out behind his back)
        local up = CONFIG.IDLE_POSE and (S.left or not (S.out or S.reach > 0)) and not (S.act or S.down)
        I.k = clamp(I.k + (up and S.dt / max(0.01, CONFIG.IDLE_TIME) or -S.dt / 0.09), 0, 1)
        if I.k <= 0 or S.act or S.down then return end
        local breath, q = T.lean, easeIO(I.k)
        K.pose(POSE.idle, q)
        T.lean = T.lean + breath * q
        T.fshort = min(0.84, T.fshort + 0.55 * sin(q * pi))                -- (the hand comes up close in front of his chest, not in a wide circle)
        T.pocket, T.over, T.open = I.k > 0.92, I.k > 0.45, I.k > 0.30 and POSE.idle.open or nil      -- (his hand is behind the cloth only when it has got there)
        if W.w > 0.05 then return end
        if S.t > I.at then I.t0, I.len, I.nod = S.t, rand(2.4, 4.2), rand(-6, 9); I.at = S.t + I.len + rand(CONFIG.IDLE_EVERY[1], CONFIG.IDLE_EVERY[2]) end
        q = (S.t - I.t0) / I.len
        if q < 1 then T.nod = -I.nod * easeIO(min(q, 1 - q) * 4) * I.k end
    end
    local function runPose(k, r, ends)
        local hand, over, open, drop = T.pocket, T.over, T.open, T.drop     -- (how he stands)
        K.pose(POSE.run, k)
        if ends then T.drop = lerp(drop, POSE.run.drop, k * sqrt(k)) end    -- (his hips come up a little ahead of the rest: so his knees straighten evenly, and don't snap straight at the end)
        if k < 0.9 then T.pocket = hand end
        if k < 0.5 and I.k > 0 then T.over, T.open = over, open end
        if S.out and not S.left then T.pocket = nil end
        local a = 2 * pi * (W.ph - 0.25)
        local b = a - CONFIG.RUN_LATE
        k = k * lerp(CONFIG.RUN_TWEEN[1], CONFIG.RUN_TWEEN[2], r)
        local f, h = sin(a + 0.4 * sin(a)) * k, sin(b + 0.4 * sin(b)) * k         -- (his front, his rear: quickly out, slowly back)
        local F, H = (f > 0) and POSE.long or POSE.short, (h > 0) and POSE.long or POSE.short
        stretched(F, 1, 13, abs(f)); stretched(F, 17, 18, abs(f)); stretched(H, 14, 16, abs(h))
        T.hx, T.f1x, T.f2x = T.hx + CONFIG.RUN_SWAY * f, T.f1x + CONFIG.RUN_SWAY * f, T.f2x + CONFIG.RUN_SWAY * f
    end
    -- THE POSE HE HAS BY HIMSELF: standing (exactly as you drew him), walking, running. A JUMP HAS NO POSE OF ITS OWN: only his body goes up, and he goes on with whatever he was doing on the ground.
    -- An action changes it afterwards
    function K.basePose()
        local Rd = S.ride                                   -- (on his motorcycle: 24c)
        if Rd and Rd.k >= 1 then I.k, W.w, W.on, W.q, W.x, W.vx, W.v, W.ph = 0, 0, 0, 0, 0, 0, S.vx or 0, 0.99; K.ridePose(Rd, 1); return end
        local dt, f, vx = S.dt, S.face, S.vx or 0
        local v = vx * f                                    -- how quickly he goes forward
        local av = abs(v)
        local on = not S.air
        local free = not (S.act or S.rush or S.hidden or S.down)
        local ends = free and abs(S.wantVx or 0) < 0.1                              -- (you have let go of the joystick: he straightens up while he still slides along)
        if on then W.on = easeIO(av / (ends and max(CONFIG.RUN_FROM, CONFIG.RUN_DOWN) or CONFIG.RUN_FROM)) end      -- (in the air it stays what it was when he left the ground)
        W.w = W.w + (W.on - W.w) * perTick(0.15, dt)
        if ends and on then W.w = max(W.on, W.w - 1.2 * dt) end
        W.q = W.q + (clamp((av - CONFIG.WALK_SPEED) / max(0.1, CONFIG.RUN_SPEED - CONFIG.WALK_SPEED), 0, 1) - W.q) * perTick(0.15, dt)
        T.lean, T.drop, T.look = 0.4 * sin(S.t * 1.5), 0, CONFIG.LOOK        -- (his breath: only his chest moves, never his hips)
        T.arm, T.fore, T.hand, T.farm, T.ffore, T.fhand, T.deep, T.aim = 0, 0, 0, 0, 0, 0, 0, 45           -- (the handle goes with his hand: 45 degrees down as he stands)
        T.f1x, T.f1y, T.f1p, T.f2x, T.f2y, T.f2p, T.fshort, T.nshort, T.flat, T.hx = 0, 0, 0, 0, 0, 0, 0, 0, 0, 0
        K.flags(); T.reach = nil
        T.quick, T.snap = 1 + 1.6 * W.w, false
        idlePose()
        if W.w > 0.02 then
            W.ph = W.ph + min(dt, 0.1) * lerp(CONFIG.RUN_BEAT[1], CONFIG.RUN_BEAT[2], W.q)
            if W.ph >= 1 then                               -- (the next push)
                W.ph = frac(W.ph)
                if free and on and v > CONFIG.RUN_FROM and abs(S.fs) > 0.9 then K.heelAt(f, lerp(CONFIG.RUN_HARD[1], CONFIG.RUN_HARD[2], W.q), W.q) end
            end
            runPose(W.w, W.q, ends)
        else W.ph = 0.99 end
        -- WHAT HE WEIGHS: when he shoots off his body stays behind for a moment, when he stops it leans on to the front and comes back, once, without swinging (one spring, to the left and to the right)
        local dv = clamp(vx - W.v, -3, 3); W.v = vx
        W.vx = W.vx - (free and dv or 0) * CONFIG.RUN_WEIGHT
        local n = dt > 0.02 and math.ceil(dt / 0.02) or 1
        local h, soft = dt / n, ends and 28 or 11
        for _ = 1, n do W.vx = W.vx - (190 * W.x + soft * W.vx) * h; W.x = W.x + W.vx * h end
        if not S.act then local x = clamp(W.x * f, -14, 14); T.hx, T.lean = T.hx + 0.45 * x, T.lean + 0.85 * x end
        if S.left and S.out then T.aim = POSE.pull2.aim end -- (he still has it in his other hand, upright)
        if Rd and Rd.k > 0 then K.ridePose(Rd, Rd.k) end    -- (he is just getting on or off)
    end
    -- he stands as always, one hand in its pocket, and looks at the golden handle in the other one. q = since when
    function K.watchPose(q)
        K.pose(POSE.idle); K.pose(POSE.watch, easeIO(clamp(q / 0.24, 0, 1)))
        T.quick = lerp(1.2, 4, clamp(q / 0.30, 0, 1))
        K.nearHand(POSE.watch.arm)
    end
    function K.nearHand(a) T.pocket = abs((P.arm or 0) - a) < 7 end        -- (it is behind the cloth only when it has got there)
    K.chan, K.posed = CHAN, POSED
    -- THE GOLDEN HANDLE. It sits in his breast pocket, and that is where it is while he stands, walks, runs and is hurt. For an attack his near hand goes there and pulls it out; when he is done he
    -- puts it back. Only this arm does that, whatever the rest of him does meanwhile (he can walk). When he only wants to look at it, the hand that lies on his chest anyway does all that.
    -- S.out = it is in his hand, S.left = in that other one. S.reach = 1: he is taking it out, -1: he is putting it back, 0: neither
    S.out, S.reach, S.left = false, 0, false
    local NEAR = { "arm", "fore", "hand", "nshort", "aim", take = POSE.take, pull = POSE.pull, time = CONFIG.TAKE_TIME }
    local FAR = { "farm", "ffore", "fhand", "fshort", "aim", take = POSE.take2, pull = POSE.pull2, time = CONFIG.TAKE_CALM }
    local Rc = { t0 = 0, wait = 0, done = false, H = NEAR, 0, 0, 0, 0, 0 }                                -- (H = with which hand; 1..5: where that arm was when he began)
    -- HE TOSSES IT from one hand to the other: it flies up in a bow, turns over once and lands where the weapon will be (x, y = where it starts; nil: from the hand without the weapon)
    local Ts = { t0 = 0, T = 1, x = nil, y = nil, at = -9 }
    function K.toss(time)
        if S.t - Ts.at > 0.6 then Ts.x, Ts.y = nil, nil end
        Ts.t0, Ts.T = S.t, max(0.03, time)
        S.toss = Ts
    end
    local function near(a, b, over_) return b + (a - b + over_) % 360 - over_ end                         -- (the way from one angle to another: over the front if both ways are nearly as long)
    local function begin(way)
        local H = S.left and FAR or NEAR
        S.reach, Rc.t0, Rc.done, Rc.H = way, S.t, false, H
        for i = 1, 5 do local n = H[i]; Rc[i] = P[n] or T[n] or 0 end
        Rc[1], Rc[5] = near(Rc[1], H.take[H[1]], 150), near(Rc[5], H.pull.aim, 180)
        playCues(CONFIG.CUE_REACH)
    end
    -- he needs it: gives how long it takes until he has it in his hand (0: he still has it). left: he only wants to look at it
    function K.takeOut(left)
        left = left or false
        if S.out then                                       -- (he was just about to put it away: it simply stays in his hand, or flies over into the other one)
            S.reach = 0
            if S.left ~= left then S.left, Ts.x, Ts.y, Ts.at = left, J.gx, J.gy, S.t; K.toss(0.16) end
            return 0
        end
        if S.reach ~= 1 or S.left ~= left then S.left = left; begin(1) end
        local L = Rc.H.time
        return max(0, L[1] + L[2] - (S.t - Rc.t0))
    end
    -- after the pose of his action: his arm on its way to the pocket or away from it
    function K.pocketStep()
        if S.down then S.reach = 0; return end
        if S.ride and S.ride.p ~= "call" then S.reach, Rc.wait = 0, S.t; return end                             -- (it is plugged into his motorcycle, or he whips with it)
        if S.hidden or S.rush then                          -- (he shoots off: there is no time for that)
            if S.reach == 1 then S.out = true end
            S.reach, Rc.wait = 0, S.t
            return
        end
        if S.reach == 0 then
            if not S.out or S.act or S.next then Rc.wait = S.t; return end
            if S.t - Rc.wait < CONFIG.PUT_AFTER and not S.left then return end
            begin(-1)
        elseif S.reach < 0 and S.act then S.reach = 0; return end
        if not S.act and S.t - S.painT < CONFIG.HURT_TIME then Rc.t0 = Rc.t0 + S.dt; return end                -- (just now he holds his face)
        local H = Rc.H
        local L, far, short = (S.reach > 0) and H.time or CONFIG.PUT_TIME, H == FAR, H[4]
        local t1, t2 = max(0.01, L[1]), max(0.01, L[2])
        local q, k, D = S.t - Rc.t0, 0, nil
        if q < t1 then
            -- to the pocket: with an empty hand, or with the handle in it
            k, D = easeIO(q / t1), (S.reach > 0) and H.take or H.pull
            for i = 1, 5 do local n = H[i]; T[n] = lerp(Rc[i], D[n] or 0, k) end
            T[short] = min(0.6, T[short] + 0.36 * sin(k * pi))        -- (close to his chest, not in a wide circle in front of him)
            T.reach = not far and k > 0.55
            if far then T.open = k < 0.4 and (T.open or POSE.idle.open) or nil end      -- (it closes when it gets there)
            T.nod = (T.nod or 0) - 9 * k                    -- (he looks down at it)
        else
            if not Rc.done then
                Rc.done, S.out = true, S.reach > 0
                if not S.out then S.left = false end
                playCues(S.out and CONFIG.CUE_TAKE or CONFIG.CUE_PUT)
            end
            k, D = easeIO((q - t1) / t2), S.out and H.pull or H.take
            for i = 1, 5 do local n = H[i]; T[n] = lerp(D[n] or 0, T[n] or 0, k) end
            T[short] = min(0.6, T[short] + 0.30 * sin(k * pi))
            T.reach = not far and k < 0.35
            if far and k < 0.4 then T.open = nil end
            T.nod = (T.nod or 0) - 9 * (1 - k)
            if q >= t1 + t2 then
                S.reach, Rc.wait = 0, S.t
                if S.out and J.ox then local x, y = K.W(J.ox, J.oy); K.star(x, y, 0.12, 0.14) end          -- (the gold glints)
            end
        end
        for i = 1, 5 do local n = H[i]; P[n] = T[n] end     -- (exactly so, not a moment late)
        if far then T.over = true else T.pocket = nil end
    end
    -- BEING HURT: one still picture. He leans back with a hand over his face, one knee drawn up, and the liquid runs out of his breast pocket and winds round him (K.painAt); then he is himself
    -- again. In the middle of an attack or in the air only his body jerks
    S.painIn = false                                    -- (it hit him in the middle of an attack)
    function K.flinch(x)                                -- x = where the hit came from (nil: he looks where the nearest living is)
        -- (many bullets at once are one hit; under constant fire he is himself again between two of them)
        if S.t - S.painT < CONFIG.HURT_TIME + ((S.act or S.ride) and 0 or CONFIG.HURT_AGAIN) then return end
        if not x then local R = K.findTarget(30, true); x = R and R.x end
        S.painT, S.painIn = S.t, S.act ~= nil
        S.painSide = (x and (x - S.A.x) * S.face < -0.2) and -1 or 1
    end
    function K.hurtPose()
        local q = S.t - S.painT
        if q < 0 or q >= CONFIG.HURT_TIME or S.down or S.hidden then return end
        local k = 1 - easeIO(clamp(q / CONFIG.HURT_TIME, 0, 1))
        if S.act or S.ride then
            T.lean, T.quick = T.lean - (S.ride and 7 or 11) * k * S.painSide, max(T.quick or 1, 4)         -- (hit from behind it throws him forward)
            return
        end
        if S.air then T.lean, T.quick = T.lean - 18 * k * S.painSide, 6; return end
        K.pose(POSE.hurt)
        T.snap = true
        if q < 0.11 then T.hx = ((S.pic % 4 < 2) and 2.4 or -2.4) * (1 - q / 0.11) end                -- (the blow goes through him)
        if S.painInk ~= S.painT then S.painInk = S.painT; K.painAt(CONFIG.HURT_TIME, 0.26) end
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
    -- A FREE SHOULDER: it slides on his chest, forward when he reaches out, back when he swings back, up when he lifts the arm. While the arm hangs nothing moves.
    -- spot: his trunk is turned, and there each arm has a shoulder of its own (from his hips; m = -1: turned over). A pad sits on it, a piece of its own: it turns with the arm only a little, so it stays square
    local VIEW = SHAPE.view
    local A1, A2 = {}, {}
    J.A1, J.A2 = A1, A2
    local function rv(p, q) return { q[1] - p[1], q[2] - p[2] } end
    local TOSH, TOEL, TOWR, TOGR = rv(RS.chest, RS.shoulder), rv(RS.shoulder, RS.elbow), rv(RS.elbow, RS.wrist), rv(RS.wrist, RS.grip)
    local function armAt(Q, a, f, h, cr, deep, short, spot, m)
        local rel = a * D2R - cr
        local s = sin(rel)
        local c, n = cos(cr), sin(cr)
        Q.a, Q.pad = a, nil
        if spot then
            local ox, oy = spot[1] * m + VIEW.slide[1] * s, spot[2] + VIEW.slide[2] * (1 - cos(rel)) / 2
            Q.sx, Q.sy = J.hx + ox * c - oy * n, J.hy + ox * n + oy * c
            local w = (rel + pi) % (2 * pi) - pi
            if abs(w) < VIEW.hide then Q.pad = (cr + clamp(w * 0.22, -VIEW.pad, VIEW.pad)) / D2R end
        else
            local ox = TOSH[1] + s * ((s > 0) and CONFIG.SHOULDER[1] or CONFIG.SHOULDER[2]) + deep
            local oy = TOSH[2] + CONFIG.SHOULDER[3] * (1 - cos(rel)) * ((s > 0) and 0.5 or 0.25)
            Q.sx, Q.sy = J.cx + ox * c - oy * n, J.cy + ox * n + oy * c
        end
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
        local dt = S.dt
        local quick = (T.quick or 1) * S.F.pace
        if P.arm then
            P.arm, P.farm, P.aim = near(P.arm, T.arm, 150), near(P.farm, T.farm, 150), near(P.aim, T.aim, 180)
        end
        for i = 1, POSED + 2 do
            local n = CHAN[i]
            local a, b = P[n], T[n]
            if a == nil or not fin(a) then P[n] = b
            else P[n] = a + (b - a) * perTick(min(0.95, RATE[n] * quick), dt) end
        end
        P.nod = (P.nod or 0) + ((T.nod or 0) - (P.nod or 0)) * perTick(0.16, dt)
        T.nod = 0
        if T.snap then for i = 1, POSED + 2 do local n = CHAN[i]; P[n] = T[n] end; P.nod = 0 end
        -- the feet, where the pose wants them (a turned shoe stands on its toes or on its heel)
        for n = 1, 2 do
            local x, y, pitch = P[n == 1 and "f1x" or "f2x"], P[n == 1 and "f1y" or "f2y"], P[n == 1 and "f1p" or "f2p"]
            local a = pitch * D2R
            local c, s = cos(a), sin(a)
            x, y = ANKLE[1] + x, 1 - min(TOE[1] * s + TOE[2] * c, HEEL[1] * s + HEEL[2] * c) + y
            if n == 1 then J.ax1, J.ay1, J.fp1 = x, y, pitch else J.ax2, J.ay2, J.fp2 = x, y, pitch end
        end
        -- the hips: never higher than both legs reach (running he flies over the ground: there his rear foot may hang free)
        local lean = P.lean
        local wr = -lean * 0.62 * D2R
        local V = T.view and VIEW[T.view]                                              -- (his trunk is turned)
        local lx, ly, ux, uy = -RS.leg[2] * sin(wr), RS.leg[2] * cos(wr), 0, 0         -- (where his legs hang, from the hips. Turned, one hangs a little to the left and one a little to the right: ux, uy)
        if V then local w = VIEW.root[1] * (T.toe and -1 or 1); ux, uy = w * cos(wr), w * sin(wr) end
        local hx = P.hx
        local hy, slack = HIPY - P.drop, 1.2 + ((S.act or S.down) and 0 or 60 * W.w)
        if not S.air then
            for n = 1, 2 do
                local w = n == 1 and 1 or -1
                local dx = (n == 1 and J.ax1 or J.ax2) - hx - lx - ux * w
                local most = (n == 1 and J.ay1 or J.ay2) + sqrt(max(400, WHOLE * WHOLE - dx * dx)) - ly - uy * w
                if hy > most + slack then hy = most + slack end                         -- (a foot may lift its heel by a pixel for that)
            end
        end
        J.hx, J.hy, J.wr = hx, hy, wr / D2R
        J.rx1, J.ry1, J.rx2, J.ry2 = hx + lx + ux, hy + ly + uy, hx + lx - ux, hy + ly - uy
        leg(L1, J.rx1, J.ry1, J.ax1, J.ay1)
        leg(L2, J.rx2, J.ry2, J.ax2, J.ay2)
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
        if V then
            -- (his trunk is one piece then, it turns about his hips)
            local m, D = T.round and -1 or 1, V.neck
            c, s = cos(cr), sin(cr)
            J.nx, J.ny = hx + D[1] * m * c - D[2] * s, hy + D[1] * m * s + D[2] * c
            armAt(A1, P.arm, P.fore, P.hand, cr, 0, P.nshort, T.swap and V.far or V.near, m)
            armAt(A2, P.farm, P.ffore, P.fhand, cr, 0, P.fshort, T.swap and V.near or V.far, m)
        else
            armAt(A1, P.arm, P.fore, P.hand, cr, 0, P.nshort)
            armAt(A2, P.farm, P.ffore, P.fhand, cr, P.deep, P.fshort)
        end
        local H = S.left and A2 or A1                   -- (the hand the golden handle is in)
        J.sx, J.sy, J.gx, J.gy = A1.sx, A1.sy, H.gx, H.gy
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
    -- A SOMERSAULT: all of him, with the weapon, is turned about the middle of his body. S.flip = { a = how far (degrees, forward), c, s = its cosine and sine, h = how high above his feet that middle is,
    -- x = how far ahead of him (without it: 0) }. His motorcycle uses it too: it turns about one of its axles when its front comes up
    function K.flipped(x, y) local F = S.flip; local m = F.x or 0; x, y = x - m, y - F.h; return m + x * F.c + y * F.s, F.h - x * F.s + y * F.c end
    -- a point of his body in the world
    function K.W(x, y)
        if S.flip then x, y = K.flipped(x, y) end
        return S.A.x + (S.fs < 0 and -1 or 1) * x * PXM, S.A.y + S.up + y * PXM
    end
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
        local f = S.fs + want * 2 * S.dt / (S.ride and S.ride.k >= 1 and CONFIG.BIKE_TURN or CONFIG.TURN_TIME)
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
    K.piece, K.weapon = PIECE, WP                       -- (his clone copies them: 9a_clone.lua)
    -- THE THREE RINGS OF LIGHT round the weapons of the red skill in his golden form (tools/ring.py): in each of them a white-hot point races round the blade and drags a thin golden line behind it.
    -- i = the moment that is shown now (0: there are no rings), n = the weapon they belong to, t0 = since when. Each moment has two pictures: f lies in front of the blade, b behind it
    -- (x, top = where they are seen from the point under his hips, in his pixels, and how high they reach: the word he says stays above them)
    local HALO = { f = {}, b = {}, i = 0, n = 0, t0 = 0, many = 4, x = 0, top = 0, tried = false, ok = false }
    S.ring = HALO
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
                    local c = take("w" .. n .. ("de"):sub(i, i))
                    if c then WP[n][i] = c; c.sx = nil else all = false end
                end
            end
        end
        S.bound = all
    end
    -- a picture with its middle at (x, y) of his body, turned by rot. along: it is a long thing that lies along its picture (a weapon)
    local function lay(c, x, y, rot, wide, long, along)
        if S.fell then x, y = K.fallen(x, y); rot = rot - S.fell.a
        elseif S.flip then x, y = K.flipped(x, y); rot = rot - S.flip.a end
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
        local wx, wy = S.A.x + x * PXM * fs, S.A.y + S.up + y * PXM
        c.wx, c.wy, c.wr, c.ws, c.wl = wx, wy, rot * f, wide * f, long      -- (his clone does the same, flipped)
        sprScale(c, wide * f, long)
        sprMove(c, wx, wy, rot * f)
        sprShow(c)
    end
    K.lay = lay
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
    local function putCorner(name, Q) if Q.on then put(name, Q.x, Q.y, Q.a, 1, Q.kx, Q.ky) else putOff(name) end end
    -- the drawing order: second = the other one of its two (behind his head / in front of his chest), or a number: exactly that one
    local function order(c, second)
        if c and c.lowO and (c.low or false) ~= (second or false) then
            c.low = second or false
            call(c.e, "setSortingLayer", "Default", (second == true) and c.lowO or second or c.ord)
        end
    end
    -- HIS WEAPON. n = which one, st = 0: none, 1: it is there, 2: the whip stretched out; al = how much of it can be seen; form = how far it has taken its shape (0..1)
    -- lx, ly = how far it is drawn out just now along itself and across (1 = just as it is drawn)
    S.wp = { n = 0, st = 0, form = 1, al = 1, lx = 1, ly = 1, ax = 0, ay = 0, t0 = -9 }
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
    local TRUNK, VIEW = { "turned", "half", "rear" }, SHAPE.view
    -- THE GOLDEN HANDLE in his hand. S.slide = so far it is pushed up out of his fist: he looks at it. S.toss: it flies from one hand to the other (K.toss)
    -- IN HIS FAR HAND WE SEE HIS PALM: there the handle lies in the hollow of it, and his fingers and his thumb close over it ("grip": the same fingers once more, in front of the handle)
    -- S.plug = a number: it is plugged into the flank of his motorcycle (and has gone down with it by so many pixels)
    local PLUG, INFLANK = SHAPE.bike, nil
    for i = 1, seqLen(CONFIG.PIECES) do if CONFIG.PIECES[i][1] == "handle" then INFLANK = CONFIG.PIECES[i][5] end end
    local function drawHandle(far, over_)
        if S.plug then put("handle", PLUG.plug[1], PLUG.plug[2] - S.plug, PLUG.aim - 180, 1); order(PIECE.handle.c, INFLANK); putOff("grip"); return end
        if not S.out then putOff("handle"); putOff("grip"); return end
        local x, y, rot, Q, G = J.gx, J.gy, P.aim - 180, PIECE.handle.c, S.toss
        local k = G and clamp((S.t - G.t0) / G.T, 0, 1) or 1
        if k < 1 then
            x, y = lerp(G.x or J.A2.gx, x, k), lerp(G.y or J.A2.gy, y, k) + CONFIG.TOSS_HIGH * 4 * k * (1 - k)
            rot = rot - 360 * CONFIG.TOSS_TURNS * (1 - k)
        elseif G then S.toss, G.x, G.y = nil, nil, nil
        elseif S.slide then x, y = x + J.dx * S.slide, y + J.dy * S.slide end
        put("handle", x, y, rot, T.turn and -1 or 1)
        local held = (T.swap or S.left) and k >= 1
        order(Q, held and not over_)
        if held then put("grip", far.wx, far.wy, far.h); order(PIECE.grip.c, over_) else putOff("grip") end
    end
    local function noRing()
        if HALO.i > 0 then sprHide(HALO.f[HALO.i]); sprHide(HALO.b[HALO.i]); HALO.i = 0 end
    end
    local function haveRings()                              -- (their pictures are taken over later than he is, see LATE_FROM: when they are needed for the first time)
        if HALO.tried or not S.cscan.all then return HALO.ok end
        HALO.tried, HALO.ok = true, true
        for i = 1, HALO.many do
            HALO.f[i], HALO.b[i] = take("halo" .. i .. "f"), take("halo" .. i .. "b")
            if not (HALO.f[i] and HALO.b[i]) then HALO.ok = false end
        end
        return HALO.ok
    end
    -- they run out of the handle together with the weapon and along it to their place, and get wider with every blow. z = how far the weapon has taken its shape
    local function drawRing(Q, up, lx, ly, z)
        local G = WEAPON[Q.n].ring
        if z < 0.35 or not CONFIG.RING_LIGHT or not haveRings() then noRing(); return end
        if HALO.i == 0 or HALO.n ~= Q.n then HALO.n, HALO.t0 = Q.n, S.real end
        local k = 1 - (1 - clamp((S.real - HALO.t0) / CONFIG.RING_OUT, 0, 1)) ^ 3
        local i = floor((S.real / CONFIG.RING_TURN % 1) * HALO.many) + 1
        if i > HALO.many then i = 1 end
        if i ~= HALO.i then noRing(); HALO.i = i end
        local mx, my = lerp(5, G[1], k) * lx, G[2] * up * ly
        local x, y, rot = J.ox + J.dx * mx + J.dy * my, J.oy + J.dy * mx - J.dx * my, P.aim - 90
        local E = EFFECT.halo1f
        local m = PXM / TEXEL / E.fine * G[3] / E.high * lerp(0.30, 1, k) * (1 + CONFIG.RING_FLARE * abs(lx - 1))
        local w = m * G[4] * lerp(0.25, 1, k) * lx                  -- (they come out of the handle as one and spread along the weapon, and stretch along with it)
        lay(HALO.b[i], x, y, rot, w, m); lay(HALO.f[i], x, y, rot, w, m)
        HALO.x, HALO.top = x, y + G[3] * (0.5 * abs(cos(rot * D2R)) + 0.87 * G[4] * abs(sin(rot * D2R)))
    end
    local shown = { n = 0, st = 0 }
    local function drawWeapon()
        local Q = S.wp
        if shown.n ~= Q.n or shown.st ~= Q.st then
            local c = shown.st > 0 and WP[shown.n][shown.st]
            if c then sprHide(c) end
            shown.n, shown.st = Q.n, Q.st
        end
        if Q.st < 1 or Q.n < 1 then noRing(); return end
        local c, D = WP[Q.n][Q.st], WEAPON[Q.n][Q.st]
        if not c then return end
        order(c, T.low or T.swap)
        -- (its sharp side is on the lower side of its picture; turned over it is on the other one)
        local up = T.turn and -1 or 1
        stretchStep()
        local lx, ly, d, z = Q.lx, Q.ly * (1 - (P.flat or 0)), 1, Q.form or 1            -- (on its flat side it is seen narrower)
        if z < 1 then
            -- THE LIQUID SHOOTS OUT OF THE HANDLE as a thin black jet, a little too far, then it swells to its width and gets its own colours. (Flowing back it is the same the other way round)
            local e = 1 - (1 - clamp(z / 0.5, 0, 1)) ^ 3
            lx = lx * (0.06 + 0.94 * e + 0.12 * sin(pi * clamp(z, 0, 1)) * e)
            ly = ly * (0.14 + 0.86 * easeIO((z - 0.30) / 0.60) + 0.10 * sin(pi * clamp((z - 0.55) / 0.45, 0, 1)))
            d = lerp(0.10, 1, easeIO((z - 0.55) / 0.45))
        end
        -- (your drawing is finer than he is: D[5] of its pixels are one of his)
        local mx, my = (D[3] + D[1] / D[5] / 2) * lx, (D[4] + D[2] / D[5] / 2) * up * ly
        local k = PXM / TEXEL / D[5]
        local x, y, rot = J.ox + J.dx * mx + J.dy * my, J.oy + J.dy * mx - J.dx * my, P.aim - 90
        if up < 0 then lay(c, x, y, rot + 180, -k * lx, k * ly, true) else lay(c, x, y, rot, k * lx, k * ly, true) end
        local G = S.gold and CONFIG.WEAPON_BLUE
        d = floor(d * 8 + 0.5) / 8
        if G then sprColor(c, G[1] * d, G[2] * d, G[3] * d, Q.al) else sprColor(c, d, d, d, Q.al) end
        if S.act and S.act.gold then drawRing(Q, up, Q.lx, Q.ly, z) else noRing() end
    end
    -- HIS HEAD: which side of his face is seen depends on where he looks on the screen (behind: he looks back over his shoulder, the same head turned round on his neck)
    -- In his golden form (S.aged: already behind the smoke on the way there, and still when he lies on the ground afterwards) the burn on it is worse and his hair gets grey
    -- nape: he looks away from us, so it is the back of his head (you drew it with his black hair: in his golden form he looks to the side instead)
    local HEADS = { head = true, head_m = true, head2 = true, head2_m = true, nape = true }
    -- THE BLOOD OUT OF THE WOUND ON HIS FACE (tools/wound.py): a thin run from its lower end down to his chin. It creeps down, hangs there, lets a drop fall and is a little shorter again.
    -- W.k = how long it is now (1 = down to his chin), on its way from a to b since t0 in T seconds; x, y = its lower end (in his pixels); seen: his face can be seen
    -- c = the drop that falls just now (one at a time; false: none), px, py, vx, vy = where it is and how fast, down = since when it lies on the ground, floor = the ground
    local Wo = { k = 0.7, a = 0.7, b = 1, t0 = 0, T = 1, x = 0, y = 0, seen = false, hurt = -99, c = false, px = 0, py = 0, vx = 0, vy = 0, t1 = 0, down = false, down_y = 0, floor = 0 }
    S.wound = Wo
    local function drawHead(x, y, rot, wide, high)
        local back = T.behind and -1 or 1
        local left, aged = (S.fs < 0) ~= (back < 0), (S.gold or S.aged) and true or false
        local name = (T.nape and not aged) and "nape" or left and (aged and "head2_m" or "head_m") or (aged and "head2" or "head")
        for n in pairs(HEADS) do if n ~= name then putOff(n) end end
        put(name, x, y, rot * back, back, wide, high)
        Wo.seen = CONFIG.WOUND_BLEEDS and name ~= "nape" and not S.still
        if not Wo.seen then putOff("trickle"); return end
        local G, a = SHAPE.wound, rot * back * D2R
        local co, si, ox, oy = cos(a), sin(a), G[1] * back * wide, G[2] * high
        x, y = x + ox * co - oy * si, y + ox * si + oy * co
        put("trickle", x, y, rot * back, back, wide * CONFIG.WOUND_WIDE[aged and 2 or 1], high * Wo.k)
        ox, oy = G[3] * back * wide, G[4] * high * Wo.k
        Wo.x, Wo.y = x + ox * co - oy * si, y + ox * si + oy * co
    end
    function K.woundStep()
        local t, A = S.t, S.act
        if not S.air then Wo.floor = S.A.y end
        if Wo.seen then
            if S.hurtT ~= Wo.hurt then Wo.hurt = S.hurtT; Wo.T = min(Wo.T, max(0.05, t - Wo.t0 + 0.15)) end      -- (a blow on him: it runs at once)
            local k = clamp((t - Wo.t0) / Wo.T, 0, 1)
            Wo.k = lerp(Wo.a, Wo.b, k * k * (3 - 2 * k))
            if k >= 1 then
                if Wo.b < 1 then
                    local E = CONFIG.WOUND_DROP[(S.gold or S.aged) and 2 or 1]
                    Wo.a, Wo.b, Wo.t0, Wo.T = Wo.b, 1, t, rand(E[1], E[2])
                elseif not Wo.c and not S.fell and (not A or A.kind == "check" or A.kind == "show") then
                    -- (while he fights it only hangs there: everything is too fast for a drop then)
                    local c = take("drip")
                    if c then
                        Wo.px, Wo.py = K.W(Wo.x, Wo.y)
                        Wo.c, Wo.vx, Wo.vy, Wo.t1, Wo.down = c, (S.vx or 0) * 0.25, 0, t, false
                        order(c, T.view ~= nil and T.view < 0)              -- (half turned away it falls on the other side of him)
                    end
                    Wo.a, Wo.b, Wo.t0, Wo.T = 1, rand(0.50, 0.72), t + 0.04, 0.14
                end
            end
        end
        local c = Wo.c
        if not c then return end
        local n, dt = (S.gold or S.aged) and 2 or 1, S.dt
        local m = PXM / TEXEL / EFFECT.drip.fine * CONFIG.WOUND_BIG[n]
        if S.hidden or t - Wo.t1 > 4 then give(c); Wo.c = false
        elseif Wo.down then
            local k = (t - Wo.down) / CONFIG.WOUND_SPLASH[n]
            if k >= 1 then give(c); Wo.c = false; return end
            local w = 1.5 + 1.5 * min(1, k * 6)
            K.fine(c, Wo.px, Wo.down_y, 0, m * w, m * 0.30, 1, 1, 1, floor((1 - k * k) * 8 + 0.5) / 8)
        else
            Wo.vy, Wo.vx = Wo.vy - 11 * dt, Wo.vx * (1 - min(1, 2 * dt))
            Wo.px, Wo.py = Wo.px + Wo.vx * dt, Wo.py + Wo.vy * dt
            if Wo.py < Wo.floor + 0.02 then Wo.down, Wo.down_y = t, Wo.floor + 0.012 end
            if t - Wo.t1 > 1.6 then give(c); Wo.c = false; return end               -- (it has fallen over an edge)
            K.fine(c, Wo.px, max(Wo.py, Wo.floor + 0.012), 0, m, m * (1 + min(0.5, -Wo.vy * 0.07)), 1, 1, 1, 1)
        end
    end
    -- (one picture in place of all his pieces but his head)
    local function only(name)
        if S.still == name then return end
        for n, Q in pairs(PIECE) do if Q.c and n ~= name and not HEADS[n] then sprHide(Q.c) end end
        S.still = name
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
                noRing()
                shown.st = 0
                S.isHidden, Wo.seen = true, false
            end
            return
        end
        S.isHidden = false
        if S.behind then drawBack(); return end
        if S.still then
            putOff("back"); putOff("back_low")
            S.still = nil
        end
        put("thigh_far", J.rx2, J.ry2, J.L2.a); put("shin_far", J.L2.kx, J.L2.ky, J.L2.b); put("foot_far", J.L2.x, J.L2.y, J.fp2, T.toes and -1 or 1)
        put("thigh", J.rx1, J.ry1, J.L1.a); put("shin", J.L1.kx, J.L1.ky, J.L1.b); put("foot", J.L1.x, J.L1.y, J.fp1, T.toe and -1 or 1)
        putCorner("knee", J.knee); putCorner("knee_far", J.knee_far)
        -- HIS TRUNK: the three pieces of your drawing, or one of the three pictures of it turned
        local V, over_ = T.view and VIEW[T.view], T.over or false
        local A, B = J.A1, J.A2                         -- (A: the arm with the weapon, B: the other one)
        local ea, eb, ka, kb = J.elbow, J.elbow_far, 1 - P.nshort, 1 - P.fshort
        local nearA, farA = A, B                        -- (the one in front of his trunk, the one behind it)
        if T.swap then nearA, farA, ea, eb, ka, kb = B, A, eb, ea, kb, ka end
        if V then
            putOff("waist"); putOff("belly"); putOff("chest"); putOff("chest_in")
            for i = 1, 3 do if TRUNK[i] ~= V.trunk then putOff(TRUNK[i]) end end
            put(V.trunk, J.hx, J.hy, J.cr, T.round and -1 or 1)
            -- (the seam of a pad lies on the side of his neck)
            local c = cos(J.cr * D2R)
            if nearA.pad then put("pad", nearA.sx, nearA.sy, nearA.pad, ((nearA.sx - J.hx) * c < J.nx - J.hx) and -1 or 1) else putOff("pad") end
            if farA.pad then put("pad_far", farA.sx, farA.sy, farA.pad, ((farA.sx - J.hx) * c < J.nx - J.hx) and -1 or 1); order(PIECE.pad_far.c, T.view == -2) else putOff("pad_far") end
        else
            for i = 1, 3 do putOff(TRUNK[i]) end
            putOff("pad"); putOff("pad_far")
            put("waist", J.hx, J.hy, J.wr); put("belly", J.bx, J.by, J.br)
            put(S.out and "chest" or "chest_in", J.cx, J.cy, J.cr); putOff(S.out and "chest_in" or "chest")
        end
        drawHead(J.nx, J.ny, J.headA, 1, 1)
        put("arm_far", farA.sx, farA.sy, farA.a); put("fore_far", farA.ex, farA.ey, farA.f, 1, 1, kb); putCorner("elbow_far", eb)
        order(PIECE.fore_far.c, over_); order(PIECE.elbow_far.c, over_)
        put("arm", nearA.sx, nearA.sy, nearA.a); put("fore", nearA.ex, nearA.ey, nearA.f, 1, 1, ka); putCorner("elbow", ea)
        order(PIECE.arm.c, T.reach)
        -- (his free hand is open, or it is the closed one; behind him it is a little darker, like his whole far arm)
        local free, front = CONFIG.OPEN_HAND and not (S.left and S.out) and T.open, over_ or T.swap or false
        if free then
            local Q, d = PIECE.palm, front and 1 or 0.86
            if Q.dim ~= d then Q.dim = d; if Q.c then Q.c.al = nil end end
            put("palm", B.wx, B.wy, B.h, free); order(Q.c, front)
        else putOff("palm") end
        if free and not T.swap then putOff("hand_far") else put("hand_far", farA.wx, farA.wy, farA.h); order(PIECE.hand_far.c, over_) end
        if free and T.swap then putOff("hand") else put("hand", nearA.wx, nearA.wy, nearA.h); order(PIECE.hand.c, T.pocket) end
        drawHandle(farA, over_)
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
