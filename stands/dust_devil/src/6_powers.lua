---------------------------------------------------------------------
-- 17. STARTING A MOVE. The nearest living (or other stand) within reach of its user is looked for, the stand flies to it and
--     the move begins. With nobody in reach it is made into the air in front of it, so a button always does something.
---------------------------------------------------------------------
K.START = {}
local COOL = { drill = CONFIG.DRILL_COOLDOWN, barrage = CONFIG.BARRAGE_COOLDOWN, screws = CONFIG.SCREW_COOLDOWN, twister = CONFIG.TWISTER_COOLDOWN }
local DIST = { punch = CONFIG.PUNCH_REACH, drill = CONFIG.DRILL_REACH, barrage = CONFIG.BARRAGE_HOLD, twister = 2.1 }
local LIFT = { punch = 0.12, drill = 0.06, barrage = 0.12, twister = 0.45 }
local PEND = {}
function K.pickTarget(range, alive)
    local R = K.seek(range)
    if R and alive and R.dead then R = nil end
    local ux, uy = K.mid()
    local O, key, bd = K.others(), nil, (R and not R.dead) and R.d or range
    for i = 1, seqLen(O) do
        local d = sqrt((O[i].x - ux) ^ 2 + (O[i].y - uy) ^ 2)
        if d < bd then key, bd = O[i].key, d end
    end
    if key then return nil, key end
    return R, nil
end
-- where the one a move is aimed at is now (nil: nobody)
function K.where(A)
    if A.key then
        local E = K.other(A.key)
        if E then return E.x, E.y end
        A.key = nil
    elseif A.R then
        if A.R.gone then A.R = nil; return nil end
        return K.aimAt(A.R)
    elseif A.O then
        if A.O.gone then A.O = nil; return nil end
        return partPos(A.O.core)
    end
    return nil
end
-- the nearest loose thing within `range` of its user
function K.nearThing(range)
    local best, bd = nil, range
    for _, O in pairs(S.life.objs) do
        if O.x and O.d and not O.gone and O.d < bd then best, bd = O, O.d end
    end
    return best
end
-- the side it attacks from: it stands between its user and its prey
local function sideOf(x)
    local ux = K.mid()
    if abs(x - ux) < 0.55 then return (x >= S.A.x) and 1 or -1 end
    return (x >= ux) and 1 or -1
end
-- not ready yet, or nothing to do it with: its wheels jerk, so you see that the button was heard
function K.notYet(what)
    if S.t < (S.notT or 0) then return end
    S.notT = S.t + 0.35
    S.wheel.v = -500; S.jit = 0.03
    K.dustAt(S.A.x, S.A.y + 0.2, 1, 0.35, 1)
    playCues(CONFIG.SND_NOTYET)
    log("[Dust Devil] " .. what)
end
function K.ask(name, byItself)
    if S.dead then
        if S.dead.done and not byItself then K.resetAll() end
        return false
    end
    if not (S.user and S.user.x) then
        if not byItself then log("[Dust Devil] it has no user yet") end
        return false
    end
    if not S.on or S.summon then                            -- it is away: it comes out first
        if byItself then return false end
        S.queued = name
        if not S.on and not S.summon then K.setOn(true) end
        return true
    end
    local A = S.act
    if A or S.pending then
        if name == "punch" and (A and A.kind == "jab" or S.pending and S.pending.name == "punch") then S.row = min(4, S.row + 1)
        elseif not byItself then S.nextAsk, S.nextT = name, S.t + 1.2 end        -- (remembered: it follows when this move is over)
        return false
    end
    if S.t < (S.cd[name] or 0) then
        if not byItself then K.notYet(string.format("%s: ready again in %.1f s", name, S.cd[name] - S.t)) end
        return false
    end
    if S.ward then K.guardEnd(false) end
    local R, key = K.pickTarget((name == "screws") and CONFIG.SCREW_SEEK or CONFIG.REACH_MAX)
    local P = PEND
    P.name, P.R, P.key, P.t0, P.side, P.O = name, R, key, S.t, nil, nil
    if name == "punch" and not R and not key then P.O = K.nearThing(2.8) end     -- (nobody there: a crate will do)
    if name ~= "punch" then S.row = 0 end
    S.pending, S.idleT, S.showT = P, S.t, nil
    return true
end
-- moves pressed while it was away or busy
function K.queueStep()
    if S.dead then S.queued, S.nextAsk = nil, nil; return end
    if S.queued and not S.summon then
        if not S.on then K.setOn(true)
        else
            local n = S.queued
            S.queued = nil
            if n == "guard" then K.guardStart(false) else K.ask(n) end
        end
    end
    if S.nextAsk and not S.act and not S.pending then
        local n = S.nextAsk
        S.nextAsk = nil
        if S.t < S.nextT then K.ask(n) end
    end
end
-- flying in
function K.pendingStep()
    local P = S.pending
    if not P then return end
    local x, y = K.where(P)
    local go = true
    if x then
        P.side = P.side or sideOf(x)
        S.face = P.side
        if P.name == "screws" then
            local ux, uy = K.mid()
            K.goTo(ux + P.side * 0.25, uy + 1.0)
            go = S.t - P.t0 > 0.12
        else
            K.goTo(x - P.side * DIST[P.name], y + LIFT[P.name])
            go = (abs(S.A.x - S.spot.x) < 0.3 and abs(S.A.y - S.spot.y) < 0.6) or S.t - P.t0 > 0.45
        end
    end
    K.pose(PS.fists, PS.fly, clamp(abs(S.vx) / 6, 0, 1)); S.snap = 0.35
    if not go then return end
    S.pending = nil
    if S.user then S.user.face = S.face end
    S.n[P.name] = S.n[P.name] + 1
    K.START[P.name](P.R, P.key, P.O)
end
function K.endAct(name)
    S.act = nil
    if COOL[name] then S.cd[name] = S.t + COOL[name] end
end
function K.actStep()
    local A = S.act
    if not A then return end
    S.idleT = S.t
    A.step(A)
end
-- a blow lands at (x, y): on another stand, on the livings there, on things. Returns how many it hit
function K.land(kind, x, y, dmg, vx, vy, blood)
    if K.strike(kind, x, y, dmg) then return 0, true end
    local f, n = S.face, 0
    local L, m = bodiesIn(x + f * 0.05, y, 0.3, 0.3, 3)
    for i = 1, m do
        local h = L[i]
        K.hurtBody(h.R, dmg)
        pushBody(h.R, f * vx, vy)
        K.bleed(h.x - f * 0.1, clamp(y, h.y - 0.5, h.y + 0.6), blood or 1, f)
        n = n + 1
    end
    local O, k = objsIn(x + f * 0.2, y, 0.4, 0.7, 3)
    for i = 1, k do
        K.hurtObj(O[i], dmg * 2); K.pushObj(O[i], f * vx * 1.2, vy + 1)
        n = n + 1
    end
    return n
