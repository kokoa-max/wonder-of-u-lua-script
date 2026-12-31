---------------------------------------------------------------------
-- 24e. SAIKAI: HIS CLONE, made of the black liquid. It does everything he does, at the same moment, but flipped: between the two of them stands a mirror that nobody sees (S.twin.M = where it stands).
--      In peace the mirror is right behind him, so they stand back to back. When he walks off, his clone walks the other way, melts, and rises at his back again as soon as he stands still. In a fight
--      the mirror stands where his target is: they have it between them and strike from both sides. The clone consists of pictures only, so nobody can hit it. Each of its blows does a part of his damage.
--      S.twin: p = "off", "form" (it rises out of its puddle), "on", "melt"; k = how much of it is there (0..1); quick = in the middle of a fight; wet = how much of its puddle is there; x = where it is
---------------------------------------------------------------------
do
    local Cl = { p = "off", k = 0, M = 0, x = 0, wet = 0, quick = false, dripT = 0 }
    S.twin = Cl
    -- its pieces: { its picture, how high it sits (0 = on the ground, 1 = at the top), the pieces of him it copies (always the one of them that is seen just now; its picture was made from the first one) }
    local BODY = {
        { "c_head", 1.00, "head", "head_m", "head2", "head2_m", "nape" }, { "c_trunk", 0.78, "half", "turned", "rear" }, { "c_chest", 0.82, "chest_in", "chest" },
        { "c_belly", 0.66, "belly" }, { "c_waist", 0.54, "waist" }, { "c_arm", 0.80, "arm" }, { "c_fore", 0.64, "fore" }, { "c_hand", 0.54, "hand" }, { "c_handle", 0.54, "handle" },
        { "c_arm_far", 0.80, "arm_far" }, { "c_fore_far", 0.64, "fore_far" }, { "c_hand_far", 0.54, "hand_far", "palm" },
        { "c_thigh", 0.42, "thigh" }, { "c_shin", 0.20, "shin" }, { "c_foot", 0.02, "foot" }, { "c_thigh_far", 0.42, "thigh_far" }, { "c_shin_far", 0.20, "shin_far" }, { "c_foot_far", 0.02, "foot_far" },
    }
    local PART, N = {}, seqLen(BODY)
    for i = 1, N do
        local B = BODY[i]
        local one, L = K.piece[B[3]], {}
        for j = 3, seqLen(B) do
            -- r = how much bigger or smaller its picture is stored than his; dx, dy = the joint of that piece sits somewhere else in the picture (pixels)
            local Q = K.piece[B[j]]
            L[j - 2] = { Q = Q, r = PXM / TEXEL / EFFECT[B[1]].fine / Q.sc, dx = Q.ox - one.ox, dy = Q.oy - one.oy }
        end
        PART[i] = { kind = B[1], h = B[2], from = L, many = seqLen(L) }
    end
    local WP = {}                                            -- the pictures of its weapons: the same ones as his, dark as ink
    local function fetch()
        for i = 1, N do local P = PART[i]; if not P.c then P.c = take(P.kind) end end
        for n = 1, 9 do
            WP[n] = WP[n] or {}
            for j = 1, seqLen(WEAPON[n]) do if not WP[n][j] then WP[n][j] = take("v" .. n .. ("de"):sub(j, j)) end end
        end
        Cl.pool = Cl.pool or take("c_pool")
        Cl.have = true
    end
    local function hide()
        if not Cl.seen then return end
        Cl.seen = false
        for i = 1, N do local c = PART[i].c; if c then sprHide(c) end end
        if Cl.w then sprHide(Cl.w); Cl.w = nil end
    end
    -- ALL OF IT: every piece lies where the same one of him lies, on the other side of the mirror. As long as it rises or melts (k below 1) its pieces come out of the puddle one after the other, the feet
    -- first, thin and flat, and get to their places
    local function draw(k, ground)
        Cl.seen = true
        local M2, X = 2 * Cl.M, Cl.x
        for i = 1, N do
            local P = PART[i]
            local c, F = P.c, nil
            if c then
                for j = 1, P.many do local s = P.from[j].Q.c; if s and s.vis and s.wx then F = P.from[j]; break end end
                local e = F and 1 or 0
                if F and k < 1 then e = clamp(k * 1.7 - P.h * 0.7, 0, 1) end
                if e <= 0.03 then sprHide(c)
                else
                    local s = F.Q.c
                    local x, y, rot, wide, long = s.wx, s.wy, s.wr, s.ws, s.wl
                    if F.dx ~= 0 or F.dy ~= 0 then
                        local a, ox, oy = rot * D2R, F.dx * wide / F.Q.sc * PXM, F.dy * long / F.Q.sc * PXM
                        local co, si = cos(a), sin(a)
                        x, y = x + ox * co - oy * si, y + ox * si + oy * co
                    end
                    x, wide, long = M2 - x, -wide * F.r, long * F.r
                    if e < 1 then
                        e = easeIO(e)
                        x, y = X + (x - X) * lerp(0.35, 1, e), ground + (y - ground) * e
                        wide, long = wide * lerp(0.55, 1, e), long * lerp(0.22, 1, e)
                    end
                    sprScale(c, wide, long); sprMove(c, x, y, -rot); sprShow(c)
                    local low = s.low == true
                    if c.lowO and (c.low == true) ~= low then c.low = low; call(c.e, "setSortingLayer", "Default", low and c.lowO or c.ord) end
                end
            end
        end
        -- its weapon
        local W = S.wp
        local s = W.st > 0 and W.n > 0 and K.weapon[W.n][W.st] or nil
        local c = s and s.vis and s.wx and k > 0.7 and WP[W.n][W.st] or nil
        if c ~= Cl.w then if Cl.w then sprHide(Cl.w) end; Cl.w = c end
        if c then
            local G, d = CONFIG.TWIN_COLOR, floor(lerp(0.2, 1, clamp(W.form or 1, 0, 1)) * 6 + 0.5) / 6
            sprScale(c, -s.ws, s.wl); sprMove(c, M2 - s.wx, s.wy, -s.wr); sprShow(c)
            sprColor(c, G[1] * d, G[2] * d, G[3] * d, 1)
        end
    end
    local function puddle(ground, k)
        local c, w = Cl.pool, Cl.wet
        if not c then return end
        if w <= 0.03 then sprHide(c); return end
        -- (it spreads while it melts, and gets smaller while it runs or is in the air)
        local s = PXM / TEXEL / EFFECT.c_pool.fine
        sprScale(c, s * w * (1.30 - 0.30 * k) * lerp(1, 0.6, clamp(abs(S.vx or 0) / 8 + (S.up or 0), 0, 1)), s * lerp(0.5, 1, w))
        sprMove(c, Cl.x, ground + 0.022, 0); sprShow(c)
    end

    local function rise(M, quick)
        Cl.M, Cl.x, Cl.p, Cl.k, Cl.quick, Cl.wet = M, 2 * M - S.A.x, "form", 0, quick, 0.3
        K.bleed(Cl.x, S.A.y + 0.12, quick and 1 or 3, nil, quick and 1.4 or 1.9, nil, K.INK)
        playCues(quick and CONFIG.CUE_TWIN_QUICK or CONFIG.CUE_TWIN)
    end
    local function sink(quick)
        Cl.p, Cl.quick = "melt", quick
        K.bleed(Cl.x, S.A.y + 0.7, quick and 1 or 2, nil, 0.5, nil, K.INK)
        if not quick then playCues(CONFIG.CUE_TWIN_GONE) end
    end
    -- it is there and strikes with him
    function K.twinHere() return not S.hidden and (Cl.p == "on" or (Cl.p == "form" and Cl.k > 0.5)) end
    function K.twinTake(kind) return K.twinHere() and take(kind) or nil end

    -- WHERE IT IS, once in every tick, after he has got his pose and his pictures
    function K.twinStep()
        local mine = S.gear == "clone"
        if not mine and Cl.p == "off" and Cl.wet <= 0 then return end
        if not Cl.have then
            if not S.cscan.all then S.cscan.lateT = 0; return end       -- (its pictures are not there yet: right away, please)
            fetch()
        end
        local t, dt, x, A = S.t, S.dt, S.A.x, S.act
        local fight = A and (A.kind == "attack" or A.kind == "golden") or false
        local up = Cl.p == "on" or Cl.p == "form"
        local home = x - S.face * CONFIG.TWIN_BACK / 2      -- (the mirror right behind him)
        if mine ~= Cl.mine then Cl.mine, Cl.new = mine, mine end
        -- (not while his form changes, not when he lies on the ground; the end of his last attack belongs to him alone)
        if not mine or S.down or S.ride or S.behind or S.blank or (A and (A.kind == "change" or (A.kind == "golden" and A.p ~= "call" and A.p ~= "flurry"))) then
            Cl.stillT = nil
            if up then sink(fight) end
        elseif fight then
            -- IN A FIGHT it takes its place again before each blow, while he gets ready; from the blow on the mirror does not move any more
            Cl.stillT, Cl.new = nil, nil
            local R = A.R
            local aim, p = R and R.x and not R.gone and R.x or nil, A.p
            local get = p == "draw" or p == "wind" or p == "go" or p == "call" or p == "flurry"
            if not up then
                if Cl.p == "off" and (p ~= "back" and p ~= "stay") then rise(aim and (K.ahead(R, 0.14) or aim) or home, true) end
            elseif get then
                local to = aim or home
                -- (somebody was thrown far away: it melts and comes up again where he is now)
                if abs(to - Cl.M) > CONFIG.TWIN_JUMP and (p == "draw" or p == "call") then sink(true)
                else Cl.M = Cl.M + clamp(to - Cl.M, -CONFIG.TWIN_GLIDE * dt, CONFIG.TWIN_GLIDE * dt) end
            end
        else
            local still = abs(S.vx or 0) < 0.3 and not S.air and not S.rush and not S.hidden
            Cl.stillT = still and (Cl.stillT or t) or nil
            local rested = still and t - Cl.stillT > CONFIG.TWIN_WAIT
            if up then
                if abs(Cl.M - x) * 2 > CONFIG.TWIN_FAR then sink(true)
                elseif rested then
                    if abs(home - Cl.M) > 0.12 then sink() else Cl.M = lerp(Cl.M, home, perTick(0.06, dt)) end
                end
            elseif Cl.p == "off" and (rested or Cl.new) then Cl.new = nil; rise(home) end
        end
        -- HOW MUCH OF IT is there
        local F, G = CONFIG.TWIN_FORM, CONFIG.TWIN_MELT
        if Cl.p == "form" then
            local T = Cl.quick and F[2] or F[1]
            if fight and (A.p == "swing" or A.p == "row") then T = 0.04 end
            Cl.k = Cl.k + dt / T
            if Cl.k >= 1 then Cl.k, Cl.p = 1, "on" end
        elseif Cl.p == "melt" then
            Cl.k = Cl.k - dt / (Cl.quick and G[2] or G[1])
            if Cl.k <= 0 then Cl.k, Cl.p = 0, "off" end
        end
        Cl.wet = clamp(Cl.wet + ((Cl.p == "off") and -7 or 9) * dt, 0, 1)
        Cl.x = 2 * Cl.M - x
        if Cl.p == "off" or S.hidden or S.behind then hide() else draw(Cl.k, S.A.y) end
        puddle(S.A.y, Cl.k)
        -- (drops fall off it)
        if Cl.p == "on" and not fight and t >= Cl.dripT then
            Cl.dripT = t + rand(0.6, 1.5) * CONFIG.TWIN_DRIP
            K.bleed(Cl.x + rand(-0.12, 0.12), S.A.y + S.up + rand(0.35, 1.45), 1, nil, -0.3, nil, K.INK)
        end
    end

    -- ITS BLOWS: everything he does between x0 and x1 it does on the other side of the mirror. Whoever is hit by both of them gets the damage of both, but flies the way HE strikes
    function K.twinMow(x0, x1, dir, from, high, dmg, ang, push, only, tall)
        local part = CONFIG.TWIN_DAMAGE
        if part <= 0 or S.clean or S.ride or not K.twinHere() then return 0 end
        local M2, h2, done = 2 * Cl.M, (tall or 1.95) / 2, 0
        x0, x1, dir = M2 - x1, M2 - x0, -dir
        local hits, n = bodiesIn((x0 + x1) / 2, S.A.y + h2, abs(x1 - x0) / 2, h2, 8)
        dmg = dmg * part * S.F.dmg
        for i = 1, n do
            local h = hits[i]
            local R, x = h.R, h.x
            if R and not R.gone and (CONFIG.HITS_FRIENDS or not only or R == only) then
                local d, both = dir, R.cutT == S.t
                if from then d = (x >= M2 - from) and 1 or -1 end
                local y = lerp(h.y, S.A.y + high, (h.y > S.A.y + 2.0) and 0.15 or 0.5)
                done = done + 1
                K.hurtBody(R, dmg, true)
                K.hitBy(R, dmg, not S.small and S.act and S.act.n or nil)
                K.bleed(x, y, 1, d, 1.0, nil, K.INK)
                if not both then
                    local a = ((d > 0) and ang or 180 - ang) + rand(-8, 8)
                    if S.pin then K.hold(R, S.pin) elseif push then K.thrown(R, d * push[1], push[2]) end
                    if done <= 2 then K.bleed(x, y, 1, d, 0.8); K.gore(x, y, rand(0.85, 1.0), a); K.sparkAt(x, y, 1.3) end
                    if not S.hitX then S.hitX, S.hitY, S.hitR = x, y, R end
                    S.n.cuts = S.n.cuts + 1
                end
            end
        end
        return done
    end
end

