---------------------------------------------------------------------
-- 8. HIS BODY: a skeleton of numbers. Everything is measured in picture pixels from the point on the floor under his hips
--    (x = forward, y = up); angles in degrees (0 = straight down, 90 = forward, 180 = up). One drawn picture = one pose.
---------------------------------------------------------------------
local RS = SHAPE.rest
local HIPY = RS.hip                                     -- how high his hips are when he stands
local function dist(a, b) return sqrt((a[1] - b[1]) ^ 2 + (a[2] - b[2]) ^ 2) end
local THIGH, SHIN = dist({ 0, 0 }, RS.knee), dist(RS.knee, RS.ankle)
local UPPER, FORE = dist(RS.shoulder, RS.elbow), dist(RS.elbow, RS.grip)
local ANKLE = { RS.ankle[1], HIPY + RS.ankle[2] }       -- where his ankle is as he stands
local TOE = { RS.toe[1] - RS.ankle[1], -(HIPY + RS.ankle[2]) + 1 }      -- the ball of the foot and the heel, from the ankle
local HEEL = { -5, TOE[2] }
local ARM0 = { boneAngle(RS.shoulder[1], RS.shoulder[2], RS.grip[1], RS.grip[2]), dist(RS.shoulder, RS.grip) }
-- the sword: the blade's angle in its picture, the handle's (from the guard to its end) from the blade's; the scabbard hangs at SHEATH_ANG, and in it
-- the sword is mirrored (its edge is up)
local SW, SB = SHAPE.sword, SHAPE.scabbard
local HILT_OFF = boneAngle(SW.at[1], -SW.at[2], SW.pommel[1], -SW.pommel[2]) - boneAngle(SW.at[1], -SW.at[2], SW.to[1], -SW.to[2])
local BLADE_LEN = dist(SW.at, SW.to)
local SHEATH_ANG = boneAngle(SB.at[1], -SB.at[2], SB.to[1], -SB.to[2])
local HILT_ANG = SHEATH_ANG - HILT_OFF
local FORE0 = boneAngle(RS.elbow[1], RS.elbow[2], RS.grip[1], RS.grip[2])
-- T = the pose that is wanted, P = the pose now (it goes there softly), J = where every joint is
local T, P, J = {}, {}, {}
if CONFIG.EXPOSE_STATE then __yoru_j = J end          -- (only for the test world)
local CHAN = { "lean", "drop", "hx", "head", "a1", "r1", "a2", "r2", "b", "st", "f1x", "f1y", "f1p", "f2x", "f2y", "f2p", "sc", "gk", "gs" }
local RATE = { gk = 0.36, gs = 0.36, lean = 0.22, drop = 0.26, hx = 0.25, head = 0.18, a1 = 0.30, r1 = 0.30, a2 = 0.30, r2 = 0.30, b = 0.32, st = 0.30,
               f1x = 0.32, f1y = 0.32, f1p = 0.32, f2x = 0.32, f2y = 0.32, f2p = 0.32, sc = 0.25 }
S.F = { swift = 1, dmg = 1, reach = 1, pace = 1, dodge = CONFIG.DODGE_PAUSE }     -- what his second phase changes (see 29)
S.walk = { ph = 0, w = 0, q = 0 }                       -- where he is in his step; how much he walks (0..1), how much of that is running
-- where the joint between two bones is (x1, y1 and x2, y2 = the ends; side = which way it bends). The end comes back too: it can be too far away
local function mid(x1, y1, x2, y2, L1, L2, side)
    local dx, dy = x2 - x1, y2 - y1
    local d = sqrt(dx * dx + dy * dy)
    local most, least = L1 + L2 - 0.02, abs(L1 - L2) + 6
    if d < 0.01 then dx, dy, d = 0, -0.01, 0.01 end
    if d > most or d < least then
        local k = ((d > most) and most or least) / d
        dx, dy, d = dx * k, dy * k, d * k
        x2, y2 = x1 + dx, y1 + dy
    end
    local a = (L1 * L1 - L2 * L2 + d * d) / (2 * d)
    local h = sqrt(max(0, L1 * L1 - a * a)) * side
    dx, dy = dx / d, dy / d
    return x1 + dx * a - dy * h, y1 + dy * a + dx * h, x2, y2
end
-- ONE ARM: its fist is at (gx, gy). A HAND THAT HOLDS SOMETHING LIES ACROSS IT, as a real fist does: the thumb's side of the fist points along the
-- stick (hold = that way, k = how firmly it holds it, 0..1), so the hand turns with the sword and the wrist bends for it. m = -1: the hand has turned
-- over (its picture is mirrored). With k = 0 the hand goes on straight from the forearm, as in your picture.
-- J.near, J.far = of each arm: the forearm's angle f, the hand's turn t (0 = as in the picture), its side m, and k
J.near, J.far = { f = FORE0, t = 0, m = 1, k = 0 }, { f = FORE0, t = 0, m = 1, k = 0 }
function K.armTo(Q, gx, gy, hold, k)
    local HAND = CONFIG.HAND
    local FORE1 = FORE - HAND
    local ex, ey, hx, hy
    local bend = 0
    Q.k = k
    for i = 1, (k > 0.01) and 2 or 1 do
        local long, off = FORE, 0
        if k > 0.01 then
            -- from which side it holds: from the one that suits the forearm; it only turns over when it has to
            local rel = (hold - Q.f + 180) % 360 - 180
            if k < 0.2 then Q.m = (rel >= 0) and 1 or -1
            elseif Q.m > 0 then if rel < -20 and rel > -160 then Q.m = -1 end
            elseif rel > 20 and rel < 160 then Q.m = 1 end
            bend = clamp((hold - 90 * Q.m - Q.f + FORE0 + 180) % 360 - 180, -CONFIG.WRIST, CONFIG.WRIST) * k
            local c, s = cos(bend * D2R), sin(bend * D2R)
            long = sqrt(FORE1 * FORE1 + HAND * HAND + 2 * FORE1 * HAND * c)
            off = math.deg(atan2(HAND * s, FORE1 + HAND * c))
        else Q.m = 1 end
        ex, ey, hx, hy = mid(J.sx, J.sy, gx, gy, UPPER, long, Q.e or -1)
        Q.f = boneAngle(ex, ey, hx, hy) - off
    end
    Q.t = Q.f + bend - FORE0
    return ex, ey, hx, hy