end
-- a heavy blow: the living hangs still for a moment (HIT_STOP) before it is hurled away
local LATER = { R = nil }
function K.later(R, vx, vy, spin) LATER.R, LATER.vx, LATER.vy, LATER.t, LATER.spin = R, vx, vy, S.t + CONFIG.HIT_STOP, spin end
function K.laterStep()
    local R = LATER.R
    if not R then return end
    R.mineT = S.t
    if S.t < LATER.t then
        local T = K.trunk3(R)
        for i = 1, seqLen(T) do setVel(T[i], rand(-1, 1), 0.3) end
        return
    end
    LATER.R = nil
    pushBody(R, LATER.vx, LATER.vy)
    if LATER.spin then K.spinAdd(R) end
end
-- whoever it holds is let go, and the pictures of its move go away
function K.letGo()
    local A = S.act
    if A then A.hold = nil end
    K.drillHide(); K.fistsHide()
    S.whirl = nil
end

---------------------------------------------------------------------
-- 18. PUNCH: left, right, uppercut, kick. One blow a press; pressed again quickly, the next of the row (S.row: how many
--     blows are still to come)
---------------------------------------------------------------------
local BLOW = {
    { from = PS.jabBack, to = PS.jabF, hand = "F", up = 0.10, aim = 0.10,  snd = "SND_JAB" },
    { from = PS.jabF,    to = PS.jabB, hand = "B", up = 0.10, aim = -0.05, snd = "SND_JAB" },
    { from = PS.dip,     to = PS.upper,            up = 0.05, aim = 0.25,  snd = "SND_UPPER" },
    { from = PS.kickUp,  to = PS.kick,             up = 0.55, aim = 0,     snd = "SND_KICK" },
}
-- the legs fold up, so it can come down to somebody who lies on the ground
function K.crouch(q)
    if q <= 0 then return end
    local L = PS.low
    for i = 9, 14 do WANT[i] = WANT[i] + (L[i] - WANT[i]) * q end
    S.lean = -30 * q
end
local function jabStep(A)
    local B, T = BLOW[A.n], CONFIG.PUNCH_TIME[A.n]
    if A.stop and S.t < A.stop then A.t0 = A.t0 + S.dt end
    local k = (S.t - A.t0) / T
    local f = A.side
    local x, y = K.where(A)
    local low = 0
    if x then
        low = clamp((S.A.y - y - 0.55) / 0.5, 0, 1)
        if not A.hit then K.goTo(x - f * lerp(CONFIG.PUNCH_REACH, 0.6, low), y + B.up) end
    end
    if k < 0.4 then K.pose(B.from); S.snap = 0.4
    elseif k < 0.82 then K.pose(B.to); S.snap = 0.85; S.lunge = 0.2 * easeOut((k - 0.4) / 0.14)
    else K.pose(B.to, PS.fists, easeIO((k - 0.82) / 0.18)); S.snap = 0.4; S.lunge = 0.2 * (1 - easeIO((k - 0.82) / 0.18)) end
    K.crouch(low)
    if B.hand and x and k >= 0.4 and k < 0.82 then K.reach(B.hand, x - f * 0.02, y + B.aim, min(1, (k - 0.3) * 6)) end
    if k >= 0.52 and not A.hit then
        A.hit = true
        local dmg, P = CONFIG.PUNCH_DAMAGE[A.n], CONFIG.PUNCH_PUSH[A.n]
        local heavy = A.n >= 3
        local X, Y = S.A.x + f * 0.95, S.A.y + (A.n == 4 and -0.45 or 0.1)
        if x and abs(x - S.A.x) < 1.5 and abs(y - S.A.y) < 1.75 then X, Y = x - f * 0.14, y + B.aim end
        local R = A.R
        local n, met = K.land(heavy and "stab" or "jab", X, Y, dmg, P[1], P[2], heavy and 3 or 1)
        if heavy and n > 0 then
            A.stop = S.t + CONFIG.HIT_STOP
            if R and R.mineT == S.t then K.later(R, f * P[1], P[2]) end
        end
        if n > 0 then
            K.star(X, Y, heavy and 1.5 or 1.0)
            if heavy then K.ring(X, Y, 0.45, TINT_HOT, 0.3); K.shardsAt(X, Y, 2, TINT_COPPER, 5) end
            K.shake(heavy and 0.07 or 0.03, heavy and 0.18 or 0.1)
            playCues(CONFIG[B.snd])
        elseif not met then K.dustAt(X, Y, 1, 0.4, 1, f * 2) end
    end
    if k < 1 then return end
    S.comboT = S.t
    K.endAct("punch")
    if S.row > 0 then S.row = S.row - 1; K.ask("punch", true) end
end
K.START.punch = function(R, key, O)
    local n = (S.t - S.comboT < CONFIG.PUNCH_COMBO) and S.combo % 4 + 1 or 1
    S.combo, S.comboT = n, S.t
    S.act = { kind = "jab", n = n, t0 = S.t, R = R, key = key, O = O, side = S.face, step = jabStep }
    playCues(CONFIG.SND_SWING)
end

---------------------------------------------------------------------
-- 19. THE DRILL (three pictures of a cone of wind, shown in turn: it turns) and THE SPIN that stays in whoever it hit
---------------------------------------------------------------------
local DR, DRK = {}, { "drill1", "drill2", "drill3" }
function K.drillShow(x, y, a, size, al)
    local n = S.frame % 3 + 1
    local w = CONFIG.TEX.x_drill1[1] * PXM * size
    for i = 1, 3 do
        local c = DR[i]
        if not c then c = take(DRK[i]); DR[i] = c end
        if c then
            if i == n then
                sprDraw(c, x, y, a, w, w * 0.571)
                sprAlpha(c, al or 1)
                c.here = true
            elseif c.here then c.here = false; c.px, c.py = x, y + CONFIG.PARK_UP; sendPos(c.e, c.px, c.py) end
        end
    end
end
function K.drillHide()
    for i = 1, 3 do if DR[i] then DR[i].here = nil; give(DR[i]); DR[i] = nil end end
end
-- the drill sits on its near fist and points where the fist points
function K.drillOnFist(size)
    local F = S.fist.F
    local d = CONFIG.TEX.x_drill1[1] * PXM * size * 0.32
    K.drillShow(F.x + F.dx * d, F.y + F.dy * d, math.deg(atan2(F.dy, F.dx)), size)
end
function K.spinAdd(R)
    local L = S.spins
    local n = seqLen(L)
    for i = 1, n do if L[i].R == R then L[i].t0 = S.t; return end end
    if n >= 4 then return end
    L[n + 1] = { R = R, t0 = S.t, nextT = S.t + CONFIG.SPIN_EVERY, c = take("spin"), a = 0 }
end
function K.spinsStep()
    local L = S.spins
    for i = seqLen(L), 1, -1 do
        local Q = L[i]
        local R, k = Q.R, (S.t - Q.t0) / CONFIG.SPIN_TIME
        local x, y = nil, nil
        if not R.gone and k < 1 then x, y = K.aimAt(R) end
        if not x then
            if Q.c then give(Q.c) end
            removeAt(L, i)
        else
            local fade = min(1, (1 - k) * 3)
            Q.a = (Q.a - 26) % 360
            if Q.c then
                local w = CONFIG.SPIN_SIZE * (0.9 + 0.12 * sin(S.t * 14))
                sprDraw(Q.c, x, y, Q.a, w, w)
                sprColor(Q.c, 1, 1, 1, 0.9 * fade)
            end
            if (S.frame + i) % 3 == 0 then
                -- its whole body turns, slower and slower
                local T = K.trunk3(R)
                R.mineT = S.t
                for j = 1, seqLen(T) do BUD.n = BUD.n + 1; ecall(T[j], "setAngularVelocity", -CONFIG.SPIN_TURN * fade) end
            end
            if S.t >= Q.nextT then
                Q.nextT = S.t + CONFIG.SPIN_EVERY
                K.hurtBody(R, CONFIG.SPIN_DAMAGE)
                K.shardsAt(x, y, 1, TINT_HOT, 4)
                if math.random() < 0.5 then K.bleed(x, y, 1, rand(-1, 1)) end
            end
        end
    end
