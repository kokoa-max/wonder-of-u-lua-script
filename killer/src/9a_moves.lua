---------------------------------------------------------------------
-- 20. MOVING: his block gets the speed; and how he is somewhere else in a moment
---------------------------------------------------------------------
do
    local Back, Rush, Goal = { t = nil }, {}, {}
    -- his block is at x1 at once; he is drawn on his way there, for T seconds. ink: only a streak of ink in his shape is seen on the way. If there is no ground, he is put back later
    function K.rushTo(x1, T, ink)
        local Wk = S.walker
        if not (Wk and S.A.x and fin(x1)) then return false end
        if not Back.t then Back.x, Back.y = Wk.x, Wk.y end      -- (several in a row: back to the first one's start)
        Back.t = S.t
        local D = Rush
        D.t0, D.T, D.x0, D.x1, D.dir, D.wind = S.t, max(0.01, T), S.A.x, x1, (x1 >= S.A.x) and 1 or -1, 9
        BUD.n = BUD.n + 1
        ecall(Wk.e, "setPosition", x1, Wk.y + 0.03)
        setVel(Wk.e, 0, 0)
        Wk.x, Wk.vx, Wk.vy, Wk.lastX = x1, 0, 0, nil
        S.rush, S.goal = D, Goal
        Goal.x, Goal.dir, Goal.t, Goal.again = x1, D.dir, S.t, 0
        S.ramT, S.usedT = S.t + 0.2, S.t                    -- (what he runs into now is his own doing)
        S.n.rushes = S.n.rushes + 1
        if ink then S.hidden = true; K.copyAt("c_run", S.A.x, S.A.y, D.dir, T + 0.03, 0.95, 0, true) end
        return true
    end
    -- never to end inside a big thing: past it
    function K.freeSpot(x1, dir)
        for _ = 1, 3 do
            local free = true
            for _, O in pairs(S.life.objs) do
                if O.x and not O.gone and O.r > 0.4 and abs(O.y - S.A.y - 0.6) < O.r + 0.6 and abs(O.x - x1) < O.r + 0.35 then x1 = O.x + dir * (O.r + 0.4); free = false end
            end
            if free then break end
        end
        return x1
    end
    -- after such a jump: is his block really there? (If the game did not do it, he is told once more, then he shoots there.) Is there ground?
    local function rushCheck()
        local Go, Wk = S.goal, S.walker
        if Go and Wk then
            local left = (Go.x - Wk.x) * Go.dir
            if left < 1.0 or S.down or S.t - Go.t > 0.6 then S.goal = nil
            elseif S.t - Go.t > 0.07 + 0.06 * Go.again then
                Go.again = Go.again + 1
                if Go.again == 1 then BUD.n = BUD.n + 1; ecall(Wk.e, "setPosition", Go.x, Wk.y + 0.03); Wk.x = Go.x
                else setVel(Wk.e, Go.dir * 50, 0); return true end
            end
        end
        if Back.t then
            if S.t - Back.t > 3 then Back.t = nil
            elseif Wk and Wk.y < Back.y - CONFIG.DASH_DROP then
                BUD.n = BUD.n + 1
                ecall(Wk.e, "setPosition", Back.x, Back.y + 0.1); setVel(Wk.e, 0, 0)
                Wk.x, Wk.y, Wk.vx, Wk.vy = Back.x, Back.y, 0, 0
                Back.t = nil
                K.copyAt("c_run", S.A.x, S.A.y, S.face, CONFIG.FADE)
                log("[Outis] there was no ground: he is back where he was")
            end
        end
        return false
    end
    function K.moveStep()
        local A, Wk = S.act, S.walker
        if not Wk then return end
        local want = S.wantVx or 0
        if S.down or S.hidden or (A and A.still) then want = 0 end
        -- (a hit that hurts stops him on the spot, unless he is just doing something with a weapon)
        local Rd = S.ride and S.ride.k >= 1 and S.ride or nil                          -- (his motorcycle rolls on)
        local stopped = S.t - S.stopT < CONFIG.HURT_TIME and not S.down and not (A and A.still) and not Rd
        if Rd then want = K.steer(Rd, want) end
        if stopped then want = 0 end
        if not rushCheck() then
            if stopped then if abs(Wk.vx) > 0.03 then setVel(Wk.e, 0, Wk.vy); Wk.vx = 0 end else K.walkerDrive(want) end
        end
        if S.wantFace and S.wantFace ~= S.face and not S.down and not (A and A.still) and not Rd and S.t - S.turnT > 0.12 then S.face, S.turnT = S.wantFace, S.t end
        -- coming down from a jump: a thud and a little dust
        if S.wasAir and not S.air and (S.fallV or 0) < -3 then playCues(CONFIG.CUE_LAND); K.dustAt(S.A.x, S.A.y, 2, 1.0); if Rd then Rd.dipV = Rd.dipV + min(260, -20 * S.fallV) end end
        if S.air then S.fallV = min(S.fallV or 0, Wk.vy) else S.fallV = 0 end
        S.wasAir = S.air
    end
    -- A JUMP: only his body goes up. He keeps the pose and the movement he had before
    function K.jump()
        local Wk = S.walker
        if not Wk or S.down or S.hidden or (S.act and S.act.still) or S.t - S.jumpT < CONFIG.JUMP_COOLDOWN or (Wk.vy or 0) > 1.0 or (Wk.vy or 0) < -2.5 then return end
        S.jumpT = S.t
        setVel(Wk.e, Wk.vx, CONFIG.JUMP_SPEED); Wk.vy = CONFIG.JUMP_SPEED
        K.dustAt(S.A.x, S.A.y, 1, 0.8); playCues(CONFIG.CUE_JUMP)
        K.did("jump", 1)
    end
end

---------------------------------------------------------------------
-- 21. WHO STANDS STILL: whoever he has just hit stands still like a picture as long as the hit stop lasts (its trunk and its head are frozen: its arms and legs hang from them). It is always
--     let go: after its time, when he falls, and when the save is taken away
---------------------------------------------------------------------
do
    local NAME = "outis_frozen"                             -- (every chip can read this list: if his own chip starts again, it lets them go)
    local function book() if type(shared) ~= "table" then return nil end; if type(shared[NAME]) ~= "table" then shared[NAME] = {} end; return shared[NAME] end
    local function iceOne(H, p)
        if not p or not p._id then return end
        for i = 1, H.n do if H[i] == p then return end end
        H.n = H.n + 1; H[H.n] = p
        BUD.n = BUD.n + 1
        ecall(p, "freeze", 1)
        local ok, b = pcall(book)
        if ok and b then b[p._id] = true end
    end
    function K.hold(R, time)
        local H = S.held[R.rid]
        if H then H.till = S.t + time; return end
        H = { R = R, n = 0, till = S.t + time }
        S.held[R.rid] = H
        S.trance[R.rid] = true
        R.mineT = S.t
        local T3 = K.trunk3(R)
        for i = 1, seqLen(T3) do iceOne(H, T3[i]) end
        iceOne(H, K.headOf(R))
    end
    function K.letGo(R)
        local H = S.held[R.rid]
        if not H then return end
        S.held[R.rid], S.trance[R.rid] = nil, nil
        R.mineT = S.t
        local ok, b = pcall(book)
        for i = 1, H.n do
            BUD.n = BUD.n + 1
            ecall(H[i], "freeze", 0)
            if ok and b then b[H[i]._id] = nil end
        end
    end
    function K.letAllGo() for _, H in pairs(S.held) do K.letGo(H.R) end end
    local first = true
    function K.heldStep()
        if first then
            -- somebody was still frozen when the chip was started again
            first = false
            local ok, b = pcall(book)
            if ok and b then for id in pairs(b) do local e = ent(id); if e and isValid(e) then ecall(e, "freeze", 0) end; b[id] = nil end end
        end
        for _, H in pairs(S.held) do if S.t > H.till or H.R.gone then K.letGo(H.R); break end end
    end
end

---------------------------------------------------------------------
-- 22. WHAT A WEAPON DOES to somebody
---------------------------------------------------------------------
do
    -- WHO WAS HIT IS THROWN: right away, or, when everything stands still for a moment (the hit stop), as soon as that moment is over
    local THROWN = { n = 0 }
    local function throw(R, vx, vy)
        local n = THROWN.n + 1
        local q = THROWN[n]
        if not q then q = {}; THROWN[n] = q end
        q.R, q.vx, q.vy, THROWN.n = R, vx, vy, n
    end
    function K.throwStep()
        if THROWN.n == 0 then return end
        for i = 1, THROWN.n do
            local q = THROWN[i]
            if q.R and not q.R.gone then K.letGo(q.R); pushBody(q.R, q.vx, q.vy, 0.28) end
            q.R = nil
        end
        THROWN.n = 0
    end
    function K.hitStop(time)
        time = time * CONFIG.HIT_STOP
        if time < 0.01 or S.ride then return end            -- (his motorcycle never stands still in the middle of the road)
        S.stop = max(S.stop or 0, time)
        for i = 1, THROWN.n do local R = THROWN[i].R; if R and not R.gone then K.hold(R, 0.6) end end
        local Wk = S.walker
        if Wk then setVel(Wk.e, 0, S.air and Wk.vy or 0) end
    end
    -- it goes through a living at (x, y). ang = the way the weapon moves there (degrees in the world); push = { along dir, up }; nth: the first two of a blow get the whole light
    K.thrown = throw
    local function cutLiving(R, x, y, dir, dmg, ang, push, heavy, nth)
        if not R or R.gone or not x then return end
        R.cutT = S.t
        local mx, my = cos(ang * D2R), sin(ang * D2R)
        K.hurtBody(R, dmg * S.F.dmg, not heavy)
        K.hitBy(R, dmg * S.F.dmg, not S.small and (S.act and S.act.n or S.with) or nil)        -- (his mission counts his hits. S.with: the whip from his motorcycle)
        if S.pin then K.hold(R, S.pin) elseif push then throw(R, dir * push[1], push[2]) end
        if S.small then                                     -- (one of many quick stabs: a small star, a few drops)
            if nth == 1 then S.hitX, S.hitY, S.hitR = x, y, R; K.star(x + rand(-0.08, 0.16), y + rand(-0.28, 0.28), rand(0.55, 0.85), 0.07) end
            if nth <= 2 then K.bleed(x, y, 1, (mx >= 0) and 1 or -1, 0.9); K.gore(x, y, rand(0.7, 0.85), ang) end
            if R == S.mark then S.markHit = S.t end
            S.n.cuts = S.n.cuts + 1
            return
        end
        if S.clean then                                     -- (the very last cut is all light: only a few drops)
            if nth <= 2 then K.bleed(x, y, 2, (mx >= 0) and 1 or -1, 1.3); K.bladeFire(x - mx, y - my, x, y, true, CONFIG.BLADE) end
            if R == S.mark then S.markHit = S.t end
            S.n.cuts = S.n.cuts + 1
            return
        end
        K.bleed(x, y, heavy and 2 or 1, (mx >= 0) and 1 or -1, heavy and 1.6 or 0.8)
        K.gore(x, y, heavy and rand(1.1, 1.25) or rand(0.95, 1.1), ang)
        if heavy then K.gore(x, y, rand(0.9, 1.0), ang + ((mx >= 0) and -1 or 1) * rand(24, 40), 0.07) end
        if nth <= 2 then K.bite(x, y, dir, ang, heavy) else K.sparkAt(x, y, 1.2) end
        if nth == 1 then S.hitX, S.hitY, S.hitR = x, y, R end
        if nth <= (heavy and 3 or 2) then K.bladeFire(x - mx, y - my, x, y, true, heavy and CONFIG.BLADE or CONFIG.BLADE_LIGHT) end
        if R == S.mark then S.markHit = S.t end
        S.n.cuts = S.n.cuts + 1
    end
    -- everybody and everything between x0 and x1 at his height is hit. from: they fly away from that place, to both sides (without it: all of them along dir). only: nobody else
    -- (tall = how high above his feet the cut reaches)
    function K.mow(x0, x1, dir, from, high, dmg, ang, push, heavy, only, tall)
        local h2 = (tall or 1.95) / 2
        local hits, n = bodiesIn((x0 + x1) / 2, S.A.y + h2, abs(x1 - x0) / 2, h2, 8)
        local done = 0
        for i = 1, n do
            local h = hits[i]
            if CONFIG.HITS_FRIENDS or not only or h.R == only then
                local d = dir
                if from then d = (h.x >= from) and 1 or -1 end
                done = done + 1
                cutLiving(h.R, h.x, lerp(h.y, S.A.y + high, (h.y > S.A.y + 2.0) and 0.15 or 0.5), d, dmg, ((d > 0) and ang or 180 - ang) + rand(-6, 6), push, heavy, done)
            end
        end
        local objs, no = objsIn((x0 + x1) / 2, S.A.y + 0.8, abs(x1 - x0) / 2, 0.9, 3)
        for i = 1, no do
            local O = objs[i]
            local d = dir
            if from then d = (O.x >= from) and 1 or -1 end
            K.hurtObj(O, dmg * S.F.dmg)
            if push then K.pushObj(O, d * push[1] * 0.8, push[2]) end
            K.sparkAt(O.x, O.y, 1.2)
        end
        return done + K.twinMow(x0, x1, dir, from, high, dmg, ang, push, only, tall), no      -- (his clone strikes at the same moment)
    end
    -- the living nearest to him between cx - hw and cx + hw
    function K.nearestIn(cx, hw)
        local hits, n = bodiesIn(cx, S.A.y + 1.1, hw, 0.9, 6)
        local V
        for i = 1, n do if not V or abs(hits[i].x - S.A.x) < abs(V.x - S.A.x) then V = hits[i].R end end
        return V
    end
    -- he keeps pulling somebody to him (the whip)
    function K.pull(R, dir, v)
        if not R or R.gone then return false end
        local x = K.aimAt(R)
        if not x or (x - S.A.x) * dir < 1.0 then return false end
        K.letGo(R)
        pushBody(R, dir * v, 0.9)
        return true
    end
end

---------------------------------------------------------------------
-- 23. WHO HE GOES FOR: any living, always the one that is nearest to him. Exactly one of them carries his mark: at about the same distance that one comes first
---------------------------------------------------------------------
do
    local function good(R, far) return R and not R.gone and not R.eaten and S.life.roots[R.rid] == R and R.x and (not far or abs(R.x - S.A.x) <= far) end
    function K.markCare()
        local R = S.mark
        if R and not good(R, 45) then S.mark = nil; R = nil end
        if R and R.dead then
            S.deadT = S.deadT or S.t
            if S.t - S.deadT > 1.2 then S.mark = nil; R = nil end          -- (it is done: the flower goes)
        else S.deadT = nil end
        if not R and not S.down then S.mark = K.findTarget(CONFIG.SEEK, true) end
        -- it does not stay on the same one: after a while the next one gets it, by itself (not in the middle of his red skill)
        R = S.mark
        if R ~= S.marked then S.marked, S.markT = R, S.t
        elseif R and CONFIG.MARK_EVERY > 0 and S.t - S.markT >= CONFIG.MARK_EVERY and not (S.act and (S.act.red or S.act.gold)) then S.markT = S.t; K.nextMark() end
    end
    -- the living he goes for now: whoever is nearest, on either side of him; the marked one counts as if it stood a little nearer. A loose piece of a body only if there is no whole one, somebody who
    -- is surely dead only if there is nobody else. (keep: the one he was after already: he does not turn round for a hand's breadth)
    function K.beside(R, most)                              -- (who is the nearest to this one, not further away than that? Somebody who lies there counts too)
        local best = nil
        for _, Q in pairs(S.life.roots) do
            if Q ~= R and Q.x and not Q.gone and not Q.piece and abs(Q.x - R.x) < most and abs(Q.y - R.y) < 1.5 then best, most = Q, abs(Q.x - R.x) end
        end
        return best
    end
    function K.target(far, keep)
        far = far or CONFIG.SEEK
        local M, best, bc = S.mark, nil, 1e9
        local pull = (S.auto and S.markFirst) and 40 or CONFIG.MARK_PULL            -- (AUTO, and his prescript asks for the marked one)
        local two = S.auto and S.twoFirst                   -- (AUTO, and it asks for two at once: two who stand together are worth a longer way)
        for _, R in pairs(S.life.roots) do
            if R.x and not R.gone and not R.eaten and abs(R.y - S.A.y - 1.0) < 3.5 then
                local c = abs(R.x - S.A.x)
                if c < far then
                    c = c - ((R == M) and pull or 0) - ((R == keep) and 1.2 or 0) + (R.piece and 300 or 0) + (R.dead and 1000 or 0)
                    if two and K.beside(R, 1.3) then c = c - 7 end
                    if c < bc then best, bc = R, c end
                end
            end
        end
        if not best or best.dead then S.life.mapAsk = true      -- (nobody there: the whole map is looked through)
        elseif not good(M, 45) or M.dead then S.mark = best end -- (nobody carries his mark: this one gets it)
        return best
    end
    -- the next living gets it (from the left to the right, then from the beginning)
    function K.nextMark()
        local now_, best, first = S.mark, nil, nil
        for _, R in pairs(S.life.roots) do
            if good(R, 45) and not R.dead and R ~= now_ then
                if now_ and now_.x and R.x > now_.x and (not best or R.x < best.x) then best = R end
                if not first or R.x < first.x then first = R end
            end
        end
        local R = best or first
        if not R then return end                            -- (there is nobody else)
        S.mark, S.marked, S.markT = R, R, S.t
        log("[Outis] his mark goes on to the next one")
    end
    -- THE RED SKILL IN HIS GOLDEN FORM: somebody else than the marked one, near him or near the marked one. It is the turn of the one he has left alone for the longest time, so nobody is forgotten
    -- (among equals: by chance)
    function K.other()
        local n, M, best, bt = 0, S.mark, nil, 1e18
        local cx = M and M.x or S.A.x
        for _, R in pairs(S.life.roots) do
            if good(R) and R ~= M and not R.dead and not R.piece and min(abs(R.x - cx), abs(R.x - S.A.x)) < CONFIG.GOLDEN_FAR and abs(R.y - S.A.y - 1) < 3 then
                local t = R.turnT or 0
                if t < bt then best, bt, n = R, t, 1
                elseif t == bt then n = n + 1; if math.random(n) == 1 then best = R end end
            end
        end
        if not best then return M end
        best.turnT = S.t
        return best
    end
end

---------------------------------------------------------------------
-- 24. HIS ATTACKS. One attack: he says the next number and the liquid takes its shape while he hops back from his target (draw), he stands dead still, a step away from it (wind), he is with it in
--     a blink (go), strikes (swing), stands like a statue in the last pose (stay), and either the next number comes or the liquid flows back into the handle (back)
---------------------------------------------------------------------
do
    -- wind: he stands ready for so long; swing: so long the strike takes; bite: when in it it hits (0..1); stay: so long he holds the last pose; stop: everything stands still for so long.
    -- high: how high above the ground it hits; ang: the way the weapon moves there (0 = ahead, 90 = up). b0, b1, r, cx, cy: its tip runs along a part of a circle, from b0 to b1 (degrees), r wide, with its
    -- middle so far ahead of him and so high above the ground (metres). tip: how far ahead of him it strikes the ground
    local MOVE = {
        { wind = 0.22, swing = 0.06, bite = 0.60, stay = 0.52, stop = 0.13, high = 1.17, ang = 4 },                                             -- lance
        { wind = 0.16, swing = 0.09, bite = 0.62, stay = 0.50, stop = 0.08, high = 1.15, ang = 74, b0 = -73, b1 = 166, r = 1.34, cx = -0.09, cy = 1.26, tall = 2.6 },               -- hatchet
        { wind = 0.24, swing = 0.05, bite = 0.60, stay = 0.58, stop = 0.07, high = 1.02, ang = -4 },                                            -- stiletto
        { wind = 0.18, swing = 0.09, bite = 0.62, stay = 0.60, stop = 0.11, high = 1.00, ang = -58, b0 = 238, b1 = 61, r = 1.81, cx = 0.36, cy = 0.91, tall = 2.8, tip = 1.83 },    -- bastard sword
        { wind = 0.28, swing = 0.09, bite = 0.55, stay = 0.56, stop = 0.09, high = 1.10, ang = 0 },                                             -- rapier
        { wind = 0.12, swing = 0.09, bite = 0.80, stay = 0.55, stop = 0.15, high = 0.75, ang = -70, b0 = 224, b1 = 57, r = 1.61, cx = 0.29, cy = 1.12, tall = 2.6, tip = 1.17 },    -- hammer
        { wind = 0.26, swing = 0.10, bite = 0.62, stay = 0.66, stop = 0.16, high = 1.00, ang = -62, b0 = 238, b1 = 64, r = 2.40, cx = 0.35, cy = 1.13, tall = 3.4, tip = 2.39 },    -- greatsword
        { wind = 0.20, swing = 0.08, bite = 0.85, stay = 0.62, stop = 0.06, high = 1.26, ang = 180, b0 = 255, b1 = 92, r = 3.93, cx = 0.02, cy = 1.11, tall = 3.0 },                -- whip
        { wind = 0.18, swing = 0.22, bite = 0.45, stay = 0.50, stop = 0.10, high = 1.15, ang = 8 },                                             -- scythe
        { wind = 0.16, swing = 0.09, bite = 0.62, stay = 0.58, stop = 0.08, high = 1.10, ang = -60, b0 = 203, b1 = 66, r = 1.31, cx = 0.24, cy = 1.18, tall = 2.6 },                -- hatchet, the other move
        { wind = 0.14, swing = 0.11, bite = 0.55, stay = 0.52, stop = 0.09, high = 0.95, ang = 58, b0 = 64, b1 = 248, r = 2.03, cx = -0.10, cy = 1.12, tall = 2.8 },                -- bastard sword, the other move
        -- the moves that are rows of beats (24b). far = how far from his target he gets ready (without it: a step away); through = he shoots through it, so he needs the room for that; leap = he comes through the air
        { wind = 0.24, stay = 0.56, stop = 0.15, high = 0.75, ang = -34, far = 4.4, leap = true },                      -- 12: lance, the other move
        { wind = 0.20, stay = 0.54, stop = 0.09, high = 1.06, ang = 0 },                                                -- 13: stiletto, the barrage
        { wind = 0.22, stay = 0.60, stop = 0.09, high = 1.10, ang = 0, far = 2.7, through = true },                     -- 14: rapier, there and back
        { wind = 0.18, stay = 0.56, stop = 0.14, high = 1.05, ang = 76, tall = 2.8, far = 2.6, leap = true },           -- 15: hammer, upwards
        { wind = 0.22, stay = 0.64, stop = 0.17, high = 0.90, ang = -66, tall = 3.2, far = 3.7, leap = true },          -- 16: greatsword, the wheel
        { wind = 0.20, stay = 0.56, stop = 0.07, high = 1.10, ang = -60, far = 2.65 },                                  -- 17: whip, three lashes
        { wind = 0.20, stay = 0.58, stop = 0.12, high = 1.00, ang = -118, tall = 3.0, far = 2.6, leap = true },         -- 18: scythe, down before him
        { wind = 0.18, stay = 0.58, stop = 0.11, high = 0.95, ang = 24, far = 2.7, through = true },                    -- 19: scythe, through it
    }
    K.MOVE = MOVE
    -- HOW THE WEAPON IS DRAWN OUT in the strike: { along itself, across }. A stab makes it long and thin, a swing longer and wider (0.4 = 40 % more)
    local PULL = { { 0.42, -0.22 }, { 0.30, 0.42 }, { 0.62, -0.25 }, { 0.20, 0.60 }, { 0.58, -0.22 }, { 0.24, 0.16 }, { 0.18, 0.46 }, { 0.16, 0.9 }, { 0.14, 0.12 }, { 0.32, 0.42 }, { 0.24, 0.60 } }
    -- READY: the pose in which he stands while the liquid takes its shape; HOLD: the one in which he waits, dead still, right before he strikes
    local READY, HOLD = {}, {}
    for m = 1, seqLen(MOVE) do READY[m] = POSE[m].carry or POSE[m].wind; HOLD[m] = (m > 11) and POSE[m].wind or READY[m] end
    HOLD[5], HOLD[8] = POSE[5].wind, POSE[8].wind
    local STILL = { arm = 24, fore = 58, aim = 108 }        -- (so he holds the handle out in front of him as soon as it is out of his pocket; then he tosses it over to his other hand)

    local function phase(A, p) A.p, A.p0, A.did = p, S.t, 0 end
    -- does another weapon follow this one? (Also when the next skill was pressed while he was still at it)
    local function big(name) local n = name and CONFIG.SKILLS[name]; return fin(n) and n >= 9 end                  -- (the red one: all of his weapons)
    local function great(name) return S.gold ~= nil and big(name) end                                               -- (the red one in his golden form: that is a move of its own, see 26)
    -- WHICH OF HIS WEAPONS CAN COME: those of WEAPONS, without the ones that are switched off in the debug window (S.off)
    local function can(w) return WEAPON[w] and not S.off[w] end
    function K.can(w)
        local W = CONFIG.WEAPONS
        for i = 1, seqLen(W) do if W[i] == w then return can(w) and true or false end end
        return false
    end
    -- THE RED SKILL HAS TO BE EARNED: it is locked, and its button is gray, until he has used every one of his weapons and has done his mission (26d). Then the black aura bursts out of him (19g). As soon as
    -- he uses it, it is locked again
    local USED = {}
    function K.lock(ready) for i = 1, 9 do USED[i] = false end; S.ready = ready or not CONFIG.RED_LOCKED end
    function K.locked(name) return big(name) and not S.ready end
    function K.isBig(name) return big(name) end
    function K.used()                                       -- how many of his weapons he has used, how many there are
        local W, k, n = CONFIG.WEAPONS, 0, 0
        for i = 1, seqLen(W) do if can(W[i]) then n = n + 1; if USED[W[i]] then k = k + 1 end end end
        return k, n
    end
    local function allUsed() local k, n = K.used(); return k >= n end
    function K.unlock()                                     -- (looked at whenever one of the two is done)
        if S.ready or not allUsed() or not K.missionDone() then return end
        S.ready, S.readyT = true, S.t
        log("[Outis] all of his weapons have been used and his prescript is done: RED is ready")
    end
    -- he strikes with it: it has been used. (What he does in the red skill itself doesn't count)
    local function use(A)
        K.weaponUsed(A.n)
        if A.red or A.gold or S.ready or USED[A.n] then return end
        USED[A.n] = true
        K.unlock()
        if not S.ready and allUsed() then log("[Outis] all of his weapons have been used. RED still needs his prescript") end
    end
    -- (A.grand: the red skill, in both of his forms. It ends with the scythe, see 26b: whatever is pressed meanwhile waits until that is over)
    local function pressed(A) local n = S.next; return n ~= nil and not A.grand and not A.list and CONFIG.SKILLS[n] ~= nil and not great(n) and not K.locked(n) end
    local function goesOn(A) return A.grand or A.count < A.most or pressed(A) end
    K.goesOn = goesOn
    -- WHICH OF THE MOVES OF A WEAPON: they take turns (the first one by chance), so it never looks the same twice in a row
    local TURN = {}
    local function moveOf(n)
        local L = CONFIG.MOVES[n]
        local k = L and seqLen(L) or 0
        if k < 1 then return n end
        TURN[n] = TURN[n] and TURN[n] % k + 1 or math.random(k)
        return MOVE[L[TURN[n]]] and L[TURN[n]] or n
    end
    -- THE DRAW: any of his weapons, but as long as there are some he has not used yet it is one of those (so five short skills at most, and the red one is ready). After that it works like a
    -- pack of cards: a weapon that was drawn stays out until all the others had their turn, and none comes twice in the same row.
    -- (not9: the red skill. There the scythe is kept for the end, so its eight attacks show the eight other weapons)
    local last, OUT, ROW = 0, {}, {}
    function K.newPack() for i = 1, 9 do OUT[i] = false end end
    local function newRow() for i = 1, 9 do ROW[i] = false end end
    local function free(w, not9, twice, new)
        if new then return can(w) and not USED[w] and not ROW[w] end
        return can(w) and not OUT[w] and w ~= last and not (not9 and w == 9) and (twice or not ROW[w])
    end
    local function draw(not9, twice, new)
        local W, k = CONFIG.WEAPONS, 0
        local n = seqLen(W)
        for i = 1, n do if free(W[i], not9, twice, new) then k = k + 1 end end
        if k == 0 then return nil end
        k = math.random(k)
        for i = 1, n do
            if free(W[i], not9, twice, new) then
                k = k - 1
                if k == 0 then return W[i] end
            end
        end
        return nil
    end
    -- (only one is left that can come: the same one again)
    local function any(not9) local W = CONFIG.WEAPONS; for i = 1, seqLen(W) do local w = W[i]; if can(w) and not (not9 and w == 9) then return w end end end
    function K.pickWeapon(not9, all)                        -- (all: the red skill, which shows every one of them)
        local w = not (all or S.ready) and draw(false, false, true) or draw(not9)
        if not w then K.newPack(); w = draw(not9) or draw(not9, true) or any(not9) or any() end
        if not WEAPON[w] then w = 1 end
        OUT[w], ROW[w], last = true, true, w
        return w
    end
    -- HOW MANY ATTACKS A SKILL HAS. Nine: as many as he has weapons, and with a new pack each of them comes exactly once (if some are switched off, the others come again)
    local function rowOf(name)
        local n, W, all = CONFIG.SKILLS[name], CONFIG.WEAPONS, 0
        n = fin(n) and max(1, floor(n)) or 1
        if not big(name) then return n end
        K.newPack()
        for i = 1, seqLen(W) do if WEAPON[W[i]] then all = all + 1 end end
        return max(1, all)
    end
    -- (only in the red skill the map behind everybody gets dark. In all his other attacks it stays as bright as it is)
    local function dim(A)
        if A.red then
            if CONFIG.DARK > 0 then A.dark = true; K.night(CONFIG.DARK, 6, "black", 0.22, 0.55) end
        elseif A.dark then A.dark = nil; K.night(0, 0, nil, nil, 0.4) end
    end
    -- HE COUNTS: in the red skill his weapons from Un to Neuf; else how many of the nine he has used with this one (one he has used before says nothing). When he has used all of them he starts at Un again
    local said = 0
    local function count(A)
        local n
        if A.red or A.gold then n = A.count - (A.from or 0)
        elseif S.ready or allUsed() then n = said % 9 + 1
        elseif USED[A.n] then return
        else n = K.used() + 1 end
        said = n
        K.say(n)
    end
    -- T: so long it takes until the ink pours out; first: so long he still needs to take the handle out of his pocket (he says the number at once)
    local function nextWeapon(A, T, first)
        first = first or 0
        A.count = A.count + 1
        A.n = A.only and can(A.only) and A.only or A.list and A.list[A.count] or K.pickWeapon(A.grand, A.grand or A.red)
        if not WEAPON[A.n] then A.n = 1 end
        last = A.n
        -- (the weapon he has in his hand already, once more: it keeps its shape. Any other one flows back first)
        A.same = S.wp.st > 0 and S.wp.n == A.n and (S.wp.form or 1) >= 1
        A.old = (S.wp.st > 0 and not A.same) and S.wp.n or nil
        A.m = moveOf(A.n)
        A.T, A.placed, A.pourT, A.backT = T, false, nil, nil
        if A.gold then A.R = K.other() elseif not A.list or not A.R or A.R.gone or A.R.dead then A.R = K.target() end      -- (for each weapon anew: the nearest one)
        if A.R and A.R.x and not A.R.gone then S.face = (A.R.x >= S.A.x) and 1 or -1 end
        S.wantFace = S.face
        S.up = 0
        phase(A, "draw")
        A.p0 = S.t + first
        count(A)
        if not A.gold then dim(A) end
        S.n.attacks = S.n.attacks + 1
    end
    local ONE = {}                                          -- (one record, filled again for every attack)
    local function newAct(kind, R)
        for k in pairs(ONE) do ONE[k] = nil end
        ONE.kind, ONE.R, ONE.still, ONE.count, ONE.most, ONE.free = kind, R, true, 0, 1, false
        S.act, S.next = ONE, nil
        S.usedT = S.t
        return ONE
    end
    -- (the red skill of his first form: one attack less, because the last one is the scythe's big one)
    local function keep(A)
        A.grand = A.red and CONFIG.RED_FINALE and true or false
        if A.grand then A.most = max(A.count + 1, A.most - 1) end
    end
    -- list: these weapons in this order; most: so many attacks in a row; red: it is the red skill; only: always this weapon (the yellow skill)
    function K.startAttack(R, list, most, red, only)
        local A = newAct("attack", R)
        newRow()
        A.list, A.most, A.red, A.only = list, most or 1, red or false, only
        keep(A)
        nextWeapon(A, CONFIG.TOSS_TIME + 0.07, K.takeOut())
    end
    -- ONE OF HIS SKILLS (name = the button)
    -- (with his clone, SWITCH is past his nine weapons: the yellow one takes any of them by chance then)
    local function only(name) return name == "yellow" and (S.gear == "clone" and K.pickWeapon() or S.yellow) or nil end
    local function begins(name)                             -- (his mission may have asked for it. The red one is used now: from now on it has to be earned again)
        K.skillUsed(name)
        if big(name) then K.lock(false); K.redUsed() end
    end
    function K.startSkill(name, R)
        if K.locked(name) then return end
        local n, red = rowOf(name), big(name)
        begins(name)
        if great(name) then K.startFinale(R) else K.startAttack(R, nil, n, red, only(name)) end
    end
    -- it was pressed while he was still at the one before: he does not stop in between
    local function goOn(A)
        local n = S.next
        if S.redOver and not big(n) then K.boostOver() end  -- (the red skill is over, and with it his power boost)
        A.from, A.most, A.red, A.only = A.count, A.count + rowOf(n), big(n), only(n)
        keep(A)
        begins(n)
        S.next = nil
        newRow()
    end
    function K.endAct()
        S.act, S.hidden, S.up, S.body, S.shade, S.spin = nil, false, 0, 1, 1, nil
        S.behind, S.blank, S.clean = false, false, false
        S.aged, S.slide, S.flip = nil, nil, nil
        S.toss, S.finish = nil, nil
        if S.left and S.out then S.idle.k = 1 end           -- (he stands as always: his near hand has never left its pocket)
        S.wp.st, S.wp.px, S.wp.py = 0, 0, 0
        K.stretch(0, 0)
        S.usedT = S.t
        K.pace()
        K.night(0, 0, nil, nil, 0.5)
        if S.redOver then K.boostOver() end
    end
    -- HOW QUICK AND HOW HARD he is: his golden form, the rush of the red skill in it, his power boost
    function K.pace(rush)
        local gold, k = S.gold ~= nil, 1
        if rush then k = CONFIG.GOLDEN_RUSH elseif gold then k = CONFIG.GOLDEN_SPEED end
        if S.boost then k = rush and min(k * CONFIG.BOOST_SPEED, max(k, 1.6)) or k * CONFIG.BOOST_SPEED end
        S.F.pace, S.F.dmg = k, (gold and CONFIG.GOLDEN_DAMAGE or 1) * (S.boost and CONFIG.BOOST_DAMAGE or 1)
    end
    -- the liquid: k = 0 (a drop) .. 1 (the finished weapon)
    local function shape(n, k) S.wp.n, S.wp.al, S.wp.st, S.wp.form = n, 1, 1, min(1, k) end
    local function melt(k) if k >= 1 then S.wp.st, S.wp.form = 0, 1 else S.wp.st, S.wp.al, S.wp.form = 1, 1, 1 - k end end

    -- WHAT IS SEEN OF EACH STRIKE besides the round cut
    local LIGHT = {
        -- lance: one huge spear of light, a slim one beside it, two torn rings of pressed air, fire far ahead of it
        [1] = function(A, x, y, d)
            K.stab(x + d * 0.8, y + 1.17, d, 0, 6.6, 1.9, 0.12, 0.17)
            K.stab(x + d * 1.4, y + 1.27, d, 5, 4.8, 0.5, 0.09, 0.18, 0.01)
            K.shockAt(x + d * 3.2, y + 1.17, 2.3, d, 0.40, d * 1.6)
            K.shockAt(x + d * 4.4, y + 1.17, 1.5, d, 0.36, d * 2.4, 0.04)
            K.embersAt(x + d * 4.1, y + 1.17, (d > 0) and 0 or 180, 3.0, 0.34, 0.08)
        end,
        -- stiletto: a needle that goes on and on
        [3] = function(A, x, y, d)
            K.stab(x + d * 0.7, y + 1.08, d, -5, 5.4, 0.85, 0.10, 0.15)
            K.stab(x + d * 1.3, y + 1.09, d, -4.4, 6.6, 0.24, 0.12, 0.20, 0.01)
        end,
        -- rapier: the way he shoots along, and lightning splashes from his hand
        [5] = function(A, x, y, d)
            local far = abs(A.x1 - x)
            K.stab(x - d * 0.2, y + 1.10, d, 0, far + 3.2, 1.25, 0.14, 0.17)
            K.stab(x - d * 0.8, y + 1.21, d, 0.5, far + 2.2, 0.35, 0.12, 0.24, 0.02)
            K.boltAt(1.0, 0.30, 0.03, A.x1 + d * 0.6, y + 1.08, d)
        end,
        -- hammer: the ground bursts open in a ring
        [6] = function(A, x, y, d)
            local hx = x + d * MOVE[6].tip
            K.ring(hx, y + 0.04, CONFIG.HAMMER_WIDE + 0.6, 0.62, 0, 0.18, 0.28, 0.10, false, -0.04, d)
            K.dustAt(hx - 0.9, y, 1, 1.5); K.dustAt(hx + 0.9, y, 1, 1.5)
            K.flakesAt(hx, y + 0.3, 3.0, 0.6, 0)
            K.embersAt(hx, y + 0.10, 90 - d * 34, 2.6, 0.34)
        end,
        [8] = function(A, x, y, d) K.stab(x + d * 1.0, y + 1.26, d, 0, 3.5, 0.45, 0.08, 0.16, 0.045) end,
        -- scythe: a flat ring all about him, thick and bright where the blade ends
        [9] = function(A, x, y, d) K.ring(x, y + 1.15, 2.55, 1.0, 6 * d, 0.16, 0.22, 0, false, 0, -d) end,
        -- bastard sword, the dash: low light through the target, lightning round his legs
        [11] = function(A, x, y, d) K.stab(x - d * 0.2, y + 0.62, d, 2, abs(A.x1 - x) + 1.9, 1.1, 0.12, 0.17); K.boltAt(1.15, 0.32) end,
    }
    -- the round cut of a strike
    local function light(A)
        local M, x, d = MOVE[A.m], S.A.x, A.dir
        if M.r then
            local sx, sy = x + d * M.cx, S.A.y + S.up + M.cy
            local wait, land = min(0, A.p0 - S.t), nil      -- (it runs exactly with the weapon)
            if A.m == 11 then sx, land = sx + A.x1 - x, A.x1 elseif A.m == 6 then sx, sy, land = sx + A.x1 - x, sy - S.up, A.x1 end      -- (he is still on his way: the light goes with him)
            K.slash(sx, sy, d, M.b0, M.b1, max(0.03, (A.TT or M.swing) * M.bite * 0.9 / (S.F.pace * CONFIG.SPEED)), M.r * S.F.reach, A.m == 8, CONFIG.HEAVY[A.m] and 0.13 or 0.10, (A.m == 8) and 0 or 1, wait, land)
        end
        if LIGHT[A.m] and A.m ~= 6 then LIGHT[A.m](A, x, S.A.y, d) end
    end
    -- everything he hits: the sound, the moment in which all stands still, the camera that jumps nearer
    -- (last: the last blow of a row. It is the hardest one: everything stands still for longer, a ring of pressed air bursts off, the ground trembles, and who it hits flies furthest)
    -- (k: so much of it, a blow in the middle of a move is a smaller one; ang: the way the weapon goes, if it isn't the one of the move)
    local function felt(A, M, heavy, last_, k_, ang)
        local big_ = heavy or last_
        playCues(last_ and CONFIG.CUE_FINISH or heavy and CONFIG.CUE_SLAM or CONFIG.CUE_BITE)
        local stop = M.stop * (last_ and CONFIG.FINISH[2] or (A.gold and not heavy) and 0.7 or 1) * (k_ or 1)
        K.hitStop(stop)
        K.shake(last_ and 0.22 or heavy and 0.16 or 0.08, last_ and 0.40 or heavy and 0.30 or 0.18)
        local N, x, y = CONFIG.PUNCH_NEAR, S.hitX or S.A.x, S.hitY or S.A.y + 1.1
        K.punch(x, y, (big_ and N[2] or A.gold and N[3] or N[1]) + (last_ and 0.14 or 0), (big_ and 0.10 or 0.05) + stop)
        local w, k = (ang or M.ang) * D2R, last_ and 0.36 or heavy and 0.27 or 0.12
        K.kick(A.dir * cos(w) * k, sin(w) * k)
        if last_ then
            K.shockAt(x + A.dir * 0.3, y, 2.6, A.dir, 0.36, A.dir * 2.0)
            K.dustAt(x, S.A.y, 2, 1.3)
        end
    end
    -- HIS POWER BOOST: behind a blow further cuts go across whoever he hit, each one from another side (a stab is followed by round cuts, a round cut by straight ones)
    local Ec = { n = 0, t = 0, a = 0, d = 1, dmg = 0, round = false, R = nil }
    local function echo(A, R, dmg)
        if not S.boost or CONFIG.BOOST_CUTS <= 0 or not R then return end
        local m = A.m
        Ec.n, Ec.t, Ec.R, Ec.d, Ec.dmg = CONFIG.BOOST_CUTS, S.t + 0.045, R, A.dir, dmg * CONFIG.BOOST_SHARE * S.F.dmg
        Ec.a, Ec.round = rand(28, 62), m == 1 or m == 3 or m == 5 or m == 8
    end
    K.felt, K.echo = felt, echo
    function K.echoStep()
        if Ec.n <= 0 or S.t < Ec.t then return end
        Ec.n, Ec.t = Ec.n - 1, S.t + 0.055
        local R, d = Ec.R, Ec.d
        if S.down or not R or R.gone then Ec.n, Ec.R = 0, nil; return end
        local x, y = K.aimAt(R)
        if not x then return end
        local a = Ec.a
        if Ec.round then K.slash(x - d * 1.15, y - 0.05, d, -a - 40, a + 62, 0.045, 1.35, false, 0.05, 0.6)
        else local c, s_ = cos(a * D2R), sin(a * D2R); K.stab(x - d * 1.7 * c, y - 1.7 * s_, d, a, 3.7, 0.42, 0.05, 0.13) end
        Ec.d, Ec.a = -d, rand(28, 62)
        K.sparkAt(x, y, 1.1)
        K.bleed(x, y, 1, d, 0.9)
        K.hurtBody(R, Ec.dmg, true)
        K.hitBy(R, Ec.dmg)
        playCues(CONFIG.CUE_SWING[3])
        K.shake(0.05, 0.10)
    end
    -- WHO IS HIT
    local PUSH = { 0, 0 }
    local function strike(A)
        local last_ = not goesOn(A)                         -- (nothing follows: this is the last blow of the row)
        local m, d, x = A.m, A.dir, S.A.x
        local M, far = MOVE[m], CONFIG.REACH[m] * S.F.reach
        local x0, x1, from = x - d * 0.35, x + d * far, nil
        if m == 6 then from = A.x1 + d * M.tip; x0, x1 = from - CONFIG.HAMMER_WIDE, from + CONFIG.HAMMER_WIDE
        elseif m == 9 then from = x; x0, x1 = x - far, x + far
        elseif m == 5 or m == 11 then x0, x1 = A.x0 - d * 0.3, A.x1 + d * 0.7 end
        local heavy, push = CONFIG.HEAVY[m], CONFIG.THROW[m]
        -- (as long as another weapon follows he throws nobody too far away or too high up: he still needs them)
        if last_ then PUSH[1], PUSH[2] = push[1] * CONFIG.FINISH[1], push[2] * CONFIG.FINISH[1]
        else PUSH[1], PUSH[2] = clamp(push[1], -CONFIG.THROW_FAR, CONFIG.THROW_FAR), min(push[2], CONFIG.THROW_LOW) end
        push, S.finish = PUSH, last_
        if A.R and not A.R.gone then K.aimAt(A.R) end
        S.hitX, S.hitY = nil, nil
        if m == 8 then
            -- the whip: only the one he goes for (or the nearest one in its way), and it is pulled to him
            local V = A.R
            if not (V and V.x and not V.gone and (V.x - x) * d > 0.3 and (V.x - x) * d < far + 0.3) then
                V = nil
                local hits, n = bodiesIn(x + d * far * 0.5, S.A.y + 1.1, far * 0.5, 0.9, 6)
                for i = 1, n do if not V or abs(hits[i].x - x) < abs(V.x - x) then V = hits[i].R end end
            end
            if V then
                K.mow(V.x - 0.1, V.x + 0.1, d, nil, M.high, CONFIG.DAMAGE[m], 180 - M.ang, push, heavy, V)
                A.V = V
                felt(A, M, false, last_)
                echo(A, V, CONFIG.DAMAGE[m])
            end
            return
        end
        local n, no = K.mow(x0, x1, d, from, M.high, CONFIG.DAMAGE[m], M.ang, push, heavy, A.R, M.tall)
        if m == 6 then playCues(CONFIG.CUE_HAMMER)
        elseif M.tip then                                   -- (its point strikes the ground)
            K.dustAt(x + d * M.tip * S.F.reach, S.A.y, 1, 1.3)
            K.embersAt(x + d * M.tip * S.F.reach, S.A.y + 0.08, 90 - d * 40, (m == 7) and 2.2 or 1.5, 0.30, 0.02)
        end
        if n + no > 0 then
            felt(A, M, heavy, last_)
            if n > 0 then echo(A, S.hitR, CONFIG.DAMAGE[m]) end
        elseif m == 6 or m == 7 then K.shake(0.10, 0.22) end
    end

    -- WHERE HIS TARGET WILL BE in t seconds (somebody he has just thrown is still flying)
    local function ahead(R, t)
        local x, y, B = K.aimAt(R)
        if not x or not B then return x, y end
        BUD.n = BUD.n + 1
        local vx = getVel(B)
        if vx and abs(vx) > 1.0 then x = x + clamp(vx * t, -3, 3) end
        return x, y
    end
    K.ahead = ahead
    -- HOW FAR FROM IT HE GETS READY: a step further away than where he strikes. (The rapier and the sword's other move go right through it, the hammer leaps, the whip is long enough)
    local function wanted(m)
        if MOVE[m].far then return MOVE[m].far elseif m == 5 or m == 11 then return 2.7 elseif m == 6 then return 3.0 elseif m == 8 then return CONFIG.STAND[8] end
        return CONFIG.STAND[m] + CONFIG.STEP_IN
    end
    -- he shoots off as a pale streak
    local function streak(x1, T)
        K.copyAt("c_run", S.A.x, S.A.y, (x1 >= S.A.x) and 1 or -1, CONFIG.FADE + 0.1, CONFIG.COPY_ALPHA * 0.8, 0)
        playCues(CONFIG.CUE_GO)
        K.rushTo(x1, T, true)
    end
    -- FROM FAR AWAY he runs in while he says the number
    local function runIn(A)
        local R, m = A.R, A.m
        if not R or R.gone or m == 9 or m == 10 then return end
        local x = ahead(R, 0.3)
        if not x then return end
        local d, want = (x >= S.A.x) and 1 or -1, wanted(m)
        local far = abs(x - S.A.x) - want + 0.6
        if far > 1.9 then streak(K.freeSpot(x - d * (want - 0.6), -d), clamp(far / (CONFIG.RUN_IN * S.F.pace), 0.10, 0.36)) end
    end
    -- HE TAKES HIS PLACE, a step away from it: with a little hop backwards when he is too near, on its other side as a streak. For the scythe and the hatchet's other move he sinks into the
    -- ink and stands behind it
    local function place(A)
        A.placed = true
        local R, m, x0 = A.R, A.m, S.A.x
        local x = R and not R.gone and ahead(R, 0.22) or nil
        local d = S.face
        if x then d = (x >= x0) and 1 or -1 end
        local behind = m == 9 or m == 10
        local Q = x and S.auto and S.twoFirst and K.beside(R, 16) or nil
        if Q then                                           -- (AUTO, and his prescript asks for two at once: from the outer side, so that it flies to the other one; the whip pulls it there)
            d = (Q.x >= R.x) and 1 or -1
            if CONFIG.THROW[m][1] < 0 then d = -d end
        elseif x and (behind or (A.count > 1 and rand(0, 1) < (S.boost and 0.8 or CONFIG.SIDES))) then d = -d end      -- (with his power boost he is nearly always on its other side)
        local x1 = x0
        if x then x1 = x - d * wanted(m) elseif A.gold then x1 = x0 + d * rand(-1.5, 2.5) end
        x1 = K.freeSpot(x1, -d)
        A.dir, A.look = d, d
        local far = abs(x1 - x0)
        if behind and x then
            K.discAt(x0, S.A.y + 0.55, 1.15, 0.30)
            K.boltAt(1.1, 0.24, 0.02, x0, S.A.y + 0.75, S.face)
            K.flakesAt(x0, S.A.y + 0.9, 2.0, 0.5)
            playCues(CONFIG.CUE_GONE)
            A.old = nil; S.wp.st = 0
            K.rushTo(x1, clamp(far / (CONFIG.RUN_IN * S.F.pace), 0.10, 0.30), true)
        elseif far < 0.22 then K.turnNow(d)
        elseif far > 3.2 or (x and (x - x0) * (x - x1) < 0) then
            A.old = nil; S.wp.st = 0
            streak(x1, clamp(far / (CONFIG.RUN_IN * S.F.pace), 0.07, 0.30))
        else
            -- (he keeps looking at it while he hops back)
            K.turnNow(d)
            local T_ = clamp(far / 9, 0.08, 0.15) / S.F.pace
            A.backT, A.back0 = T_, S.t
            K.dustAt(x0, S.A.y, 1, 0.7)
            K.rushTo(x1, T_)
        end
    end
    -- HE SNAPS FORWARD to where he strikes. Wherever the target is by now: he is there in a blink
    local function go(A)
        local R, m, d, x0 = A.R, A.m, A.dir, S.A.x
        local x = R and not R.gone and ahead(R, 0.07) or nil
        A.x0, A.x1, A.V = x0, x0, nil
        if x and abs(x - x0) > 11 then x = nil end
        if x and (x - x0) * d < -0.3 then d = -d; A.dir, A.look = d, d; K.turnNow(d) end      -- (it has got past him)
        if MOVE[m].leap then return end                     -- (he comes with his first beat)
        local pass = m == 5 or m == 11 or MOVE[m].through
        if m == 6 then
            -- the leap: over the last metres, and the hammer comes down with him
            local y_ = R and not R.gone and x and ahead(R, 0.38) or nil
            A.x1 = K.freeSpot(y_ and y_ - d * CONFIG.STAND[6] or x0 + d * 1.2, -d)
            A.hop = clamp(abs(A.x1 - x0) / 7.5, 0.34, 0.46) / S.F.pace
            A.hop0 = S.t
            K.copyAt("c_run", x0, S.A.y, d, CONFIG.FADE, CONFIG.COPY_ALPHA * 0.8)
            K.dustAt(x0, S.A.y, 1, 1.0); playCues(CONFIG.CUE_JUMP)
            K.rushTo(A.x1, A.hop)
            return
        end
        local near = x and (x - x0) * d or nil
        local x1 = x0
        if not x then x1 = (pass or m == 8 or m == 17) and x0 or x0 + d * 0.9
        elseif pass then if near < 1.0 or near > 4.5 then x1 = x - d * 2.5 end
        elseif m == 8 or m == 17 then if near < 1.2 or near > CONFIG.STAND[m] + 0.6 then x1 = x - d * CONFIG.STAND[m] end
        else x1 = x - d * CONFIG.STAND[m] end
        x1 = K.freeSpot(x1, -d)
        local far = abs(x1 - x0)
        if far < 0.15 then return end
        local T_ = clamp(far / (CONFIG.RUN_IN * 1.1 * S.F.pace), 0.035, 0.12)
        if far > 4 then streak(x1, T_); return end
        K.copyAt("c_run", x0, S.A.y, (x1 >= x0) and 1 or -1, CONFIG.FADE, CONFIG.COPY_ALPHA * 0.8, 0)
        playCues(CONFIG.CUE_GO)
        K.rushTo(x1, T_)
    end
    -- he was a streak, or in the ink: here he is again, at once in his pose
    local function there(A, D)
        S.hidden = false
        K.pose(D); T.snap = true
        K.turnNow(A.look or S.face)
        K.flakesAt(S.A.x, S.A.y + 0.9, 1.7, 0.42)
        playCues(CONFIG.CUE_THERE)
    end

    function K.attackStep(A)
        local m, W, P1 = A.m, S.wp, POSE[A.m]
        local M = MOVE[m]
        local fast = S.F.pace * CONFIG.SPEED
        local q = (S.t - A.p0) * fast                       -- (how long this part has been going on, in his own time)
        T.quick = 2.6
        S.usedT = S.t
        if A.p == "draw" then
            local pour, F = max(0.02, A.T - 0.07), A.same and 0.04 or CONFIG.FORM_TIME * (A.count > 1 and 0.8 or 1)
            local wait = q < pour or (S.rush and not A.placed)
            if S.hidden and not S.rush then there(A, (A.count == 1 and wait) and POSE.toss or READY[m]) end
            if wait then
                -- he says the number; what is left of the last weapon flows back
                if A.same then if not S.hidden and not S.rush then shape(A.n, 1) end elseif A.old then melt(q / min(pour, 0.09)) end
                if A.did == 0 and q >= 0 then               -- (before that he takes the handle out)
                    A.did = 1
                    if A.old then playCues(CONFIG.CUE_MELT) end
                    if A.count == 1 then K.toss(pour / fast); runIn(A) else place(A) end        -- (in a chain he is already on his way back)
                end
                if A.count == 1 and q >= 0 then K.pose(POSE.toss); T.quick = 7
                elseif A.count == 1 then T.arm, T.fore, T.aim, T.quick = STILL.arm, STILL.fore, STILL.aim, 1.4
                else K.pose(READY[m]); T.quick = 4 end
            else
                if not A.pourT then
                    A.pourT, A.old = S.t, nil
                    if not A.same then playCues(CONFIG.CUE_POUR) end
                    if not A.placed then place(A) end
                end
                if not A.whirl and not A.same and not S.hidden then A.whirl = true; K.whirl(F / fast * ((m == 9 or m == 10) and 0.4 or 1)) end      -- (a whirl of ink round his waist; behind his target he has less time for it)
                K.pose(READY[m]); T.quick = 4
                local k = (S.t - A.pourT) * fast / F
                shape(A.n, A.same and 1 or k)
                if k >= 1 and not S.rush and not S.hidden then
                    if not A.same then playCues(CONFIG.CUE_TIGHT); K.stretch(-0.16, 0.24) end         -- (it snaps into its shape)
                    A.whirl, S.up = nil, 0
                    phase(A, "wind")
                end
            end
            if A.backT and A.p == "draw" then
                -- the little hop
                local k = (S.t - A.back0) / A.backT
                if k >= 1 then A.backT = nil; S.up = 0
                else S.up = CONFIG.HOP * 4 * k * (1 - k) end
            end
        elseif A.p == "wind" then
            -- dead still (for longer before the first blow of a row)
            local wind = M.wind * (A.gold and 0.85 or CONFIG.WIND[(A.count - (A.from or 0) > 1) and 2 or 1]) * (S.boost and 0.75 or 1)
            K.pose(HOLD[m]); T.quick = 7
            if A.did == 0 then
                A.did = 1
                if m == 11 then K.boltAt(1.0, wind / fast + 0.1); playCues(CONFIG.CUE_BOLT)
                elseif m == 5 or m == 3 then A.glint = S.t + 0.45 * wind / fast end
            end
            if A.glint and S.t >= A.glint then A.glint = nil; local tx, ty = K.onWeapon(A.n, 1); K.star(tx, ty, 0.55, 0.16) end      -- (its point glints)
            if q > wind * 0.5 then local z = clamp(q / wind * 2 - 1, 0, 1); K.stretch(-0.07 * z, 0.07 * z, true) end       -- (it gathers itself before the strike)
            -- (the last blow threw it high up: he waits until it comes down to him)
            local R = A.R
            if q >= wind and not (R and R.y and not R.gone and R.y - S.A.y > 2.3 and q < wind + CONFIG.WAIT_FALL * fast) then phase(A, "go"); K.whirlEnd(); go(A) end
        elseif A.p == "go" then
            K.pose(P1.wind or HOLD[m]); T.quick = 9
            if m == 6 then
                local k = clamp((S.t - A.hop0) / A.hop, 0, 1)
                S.up = CONFIG.LEAP * 4 * k * (1 - k)
                if k > 0.70 then phase(A, "swing") end
                return
            end
            if S.rush then
                -- (gliding: what lies along his way gets longer, what stands across it gets wider)
                if not S.hidden then local c = abs(sin(P.aim * D2R)); K.stretch(0.22 * c * c, 0.30 * (1 - c * c), true) end
                return
            end
            if S.hidden then there(A, P1.wind or HOLD[m]) end
            if q >= 0.035 or M.leap then
                if K.ROW[m] then phase(A, "row"); A.beat = 1; use(A); K.rowStep(A, K.ROW[m], P1, fast) else phase(A, "swing") end
            end
        elseif A.p == "row" then K.rowStep(A, K.ROW[m], P1, fast)
        elseif A.p == "swing" then
            local TT = (m == 6) and A.hop * 0.30 * fast or M.swing
            local k = clamp(q / TT, 0, 1)
            if m == 6 then local z = clamp((S.t - A.hop0) / A.hop, 0, 1); S.up = CONFIG.LEAP * 4 * z * (1 - z)
            elseif m == 9 then S.up = 0.24 * sin(k * 3.1416) end    -- (a small hop while he spins: the blade must not go through the ground)
            if A.did == 0 then
                A.did, A.TT = 1, TT
                A.x0, A.x1 = S.A.x, (m == 6) and A.x1 or S.A.x
                use(A)
                if S.gold and A.gold then S.duskT = S.t + TT / fast + 0.24 end        -- (the red skill in his golden form: he is only a dark shape before his own light as long as the cut stands)
                playCues(CONFIG.CUE_SWING[m])
                if m == 5 or m == 11 then
                    -- right through it, to the other side
                    local R = A.R
                    local x = R and not R.gone and K.aimAt(R) or nil
                    local far = x and (x - S.A.x) * A.dir or 1.2
                    if far < 0.3 or far > 6 then far = 1.2 end
                    A.x1 = K.freeSpot(S.A.x + A.dir * (far + 1.5), A.dir)
                    K.copyAt("c_run", S.A.x, S.A.y, A.dir, CONFIG.FADE + 0.12, CONFIG.COPY_ALPHA)
                    K.rushTo(A.x1, M.swing / fast)
                elseif m == 9 then S.spin = { t0 = S.t, T = M.swing / fast, n = 1 } end
                light(A)
            end
            local hit = k >= M.bite
            local e = hit and 1 or K.swing(k / M.bite)
            K.between(P1.wind, P1.hit, e, min(1, e * 1.35))
            T.snap = true
            if m == 8 and e > 0.55 then W.st = 2 end
            local D, g = PULL[m], min(1, e * 1.6)
            if m ~= 6 or A.did < 2 then K.stretch(D[1] * g, D[2] * g * ((D[2] > 0) and 1 + 0.8 * (1 - e) or 1), true) end      -- (widest while it is fastest)
            if hit and A.did < 2 then
                A.did = 2
                if m == 6 then S.up = 0; K.stretch(-0.14, 0.26, true); LIGHT[6](A, S.A.x, S.A.y, A.dir) end      -- (the hammer is squashed on the ground)
                strike(A)
            end
            if k >= 1 then S.up = 0; K.stretch((m == 6) and -0.14 or D[1], (m == 6) and 0.26 or D[2]); phase(A, "stay") end
        elseif A.p == "stay" then
            local D = P1.hit
            if P1.stay and q > ((m == 8) and 0.02 or 0.20) then D = P1.stay end
            K.pose(D); T.quick = 5
            if m == 8 then
                -- he pulls the one he has caught to him; then the whip hangs loose again
                if A.V and q < CONFIG.WHIP_HOLDS then
                    if A.did < 1 then A.did = 1; playCues(CONFIG.CUE_PULL) end
                    if not K.pull(A.V, A.dir, CONFIG.THROW[8][1]) then A.V = nil end
                end
                W.st = (q < 0.14) and 2 or 1
            elseif m == 17 then W.st = (q < 0.20) and 2 or 1 end
            if (A.grand and A.count < A.most) or (not A.grand and goesOn(A)) then
                if q > (S.boost and CONFIG.BOOST_NEXT or A.gold and 0.18 or CONFIG.NEXT_AFTER) then
                    if A.count >= A.most and pressed(A) then goOn(A) end
                    nextWeapon(A, CONFIG.COUNT_NEXT)
                end
            elseif A.grand and q > 0.24 then K.lastAct(A)
            elseif q > M.stay then
                phase(A, "back")
                playCues(CONFIG.CUE_MELT)
                A.still, A.free = false, true
                K.night(0, 0, nil, nil, 0.5)
                local hx, hy = K.W(J.gx or 0, J.gy or 100)
                K.bleed(hx, hy, 2, nil, -0.4, 0.07, K.INK)
            end
        elseif A.p == "back" then
            melt(q / CONFIG.MELT_TIME)
            T.quick = 1.6
            if q > CONFIG.MELT_TIME then
                S.cd.attack = S.t + CONFIG.COOLDOWN
                K.endAct()
            end
        else K.endAct() end
    end

    ---------------------------------------------------------------------
    -- 25. THE WEAPON OF THE YELLOW SKILL. The button SWITCH takes the next one, and when he has nothing else to do he lets it flow out of the handle for a moment, so you see it. Walk, jump or press a skill,
    --     and he drops that at once
    ---------------------------------------------------------------------
    K.newAct, K.phase = newAct, phase
    -- he stands there and has nothing to do (or only something that can be broken off at any time)
    function K.idles()
        local A = S.act
        return not ((A and not A.free) or S.ride or S.gear == "bike" or S.next or S.air or S.rush or S.hidden or S.down or abs(S.wantVx or 0) > 0.1 or abs(S.vx or 0) > 0.8 or S.t - S.painT < CONFIG.HURT_TIME)
    end
    -- (after his nine weapons come the secret ones, as many as he has: 24d. only9: none of those)
    function K.switch(quiet, only9)
        local w, g = S.yellow or 0, nil
        if quiet or only9 then
            for _ = 1, 9 do w = w % 9 + 1; if K.can(w) then break end end
        else
            w, g = K.nextGear(w)
        end
        S.yellow = w
        if quiet then return end
        if K.setGear(g) then K.did("switch", 1); return end -- (it was a secret one, or he puts one away)
        playCues(CONFIG.CUE_SWITCH)
        local A = S.act
        if A and A.kind == "show" then                      -- (he is still showing you the one before: it takes the new shape)
            A.old = (S.wp.st > 0) and S.wp.n or nil
            A.n, A.pourT = w, nil
            phase(A, "draw")
        elseif not S.auto and K.idles() then
            if A then K.endAct() end
            A = newAct("show")
            A.still, A.free, A.n = false, true, w
            phase(A, "draw")
            A.p0 = S.t + K.takeOut()
        end
        K.did("switch", 1)
    end
    function K.showStep(A)
        local q = S.t - A.p0
        S.usedT = S.t
        if abs(S.wantVx or 0) > 0.1 or S.air or S.t - S.painT < CONFIG.HURT_TIME then
            if S.wp.st > 0 then local x, y = K.W(J.gx or 0, J.gy or 100); K.bleed(x, y, 2, nil, -0.4, 0.07, K.INK) end
            K.endAct()
            return
        end
        T.quick = 4
        if A.p == "draw" then
            if q < 0 then return end                        -- (his hand is still at the pocket)
            K.pose(READY[A.n])
            if A.old and q < 0.08 then melt(q / 0.08); return end
            if not A.pourT then A.pourT, A.old = S.t, nil; playCues(CONFIG.CUE_POUR) end
            local k = (S.t - A.pourT) / 0.15
            shape(A.n, k)
            if k >= 1 then phase(A, "hold"); playCues(CONFIG.CUE_TIGHT); K.stretch(-0.16, 0.24); local x, y = K.onWeapon(A.n, 1); K.star(x, y, 0.45, 0.18) end
        elseif A.p == "hold" then
            K.pose(READY[A.n])
            if q > 0.75 then phase(A, "back"); playCues(CONFIG.CUE_MELT) end
        else
            melt(q / CONFIG.MELT_TIME)
            T.quick = 1.6
            if q > CONFIG.MELT_TIME then K.endAct() end
        end
    end

    ---------------------------------------------------------------------
    -- 26. HIS GOLDEN FORM. The first time his health is at 0 he bends under the last hit, and then he does not fall: he turns the burnt side of his face to you, takes the golden handle out and looks
    --     at it like at a pocket watch. It ticks. Then a curtain of smoke closes over his face, and when it lifts the burn is worse and burns, and his hair has got grey. Golden fire bursts out of
    --     him, whoever is near is thrown back, and he puts the handle away. It burns behind him from now on, until that health is gone too (28)
    ---------------------------------------------------------------------
    local Gold = { fire = 0 }
    function K.fullHealth() return (S.form == 2) and CONFIG.HEALTH_GOLDEN or CONFIG.HEALTH end
    function K.setForm(n)
        local two = n == 2
        S.form, S.gold = n, two and Gold or nil
        Gold.fire = two and 1 or 0
        K.pace()
    end
    -- calm: nobody has hit him, you have chosen it in the debug window
    function K.startChange(calm)
        K.breakOff(); K.letAllGo()                          -- (whatever he was doing: it is over)
        local A = newAct("change")
        phase(A, "hit")
        S.aged, S.slide = nil, 0
        S.wantVx = 0
        S.n.golden = S.n.golden + 1
        A.calm = calm or false
        if calm then return end
        local x, y = K.W(6, 150)
        K.gore(x, y, 1.15, (S.face > 0) and 20 or 160); K.bleed(x, y, 2, S.face, 1.0)
        K.hitStop(0.10); K.shake(0.10, 0.25)
        playCues(CONFIG.CUE_DOWN)
    end
    local function burst(A)
        phase(A, "burst")
        K.setForm(2)
        S.hp = K.fullHealth()
        local x, y, G = S.A.x, S.A.y, CONFIG.CHANGE_PUSH
        Gold.fire = 1.9
        K.flakesAt(x, y + 1.05, 3.4, 0.7)
        K.ring(x, y + 0.05, 2.6, 0.6, 0, 0.12, 0.32, 0.14)
        K.boltAt(1.4, 0.36)
        K.glowAt(x, y + 1.1, 3.4, 0.9)
        K.dustAt(x, y, 2, 1.3)
        K.shake(0.16, 0.45); K.kick(0, 0.18)
        if A.cam then K.camGlide(x, y + 1.25, min(A.cam.z, 2.7), 0.16) else K.punch(x, y + 1.1, CONFIG.PUNCH_NEAR[2], 0.22) end
        playCues(CONFIG.CUE_FLARE)
        for _, R in pairs(S.life.roots) do
            if R.x and not (R.gone or R.piece) and abs(R.x - x) < G[1] and abs(R.y - y - 1) < 3 then
                local d = 1 - 0.5 * abs(R.x - x) / G[1]
                pushBody(R, ((R.x >= x) and 1 or -1) * G[2] * d, G[3] * d)
            end
        end
        log(string.format("[Outis] his golden form: health %d", S.hp))
    end
    function K.changeStep(A)
        local q, C = S.t - A.p0, CONFIG.CHANGE
        T.quick = 4
        S.usedT = S.t
        -- (the burnt side of his face is the one you see when he looks to the left)
        if A.p ~= "hit" and A.p ~= "calm" then
            S.wantFace = -1
            if S.face ~= -1 and S.t - S.turnT > 0.12 then S.face, S.turnT = -1, S.t end
        end
        if A.p == "hit" then
            -- that one was too much: he bends back and holds his face
            if S.air then A.p0 = S.t; T.lean = T.lean - 12; return end           -- (he comes down first)
            if not A.calm then K.pose(POSE.hurt); T.quick = 7 end
            if A.did == 0 then A.did = 1; if not A.calm then K.painAt(C[1], 0.26) end end
            if A.calm or q >= C[1] then
                phase(A, "take")
                K.takeOut(true)
                if CONFIG.DARK > 0 then K.night(min(0.9, CONFIG.DARK * 1.2), 40, "black", 0.5) end
                A.cam = K.camTake(12)
                if A.cam then K.camGlide(S.A.x - 0.10, S.A.y + 1.30, min(A.cam.z, CONFIG.CHANGE_NEAR[1]), 0.60, true) end
            end
        elseif A.p == "take" then
            -- ...and then he stands there quite calmly, and takes something out of his breast pocket
            K.watchPose(q)
            if (S.out and S.reach == 0 and q > 0.26) or q > 1.2 then
                S.out, S.reach, S.left = true, 0, true
                phase(A, "watch")
                playCues(CONFIG.CUE_OPEN)
            end
        elseif A.p == "watch" then
            -- HE LOOKS AT THE GOLDEN HANDLE LIKE AT A WATCH. It ticks; with every tick it swings a little on its chain and glints
            K.pose(POSE.watch)
            local k = easeIO(clamp(q / 0.20, 0, 1))
            S.slide = CONFIG.WATCH_UP * k
            T.nod = -15 * k
            if q > 0.24 + 0.40 * A.did and q < C[2] - 0.08 then
                A.did, A.tick = A.did + 1, S.t
                playCues(CONFIG.CUE_WATCH[A.did % 2 + 1])
                local x, y = K.W(J.gx + J.dx * (S.slide + 8), J.gy + J.dy * (S.slide + 8))
                K.star(x, y, 0.10, 0.13)
            end
            if A.tick then
                local u = clamp((S.t - A.tick) / 0.24, 0, 1)
                T.aim = T.aim + ((A.did % 2 == 0) and 7 or -7) * sin(u * pi) * (1 - 0.4 * u)
                T.nod = T.nod - 2.5 * sin(u * pi)
            end
            if q > C[2] then phase(A, "smoke"); A.tick = nil end
        elseif A.p == "smoke" then
            -- HIS FACE CHANGES. The burn hurts again: his hand closes round the handle and his head goes up. Smoke wells up from his collar and closes over his face; when it lifts he is another one
            K.pose(POSE.scorch)
            if A.did == 0 then
                A.did = 1; T.quick = 9
                local x, y = K.W(J.nx + 1, J.ny + 13)
                K.veil(x, y, S.face)
                playCues(CONFIG.CUE_SMOKE)
                if A.cam then K.camGlide(S.A.x - 0.12, S.A.y + 1.47, min(A.cam.z, CONFIG.CHANGE_NEAR[2]), 0.36) end
            end
            if not S.aged and q > 0.40 then S.aged = true end                                   -- (it is closed: nobody sees it)
            if A.did == 1 and q > 0.58 then A.did = 2; playCues(CONFIG.CUE_LIFT) end
            S.slide = CONFIG.WATCH_UP * (1 - easeIO(clamp(q / 0.16, 0, 1)))
            T.nod = lerp(12, 1, easeIO(clamp((q - 0.10) / 0.50, 0, 1)))
            if q < 0.5 then T.hx = ((S.pic % 4 < 2) and 0.7 or -0.7) * (1 - q / 0.5) end         -- (he trembles)
            if not A.woke and q > C[3] - 0.50 then A.woke = true; playCues(CONFIG.CUE_WAKE) end
            if q > C[3] then S.slide = nil; burst(A) end
        elseif A.p == "burst" then
            K.pose(POSE.rise); T.quick = 6
            local k = clamp(q / C[4], 0, 1)
            Gold.fire = 1 + 0.9 * (1 - k) ^ 2               -- (it shoots up, and then it burns calmly)
            if q > C[4] then Gold.fire = 1; phase(A, "calm"); K.night(0, 0, nil, nil, 0.6); K.camBack(0.7) end
        else
            -- he lowers his arms and stands there as if nothing had happened, one hand in its pocket, the other one, with the handle, on his chest
            K.pose(POSE.idle, easeIO(clamp(q / 0.35, 0, 1)))
            T.quick, T.aim = 1.2, POSE.pull2.aim
            K.nearHand(POSE.idle.arm)
            if q > 0.25 then A.still, A.free = false, true end
            if q > C[5] or (A.free and (S.air or abs(S.wantVx or 0) > 0.1)) then K.endAct() end
        end
    end

    ---------------------------------------------------------------------
    -- 26b. THE END OF THE RED SKILL, the same one in both of his forms. Eight attacks with the others (in his golden form they are quicker, see K.startFinale), then the scythe goes round and round the
    --      one with the mark. Light bursts out of his hands and is gone, and for a moment there is not a sound: he stands there with the scythe high over his head, a dark shape before the light. The camera shoots over to the others, everything is black, and one
    --      last cut goes across the whole screen. White; then he stands on the far side with his back to it (and to you), one hand in his pocket, the scythe low in the other one
    ---------------------------------------------------------------------
    function K.startFinale(R)
        local A = newAct("attack", R)
        A.gold, A.grand, A.most = true, true, max(1, CONFIG.GOLDEN_HITS)
        K.pace(true)
        K.newPack(); newRow()
        if CONFIG.DARK > 0 then K.night(min(0.9, CONFIG.DARK * 1.2), 40, "black", 0.25) end
        nextWeapon(A, CONFIG.TOSS_TIME + 0.07, K.takeOut())
    end
    -- after the eighth attack: the scythe. (Switched off in the debug window: another big one does its work)
    function K.lastAct(A)
        A.kind, A.old = "golden", (S.wp.st > 0) and S.wp.n or nil
        S.up = 0
        A.n, A.m, A.round = K.can(9) and 9 or K.can(7) and 7 or K.can(4) and 4 or any() or 9, 9, 0
        if A.n == 8 then A.n = 9 end                        -- (a whip hangs down: he can't stand there with it)
        local R = S.mark
        if not (R and R.x and not R.gone) then R = K.target(CONFIG.GOLDEN_FAR + 8) end
        A.R = R
        phase(A, "call")
    end
    local function away(A) return (A.R and not A.R.gone) and K.aimAt(A.R) or nil end
    local BLADE_AT = { { 76, 81 }, { 151, 53 }, { 236, 22 } }          -- (three places along the scythe as it lies there at the end, from the floor under his hips)
    -- the scythe goes round once: every time its light lies differently in the air: under him, over him, flat all about him
    local function round(A, r, share)
        local x, y, n_ = S.A.x, S.A.y, A.round
        if n_ % 2 == 1 then K.ring(x, y + 1.0, r * 1.05, 1.0, (n_ % 4 - 2) * 9, 0.09, 0.14, 0, false, 0, A.dir)
        else K.sickle(x + A.dir * 0.3, y + 1.05, r, 0.56, (n_ % 4 == 0) and rand(-18, 4) or rand(168, 196), A.dir, 0.10) end
        S.hitX, S.hitY = nil, nil
        local n, no = K.mow(x - r, x + r, A.dir, x, 1.02, CONFIG.DAMAGE[9] * share, 8, share > 1 and CONFIG.THROW[9] or nil, share > 1, nil)
        if n + no > 0 then playCues(CONFIG.CUE_BITE); K.hitStop(share > 1 and 0.12 or 0.04); K.shake(0.05, 0.12); K.punch(S.hitX or x, S.hitY or y + 1, CONFIG.PUNCH_NEAR[share > 1 and 1 or 3], 0.08) end
    end
    function K.goldenStep(A)
        local q, W = S.t - A.p0, S.wp
        T.quick = 3
        S.usedT = S.t
        if A.p == "call" then
            -- the scythe takes its shape
            local k = clamp(q / 0.26, 0, 1)
            K.pose(POSE[9].wind)
            if k < 0.3 and A.old then melt(k / 0.3) else
                A.old = nil
                shape(A.n, (k - 0.3) / 0.7)
                if A.did == 0 then A.did = 1; playCues(CONFIG.CUE_POUR); K.whirl(0.18) end
            end
            if q > 0.30 then W.st, W.form = 1, 1; phase(A, "flurry"); K.whirlEnd() end
        elseif A.p == "flurry" then
            -- from one side of it to the other, each time once all the way round
            local each = 0.19
            local i = floor(q / each)
            K.pose((i % 2 == 0) and POSE[9].hit or POSE[9].wind); T.quick = 8
            if i ~= A.round - 1 then
                if i >= CONFIG.GOLDEN_FLURRY then phase(A, "coil"); A.x0 = nil; return end
                A.round = i + 1
                local x = away(A)
                local d = (i % 2 == 0) and 1 or -1
                if x then
                    K.copyAt("c_run", S.A.x, S.A.y, S.face, 0.22, CONFIG.COPY_ALPHA * 0.8)
                    K.rushTo(K.freeSpot(x - d * 0.9, -d), 0.06)
                end
                A.dir = d
                K.turnNow(d)
                if A.gold then S.duskT = S.t + 0.24 end
                S.spin = { t0 = S.t, T = 0.16, n = 1 }
                K.stretch(0.20, 0.14)
                playCues(CONFIG.CUE_ROUND)
                A.cutAt = S.t + 0.06
            end
            if A.cutAt and S.t >= A.cutAt then A.cutAt = nil; round(A, 2.45, (A.round >= CONFIG.GOLDEN_FLURRY) and 1.1 or 0.5) end
        elseif A.p == "coil" then
            -- wound up low, then one huge cut upwards
            local x = away(A)
            if not A.x0 then
                A.x0 = S.A.x
                S.spin = nil
                local d = A.dir
                if x then d = (x >= S.A.x) and 1 or -1; K.rushTo(K.freeSpot(x - d * 1.5, -d), 0.07) end
                A.dir = d
                K.turnNow(d)
            end
            if q < 0.24 then K.pose(POSE.coil); T.quick = 7; return end
            K.pose(POSE.high); T.quick = 9
            if A.did == 0 then
                A.did = 1
                local sx, sy = K.W(J.sx, J.sy)
                if A.gold then S.duskT = S.t + 0.20 end
                K.slash(sx, sy, A.dir, -62, 214, 0.05, 2.9, false, 0.12, 1)
                playCues(CONFIG.CUE_SWING[7])
                K.stretch(0.34, 0.20)
                A.cutAt = S.t + 0.045
            end
            if A.cutAt and S.t >= A.cutAt then
                A.cutAt = nil
                local d = A.dir
                S.hitX, S.hitY = nil, nil
                local n = K.mow(S.A.x - d * 0.4, S.A.x + d * 3.0, d, nil, 1.1, CONFIG.DAMAGE[9], 62, { 1.2, 6.5 }, true, nil)
                if n > 0 then playCues(CONFIG.CUE_SLAM); K.hitStop(0.14); K.shake(0.12, 0.3); K.kick(0, 0.25); K.punch(S.hitX or S.A.x, S.hitY or S.A.y + 1.2, CONFIG.PUNCH_NEAR[2], 0.20) end
            end
            if q > 0.52 then
                phase(A, "high")
                A.cam = K.camTake(8)
                -- (in his first form everything is bright for the blink of an eye, then the dark closes in on him: 19g)
                if A.gold or CONFIG.GOLDEN_NIGHT <= 0 then K.night(CONFIG.NIGHT, 4, "black", 0.10) else K.night(0, 0, nil, nil, 0.10) end
                playCues(CONFIG.CUE_HIGH)
            end
        elseif A.p == "high" then
            -- the scythe over his head: light bursts out of his hands with two long needles that cross in it, and is gone. Then nothing moves (but his golden light), and there is not a sound
            K.pose(POSE.high); T.quick = 6
            local hx, hy = K.W(J.gx or 0, J.gy or 240)
            if A.did == 0 then
                A.did = 1
                K.clearFx("cutA"); K.clearFx("cutB")
                K.star(hx, hy, 2.1, 0.20)
                K.glowAt(hx, hy, 2.6, 0.8)
                K.needle(hx, hy, 12 * A.dir, 5.6, 0.36, 0.02, 0.9); K.needle(hx, hy, -58 * A.dir, 3.8, 0.36, 0.02, 0.9)
                K.shake(0.05, 0.12)
                if A.cam then K.camGlide(S.A.x, S.A.y + 1.75, min(A.cam.z, 2.3), 0.42, true) end
            end
            if A.did == 1 and q > 0.14 then A.did = 2; K.say(min(9, A.count - (A.from or 0) + 1), true) end       -- (in the silence, the last number: Neuf)
            S.shade = lerp(1, 0.10, clamp((q - 0.06) / 0.28, 0, 1))
            if q > 0.80 then
                phase(A, "shot")
                K.hush()
                local x = away(A)
                if A.cam then K.camGlide(x or S.A.x - A.dir * 2, S.A.y + 1.2, min(A.cam.z, 1.7), 0.08) end
                playCues(CONFIG.CUE_SHOT)
            end
        elseif A.p == "shot" then
            -- the camera shoots over to them
            K.pose(POSE.high)
            S.shade = 0.10
            if q > 0.07 then
                phase(A, "dark")
                S.hidden, S.blank = true, true
                K.night(1, 2, "black", 0.012, nil, 2)
                K.clearFx()
                playCues(CONFIG.CUE_DARK)
            end
        elseif A.p == "dark" then
            -- nothing to be seen but black; meanwhile he goes right through all of them, and nobody moves any more
            if A.did == 0 then
                A.did = 1
                local x, y = away(A), nil
                A.cx, A.cy = x or S.A.x + A.dir * 2, S.A.y + 1.15
                if x then K.rushTo(K.freeSpot(x + A.dir * 2.6, A.dir), 0.05) else A.dir = -A.dir end
                for _, R in pairs(S.life.roots) do
                    if R.x and not (R.gone or R.piece) and abs(R.x - A.cx) < CONFIG.GOLDEN_WIDE + 1 and abs(R.y - S.A.y - 1) < 6 then K.hold(R, 1.3) end
                end
            end
            if q > 0.15 then
                phase(A, "last")
                local R, x, y = A.R, A.cx, A.cy
                if R and R.x and not R.gone then x, y = R.x, clamp(R.y, S.A.y + 0.8, S.A.y + 1.7); A.cx, A.cy = x, y end
                -- THE CUT, from very near; then the camera gets away from it
                K.night(CONFIG.NIGHT, 3, "black", 0.01, 0.08)
                K.giantAt(x, y, CONFIG.LAST_TURNED * A.dir, 26, 2.4, 0.60, 0.10)
                K.star(x, y, 4.6, 0.74)
                K.glowAt(x, y, 4.6, 1.2); K.flakesAt(x, y, 4.2, 1.1)
                K.needle(x, y, (CONFIG.LAST_TURNED + 96) * A.dir, 5.0, 0.5, 0.02, 0.7)
                if A.cam then K.camTo(x + 0.35 * A.dir, y + 0.05, min(A.cam.z, 0.85)) end
                K.shake(0.16, 0.30); K.kick(A.dir * 0.25, 0.25)
                playCues(CONFIG.CUE_LAST)
            end
        elseif A.p == "last" then
            -- it stands there, and nothing else moves
            if A.did == 0 and q > 0.07 then A.did = 1; if A.cam then K.camGlide(A.cx, S.A.y + 1.45, 2.6, 0.17) end end
            if A.did == 1 and q > 0.26 then A.did = 2; if A.cam then K.camGlide(A.cx, S.A.y + 1.5, 2.9, 0.5) end end
            if q > 0.66 then
                phase(A, "white")
                K.night(1, 1, "white", 0.012, nil, 2)
                playCues(CONFIG.CUE_WHITE)
            end
        elseif A.p == "white" then
            -- all white: only now they are cut
            if A.did == 0 and q > 0.03 then
                A.did, A.over = 1, true                     -- (when the white goes the map is as bright as ever)
                K.clearFx()
                local w = CONFIG.GOLDEN_WIDE
                S.clean = true
                local n = K.mow(A.cx - w, A.cx + w, A.dir, S.A.x, 1.1, CONFIG.GOLDEN_LAST, CONFIG.LAST_TURNED, { 3.0, 4.2 }, true, nil, 7)        -- (however high up they are; away from him to both sides)
                S.clean = false
                K.letAllGo()                                -- (whoever stood just outside of it may move again too)
                if n > 0 then log("[Outis] the last cut: " .. n .. ((n == 1) and " living" or " livings")) end
            end
            if q > 0.11 then
                phase(A, "stand")
                local B, W_ = SHAPE.behind, S.wp
                S.hidden, S.blank, S.behind, S.shade, S.rush = false, false, true, 1, nil
                S.wp.n, S.wp.st, S.wp.form, S.wp.al = A.n, 1, 1, 1
                W_.ax, W_.ay, W_.t0 = 0, B.flat - 1, 1e9           -- (it lies on its flat side)
                S.wantFace = A.dir; K.turnNow(A.dir)
                K.pose(POSE.finish); T.snap = true
                K.night(1, 0.03, "white", 0.001, 0.22, 1)              -- (now the white is behind him, and it goes)
                K.shake(0.05, 0.25)
                -- ink is still tearing off the scythe
                local d = A.dir
                for i = 1, 2 do local x, y = K.W(BLADE_AT[i][1], BLADE_AT[i][2]); K.flakesAt(x, y, 1.5 + 0.4 * i, 0.85 + 0.2 * i, -d * 0.7) end
                K.smoke(S.A.x + d * BLADE_AT[3][1] * PXM, S.A.y + 0.10, 1.7, 0.9, -d * 0.5, nil, 0.55, 0.40, 0.12)
                if A.cam then
                    K.camTo(S.A.x + d * 0.10, S.A.y + 0.95, 1.25)
                    K.camGlide(S.A.x + d * 0.35, S.A.y + 1.15, 1.95, 0.22)
                end
            end
        elseif A.p == "stand" then
            -- IT IS OVER. He stands there with his back to them
            K.pose(POSE.finish)
            if A.did == 0 and q > 0.23 then A.did = 1; if A.cam then K.camGlide(S.A.x + A.dir * 0.35, S.A.y + 1.3, 2.35, 1.4) end end
            if q > CONFIG.LAST_STANDS then
                phase(A, "calm")
                playCues(CONFIG.CUE_MELT)
                K.camBack(0.8)
            end
        elseif A.p == "calm" then
            -- the scythe is ink again and runs back into the handle; then he turns round
            T.quick = 1.0
            if W.st > 0 then melt(q / CONFIG.MELT_TIME) end
            if A.did == 0 and q > CONFIG.MELT_TIME then A.did = 1; S.spin = { t0 = S.t, T = 0.13, half = true }
            elseif A.did == 1 and not S.spin then A.did = 2; S.behind = false; T.snap = true; A.still, A.free = false, true end
            if q > CONFIG.MELT_TIME + 0.26 then S.cd.attack = S.t + CONFIG.COOLDOWN; K.endAct() end
        else K.endAct() end
    end
    -- whatever he was doing: it is over
    function K.breakOff()
        if S.ride then K.rideOver() end                     -- (his motorcycle falls apart under him)
        local A = S.act
        if A and A.kind == "change" and S.form ~= 2 then K.setForm(2); S.hp = K.fullHealth() end        -- (something went wrong on the way into his golden form: he is in it all the same)
        if A then K.endAct() end
        K.night(0, 0, nil, nil, 0.3); K.hush(); K.camBack(0.3)
        S.next, S.rush = nil, nil
    end
end