end
-- A HAND THAT HOLDS NOTHING hangs loosely from its wrist: the further his forearm is from hanging, the more
function K.loose(Q, x, y)
    local k = (1 - Q.k) * CONFIG.LOOSE
    if k < 0.02 then return end
    local b = clamp((FORE0 - Q.f) * k, -26, 26)
    local a0, a1, H = Q.f * D2R, (Q.f + b) * D2R, CONFIG.HAND
    J[x], J[y] = J[x] + (sin(a1) - sin(a0)) * H, J[y] - (cos(a1) - cos(a0)) * H
    Q.t = Q.t + b
end
-- ONE FOOT in its step: p = 0..1 (0 = it comes down), st = the part of the step it stands, len = the way of a step, lift = how high it goes,
-- r = 0 walking .. 1 running. Gives the ankle and the pitch of the foot (+ = toes up)
local function footAt(p, st, len, lift, r)
    local way = st * len
    local half = way * 0.5
    local heel, toes = lerp(CONFIG.HEEL[1], CONFIG.HEEL[2], r), lerp(CONFIG.TOES[1], CONFIG.TOES[2], r)
    if p < st then
        -- it stands: the ground carries it back. First the heel, then the whole foot, at the end only the toes
        local q = p / st
        local x = half - way * q
        local up = clamp((q - 0.62) / 0.38, 0, 1)
        local pitch = heel * (1 - easeIO(q * 5)) - up * up * toes
        local a = pitch * D2R
        local c, s = cos(a), sin(a)
        local F = (pitch < 0) and TOE or HEEL
        -- (it turns about its toes or its heel, which stay where they are)
        return x + F[1] - (F[1] * c - F[2] * s), -F[2] + 1 + F[2] - (F[1] * s + F[2] * c), pitch
    end
    -- it swings forward: still going back for a moment, then to the front
    local q = (p - st) / (1 - st)
    local q2, q3 = q * q, q * q * q
    local m = -way * (1 - st) / st * 0.35
    local x = (2 * q3 - 3 * q2 + 1) * -half + (q3 - 2 * q2 + q) * m + (3 * q2 - 2 * q3) * half + (q3 - q2) * m
    local pitch = lerp(-toes, heel, smoother01(clamp(q * 1.15, 0, 1)))
    -- (at both ends it is just as high as the standing foot is there)
    local s0, c0 = sin(-toes * D2R), cos(toes * D2R)
    local y0 = -(TOE[1] * s0 + TOE[2] * c0) + 1
    local a1 = heel * D2R
    local y1 = -(HEEL[1] * sin(a1) + HEEL[2] * cos(a1)) + 1
    local x0 = TOE[1] - (TOE[1] * c0 - TOE[2] * s0)
    return x + x0 * (1 - smoother01(q)), lerp(y0, y1, smoother01(q)) + lift * sin(pi * q), pitch