end
function K.spinsEnd()
    local L = S.spins
    for i = seqLen(L), 1, -1 do if L[i].c then give(L[i].c) end; L[i] = nil end
end

-- DRILL: it winds up, thrusts, bores into the living it holds, and hurls it away spinning
local function drillStep(A)
    local k, f = S.t - A.t0, A.side
    local W, TH = CONFIG.DRILL_WIND, CONFIG.DRILL_THRUST
    local x, y = K.where(A)
    S.wheel.want = 900
    A.size = min(1, (A.size or 0.2) + S.dt * 3)
    if k < W then
        K.pose(PS.wind); S.snap = 0.35; S.jit = 0.008
        if x then K.goTo(x - f * CONFIG.DRILL_REACH, y + LIFT.drill) end
        return
    end
    K.pose(PS.thrust); S.snap = 0.9
    S.lunge = 0.25 * clamp((k - W) / TH, 0, 1)
    if not A.out then A.out = true; playCues(CONFIG.SND_THRUST) end
    if k < W + TH then return end
    local X, Y = S.A.x + f * (CONFIG.DRILL_REACH - 0.1), S.A.y + 0.12
    if not A.met then
        -- its tip arrives: at another stand, in a living, in the air
        A.met = true
        if K.strike("punch", X, Y, CONFIG.DRILL_END * 1.6) then A.bore, A.swept = 0.15, true
        else
            local R = A.R
            if not (R and x and abs(x - X) < 0.9 and abs(y - Y) < 1.9) then
                local L, n = bodiesIn(X, Y, 0.7, 1.0, 1)
                R = (n > 0) and L[1].R or nil
            end
            A.hold = R
            A.bore = R and CONFIG.DRILL_BORE or 0.35
            if R then log("[Dust Devil] the drill bores in"); K.star(X, Y, 1.4); K.shake(0.05, 0.12) end
        end
        playCues(CONFIG.SND_DRILL)
        A.nextT, A.i = 0, 0
    end
    local b = k - W - TH
    if b < A.bore then
        S.jit = 0.02
        local R = A.hold
        if R then
            local rx, ry = K.aimAt(R)
            if not rx then A.hold = nil; return end
            K.holdBody(R, rx, ry, X + f * 0.12, Y - 0.05, CONFIG.HOLD_PULL, CONFIG.HOLD_MAX)
            if S.t >= A.nextT then
                A.nextT, A.i = S.t + CONFIG.DRILL_EVERY, A.i + 1
                K.hurtBody(R, CONFIG.DRILL_DAMAGE, true)
                K.shardsAt(rx - f * 0.15, ry + 0.05, 1, TINT_HOT, 6)
                if A.i % 2 == 0 then K.bleed(rx, ry, 1, f, 1.1) else K.star(rx - f * 0.15, ry + 0.05, rand(0.5, 0.8)) end
                if A.i % CONFIG.BLADE_EVERY == 1 then K.bladeFire(S.A.x, ry + 0.05, rx, ry) end
                if A.i % 3 == 0 then K.shake(0.03, 0.08) end
            end
        elseif not A.swept then
            A.swept = true
            K.land("punch", X, Y, CONFIG.DRILL_END, 12, 3, 2)
            K.dustAt(X, Y, 2, 0.5, 2, f * 3)
        end
        return
    end
    if not A.done then
        A.done = true
        local R = A.hold
        A.hold = nil
        if R and not R.gone then
            local L = CONFIG.DRILL_LAUNCH
            K.hurtBody(R, CONFIG.DRILL_END)
            K.bladeFire(S.A.x, Y, R.x, R.y)
            K.later(R, f * L[1], L[2], true)
            K.star(R.x, R.y, 2.2); K.ring(R.x, R.y, 0.6, TINT_TEAL, 0.45); K.shardsAt(R.x, R.y, 3, TINT_COPPER, 8)
            K.bleed(R.x, R.y, 4, f, 1.5); K.kanjiAt(R.x, R.y + 0.9, 0.85, 0.8, 0.9)
            K.shake(0.12, 0.3)
            playCues(CONFIG.SND_LAUNCH)
            log("[Dust Devil] drilled through: it flies away spinning")
        end
        A.endT = S.t
    end
    local q = clamp((S.t - A.endT) / 0.32, 0, 1)
    S.lunge = 0.25 * (1 - q)
    A.size = 1 - q
    if q >= 1 then S.wheel.want = 40; K.drillHide(); K.endAct("drill") end
end
K.START.drill = function(R, key)
    S.act = { kind = "drill", t0 = S.t, R = R, key = key, side = S.face, step = drillStep }
    playCues(CONFIG.SND_SPINUP)
end

---------------------------------------------------------------------
-- 20. BARRAGE. The living is caught and held still in the air: its trunk is pulled to one spot every tick, so no fist can
--     carry it away, while the fists go right through it. Only the last, drilling blow lets it go.
---------------------------------------------------------------------
local FI, FN = {}, 0
-- the storm of fists: every one flies from the stand through the living in its own lane, then takes another lane
function K.fistsStep(x0, y0, x1, y1, f)
    FN = min(CONFIG.FISTS, FN + 1)                          -- (one more each tick, so they do not all appear in one)
    local rate = S.dt / CONFIG.FIST_LIFE
    for i = 1, FN do
        local F = FI[i]
        if not F then F = {}; FI[i] = F end
        if not F.c then F.c = take("fist"); F.k = 1 end
        if F.c then
            F.k = F.k + rate
            if F.k >= 1 then
                F.k = rand(0, 0.25)
                F.oy, F.ox = rand(-1, 1) * CONFIG.FIST_SPREAD, rand(-0.1, 0.3)
                F.len = CONFIG.FIST_SIZE * ((i % 3 == 0) and 1.18 or 0.95)
                F.a = math.deg(atan2(y1 - y0 + F.oy * 0.5, max(0.3, abs(x1 - x0) + F.ox)))
            end
            local w = F.len
            sprDraw(F.c, lerp(x0, x1 + f * F.ox, F.k), lerp(y0 + F.oy * 0.5, y1 + F.oy, F.k), f * F.a, f * w, w * 0.41)
            if F.c.al == nil then sprAlpha(F.c, 1) end
        end
    end
end
function K.fistsHide()
    for i = 1, seqLen(FI) do if FI[i].c then give(FI[i].c); FI[i].c = nil end end
    FN = 0
end
-- its limbs (everything but the trunk), which fly about as they are hit
function K.limbs(R)
    local L = R.limb
    if L then return L end
    L = {}
    local T = K.trunk3(R)
    for i = 1, min(seqLen(R.parts), CONFIG.MAX_PARTS) do
        local p = R.parts[i]
        if p ~= T[1] and p ~= T[2] and p ~= T[3] then L[seqLen(L) + 1] = p end
    end
    R.limb = L
    return L
