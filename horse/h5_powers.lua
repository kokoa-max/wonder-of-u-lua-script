---------------------------------------------------------------------
-- 10. THE RIDER: a real living held in the saddle. When it gets on, the chip holds all its body parts still (the game's
--     own "freeze") and from then on puts each of them in its place every tick: its hips on the horse's back, its legs down
--     both sides, its hands at the foot of the mane. Nothing can shake it off, and its joints are never strained, because
--     every place is worked out from a living's real measures. When it gets off, the parts are let go again.
---------------------------------------------------------------------
do
    local BD = CONFIG.BODY
    local ROLES = { "LowerBody", "MiddleBody", "UpperBody", "Head", "LegF", "LowerLegF", "FootF", "ArmF", "HandF", "ArmB", "HandB",
                    "LegB", "LowerLegB", "FootB" }
    local LEG_PARTS = { LegF = true, LowerLegF = true, FootF = true, LegB = true, LowerLegB = true, FootB = true }
    -- this tick's pose: part -> { x, y, angle }, from its hip joints, x forward, y up, in metres of a standard living
    local RT = {}
    local BYNAME = {}
    for i = 1, 14 do RT[ROLES[i]] = { 0, 0, 0 }; BYNAME[string.lower(ROLES[i])] = ROLES[i] end
    -- which part is which: the game's own names, or names that are close to them
    local LOOSE = { { "lowerbody", "LowerBody" }, { "pelvis", "LowerBody" }, { "middlebody", "MiddleBody" }, { "belly", "MiddleBody" },
        { "upperbody", "UpperBody" }, { "chest", "UpperBody" }, { "torso", "UpperBody" }, { "head", "Head" },
        { "lowerleg", "LowerLeg", true }, { "shin", "LowerLeg", true }, { "calf", "LowerLeg", true }, { "foot", "Foot", true },
        { "forearm", "Hand", true }, { "hand", "Hand", true }, { "arm", "Arm", true }, { "thigh", "Leg", true }, { "leg", "Leg", true } }
    function K.roleOf(p)
        local nm = string.gsub(K.nameOf(p), "clone$", "")
        local r = BYNAME[nm]
        if r then return r end
        for i = 1, seqLen(LOOSE) do
            local D = LOOSE[i]
            if string.find(nm, D[1], 1, true) then
                if not D[3] then return D[2] end
                local side = string.sub(nm, -1)
                if side == "f" then return D[2] .. "F" elseif side == "b" then return D[2] .. "B" end
                return nil
            end
        end
        return nil
    end
    local function wrapDeg(a) return (a + 180) % 360 - 180 end
    local function set(role, x, y, a) local t = RT[role]; t[1], t[2], t[3] = x, y, a end
    -- a limb that hangs from (x, y) at angle a (0 = straight down, + = its end swings forward): the point L along it
    local function hang(x, y, L, a) local r = a * D2R; return x + L * sin(r), y - L * cos(r) end
    -- a point (ox, oy) of something that stands at (x, y) and is turned by a
    local function onto(x, y, ox, oy, a) local r = a * D2R; local c, s = cos(r), sin(r); return x + ox * c - oy * s, y + ox * s + oy * c end
    -- two limbs of length L1 and L2 that reach from (x, y) to (tx, ty): their angles. side: which way the joint between
    -- them sticks out (+1 forward: a knee; -1 back: an elbow)
    local function reach2(x, y, tx, ty, L1, L2, side)
        local dx, dy = tx - x, ty - y
        local d = clamp(sqrt(dx * dx + dy * dy), abs(L1 - L2) + 0.06, (L1 + L2) * 0.998)
        local base = math.deg(atan2(dx, -dy))
        local A = math.deg(math.acos(clamp((L1 * L1 + d * d - L2 * L2) / (2 * L1 * d), -1, 1)))
        local C = math.deg(math.acos(clamp((L1 * L1 + L2 * L2 - d * d) / (2 * L1 * L2), -1, 1)))
        local a1 = base + side * A
        return a1, a1 - side * (180 - C)
    end
    -- its trunk, turned a little more from the hips up to the chest; returns where its shoulders are
    local function trunk(h, tilt)
        local a0, a1, a2, a3 = tilt * 0.6, tilt * 0.85, tilt, tilt * 0.5
        local x, y = onto(0, h, 0, BD.pelvis, a0); set("LowerBody", x, y, a0)
        local jx, jy = onto(0, h, 0, BD.j1, a0)
        x, y = onto(jx, jy, 0, BD.belly - BD.j1, a1); set("MiddleBody", x, y, a1)
        jx, jy = onto(jx, jy, 0, BD.j2 - BD.j1, a1)
        x, y = onto(jx, jy, 0, BD.chest - BD.j2, a2); set("UpperBody", x, y, a2)
        local nx, ny = onto(jx, jy, 0, BD.neck - BD.j2, a2)
        x, y = onto(nx, ny, 0, BD.head - BD.neck, a3); set("Head", x, y, a3)
        return onto(jx, jy, 0, BD.shoulder - BD.j2, a2)
    end
    local function legPose(far, hx, hy, a1, a2, a3)
        local x, y = hang(hx, hy, BD.thigh * 0.5, a1); set(far and "LegB" or "LegF", x, y, a1)
        local kx, ky = hang(hx, hy, BD.thigh, a1)
        x, y = hang(kx, ky, BD.shin * 0.5, a2); set(far and "LowerLegB" or "LowerLegF", x, y, a2)
        local ax, ay = hang(kx, ky, BD.shin, a2)
        x, y = onto(ax, ay, BD.foot[1], BD.foot[2], a3); set(far and "FootB" or "FootF", x, y, a3)
    end
    local function armPose(far, sx, sy, a1, a2)
        local x, y = hang(sx, sy, BD.arm * 0.5, a1); set(far and "ArmB" or "ArmF", x, y, a1)
        local ex, ey = hang(sx, sy, BD.arm, a1)
        x, y = onto(ex, ey, 0.01, -BD.fore * 0.5, a2); set(far and "HandB" or "HandF", x, y, a2)
    end
    -- THE SEAT: hips on the horse's back, feet kept where they are on the horse's sides (as in stirrups), hands at the foot
    -- of the mane. It rises and sits with the trot, leans forward at a gallop, and goes a little with the horse's own tilt.
    local AX, AY = hang(0, 0, BD.thigh, CONFIG.THIGH)
    AX, AY = hang(AX, AY, BD.shin, CONFIG.SHIN)
    local function poseSeat(r)
        local H, s = S.H, r.s
        local pitch = H.pitch
        local sp = abs(S.walker and S.walker.vx or 0)
        local lean = CONFIG.SEAT_LEAN * clamp((sp - CONFIG.TROT_FROM) / (CONFIG.GALLOP_SPEED - CONFIG.TROT_FROM), 0, 1)
        r.lean = r.lean + (lean - r.lean) * perTick(0.06, S.dt)
        r.post = r.post + (((H.gait == "trot") and 1 or 0) - r.post) * perTick(0.08, S.dt)
        local h = (CONFIG.POSTING * r.post * max(0, sin(2 * pi * H.phase)) + 0.02 * r.lean / CONFIG.SEAT_LEAN) / s
        -- while the horse turns round (m goes down to 0 and up again) its rider is seen from the front: all its angles get
        -- small, so it turns with it and its joints stay closed
        local m = max(abs(H.fs or 1), 0.04)
        local tilt = clamp(CONFIG.RIDE_ALONG * pitch - r.lean + 0.7 * sin(S.t * 1.1), -45, 30) * m
        local shx, shy = trunk(h, tilt)
        -- legs: from the hips to the feet, which stay with the horse
        local fx, fy = rot(AX, AY, pitch)
        local a1, a2 = reach2(0, h, fx, fy, BD.thigh, BD.shin, 1)
        local a3 = clamp(CONFIG.TOES + pitch * 0.6, a2 - 45, a2 + 10)
        a1, a2, a3 = a1 * m, a2 * m, a3 * m
        legPose(false, 0, h, a1, a2, a3); legPose(true, 0.015, h, a1, a2, a3)
        -- arms: from the shoulders to the mane, elbows down
        local Z = CONFIG.HORSE_SIZE
        local gx, gy = rot((CONFIG.REINS_AT[1] - CONFIG.SEAT_AT[1]) * Z, (CONFIG.REINS_AT[2] - CONFIG.SEAT_AT[2]) * Z, pitch)
        gx, gy = gx / s, (gy - CONFIG.SEAT_UP) / s
        local b1, b2 = reach2(shx, shy, gx, gy, BD.arm, BD.fore, -1)
        armPose(false, shx, shy, b1 * m, b2 * m)
        b1, b2 = reach2(shx, shy, gx + 0.03, gy + 0.01, BD.arm, BD.fore, -1)
        armPose(true, shx, shy, b1 * m, b2 * m)
    end
    -- standing straight, its hips h above the seat (all its joints at rest: the shape it is let go in)
    local function poseStand(h)
        local shx, shy = trunk(h, 0)
        legPose(false, 0, h, 0, 0, 0); legPose(true, 0, h, 0, 0, 0)
        armPose(false, shx, shy, 0, 0); armPose(true, shx, shy, 0, 0)
    end
    local function put(q, x, y, a)
        if not (fin(x) and fin(y) and fin(a)) then return end
        if not q.px or abs(x - q.px) + abs(y - q.py) > CONFIG.SEND_POS then q.px, q.py = x, y; sendPos(q.e, x, y) end
        if not q.pa or abs(a - q.pa) > CONFIG.RIDER_STEP then q.pa = a; sendAng(q.e, a) end
    end
    -- which way it is seen to face: mirrored when that is not the way it was born facing
    local function face(r, f)
        local flip = f ~= r.own
        if flip == r.flip then return end
        r.flip = flip
        for i = 1, r.n do
            local q = r.q[i]
            if fin(q.sx) and fin(q.sy) then setScale(q.e, flip and -q.sx or q.sx, q.sy) end
            q.pa = nil
        end
    end
    -- puts every part in its place. k: how far it is on the way from where it was (0) to there (1); arc: how high it goes
    local function place(r, k, arc)
        local H = S.H
        local fs = H.fs or S.face
        local f = (fs >= 0) and 1 or -1
        local X, Y = K.seatPos()
        if not X then return end
        if r.whole then                                  -- a creature that is not built like a melon: carried in one piece
            X, Y = X + r.ox * r.s, Y + r.up
            for i = 1, r.n do
                local q = r.q[i]
                local x, y = X + q.dx, Y + q.dy
                if k then x, y = q.x0 + (x - q.x0) * k, q.y0 + (y - q.y0) * k + arc end
                put(q, x, y, q.a0)
            end
            return
        end
        if not k or k > 0.4 then face(r, f) end
        -- (all of them in the same tick, always: so its joints never open, not even at a gallop)
        for i = 1, r.n do
            local q = r.q[i]
            local t = RT[q.role]
            local x, y, a = X + f * r.s * t[1], Y + r.s * t[2], f * t[3]
            if k then
                x, y = q.x0 + (x - q.x0) * k, q.y0 + (y - q.y0) * k + arc
                a = q.a0 + wrapDeg(a - q.a0) * k
            end
            put(q, x, y, a)
        end
    end
    -- what the chip changed about each rider is written down where a restarted chip can find it
    local function book()
        if type(shared) ~= "table" then return {} end
        if type(shared.horse_riders) ~= "table" then shared.horse_riders = {} end
        return shared.horse_riders
    end
    K.riderBook = book
    -- its size, from how far apart its parts are (straight joints: the biggest ratio counts), and the way it was born facing
    local PAIRS = { { "UpperBody", "MiddleBody", 0.176 }, { "MiddleBody", "LowerBody", 0.176 }, { "Head", "UpperBody", 0.198 },
                    { "LegF", "LowerLegF", 0.26 }, { "LegB", "LowerLegB", 0.26 }, { "ArmF", "HandF", 0.258 } }
    local function measure(r)
        local best = 0
        for i = 1, seqLen(PAIRS) do
            local a, b = r.by[PAIRS[i][1]], r.by[PAIRS[i][2]]
            if a and b then best = max(best, sqrt((a.x0 - b.x0) ^ 2 + (a.y0 - b.y0) ^ 2) / PAIRS[i][3]) end
        end
        r.s = (best > 0 and (best < 0.88 or best > 1.12)) and clamp(best, 0.3, 4) or 1
        if r.saved then return end
        local side = 0
        for i = 1, 2 do
            local sh, ft = r.by[(i == 1) and "LowerLegF" or "LowerLegB"], r.by[(i == 1) and "FootF" or "FootB"]
            if sh and ft then
                local ax, ay = onto(sh.x0, sh.y0, 0, -BD.shin * 0.5 * r.s, sh.a0)      -- its ankle; the foot's middle is in front of it
                local dx = rot(ft.x0 - ax, ft.y0 - ay, -ft.a0)
                side = side + clamp(dx / r.s, -0.05, 0.05)
            end
        end
        if abs(side) > 0.008 then r.own = (side > 0) and 1 or -1
        else
            local q = r.by.UpperBody or r.q[1]
            r.own = (q and fin(q.sx) and q.sx < 0) and -1 or 1
        end
    end
    -- GETTING ON. All its parts are held still in one tick; the next ticks read where each one is, and then it leaps into
    -- the saddle.
    function K.mount(R, why, saved)
        if S.rider or S.dead or not (R and S.H and S.A.x) then return false end
        if S.off then K.offEnd() end
        -- (a rider from before a restart, however it got back on: its own look and size are still written down)
        local old = book()[tostring(R.rid)]
        if not saved and type(old) == "table" and old.key ~= S.key then saved = old end
        local r = { rid = R.rid, R = R, q = {}, by = {}, n = 0, s = 1, own = 1, flip = false, st = "take", i = 0, t0 = S.t, ci = 0,
                    lean = 0, post = 0, saved = saved, bad = 0, up = 0, ox = 0 }
        local parts = R.parts
        local function roles()
            r.n = 0; r.q, r.by = {}, {}
            for i = 1, min(seqLen(parts), CONFIG.MAX_PARTS) do
                local role = K.roleOf(parts[i])
                if role and not r.by[role] then
                    local q = { e = parts[i], role = role }
                    r.n = r.n + 1; r.q[r.n] = q; r.by[role] = q
                end
            end
        end
        roles()
        if r.n < 14 then                                  -- (a new living may not have had all its parts when it was first seen)
            local _, ps = collectParts(ent(R.rid), CONFIG.MAX_PARTS)
            if seqLen(ps) > seqLen(parts) then parts = ps; R.parts, R.byw = ps, nil; roles() end
        end
        if not (r.by.LowerBody and r.by.UpperBody and r.n >= 4) then
            r.whole = true; r.n = 0; r.q, r.by = {}, {}
            local np = seqLen(parts)
            for i = (np > 1) and 2 or 1, min(np, CONFIG.MAX_PARTS) do r.n = r.n + 1; r.q[r.n] = { e = parts[i] } end
        end
        if r.n == 0 then return false end
        for i = 1, r.n do call(r.q[i].e, "freeze", 1) end
        S.hitFrom = max(S.hitFrom, S.t + 0.6)                -- (its weight on the horse's back is no hit)
        S.rider, S.call, S.seek, S.riderDone = r, nil, nil, true
        S.mounts = S.mounts + 1
        playCues(CONFIG.CUE_MOUNT)
        log("[Horse] " .. (why or "a living gets on") .. " (" .. r.n .. " body parts" .. (r.whole and ", not built like a melon: it rides as it is" or "") .. ")")
        return true
    end
    -- four parts a tick: place, angle, size and draw order
    local function takeStep(r)
        for _ = 1, 4 do
            r.i = r.i + 1
            local q = r.q[r.i]
            if not q then break end
            local x, y = getPos(q.e)
            q.x0, q.y0, q.a0 = x or S.A.x, y or S.A.y + 1, getAngle(q.e)
            local sv = r.saved and type(r.saved.parts) == "table" and r.saved.parts[q.e._id]
            if type(sv) == "table" then q.sx, q.sy, q.lay, q.ord = sv[1], sv[2], sv[3], sv[4]
            else
                local sx, sy = call(q.e, "getScale")
                if fin(sx) and fin(sy) and abs(sx) > 0.001 then q.sx, q.sy = sx, sy end
                if q.role and CONFIG.RIDER_ORDER[q.role] then
                    local l, o = call(q.e, "getSortingLayer")
                    if fin(o) then q.lay, q.ord = (type(l) == "string" and l ~= "") and l or "Default", o end
                end
            end
        end
        if r.i < r.n then return end
        if r.saved then r.own = (r.saved.own == -1) and -1 or 1; r.flip = r.saved.flip == true end
        local cx, cy, low = 0, 0, 1e9
        for i = 1, r.n do local q = r.q[i]; cx, cy, low = cx + q.x0 / r.n, cy + q.y0 / r.n, min(low, q.y0) end
        if r.whole then
            for i = 1, r.n do local q = r.q[i]; q.dx, q.dy = q.x0 - cx, q.y0 - cy end
            r.up = cy - low + 0.05
        else measure(r) end
        local X, Y = K.seatPos()
        local d = sqrt((cx - (X or cx)) ^ 2 + (cy - (Y or cy)) ^ 2)
        r.climb = min(1.1, CONFIG.CLIMB_TIME + 0.07 * max(0, d - 1.5))
        r.arc = CONFIG.CLIMB_UP + 0.08 * d
        r.st, r.t1, r.i = "climb", S.t, 0
        -- written down for a restarted chip
        local B = { key = S.key, t = S.t, own = r.own, parts = {} }
        for i = 1, r.n do local q = r.q[i]; B.parts[q.e._id] = { q.sx, q.sy, q.lay, q.ord } end
        r.book = B; book()[tostring(r.rid)] = B
        log(string.format("[Horse] it leaps into the saddle (size %.2f, facing %s)", r.s, r.own > 0 and "right" or "left"))
    end
    -- LETTING GO: its own look and size back, its parts free again and thrown at (vx, vy); its legs pass through things
    -- a moment longer, so they never catch on the horse
    function K.release(vx, vy, quick)
        local r = S.rider
        if not r then return end
        S.rider = nil
        S.hitFrom = max(S.hitFrom, S.t + 0.5)                -- (coming loose from its back is no hit)
        for i = 1, r.n do
            local q = r.q[i]
            if r.flip and fin(q.sx) then setScale(q.e, q.sx, q.sy) end
            call(q.e, "freeze", 0)
            if vx then setVel(q.e, vx, vy) end
        end
        S.off = { r = r, t = S.t + CONFIG.LEGS_BACK, i = 0 }
        S.noMount[r.rid] = { t = S.t + CONFIG.REMOUNT_WAIT, left = false }
        if quick then K.offEnd() end
    end
    local function partBack(r, q)
        if q.noCol then q.noCol = nil; call(q.e, "setCollisionEnabled", 1) end
        if q.front then q.front = nil; call(q.e, "setSortingLayer", q.lay or "Default", q.ord or 0) end
    end
    function K.offEnd()
        local O = S.off
        if not O then return end
        S.off = nil
        for i = O.i + 1, O.r.n do partBack(O.r, O.r.q[i]) end
        book()[tostring(O.r.rid)] = nil
    end
    function K.offStep()
        local O = S.off
        if not O or S.t < O.t then return end
        for _ = 1, 4 do
            O.i = O.i + 1
            local q = O.r.q[O.i]
            if not q then K.offEnd(); return end
            partBack(O.r, q)
        end
    end
    -- GETTING OFF: it stands up in the saddle, then hops down behind the horse (at once when it falls off)
    function K.dismount(why, fall, dirx)
        local r = S.rider
        if not r then return end
        local v = S.walker and S.walker.vx or 0
        if not fall and (r.st == "off") then return end
        log("[Horse] the rider gets off: " .. why)
        r.throwX = (dirx or -S.face) * CONFIG.GET_OFF_THROW[1] + v * 0.4
        r.throwY = CONFIG.GET_OFF_THROW[2]
        if fall or r.st ~= "ride" or r.whole then K.release(r.throwX, r.throwY); return end
        r.st, r.t1 = "off", S.t
        for i = 1, r.n do local q = r.q[i]; q.x0, q.y0, q.a0 = q.px or q.x0, q.py or q.y0, q.pa or q.a0 end
        r.fx, r.fy = K.seatPos()
    end
    -- one part a tick is looked at: is it still there, and still part of this body?
    local function check(r)
        if r.ci >= r.n then r.ci, r.lap = 0, 1 - (r.lap or 0) end
        r.ci = r.ci + 1
        local q = r.q[r.ci]
        local there = isValid(q.e)
        if there and (r.ci + (r.lap or 0)) % 2 == 0 then      -- (every second one, and the others on the next round)
            local root = idOf(call(q.e, "getRoot"))
            if root and root ~= 0 and root ~= -1 then
                if q.root == nil then q.root = root elseif root ~= q.root then there = false; q.cut = true end
            end
        end
        if there then return true end
        -- a part is gone, or was cut off: a cut-off one is let go
        if q.cut then
            if r.flip and fin(q.sx) then setScale(q.e, q.sx, q.sy) end
            call(q.e, "freeze", 0); q.noCol = q.noCol or LEG_PARTS[q.role]; partBack(r, q)
        end
        for i = r.ci, r.n do r.q[i] = r.q[i + 1] end
        r.n = r.n - 1
        if q.role then r.by[q.role] = nil end
        if r.n < 3 or q.role == "LowerBody" or q.role == "UpperBody" then
            local any = r.n > 0 and isValid(r.q[1].e)
            log("[Horse] " .. (any and "its rider came apart" or "its rider is gone"))
            if any then K.release(-S.face * 1.5, 2) else S.rider = nil; S.off = nil; book()[tostring(r.rid)] = nil end
            return false
        end
        return true
    end
    -- its near leg, near arm and pelvis go in front of the horse; its legs stop bumping into things (three parts a tick)
    local function dress(r)
        for _ = 1, 3 do
            r.i = r.i + 1
            local q = r.q[r.i]
            if not q then return end
            local o = q.role and CONFIG.RIDER_ORDER[q.role]
            if o and q.ord then q.front = true; call(q.e, "setSortingLayer", S.layer or "Default", o) end
            if q.role and LEG_PARTS[q.role] then q.noCol = true; call(q.e, "setCollisionEnabled", 0) end
        end
    end
    -- if the game would ever not hold frozen parts where they are put, the rider is held by its trunk's speed instead
    local function heldStep(r)
        poseSeat(r)
        local fs = S.H.fs or S.face
        local f = (fs >= 0) and 1 or -1
        local X, Y = K.seatPos()
        local W = S.walker
        for i = 1, 3 do
            local q = r.by[ROLES[i]]
            if q then
                local x, y = getPos(q.e)
                local t = RT[ROLES[i]]
                if x then
                    local tx, ty = X + f * r.s * t[1], Y + r.s * t[2]
                    setVel(q.e, (W and W.vx or 0) + clamp((tx - x) * 16, -16, 16), (W and W.vy or 0) + clamp((ty - y) * 16, -16, 16) + 0.3)
                end
            end
        end
    end
    function K.rideStep()
        K.offStep()
        local r = S.rider
        if not r or not S.H then return end
        if r.st == "take" then takeStep(r); return end
        if not check(r) then return end
        if S.t >= (r.bookT or 0) then
            r.bookT = S.t + 0.5
            if r.book then r.book.t, r.book.flip = S.t, r.flip end
            S.noMount[r.rid] = nil
        end
        if r.st == "climb" then
            local k = (S.t - r.t1) / r.climb
            if k > 0.45 then dress(r) end
            if not r.whole then poseSeat(r) end
            if k >= 1 then
                if r.i < r.n then k = 1 else
                    r.st, r.t1 = "ride", S.t
                    place(r)
                    S.H.bob = S.H.bob - 0.05            -- the horse gives a little under it
                    if S.A.x then K.dustAt(S.A.x, S.A.y + 0.1, 2) end
                    playCues(CONFIG.CUE_HOOF)
                    log("[Horse] the rider is in the saddle")
                    return
                end
            end
            k = clamp(k, 0, 1)
            place(r, K.smooth01(k), r.arc * sin(pi * k))
            return
        end
        if r.st == "off" then
            local k = clamp((S.t - r.t1) / CONFIG.GET_OFF_TIME, 0, 1)
            face(r, r.own)
            poseStand(BD.stand)
            local e = K.smooth01(k)
            local X, Y = K.seatPos()
            local gx, gy = X - r.fx, Y - r.fy                 -- how far the horse has gone since
            for i = 1, r.n do
                local q = r.q[i]
                local t = RT[q.role]
                local x1, y1 = q.x0 + gx, q.y0 + gy
                if k >= 1 then q.px, q.pa = nil, nil end       -- (the last time exactly: its joints are at rest when it is let go)
                put(q, x1 + (X + r.own * r.s * t[1] - x1) * e, y1 + (Y + r.s * t[2] - y1) * e, q.a0 - wrapDeg(q.a0) * e)
            end
            if k >= 1 then K.release(r.throwX, r.throwY); playCues(CONFIG.CUE_LAND) end
            return
        end
        -- riding
        if r.R.dead then K.dismount("it died", true); return end
        if r.held then heldStep(r); return end
        -- are its parts really where they were put? (asked for its hips, twice a second at first, then now and then)
        local hip = r.by.LowerBody
        if hip and S.t >= (r.askT or r.t1 + 0.3) then
            r.askT = S.t + ((S.t - r.t1 < 3) and 0.25 or 1.5)
            local x, y = getPos(hip.e)
            if x and hip.px then
                r.err = sqrt((x - hip.px) ^ 2 + (y - hip.py) ^ 2)
                r.bad = (r.err > 0.3) and r.bad + 1 or 0
                if not r.told then r.told = true; log(string.format("[Horse] riding: its hips are %.2f m from where they belong", r.err)) end
                if r.bad >= 4 then
                    log("[Horse] its rider does not keep still: held by its trunk instead")
                    r.held = true
                    for i = 1, r.n do call(r.q[i].e, "freeze", 0) end
                    return
                end
            end
        end
        if not r.whole then poseSeat(r) end
        place(r)
    end
end

---------------------------------------------------------------------
-- 11. WHO GETS ON: MOUNT, a tap of your finger, a living that touches the horse or is dropped on its back
---------------------------------------------------------------------
-- the best living to ride: the nearest whole one (one that is surely dead only if there is nobody else)
function K.nearestToSeat(range)
    local sx, sy = K.seatPos()
    if not sx then return nil end
    local best, bc, bd = nil, 1e9, nil
    for _ = 1, 4 do                                       -- (one that turns out to be dead now is passed over)
        best, bc, bd = nil, 1e9, nil
        for rid, R in pairs(S.life.roots) do
            if R.x and not R.gone and not R.piece and not K.isRider(rid) then
                local d = sqrt((R.x - sx) ^ 2 + (R.y - sy) ^ 2)
                local c = d + (R.dead and 1000 or 0)
                if d < range and c < bc then best, bc, bd = R, c, d end
            end
        end
        if not best or best.dead or K.vitalNow(best) then break end
    end
    return best, bd
end
-- a melon made by the chip (its first rider, or when MOUNT finds nobody on the whole map)
function K.makeRider(why)
    if not (spawn and spawn.create) or not S.A.x then return false end
    local sx, sy = K.seatPos()
    if not sx then return false end
    BUD.n = BUD.n + 1
    local ok, req = pcall(spawn.create, CONFIG.MELON_ALIAS, sx - S.face * 0.4, sy + 1.3)
    if ok then S.riderReq, S.riderReqT, S.riderWhy = tostring(req), S.t, why
    else log("[Horse] spawn.create failed: " .. tostring(req)) end
    return ok
end
function K.mountPressed()
    if S.rider then K.dismount("MOUNT pressed"); return end
    if S.dead then S.why = "the horse is down: press RESET"; log("[Horse] " .. S.why); playCues(CONFIG.CUE_SNORT); return end
    if S.call or S.seek then return end
    playCues(CONFIG.CUE_NEIGH)
    if S.A.x and S.H then K.dustAt(S.A.x, S.A.y + 0.1, 1) end
    local R, d = K.nearestToSeat(CONFIG.MOUNT_RANGE)
    if R and not R.dead then
        S.call = { R = R, t0 = S.t }
        log(string.format("[Horse] MOUNT: a living %.1f m away%s", d, d > CONFIG.MOUNT_NEAR and ": it trots over to it" or ""))
    else
        S.seek = { t0 = S.t, R = R }
        S.life.mapAsk = true
        log("[Horse] MOUNT: nobody near: it looks over the whole map")
    end
end
-- on its way to the living it was called for (the speed it wants, or nil when it is not going anywhere by itself)
function K.callStep()
    S.callV = nil
    local Q = S.seek
    if Q then
        local R = K.nearestToSeat(CONFIG.MOUNT_RANGE)
        if R and not R.dead then S.seek, S.call = nil, { R = R, t0 = S.t }
        elseif S.t - Q.t0 > CONFIG.CALL_SEEK then
            S.seek = nil
            if R then S.call = { R = R, t0 = S.t }
            elseif K.makeRider("the new rider gets on") then log("[Horse] nobody on the map: a melon is made to ride it")
            else S.why = "nothing alive to ride"; log("[Horse] " .. S.why) end
        end
        return
    end
    local C = S.call
    if not C then return end
    local R = C.R
    if S.rider or S.dead then S.call = nil; return end
    if R.gone or not S.life.roots[R.rid] then S.call = nil; S.seek = { t0 = S.t }; S.life.mapAsk = true; return end
    if S.act then return end
    local sx, sy = K.seatPos()
    if not sx then return end
    local dx, dy = R.x - sx, R.y - sy
    if (abs(dx) <= CONFIG.MOUNT_NEAR and abs(dy) < 3) or S.t - C.t0 > CONFIG.CALL_TIME then
        S.call = nil
        if not K.mount(R, "a living gets on") then log("[Horse] MOUNT: that living cannot be held yet: try again in a moment") end
        return
    end
    if abs(dx) > CONFIG.MOUNT_NEAR then S.callV = clamp((abs(dx) - CONFIG.MOUNT_NEAR * 0.7) * 2.5, 0.8, CONFIG.CALL_SPEED) * ((dx > 0) and 1 or -1) end
end
-- the horse's solid body in the world: how far a point is outside it (sideways, up)
local function outside(x, y)
    local B, Z = CONFIG.HULL_BOX, CONFIG.HORSE_SIZE
    local cx, cy = K.toWorld(S.H, B[1], CONFIG.BODY_Y + B[2])
    return abs(x - cx) - B[3] * Z * 0.5, abs(y - cy) - B[4] * Z * 0.5, y - cy
end
-- a living that touches the horse climbs on; so does one that you drop on its back. (Not while it kicks, rears or runs:
-- then it is knocked over instead; and one that just got off has to go away from it first.)
function K.touchStep()
    local q = S.touchQ
    local id = nil
    if q[1] ~= nil then id = idOf(q[1]); removeAt(q, 1) end
    if S.rider or S.dead or S.act or S.call or S.seek or S.riderPend or not (S.H and S.A.x) then return end
    local slow = abs(S.walker and S.walker.vx or 0) < CONFIG.CANTER_FROM
    if id and slow and CONFIG.TOUCH_MOUNT and not S.own[id] and not K.isDeviceId(id) then
        local rid = rootIdOf(id)
        local N = rid and S.noMount[rid]
        if rid and not S.own[rid] and not (N and S.t < N.t) then
            local R = S.life.roots[rid]
            if not R then
                local c, parts = K.classify(rid, false)
                if c == "living" then R = K.addLiving(rid, parts, "it touched the horse") end
            end
            if R and not R.piece and K.mount(R, "a living touched the horse and climbs on") then return end
        end
    end
    if S.frame % 6 ~= 0 then return end
    local sx, sy = K.seatPos()
    local T = CONFIG.TOUCH_NEAR
    for rid, R in pairs(S.life.roots) do
        if R.x and not R.gone and not R.piece then
            local ox, oy, up = outside(R.x, R.y)
            local N = S.noMount[rid]
            if N then
                if ox > 0.9 or oy > 1.6 then N.left = true end
                if N.left and S.t >= N.t then S.noMount[rid] = nil; N = nil end
            end
            if not N and not R.dead then
                local onBack = CONFIG.AUTO_MOUNT and up > 0 and ox < 0 and R.y < sy + 1.5
                local atSeat = CONFIG.AUTO_MOUNT and (R.x - sx) ^ 2 + (R.y - sy) ^ 2 < CONFIG.AUTO_MOUNT_DIST ^ 2
                local touching = CONFIG.TOUCH_MOUNT and slow and ox < T + 0.12 and oy < T
                if onBack or atSeat or touching then
                    K.mount(R, (onBack or atSeat) and "a living landed on its back" or "a living touched the horse and climbs on")
                    return
                end
            end
        end
    end
end
-- YOUR FINGER: a short tap on the horse = MOUNT; dragging the rider away takes it off. (Not while a button or the stick is
-- used: those lie over the picture.)
do
    local F = { down = false }
    local function fingerDown()
        BUD.n = BUD.n + 1
        local ok, d = pcall(input.pointerDown)
        return ok and (d == true or (type(d) == "number" and d ~= 0))
    end
    local function fingerPos()
        BUD.n = BUD.n + 1
        local ok, x, y = pcall(input.pointerPos)
        if not ok then return nil end
        if type(x) == "table" then x, y = x.x or x[1], x.y or x[2] end
        if fin(x) and fin(y) then return x, y end
        return nil
    end
    local function padBusy()
        if abs(S.joyX) + abs(S.joyY) > 0.01 then return true end
        for i = 1, seqLen(CONFIG.BUTTON_ORDER) do if S.buttons[CONFIG.BUTTON_ORDER[i]] then return true end end
        if input.isOverUI then local ok, o = pcall(input.isOverUI); if ok and truthy(o) then return true end end
        return false
    end
    function K.fingerStep()
        if S.frame % 2 ~= 0 or type(input) ~= "table" or not input.pointerDown or not input.pointerPos or not (S.H and S.A.x) then return end
        local dn = fingerDown()
        if dn then
            local x, y = fingerPos()
            if not F.down then
                F.down, F.t0, F.pad, F.on = true, S.t, padBusy(), nil
                F.x0, F.y0, F.x, F.y = x, y, x, y
                if x then
                    local sx, sy = K.seatPos()
                    local ox, oy = outside(x, y)
                    if S.rider and S.rider.st == "ride" and abs(x - sx) < 0.35 and y > sy - 0.1 and y < sy + 0.8 * S.rider.s then F.on = "rider"
                    elseif ox < 0.25 and oy < 0.3 then F.on = "horse" end
                end
            else
                if x then F.x, F.y = x, y end
                if not F.pad and S.frame % 4 == 0 then F.pad = padBusy() end
                if F.on == "rider" and not F.pad and F.x0 and S.rider then
                    local dx, dy = F.x - F.x0 - (S.walker and S.walker.vx or 0) * (S.t - F.t0), F.y - F.y0
                    if sqrt(dx * dx + dy * dy) > CONFIG.PULL_OFF_DIST then F.on = nil; K.dismount("you pulled it off", true, (dx >= 0) and 1 or -1) end
                end
            end
        elseif F.down then
            F.down = false
            if F.on == "horse" and not F.pad and not S.rider and CONFIG.TAP_MOUNT and S.t - F.t0 < 0.4 and F.x0
               and abs(F.x - F.x0) + abs(F.y - F.y0) < 0.35 and S.t - (S.padT or -9) > 0.4 then
                log("[Horse] tapped")
                K.mountPressed()
            end
        end
    end
end
-- the first rider: taken back after a restart, or a melon the chip makes once
function K.riderEnsure()
    local P = S.riderPend
    if P then
        if S.rider then S.riderPend = nil; return end
        if S.frame % 6 ~= 0 then return end
        if not isValid(P.e) then S.riderPend = nil; return end
        local rid, parts = collectParts(P.e, CONFIG.MAX_PARTS)
        local known = 0
        for i = 1, seqLen(parts) do if K.roleOf(parts[i]) then known = known + 1 end end
        if known >= 14 or S.t - P.t > CONFIG.RIDER_PARTS_WAIT then
            S.riderPend = nil
            local R = S.life.roots[rid] or K.addLiving(rid, parts, "made by the horse")
            if R then R.parts, R.byw = parts, nil end
            if not (R and K.mount(R, P.why or "its first rider gets on")) then log("[Horse] the new melon cannot be held (" .. seqLen(parts) .. " parts)") end
        end
        return
    end
    if S.riderReq and S.t - S.riderReqT > CONFIG.RIDER_SPAWN_RETRY then S.riderReq = nil; S.lateReq = (S.lateReq or 0) + 1 end
    if S.riderDone or S.rider or S.riderReq or not S.H then return end
    if not S.adoptT then S.adoptT = S.t + 2.5 end
    if S.t < S.adoptT then return end
    if not S.adoptDone then
        S.adoptDone = true
        local T = K.riderBook()
        for k, B in pairs(T) do
            if type(B) == "table" and B.key ~= S.key and fin(B.t) and abs(S.t - B.t) > 1.2 then
                local id = tonumber(k)
                local e = id and ent(id)
                if e and isValid(e) then
                    local rid, parts = collectParts(e, CONFIG.MAX_PARTS)
                    local R = S.life.roots[rid] or K.addLiving(rid, parts, "its rider from before the restart")
                    if R and K.mount(R, "restarted: its rider is taken back", B) then S.riderDone = true; return end
                end
            end
        end
    end
    if not CONFIG.SPAWN_RIDER or not (spawn and spawn.create) then S.riderDone = true; return end
    S.riderTries = (S.riderTries or 0) + 1
    if S.riderTries > CONFIG.RIDER_SPAWN_TRIES then
        S.riderDone = true
        log("[Horse] the game did not give it a rider: touch the horse with a living, or press MOUNT")
        return
    end
    K.makeRider("its first rider gets on")
end
-- the melon the chip asked for has appeared: it gets on once all its body parts exist
function K.arrived(requestId, e)
    if K.blockCame(requestId, e) then return end            -- (a new block for itself)
    if not e or not S.riderReq or tostring(requestId) ~= S.riderReq or not isValid(e) then return end
    S.riderPend, S.riderReq, S.riderDone = { e = e, t = S.t, why = S.riderWhy }, nil, true
end

---------------------------------------------------------------------
-- 12. ITS SOLID BODY AND HEALTH: an invisible block the size of its trunk is put on the drawn body (things bump into it
--     and can land on it). What hits that block hurts the horse. The game tells it in two ways: one of its own Damage
--     Sensors watches the block and counts up, and the block's own health goes down. Some weapons show in one, some in the
--     other, many in both: so a hit counts once, as the bigger of the two. The block is filled up again, so it does not
--     break. Whoever climbs on, leans on the horse or is pushed along by it does not hurt it (HIT_TOUCH).
---------------------------------------------------------------------
do
    local function pinRead(name) return inputs.num[name] end
    local function pin(name)
        BUD.n = BUD.n + 1
        local ok, v = pcall(pinRead, name)
        if ok and fin(v) then return v end
        return nil
    end
    -- the first look at a block: its health is filled up as far as the game allows. (The game counts the health of some
    -- blocks from 0 to 1 and of others to 100 or more: "unit" makes both the same damage)
    local function firstLook(e, B, hp)
        local U = S.hpUnit
        if not U then
            local whole = (hp > 0) and hp or 100
            U = { unit = (whole < 20) and 100 / whole or 1, full = (whole < 20) and whole * 1000 or 100000 }
            S.hpUnit = U
        end
        BUD.n = BUD.n + 1
        ecall(e, "setHealth", U.full)
        local h2 = call(e, "getHealth")
        B.base = (fin(h2) and h2 > hp) and h2 or hp
        B.last = fin(h2) and h2 or hp
    end
    -- what a block's own health has lost since the last look (and it is filled up again)
    local function blockLost(e, B)
        local hp = call(e, "getHealth")
        if not fin(hp) then return 0 end
        if B.last == nil then firstLook(e, B, hp); return 0 end
        if hp >= B.last - 0.002 / S.hpUnit.unit then B.last = hp; return 0 end
        local lost = (B.last - hp) * S.hpUnit.unit
        BUD.n = BUD.n + 1
        ecall(e, "setHealth", B.base)
        local h2 = call(e, "getHealth")                     -- (what it really is now: the next look counts from there)
        B.last = fin(h2) and h2 or hp
        return lost
    end
    -- is a living (its rider too) or a thing right next to its body?
    local function touched(Hh)
        if S.rider or not Hh.x then return true end
        local B, Z = CONFIG.HULL_BOX, CONFIG.HORSE_SIZE
        local hw, hh = B[3] * Z * 0.5 + 0.1, B[4] * Z * 0.5 + 0.1
        local _, n = K.bodiesIn(Hh.x, Hh.y, hw, hh, 1)
        if n == 0 then _, n = K.objsIn(Hh.x, Hh.y, hw, hh, 1) end
        return n > 0
    end
    -- how hard its body was hit since the last look
    local function readHit(Hh)
        local B, t = Hh.hp, S.t
        local grow, taps = 0, 0
        local a, h = pin(CONFIG.HULL_DAMAGE), pin(CONFIG.HULL_HITS)
        if a then if B.dm and a > B.dm then grow = a - B.dm end; B.dm = a end
        if h then if B.hits and h > B.hits then taps = h - B.hits end; B.hits = h end
        local lost = blockLost(Hh.e, B)
        -- (the hit going on now: by the sensor (sa), by its health (sb), and how much of that has counted (used))
        if grow > 0 or lost > 0 or taps > 0 then B.wT = t
        elseif t - B.wT > 0.7 then B.sa, B.sb, B.used = 0, 0, 0; return 0 end
        B.sa, B.sb = B.sa + grow, B.sb + lost
        local dmg = max(B.sa, B.sb) - B.used
        if dmg <= 0 and taps <= 0 then return 0 end
        local fast = S.walker and abs(S.walker.vx) > 3.5
        local per = dmg / max(1, taps)                      -- (a body that rubs against it makes many small hits: each one counts)
        local least = fast and CONFIG.HIT_TOUCH or 0
        if per < CONFIG.HIT_RUN and touched(Hh) then least = fast and CONFIG.HIT_RUN or CONFIG.HIT_TOUCH end
        if t < S.hitFrom or t - S.ramT < 0.3 or per < least or K.burnt(Hh, Hh.e, dmg) then
            B.used = max(B.sa, B.sb)                        -- (its own doing, only a touch, or a burn: not counted)
            return 0
        end
        if dmg >= CONFIG.HIT_IGNORE then
            B.used = B.used + dmg
            S.realHit = true
            return min(dmg, CONFIG.HIT_MOST)
        end
        -- hits, but the game gives no damage for them: they count a little, until it has shown once that it does give damage
        if taps > 0 and not S.realHit and t - B.tapT > 0.4 then
            B.tapT = t
            B.used = B.used + CONFIG.HIT_LEAST
            return CONFIG.HIT_LEAST
        end
        return 0
    end
    function K.horseHurt(dmg, x, y)
        if S.dead or not fin(dmg) or dmg <= 0 then return end
        dmg = dmg * CONFIG.HURT_SCALE
        S.hp = max(0, S.hp - dmg)
        S.hurtT, S.hurtK = S.t, clamp(dmg / 60, 0.4, 1.5)
        S.lastHurtT = S.t
        if x then K.bleed(x, y, clamp(floor(dmg / 15) + 1, 1, 5), (math.random() < 0.5) and -1 or 1) end
        if S.t - (S.neighT or -9) > 0.5 then S.neighT = S.t; playCues(CONFIG.CUE_NEIGH) end
        if S.t - (S.hurtLogT or -9) > 1 then
            S.hurtLogT = S.t
            log(string.format("[Horse] hurt: -%d (health %d/%d)", floor(dmg + 0.5), floor(S.hp + 0.5), CONFIG.HEALTH))
        end
        if S.hp <= 0 then
            S.dead = true
            S.act, S.gallop, S.call, S.seek = nil, false, nil, nil
            K.dismount("the horse fell", true)
            playCues(CONFIG.CUE_HIT)
            log("[Horse] the horse is down: press RESET to get it up")
        end
    end
    function K.hullInit()
        if S.hull then return S.hull end
        if S.t < (S.hullT or 0) then return nil end
        S.hullT = S.t + 1
        local id = devId(CONFIG.HULL_INPUT)
        local e = id and ent(id)
        if not (e and isValid(e)) then
            if S.hullHad then K.blockAsk("hull") end        -- (it was destroyed: a new one, and the sensor will watch that one)
            return nil
        end
        return K.hullTake(e)
    end
    function K.hullTake(e)
        S.own[e._id] = true
        S.hullHad = true
        local Z, B = CONFIG.HORSE_SIZE, CONFIG.HULL_BOX
        K.sizeBlock(e, B[3] * Z, B[4] * Z)
        BUD.n = BUD.n + 6
        ecall(e, "setVisible", 0); ecall(e, "setColor", 1, 1, 1, 0); ecall(e, "setDraggable", 0)
        ecall(e, "setGravityScale", 0); ecall(e, "freeze", 1); ecall(e, "setCollisionEnabled", 1)
        S.hull = { e = e, solid = true, hp = { sa = 0, sb = 0, used = 0, wT = -9, tapT = -9 } }
        S.hitFrom = max(S.hitFrom, S.t + 1)
        log("[Horse] its solid body is ready")
        K.touchSense(e, "body")
        return S.hull
    end
    function K.hullStep()
        local Hh = K.hullInit()
        local H, W = S.H, S.walker
        if not (H and W and S.A.x) then return end
        if Hh then
            local B = CONFIG.HULL_BOX
            local x, y = K.toWorld(H, B[1], CONFIG.BODY_Y + B[2])
            if S.frame % CONFIG.HULL_EVERY == 0 then
                -- (a little ahead of the drawing when it moves, because it is not placed every tick)
                local px = x + W.vx * S.dt * 0.5 * (CONFIG.HULL_EVERY - 1)
                -- (and once a second anyway, in case something moved it)
                if not Hh.x or abs(px - Hh.x) + abs(y - Hh.y) > 0.008 or S.t >= (Hh.againT or 0) then
                    Hh.x, Hh.y, Hh.againT = px, y, S.t + 1
                    call(Hh.e, "setPosition", px, y)
                end
                local a = S.face * H.pitch
                if not Hh.a or abs(a - Hh.a) > 1 then Hh.a = a; call(Hh.e, "setAngle", a) end
            end
            if Hh.solid == S.dead then Hh.solid = not S.dead; call(Hh.e, "setCollisionEnabled", Hh.solid and 1 or 0) end
            if S.frame % 4 == 1 then
                local dmg = readHit(Hh)
                if dmg > 0 then K.horseHurt(dmg, x, y) end
            end
            if S.frame % 20 == 14 and not isValid(Hh.e) then
                S.hull = nil
                K.blockAsk("hull")
                log("[Horse] its solid body was destroyed: making a new one")
            end
            if S.t >= (Hh.okT or 0) then
                Hh.okT = S.t + 1
                local sensor = devId(CONFIG.HULL_SENSOR)
                if sensor and mechanic and mechanic.getActivation then
                    BUD.n = BUD.n + 1
                    local ok, v = pcall(mechanic.getActivation, sensor)
                    if ok and (v == 0 or v == false) then mact(sensor, true) end        -- (somebody switched it off)
                end
            end
        end
        -- the feet block can be hit too
        if S.frame % 4 == 3 then
            local lost = blockLost(W.e, W.hp)
            local own = S.t < S.hitFrom or S.t - S.landT < 0.4 or S.air or abs(W.vx) > 3.5     -- (landing and running are no hits)
            if lost >= CONFIG.HIT_TOUCH and not own and not K.burnt(W, W.e, lost) then K.horseHurt(min(lost, CONFIG.HIT_MOST), W.x, W.y) end
        end
        -- getting better slowly when left alone
        if not S.dead and S.hp < CONFIG.HEALTH and S.t - S.lastHurtT > 5 then S.hp = min(CONFIG.HEALTH, S.hp + CONFIG.REGEN * S.dt) end
    end
end

---------------------------------------------------------------------
-- 13. MOVES: kick, rear and stomp, trample. Who is hit is worked out at once; the blows themselves go to the game one body
--     a tick (so a crowd never makes a heavy tick).
---------------------------------------------------------------------
do
    local BLOWS = {}
    function K.blowStep()
        local b = BLOWS[1]
        if not b then return end
        removeAt(BLOWS, 1)
        if b.O then
            K.pushObj(b.O, b.vx, b.vy); S.moved = S.moved + 1
        elseif not b.R.gone and not K.isRider(b.R.rid) then
            K.hurtBody(b.R, b.dmg, b.light)
            K.pushBody(b.R, b.vx, b.vy)
            K.bleed(b.x, b.y, b.light and 1 or 2, S.face)
            if not b.light then K.sparkAt(b.x, b.y, 0.9) end
        end
    end
    local function hitBox(box, dmg, throwX, throwY, objX, objY, label)
        local Z = CONFIG.HORSE_SIZE
        local cx, cy = K.localPoint(box[1], box[2])
        local hw, hh = box[3] * Z, box[4] * Z
        local hits, n = K.bodiesIn(cx, cy, hw, hh, 4)
        for i = 1, n do
            local h = hits[i]
            BLOWS[seqLen(BLOWS) + 1] = { R = h.R, x = h.x, y = h.y, dmg = dmg, vx = throwX, vy = throwY }
        end
        local objs, no = K.objsIn(cx, cy, hw, hh, 8)
        for i = 1, no do BLOWS[seqLen(BLOWS) + 1] = { O = objs[i], vx = objX, vy = objY } end
        if n > 0 or no > 0 then playCues(CONFIG.CUE_HIT) end
        log("[Horse] " .. label .. ": " .. n .. " living, " .. no .. " things")
    end
    local function mayStart(name)
        if S.dead then S.why = "the horse is down: press RESET"
        elseif S.act then S.why = "busy"
        elseif S.air then S.why = "it is in the air"
        elseif S.t < S.cd[name] then S.why = name .. " is not ready yet"
        else S.why = name; return true end
        return false
    end
    function K.startKick()
        if not mayStart("kick") then return end
        S.act = { kind = "kick", t0 = S.t, hit = false }
        S.kicks = S.kicks + 1
        playCues(CONFIG.CUE_KICK)
    end
    function K.startRear()
        if not mayStart("rear") then return end
        S.act = { kind = "rear", t0 = S.t, hit = false }
        S.rears = S.rears + 1
        playCues(CONFIG.CUE_NEIGH)
    end
    function K.actStep()
        K.blowStep()
        local a = S.act
        if not a then return end
        local t = S.t - a.t0
        if a.kind == "kick" then
            if not a.hit and t >= CONFIG.KICK_HIT then
                a.hit = true
                local B, T, O = CONFIG.KICK_BOX, CONFIG.KICK_THROW, CONFIG.OBJ_THROW
                hitBox(B, CONFIG.KICK_DAMAGE, -S.face * T[1], T[2], -S.face * O[1], O[2], "kick")
                local hx, hy = K.localPoint(B[1] + 0.4, B[2])
                K.ringAt(hx, hy, 0.3, 1.3, CONFIG.BOLT_COL)
                K.dustAt(hx, S.A.y + 0.1, 2)
            end
            if t >= CONFIG.KICK_TIME then S.act = nil; S.cd.kick = S.t + CONFIG.KICK_COOLDOWN end
        elseif a.kind == "rear" then
            if not a.hit and t >= CONFIG.REAR_DOWN + 0.12 then
                a.hit = true
                local B, T, O = CONFIG.STOMP_BOX, CONFIG.STOMP_THROW, CONFIG.OBJ_THROW
                hitBox(B, CONFIG.STOMP_DAMAGE, S.face * T[1], T[2], S.face * O[1] * 0.8, O[2], "stomp")
                local hx, hy = K.localPoint(CONFIG.FRONT_AT[1] + 0.3, 0.05)
                K.ringAt(hx, hy, 0.35, 1.8, CONFIG.BOLT_COL)
                K.dustAt(hx, hy, 4)
                playCues(CONFIG.CUE_STOMP)
            end
            if t >= CONFIG.REAR_TIME then S.act = nil; S.cd.rear = S.t + CONFIG.REAR_COOLDOWN end
        else S.act = nil end
    end
    -- running into livings at a gallop knocks them over
    function K.trampleStep()
        local W = S.walker
        if not W or S.air or S.act or S.dead or abs(W.vx) < CONFIG.TRAMPLE_SPEED or S.frame % 3 ~= 0 then return end
        local B, Z = CONFIG.TRAMPLE_BOX, CONFIG.HORSE_SIZE
        local cx, cy = K.localPoint(B[1], B[2])
        local hits, n = K.bodiesIn(cx + W.vx * 0.05, cy, B[3] * Z, B[4] * Z, 3)
        for i = 1, n do
            local h = hits[i]
            local rid = h.R.rid
            if S.t - (S.trampled[rid] or -99) > 0.7 then
                S.trampled[rid], S.ramT = S.t, S.t
                local T = CONFIG.TRAMPLE_THROW
                BLOWS[seqLen(BLOWS) + 1] = { R = h.R, x = h.x, y = h.y, dmg = CONFIG.TRAMPLE_DAMAGE, light = true, vx = S.face * T[1] + W.vx * 0.4, vy = T[2] }
                playCues(CONFIG.CUE_HIT)
                log("[Horse] trampled a living")
            end
        end
    end
end

---------------------------------------------------------------------
-- 14. MOVING: the stick walks it (further = faster), turns it, and jumps; landing and falling
---------------------------------------------------------------------
function K.jump()
    local W = S.walker
    if not W then return end
    if S.dead then S.why = "the horse is down: press RESET"; return end
    if S.air then S.why = "it is already in the air"; return end
    if S.act then S.why = "busy"; return end
    setVel(W.e, W.vx, CONFIG.JUMP_SPEED); W.vy = CONFIG.JUMP_SPEED
    S.air, S.jumpT, S.falling = true, S.t, false
    S.jumps = S.jumps + 1
    playCues(CONFIG.CUE_JUMP)
    K.dustAt(S.A.x, S.A.y + 0.1, 3)
    S.why = "jump"
end
function K.moveStep()
    local W = S.walker
    -- in the air: falling off something, or a jump; landing is when a fall stops
    if W.vy < -2.5 then S.air, S.falling = true, true end
    if S.air and W.vy < -0.8 then S.falling = true end
    if S.air and S.falling and abs(W.vy) < 0.5 and S.t - S.jumpT > 0.2 then
        S.air, S.falling, S.landT = false, false, S.t
        playCues(CONFIG.CUE_LAND)
        K.dustAt(S.A.x, S.A.y + 0.1, 4)
    end
    if S.air and S.t - S.jumpT > 4 and abs(W.vy) < 0.5 then S.air, S.falling = false, false end
    K.callStep()
    -- the stick (it always comes first; without it the horse trots to the living it was called for)
    local top = S.gallop and CONFIG.GALLOP_SPEED or CONFIG.TROT_SPEED
    if S.hp < CONFIG.HEALTH * CONFIG.LIMP_BELOW then top = top * CONFIG.LIMP_SPEED end
    local want = 0
    if not S.dead then
        if abs(S.joyX) >= CONFIG.JOY_DEAD then want = S.joyX * top elseif S.callV then want = S.callV end
    end
    if want ~= 0 then
        local f = (want > 0) and 1 or -1
        if f ~= S.face and not S.act then
            S.face = f
            K.dustAt(S.A.x, S.A.y + 0.1, 1)
        end
    end
    local up = S.joyY > CONFIG.JOY_JUMP
    if up and not S.joyUp then K.jump() end
    S.joyUp = up
    if S.act then want = 0 end
    K.walkerDrive(want)
end
function K.resetAll()
    local W = S.walker
    S.act, S.air, S.falling, S.call, S.seek = nil, false, false, nil, nil
    S.cd.kick, S.cd.rear = 0, 0
    if W then
        local cx, cy = camPos()
        K.walkerPlace(cx + CONFIG.SPAWN_OFFSET[1], cy + CONFIG.SPAWN_OFFSET[2])
        S.ground.ok = false                                 -- (from here on it stands here)
    end
    if S.dead then log("[Horse] it gets up again") end
    S.dead, S.hp, S.hurtT = false, CONFIG.HEALTH, -9
    S.hitFrom = S.t + 1
    S.why = "reset"
    playCues(CONFIG.CUE_SNORT)
    log("[Horse] reset")
end