end
-- THE POSE HE HAS BY HIMSELF: standing, walking, running, in the air, with or without the sword in his hand. An action changes it afterwards
function K.basePose()
    local A, W, dt = S.A, S.walk, S.dt
    local v = (S.vx or 0) * S.face                      -- how quickly he goes forward
    local av = abs(v)
    local w = S.air and 0 or clamp(av / 0.55, 0, 1)
    local r = easeIO((av - CONFIG.RUN_BLEND[1]) / (CONFIG.RUN_BLEND[2] - CONFIG.RUN_BLEND[1]))
    W.w = W.w + (w - W.w) * perTick(0.12, dt)
    W.q = (W.q or 0) + (r - (W.q or 0)) * perTick(0.34, dt)     -- how much he runs (0..1)
    r, w = W.q, W.w
    local len = lerp(CONFIG.STRIDE[1] * clamp(av / CONFIG.WALK_SPEED, 0.55, 1.1), CONFIG.STRIDE[2], r)
    W.len = len
    local most = lerp(CONFIG.STEPS[1], CONFIG.STEPS[2], r)      -- (double steps a second)
    if av > 0.05 then W.ph = frac(W.ph + clamp(v / (len * PXM), -most, most) * dt) end
    local ph = W.ph
    local br = sin(S.t * 1.5)                           -- his breath
    T.lean = lerp(0, lerp(CONFIG.LEAN[1], CONFIG.LEAN[2], r), w) + 0.35 * br
    T.drop = lerp(0, lerp(CONFIG.CROUCH[1], CONFIG.CROUCH[2], r), w) - 0.5 * br - 0.5
    T.hx, T.st, T.quick, T.snap, T.sc = 0, 0, 1 + 1.6 * r, false, 0
    T.head = lerp(0, lerp(CONFIG.BOW[1], CONFIG.BOW[2], r), w)
    T.f1x, T.f1y, T.f1p, T.f2x, T.f2y, T.f2p = 26, 0, 0, -30, 0, 0
    -- his arms just hang and swing a little, each with the leg of the other side, a moment late
    local s1 = -cos(2 * pi * (ph - 0.05))
    local k = lerp(CONFIG.ARM_SWING[1], CONFIG.ARM_SWING[2], r) * w
    local back, bend = lerp(CONFIG.ARM_HANG[1], CONFIG.ARM_HANG[2], r) * w, lerp(CONFIG.ARM_BEND[1], CONFIG.ARM_BEND[2], r) * w
    local front = lerp(CONFIG.ARM_FRONT[1], CONFIG.ARM_FRONT[2], r) * w
    T.a1, T.r1 = ARM0[1] + back + s1 * k, ARM0[2] - bend - front * max(0, s1)
    T.a2, T.r2 = ARM0[1] + back * r - s1 * k, ARM0[2] - bend - front * max(0, -s1)
    T.b = CONFIG.READY[3]
    T.gk, T.gs = 0, 0
    if CONFIG.SHEATH_HAND then K.handToSheath(1) end          -- (his far hand rests on the scabbard)
    if S.sword then
        -- the drawn sword: his arm hangs beside him and the blade points low ahead, as if he did not care
        local R = CONFIG.READY
        T.a1, T.r1 = R[1] + back * 0.5 + br * 0.5 + s1 * k * 0.8, R[2] - front * 0.6 * max(0, s1)
        T.b = R[3] + br * 0.9 + k * CONFIG.ARM_BLADE * sin(2 * pi * (ph - 0.37))
        T.gk = 1
    end
    if r > 0.01 and not S.air then
        -- THE RUN: he throws himself into it (then K.frameStep shows the still frame of it)
        local R = CONFIG.RUN_POSE
        T.lean, T.drop, T.hx, T.head, T.sc = lerp(T.lean, R.lean, r), lerp(T.drop, R.drop, r), R.hx * r, lerp(T.head, R.head, r), R.sc * r
        T.st = r
        T.f1x, T.f1y, T.f1p = R.f1[1], R.f1[2], R.f1[3]
        T.f2x, T.f2y, T.f2p = R.f2[1], R.f2[2], R.f2[3]
        K.handToHilt(r); K.handToSheath(r)
    end
    if S.air then
        -- a jump: one knee up, the other leg behind; falling he stretches his legs for the ground
        local up = clamp((S.vy or 0) / 5, -1, 1)
        local q = 1 - (up + 1) * 0.5
        T.st = 1
        T.f1x, T.f1y, T.f1p = lerp(20, 12, q), lerp(34, 8, q), lerp(-24, 4, q)
        T.f2x, T.f2y, T.f2p = lerp(-20, -14, q), lerp(16, 14, q), lerp(-48, -26, q)
        T.lean = 6 + 8 * clamp(av / 6, 0, 1)
        T.a1 = -38 - 14 * up
        T.r1 = ARM0[2] - 4
        if S.sword then T.b = -66 - 12 * up end          -- (the blade trails below and behind him)
        T.a2, T.r2, T.gs = -52 - 14 * up, ARM0[2] - 6, 0
        T.drop = 0
    elseif S.landT and S.t - S.landT < 0.26 then
        local q = (S.t - S.landT) / 0.26
        T.drop = T.drop + 26 * sin(pi * min(1, q * 1.4)) * (1 - w * 0.6)
        T.lean = T.lean + 12 * (1 - q)
    end
end
-- the small things he does when he stands around: his hand goes to the handle, or he looks round
S.idle = { at = 5, kind = 0, t0 = -99 }
function K.idlePose()
    local I = S.idle
    if S.act or S.down or S.walk.w > 0.05 or S.air or S.sword then I.at = S.t + rand(CONFIG.IDLE_EVERY[1], CONFIG.IDLE_EVERY[2]); I.kind = 0; return end
    if I.kind == 0 then
        if S.t < I.at then return end
        I.kind = (math.random() < 0.6) and 1 or 2
        I.t0, I.len = S.t, rand(1.8, 3.2)
    end
    local q = S.t - I.t0
    if q > I.len then I.kind = 0; I.at = S.t + rand(CONFIG.IDLE_EVERY[1], CONFIG.IDLE_EVERY[2]); return end
    local k = easeIO(min(q / 0.45, (I.len - q) / 0.45))
    if I.kind == 1 then K.handToHilt(k); T.head = -5 * k else T.head = 7 * k * sin(q * 2.2) end
end
-- BEING HURT: one still frame (see 19b). His jointed body is under it all the time, in the pose in which he comes out of it (HURT_POSE); in the middle of an attack only his body jerks back
S.painIn = false                                        -- (it hit him in the middle of an attack)
function K.flinch(x)                                    -- x = where the hit came from (nil: he looks where the nearest living is)
    -- (many bullets at once are one hit; under constant fire he is himself again between two of them)
    if S.t - S.painT < CONFIG.HURT_TIME + (S.act and 0 or CONFIG.HURT_STOP_AGAIN) then return end
    if not x then local R = K.findTarget(30, true); x = R and R.x end
    S.painT, S.painIn = S.t, S.act ~= nil and S.act.kind ~= "sheathe"
    S.painSide = (x and (x - S.A.x) * S.face < -0.2) and -1 or 1