end
-- one fist lands in the living it holds
local function pound(A, hx, hy, f)
    A.i = A.i + 1
    local hard = A.i % CONFIG.BARRAGE_HARD_EVERY == 0
    local dmg = hard and CONFIG.BARRAGE_HARD or CONFIG.BARRAGE_DAMAGE
    local X, Y = hx + rand(-0.15, 0.1) * f, hy + rand(-0.35, 0.45)
    if K.strike("barrage", X, Y, dmg) then A.clashN = (A.clashN or 0) + 1; return end
    local R = A.hold
    if R then
        local T, L = K.trunk3(R), K.limbs(R)
        local nl = seqLen(L)
        local p = (nl > 0 and A.i % 2 == 0) and L[math.random(1, nl)] or T[math.random(1, seqLen(T))]
        hurt(p, dmg, true)
        if p ~= T[1] then hurt(T[1], dmg * 0.4, true) end
        if A.i % 2 == 0 and nl > 0 then
            local q = CONFIG.LIMB_KICK
            setVel(p, f * rand(q[1], q[2]), rand(-3, 4))
            A.limb, A.limbT = p, S.t + 0.1
        end
        A.recoil = hard and 0.22 or 0.07
        if hard then
            K.star(X, Y, 1.3); K.bleed(X, Y, 2, f, 1.1); K.shake(0.045, 0.1)
            K.bladeFire(S.A.x, S.A.y + 0.2, X, Y)
        else
            if A.i % 2 == 0 then K.star(X, Y, rand(0.6, 0.95)) end
            if math.random() < 0.4 then K.bleed(X, Y, 1, f) end
        end
    else
        local n = K.land("jab", X, Y, dmg, 2.5, 0.8, hard and 1 or 0)
        if n > 0 and A.i % 2 == 0 then K.star(X, Y, 0.8) end
    end
    playCues(hard and CONFIG.SND_HARD or CONFIG.SND_FAST, hard and 1 or 0.8)
end
local function barrageStep(A)
    local f = A.side
    local x, y = K.where(A)
    A.recoil = (A.recoil or 0) * 0.78
    local hx, hy = S.A.x + f * (CONFIG.BARRAGE_HOLD + A.recoil), S.A.y + CONFIG.BARRAGE_LOW
    S.wheel.want = 700
    -- the living hangs there, whatever hits it
    local R = A.hold
    if R then
        local rx, ry
        if not R.gone then rx, ry = K.aimAt(R) end
        if rx then
            K.holdBody(R, rx, ry, hx, hy, CONFIG.HOLD_PULL, CONFIG.HOLD_MAX)
            if A.limb and S.t >= A.limbT then
                local vx, vy = getVel(A.limb)
                setVel(A.limb, vx * CONFIG.LIMB_DAMP, vy * CONFIG.LIMB_DAMP)
                A.limb = nil
            end
        else A.hold, R = nil, nil end
    end
    -- 1. it reaches out and catches it
    if A.phase == 1 then
        local k = S.t - A.t0
        K.pose(PS.fists, PS.jabF, 0.5); S.snap = 0.6
        if x and not A.hold then
            K.goTo(x - f * CONFIG.BARRAGE_HOLD, y + LIFT.barrage)
            K.reach("F", x, y + 0.1, min(1, k * 8)); K.reach("B", x, y - 0.1, min(1, k * 8))
        end
        if k > 0.1 and not A.hold and not A.key then
            local Q = A.R
            if not (Q and x and abs(x - S.A.x) < CONFIG.BARRAGE_CATCH and abs(y - S.A.y) < 1.9) then
                local L, n = bodiesIn(S.A.x + f * 1.0, S.A.y - 0.3, 0.8, 0.9, 1)
                Q = (n > 0) and L[1].R or nil
            end
            if Q then A.hold, A.R = Q, Q; log("[Dust Devil] it holds the living still"); K.ring(hx, hy, 0.6, TINT_TEAL, 0.35) end
        end
        if k > (A.hold and 0.3 or 0.2) then
            A.phase, A.p0, A.i, A.nextT = 2, S.t, 0, 0
            K.kanjiAt(S.A.x - f * 0.7, S.A.y + 0.8, 0.8, 0.9, 0.8)
            playCues(CONFIG.SND_SWING)
        end
        return
    end
    -- 2. the storm
    local k = S.t - A.p0
    local T = CONFIG.BARRAGE_TIME
    local sx, sy = S.A.x + f * 0.2, S.A.y + 0.16
    if A.phase == 2 then
        if A.key and x then hx, hy = (x + S.A.x) * 0.5, (y + S.A.y) * 0.5; K.goTo(x - f * 1.7, y) end        -- (another stand: fists against fists)
        K.pose(PS.storm); S.snap = 0.7; S.jit = 0.02
        local side = (floor(S.frame / 2) % 2 == 0) and "F" or "B"
        K.reach(side, hx + f * 0.3, hy + rand(-0.3, 0.4), 1)
        K.fistsStep(sx, sy, hx + f * 0.32, hy + 0.05, f)
        if S.t >= A.nextT then A.nextT = S.t + CONFIG.BARRAGE_EVERY; pound(A, hx, hy, f) end
        if S.frame % 9 == 0 then K.kanjiAt(S.A.x - f * rand(0.4, 1.1), S.A.y + rand(0.3, 1.2), rand(0.5, 0.8), 0.7, 0.9) end
        if k >= T then
            A.phase, A.p0 = 3, S.t
            K.fistsHide()
            A.lost = K.finish(A)
            playCues(CONFIG.SND_SPINUP)
        end
        return
    end
    -- 3. the last blow: the drill
    A.size = min(1.1, (A.size or 0.3) + S.dt * 5)
    if k < 0.2 then K.pose(PS.wind); S.snap = 0.6; return end
    K.pose(PS.thrust); S.snap = 0.95
    S.lunge = 0.3 * clamp((k - 0.2) / 0.08, 0, 1)
    if k < 0.29 then return end
    if not A.done then
        A.done, A.endT = true, S.t
        R = A.hold
        A.hold = nil
        if R then
            K.hurtBody(R, CONFIG.BARRAGE_END)
            K.bladeFire(S.A.x, S.A.y + 0.15, R.x, R.y)
            local L = CONFIG.BARRAGE_LAUNCH
            if CONFIG.BARRAGE_THROW then K.later(R, f * L[1], L[2], true) else pushBody(R, 0, 0) end
            K.bleed(R.x, R.y, 5, f, 1.6)
        elseif not A.lost then K.land("punch", hx, hy, CONFIG.BARRAGE_END, 16, 6, 2) end
        K.star(hx, hy, 2.4); K.ring(hx, hy, 0.7, TINT_HOT, 0.45); K.shardsAt(hx, hy, 3, TINT_COPPER, 8)
        K.shake(0.14, 0.35)
        playCues(CONFIG.SND_LAUNCH)
        log("[Dust Devil] the last blow of the barrage (" .. A.i .. " fists)" .. (R and "" or ", nobody was held"))
    end
    local q = clamp((S.t - A.endT) / 0.35, 0, 1)
    S.lunge = 0.3 * (1 - q)
    A.size = 1.1 * (1 - q)
    if q >= 1 then S.wheel.want = 40; K.drillHide(); K.endAct("barrage") end
