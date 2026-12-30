---------------------------------------------------------------------
-- 24b. HIS OTHER MOVES, so that no weapon looks the same twice. Each of them is a row of beats: one pose after the other (tools/poses.py, ROWS), and with each beat what happens in it. K.attackStep plays them
--      between the moment he stands ready and the moment he holds the last pose; all before and after that is the same as in his first moves
---------------------------------------------------------------------
do
    local MOVE, REACH = K.MOVE, CONFIG.REACH
    -- WHAT HE DOES WITH HIS LEGS. Each of them gives nothing back; T = so many seconds he has for it, d = the way he looks
    -- he shoots to where he strikes from (as near to his target as STAND says)
    local function close(A, T, x, y, d)
        local tx = A.R and not A.R.gone and K.ahead(A.R, T) or nil
        local x1 = tx and abs(tx - x) < 12 and tx - d * CONFIG.STAND[A.m] or x + d * 1.4
        x1 = K.freeSpot(x1, -d)
        A.x0, A.x1 = x, x1
        if abs(x1 - x) > 0.12 then K.copyAt("c_run", x, y + S.up, d, CONFIG.FADE, CONFIG.COPY_ALPHA * 0.8, 0); K.rushTo(x1, T) end
    end
    -- he shoots through his target, to the other side of it
    local function through(A, T, x, y, d)
        local tx = A.R and not A.R.gone and K.aimAt(A.R) or nil
        local far = tx and (tx - x) * d or 1.2
        if far < 0.3 or far > 6 then far = 1.2 end
        A.x0, A.x1 = x, K.freeSpot(x + d * (far + 1.5), d)
        K.copyAt("c_run", x, y, d, CONFIG.FADE + 0.12, CONFIG.COPY_ALPHA)
        K.rushTo(A.x1, T)
    end
    -- he turns round to whoever is behind him now
    local function round(A)
        local R, d = A.R, -A.dir
        if R and R.x and not R.gone then local x = K.aimAt(R); if x then d = (x >= S.A.x) and 1 or -1 end end
        A.dir, A.look = d, d
        K.turnNow(d)
    end
    local function leap(A, T, x, y, d) K.dustAt(x, y, 1, 1.0); playCues(CONFIG.CUE_JUMP) end
    -- THE LIGHT: straight on from his hand to who he goes for
    local function line(A, x, y, d, high, up, long, k) K.stab(x + d * 0.7, y + high, d, up, long, k, 0.07, 0.14) end

    -- A BEAT: { T = how long it takes, in his own time; to = the pose he goes to (from = it begins at once in that one); soft = slowly at both ends (without it: quick at once, like a blow); by = he has the
    -- pose after so much of it (0..1).  up = { from, to, bow }: how high he is above the ground (metres); turns = so many somersaults forward; side = the weapon swings past in front of us: in the middle it is
    -- seen so much shorter; pull = how it is drawn out { along itself, across }; whip = 1, 2: the whip loose, stretched out
    -- bite = when in it it hits (0..1), hit = so much of the damage of the move. small = one of many: only a spark; pin = who is hit stands still for so long and is not thrown (without it: thrown);
    -- way = everybody on the way he shot along; spot = { ahead, wide }: to both sides of the place it strikes; one = only the one he goes for, the whip's length away; ang, high = the way the weapon goes there, how high
    -- rear = it strikes behind him; need = this beat only comes if the whip has caught somebody; each = done with every picture of it (A, how much of it is over 0..1, the way he looks)
    -- go = what he does with his legs; arc = the round cut { b0, b1, r, cx, cy, slim, how much ink is left of it }; light = what else is seen of it, when it begins; mark = ... when it hits; cue = its sound }
    local ROW = {
        -- LANCE: up into the air, and down on it like a hawk; the lance goes through it into the ground
        [12] = {
            { T = 0.27, to = "up", soft = true, by = 0.7, up = { 0, 2.0, 0.25 }, go = leap },
            { T = 0.085, to = "hit", up = { 2.0, 0, 0 }, bite = 0.85, hit = 1, ang = -34, high = 0.75, pull = { 0.42, -0.22 }, cue = CONFIG.CUE_SWING[1], go = close,
              light = function(A, x, y, d) K.stab(x + d * 1.2, y + 2.35, d, -33, 5.0, 1.8, 0.12, 0.17); K.stab(x + d * 1.5, y + 2.6, d, -36, 4.0, 0.45, 0.09, 0.18, 0.01) end,
              mark = function(A, x, y, d)
                  K.ring(x + d * 2.4, y + 0.04, 1.9, 0.55, 0, 0.10, 0.24, 0.10, false, 0, d); K.embersAt(x + d * 2.4, y + 0.1, 90 + d * 30, 2.6, 0.34)
                  K.dustAt(x + d * 2.4, y, 2, 1.4); K.shockAt(x + d * 1.2, y + 1.1, 1.7, d, 0.34, d * 1.2)
              end },
        },
        -- STILETTO: THE BARRAGE. Stab after stab, high and low, so quickly that he seems to have many arms; the last one with his whole body. Whoever is in it stands there until it is over
        [13] = { n = 11, { T = 0.052, from = "back", to = "mid", bite = 0.55, hit = 0.075, small = true, pin = 0.4, jab = true, pull = { 0.30, -0.15 }, cue = { "needle" } },
            { T = 0.15, to = "draw", soft = true },
            { T = 0.06, to = "hit", bite = 0.60, hit = 0.35, pull = { 0.62, -0.25 }, cue = CONFIG.CUE_SWING[3],
              light = function(A, x, y, d) line(A, x, y, d, 1.10, 0, 5.4, 0.85); line(A, x + d * 0.6, y, d, 1.12, 0.6, 6.4, 0.24) end },
        },
        -- RAPIER: through it, round, and through it again; then he salutes
        [14] = {
            { T = 0.09, to = "hit", bite = 0.55, hit = 0.5, way = true, pin = 0.42, pull = { 0.58, -0.22 }, cue = CONFIG.CUE_SWING[5], go = through,
              light = function(A, x, y, d) local far = abs(A.x1 - x); K.stab(x - d * 0.2, y + 1.10, d, 3, far + 2.6, 1.0, 0.10, 0.17); K.stab(x - d * 0.6, y + 1.22, d, 3.5, far + 1.8, 0.35, 0.10, 0.22, 0.02) end },
            { T = 0.10, to = "wind", soft = true, by = 0.6, go = round },
            { T = 0.085, to = "again", bite = 0.50, hit = 0.6, way = true, pull = { 0.58, -0.22 }, cue = CONFIG.CUE_SWING[5], go = through,
              light = function(A, x, y, d) local far = abs(A.x1 - x); K.stab(x - d * 0.2, y + 1.22, d, -5, far + 3.0, 1.25, 0.14, 0.17); K.boltAt(1.0, 0.30, 0.03, A.x1 + d * 0.6, y + 1.0, d) end },
        },
        -- HAMMER: from high behind him down along the ground, and up: whoever stands there flies
        [15] = {
            { T = 0.105, to = "low", side = 0.24, cue = CONFIG.CUE_SWING[6], go = close,
              light = function(A, x, y, d) K.embersAt(A.x1 - d * 0.2, y + 0.06, (d > 0) and 14 or 166, 2.4, 0.34, 0.03); K.dustAt(A.x1, y, 2, 1.2) end },
            { T = 0.075, to = "hit", bite = 0.40, hit = 1, ang = 76, high = 1.05, pull = { 0.24, 0.16 }, arc = { 40, 186, 1.80, -0.14, 0.98, false, 0 },
              mark = function(A, x, y, d) K.shockAt(x + d * 1.3, y + 1.6, 1.9, d, 0.36, d * 0.8); K.flakesAt(x + d * 1.4, y + 1.7, 2.6, 0.5, d * 0.6); K.dustAt(x + d * 1.3, y, 2, 1.5) end },
        },
        -- GREATSWORD: he rolls over in the air, and the sword goes round with him like a wheel; it comes down with both his hands
        [16] = {
            { T = 0.36, to = "roll", soft = true, by = 0.36, up = { 0, 0.35, 1.45 }, turns = 1, pull = { 0.10, 0.22 }, cue = CONFIG.CUE_SWING[4],
              go = function(A, T, x, y, d) leap(A, T, x, y, d); close(A, T, x, y, d) end,
              light = function(A, x, y, d, T) local q = K.arc("cutB", x, y, d, 1, 0, T * 0.72, 0, 0.05, 2.4, 0.95, T * 0.28); if q then q.n = 7 end end },      -- (the light goes round with the tip of the sword)
            { T = 0.085, to = "hit", up = { 0.35, 0, 0 }, bite = 0.62, hit = 1, ang = -66, high = 0.9, tall = 3.2, pull = { 0.18, 0.46 }, arc = { 172, 45, 2.40, -0.05, 1.57 }, cue = CONFIG.CUE_SWING[7],
              mark = function(A, x, y, d)
                  K.ring(x + d * 1.7, y + 0.04, 2.1, 0.55, 0, 0.12, 0.26, 0.10, false, 0, d); K.embersAt(x + d * 1.7, y + 0.08, 90 - d * 36, 2.6, 0.32, 0.02); K.dustAt(x + d * 1.7, y, 2, 1.6)
                  K.shake(0.10, 0.22)
              end },
        },
        -- WHIP: lash after lash onto it: from above, from the side, and once more from above, and that one throws it on the ground
        [17] = {
            { T = 0.095, to = "one", bite = 0.80, hit = 0.28, one = true, pin = 0.45, ang = 200, high = 1.1, whip = 2, pull = { 0.16, 0.9 }, arc = { 235, 82, 3.95, 0.03, 1.08, true }, cue = CONFIG.CUE_SWING[8] },
            { T = 0.115, to = "under", side = 0.74, whip = 1 },
            { T = 0.095, to = "two", side = 0.74, bite = 0.80, hit = 0.28, one = true, pin = 0.45, ang = 14, high = 1.35, whip = 2, pull = { 0.16, 0.9 }, cue = CONFIG.CUE_SWING[8],
              mark = function(A, x, y, d) K.stab(x + d * 0.9, y + 1.5, d, 6, 3.4, 0.45, 0.07, 0.15) end },
            { T = 0.115, to = "over", whip = 1 },
            { T = 0.095, to = "hit", bite = 0.80, hit = 0.5, one = true, ang = -60, high = 0.9, whip = 2, pull = { 0.16, 0.9 }, arc = { 207, 75, 3.99, 0.02, 0.92, true }, cue = CONFIG.CUE_SWING[8],
              mark = function(A, x, y, d) local V = A.V; if V and V.x then K.dustAt(V.x, y, 2, 1.4); K.shockAt(V.x, y + 0.5, 1.4, d, 0.3, 0) end end },
        },
        -- SCYTHE, the second move: the blade high behind him, over his head and down behind it; then it lies low before him, and who it hooked lies at his feet
        [18] = {
            { T = 0.115, to = "top", go = close, cue = { "swish2" } },
            { T = 0.085, to = "hit", bite = 0.62, hit = 1, ang = -118, high = 1.0, tall = 3.0, pull = { 0.14, 0.20 }, arc = { 176, 71, 2.05, -0.12, 1.31 }, cue = CONFIG.CUE_SWING[9],
              mark = function(A, x, y, d) K.embersAt(x + d * 1.7, y + 0.08, 90 + d * 40, 2.2, 0.32, 0.02); K.dustAt(x + d * 1.6, y, 1, 1.4); K.shake(0.08, 0.2) end },
        },
        -- SCYTHE, the third move: low before him; he shoots through it and takes it along with the blade, which stands high behind him then
        [19] = {
            { T = 0.075, to = "mid", pull = { -0.62, 0.05 }, bite = 0.9, hit = 1, way = true, ang = 24, high = 0.95, cue = CONFIG.CUE_SWING[9], go = through,
              light = function(A, x, y, d) local far = abs(A.x1 - x); K.stab(x - d * 0.2, y + 0.66, d, 5, far + 1.6, 1.3, 0.12, 0.17); K.stab(x - d * 0.4, y + 0.86, d, 8, far + 0.9, 0.4, 0.10, 0.2, 0.02); K.boltAt(1.0, 0.28) end },
            { T = 0.095, to = "hit", pull = { 0.14, 0.16 }, light = function(A, x, y, d) K.sickle(A.x1 - d * 0.2, y + 1.1, 2.2, 0.42, d * 14, -d, 0.10) end },
        },
    }
    K.ROW = ROW

    -- WHO IS HIT by a beat
    local PUSH = { 0, 0 }
    function K.blow(A, B, last)
        local m, d, x = A.m, A.dir * (B.rear and -1 or 1), S.A.x          -- (rear: it strikes behind him)
        local M, far = MOVE[m], (B.far or REACH[m]) * S.F.reach
        local x0, x1, from = x - d * 0.35, x + d * far, nil
        if B.way then x0, x1 = A.x0 - d * 0.3, A.x1 + d * 0.7
        elseif B.spot then from = x + d * B.spot[1]; x0, x1 = from - B.spot[2], from + B.spot[2] end
        local last_ = last and A.kind ~= "lash" and not K.goesOn(A)              -- (nothing follows: this is the last blow of the row)
        local heavy, push, dmg = CONFIG.HEAVY[m] and not B.small, B.push or CONFIG.THROW[m], CONFIG.DAMAGE[m] * B.hit
        if last_ then PUSH[1], PUSH[2] = push[1] * CONFIG.FINISH[1], push[2] * CONFIG.FINISH[1]
        else PUSH[1], PUSH[2] = clamp(push[1], -CONFIG.THROW_FAR, CONFIG.THROW_FAR), min(push[2], CONFIG.THROW_LOW) end
        if S.ride then PUSH[1], PUSH[2] = push[1] + max(0, (S.vx or 0) * d) * 0.5, push[2] end        -- (from his motorcycle: so much further)
        if A.R and not A.R.gone then K.aimAt(A.R) end
        S.hitX, S.hitY, S.finish = nil, nil, last_
        S.small, S.pin = B.small or false, B.pin or nil
        local n, no = 0, 0
        if B.one then
            -- the whip: only the one he goes for (or the nearest one in its way)
            local V = B.held and A.V or A.R                 -- (held: the one it has caught, wherever that is)
            if not (V and V.x and not V.gone and (B.held or (V.x - x) * d > 0.3 and (V.x - x) * d < far + 0.3)) then V = K.nearestIn(x + d * far * 0.5, far * 0.5) end
            A.V = V
            if V then n, no = K.mow(V.x - 0.1, V.x + 0.1, d, nil, B.high or M.high, dmg, B.ang or M.ang, not B.pin and PUSH or nil, heavy, V) end
        else n, no = K.mow(x0, x1, d, from, B.high or M.high, dmg, B.ang or M.ang, not B.pin and PUSH or nil, heavy, A.R, B.tall or M.tall) end
        S.small, S.pin = false, nil
        if n + no > 0 then
            if B.small then K.shake(0.045, 0.07)
            else
                K.felt(A, M, heavy, last_, B.pin and 0.55 or 1, B.ang)
                if n > 0 and last then K.echo(A, S.hitR, CONFIG.DAMAGE[m]) end
            end
        elseif heavy then K.shake(0.08, 0.2) end
        if B.mark then B.mark(A, x, S.A.y, d) end
        return n + no
    end

    -- THE BARRAGE: every stab goes to another height, and the arm of the one before still hangs in the air
    local HIGH = { { "mid", 0 }, { "top", 7 }, { "low", -9 }, { "mid", 3 }, { "low", -5 }, { "top", 3 } }
    local function jab(A)
        A.jab = (A.jab or 0) + 1
        local Q = HIGH[(A.jab - 1) % 6 + 1]
        A.to_, A.tilt = Q[1], Q[2] + rand(-3, 3)
    end

    -- one beat after the other. (What is left over of one beat's time belongs to the next one, so a quick row takes exactly as long as it should, however many pictures the phone draws)
    local FLIP = { a = 0, c = 1, s = 0, h = 0 }
    local function rowEnd(A)
        S.up, S.flip = 0, nil
        K.stretch(S.wp.px or 0, S.wp.py or 0)               -- (it springs back into its shape)
        S.wp.px, S.wp.py = 0, 0
        K.phase(A, "stay")
    end
    function K.rowStep(A, L, P1, fast)
        for _ = 1, 3 do
            local many = L.n or 1                           -- (the first beat of a barrage comes so many times)
            local i = (A.beat <= many) and 1 or A.beat - many + 1
            local B = L[i]
            while B and B.need and A.did == 0 and not (A.V and not A.V.gone) do A.beat, i = A.beat + 1, i + 1; B = L[i] end       -- (the whip has caught nobody: those beats don't come)
            if not B then rowEnd(A); return end
            local T_ = B.T / fast
            local x, y, d = S.A.x, S.A.y, A.dir
            local late = min(0, A.p0 - S.t)
            if A.did == 0 then
                A.did = 1
                A.from_, A.to_, A.tilt = B.from or A.to_ or "wind", B.to, nil
                if not P1[A.from_] then A.from_ = "carry" end
                A.side, A.px, A.py = B.side, S.wp.px or 0, S.wp.py or 0
                if B.jab then jab(A) end
                if B.go then B.go(A, T_, x, y, d); d = A.dir end
                if B.cue then playCues(B.cue) end
                local C = B.arc
                if C then
                    local land = S.rush and A.x1 or S.ride and x + (S.vx or 0) * (T_ * (B.bite or 1) + 0.09) or nil           -- (from his motorcycle: it goes along with him until it has struck)
                    K.slash((land or x) + d * C[4], y + C[5], d, C[1], C[2], max(0.03, T_ * (B.bite or 1) * 0.9), C[3] * S.F.reach, C[6] or false, CONFIG.HEAVY[A.m] and 0.13 or 0.10, C[7] or (C[6] and 0 or 1), late, land)
                end
                if B.light then B.light(A, x, y, d, T_) end
            end
            local k = clamp((S.t - A.p0) / T_, 0, 1)
            local hit = B.bite and k >= B.bite
            local e
            if B.soft then e = easeIO(clamp(k / (B.by or 1), 0, 1)) else e = (hit or k >= 1) and 1 or K.swing(k / (B.bite or 1)) end
            K.between(P1[A.from_], P1[A.to_] or P1.hit, e, min(1, e * 1.35))
            if A.tilt then T.arm, T.aim = T.arm + A.tilt * e, T.aim + A.tilt * e end
            T.snap = true
            local U = B.up
            if U then local z = B.soft and easeIO(k) or e; S.up = lerp(U[1], U[2], z) + U[3] * 4 * k * (1 - k) elseif S.up > 0 then S.up = max(0, S.up - 6 * S.dt) end
            if B.turns then
                local a = 360 * B.turns * (k * k * (3 - 2 * k))
                FLIP.a, FLIP.c, FLIP.s, FLIP.h = a, cos(a * D2R), sin(a * D2R), B.pivot or 118
                S.flip = (k < 1) and FLIP or nil
            else S.flip = nil end
            if B.whip then S.wp.st = (B.whip == 2 and e > 0.55) and 2 or 1 end
            local Q, g = B.pull, min(1, e * 1.6)
            local lx, ly = lerp(A.px, Q and Q[1] or 0, g), lerp(A.py, Q and Q[2] * ((Q[2] > 0) and 1 + 0.8 * (1 - e) or 1) or 0, g)
            S.wp.px, S.wp.py = lx, ly
            if B.side then lx = (1 + lx) * (1 - B.side * sin(e * pi)) - 1 end
            K.stretch(lx, ly, true)
            if B.each then B.each(A, k, d, B) end
            if B.jab and A.did < 2 and k > 0.4 then local gx, gy = K.W(J.A1 and J.A1.sx or 0, J.A1 and J.A1.sy or 130); K.jabAt(gx, gy, d, P.aim or 90, 0.115) end
            if hit and A.did < 2 then
                A.did = 2
                if S.gold and A.gold and not B.small then S.duskT = S.t + 0.24 end        -- (he is only a dark shape before his own light as long as the cut stands)
                K.blow(A, B, not L[i + 1])
                if (S.stop or 0) > 0 then return end        -- (everything stands still for a moment, in this very pose)
            end
            if k < 1 then return end
            A.p0, A.did, A.beat = A.p0 + T_, 0, A.beat + 1
            if not L[(A.beat <= many) and 1 or A.beat - many + 1] then
                rowEnd(A)
                return
            end
        end
    end
end