end
function K.hurtPose()
    local q, H = S.t - S.painT, CONFIG.HURT_POSE
    J.near.e = -1
    -- (the blood he loses by himself in his second form makes him cough: body and head jerk forward for a moment, he goes on with what he is doing. See K.drainStep)
    local d = S.t - (S.drainT or -9)
    if d >= 0 and d < 0.42 and not (S.act or S.down or S.hidden or S.air) then
        local k = (d < 0.07) and d / 0.07 or 1 - easeIO((d - 0.07) / 0.35)
        T.lean, T.head, T.quick = T.lean + 5 * k, T.head + 13 * k, max(T.quick or 1, 4)
    end
    if q < 0 or q >= CONFIG.HURT_TIME or S.down or S.hidden then return end
    local A = S.act
    if A and A.kind ~= "sheathe" then
        if A.kind == "sit" or A.kind == "white" or A.kind == "wake" or A.kind == "last" then return end
        local k = S.painSide * (1 - easeIO(q / CONFIG.HURT_TIME))            -- (hit from behind it throws him forward)
        T.lean, T.head, T.quick = T.lean + CONFIG.HURT_IN_MOVE[1] * k, T.head + CONFIG.HURT_IN_MOVE[2] * k, max(T.quick or 1, 4)
        return
    end
    -- (his body stops, so his legs stop with it; should he walk on all the same, he only flinches from the hips up)
    local still = S.air and 0 or (S.t - S.stopT < CONFIG.HURT_STOP) and 1 or 1 - S.walk.w
    T.quick = 9
    T.lean, T.head, T.hx = H.lean, H.head, H.hx * still
    T.drop = T.drop + H.drop * still
    T.a1, T.r1, T.gk = H.a1, H.r1, 0
    J.near.e = H.e
    if not S.air then
        T.st = still
        T.f1x, T.f1y, T.f1p, T.f2x, T.f2y, T.f2p = H.f1[1], H.f1[2], H.f1[3], H.f2[1], H.f2[2], H.f2[3]
    end
    if CONFIG.SHEATH_HAND and J.gx then K.handToSheath(1) end                 -- (his far hand stays where it was, on the scabbard)
end
-- his near hand on the handle of the sword in the scabbard (k = how far it is there, 0..1)
function K.handToHilt(k)
    local px, py = J.sx or RS.shoulder[1], J.sy or (HIPY + RS.shoulder[2])
    if not J.gx then return end
    local a = J.hiltA * D2R
    local hx, hy = J.gx + sin(a) * CONFIG.GRIP, J.gy - cos(a) * CONFIG.GRIP
    local b, r = boneAngle(px, py, hx, hy), sqrt((hx - px) ^ 2 + (hy - py) ^ 2)
    T.a1, T.r1, T.gk = lerp(T.a1, b, k), lerp(T.r1, r, k), k
end
-- his far hand holds the mouth of the scabbard
function K.handToSheath(k)
    local px, py = J.sx or RS.shoulder[1], J.sy or (HIPY + RS.shoulder[2])
    if not J.gx then return end
    local a = J.sheathA * D2R
    local hx, hy = J.gx + sin(a) * CONFIG.SHEATH_GRIP, J.gy - cos(a) * CONFIG.SHEATH_GRIP
    local b, r = boneAngle(px, py, hx, hy), sqrt((hx - px) ^ 2 + (hy - py) ^ 2)
    T.a2, T.r2, T.gs = lerp(T.a2, b, k), lerp(T.r2, r, k), k