end
K.START.barrage = function(R, key)
    S.act = { kind = "barrage", t0 = S.t, R = R, key = key, side = S.face, step = barrageStep, phase = 1, i = 0 }
    playCues(CONFIG.SND_SWING)
end

---------------------------------------------------------------------
-- 21. SCREWS: a fan of five spinning screws that steer after the living, bore in and keep turning in it
---------------------------------------------------------------------
local SCREC = {}
for i = 1, 8 do SCREC[i] = {} end
local function screwOff(i)
    local q = S.screws[i]
    give(q.c)
    q.c, q.R = nil, nil
    removeAt(S.screws, i)
    SCREC[seqLen(SCREC) + 1] = q
end
local function screwsAct(A)
    local k, f = S.t - A.t0, A.side
    if k < 0.18 then K.pose(PS.throwUp); S.snap = 0.45; S.wheel.want = 800; return end
    K.pose(PS.throw); S.snap = 0.85
    S.lunge = 0.12
    local N = CONFIG.SCREW_COUNT
    A.i = A.i or 0
    if k > 0.21 and A.i < N and S.t >= (A.nextT or 0) then
        -- one screw after another leaves its fist: above, below, above ... and all of them steer after the prey
        A.i, A.nextT = A.i + 1, S.t + CONFIG.SCREW_EVERY
        local i = A.i
        local x0, y0 = S.fist.F.x + f * 0.2, S.fist.F.y
        local x, y = K.where(A)
        local base = (x and math.deg(atan2(y - y0, x - x0))) or (f > 0 and 0 or 180)
        local q, c = SCREC[seqLen(SCREC)], nil
        if q then c = take("screw") end
        if c then
            SCREC[seqLen(SCREC)] = nil
            q.c, q.x, q.y, q.t0, q.R, q.goal, q.key, q.n, q.f = c, x0, y0, S.t, nil, A.R, A.key, i, f
            local w = (i % 2 == 0 and -1 or 1) * (0.35 + 0.65 * i / N)
            q.a = base + w * CONFIG.SCREW_FAN * 0.5
            S.screws[seqLen(S.screws) + 1] = q
        end
        if i % 2 == 1 then K.star(x0, y0, 0.7) end
        if i == 1 then playCues(CONFIG.SND_SCREWS); K.dustAt(x0, y0, 1, 0.4, 1, -f) end
        S.jit, S.lunge = 0.03, 0.04
    end
    if A.i >= N and k > 0.62 then S.wheel.want = 40; K.endAct("screws") end
end
K.START.screws = function(R, key)
    S.act = { kind = "screws", t0 = S.t, R = R, key = key, side = S.face, step = screwsAct }
end
function K.screwsStep()
    local L, dt = S.screws, S.dt
    local W, landed = CONFIG.SCREW_SIZE * 0.5, 0
    for i = seqLen(L), 1, -1 do
        local q = L[i]
        local flip = ((floor(S.frame / 2) + q.n) % 2 == 0) and 1 or -1      -- (its thread moves: it turns)
        if q.R then
            -- in somebody: it goes with the body and keeps turning
            local x, y = nil, nil
            if not q.R.gone and S.t - q.t0 < CONFIG.SCREW_IN then x, y = K.aimAt(q.R) end
            if not x then K.dustAt(q.x, q.y, 1, 0.3, 0.5); screwOff(i)
            else
                q.x, q.y = x + q.ox, y + q.oy
                sprDraw(q.c, q.x, q.y, q.a, W, W * 0.32 * flip)
                if S.t >= q.nextT then
                    q.nextT = S.t + CONFIG.SCREW_TURN_EVERY
                    K.hurtBody(q.R, CONFIG.SCREW_TURN_DAMAGE, true)
                    if math.random() < 0.6 then K.bleed(q.x, q.y, 1, -q.f, 0.8) else K.shardsAt(q.x, q.y, 1, TINT_HOT, 3) end
                end
            end
        else
            local gx, gy
            if q.key then local E = K.other(q.key); if E then gx, gy = E.x, E.y end
            elseif q.goal and not q.goal.gone then gx, gy = K.aimAt(q.goal) end
            if gx then
                -- it turns after its prey, but not faster than SCREW_STEER
                local w = math.deg(atan2(gy + (q.n - 3) * 0.12 - q.y, gx - q.x))
                local d = (w - q.a + 540) % 360 - 180
                local m = CONFIG.SCREW_STEER * dt
                q.a = q.a + clamp(d, -m, m)
            end
            local r = q.a * D2R
            local step = CONFIG.SCREW_SPEED * dt
            if q.wait then q.wait, step = nil, 0 end        -- (it hangs in the skin for a tick: not all of them go in at once)
            q.x, q.y = q.x + cos(r) * step, q.y + sin(r) * step
            sprDraw(q.c, q.x, q.y, q.a, W, W * 0.32 * flip)
            if q.c.al == nil then sprAlpha(q.c, 1) end
            -- does it hit?
            local hitR = nil
            for _, R in pairs(S.life.roots) do
                if R.x and not R.gone and abs(R.x - q.x) < 0.38 and abs(R.y - q.y) < 0.75 then hitR = R; break end
            end
            local over_ = S.t - q.t0 > CONFIG.SCREW_LIFE + 0.2
            local u = S.user
            if hitR and landed >= 2 then q.wait = true
            elseif hitR then
                landed = landed + 1
                q.R, q.t0, q.nextT = hitR, S.t, S.t + CONFIG.SCREW_TURN_EVERY
                q.ox, q.oy = clamp(q.x - hitR.x, -0.2, 0.2), clamp(q.y - hitR.y, -0.35, 0.4)
                K.hurtBody(hitR, CONFIG.SCREW_DAMAGE)
                if q.n % 2 == 1 then K.bladeFire(q.x - cos(r), q.y - sin(r), q.x, q.y) end
                pushBody(hitR, cos(r) * 3, 1)
                K.star(q.x, q.y, 0.8); K.bleed(q.x, q.y, 2, q.f)
                playCues(CONFIG.SND_SCREW_IN)
            elseif u and u.floor and q.y < u.floor + 0.02 and sin(r) < 0 then over_ = true
            else
                local O = K.others()
                for j = 1, seqLen(O) do
                    local E = O[j]
                    if abs(E.x - q.x) < CONFIG.STAND_HITBOX[1] and abs(E.y - q.y) < CONFIG.STAND_HITBOX[2] then
                        K.send(E.key, { dmg = CONFIG.SCREW_DAMAGE, x = q.x - q.f, dir = q.f, kind = "stab" })
                        K.star(q.x, q.y, 1); playCues(CONFIG.SND_SCREW_IN)
                        over_ = true; break
                    end
                end
                local H, n = objsIn(q.x, q.y, 0.1, 0.1, 1)
                if n > 0 and not over_ then
                    K.hurtObj(H[1], CONFIG.SCREW_DAMAGE * 2); K.pushObj(H[1], cos(r) * 9, sin(r) * 9 + 1)
                    K.star(q.x, q.y, 0.8); playCues(CONFIG.SND_SCREW_IN)
                    over_ = true
                end
            end
            if over_ then K.dustAt(q.x, q.y, 1, 0.35, 1); screwOff(i) end
        end
    end
