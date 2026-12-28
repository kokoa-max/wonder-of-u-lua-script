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
                K.copyAt("c_stand", S.A.x, S.A.y, S.face, CONFIG.FADE)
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
        local stopped = S.t - S.stopT < CONFIG.HURT_TIME and not S.down and not (A and A.still)
        if stopped then want = 0 end
        if not rushCheck() then
            if stopped then if abs(Wk.vx) > 0.03 then setVel(Wk.e, 0, Wk.vy); Wk.vx = 0 end else K.walkerDrive(want) end
        end
        if S.wantFace and S.wantFace ~= S.face and not S.down and not (A and A.still) and S.t - S.turnT > 0.12 then S.face, S.turnT = S.wantFace, S.t end
        -- coming down from a jump: a thud, dust, his knees give a little
        if S.wasAir and not S.air and (S.fallV or 0) < -3 then S.landT = S.t; playCues(CONFIG.CUE_LAND); K.dustAt(S.A.x, S.A.y, 2, 1.0) end
        if S.air then S.fallV = min(S.fallV or 0, Wk.vy) else S.fallV = 0 end
        S.wasAir = S.air
    end
    function K.jump()
        local Wk = S.walker
        if not Wk or S.down or S.hidden or (S.act and S.act.still) or S.t - S.jumpT < CONFIG.JUMP_COOLDOWN or (Wk.vy or 0) > 1.0 or (Wk.vy or 0) < -2.5 then return end
        S.jumpT = S.t
        setVel(Wk.e, Wk.vx, CONFIG.JUMP_SPEED); Wk.vy = CONFIG.JUMP_SPEED
        K.dustAt(S.A.x, S.A.y, 1, 0.8); playCues(CONFIG.CUE_JUMP)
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
            if q.R and not q.R.gone then K.letGo(q.R); pushBody(q.R, q.vx, q.vy) end
            q.R = nil
        end
        THROWN.n = 0
    end
    function K.hitStop(time)
        time = time * CONFIG.HIT_STOP
        if time < 0.01 then return end
        S.stop = max(S.stop or 0, time)
        for i = 1, THROWN.n do local R = THROWN[i].R; if R and not R.gone then K.hold(R, 0.6) end end
        local Wk = S.walker
        if Wk then setVel(Wk.e, 0, S.air and Wk.vy or 0) end
    end
    -- it goes through a living at (x, y). ang = the way the weapon moves there (degrees in the world); push = { along dir, up }; nth: the first two of a blow get the whole light
    local function cutLiving(R, x, y, dir, dmg, ang, push, heavy, nth)
        if not R or R.gone or not x then return end
        local mx, my = cos(ang * D2R), sin(ang * D2R)
        K.hurtBody(R, dmg * S.F.dmg, not heavy)
        if push then throw(R, dir * push[1], push[2]) end
        K.bleed(x, y, heavy and 2 or 1, (mx >= 0) and 1 or -1, heavy and 1.6 or 0.8)
        K.gore(x, y, heavy and rand(1.1, 1.25) or rand(0.95, 1.1), ang)
        if heavy then K.gore(x, y, rand(0.9, 1.0), ang + ((mx >= 0) and -1 or 1) * rand(24, 40), 0.07) end
        if nth <= 2 then K.bite(x, y, dir, ang, heavy) else K.sparkAt(x, y, 1.2) end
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
        return done, no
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
-- 23. WHO CARRIES HIS MARK: exactly one living. He stays on it until it is dead or gone; whoever hits him gets it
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
    end
    -- the living he goes for now: the one with the mark, or the nearest one
    function K.target(far)
        local R = S.mark
        if good(R, far or CONFIG.SEEK) and not R.dead then return R end
        R = K.seek(far or CONFIG.SEEK)
        if R and not R.dead then S.mark = R end
        return R
    end
    -- the button MARK: the next living gets it (from the left to the right, then from the beginning)
    function K.nextMark()
        local now_, best, first = S.mark, nil, nil
        for _, R in pairs(S.life.roots) do
            if good(R, 45) and not R.dead and R ~= now_ then
                if now_ and now_.x and R.x > now_.x and (not best or R.x < best.x) then best = R end
                if not first or R.x < first.x then first = R end
            end
        end
        local R = best or first
        if not R then S.life.mapAsk = true; log("[Outis] MARK: he knows of nobody else"); return end
        S.mark = R
        K.faceTo(R.x)
        log("[Outis] MARK: the next one carries his flower now")
    end
    -- GOLDEN PHASE: somebody else than the marked one, and not the same one twice in a row
    local L = {}
    function K.other(last)
        local n, M = 0, S.mark
        local cx = M and M.x or S.A.x
        for _, R in pairs(S.life.roots) do
            if good(R) and R ~= M and not R.dead and not R.piece and abs(R.x - cx) < CONFIG.GOLDEN_FAR and abs(R.y - S.A.y - 1) < 3 then n = n + 1; L[n] = R end
        end
        if n == 0 then return M end
        local R = L[math.random(n)]
        if R == last and n > 1 then for i = 1, n do if L[i] ~= last then R = L[i]; break end end end
        for i = 1, n do L[i] = nil end
        return R
    end