end
-- FROM THE WANTED POSE TO THE JOINTS
function K.solve()
    local dt, W = S.dt, S.walk
    local quick = (T.quick or 1) * S.F.swift
    for i = 1, 19 do
        local n = CHAN[i]
        local a, b = P[n], T[n]
        if a == nil or not fin(a) then P[n] = b
        else P[n] = a + (b - a) * perTick(min(0.95, RATE[n] * quick), dt) end
    end
    if T.snap then P.a1, P.r1, P.b, P.lean = T.a1, T.r1, T.b, T.lean; P.gk, P.gs = T.gk, T.gs; P.a2, P.r2 = T.a2, T.r2 end
    -- the feet: in their step, or where the action wants them
    local r, w, st = W.q or 0, W.w, P.st
    local stance, lift = lerp(CONFIG.STANCE[1], CONFIG.STANCE[2], r), lerp(CONFIG.STEP_LIFT[1], CONFIG.STEP_LIFT[2], r)
    local len = W.len or CONFIG.STRIDE[1]
    local hy = HIPY - P.drop
    for n = 1, 2 do
        local x, y, pitch = ANKLE[1], ANKLE[2], 0
        if w > 0.01 then
            local gx, gy, gp = footAt(frac(W.ph + (n - 1) * 0.5), stance, len, lift, r)
            x, y, pitch = lerp(x, gx - 1, w), lerp(y, gy, w), gp * w
        end
        if st > 0.01 then
            local sx, sy, sp = P[n == 1 and "f1x" or "f2x"], P[n == 1 and "f1y" or "f2y"], P[n == 1 and "f1p" or "f2p"]
            local a = sp * D2R
            local F = (sp < 0) and TOE or HEEL
            local c, s = cos(a), sin(a)
            local ax, ay = sx + F[1] - (F[1] * c - F[2] * s), sy + 1 - (F[1] * s + F[2] * c)
            x, y, pitch = lerp(x, ax, st), lerp(y, ay, st), lerp(pitch, sp, st)
        end
        J[n == 1 and "ax1" or "ax2"], J[n == 1 and "ay1" or "ay2"], J[n == 1 and "fp1" or "fp2"] = x, y, pitch
    end
    -- he is highest over the standing leg; and his hips never are higher than both legs reach
    hy = hy + lerp(CONFIG.BOB[1], CONFIG.BOB[2], r) * cos(4 * pi * (W.ph - stance * 0.5)) * w * (1 - st)
    local hx = P.hx
    local reach = THIGH + SHIN - 0.03
    if not S.air then
        for n = 1, 2 do
            local dx = J[n == 1 and "ax1" or "ax2"] - hx
            local most = J[n == 1 and "ay1" or "ay2"] + sqrt(max(100, reach * reach - dx * dx))
            if hy > most then hy = most end
        end
    end
    J.hx, J.hy = hx, hy
    -- walking and running his knees hardly bend: a lifted foot makes the straight leg a little shorter instead (nobody sees that under the robe; at
    -- most 12 percent, what is left, as when he lands from a jump, bends his knees after all)
    local stiff, k1, k2 = w * (1 - st), 1, 1
    if stiff > 0.01 then
        local d = sqrt(THIGH * THIGH + SHIN * SHIN + 2 * THIGH * SHIN * cos(lerp(CONFIG.KNEE[1], CONFIG.KNEE[2], r) * D2R))
        k1 = 1 - stiff * (1 - clamp(sqrt((J.ax1 - hx) ^ 2 + (J.ay1 - hy) ^ 2) / d, 0.88, 1))
        k2 = 1 - stiff * (1 - clamp(sqrt((J.ax2 - hx) ^ 2 + (J.ay2 - hy) ^ 2) / d, 0.88, 1))
    end
    J.kx1, J.ky1, J.ax1, J.ay1 = mid(hx, hy, J.ax1, J.ay1, THIGH * k1, SHIN * k1, 1)
    J.kx2, J.ky2, J.ax2, J.ay2 = mid(hx, hy, J.ax2, J.ay2, THIGH * k2, SHIN * k2, 1)
    -- (the picture of a shin always ends at his ankle: it begins so far above it)
    J.qx1, J.qy1 = J.ax1 + (J.kx1 - J.ax1) / k1, J.ay1 + (J.ky1 - J.ay1) / k1
    J.qx2, J.qy2 = J.ax2 + (J.kx2 - J.ax2) / k2, J.ay2 + (J.ky2 - J.ay2) / k2
    -- the trunk leans about the hips
    local lean = P.lean
    local c, s = cos(lean * D2R), sin(lean * D2R)
    J.c, J.s = c, s
    local function onTrunk(p) return hx + p[1] * c + p[2] * s, hy - p[1] * s + p[2] * c end
    J.sx, J.sy = onTrunk(RS.shoulder)
    J.nx, J.ny = onTrunk(RS.neck)
    J.gx, J.gy = onTrunk(SHAPE.guard_at)
    local swing = (1 - r) * w * 0.8 * sin(4 * pi * W.ph) + P.sc
    J.hiltA, J.sheathA = HILT_ANG - lean + swing, SHEATH_ANG - lean + swing
    local low = clamp((J.gy - 3) / (BLADE_LEN + 3), 0, 1)   -- (when he sits, its end would go into the ground: then it is lifted)
    if low < 1 then
        local d = -atan2(sqrt(1 - low * low), low) / D2R - J.sheathA
        if d < 0 and J.sheathA > -90 then J.hiltA, J.sheathA = J.hiltA + d, J.sheathA + d end
    end
    if S.pull > 0 then                                  -- (his far hand pulls the scabbard back along itself, so the long blade comes out)
        local a = J.sheathA * D2R
        J.gx, J.gy = J.gx + sin(a) * S.pull, J.gy - cos(a) * S.pull
    end
    J.headA = lean * 0.42 + P.head                      -- (he keeps looking ahead)
    -- the arms. The near hand holds the handle: of the sword in his hand, or of the one in the scabbard
    local hold = ((S.sword and not S.slide) and P.b + HILT_OFF or J.hiltA) + 180
    local a = P.a1 * D2R
    J.ex1, J.ey1, J.hx1, J.hy1 = K.armTo(J.near, J.sx + sin(a) * P.r1, J.sy - cos(a) * P.r1, hold, P.gk)
    a = P.a2 * D2R
    local tx, ty = J.sx + sin(a) * P.r2, J.sy - cos(a) * P.r2
    -- (the far one holds nothing but the mouth of the scabbard)
    J.ex2, J.ey2, J.hx2, J.hy2 = K.armTo(J.far, tx, ty, J.hiltA, P.gs)
    K.loose(J.near, "hx1", "hy1"); K.loose(J.far, "hx2", "hy2")
    -- (the line of each forearm, as long as it is with a straight hand: his sleeves hang from it)
    local f = J.near.f * D2R
    J.lx1, J.ly1 = J.ex1 + sin(f) * FORE, J.ey1 - cos(f) * FORE
    f = J.far.f * D2R
    J.lx2, J.ly2 = J.ex2 + sin(f) * FORE, J.ey2 - cos(f) * FORE