end
function K.screwsEnd() for i = seqLen(S.screws), 1, -1 do screwOff(i) end end

---------------------------------------------------------------------
-- 22. TWISTER: it whirls round, and a whirlwind lifts livings and loose things, whirls them about and slams them down.
--     Its own user is never lifted.
---------------------------------------------------------------------
local TWI = { bodies = {}, things = {} }
local function twisterAct(A)
    local k, W = S.t - A.t0, CONFIG.TWISTER_WHIRL
    if k < W then
        S.whirl = (k / W) ^ 1.5 * 25
        K.pose(PS.whirl); S.snap = 0.45; S.wheel.want = 900
        if S.frame % 2 == 0 then K.dustAt(S.A.x, S.A.y - 1, 1, 0.5, 3) end
        return
    end
    if not A.cast then
        A.cast = true
        S.whirl = nil
        local u = S.user
        local x = K.where(A)
        x = x or (S.A.x + A.side * 1.9)
        x = clamp(x, u.x - CONFIG.REACH_MAX, u.x + CONFIG.REACH_MAX)
        if abs(x - u.x) < 1.1 then x = u.x + ((x >= u.x) and 1.1 or -1.1) end
        local Q = TWI
        Q.x, Q.base, Q.t0, Q.grabT, Q.hurtT, Q.n, Q.m, Q.slam = x, u.floor or (u.y - 1), S.t, 0, S.t + 0.5, 0, 0, nil
        S.tw = Q
        playCues(CONFIG.SND_WIND)
        K.ring(x, Q.base + 0.1, 1.2, TINT_WIND, 0.5, 0.35)
        log("[Dust Devil] the whirlwind is there")
    end
    K.pose(PS.storms); S.snap = 0.4; S.wheel.want = 500
    if k > W + 0.55 then S.wheel.want = 40; K.endAct("twister") end
end
K.START.twister = function(R, key)
    S.act = { kind = "twister", t0 = S.t, R = R, key = key, side = S.face, step = twisterAct }
    playCues(CONFIG.SND_TWIST)
end
function K.twisterStep()
    local Q = S.tw
    if not Q then return end
    local dt = S.dt
    local k = (S.t - Q.t0) / CONFIG.TWISTER_TIME
    local H, Rd = CONFIG.TWISTER_HEIGHT, CONFIG.TWISTER_RADIUS
    local B, O = Q.bodies, Q.things
    if k < 1 then
        local g = min(1, k * 7) * min(1, (1 - k) * 8)
        K.whirlFx(Q.x + 0.08 * sin(S.t * 7), Q.base + H * 0.5, H, CONFIG.TWISTER_WIDTH[1], CONFIG.TWISTER_WIDTH[2], g, 9)
        if S.frame % 4 == 0 then K.dustAt(Q.x + rand(-0.4, 0.4), Q.base + 0.15, 1, 0.6, 3) end
        if S.t - Q.t0 > 1.3 and not Q.snd2 then Q.snd2 = true; playCues(CONFIG.SND_WIND) end
        -- whom and what it has caught
        if S.t >= Q.grabT then
            Q.grabT = S.t + 0.15
            for _, R in pairs(S.life.roots) do
                if Q.n >= CONFIG.TWISTER_LIVINGS then break end
                if R.x and not R.gone and R.twT ~= Q.t0 and abs(R.x - Q.x) < Rd and R.y > Q.base - 0.4 and R.y < Q.base + H + 0.8 then
                    R.twT = Q.t0; Q.n = Q.n + 1
                    local b = B[Q.n]
                    if not b then b = {}; B[Q.n] = b end
                    b.R, b.a, b.up, b.t0 = R, (R.x > Q.x) and 0 or pi, 0.75 + 0.45 * Q.n, S.t
                end
            end
            for _, X_ in pairs(S.life.objs) do
                if Q.m >= CONFIG.TWISTER_THINGS then break end
                if X_.x and not X_.gone and X_.twT ~= Q.t0 and abs(X_.x - Q.x) < Rd and X_.y > Q.base - 0.4 and X_.y < Q.base + H + 0.8 then
                    X_.twT = Q.t0; Q.m = Q.m + 1
                    local b = O[Q.m]
                    if not b then b = {}; O[Q.m] = b end
                    b.R, b.a, b.up, b.t0 = X_, (X_.x > Q.x) and 0 or pi, 0.4 + 0.5 * Q.m, S.t
                end
            end
        end
        local tick = S.t >= Q.hurtT
        if tick then Q.hurtT = S.t + CONFIG.TWISTER_EVERY end
        for i = 1, Q.n do
            local b = B[i]
            local R = b.R
            if not R.gone then
                local x, y = K.aimAt(R)
                if x then
                    b.a = b.a + dt * 7.5
                    local q = min(1, (S.t - b.t0) * 1.4)
                    local ty = Q.base + 0.7 + CONFIG.TWISTER_LIFT * q * (b.up / 1.65) + 0.2 * sin(b.a * 0.7)
                    K.holdBody(R, x, y, Q.x + cos(b.a) * Rd * 0.62, ty, 8, 15)
                    if tick then
                        K.hurtBody(R, CONFIG.TWISTER_DAMAGE, true)
                        BUD.n = BUD.n + 1; ecall(K.trunk(R), "setAngularVelocity", -420)
                        if math.random() < 0.5 then K.bleed(x, y, 1, rand(-1, 1)) end
                    end
                end
            end
        end
        for i = 1, Q.m do
            local b = O[i]
            local X_ = b.R
            if not X_.gone and (i + S.frame) % 2 == 0 then
                local x, y = partPos(X_.core)
                if x then
                    b.a = b.a + dt * 13
                    X_.mineT = S.t
                    setVel(X_.core, clamp((Q.x + cos(b.a) * Rd * 0.8 - x) * 7, -15, 15), clamp((Q.base + 0.5 + b.up * min(1, (S.t - b.t0) * 2) - y) * 7, -15, 15) + 0.4)
                end
            end
        end
        return
    end
    -- the end: down with them
    if not Q.slam then
        Q.slam, Q.snd2 = S.t, nil
        K.whirlEnd()
        for i = 1, Q.m do local X_ = O[i].R; if not X_.gone then K.pushObj(X_, rand(-5, 5), -CONFIG.TWISTER_SLAM_SPEED) end; O[i].R = nil end
        for i = 1, Q.n do B[i].down = false end
        playCues(CONFIG.SND_THRUST)
    end
    local left = 0
    for i = 1, Q.n do
        local b = B[i]
        local R = b.R
        if not b.down and not R.gone then
            local x, y = K.aimAt(R)
            if x and (y < Q.base + 0.55 or S.t - Q.slam > 0.4) then
                b.down = true
                K.hurtBody(R, CONFIG.TWISTER_SLAM)
                pushBody(R, rand(-2, 2), 2.5)
                K.star(x, y, 1.5); K.ring(x, Q.base + 0.1, 0.9, TINT_WIND, 0.45, 0.35); K.dustAt(x, Q.base + 0.15, 2, 0.8, 3); K.bleed(x, y, 3, 0, 1.3)
                K.shake(0.1, 0.25)
                playCues(CONFIG.SND_SLAM)
                log("[Dust Devil] the whirlwind slams the living down")
            elseif x then
                R.mineT = S.t
                local T = K.trunk3(R)
                for j = 1, seqLen(T) do setVel(T[j], 0, -CONFIG.TWISTER_SLAM_SPEED) end
                left = left + 1
            end
        end
    end
    if left == 0 then
        for i = 1, Q.n do B[i].R = nil end
        S.tw = nil
    end
