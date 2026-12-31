---------------------------------------------------------------------
-- 24c. HIS SECRET WEAPONS: which of them he has, and which one he uses (S.gear: "clone", "bike", or nothing: then he fights with his nine weapons alone). SWITCH goes through his nine weapons and
--      then through the secret ones he has
---------------------------------------------------------------------
do
    local GEARS = { "clone", "bike" }
    local MANY = seqLen(GEARS)
    S.secret = {}                                           -- which of them he has
    for i = 1, MANY do S.secret[GEARS[i]] = CONFIG.OWN[GEARS[i]] and true or false end
    K.gears = GEARS
    -- (what he has won stays in the game's common memory: if you delete him and place him again on the same map he still has it. Should your game not keep it, he has to win it again)
    local function common()
        if type(shared) ~= "table" then return {} end
        if type(shared.outis_secret) ~= "table" then shared.outis_secret = {} end
        return shared.outis_secret
    end
    pcall(function() local was = common(); for i = 1, MANY do if was[GEARS[i]] == true then S.secret[GEARS[i]] = true end end end)
    local function keep(g) common()[g] = S.secret[g] end
    function K.own(g, on) S.secret[g] = on and true or false; pcall(keep, g) end
    -- after the weapon w (or after the secret one he uses now): gives the weapon of the yellow skill, and the secret weapon or nothing
    function K.nextGear(w)
        local at = 0
        if S.gear then for i = 1, MANY do if GEARS[i] == S.gear then at = i end end
        else for i = w + 1, 9 do if K.can(i) then return i, nil end end end
        for i = at + 1, MANY do if S.secret[GEARS[i]] then return w, GEARS[i] end end
        for i = 1, 9 do if K.can(i) then return i, nil end end
        return w, nil
    end
    -- he takes it (nothing: he puts it away). Gives true if that is all there is to do
    function K.setGear(g)
        if g == S.gear then return g ~= nil end
        S.gear = g
        log("[Outis] SWITCH: " .. (g and ("his secret weapon: " .. g) or "his nine weapons"))
        return g ~= nil
    end
end

---------------------------------------------------------------------
-- 24d. NURTURING WAY: HIS MOTORCYCLE. He holds the golden handle down, the black liquid pours out of it and rises under him as a motorcycle; he plugs the handle into its flank, and from then on it is fed
--      from there: it leaks everywhere. S.ride = the ride, one record that is used again and again:
--      p = "call" (he takes the handle out), "pour" (it forms, he gets on), "on" (he drives), "off" (it melts, he gets off); k = how much he sits on it (0..1); g = how much his near hand is at the
--      handle in its flank; q = 0: his foot is on the ground, 1: his feet are on its pegs; h, c = how high its pictures have risen, how much of their colour they have; dip = how far its springs have gone
--      down (pixels); tip = how far its front has come up (degrees); L = he whips
---------------------------------------------------------------------
do
    local MOVE, ROW, REACH, B = K.MOVE, K.ROW, CONFIG.REACH, SHAPE.bike
    local CH, NP = K.chan, K.posed
    local Rd, L = { ang = 0 }, { kind = "lash", n = 8, count = 1, most = 1 }
    Rd.L = L
    local PIC = {}                                          -- its hidden pictures, as long as it is there
    local NAMES = { "bike_r", "bike_f", "leak1", "leak2", "leak3", "leak4", "blow1", "blow2", "blow3" }
    local MID = {}                                          -- where the middle of each picture is, from the point on the ground under him
    for i = 1, seqLen(NAMES) do local E = EFFECT[NAMES[i]]; MID[NAMES[i]] = { B.mid[1] + (E[1] / 2 - E.at[1]) / E.fine, B.mid[2] + (E.at[2] - E[2] / 2) / E.fine } end
    local PXM_ = CONFIG.PX
    local SC = PXM_ / TEXEL / 2
    local function to(p, t0) Rd.p, Rd.p0 = p, t0 or S.t end
    local function ink(x, y, n, dirx, up, size) local wx, wy = K.W(x, y); K.bleed(wx, wy, n, dirx, up, size, K.INK) end

    -- HIS POSE ON IT. RP = the whole pose: one foot on the ground or both on the pegs, bent forward at full speed, his near hand at its grip or at the handle in its flank, and all of him goes down and up
    -- with its springs
    local RP = {}
    local function sit(R)
        local P0, P1, P2, P3 = POSE.rest, POSE.ride, POSE.race, POSE.grab
        local z = easeIO(clamp((abs(S.vx or 0) - 7.5) / 8, 0, 1))
        for i = 1, NP do local n = CH[i]; RP[n] = lerp(lerp(P0[n], P1[n], R.q), P2[n], z) end
        if R.g > 0 then
            for i = 2, 6 do local n = CH[i]; RP[n] = lerp(RP[n], P3[n], R.g) end                       -- (his trunk, his head, his near arm)
            RP.aim = lerp(RP.aim, P3.aim, R.g)
        end
        RP.f1y = RP.f1y + 7 * sin(pi * R.q)
        RP.drop = RP.drop + R.dip + (R.buzz or 0) - (R.hop or 0)
        RP.f1y, RP.f2y = RP.f1y - R.dip * R.q + (R.hop or 0) * 0.8, RP.f2y - R.dip * R.q + (R.hop or 0) * 0.8
    end
    function K.ridePose(R, k)
        sit(R)
        if k >= 1 then
            for i = 1, NP do local n = CH[i]; T[n] = RP[n] end
            T.deep, T.hx, T.reach = 5, 0, nil
            K.flags(); T.quick, T.snap = 1, true
        else
            for i = 1, NP do local n = CH[i]; T[n] = lerp(T[n], RP[n], k) end
            T.deep, T.hx = lerp(T.deep, 5, k), lerp(T.hx or 0, 0, k)
            T.quick = max(T.quick or 1, 3)
            if k > 0.5 then T.pocket, T.open, T.over = nil, nil, nil end
        end
    end

    -- HOW IT MOVES: from the wanted speed to the one it gets (K.walkerDrive asks). If you steer the other way it brakes hard, and only when it is slow enough it turns round. It remembers the wall it has
    -- just run into and stops before it the next time
    function K.steer(R, want)
        local f = S.face
        local v = (S.vx or 0) * f
        local way = (want > 0.1) and 1 or (want < -0.1) and -1 or 0
        R.brake, R.want = false, way
        if R.wall then
            local left = (R.wallX - S.A.x) * R.wall
            if S.t - R.wallT > 3 or left > 9 or left < -0.6 then R.wall = nil
            elseif f == R.wall and way == f and left < 1.50 + v * v / (2 * CONFIG.BIKE_BRAKE) then R.brake, R.wallT = true, (v > 1) and S.t or R.wallT; return 0 end
        end
        if S.t < (R.backT or 0) then R.brake = true; return 0 end                                      -- (thrown back by a wall)
        if way ~= 0 and way ~= f then
            if v > 2.5 then
                R.brake = true
                if v > 6 and not R.skid then R.skid = true; playCues(CONFIG.CUE_SKID); K.dustAt(S.A.x + f * 0.9, S.A.y, 2, 1.3) end
                return 0
            end
            S.face, S.turnT, R.skid = way, S.t, nil
            if L.p then L.dir = way end
        elseif way ~= 0 then R.skid = nil end
        return want
    end
    function K.rideSpeed(vx, want)
        local a = CONFIG.BIKE_ROLL
        if Rd.brake then a = CONFIG.BIKE_BRAKE
        elseif want ~= 0 and (abs(want) > abs(vx) or want * vx < 0) then a = CONFIG.BIKE_GAIN * (1 - 0.5 * clamp(abs(vx) / max(1, CONFIG.BIKE_SPEED[2]), 0, 1)) end
        return vx + clamp(want - vx, -a * S.dt, a * S.dt)
    end

    -- WHOEVER IS IN ITS WAY is run over: from 5 metres a second on
    local function ram(R, v, f)
        local x, y, H = S.A.x, S.A.y, CONFIG.BIKE_RAM
        S.ramT = S.t - 0.05                                 -- (what bumps against him now is his own doing)
        local x0, x1 = x + f * 0.30, x + f * (1.55 + v * 0.02)
        local hits, n = bodiesIn((x0 + x1) / 2, y + 0.75, abs(x1 - x0) / 2, 0.75, 5)
        local done = 0
        for i = 1, n do
            local q = hits[i].R
            if S.t - (q.ramT or -9) > 0.8 and q ~= L.V then
                q.ramT = S.t
                local dmg = min(H[4], H[2] + H[3] * v) * S.F.dmg
                K.hurtBody(q, dmg); K.hitBy(q, dmg)
                if not (q.piece or q.dead) then K.did("ram", 1) end
                K.letGo(q)
                pushBody(q, f * v * CONFIG.BIKE_THROW[1] + f * rand(1, 2.6), CONFIG.BIKE_THROW[3] + v * CONFIG.BIKE_THROW[2] * rand(0.8, 1.2), -0.3)
                local hx, hy = hits[i].x, min(hits[i].y, y + 1.0)
                K.bleed(hx, hy, 1, f, 1.2); K.gore(hx, hy, rand(0.75, 0.95), (f > 0) and 24 or 156)
                if done == 0 then K.star(x + f * 1.35, y + 0.75, 0.9, 0.09); K.sparkAt(x + f * 1.35, y + 0.6, 1.2) end
                done = done + 1
                S.n.rams = (S.n.rams or 0) + 1
            end
        end
        local objs, m = objsIn((x0 + x1) / 2, y + 0.6, abs(x1 - x0) / 2, 0.6, 3)
        for i = 1, m do
            local O = objs[i]
            if S.t - (O.ramT or -9) > 0.6 then
                O.ramT = S.t
                K.hurtObj(O, min(H[4], H[2] + H[3] * v)); K.pushObj(O, f * v * 0.9 + f * 1.5, 1.6 + v * 0.12)
                K.sparkAt(x + f * 1.35, min(max(O.y, y + 0.2), y + 0.9), 1.1)
                done = done + 1
            end
        end
        if done > 0 then
            playCues(CONFIG.CUE_RAM); K.shake(0.12, 0.24); K.kick(-f * 0.10, 0.05)
            R.dipV = R.dipV + 60
            local W = S.walker
            if W then W.vx = W.vx * 0.94; setVel(W.e, W.vx, W.vy) end
        end
        return done
    end

    -- THE WHIP FROM HIS MOTORCYCLE: six moves, each a row of beats (24b) in the poses POSE[20] .. POSE[25]. His far hand never lets go of its grip
    local function lash(ang, high, more) more.ang, more.high = ang, high; return more end
    MOVE[20] = lash(-14, 1.0, { wind = 0.1, stay = 0.08, stop = 0 }); MOVE[21] = lash(-16, 1.0, { wind = 0.1, stay = 0.08, stop = 0 }); MOVE[22] = lash(64, 0.9, { wind = 0.1, stay = 0.08, stop = 0 })
    MOVE[23] = lash(30, 1.0, { wind = 0.1, stay = 0.08, stop = 0 }); MOVE[24] = lash(24, 1.0, { wind = 0.1, stay = 0.08, stop = 0 }); MOVE[25] = lash(10, 0.8, { wind = 0.1, stay = 0.08, stop = 0 })
    local CUE8, WHIP = CONFIG.CUE_SWING[8], WEAPON[8].reach
    -- THE ONE IT HAS CAUGHT is pulled to the place (gx, gy), and the whip is tight between his hand and it
    local function tow(A, d, gx, gy, within)
        local V = A.V
        if not V or V.gone then return nil end
        local vx, vy = K.aimAt(V)
        if not vx then return nil end
        K.letGo(V)
        local most = 34
        pushBody(V, clamp((S.vx or 0) + (gx - vx) / within, -most, most) / 1.15, clamp((gy - vy) / within, -most, most) / 1.15)
        if J.ox then
            local px, py = (vx - S.A.x) * d / PXM_ - J.gx, (vy + 0.1 - S.A.y) / PXM_ - J.gy
            local a = atan2(px, -py) / D2R
            if A.aimed then a = A.aimed + ((a - A.aimed + 180) % 360 - 180) end
            A.aimed, T.aim = a, a
            S.wp.st = 2
            K.stretch(clamp((sqrt(px * px + py * py) - SHAPE.open) / WHIP, 0.25, 1.25) - 1, 0, true)
        end
        return vx, vy
    end
    ROW[20] = {
        -- over his head like a lasso: the loop goes round flat above him (from the side it gets long and short, to the front and to the rear), then it flies forward
        { T = 0.40, to = "wind", soft = true, by = 0.30, whip = 1, cue = { "swish2" }, each = function(A, k)
              local a = k * 3 * pi
              local c = cos(a + pi)
              T.aim = (c > 0) and 92 or 268
              T.arm = T.arm + 5 * sin(a)
              if k > 0.12 and k < 0.92 then S.wp.st = 2; K.stretch(max(0.20, abs(c)) * 0.80 - 1, 0, true) end
              if A.did < 2 and k > 0.5 then A.did = 2; playCues({ "swish2" }) end
          end },
        { T = 0.10, to = "hit", bite = 0.78, hit = 1, one = true, whip = 2, pull = { 0.16, 0.9 }, arc = { 236, 80, 3.95, 0.03, 1.12, true }, cue = CUE8 },
    }
    -- over his head to the rear, onto somebody he has already passed
    ROW[21] = { { T = 0.11, to = "hit", rear = true, bite = 0.80, hit = 1, one = true, whip = 2, pull = { 0.16, 0.9 }, arc = { 118, 264, 3.95, -0.03, 1.12, true }, cue = CUE8 } }
    -- from behind him along the ground and up: whoever stands there flies over him
    ROW[22] = { { T = 0.13, to = "hit", bite = 0.66, hit = 1, one = true, whip = 2, pull = { 0.16, 0.9 }, arc = { 18, 118, 3.80, 0.00, 1.06, true }, cue = CUE8,
        light = function(A, x, y, d) K.embersAt(x + d * 1.9, y + 0.08, 90 - d * 40, 2.2, 0.30, 0.03) end } }
    -- two lashes across: down, and up again
    ROW[23] = {
        { T = 0.10, to = "one", bite = 0.78, hit = 0.5, one = true, pin = 0.30, ang = -28, whip = 2, pull = { 0.16, 0.9 }, arc = { 226, 76, 3.95, 0.03, 1.12, true }, cue = CUE8 },
        { T = 0.13, to = "hit", bite = 0.62, hit = 0.6, one = true, ang = 36, whip = 2, pull = { 0.16, 0.9 }, arc = { 48, 134, 3.80, 0.00, 1.06, true }, cue = CUE8 },
    }
    -- it catches somebody and drags them along behind the motorcycle; then they are thrown over his head to the front
    ROW[24] = {
        { T = 0.10, to = "catch", bite = 0.78, hit = 0.35, one = true, pin = 0.30, whip = 2, pull = { 0.16, 0.9 }, arc = { 228, 80, 3.95, 0.03, 1.12, true }, cue = CUE8 },
        { T = 0.80, to = "drag", need = true, soft = true, by = 0.22, whip = 2, each = function(A, k, d)
              local vx, vy = tow(A, d, S.A.x - d * 2.60, S.A.y + 0.50, (k < 0.3) and 0.10 or 0.06)
              if vx and S.t > (A.dragT or 0) and abs(S.vx or 0) > 3 then A.dragT = S.t + 0.10; K.bleed(vx, vy - 0.3, 1, -d, 0.2); K.smoke(vx, S.A.y + 0.15, 0.8, 0.4, -d * 0.6, nil, 0.7) end
          end },
        -- (over his head, in a half circle, and down on the ground before him: he drives on over it)
        { T = 0.34, to = "hit", need = true, held = true, soft = true, bite = 0.86, hit = 0.75, one = true, whip = 2, push = { 5, 3.5 }, arc = { 276, 70, 3.10, 0.00, 1.10, true }, cue = CUE8,
          each = function(A, k, d)
              if A.did > 1 then return end
              local a = lerp(272, 66, easeIO(clamp(k / 0.86, 0, 1))) * D2R
              tow(A, d, S.A.x + d * 2.55 * sin(a), max(S.A.y + 0.35, S.A.y + 1.15 - 2.35 * cos(a)), 0.045)
          end,
          mark = function(A, x, y, d) local V = A.V; if V and V.x then K.dustAt(V.x, y, 2, 1.5); K.ring(V.x, y + 0.04, 1.6, 0.55, 0, 0.10, 0.22, 0.10, false, 0, d); K.shake(0.12, 0.26) end end },
    }
    -- past his leg to the rear
    ROW[25] = { { T = 0.13, to = "hit", rear = true, bite = 0.62, hit = 1, one = true, whip = 2, pull = { 0.16, 0.9 }, arc = { 22, -80, 3.80, 0.00, 1.02, true }, cue = CUE8,
        light = function(A, x, y, d) K.embersAt(x - d * 1.9, y + 0.08, 90 + d * 40, 2.2, 0.30, 0.03) end } }
    -- how long each of them takes until it hits, in his own time (its first beat that hits)
    local UNTIL = {}
    for m = 20, 25 do
        local u = 0
        for i = 1, seqLen(ROW[m]) do local q = ROW[m][i]; if q.bite then u = u + q.T * q.bite; break end; u = u + q.T end
        UNTIL[m] = u
    end
    local GRAB_T, DRAW_T, BACK_T = 0.09, 0.12, 0.20

    -- whom he can reach when the lash arrives (he drives on meanwhile), and with which move: each one in turn
    local TURNS = { front = 0, rear = 0 }
    local function choose(v, f, fast, held)
        local lists = CONFIG.BIKE_LASHES
        local best, bm, bc, bt = nil, nil, 1e9, nil
        local near_ = 0.55 + 1.35 * clamp(v / 5, 0, 1)      -- (the whip is there before the motorcycle is)
        for way = 1, 2 do
            local name = (way == 1) and "front" or "rear"
            local list, d = lists[name], (way == 1) and 1 or -1
            local n = seqLen(list)
            for j = 1, max(1, n - 1) do                    -- (all but the one he did last: none comes twice in a row)
                local i = (TURNS[name] + j - 1) % n + 1
                local m = list[i]
                local T_ = (held and 0 or GRAB_T) + DRAW_T + UNTIL[m] / fast
                for _, R in pairs(S.life.roots) do
                    if R.x and not R.gone and not R.eaten and not R.dead and not R.piece and abs(R.y - S.A.y - 1.0) < 2.2 then
                        local dx = ((R.x - S.A.x) * f - v * T_) * d
                        if dx > ((way == 1) and near_ or 0.55) and dx < REACH[m] * S.F.reach - 0.45 then
                            local c = dx + j * 0.8 + (way - 1) * 3 - ((R == S.mark) and 1 or 0) + ((S.t - (R.lashT or -9) < 0.7) and 6 or 0)
                            if c < bc then best, bm, bc, bt = R, m, c, name; TURNS.i = i end
                        end
                    end
                end
            end
            if best then break end                          -- (somebody ahead comes first)
        end
        if best then TURNS[bt] = TURNS.i end
        return best, bm
    end
    local function begin(R, m, old)
        L.m, L.R, L.V, L.dir, L.old = m, R, nil, S.face, old
        L.beat, L.did, L.from_, L.to_, L.tilt, L.side, L.px, L.py, L.jab, L.aimed, L.dragT = 1, 0, nil, nil, nil, nil, 0, 0, 0, nil, nil
        L.p, L.p0 = old and "draw" or "grab", S.t
        R.lashT = S.t
        S.wp.px, S.wp.py = 0, 0
        S.n.lashes = (S.n.lashes or 0) + 1
        log("[Outis] on his motorcycle: the whip (move " .. m .. ")")
    end
    local function whipGone() S.wp.st, S.wp.form, S.wp.px, S.wp.py = 0, 1, 0, 0; K.stretch(0, 0) end
    -- from one lash into the next one, or back to the handle: his arm and the whip never make a whole turn for that (an arm that is up comes down in front of him, the whip goes the same way round)
    local function blend(A, B, q)
        K.between(A, B, q, 1)
        local d = (B.arm - A.arm + 1280) % 360 - 200
        T.arm = B.arm - d * (1 - q)
        T.aim = B.aim - ((B.aim - A.aim - d + 1620) % 360 - 180 + d) * (1 - q)
        T.farm = B.farm - ((B.farm - A.farm + 1260) % 360 - 180) * (1 - q)
    end
    local function lashStep(R, v, f)
        local fast = S.F.pace * CONFIG.SPEED
        local q = S.t - L.p0
        if L.p == "grab" then
            -- his hand goes to the handle in the flank
            R.g = easeIO(clamp(q / GRAB_T, 0, 1))
            if q >= GRAB_T then S.plug = nil; L.p, L.p0, L.old = "draw", L.p0 + GRAB_T, POSE.grab; playCues(CONFIG.CUE_TAKE) end
            return
        end
        R.g = 1
        local P1 = POSE[L.m]
        if L.p == "draw" then
            local k = clamp(q / DRAW_T, 0, 1)
            blend(L.old, P1.wind, easeIO(k))
            if L.old == POSE.grab then S.wp.n, S.wp.al, S.wp.st, S.wp.form = 8, 1, 1, k else S.wp.st = 1; K.stretch(-0.35 * sin(k * pi), 0, true) end
            if k >= 1 then S.wp.st, S.wp.form = 1, 1; L.p, L.p0, L.beat, L.did, L.to_ = "row", L.p0 + DRAW_T, 1, 0, "wind" end
        end
        if L.p == "row" then
            S.with = 8
            K.rowStep(L, ROW[L.m], P1, fast)
            S.with = nil
        elseif L.p == "stay" then
            K.between(P1.hit, P1.hit, 1)
            if q >= MOVE[L.m].stay then
                -- somebody else (or the same one again) is within reach: the next lash comes straight out of this one
                local N, m
                if CONFIG.BIKE_WHIP and Rd.p == "on" and S.gear == "bike" then N, m = choose(v, f, fast, true) end
                if N then begin(N, m, P1.hit); return end
                L.p, L.p0 = "back", S.t
            end
        end
        if L.p == "back" then
            -- the whip runs back into the handle, and that goes back into the flank
            q = S.t - L.p0
            local k = clamp(q / BACK_T, 0, 1)
            blend(P1.hit, POSE.grab, easeIO(k))
            if k < 0.7 then S.wp.st, S.wp.al, S.wp.form = 1, 1, 1 - k / 0.7 elseif S.wp.st > 0 then whipGone() end
            if k >= 1 then L.p, L.V = nil, nil; S.plug = 0; R.gT, R.nextT = S.t, S.t + CONFIG.BIKE_WHIP_GAP; playCues(CONFIG.CUE_PLUG, 0.7) end
        end
        T.snap = true
        -- his legs and the height of his body belong to the motorcycle
        T.f1x, T.f1y, T.f1p, T.f2x, T.f2y, T.f2p = RP.f1x, RP.f1y, RP.f1p, RP.f2x, RP.f2y, RP.f2p
        T.drop = T.drop + R.dip + (R.buzz or 0)
    end

    -- ITS PICTURES
    local function fetch()
        for i = 1, seqLen(NAMES) do local n = NAMES[i]; if not PIC[n] then PIC[n] = take(n); if PIC[n] then PIC[n].sx = nil end end end
        for i = 1, 2 do local n = "wheel" .. i; if not PIC[n] then PIC[n] = take("wheel"); if PIC[n] then PIC[n].sx = nil end end end
    end
    local function giveBack() for n, c in pairs(PIC) do give(c); PIC[n] = nil end end
    -- it is gone, and he is on his feet
    local function over(R)
        giveBack()
        if L.p then L.p, L.V = nil, nil; whipGone() end
        S.plug, S.flip, S.ride, S.with = nil, nil, nil, nil
        if R.pool then R.pool = false; K.poolGone() end
        R.p, R.k = nil, 0
    end
    -- it falls apart under him, at once
    function K.rideOver()
        local R = S.ride
        if not R then return end
        if R.p ~= "call" then
            for i = -2, 3 do ink(27 * i, 34 + 8 * (i % 3), 2, nil, 1.2, 0.09) end
            K.dustAt(S.A.x, S.A.y, 1, 1.4); playCues(CONFIG.CUE_OFF)
            S.out = true
        end
        over(R)
    end

    -- WHEN HE GETS ON AND OFF: he has it in his hand as soon as SWITCH says so, unless he is in the middle of something
    function K.gearStep()
        local R = S.ride
        if S.gear ~= "bike" then
            if R and R.p == "call" then over(R) elseif R and R.p == "on" then to("off"); playCues(CONFIG.CUE_OFF); if L.p then R.cut = true end end
            return
        end
        if R or S.down or S.hidden or S.rush or S.air or S.next or (S.act and not S.act.free) or not S.walker then return end
        if not S.cscan.all then S.cscan.lateT = 0; return end               -- (its pictures are not there yet: right away, please)
        if S.act then K.endAct() end
        R = Rd
        R.k, R.g, R.q, R.h, R.c, R.hop, R.dip, R.dipV, R.tip, R.buzz, R.ang = 0, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0
        R.eye, R.eyeT, R.wall, R.backT, R.brake, R.skid, R.want, R.way, R.cut, R.pool, R.gT, R.stillT = nil, nil, nil, nil, false, nil, 0, nil, nil, false, nil, S.t
        R.v0, R.vS, R.stroke, R.dripT, R.puffT, R.nextT, R.beat = 0, 0, 0, 0, 0, S.t + 0.25, 0
        L.p, L.V = nil, nil
        S.ride = R
        to("call", S.t + K.takeOut())
    end

    -- THE RIDE, once in every tick
    function K.rideStep(R)
        local t, dt, x, y, f = S.t, S.dt, S.A.x, S.A.y, S.face
        local v = (S.vx or 0) * f                           -- how quickly it goes forward
        local av = abs(v)
        if R.p == "call" then
            if t < R.p0 then return end
            S.out, S.reach = true, 0
            fetch()
            to("pour")
            playCues(CONFIG.CUE_BIKE)
            K.whirl(CONFIG.BIKE_FORM * 0.7)
            if av < 3 then K.discAt(x + f * 0.22, y + 0.02, 1.35, CONFIG.BIKE_FORM * 1.5) end
        end
        local wq = (av > 1.0 or (R.want or 0) ~= 0) and 1 or 0
        R.q = clamp(R.q + (wq * 2 - 1) * dt / 0.17, 0, 1)
        if R.p == "pour" then
            -- the liquid runs out of the handle; it rises between his legs and takes him up; he plugs the handle in
            local u = clamp((t - R.p0) / CONFIG.BIKE_FORM, 0, 1)
            local a = clamp((u - 0.18) / 0.46, 0, 1)
            local s = 1 - a
            R.h = (u < 0.18) and 0 or max(0.05, 1 - s * s * s * 0.95 + 0.10 * sin(pi * a) * a)
            R.c = clamp((u - 0.55) / 0.35, 0, 1)
            R.k = easeIO(clamp((u - 0.24) / 0.42, 0, 1))
            R.hop = 24 * sin(pi * clamp((u - 0.24) / 0.46, 0, 1))
            R.g = 1
            if u < 0.55 and t > R.dripT then R.dripT = t + 0.03; ink(J.ox or 0, J.oy or 90, 1, 0, -0.9, 0.09) end
            if u >= 0.72 and not S.plug then
                S.plug, R.gT = 0, t
                R.dipV = R.dipV + 150
                playCues(CONFIG.CUE_PLUG)
                local px, py = K.W(B.plug[1], B.plug[2]); K.star(px, py, 0.16, 0.14)
                for i = -1, 2 do ink(34 * i, 30, 1, nil, 0.8, 0.08) end
            end
            if u >= 1 then R.k, R.h, R.c, R.hop = 1, 1, 1, 0; to("on") end
        elseif R.p == "off" then
            -- he pulls the handle out, and it is only liquid again
            local u = clamp((t - R.p0) / CONFIG.BIKE_MELT, 0, 1)
            if R.cut then R.cut = nil; L.p, L.V = nil, nil; whipGone(); S.plug = nil end
            R.g = max(R.g, easeIO(clamp(u / 0.2, 0, 1)))
            if u >= 0.2 then
                S.plug = nil
                R.c = clamp(1 - (u - 0.2) / 0.2, 0, 1)
                local a = clamp((u - 0.28) / 0.6, 0, 1)
                R.h = max(0.04, 1 - a * a)
                R.k = 1 - easeIO(clamp((u - 0.3) / 0.6, 0, 1))
                R.hop = 16 * sin(pi * clamp((u - 0.3) / 0.6, 0, 1))
                if t > R.dripT and u < 0.85 then R.dripT = t + 0.03; ink(rand(-80, 120), 60 * R.h + 8, 1, nil, 0.3, 0.09) end
                if not R.pool and av < 2 then R.pool = true; K.discAt(x + f * 0.22, y + 0.02, 1.3, CONFIG.BIKE_MELT * 1.3) end
            end
            if u >= 1 then R.pool = false; K.poolGone(); over(R); return end          -- (the pool it stood in runs back as well)
        end
        if R.p == "on" then
            -- his hand goes back to its grip
            if L.p then lashStep(R, v, f)
            else
                R.g = R.gT and 1 - easeIO(clamp((t - R.gT) / 0.13, 0, 1)) or 0
                if CONFIG.BIKE_WHIP and t >= R.nextT and S.t - S.painT > 0.12 and abs(S.fs) > 0.95 and S.gear == "bike" then
                    local N, m = choose(v, f, S.F.pace * CONFIG.SPEED, false)
                    if N then begin(N, m, nil) else R.nextT = t + 0.03 end
                end
            end
            if v > CONFIG.BIKE_RAM[1] then ram(R, v, f) end
            -- it has run into something that does not give way: it is thrown back
            if R.v0 > 5 and v < 1.0 and not R.brake and not S.air and t > (R.backT or 0) then
                R.wall, R.wallX, R.wallT, R.backT = f, x, t, t + 0.34
                playCues(CONFIG.CUE_RAM); K.shake(0.16, 0.30); K.dustAt(x + f * 0.9, y, 2, 1.4); K.sparkAt(x + f * 0.7, y + 0.6, 1.4)
                R.dipV = R.dipV + 120
                local W = S.walker
                if W then W.vx = -f * 11.5; setVel(W.e, W.vx, W.vy) end         -- (so far that its front wheel stands before the wall and not in it)
            end
        end
        -- ITS SPRINGS and how its front comes up: it follows how quickly it gets faster or slower
        local acc = clamp((v - R.vS) / max(dt, 0.004), -60, 60); R.vS = v
        local want = (R.p == "on" and not S.air) and clamp(-acc * 0.20, -6.5, 6.5) * ((acc < 0) and 0.45 or 1) * CONFIG.BIKE_LEAN or 0
        R.tip = R.tip + (want - R.tip) * perTick(0.13, dt)
        for _ = 1, 2 do
            local h = dt / 2
            R.dipV = R.dipV - (620 * R.dip + 20 * R.dipV) * h
            R.dip = clamp(R.dip + R.dipV * h, -5, 10)
        end
        if S.air then R.dipV = R.dipV - 160 * dt end        -- (in the air the wheels hang down)
        -- (its engine shakes it, and him, while it stands)
        R.buzz = (R.p == "on" and av < 1.2) and ((floor(t / 0.055) % 2 == 0) and 0.45 or -0.45) or 0
        if S.plug then S.plug = R.dip + R.buzz end
        if abs(R.tip) > 0.25 and R.k >= 1 then
            local F = R.F
            if not F then F = {}; R.F = F end
            local a = R.tip * D2R
            F.a, F.c, F.s, F.h, F.x = R.tip, cos(a), sin(a), B.wheel, (R.tip < 0) and B.rear[1] or B.front[1]
            S.flip = F
        else S.flip = nil end
        R.v0 = v
        if R.p ~= "on" then return end
        -- THE LIQUID: a drop here and there while it stands, and after a moment a pool under it; at speed the wind takes it along
        if t > R.dripT then
            R.dripT = t + CONFIG.BIKE_DRIP[(av > 3) and 2 or 1] * rand(0.6, 1.3)
            if av > 3 then ink(rand(-95, 20), rand(24, 70), 1, -f * 0.6, 0.2, 0.06) else ink(rand(-70, 95), rand(26, 40), 1, 0, -0.5, 0.055) end
        end
        if av < 0.6 and not S.air then
            if not R.pool and t - R.stillT > 0.5 and CONFIG.BIKE_POOL > 0 then R.pool = true; K.poolAt(x + f * 0.24, y - 0.02, CONFIG.BIKE_POOL) end
        else
            R.stillT = t
            if R.pool then R.pool = false; K.poolGone() end
        end
        -- dust behind its rear wheel; it roars up when it shoots off
        if (R.want or 0) ~= 0 and not R.shot and av < 2.5 then R.shot = true; playCues(CONFIG.CUE_REV, CONFIG.BIKE_SOUND * 1.4); K.dustAt(x - f * 0.8, y, 2, 1.2); K.heelAt(f, 1.0, 1) elseif (R.want or 0) == 0 and av < 1 then R.shot = nil end
        if av > 5 and not S.air and t > R.puffT then R.puffT = t + lerp(0.26, 0.15, clamp((av - 5) / 12, 0, 1)); K.smoke(x - f * 0.85, y + 0.12, rand(0.55, 0.85), rand(0.32, 0.5), -f * 1.2, nil, 0.55) end
        -- its engine
        if CONFIG.BIKE_SOUND > 0 and t >= R.stroke then
            local s, C = clamp(av / max(1, CONFIG.BIKE_SPEED[2]), 0, 1), CONFIG.CUE_MOTOR
            R.beat = R.beat + 1
            if av < 1.2 and (R.want or 0) == 0 then
                local one = R.beat % 2 == 0
                playCues(C[one and 1 or 2], CONFIG.BIKE_SOUND * 0.8); R.stroke = t + (one and 0.10 or 0.19)
            else playCues(C[(s > 0.72) and 4 or 3], CONFIG.BIKE_SOUND); R.stroke = t + lerp(0.115, 0.055, s) end
        end
    end

    -- IT IS DRAWN after him: between his two legs, with its wheels turning. What of it is seen also turns like a card with him, leaps with him, comes up with its front
    local function show(n, dx, dy, h, r)
        local c, M = PIC[n], MID[n]
        if not c then return end
        sprColor(c, r, r, r, 1)
        K.lay(c, M[1] + dx, M[2] * h + dy, 0, SC, SC * h)
    end
    function K.drawBike()
        local R = S.ride
        if not R or R.p == "call" then return end
        if S.hidden or S.blank or R.h <= 0 then for _, c in pairs(PIC) do sprHide(c) end; return end
        local h, r, low = R.h, lerp(0.07, 1, R.c), -(R.dip + R.buzz) * R.h
        show("bike_r", 0, low, h, r); show("bike_f", 0, low, h, r)
        -- the wheels: so far as it goes they turn. (Never more than 25 degrees from one picture to the next: they would seem to turn backwards)
        local v = (S.vx or 0) * S.face
        R.ang = (R.ang - clamp(v * S.dt / (B.wheel * PXM_) / D2R, -25, 25)) % 360
        for i = 1, 2 do
            local c, Q = PIC["wheel" .. i], (i == 1) and B.rear or B.front
            if c then sprColor(c, r, r, r, 1); K.lay(c, Q[1], Q[2] * h, (h > 0.95) and R.ang + 31 * i or 0, SC, SC * h) end
        end
        -- the liquid that leaks out of it, and at speed what the wind tears off
        local fast = v > 3 and R.p == "on"
        local n = (h < 0.9 or R.c <= 0) and 0 or fast and 1 or floor(S.t / CONFIG.BIKE_LEAK[1]) % 4 + 1
        for i = 1, 4 do if i == n then show(NAMES[2 + i], 0, low, 1, 1) else sprHide(PIC[NAMES[2 + i]]) end end
        n = fast and floor(S.t / CONFIG.BIKE_LEAK[2]) % 3 + 1 or 0
        for i = 1, 3 do if i == n then show(NAMES[6 + i], 0, low, 1, 1) else sprHide(PIC[NAMES[6 + i]]) end end
    end

    -- AUTO ON THE MOTORCYCLE: he drives through whoever is nearest, well past them, turns round and comes back
    function K.rideMind()
        local R = S.ride
        S.lookAt = nil
        if not R or R.k < 1 then S.wantVx = 0; return end
        local V = K.target(CONFIG.AUTO_SEEK, S.after)
        S.after = V
        if not (V and V.x) or V.dead then K.wander(); R.way = nil; return end       -- (nobody is there: he rolls about slowly)
        local w = R.way or S.face
        if (V.x - S.A.x) * w < -7 then w = -w end
        R.way, S.home = w, S.A.x
        S.wantFace, S.wantVx = w, w * CONFIG.BIKE_SPEED[1]
    end
end