end
-- where the guard of the sword in his hand is (picture pixels)
function K.guardAt()
    local a = (P.b + HILT_OFF) * D2R
    return J.hx1 - sin(a) * CONFIG.GRIP, J.hy1 + cos(a) * CONFIG.GRIP, P.b
end
-- the tip of the sword in his hand, in the world
function K.tip()
    local a = P.b * D2R
    local n = BLADE_LEN * (1 + (S.long or 0)) + CONFIG.GRIP
    return K.W((J.hx1 or 0) + sin(a) * n, (J.hy1 or 0) - cos(a) * n)
end
-- HE FALLS (section 29): everything of him, just as he stands there, is turned about the tips of his toes. S.fell = { a = how far (degrees: 0 = upright,
-- 90 = flat on his face), c, s = its cosine and sine, px = where his toes are, dx = how far they have slipped, dy = how much higher he lies }
function K.fallen(x, y)
    local F = S.fell
    x = x - F.px
    return F.px + F.dx + x * F.c + y * F.s, F.dy - x * F.s + y * F.c
end
-- a point of his body in the world
function K.W(x, y) return S.A.x + (S.fs < 0 and -1 or 1) * x * PXM, S.A.y + y * PXM end

---------------------------------------------------------------------
-- 8b. THE GLITCH: for a moment he is a bad picture of himself. Stripes of him jump aside (S.tear: their lower and upper end and how far, in the world),
--     torn bars of red, green and blue flicker over him, a few of his pieces light up in one of these colours. CONFIG.GLITCH = how strong
---------------------------------------------------------------------
S.gz = { on = false, till = -9, next = 0, p = 0, idleT = nil, n = 0 }
S.tear = { on = false, { 0, 0, 0 }, { 0, 0, 0 }, { 0, 0, 0 } }
function K.glitch(p)
    local Z, G = S.gz, CONFIG.GLITCH
    if G <= 0 then return end
    Z.p = min(2.5, max(Z.on and Z.p or 0, p * G))
    Z.till = max(Z.till, S.t + CONFIG.GLITCH_TIME * clamp(0.55 + 0.45 * p, 0.6, 2))
    if not Z.on then Z.on, Z.next = true, S.t end
end
-- how far the stripe at the height y is torn aside
local function torn(y)
    local T = S.tear
    for i = 1, 3 do local q = T[i]; if y > q[1] and y < q[2] then return q[3] end end
    return 0
end
K.torn = torn
function K.glitchStep()
    local Z, T = S.gz, S.tear
    if not Z.on then
        -- (now and then also when he does nothing)
        local two = S.phase == 2
        local I = two and CONFIG.P2.FLICKER or CONFIG.GLITCH_IDLE
        if type(I) ~= "table" then return end                   -- (a single number there: he never flickers by himself)
        if not Z.idleT or Z.idleT > S.t + I[2] then Z.idleT = S.t + rand(I[1], I[2]) end
        if S.t > Z.idleT then Z.idleT = nil; if not S.down and (two or not S.act) then K.glitch(two and CONFIG.P2.FLICKER_P * rand(0.7, 1.1) or 0.45) end end
        return
    end
    if S.t >= Z.till or S.hidden then
        Z.on, T.on = false, false
        K.barsOff(); K.glitchTint(false)
        return
    end
    if S.t < Z.next then return end
    -- the next picture of it
    Z.next, Z.n, T.on = S.t + 0.031, Z.n + 1, true
    for i = 1, 3 do
        local q, y = T[i], S.A.y + rand(0.02, 1.7)
        q[1], q[2] = y, y + rand(CONFIG.GLITCH_BANDS[1], CONFIG.GLITCH_BANDS[2]) * (0.6 + 0.4 * Z.p)
        q[3] = ((Z.n + i) % 2 == 0 and 1 or -1) * rand(0.35, 1) * CONFIG.GLITCH_SHIFT * PXM * Z.p
        if i == 3 and Z.p < 0.8 then q[2] = y end
    end
    K.barsAt(Z.p, Z.n)
    K.glitchTint(true, Z.n)
    -- (standing still, in his second phase also walking: his edge too, now on this side, now on that one)
    -- (not while he is being hurt: a standing copy of him would hide how he is thrown back)
    if not S.act and not S.air and not S.down and S.t - S.painT > 0.4 and (S.walk.q or 0) < 0.05 and (abs(S.vx or 0) < 0.3 or S.phase == 2) then K.ghosts("c_stand", (S.phase == 2) and CONFIG.GLITCH_EDGE * 1.7 or nil, 0.045, (Z.n % 2 == 0) and 1 or -1) end
end

---------------------------------------------------------------------
-- 9. TURNING ROUND: for a moment he is drawn narrower and narrower, then the other way round (his cloth is mirrored with him)
---------------------------------------------------------------------
function K.turnStep()
    local want = S.face
    if S.spin then
        -- HE SPINS: once all the way round, the same way a card turns; at its end he looks where he looked before
        local q, was = (S.t - S.spin.t0) / S.spin.T, S.fs
        if q >= 1 then S.spin = nil; S.fs = want
        else
            local c = cos(2 * pi * lerp(q, 1 - (1 - q) ^ 2, 0.5))
            S.fs = ((c < 0) and min(c, -0.14) or max(c, 0.14)) * want
        end
        if (was < 0) ~= (S.fs < 0) then K.mirrorCloth() end
        return
    end
    if S.fs ~= want then
        local was = S.fs
        S.fs = clamp(was + want * 2 * S.dt / CONFIG.TURN_TIME, -1, 1)
        if (was < 0) ~= (S.fs < 0) then K.mirrorCloth() end
        if abs(S.fs) < 0.08 then S.fs = (S.fs < 0) and -0.08 or 0.08 end
    end