end
function K.twisterEnd() if S.tw then K.whirlEnd(); TWI.snd2 = nil; S.tw = nil end end

---------------------------------------------------------------------
-- 23. GUARD: a great spinning wheel between its user and the danger. It throws back what comes, and most of the damage stays
--     in it. It also guards by itself: when its user is hurt, or when something comes at its user fast.
---------------------------------------------------------------------
local WARD = {}
-- where the danger comes from: what flies in, else the nearest living, else the way it faces
local function dangerSide()
    local ux = K.mid()
    if S.threat then return (S.threat.x >= ux) and 1 or -1 end
    local R = K.findTarget(6)
    if R then return (R.x >= ux) and 1 or -1 end
    return S.face
end
function K.guardStart(byItself)
    if S.dead then if not byItself then K.ask("guard") end return false end
    if not S.on or S.summon then
        if not byItself then K.ask("guard") end             -- (it comes out first)
        return false
    end
    local W = S.ward
    if W then if not byItself then W.ai, W.endT = false, S.t + CONFIG.GUARD_MAX end return true end
    if S.t < S.cd.guard then
        if not byItself then K.notYet(string.format("guard: ready again in %.1f s", S.cd.guard - S.t)) end
        return false
    end
    if byItself and S.t < (S.noAutoT or 0) then return false end
    local A = S.act
    if A and A.kind ~= "jab" then
        if not byItself then S.queued = "guard" end         -- (it follows when this move is over)
        return false
    end
    S.act, S.pending = nil, nil
    W = WARD
    W.t0, W.ai, W.endT, W.a, W.pushT, W.face, W.c = S.t, byItself, S.t + (byItself and CONFIG.GUARD_AUTO_TIME or CONFIG.GUARD_MAX), 0, 0, dangerSide(), take("shield")
    S.ward = W
    S.n.guard = S.n.guard + 1
    playCues(CONFIG.SND_GUARD)
    log("[Dust Devil] guard up" .. (byItself and " by itself: its user is in danger" or ""))
    return true
end
function K.guardEnd(tired)
    local W = S.ward
    if not W then return end
    if W.c then give(W.c); W.c = nil end
    S.ward = nil
    S.wheel.want = 40
    S.cd.guard = S.t + (tired and CONFIG.GUARD_REST or 0.15)
    log("[Dust Devil] guard down")
end
function K.guardSpark(fromX)
    local f = S.face
    local x, y = S.A.x + f * 1.0, S.A.y + rand(-0.6, 0.35)
    K.star(x, y, 1.1); K.shardsAt(x, y, 2, TINT_COPPER, 6)
    S.jit = 0.035
    if S.t >= (S.clangT or 0) then S.clangT = S.t + 0.14; playCues(CONFIG.SND_DEFLECT) end
end
function K.autoGuard()
    if not CONFIG.GUARD_AUTO or not S.on or S.dead or S.summon or not S.user then return end
    local hurtNow = S.userHurtT and S.t - S.userHurtT < 0.25 and S.t - S.user.t0 > 2.5
    if S.threat or hurtNow then
        if S.ward then if S.ward.ai then S.ward.endT = max(S.ward.endT, S.t + CONFIG.GUARD_AUTO_TIME * 0.7) end
        else K.guardStart(true) end
    end
end
function K.wardStep()
    local W, u = S.ward, S.user
    if not W or not (u and u.x) then return end
    if S.t >= W.endT then K.guardEnd(not W.ai); return end
    local f = W.face
    S.face = f
    S.idleT = S.t
    K.goTo(u.x + f * CONFIG.GUARD_FRONT, u.y + 0.32)
    K.pose(PS.guard); S.snap = 0.45
    S.wheel.want = 640
    if W.ai and S.threat then W.face = dangerSide() end
    if S.t < W.pushT then return end
    W.pushT = S.t + CONFIG.GUARD_EVERY
    local x, y = S.A.x + f * 0.6, S.A.y - 0.2
    local L, n = bodiesIn(x + f * 0.35, y, 0.45, 0.7, 3)
    for i = 1, n do
        local R = L[i].R
        if (R.x - u.x) * f > 0 then
            K.hurtBody(R, 3, true)
            pushBody(R, f * CONFIG.GUARD_PUSH, 2.6)
            K.guardSpark(R.x)
        end
    end
    local O, m = objsIn(x + f * 0.35, y, 0.5, 0.8, 3)
    for i = 1, m do
        if (O[i].x - u.x) * f > 0.2 then K.pushObj(O[i], f * CONFIG.GUARD_PUSH * 1.3, 3); K.guardSpark(O[i].x) end
    end
end
-- the pictures of its moves, drawn once its body is where it is this tick
function K.actDraw()
    local W = S.ward
    if W and W.c then
        W.a = (W.a - 17) % 360
        local q = min(1, (S.t - W.t0) / 0.18)
        local w = CONFIG.TEX.x_shield[1] * PXM * (0.35 + 0.65 * easeOut(q))
        sprDraw(W.c, S.A.x + S.face * 0.62, S.A.y - 0.22, W.a, w, w)
        if W.c.al == nil then sprAlpha(W.c, 1) end
    end
    local A = S.act
    if A and A.size and (A.kind == "drill" or A.kind == "barrage" and A.phase == 3) and A.size > 0.05 then K.drillOnFist(A.size)
    elseif DR[1] or DR[2] or DR[3] then K.drillHide() end
    if FN > 0 and not (A and A.kind == "barrage" and A.phase == 2) then K.fistsHide() end
end

---------------------------------------------------------------------
-- 24. AT REST: it floats behind its user, breathes, looks at who is near, and now and then strikes a pose
---------------------------------------------------------------------
local SHOWS = { PS.folded, PS.proud, PS.point, PS.folded, PS.low, PS.proud }
function K.idleStep()
    if S.engage and S.t - S.idleT > CONFIG.RETURN_AFTER then S.engage = nil end
    local sp = abs(S.vx)
    if S.showT and S.t < S.showT and sp < 2.5 then K.pose(S.showP); S.snap = 0.1
    else
        S.showT = nil
        if not S.nextShow then S.nextShow = S.t + 5 end
        if S.t >= S.nextShow and sp < 0.8 then
            S.showK = ((S.showK or 0) + math.random(1, 5) - 1) % 6 + 1
            S.showP, S.showT, S.nextShow = SHOWS[S.showK], S.t + rand(3, 5), S.t + rand(9, 15)
        end
        K.pose(PS.float, PS.fly, clamp((sp - 0.7) / 3.5, 0, 1)); S.snap = 0.08
    end
    if S.t - S.idleT < CONFIG.RETURN_AFTER and not S.showT then K.pose(PS.fists); S.snap = 0.15 end