end

---------------------------------------------------------------------
-- 24. HIS ATTACKS. One attack: the number rolls, the liquid takes its shape (draw), he is with his target (go), stands ready (wind), strikes (swing), stands dead still in the last pose (stay),
--     and either the next number rolls or the liquid flows back into the handle (back)
---------------------------------------------------------------------
do
    -- wind: he stands ready for so long; swing: so long the strike takes; bite: when in it it hits (0..1); stay: so long he holds the last pose; stop: everything stands still for so long.
    -- high: how high above the ground it hits; ang: the way the weapon moves there (0 = ahead, 90 = up). b0, b1, r: the way of its tip round his shoulder (degrees, metres)
    local MOVE = {
        { wind = 0.22, swing = 0.06, bite = 0.60, stay = 0.52, stop = 0.13, high = 1.08, ang = 4 },                                             -- lance
        { wind = 0.12, swing = 0.09, bite = 0.62, stay = 0.50, stop = 0.07, high = 1.15, ang = 74, b0 = -65, b1 = 201, r = 1.42, tall = 2.6 },              -- hatchet
        { wind = 0.26, swing = 0.05, bite = 0.60, stay = 0.62, stop = 0.06, high = 1.24, ang = 0 },                                             -- stiletto
        { wind = 0.18, swing = 0.09, bite = 0.62, stay = 0.60, stop = 0.11, high = 1.00, ang = -58, b0 = 259, b1 = 52, r = 1.72, tall = 2.8 },              -- bastard sword
        { wind = 0.30, swing = 0.09, bite = 0.55, stay = 0.56, stop = 0.08, high = 1.08, ang = 0 },                                             -- rapier
        { wind = 0.10, swing = 0.09, bite = 0.80, stay = 0.55, stop = 0.15, high = 0.75, ang = -70, b0 = 267, b1 = 64, r = 1.95, tall = 2.6 },              -- hammer
        { wind = 0.26, swing = 0.10, bite = 0.62, stay = 0.66, stop = 0.16, high = 1.00, ang = -62, b0 = 271, b1 = 60, r = 2.70, tall = 3.4 },              -- greatsword
        { wind = 0.22, swing = 0.08, bite = 0.85, stay = 0.62, stop = 0.05, high = 1.30, ang = 180, b0 = 257, b1 = 92, r = 2.90, tall = 3.0 },              -- whip
        { wind = 0.16, swing = 0.22, bite = 0.45, stay = 0.48, stop = 0.08, high = 1.02, ang = 8 },                                             -- scythe
        { wind = 0.10, swing = 0.08, bite = 0.62, stay = 0.60, stop = 0.08, high = 1.02, ang = 12, b0 = 110, b1 = -78, r = 1.42, tall = 2.4 },              -- hatchet, the other move
        { wind = 0.10, swing = 0.11, bite = 0.55, stay = 0.52, stop = 0.08, high = 0.95, ang = 58, b0 = 62, b1 = 250, r = 1.90, tall = 2.8 },               -- bastard sword, the other move
    }
    -- HOW THE WEAPON IS DRAWN OUT in the strike: { along itself, across }. A stab makes it long and thin, a swing longer and wider (0.4 = 40 % more)
    local PULL = { { 0.42, -0.22 }, { 0.30, 0.42 }, { 0.62, -0.25 }, { 0.20, 0.60 }, { 0.58, -0.22 }, { 0.24, 0.16 }, { 0.18, 0.46 }, { 0.16, 0.9 }, { 0.14, 0.12 }, { 0.32, 0.42 }, { 0.24, 0.60 } }
    -- the pose in which he stands while the liquid takes its shape
    local READY = {}
    for m = 1, 11 do READY[m] = POSE[m].carry or POSE[m].wind end
    READY[6], READY[10], READY[11] = POSE[4].wind, POSE[2].wind, POSE[2].wind
    local STILL = { arm = 24, fore = 58, aim = 108 }        -- (while the number rolls he holds the handle out in front of him)

    local function phase(A, p) A.p, A.p0, A.did = p, S.t, 0 end
    -- THE DRAW: any of his weapons. It works like a pack of cards: a weapon that was drawn stays out until all the others had their turn, and it is never the same one twice in a row.
    -- In the golden phase the scythe is kept for the end, so its eight attacks show the eight other weapons
    local last, OUT = 0, {}
    function K.newPack() for i = 1, 9 do OUT[i] = false end end
    local function draw(not9)
        local W, k = CONFIG.WEAPONS, 0
        local n = seqLen(W)
        for i = 1, n do local w = W[i]; if WEAPON[w] and not OUT[w] and w ~= last and not (not9 and w == 9) then k = k + 1 end end
        if k == 0 then return nil end
        k = math.random(k)
        for i = 1, n do
            local w = W[i]
            if WEAPON[w] and not OUT[w] and w ~= last and not (not9 and w == 9) then
                k = k - 1
                if k == 0 then return w end
            end
        end
        return nil
    end
    function K.pickWeapon(not9)
        local w = draw(not9)
        if not w then K.newPack(); w = draw(not9) or last end
        if not WEAPON[w] then w = 1 end
        OUT[w], last = true, w
        return w
    end
    local function nextWeapon(A, T)
        A.count, A.again, A.old = A.count + 1, false, (S.wp.st > 0) and S.wp.n or nil
        A.n = A.list and A.list[A.count] or K.pickWeapon(A.gold)
        if not WEAPON[A.n] then A.n = 1 end
        last = A.n
        local L = CONFIG.MOVES[A.n]
        A.m = L and L[math.random(max(1, seqLen(L)))] or A.n
        if not MOVE[A.m] then A.m = A.n end
        A.T = T
        if A.gold then A.R = K.other(A.R) else if not A.R or A.R.gone or A.R.dead or (A.R ~= S.mark and not A.list) then A.R = K.target() end end
        if A.R and A.R.x and not A.R.gone then S.face = (A.R.x >= S.A.x) and 1 or -1 end
        S.wantFace = S.face
        phase(A, "draw")
        K.roll(A.n, T / S.F.pace)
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
    -- list: these weapons in this order (his answer); most: so many attacks in a row
    function K.startAttack(R, list, most)
        local A = newAct("attack", R)
        A.list, A.most = list, most or 1
        nextWeapon(A, CONFIG.ROLL_TIME)
    end
    function K.endAct()
        S.act, S.hidden, S.up, S.body, S.shade, S.spin = nil, false, 0, 1, 1, nil
        S.wp.st = 0
        K.stretch(0, 0)
        S.usedT = S.t
    end
    -- the liquid: k = 0 (a drop) .. 1 (the finished weapon)
    local function shape(n, k) S.wp.n, S.wp.al, S.wp.st = n, 1, (k < 0.33) and 1 or (k < 0.66) and 2 or (k < 1) and 3 or 4 end
    local function melt(k) if k >= 1 then S.wp.st = 0 else S.wp.st, S.wp.al = 3 - floor(k * 3), 1 end end

    -- WHAT IS SEEN OF EACH STRIKE besides the round cut
    local LIGHT = {
        [1] = function(A, x, y, d)
            K.stab(x + d * 0.8, y + 1.04, d, 0, 4.5, 1.5, 0.09, 0.20)
            K.stab(x + d * 1.3, y + 1.20, d, 1, 3.6, 0.6, 0.06, 0.20, 0.02)
            K.shockAt(x + d * 2.7, y + 1.06, 1.7, d, 0.36, d * 1.8)
            K.shockAt(x + d * 3.5, y + 1.06, 1.1, d, 0.32, d * 2.6, 0.05)
        end,
        [3] = function(A, x, y, d)
            K.stab(x + d * 0.7, y + 1.25, d, 0, 5.2, 0.55, 0.07, 0.18)
            K.stab(x + d * 1.2, y + 1.31, d, 0.6, 6.4, 0.22, 0.08, 0.20, 0.01)
        end,
        [5] = function(A, x, y, d) K.stab(x + d * 0.2, y + 1.07, d, 0, abs(A.x1 - x) + 2.6, 0.9, 0.12, 0.24); K.stab(x - d * 0.4, y + 1.16, d, 0.5, abs(A.x1 - x) + 1.8, 0.35, 0.10, 0.26, 0.02) end,
        [6] = function(A, x, y, d)
            local hx = x + d * 1.25
            K.ring(hx, y + 0.04, CONFIG.HAMMER_WIDE + 0.5, 0.55, 0, 0.16, 0.30, 0.14, false, false, -0.05)
            K.dustAt(hx - 0.9, y, 1, 1.5); K.dustAt(hx + 0.9, y, 1, 1.5)
            K.flakesAt(hx, y + 0.3, 3.0, 0.6, 0, -0.03)
        end,
        [8] = function(A, x, y, d) K.stab(x + d * 0.8, y + 1.31, d, 0, 2.9, 0.4, 0.06, 0.16, 0.045) end,
        [9] = function(A, x, y, d) K.ring(x, y + 1.0, 2.35, 0.95, 7 * d, 0.13, 0.26); K.ribbon(x - d * 1.6, y + 1.1, 1.3, d, 0.45, -d * 1.5, 0.6, 0.14) end,
        [11] = function(A, x, y, d) K.stab(x, y + 0.72, d, 3, abs(A.x1 - x) + 1.6, 0.8, 0.10, 0.24); K.boltAt(1.1, 0.30) end,
    }
    -- the round cut of a strike
    local function light(A)
        local M, x, y, d = MOVE[A.m], S.A.x, S.A.y + S.up, A.dir
        if A.m == 10 then d = -d end                        -- (his back is turned to the target)
        if M.r then
            local sx, sy = K.W(J.sx, J.sy)
            local wait, land = min(0, A.p0 - S.t), nil      -- (it runs exactly with the weapon)
            if A.m == 11 then sx, land = sx + A.x1 - S.A.x, A.x1 elseif A.m == 6 then sx, sy, land = sx + A.x1 - S.A.x, sy - S.up, A.x1 end      -- (he is still on his way: the light goes with him)
            K.slash(sx, sy, d, M.b0, M.b1, max(0.03, (A.TT or M.swing) * M.bite * 0.9 / (S.F.pace * CONFIG.SPEED)), M.r * S.F.reach, A.m == 8 or A.m == 10 or A.m == 3, CONFIG.HEAVY[A.m] and 0.10 or 0.06, (A.m == 8) and 0 or 1, wait, land)
        end
        if LIGHT[A.m] and A.m ~= 6 then LIGHT[A.m](A, x, S.A.y, A.dir) end
    end
    -- WHO IS HIT
    local function strike(A)
        local m, d, x = A.m, A.dir, S.A.x
        local M, far = MOVE[m], CONFIG.REACH[m] * S.F.reach
        local x0, x1, from = x - d * 0.35, x + d * far, nil
        if m == 6 then from = A.x1 + d * 1.25; x0, x1 = from - CONFIG.HAMMER_WIDE, from + CONFIG.HAMMER_WIDE
        elseif m == 9 then from = x; x0, x1 = x - far, x + far
        elseif m == 5 or m == 11 then x0, x1 = A.x0 - d * 0.3, A.x1 + d * 0.7 end
        local heavy, push = CONFIG.HEAVY[m], CONFIG.THROW[m]
        if A.R and not A.R.gone then K.aimAt(A.R) end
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
                playCues(CONFIG.CUE_BITE)
                K.hitStop(M.stop); K.shake(0.06, 0.14)
            end
            return
        end
        local n, no = K.mow(x0, x1, d, from, M.high, CONFIG.DAMAGE[m], M.ang, push, heavy, A.R, M.tall)
        if m == 6 then playCues(CONFIG.CUE_HAMMER)
        elseif m == 7 or m == 4 then K.dustAt(x + d * far * 0.82, S.A.y, 1, 1.3); K.sparksAt(x + d * far * 0.86, S.A.y + 0.08, (m == 7) and 1.5 or 1.0, 0.20) end       -- (its point strikes the ground)
        if n + no > 0 then
            playCues(heavy and CONFIG.CUE_SLAM or CONFIG.CUE_BITE)
            K.hitStop(M.stop * ((A.gold and not heavy) and 0.7 or 1))
            K.shake(heavy and 0.16 or 0.07, heavy and 0.30 or 0.16)
            if heavy then K.kick(d * cos(M.ang * D2R) * 0.28, sin(M.ang * D2R) * 0.28) end
        elseif m == 6 or m == 7 then K.shake(0.10, 0.22) end
    end

    -- WHERE HIS TARGET WILL BE in t seconds (somebody he has just thrown is still flying)
    local function ahead(R, t)
        local x, y, B = K.aimAt(R)
        if not x or not B then return x, y end
        BUD.n = BUD.n + 1
        local vx = getVel(B.e)
        if vx and abs(vx) > 1.0 then x = x + clamp(vx * t, -3, 3) end
        return x, y
    end
    -- he strikes in a moment: is the target still where he wants it? If not, he glides after it once more, in his pose
    local function after(A)
        local R, m = A.R, A.m
        if A.chased or m == 6 or not R or R.gone or R.dead then return false end
        A.chased = true
        local x = ahead(R, 0.09)
        if not x or abs(x - S.A.x) > 9 then return false end
        local want, d = CONFIG.STAND[m], A.dir
        if m == 5 or m == 11 then want = 2.5 end
        local near = (x - S.A.x) * d
        if near > want - 0.75 and near < want + 0.55 then return false end
        if (m == 5 or m == 11) and near > 1.0 and near < 4.5 then return false end
        if m == 8 and near > 1.2 and near < want + 0.6 then return false end
        if m == 9 and abs(near) < 1.7 then return false end
        if near < -0.3 and m ~= 10 then d = -d end
        local x1 = K.freeSpot(x - d * want, -d)
        if abs(x1 - S.A.x) < 0.3 then return false end
        A.dir, A.look = d, (m == 10) and -d or d
        K.turnNow(A.look)
        K.copyAt("c_stand", S.A.x, S.A.y, d, CONFIG.FADE, CONFIG.COPY_ALPHA * 0.6)
        K.rushTo(x1, clamp(abs(x1 - S.A.x) / 45, 0.045, 0.14))
        playCues(CONFIG.CUE_GO)
        return true
    end

    -- HE GOES TO HIS TARGET. Behind it (the scythe, the hatchet's other move) he sinks into the ink; a long way he is only a streak of ink; a short way he glides in his pose
    local function go(A)
        local R, m, x0 = A.R, A.m, S.A.x
        local x = R and not R.gone and ahead(R, 0.22) or nil
        local d = S.face
        A.chased = false
        if x then d = (x >= x0) and 1 or -1 end
        local behind = m == 9 or m == 10
        if x and (behind or (A.count > 1 and rand(0, 1) < CONFIG.SIDES)) then d = -d end
        local x1 = x0
        if x then
            x1 = x - d * CONFIG.STAND[m]
            local near = (x - x0) * d                       -- (so far it is ahead of him if he strikes in this direction)
            if m == 5 or m == 11 then x1 = (near > 1.3 and near < 4.2) and x0 or x - d * 2.5        -- (these two go right through it)
            elseif m == 8 and near > 1.3 and near < CONFIG.STAND[m] + 0.3 then x1 = x0
            elseif m == 6 then x1 = (near > 1.2 and near < 4.5) and x0 or x - d * 3.0 end          -- (the rest of the way he leaps)
        elseif A.gold then x1 = x0 + d * rand(-1.5, 2.5) end
        x1 = K.freeSpot(x1, -d)
        A.dir, A.look = d, (m == 10) and -d or d
        local far = abs(x1 - x0)
        if far < 0.22 then K.turnNow(A.look); A.ink = false; return end
        A.ink = far > 3.2 or behind or (x and (x - x0) * (x - x1) < 0) or false
        if behind then
            K.discAt(x0, S.A.y + 0.55, 1.05, 0.30)
            K.flakesAt(x0, S.A.y + 0.9, 1.9, 0.5)
            playCues(CONFIG.CUE_GONE)
        else playCues(CONFIG.CUE_GO) end
        K.copyAt((far > 2) and "c_run" or "c_stand", x0, S.A.y, (x1 >= x0) and 1 or -1, CONFIG.FADE + 0.1, CONFIG.COPY_ALPHA * 0.8, 0)
        K.rushTo(x1, clamp(far / (CONFIG.RUN_IN * S.F.pace), 0.07, 0.34), A.ink)
        if not A.ink then K.turnNow(A.look) end
    end

    function K.attackStep(A)
        local m, W, P1 = A.m, S.wp, POSE[A.m]
        local M = MOVE[m]
        local fast = S.F.pace * CONFIG.SPEED
        local q = (S.t - A.p0) * fast                       -- (how long this part has been going on, in his own time)
        T.quick = 2.6
        S.usedT = S.t
        if A.p == "draw" then
            local pour, F = max(0.02, A.T - 0.07), CONFIG.FORM_TIME * (A.count > 1 and 0.8 or 1)
            if q < pour then
                -- the number rolls; what is left of the last weapon flows back
                if A.old then melt(q / min(pour, 0.09)); if A.did == 0 then A.did = 1; playCues(CONFIG.CUE_MELT) end end
                if A.count == 1 then T.arm, T.fore, T.aim, T.quick = STILL.arm, STILL.fore, STILL.aim, 1.4
                else K.pose(READY[m]) end
                return
            end
            A.old = nil
            if A.did < 2 then
                A.did = 2
                playCues(CONFIG.CUE_POUR)
                K.ring(S.A.x, S.A.y + 0.95, 0.85, 0.75, 0, F + 0.05, 0.14, 0.05, true, true, 0, 0.95)      -- (a whirl of ink round his waist)
            end
            K.pose(READY[m])
            local k = (q - pour) / F
            shape(A.n, k)
            if k >= 1 then
                playCues(CONFIG.CUE_TIGHT)
                K.stretch(-0.16, 0.24)                      -- (it snaps into its shape)
                phase(A, "go"); go(A)
            end
        elseif A.p == "go" then
            K.pose(READY[m]); T.quick = 5
            if S.rush then
                -- (gliding: what lies along his way gets longer, what stands across it gets wider)
                if not S.hidden then local c = abs(sin(P.aim * D2R)); K.stretch(0.22 * c * c, 0.30 * (1 - c * c), true); A.pulled = true end
                return
            end
            if A.pulled then A.pulled = false; K.stretch(-0.14, 0.12) end
            if S.hidden then
                S.hidden = false
                K.pose(P1.wind); T.snap = true              -- (he is there, and ready)
                K.flakesAt(S.A.x, S.A.y + 0.9, 1.7, 0.42)
                playCues(CONFIG.CUE_THERE)
            end
            K.turnNow(A.look)
            phase(A, "wind")
            A.x0, A.x1, A.V = S.A.x, S.A.x, nil
            if m == 11 then K.boltAt(1.0, M.wind / fast + 0.1); playCues(CONFIG.CUE_BOLT)
            elseif m == 5 or m == 3 then local tx, ty = K.onWeapon(A.n, 1); K.star(tx, ty, 0, 1.3, 0.24, 0.10, 0.8)
            elseif m == 6 then
                -- the leap: over the last metres, and the hammer comes down with him
                local R = A.R
                local x = R and not R.gone and ahead(R, 0.38) or nil
                local x1 = x and x - A.dir * CONFIG.STAND[6] or S.A.x + A.dir * 1.2
                A.x1 = K.freeSpot(x1, -A.dir)
                A.hop = clamp(abs(A.x1 - S.A.x) / 7.5, 0.34, 0.46) / S.F.pace
                A.hop0 = S.t
                K.copyAt("c_stand", S.A.x, S.A.y, A.dir, CONFIG.FADE, CONFIG.COPY_ALPHA * 0.7)
                K.dustAt(S.A.x, S.A.y, 1, 1.0); playCues(CONFIG.CUE_JUMP)
                K.rushTo(A.x1, A.hop)
            end
        elseif A.p == "wind" then
            K.pose(P1.wind); T.quick = 7
            local over_ = q >= M.wind
            if q > M.wind * 0.4 then local z = clamp(q / M.wind * 1.6 - 0.6, 0, 1); K.stretch(-0.07 * z, 0.07 * z, true) end       -- (it gathers itself before the strike)
            if m == 6 then
                local k = clamp((S.t - A.hop0) / A.hop, 0, 1)
                S.up = CONFIG.LEAP * 4 * k * (1 - k)
                over_ = k > 0.70
            end
            if over_ and not (after(A) or (A.chased and m ~= 6 and S.rush)) then phase(A, "swing") end
        elseif A.p == "swing" then
            local TT = (m == 6) and A.hop * 0.30 * fast or M.swing
            local k = clamp(q / TT, 0, 1)
            if m == 6 then local z = clamp((S.t - A.hop0) / A.hop, 0, 1); S.up = CONFIG.LEAP * 4 * z * (1 - z)
            elseif m == 9 then S.up = 0.24 * sin(k * 3.1416) end    -- (a small hop while he spins: the blade must not go through the ground)
            if A.did == 0 then
                A.did, A.TT = 1, TT
                A.x0, A.x1 = S.A.x, (m == 6) and A.x1 or S.A.x
                playCues(CONFIG.CUE_SWING[m])
                K.rollOut()
                if m == 5 or m == 11 then
                    -- right through it, to the other side
                    local R = A.R
                    local x = R and not R.gone and K.aimAt(R) or nil
                    local far = x and (x - S.A.x) * A.dir or 1.2
                    if far < 0.3 or far > 6 then far = 1.2 end
                    A.x1 = K.freeSpot(S.A.x + A.dir * (far + 1.5), A.dir)
                    K.copyAt("c_cut", S.A.x, S.A.y, A.dir, CONFIG.FADE + 0.12, CONFIG.COPY_ALPHA)
                    K.rushTo(A.x1, M.swing / fast)
                elseif m == 9 then S.spin = { t0 = S.t, T = M.swing / fast, n = 1 } end
                light(A)
            end
            local hit = k >= M.bite
            local e = hit and 1 or K.swing(k / M.bite)
            K.between(P1.wind, P1.hit, e, min(1, e * 1.35))
            T.snap = true
            if m == 8 and e > 0.55 then W.st = 5 end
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
            if (m == 2 or m == 11) and q > 0.05 and A.did < 1 then A.did = 1; S.face = -A.dir; S.wantFace = S.face end
            if m == 8 then
                -- he pulls the one he has caught to him; then the whip hangs loose again
                if A.V and q < CONFIG.WHIP_HOLDS then
                    if A.did < 1 then A.did = 1; playCues(CONFIG.CUE_PULL) end
                    if not K.pull(A.V, A.dir, CONFIG.THROW[8][1]) then A.V = nil end
                end
                W.st = (q < 0.14) and 5 or 4
            end
            local more = A.count < min(A.most, A.gold and 99 or 9) or (A.again and not A.list and A.count < CONFIG.CHAIN_MOST)
            if more then
                if q > (A.gold and 0.20 or 0.26) then nextWeapon(A, CONFIG.ROLL_NEXT) end
            elseif A.gold and q > 0.24 then K.lastAct(A)
            elseif q > M.stay then phase(A, "back"); playCues(CONFIG.CUE_MELT); A.still, A.free = false, true; local hx, hy = K.W(J.gx or 0, J.gy or 100); K.bleed(hx, hy, 2, nil, -0.4, 0.07, K.INK) end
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
    -- 25. HIS ANSWER: whoever hits him carries the mark now. He staggers, stands up calmly, and then he answers with three blows
    ---------------------------------------------------------------------
    function K.answer(x)
        if not CONFIG.COUNTER or (CONFIG.COUNTER_AUTO and not S.auto) or S.gold or S.answerAt or S.t < S.cd.answer then return end
        if S.act and not S.act.free then return end
        -- who was it? The living that is nearest to where the hit came from, or to him
        local best, bc = nil, 1e9
        for _, R in pairs(S.life.roots) do
            if R.x and not R.gone and not R.dead and abs(R.x - S.A.x) < CONFIG.COUNTER_FAR and abs(R.y - S.A.y - 1) < 4 then
                local c = abs(R.x - S.A.x) + (x and 0.6 * abs(R.x - x) or 0) + (R.piece and 50 or 0)
                if c < bc then best, bc = R, c end
            end
        end
        if not best then return end
        S.mark, S.answerTo, S.answerAt = best, best, S.t + CONFIG.HURT_TIME + 0.30
        playCues(CONFIG.CUE_ANSWER)
    end
    function K.answerStep()
        if not S.answerAt or S.t < S.answerAt then return end
        local R = S.answerTo
        S.answerAt, S.answerTo = nil, nil
        if S.down or (S.act and not S.act.free) or not R or R.gone then return end
        if S.act then K.endAct() end
        S.cd.answer = S.t + CONFIG.COUNTER_PAUSE
        S.n.answers = S.n.answers + 1
        log("[Outis] somebody hit him: he answers")
        K.startAttack(R, CONFIG.COUNTER_WITH, seqLen(CONFIG.COUNTER_WITH))
    end

    ---------------------------------------------------------------------
    -- 26. THE GOLDEN PHASE: golden flames, blue cuts. Eight quick attacks at the others, then the scythe goes round and round the one with the mark, he holds it high over his head, everything
    --     turns black, and one last cut goes across the whole screen
    ---------------------------------------------------------------------
    local Gold = {}
    function K.startGolden(R)
        local A = newAct("golden", R)
        A.gold, A.most = true, max(1, CONFIG.GOLDEN_HITS)
        Gold.t0, Gold.fire = S.t, 0
        S.gold = Gold
        S.F.pace, S.F.dmg = CONFIG.GOLDEN_SPEED, CONFIG.GOLDEN_DAMAGE
        K.newPack()
        phase(A, "wake")
        S.n.golden = S.n.golden + 1
        playCues(CONFIG.CUE_WAKE)
        log("[Outis] the golden phase")
    end
    function K.endGolden(why)
        if not S.gold then return end
        S.gold = nil
        S.F.pace, S.F.dmg = 1, 1
        S.cd.golden = S.t + CONFIG.GOLDEN_COOLDOWN
        S.goldT = S.t
        K.night(0, 0, nil, nil, 0.5)
        K.camBack(0.5)
    end
    -- after the eighth attack: the scythe
    function K.lastAct(A)
        A.kind, A.old = "golden", (S.wp.st > 0) and S.wp.n or nil
        A.n, A.m, A.round = 9, 9, 0
        local R = S.mark
        if not (R and R.x and not R.gone) then R = K.target(CONFIG.GOLDEN_FAR + 8) end
        A.R = R
        phase(A, "call")
        K.roll(9, 0.16)
    end
    local function away(A) return (A.R and not A.R.gone) and K.aimAt(A.R) or nil end
    -- the round cut all about him, at his waist
    local function round(A, r, tilt, share)
        local x, y = S.A.x, S.A.y
        K.ring(x, y + 1.0, r, 0.95, tilt, 0.05, 0.20)
        local n, no = K.mow(x - r, x + r, A.dir, x, 1.02, CONFIG.DAMAGE[9] * share, 8, share > 1 and CONFIG.THROW[9] or nil, share > 1, nil)
        if n + no > 0 then playCues(CONFIG.CUE_BITE); K.hitStop(share > 1 and 0.10 or 0.03); K.shake(0.07, 0.12) end
    end
    function K.goldenStep(A)
        local q, W = S.t - A.p0, S.wp
        T.quick = 3
        S.usedT = S.t
        if A.p == "wake" then
            -- he stands quite still; then the fire comes out of him
            Gold.fire = clamp((q - 0.30) / 0.25, 0, 1) * 1.15
            T.look, T.nod = 0.85, (q < 0.34) and -16 or 6
            T.arm, T.farm = -14, -20
            if A.did == 0 and q > 0.34 then
                A.did = 1
                local x, y = S.A.x, S.A.y
                K.feathersAt(x, y + 1.05, 2.9, 0.62)
                K.ring(x, y + 0.05, 2.4, 0.5, 0, 0.10, 0.34, 0.16)
                K.glowAt(x, y + 1.1, 3.2, 0.8)
                K.dustAt(x, y, 2, 1.3)
                K.night(0.34, 30, "black", 0.25)
                K.shake(0.10, 0.35)
                playCues(CONFIG.CUE_FLARE)
            end
            if q > 0.80 then Gold.fire = 1; nextWeapon(A, CONFIG.ROLL_TIME); A.kind = "attack" end
        elseif A.p == "call" then
            -- the scythe takes its shape
            local k = clamp(q / 0.26, 0, 1)
            K.pose(POSE[9].wind)
            if k < 0.3 and A.old then melt(k / 0.3) else
                A.old = nil
                shape(9, (k - 0.3) / 0.7)
                if A.did == 0 then A.did = 1; playCues(CONFIG.CUE_POUR); K.ring(S.A.x, S.A.y + 0.95, 0.95, 0.75, 0, 0.18, 0.12, 0.05, true, true, 0, 0.95) end
            end
            if q > 0.30 then W.st = 4; phase(A, "flurry") end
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
                    K.copyAt("c_cut", S.A.x, S.A.y, S.face, 0.22, CONFIG.COPY_ALPHA * 0.8)
                    K.rushTo(K.freeSpot(x - d * 0.9, -d), 0.06)
                end
                A.dir = d
                K.turnNow(d)
                S.spin = { t0 = S.t, T = 0.16, n = 1 }
                K.stretch(0.20, 0.14)
                playCues(CONFIG.CUE_ROUND)
                A.cutAt = S.t + 0.06
            end
            if A.cutAt and S.t >= A.cutAt then A.cutAt = nil; round(A, 2.45, (A.round % 3 - 1) * 11, (A.round >= CONFIG.GOLDEN_FLURRY) and 1.1 or 0.5) end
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
                K.slash(sx, sy, A.dir, -62, 214, 0.05, 2.9, false, 0.12, 1)
                playCues(CONFIG.CUE_SWING[7])
                K.stretch(0.34, 0.20)
                A.cutAt = S.t + 0.045
            end
            if A.cutAt and S.t >= A.cutAt then
                A.cutAt = nil
                local d = A.dir
                local n = K.mow(S.A.x - d * 0.4, S.A.x + d * 3.0, d, nil, 1.1, CONFIG.DAMAGE[9], 62, { 1.2, 6.5 }, true, nil)
                if n > 0 then playCues(CONFIG.CUE_SLAM); K.hitStop(0.14); K.shake(0.16, 0.3); K.kick(0, 0.25) end
            end
            if q > 0.52 then
                phase(A, "high")
                A.cam = K.camTake(6)
                K.night(CONFIG.NIGHT, 3, "black", 0.35)
                playCues(CONFIG.CUE_HIGH)
            end
        elseif A.p == "high" then
            -- the scythe over his head: a ring turns round his hands, the camera comes near
            K.pose(POSE.high); T.quick = 6
            local hx, hy = K.W(J.gx or 0, J.gy or 240)
            if A.did == 0 then A.did = 1; K.ring(hx, hy, 1.15, 0.8, 0, 0.62, 0.10, 0.10, true); K.glowAt(hx, hy, 2.2, 0.7) end
            if A.cam then
                local C, k = A.cam, easeIO(q / 0.45)
                K.camTo(lerp(C.x, hx, k), lerp(C.y, hy - 0.25, k), lerp(C.z, min(C.z, 1.7), k))
            end
            S.shade = lerp(1, 0.25, clamp(q / 0.5, 0, 1))
            if A.did == 1 and q > 0.52 then A.did = 2; K.star(hx, hy, 0, 5.0, 0.26); K.shake(0.05, 0.12) end
            if q > 0.74 then
                phase(A, "dark")
                K.night(1, 2, "black", 0.02)
                playCues(CONFIG.CUE_DARK)
                K.clearFx("ringF"); K.clearFx("ringB")
            end
        elseif A.p == "dark" then
            -- nothing to be seen but black; meanwhile he goes through all of them
            K.pose(POSE[9].hit); T.snap = true
            S.shade = 0
            if A.did == 0 then
                A.did = 1
                local x = away(A)
                if x then K.rushTo(K.freeSpot(x + A.dir * 2.2, A.dir), 0.05) end
                if A.cam then
                    local C = A.cam
                    K.camTo(x or C.x, S.A.y + 1.5, max(3.4, C.z))
                end
            end
            if q > 0.20 then
                phase(A, "last")
                local x, y = A.R and A.R.x or S.A.x - A.dir * 2, S.A.y + 1.1
                A.cx, A.cy = x, y
                K.giantAt(x, y, 24 * A.dir, 26, 2.3, 0.16, 0.30)
                K.star(x, y, 24 * A.dir, 9, 0.5, -0.05, 1.3)
                playCues(CONFIG.CUE_LAST)
                local d, w = A.dir, CONFIG.GOLDEN_WIDE
                local n = K.mow(x - w, x + w, d, x, 1.1, CONFIG.GOLDEN_LAST, 24, { 3.5, 4.5 }, true, nil)
                K.hitStop(0.42)
                K.shake(0.22, 0.5); K.kick(d * 0.4, 0.2)
                if n > 0 then log("[Outis] the last cut: " .. n .. ((n == 1) and " living" or " livings")) end
            end
        elseif A.p == "last" then
            -- a dark red flash, blood; then the light comes back and he stands beside it as if nothing had happened
            K.pose(POSE[9].hit); T.snap = true
            if A.did == 0 then A.did = 1; K.night(1, 0.20, "red", 0.01, 0.7); playCues(CONFIG.CUE_AFTER); K.flakesAt(A.cx, A.cy, 4.5, 0.9); K.gore(A.cx, A.cy, 1.5, 70); K.gore(A.cx, A.cy, 1.4, 118, 0.05) end
            S.shade = clamp((q - 0.10) / 0.35, 0, 1)
            Gold.fire = 1 - clamp((q - 0.2) / 0.5, 0, 1)
            if A.did == 1 and q > 0.45 then A.did = 2; K.camBack(0.7) end
            if q > 0.60 then
                phase(A, "calm")
                K.endGolden()
                playCues(CONFIG.CUE_MELT)
                local hx, hy = K.W(J.gx or 0, J.gy or 100)
                K.bleed(hx, hy, 2, nil, -0.4, 0.07, K.INK)
            end
        elseif A.p == "calm" then
            melt(q / CONFIG.MELT_TIME)
            T.quick = 1.0
            if q > 0.35 then A.still, A.free = false, true end
            if q > 0.5 then S.cd.attack = S.t + CONFIG.COOLDOWN; K.endAct() end
        else K.endGolden(); K.endAct() end
    end
    -- whatever he was doing: it is over
    function K.breakOff()
        if S.act then K.endAct() end
        K.endGolden()
        K.night(0, 0, nil, nil, 0.3); K.rollOff(); K.camBack(0.3)
        S.next, S.answerAt, S.rush = nil, nil, nil
    end
end
