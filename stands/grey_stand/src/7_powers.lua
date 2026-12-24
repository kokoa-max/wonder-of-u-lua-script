---------------------------------------------------------------------
-- GREY STAND'S POWERS
--   PUNCH     a fast punch: it flies to its target, punches, and floats back
--   HEAVY     it pulls its arm back, then one huge blow that launches the target
--   STAB      a straight-fingered thrust that pierces the target and holds it there
--   BARRAGE   it flies in, catches the target and buries it under punches, then one last big punch
--   GUARD     it floats in front of its user with both arms up: blows from the front are blocked
--   TARGET    picks who it fights (a living thing or another stand); a red ring marks it
-- Every move goes through SYS.request: far from its target, the stand flies there first.
---------------------------------------------------------------------
do
    local K = {
        PUNCH_COOLDOWN = 0.35,
        -- STAB
        STAB_REACH     = 1.35,     -- metres in front of the stand
        STAB_DAMAGE    = 55,       -- to the part it pierces
        STAB_SPLASH    = 8,        -- to the rest of that body
        STAB_WIND      = 0.16,     -- seconds pulling the hand back
        STAB_THRUST    = 0.10,     -- seconds driving it in
        STAB_HOLD      = 0.30,     -- seconds the hand stays in
        STAB_PULL      = 0.20,     -- seconds pulling it out
        STAB_PUSH      = 5,
        STAB_COOLDOWN  = 1.4,
        CUE_STAB_WIND  = { "whoosh" },
        CUE_STAB_HIT   = { "crack", "hurt", "strike" },
        CUE_STAB_OUT   = { "slap" },
        -- GUARD
        GUARD_MAX      = 6,        -- seconds it can hold the guard
        GUARD_RECOVER  = 3,        -- seconds before it can guard again after holding it that long
        GUARD_AI_TIME  = 1.4,      -- how long AUTO guards when something rushes at it
        GUARD_FRONT    = 0.85,     -- how far in front of its user it floats
        SHIELD_SIZE    = { 1.1, 2.0 },
        CUE_GUARD_UP   = { "phase", "thud" },
        CUE_GUARD_DOWN = { "riftClose" },
    }

    -- PUNCH, HEAVY, BARRAGE: the base moves, flown in by SYS.request
    local function punch()
        if S.t < (S.cd.jab or 0) then return busy("cooling down") end
        return SYS.request("punch", function()
            local ok = startJab()
            if ok then S.cd.jab = S.t + K.PUNCH_COOLDOWN; S.why = "punch" end
            return ok
        end, CONFIG.JAB_REACH)
    end
    local function heavy()
        if S.t < S.cd.punch then return busy("cooling down") end
        return SYS.request("heavy punch", startPunch, CONFIG.HEAVY_RANGE * 0.7)
    end
    local function barrage()
        if S.t < S.cd.barrage then return busy("cooling down") end
        return SYS.request("barrage", startBarrage, CONFIG.BARRAGE_CATCH * 0.6)
    end
    POWER{ id = "punch", label = "PUNCH", start = punch, act = "jab", step = stepJab }
    POWER{ id = "heavy", label = "HEAVY PUNCH", start = heavy, act = "punch", step = stepPunch }
    POWER{ id = "barrage", label = "BARRAGE", start = barrage, act = "barrage", step = stepBarrage }

    -- STAB: the hand drawn back, driven straight in with the fingers together, held, then pulled out
    local function startStab()
        if S.act then return busy("busy") end
        S.act = { kind = "stab", t0 = S.t, hit = false }
        playCues(K.CUE_STAB_WIND)
        S.why = "stab"
        return true
    end
    local function stab()
        if S.t < (S.cd.stab or 0) then return busy("cooling down") end
        return SYS.request("stab", startStab, K.STAB_REACH)
    end
    local function stepStab(A)
        local age = S.t - A.t0
        local P, f = S.P, S.face
        local Q = P.pose
        local W, T, H, R = K.STAB_WIND, K.STAB_THRUST, K.STAB_HOLD, K.STAB_PULL
        armSet(Q.armB, 50, 120)
        Q.legF[1], Q.legF[2], Q.legB[1], Q.legB[2] = 28, -40, -12, -22
        if age < W then
            local k = age / W
            armSet(Q.armF, 30 - 70 * k, 40 + 60 * k)           -- the hand drawn back beside the waist
            Q.lean, A.lunge = 6 * k, -0.25 * k
        elseif age < W + T then
            local k = (age - W) / T
            armSet(Q.armF, -40 + 132 * k, 100 * (1 - k))        -- driven straight forward, arm locked
            Q.lean, A.lunge = 6 - 20 * k, -0.25 + 1.0 * k
            if not A.hit and k >= 0.55 then
                A.hit = true
                local tx, ty = fistPos(P, true)
                if SYS.strike("stab", tx + f * 0.15, ty, K.STAB_DAMAGE) then
                    S.why = "stab clashed with another stand"
                else
                    local Hs, n = partsIn(tx + f * K.STAB_REACH * 0.3, ty, K.STAB_REACH * 0.4, 0.35, 3)
                    sparkAt(tx + f * 0.1, ty, 0.9)
                    if n > 0 then
                        local h = Hs[1]
                        hurt(h.p, K.STAB_DAMAGE)
                        for i = 1, min(seqLen(h.R.parts), CONFIG.MAX_PARTS) do
                            local q = h.R.parts[i]
                            if q ~= h.p then hurt(q, K.STAB_SPLASH) end
                        end
                        push(h.p, f * K.STAB_PUSH, 0.5)
                        bleed(h.x, h.y, 5, f)
                        shardsAt(h.x + f * 0.25, h.y, 3, CONFIG.HURT_TINT, 0.6)
                        ringAt(h.x, h.y, 0.25, 1.1, CONFIG.TARGET_COL)
                        kanjiAt(h.x, h.y + 0.3, 1.6, f)
                        shake(CONFIG.SHAKE_HIT * 2)
                        playCues(K.CUE_STAB_HIT)
                        A.victim = h.p
                        S.why = "stab HIT " .. tostring(lowName(h.p) or "?")
                    else
                        playCues({ "whoosh" })
                        S.why = "stab hit nothing"
                    end
                end
                log("[Stand] " .. S.why)
            end
        elseif age < W + T + H then
            armSet(Q.armF, 92, 0)                               -- the hand stays in
            Q.lean, A.lunge = -14, 0.75
            local v = A.victim
            if v and isValid(v) and S.t >= (A.dripT or 0) then
                A.dripT = S.t + 0.09
                local x, y = partPos(v)
                if x then bleed(x, y, 1, f) end
                local tx, ty = fistPos(P, true)
                local vx, vy = getVel(v)
                if x and fin(vx) then setVel(v, vx * 0.3 + (tx - x) * 6, vy * 0.3 + (ty - y) * 6) end   -- pinned on the hand
            end
        elseif age < W + T + H + R then
            local k = (age - W - T - H) / R
            armSet(Q.armF, 92 - 62 * k, 90 * k)                -- pulled out
            Q.lean, A.lunge = -14 + 14 * k, 0.75 * (1 - k)
            if A.victim and not A.out then
                A.out = true
                local x, y = partPos(A.victim)
                if x then bleed(x, y, 4, -f); push(A.victim, f * 3, 1) end
                playCues(K.CUE_STAB_OUT)
            end
        else
            S.act = nil
            S.cd.stab = S.t + K.STAB_COOLDOWN
        end
    end
    POWER{ id = "stab", label = "STAB", start = stab, act = "stab", step = stepStab,
           ai = { extra = true }, ready = function() return S.t >= (S.cd.stab or 0) end }

    -- GUARD: it floats in front of its user, arms crossed up in front of its face, a shield glowing ahead
    local function wardEnd(tired)
        local G = S.ward
        if not G then return end
        S.ward = nil
        if G.shield then give(G.shield) end
        S.engage, S.returning = nil, true
        S.cd.ward = S.t + (tired and K.GUARD_RECOVER or 0.3)
        playCues(K.CUE_GUARD_DOWN)
        log("[Stand] guard " .. (tired and "worn out: it needs " .. K.GUARD_RECOVER .. " s to recover" or "lowered")
            .. ((G.hitN or 0) > 0 and (" (" .. G.hitN .. " blows blocked)") or ""))
    end
    local function guard(role)
        if S.ward then wardEnd(false); return true end
        if S.act or (S.queue or 0) > 0 or S.queueHeavy then return busy("busy with a move") end
        if S.t < (S.cd.ward or 0) then return busy("still recovering from its last guard") end
        local ai = role ~= "button"
        S.ward = { t0 = S.t, endT = S.t + (ai and K.GUARD_AI_TIME or K.GUARD_MAX), ai = ai, hitN = 0, shield = take("aura") }
        S.pending, S.returning = nil, nil
        playCues(K.CUE_GUARD_UP)
        if fin(S.A.x) then ringAt(S.A.x + S.face * 0.4, S.A.y, 0.3, 1.8, CONFIG.GUARD_COL) end
        S.why = "guard"
        return true
    end
    local function wardTick()
        local G = S.ward
        if not G then return end
        if S.t >= G.endT then wardEnd(not G.ai); return end
        local u = S.user
        if u and fin(u.x) then
            -- facing the danger: what rushes at it, else its target, else the way its user faces
            local tx = (S.threat and S.threat.x) or SYS.target()
            local face = tx and ((tx >= u.x) and 1 or -1) or u.face
            S.face = face
            S.engage = { x = u.x + face * K.GUARD_FRONT, y = u.y + 0.25 }
        end
        local c = G.shield
        if c and fin(S.A.x) then
            local pulse = 0.5 + 0.5 * sin(S.t * 7)
            local col = CONFIG.GUARD_COL
            sprDraw(c, S.A.x + S.face * 0.55, S.A.y - 0.1, 0, K.SHIELD_SIZE[1] * (0.9 + 0.1 * pulse), K.SHIELD_SIZE[2], nil)
            sprColor(c, col[1], col[2], col[3], 0.35 + 0.15 * pulse)
        end
        if S.frame % 4 == 0 and fin(S.A.x) then
            orbAt(S.A.x + S.face * 0.6, S.A.y + rand(-0.9, 0.6), rand(0.08, 0.14), 0.35, CONFIG.GUARD_COL, S.face * 0.4, 0.3)
        end
    end
    -- the guard pose: both forearms crossed up in front of the face
    local function wardAnim(P, t)
        if not S.ward then return false end
        local Q = P.pose
        local b = sin(t * 8) * 3
        armSet(Q.armF, 105 + b, 115); armSet(Q.armB, 95 - b, 125)
        legSet(Q.legF, 20, -30); legSet(Q.legB, -8, -22)
        Q.lean = 8
        return true
    end
    POWER{ id = "guard", label = "GUARD", start = guard, tick = wardTick, anim = wardAnim,
           stop = function() wardEnd(false) end, shield = function() return S.ward ~= nil end,
           ai = { defend = true }, ready = function() return S.t >= (S.cd.ward or 0) and not S.act end }
end