end
function K.headStep()
    local want = 0
    if S.on and not S.summon then
        local R = (S.act and S.act.R) or K.findTarget(8, true)
        if R and R.x and (R.x - S.A.x) * S.face > 0 then want = clamp(math.deg(atan2(R.y + 0.3 - S.A.y - 0.5, abs(R.x - S.A.x))) * 0.6, -20, 16) end
    end
    S.headTurn = (S.headTurn or 0) + (want - (S.headTurn or 0)) * min(1, S.dt * 6)
end

---------------------------------------------------------------------
-- 25. AUTO: it fights by itself whoever comes near its user
---------------------------------------------------------------------
function K.aiStep()
    if not S.auto or S.t < (S.aiT or 0) or S.act or S.pending or S.ward or S.summon or not S.on or S.dead or S.stag then return end
    if S.t - S.joyT < CONFIG.JOY_HOLD then return end
    S.aiT = S.t + 0.2
    local R, key = K.pickTarget(CONFIG.AUTO_RANGE, true)
    if R or key then
        local r, cd = math.random(), S.cd
        local n = "punch"
        if S.t >= cd.barrage and r < 0.38 then n = "barrage"
        elseif S.t >= cd.drill and r < 0.62 then n = "drill"
        elseif S.t >= cd.twister and not S.tw and r < 0.78 then n = "twister" end
        K.ask(n, true)
        if n == "punch" then S.row = 3 end                  -- (the whole row: left, right, uppercut, kick)
        S.aiT = S.t + rand(0.35, 0.8)
        return
    end
    if S.t >= S.cd.screws then
        R, key = K.pickTarget(CONFIG.AUTO_SCREWS, true)
        if R or key then K.ask("screws", true); S.aiT = S.t + rand(0.8, 1.6) end
    end
end

---------------------------------------------------------------------
-- 26. YOUR PANEL: the joystick and the buttons (read through the game's UI controller)
---------------------------------------------------------------------
local PAD = { els = nil, t = -99, dead = false, joy = nil }
function K.padElements()
    if PAD.els and (next(PAD.els) or S.t - PAD.t < 3) then return end
    PAD.t, PAD.els, PAD.joy = S.t, {}, nil
    local UI = uicontrol or UIControl
    local id = devId(CONFIG.PAD_INPUT)
    if not id or type(UI) ~= "table" or type(UI.getElements) ~= "function" then return end
    local ok, list = pcall(UI.getElements, id)
    if not ok or type(list) ~= "table" then return end
    for i = 1, min(seqLen(list), 32) do
        local v = list[i]
        if type(v) == "string" then
            local nm, typ, eid = string.match(v, "^([^|]*)|([^|]*)|([^|]*)")
            if nm then
                local key = (eid and eid ~= "") and eid or nm
                PAD.els[string.upper(nm)] = key
                local tl = string.lower((typ or "") .. " " .. nm)
                if string.upper(nm) == CONFIG.JOY_NAME then PAD.joy = key
                elseif string.find(tl, "joy", 1, true) or string.find(tl, "stick", 1, true) then PAD.joy = PAD.joy or key end
            end
        end
    end
    if not S.padTold then S.padTold = true; log("[Dust Devil] your panel: " .. seqLen(list) .. " controls found") end
end
function K.padValue(el, gate)
    local UI = uicontrol or UIControl
    local id = devId(CONFIG.PAD_INPUT)
    if PAD.dead or not el or not id or type(UI) ~= "table" or type(UI.getValue) ~= "function" then return nil end
    BUD.n = BUD.n + 1
    local ok, a, b = pcall(UI.getValue, id, el, gate)
    if not ok then PAD.dead = true; log("[Dust Devil] the panel cannot be read: controls off"); return nil end
    return a, b
end
function K.pressed(name)
    local el = PAD.els and PAD.els[CONFIG.BUTTON_NAMES[name]]
    local v = K.padValue(el, "Button is down")
    local down = (fin(v) and v > 0.5) or v == true
    local was = S.buttons[name] == true
    S.buttons[name] = down
    return down and not was
end
function K.stick()
    local a, b = K.padValue(PAD.joy, "Joystick Direction")
    if fin(a) and fin(b) then return a, b end
    if type(a) == "table" then
        local x, y = a.x or a[1], a.y or a[2]
        if fin(x) and fin(y) then return x, y end
    end
    if type(a) == "string" then
        local x, y = string.match(a, "([%-%d%.eE]+)%s*,%s*([%-%d%.eE]+)")
        x, y = tonumber(x), tonumber(y)
        if fin(x) and fin(y) then return x, y end
    end
    return 0, 0
end
local PRESS, NBUT = {}, seqLen(CONFIG.BUTTONS)
local MOVES = { "punch", "drill", "barrage", "screws", "twister" }
function K.controlStep()
    K.padElements()
    local jx, jy = K.stick()
    local B = PRESS
    for i = 1, NBUT do local n = CONFIG.BUTTONS[i]; B[n] = K.pressed(n) end
    if B.reset then K.resetAll(); return end
    if B.stand then
        if S.dead then K.ask("stand")
        elseif not (S.user and S.user.x) then log("[Dust Devil] it has no user yet")
        elseif S.summon then S.queued = nil                 -- (it is on its way already)
        else K.setOn(not S.on) end
    end
    if B.auto then
        S.auto = not S.auto
        S.aiT = S.t + 0.3
        local x, y = K.mid()
        if x then K.ring(x, y, 0.6, S.auto and TINT_TEAL or TINT_WIND, 0.5) end
        playCues(CONFIG.SND_AUTO)
        log("[Dust Devil] AUTO " .. (S.auto and "on: it fights by itself" or "off"))
    end
    if B.guard then
        if S.ward and not S.ward.ai then K.guardEnd(false); S.noAutoT = S.t + CONFIG.GUARD_AFTER
        else K.guardStart(false) end
    end
    for i = 1, 5 do if B[MOVES[i]] then K.ask(MOVES[i]) end end
    -- the joystick flies it about inside its sphere
    local d = CONFIG.JOY_DEAD
    if (abs(jx) > d or abs(jy) > d) and S.on and not S.summon and not S.dead and S.user and S.user.x then
        local fresh = S.t - S.joyT > 0.4
        S.joyT = S.t
        if S.ward then if abs(jx) > 0.4 then S.ward.face = (jx > 0) and 1 or -1 end
        elseif not S.act and not S.pending then
            local q, u = S.spot, S.user
            if fresh or not S.engage then q.x, q.y = S.A.x, S.A.y end
            q.x, q.y = q.x + jx * CONFIG.JOY_SPEED * S.dt, q.y + jy * CONFIG.JOY_SPEED * S.dt
            local ex, ey = q.x - u.x, q.y - u.y - 0.4
            local e = sqrt(ex * ex + ey * ey)
            if e > CONFIG.LEASH then q.x, q.y = u.x + ex * CONFIG.LEASH / e, u.y + 0.4 + ey * CONFIG.LEASH / e end
            S.engage = q
            S.idleT = S.t + CONFIG.JOY_HOLD - CONFIG.RETURN_AFTER
            if abs(jx) > d then S.face = (jx > 0) and 1 or -1; u.face = S.face end
            S.showT = nil
        end
    end
end