end
-- (at once, in the middle of a dash or a dodge)
function K.turnNow(face)
    S.spin = nil
    if S.face ~= face or (S.fs < 0) ~= (face < 0) then
        if (S.fs < 0) ~= (face < 0) then S.fs = face; K.mirrorCloth() end
        S.face = face
    end
    S.fs = face
end

---------------------------------------------------------------------
-- 10. DRAWING HIS STIFF PIECES: each picture is put with its joint on the joint of the skeleton and turned to the bone's angle
---------------------------------------------------------------------
local PIECE = {}                                        -- name -> { c = its hidden object, s = its shape, ox, oy = its joint from its middle, a0 = the bone's angle in it }
for i = 1, seqLen(CONFIG.PIECES) do
    local d = CONFIG.PIECES[i]
    local s = SHAPE[d[2]]
    PIECE[d[1]] = { s = s, ox = s.at[1] - s.w / 2, oy = s.h / 2 - s.at[2], a0 = s.to and boneAngle(s.at[1], -s.at[2], s.to[1], -s.to[2]) or 0, far = (d[1]:sub(-1) == "B"), leg = (d[2] == "thigh" or d[2] == "shin") }
end
-- the piece with its joint at x, y, its bone turned to the angle b (nil: only turned by rot); m = -1: the picture is mirrored; big: so many times as big
local function put(name, x, y, b, rot, m, big)
    local Q = PIECE[name]
    local c = Q.c
    if not c then return end
    m = m or 1
    rot = rot or (b - Q.a0 * m)
    if S.fell and not Q.free then x, y = K.fallen(x, y); rot = rot - S.fell.a end
    local a = rot * D2R
    local co, si = cos(a), sin(a)
    local fs, f = S.fs, (S.fs < 0) and -1 or 1
    local ox, oy = Q.ox * m, Q.oy
    if big then ox, oy = ox * big, oy * big else big = 1 end
    x, y = x - (ox * co - oy * si), y - (ox * si + oy * co)
    local wide, long = SC * fs * m * big, SC * big
    if fs * fs < 0.99 then
        -- (he turns round like a card: everything gets narrower from left to right, however the picture itself is turned)
        local s = abs(fs)
        local d = max(0.05, sqrt(s * s * si * si + co * co))
        rot, wide, long = math.deg(atan2(s * si, co)), wide / d, long * d
    end
    sprScale(c, wide, long)
    x, y = S.A.x + x * PXM * fs, S.A.y + y * PXM
    if S.tear.on and not Q.leg then x = x + torn(y) end         -- (his trousers never jump out of the white cloth)
    sprMove(c, x, y, rot * f)
    sprShow(c)
end
local function putOff(name) local c = PIECE[name].c; if c then sprHide(c) end end
-- his head on one of the still frames (see 19b): X, Y = its joint in the world, turned by rot, the frame is stretched by wide and high; its colour
function K.headOn(X, Y, rot, wide, high, f, r, g, b)
    local Q = PIECE[S.bare and "head2" or "head"]
    local c = Q.c
    if not c then return end
    local a = rot * D2R
    local co, si, ox, oy = cos(a), sin(a), Q.ox * wide * PXM, Q.oy * high * PXM
    sprScale(c, SC * f * wide, SC * high)
    sprMove(c, X - f * (ox * co - oy * si), Y - (ox * si + oy * co), rot * f)
    if S.headTint or r + g + b < 2.99 then sprColor(c, r, g, b, 1); S.headTint = r + g + b < 2.99; if not S.headTint then S.tint.k = -1 end end
    sprShow(c)
end
function K.drawBody()
    if S.hidden or S.oneFrame then                                  -- (or he is one of his still frames: then only his head is his own, see 19b)
        local keep = S.hidden and "nothing" or (S.bare and "head2" or "head")
        if S.isHidden ~= keep then for n, Q in pairs(PIECE) do if Q.c and n ~= keep then sprHide(Q.c) end end; S.isHidden = keep end
        return
    end
    S.isHidden = false
    local lean = P.lean
    put("shinB", J.qx2, J.qy2, boneAngle(J.kx2, J.ky2, J.ax2, J.ay2))
    put("footB", J.ax2, J.ay2, nil, J.fp2)
    put("shinF", J.qx1, J.qy1, boneAngle(J.kx1, J.ky1, J.ax1, J.ay1))
    put("footF", J.ax1, J.ay1, nil, J.fp1)
    put("body", J.hx, J.hy, nil, -lean)
    put(S.bare and "head2" or "head", J.nx, J.ny, nil, -J.headA)
    putOff(S.bare and "head" or "head2")
    put("uarmB", J.sx, J.sy, boneAngle(J.sx, J.sy, J.ex2, J.ey2))
    local A1, A2 = J.near, J.far
    local grips = P.gs > 0.5                                        -- (the hand that holds the scabbard comes round it: its fingers are seen)
    if grips ~= S.grips then
        S.grips = grips
        local c = PIECE.fistB.c
        if c then call(c.e, "setSortingLayer", "Default", grips and CONFIG.FIST_FRONT or c.ord) end
    end
    put("fistB", J.hx2, J.hy2, nil, A2.t, A2.m)
    put("foreB", J.ex2, J.ey2, A2.f)
    put("uarmF", J.sx, J.sy, boneAngle(J.sx, J.sy, J.ex1, J.ey1))
    put("foreF", J.ex1, J.ey1, A1.f)
    -- (his hand has two pictures: with the shadow of the sleeve on it while the sleeve hangs over his wrist, clean when the wrist is bare)
    local bare = S.act ~= nil or S.sword or A1.k > 0.3 or abs(A1.f - FORE0) > 42
    put(bare and "handC" or "handF", J.hx1, J.hy1, nil, A1.t, A1.m)
    putOff(bare and "handF" or "handC")
    put("scabbard", J.gx, J.gy, J.sheathA)
    -- the sword: in his hand (held GRIP pixels behind the guard), or mirrored in the scabbard; S.slide = 0 (its tip is at the mouth) .. 1 (all the way in)
    local Q = S.stuck
    local L = S.lost
    PIECE.sword.free = L and true or false
    if L then put("sword", L.x, L.y, L.b)                           -- (it slipped out of his hand and lies on the ground)
    elseif Q then
        -- (its tip is in the ground, it stands there by itself: Q = where the hand was that held it)
        local a = (Q.b + HILT_OFF) * D2R
        put("sword", Q.x - sin(a) * CONFIG.GRIP, Q.y + cos(a) * CONFIG.GRIP, Q.b)
    elseif S.sword and not S.slide then
        local a = (P.b + HILT_OFF) * D2R
        -- (in the middle of a swing the blade is longer: that is how the eye sees something so quick)
        put("sword", J.hx1 - sin(a) * CONFIG.GRIP, J.hy1 + cos(a) * CONFIG.GRIP, P.b, nil, nil, (S.long or 0) > 0.01 and 1 + S.long or nil)
    else
        local out, a = BLADE_LEN * (1 - (S.slide or 1)), J.sheathA * D2R
        put("sword", J.gx - sin(a) * out, J.gy + cos(a) * out, J.sheathA, nil, -1)
    end
end
-- as he lies there his head is drawn in front of his near arm
function K.headUp(on)
    local c = PIECE.head2.c
    if c and (c.up or false) ~= (on or false) then c.up = on or false; call(c.e, "setSortingLayer", "Default", on and CONFIG.HEAD_FRONT or c.ord) end
end
-- the sword is taken in his hand, or it is back in the scabbard (there, and while it slides in, it is drawn behind it)
function K.swordOut(on)
    S.sword, S.slide = on, nil
    S.usedT = S.t
    K.swordOrder(not on)
end
function K.swordOrder(behind)
    local c = PIECE.sword.c
    if c and (c.low or false) ~= behind then
        c.low = behind
        call(c.e, "setSortingLayer", "Default", behind and CONFIG.SWORD_BEHIND or c.ord)
    end
end
-- red for a moment when he was hurt; his far arm and leg are a little darker
S.tint = { k = -1 }
function K.tintStep()
    local N = S.tint
    local k = clamp(1 - (S.t - S.hurtT) / CONFIG.HURT_FLASH, 0, 1)
    k = floor(k * 3 + 0.99) / 3
    if S.hidden then N.k = -1; return end
    local al = floor(clamp(S.body or 1, 0, 1) * 6 + 0.5) / 6         -- (how much of him can be seen: as he breaks up, and as he comes back)
    local sh = floor(clamp(S.shade, 0, 1) * 5 + 0.5) / 5             -- (after the white cut the light comes back to him)
    if k == N.k and al == N.al and sh == N.sh then return end
    N.k, N.al, N.sh = k, al, sh
    local R = CONFIG.HURT_RED
    local r, g, b = lerp(1, R[1], k) * sh, lerp(1, R[2], k) * sh, lerp(1, R[3], k) * sh
    for _, Q in pairs(PIECE) do
        local m = Q.far and CONFIG.FAR_SHADE or 1
        if Q.c and not (S.oneFrame and Q.c.vis) then sprColor(Q.c, r * m, g * m, b * m, al) end      -- (on a still frame his head has the colour of the frame: K.headOn)
    end
    K.tintCloth(r, g, b, al)
end
-- the glitch lights up two or three of his pieces, each time others (his sword only in light blue: it stays cold)
do
    local WHICH = { "body", "head", "uarmF", "foreF", "scabbard", "handC", "sword" }
    local LIT = { false, false, false }
    local TINTS = { { 0.42, 1, 1 }, { 1, 0.40, 0.38 }, { 1, 0.94, 0.36 } }
    function K.glitchTint(on, n)
        if S.tint.k ~= 0 or S.tint.al ~= 1 or S.shade < 1 then on = false end          -- (he is red because he was hurt, or he breaks up: not now)
        for i = 1, 3 do
            local c = LIT[i]
            LIT[i] = false
            if c then S.tint.k = (S.tint.k == 0) and 0 or -1; sprColor(c, 1, 1, 1, 1) end
        end
        if not on or S.oneFrame then return end                                        -- (one of his still frames flickers as a whole, see 19b)
        for i = 1, (S.gz.p >= 0.8) and 3 or 2 do
            local w = (n * 3 + i * 2) % 7 + 1
            local c = PIECE[(w == 2 and S.bare) and "head2" or WHICH[w]].c
            if c and c.vis then local t = TINTS[(w == 7) and 1 or (n + i) % 3 + 1]; LIT[i] = c; sprColor(c, t[1], t[2], t[3], 1) end
        end
    end
end
