
---------------------------------------------------------------------
-- 10. BARRAGE: both arms punch in turn, fist after-images fill the air, everything in front is hit
---------------------------------------------------------------------
local function busy(why) S.why = why; return false end
-- camera shake: the camera is nudged around its own spot and always put back exactly where it was
local function camGet()
    if not (camera and camera.getPosition) then return nil end
    local ok, a, b = pcall(camera.getPosition)
    if not ok then return nil end
    if type(a) == "table" then a, b = a.x or a[1], a.y or a[2] end
    if fin(a) and fin(b) then return a, b end
    return nil
end
local function shake(amp)
    if not CONFIG.SHAKE_ON or not (camera and camera.setPosition) then return end
    local sk = S.shake
    if sk then sk.amp = max(sk.amp, amp); sk.endT = S.t + CONFIG.SHAKE_TIME; return end
    local x, y = camGet()
    if not x then return end
    S.shake = { bx = x, by = y, amp = amp, endT = S.t + CONFIG.SHAKE_TIME }
end
local function shakeStep()
    local sk = S.shake
    if not sk then return end
    if S.t >= sk.endT then
        pcall(camera.setPosition, sk.bx, sk.by)
        S.shake = nil
        return
    end
    local k = (sk.endT - S.t) / CONFIG.SHAKE_TIME
    pcall(camera.setPosition, sk.bx + rand(-1, 1) * sk.amp * k, sk.by + rand(-1, 1) * sk.amp * k)
end
-- hidden solid blocks wired to the chip: thrown into a body part for a real, physical (blunt) hit,
-- then parked again, the way the working SCP-106 save lands its blows
local STRIKE = { list = nil, n = 0, next = 1 }
local function strikers()
    if STRIKE.list then return STRIKE.list end
    local L = {}
    for i = 1, seqLen(CONFIG.STRIKE_INPUTS) do
        local id = devId(CONFIG.STRIKE_INPUTS[i])
        local e = id and ent(id)
        if e and isValid(e) then
            S.own[e._id] = true
            -- its size: scaled so it is STRIKE_SIZE metres across, whatever block the save holds
            local sx, sy = call(e, "getScale")
            local w, h = call(e, "getSize")
            if fin(sx) and fin(w) and w > 0.01 and fin(h) and h > 0.01 then
                setScale(e, sx * CONFIG.STRIKE_SIZE / w, sy * CONFIG.STRIKE_SIZE / h)
            end
            pcall(e.setDraggable, e, 0); pcall(e.setVisible, e, 0)
            pcall(e.freeze, e, 1); pcall(e.setCollisionEnabled, e, 0)
            L[seqLen(L) + 1] = { e = e, till = nil }
        end
    end
    STRIKE.list, STRIKE.n = L, seqLen(L)
    log("[Stand] blunt strikers: " .. STRIKE.n .. "/" .. seqLen(CONFIG.STRIKE_INPUTS))
    return L
end
local function strikeAt(x, y, vx, vy)
    if not CONFIG.STRIKE_ON then return end
    local L = strikers()
    if STRIKE.n == 0 then return end
    local s = L[STRIKE.next]
    STRIKE.next = STRIKE.next % STRIKE.n + 1
    if not (s and isValid(s.e)) or not (fin(x) and fin(y)) then return end
    local e = s.e
    BUD.n = BUD.n + 6
    pcall(e.setVisible, e, 0); pcall(e.setCollisionEnabled, e, 1); pcall(e.freeze, e, 0)
    pcall(e.setGravityScale, e, 0); pcall(e.setPosition, e, x, y); pcall(e.setVelocity, e, vx, vy)
    s.till = S.t + CONFIG.STRIKE_TIME
    S.strikes = (S.strikes or 0) + 1
end
local function strikeStep()
    if not STRIKE.list then return end
    for i = 1, STRIKE.n do
        local s = STRIKE.list[i]
        if s.till and S.t >= s.till and isValid(s.e) then
            s.till = nil
            local e = s.e
            BUD.n = BUD.n + 4
            pcall(e.freeze, e, 1); pcall(e.setCollisionEnabled, e, 0); pcall(e.setVisible, e, 0)
            pcall(e.setPosition, e, -12000, 12000)
        end
    end
end
local function startBarrage()
    if S.act then return busy("busy") end
    if S.t < S.cd.barrage then return busy("cooling down") end
    S.act = { kind = "barrage", t0 = S.t, front = true, hitT = 0, fistT = 0, sndT = 0, areaN = 0 }
    -- catch the nearest enemy: it is held up in front of the stand for the whole beatdown
    local L = S.life
    if L.near and L.nearD and L.nearD <= CONFIG.BARRAGE_CATCH and seqLen(L.near.parts) > 0 then
        local R = L.near
        S.act.R = R
        -- it is held by the chest (or the middle of the body), so the head, arms and legs flail freely
        local hold
        for i = 1, min(seqLen(R.parts), CONFIG.MAX_PARTS) do
            local nm = lowName(R.parts[i])
            if nm == "upperbody" then hold = R.parts[i]; break end
            if not hold and (nm == "middlebody" or nm == "body" or nm == "torso") then hold = R.parts[i] end
        end
        S.act.hold = hold or R.parts[1] or R.core
        -- the trunk is pinned in place; the arms, legs and head are what the punches fling around
        local trunk, limbs = {}, {}
        for i = 1, min(seqLen(R.parts), CONFIG.MAX_PARTS) do
            local p = R.parts[i]
            local nm = lowName(p) or ""
            if p == S.act.hold or nm == "upperbody" or nm == "middlebody" or nm == "lowerbody" or nm == "body" or nm == "torso" then
                trunk[seqLen(trunk) + 1] = p
            else
                limbs[seqLen(limbs) + 1] = p
            end
        end
        if seqLen(limbs) == 0 then limbs = trunk end
        S.act.trunk, S.act.limbs = trunk, limbs
        log("[Stand] barrage: caught " .. tostring(lowName(R.core) or "it") .. " " .. string.format("%.1f", L.nearD) .. " m away, held by " .. tostring(lowName(S.act.hold)))
    else
        log("[Stand] barrage: nobody close enough to catch, punching the air in front")
    end
    S.why = "barrage"
    return true
end
-- the beatdown on the caught victim: held in the air in front of the stand, one punch every hit tick
local function holdVictim(A)
    local H = A.hold
    if not (H and isValid(H)) then return end
    local f = S.face
    A.recoil = (A.recoil or 0) * 0.82                 -- a hard hit knocks it back, then it is dragged in again
    local hx, hy = S.A.x + f * (CONFIG.HOLD_DIST + A.recoil), S.A.y - 0.05
    local x, y = partPos(H)
    if not x then return end
    local vx, vy = (hx - x) * CONFIG.HOLD_PULL, (hy - y) * CONFIG.HOLD_PULL
    local m = sqrt(vx * vx + vy * vy)
    if m > CONFIG.HOLD_MAX_SPEED then vx, vy = vx * CONFIG.HOLD_MAX_SPEED / m, vy * CONFIG.HOLD_MAX_SPEED / m end
    -- every trunk part gets the same pull, set (not added) each tick, so no punch can carry the body away;
    -- a little of each jolt is kept so it still shakes in place
    local T, keep = A.trunk, CONFIG.HOLD_KEEP
    for i = 1, seqLen(T) do
        local p = T[i]
        if isValid(p) then
            local ox, oy = getVel(p)
            setVel(p, vx + (fin(ox) and ox * keep or 0), vy + (fin(oy) and oy * keep or 0))
        end
    end
    -- limbs that were just hit lose speed fast, so every punch is a sharp snap instead of a long swing
    if A.snapped then
        local d = 1 - CONFIG.LIMB_DAMP
        local any = false
        for p, till in pairs(A.snapped) do
            if S.t > till or not isValid(p) then A.snapped[p] = nil
            else
                any = true
                local ox, oy = getVel(p)
                if fin(ox) then setVel(p, ox * d, oy * d) end
            end
        end
        if not any then A.snapped = nil end
    end
end
local function poundVictim(A)
    local f = S.face
    A.punchN = (A.punchN or 0) + 1
    local hard = (A.punchN % CONFIG.HEAVY_EVERY == 0)
    -- most punches land on an arm, leg or the head; some on the trunk; every hard one on the trunk
    local onTrunk = hard or math.random() < CONFIG.TRUNK_SHARE
    local list = onTrunk and A.trunk or A.limbs
    local np = seqLen(list)
    if np == 0 then return false end
    local p
    for _ = 1, 4 do                                  -- prefer a part that can still be hurt
        p = list[math.random(1, np)]
        local hp = call(p, "getHealth")
        if not fin(hp) or hp > 0 then break end
    end
    if not (p and isValid(p)) then return false end
    local x, y = partPos(p)
    if not x then return false end
    if hard then
        -- a hard hit: real block into the body, the body knocked back, a big flash, a crunch and a shake
        hurt(p, CONFIG.HEAVY_HIT_DAMAGE)
        kanjiAt(x, y, 1.5, f)
        A.recoil = CONFIG.RECOIL
        strikeAt(x - f * CONFIG.STRIKE_FROM, y, f * CONFIG.STRIKE_SPEED, rand(-2, 2))
        for i = 1, seqLen(A.limbs) do                -- every limb whips with it
            local q = A.limbs[i]
            if math.random() < 0.5 then push(q, f * rand(3, 6), rand(-3, 3)) end
        end
        sparkAt(x - f * 0.05, y, rand(0.9, 1.2))
        ringAt(x, y, 0.2, 1.4)
        bleed(x, y, 2, f)
        playCues(CONFIG.CUE_HARD)
        shake(CONFIG.SHAKE_HIT)
        S.hits = S.hits + 1
        return true
    end
    hurt(p, CONFIG.BARRAGE_DAMAGE)
    kanjiAt(x, y, 1, f)
    if onTrunk then
        push(p, f * CONFIG.TRUNK_KICK, rand(-0.5, 1))
    else
        -- limbs fling every way: mostly away from the stand, sometimes snapped back, up or down
        local K, U = CONFIG.BARRAGE_KICK, CONFIG.FLAIL_UPDOWN
        local vx = (math.random() < 0.8) and f * rand(K[1], K[2]) or -f * rand(K[1] * 0.4, K[1])
        push(p, vx, rand(-U, U))
        A.snapped = A.snapped or {}
        A.snapped[p] = S.t + 0.12
        -- every other punch on a limb is a real solid hit too
        A.strikeN = (A.strikeN or 0) + 1
        if A.strikeN % 2 == 1 then
            strikeAt(x - f * CONFIG.STRIKE_FROM, y + rand(-0.06, 0.06), f * CONFIG.STRIKE_SPEED, rand(-3, 3))
        end
    end
    sparkAt(x - f * 0.1, y, rand(0.35, 0.6))
    if math.random() < 0.3 then bleed(x, y, 1, f) end
    S.hits = S.hits + 1
    return true
end
local function finishVictim(A)
    local R = A.R
    if not (R and A.hold and isValid(A.hold)) then return end
    local f = S.face
    local F = CONFIG.BARRAGE_FINISH
    local x, y = partPos(A.hold)
    hurt(A.hold, CONFIG.FINISH_DAMAGE)
    if x then kanjiAt(x, y, 2.2, f) end
    pushBody(R, f * F[1], F[2])
    if x then
        strikeAt(x - f * CONFIG.STRIKE_FROM, y, f * CONFIG.STRIKE_SPEED * 1.3, 4)
        sparkAt(x, y, 1.8); ringAt(x, y, 0.4, 3.2); bleed(x, y, 4, f); dustAt(x, y - 0.3, 3)
    end
    playCues(CONFIG.CUE_FINISH)
    shake(CONFIG.SHAKE_FINISH)
    log("[Stand] barrage finished: sent it flying")
end
local function stepBarrage(A)
    local age = S.t - A.t0
    local P, f = S.P.pose, S.face
    local w = 2 * pi * CONFIG.BARRAGE_RATE
    local eF = 0.5 + 0.5 * sin(age * w)
    local eB = 0.5 + 0.5 * sin(age * w + pi)
    -- extended: straight forward (90); pulled back: elbow bent at the chest
    armSet(P.armF, 35 + 60 * eF + 12 * sin(age * 23), 105 * (1 - eF))
    armSet(P.armB, 35 + 60 * eB + 12 * sin(age * 19), 105 * (1 - eB))
    P.lean = -10
    P.legF[1], P.legF[2], P.legB[1], P.legB[2] = 25, -45, -5, -25
    A.lunge = 0.15 * sin(age * 9)
    -- fist after-images
    A.fistT = A.fistT + S.dt * CONFIG.FISTS_PER_SEC
    while A.fistT >= 1 do
        A.fistT = A.fistT - 1
        local x = S.A.x + f * rand(0.6, CONFIG.BARRAGE_RANGE * 0.85)
        local y = S.A.y + rand(-0.75, 0.55)
        fx(S.fists, "fist", x, y, f > 0 and rand(-12, 12) or 180 + rand(-12, 12), 0.62, 0.47, rand(0.1, 0.18), f * 3, 0)
    end
    -- the caught victim: held up and pounded; anyone else in front is hit every few punches
    if A.R and not (A.hold and isValid(A.hold)) then A.R = nil end
    if A.R then holdVictim(A) end
    if S.t >= A.hitT then
        A.hitT = S.t + CONFIG.BARRAGE_HIT_EVERY
        if A.R then poundVictim(A) end
        A.areaN = A.areaN + 1
        if not A.R or A.areaN % 3 == 0 then
            local hw = CONFIG.BARRAGE_RANGE * 0.5
            local cx = S.A.x + f * (0.35 + hw)
            local H, n = partsIn(cx, S.A.y - 0.2, hw, CONFIG.BARRAGE_HEIGHT * 0.5, 12)
            local done = {}
            if A.R then done[A.R.rid] = true end
            for i = 1, n do
                local h = H[math.random(i, n)]          -- a random part in reach, so hits spread over the body
                if not done[h.R.rid] then
                    local hp = call(h.p, "getHealth")
                    if fin(hp) and hp <= 0 then
                        for j = 1, n do                -- that part is spent: take one of the same body that is not
                            local q = H[j]
                            local qh = (q.R == h.R) and call(q.p, "getHealth")
                            if fin(qh) and qh > 0 then h = q; break end
                        end
                    end
                    done[h.R.rid] = true
                    hurt(h.p, CONFIG.BARRAGE_DAMAGE)
                    pushBody(h.R, f * CONFIG.BARRAGE_PUSH * 0.25, 0.6)
                    push(h.p, f * CONFIG.BARRAGE_PUSH, 0.8)
                    sparkAt(h.x, h.y, 0.45)
                    if math.random() < 0.35 then bleed(h.x, h.y, 1, f) end
                end
            end
        end
        -- every punch has its own sound, in pairs: strong, light, strong, light (hard hits play their own crunch)
        A.beat = (A.beat or 0) + 1
        if not (A.R and A.punchN and A.punchN % CONFIG.HEAVY_EVERY == 0) then
            if CONFIG.CUES_ON then playCues((A.beat % 2 == 1) and CONFIG.CUE_PUNCH or CONFIG.CUE_PUNCH2)
            end
        end
    end
    if age >= CONFIG.BARRAGE_TIME then
        if A.R then finishVictim(A) end
        S.act = nil; S.cd.barrage = S.t + CONFIG.BARRAGE_COOLDOWN
    end
end

---------------------------------------------------------------------
-- 11. HEAVY PUNCH: wind up, lunge, one huge blow that launches the target
---------------------------------------------------------------------
local function startPunch()
    if S.act then return busy("busy") end
    if S.t < S.cd.punch then return busy("cooling down") end
    S.act = { kind = "punch", t0 = S.t, front = true, hit = false }
    playCues(CONFIG.CUE_HEAVY_WIND)
    S.why = "heavy punch"
    return true
end
local function stepPunch(A)
    local age = S.t - A.t0
    local P, f = S.P.pose, S.face
    local W, K = CONFIG.HEAVY_WIND, CONFIG.HEAVY_STRIKE
    if age < W then
        local k = age / W
        armSet(P.armF, 20 - 70 * k, 60 + 70 * k)        -- the fist drawn back past the hip
        armSet(P.armB, 40 + 30 * k, 90)
        P.lean = 8 * k
        A.lunge = -0.35 * k
    elseif age < W + K then
        local k = (age - W) / K
        armSet(P.armF, -50 + 145 * k, 130 * (1 - k))
        P.lean = 8 - 22 * k
        A.lunge = -0.35 + 1.25 * k
        if not A.hit and k > 0.6 then
            A.hit = true
            local fx0, fy0 = fistPos(S.P, true)
            local H, n = partsIn(fx0 + f * 0.5, fy0, CONFIG.HEAVY_RANGE * 0.5, 1.2, 4)
            sparkAt(fx0 + f * 0.3, fy0, 1.5)
            ringAt(fx0 + f * 0.3, fy0, 0.35, 2.6)
            dustAt(fx0, fy0 - 0.4, 3)
            playCues(CONFIG.CUE_HEAVY_HIT); shake(CONFIG.SHAKE_FINISH * 0.6)
            if n > 0 then
                local h = H[1]
                hurt(h.p, CONFIG.HEAVY_DAMAGE)
                for i = 1, min(seqLen(h.R.parts), CONFIG.MAX_PARTS) do
                    local q = h.R.parts[i]
                    if q ~= h.p then hurt(q, CONFIG.HEAVY_SPLASH) end
                end
                pushBody(h.R, f * CONFIG.HEAVY_LAUNCH[1], CONFIG.HEAVY_LAUNCH[2])
                bleed(h.x, h.y, 6, f)
                kanjiAt(h.x, h.y, 2.2, f)
                S.why = "heavy punch HIT " .. tostring(call(h.p, "getName") or "?")
            else
                S.why = "heavy punch hit nothing"
            end
            log("[Stand] " .. S.why)
        end
    elseif age < W + K + 0.45 then
        armSet(P.armF, 95, 0); P.lean = -14; A.lunge = 0.9
    else
        S.act = nil; S.cd.punch = S.t + CONFIG.HEAVY_COOLDOWN
    end
end

---------------------------------------------------------------------
-- 12. ATTACK: a jab combo, one arm then the other; every third combo ends in the heavy punch
---------------------------------------------------------------------
local function startJab()
    if S.act then return false end
    S.combo = (S.combo or 0) + 1
    S.act = { kind = "jab", t0 = S.t, front = (S.combo % 2 == 1), hit = false }
    return true
end
local function stepJab(A)
    local P, f = S.P, S.face
    local k = (S.t - A.t0) / CONFIG.JAB_TIME
    local e = sin(pi * clamp(k, 0, 1))
    local arm, other = A.front and P.pose.armF or P.pose.armB, A.front and P.pose.armB or P.pose.armF
    armSet(arm, 30 + 62 * e, 110 * (1 - e))
    armSet(other, 55, 125)
    P.pose.legF[1], P.pose.legF[2], P.pose.legB[1], P.pose.legB[2] = 24, -34, -10, -22
    P.pose.lean = -9 - 4 * e
    A.lunge = 0.18 * e
    if not A.hit and k >= 0.45 then
        A.hit = true
        local fx0, fy0 = fistPos(P, A.front)
        local H, n = partsIn(fx0 + f * 0.25, fy0, CONFIG.JAB_REACH * 0.5, 0.95, 3)
        if n > 0 then
            local h = H[1]
            hurt(h.p, CONFIG.JAB_DAMAGE)
            push(h.p, f * CONFIG.JAB_PUSH * 2, 1.5)
            pushBody(h.R, f * CONFIG.JAB_PUSH * 0.4, 0.4)
            strikeAt(h.x - f * CONFIG.STRIKE_FROM, h.y, f * CONFIG.STRIKE_SPEED * 0.8, 0)
            sparkAt(h.x - f * 0.1, h.y, rand(0.5, 0.8))
            kanjiAt(h.x, h.y, 0.9, f)
            if math.random() < 0.5 then bleed(h.x, h.y, 1, f) end
            playCues(A.front and CONFIG.CUE_PUNCH or CONFIG.CUE_PUNCH2)
            S.comboN = (S.comboN or 0) + 1
        else
            playCues({ "whoosh" })
        end
    end
    if k >= 1 then S.act = nil end
end
local function startCombo()
    if (S.queue or 0) > 0 then return busy("already punching") end
    if S.act then return busy("busy") end
    S.queue = CONFIG.COMBO_LEN
    S.combos = (S.combos or 0) + 1
    S.queueHeavy = (S.combos % 3 == 0) and S.t >= S.cd.punch
    S.cd.attack = S.t + CONFIG.JAB_TIME * CONFIG.COMBO_LEN + CONFIG.COMBO_PAUSE
    S.why = "attack: jab combo" .. (S.queueHeavy and " + heavy punch" or "")
    return true
end
-- starts the next jab of the combo once the last move is over
local function comboStep()
    if S.act then return end
    if (S.queue or 0) > 0 then
        S.queue = S.queue - 1
        startJab()
    elseif S.queueHeavy then
        S.queueHeavy = false
        startPunch()
    end
end

---------------------------------------------------------------------
-- 13. DIMENSION HOP: it sinks into a rift and steps out of another one somewhere else
---------------------------------------------------------------------
local function startHop(mode)
    if S.act and S.act.kind == "hop" then return busy("already between worlds") end
    if S.act and mode ~= "escape" then return busy("busy") end
    if S.t < S.cd.hop then return busy("cooling down") end
    local W = S.walker
    if not (W and fin(S.A.x)) then return busy("no body yet") end
    S.act, S.queue, S.queueHeavy = nil, 0, false
    local f = S.face
    local L = S.life
    local dx, dy, R, swap
    if mode ~= "escape" and S.echo and S.echo.P and fin(S.echo.P.A.x) and S.echo.state == "fight" then
        -- with its copy out: the two of them swap places through the rifts
        swap = S.echo
        dx, dy = swap.P.A.x, W.y + (swap.P.A.y - S.A.y)
    elseif mode ~= "escape" and L.near and L.nearD and L.nearD <= CONFIG.HOP_RANGE and L.near.x then
        R = L.near
        local side = (R.x >= S.A.x) and 1 or -1
        dx, dy = R.x + side * CONFIG.HOP_BEHIND, R.y + 0.4
    elseif mode == "escape" then
        local away = S.threat and ((S.threat.x >= S.A.x) and -1 or 1) or -f
        dx, dy = S.A.x + away * CONFIG.HOP_DIST * 0.6, W.y + 0.3
    else
        dx, dy = S.A.x + f * CONFIG.HOP_DIST, W.y + 0.3
    end
    S.act = { kind = "hop", t0 = S.t, dx = dx, dy = dy, ox = S.A.x, oy = S.A.y, phase = 0, R = R, swap = swap, mode = mode }
    riftAt(S.A.x + f * 0.05, S.A.y - 0.15, CONFIG.HOP_OPEN + 0.4, 2.5)
    motesAt(S.A.x, S.A.y - 0.2, 6, CONFIG.PURPLE, 0.9, 0.8)
    playCues(CONFIG.CUE_HOP_OUT)
    S.why = "dimension hop" .. (swap and " (swapping with its copy)" or R and " behind its target" or mode == "escape" and " away from danger" or "")
    return true
end
local function stepHop(A)
    local P, W = S.P, S.walker
    local age = S.t - A.t0
    local O, G, E = CONFIG.HOP_OPEN, CONFIG.HOP_GONE, CONFIG.HOP_EMERGE
    local Pu = CONFIG.PURPLE
    if A.phase == 0 then
        local k = clamp(age / O, 0, 1)
        animCrouch(P, k)
        P.alpha = CONFIG.STAND_ALPHA * (1 - k)
        P.jitter = 0.05 * k
        P.tint = { 1 + (Pu[1] - 1) * k, 1 + (Pu[2] - 1) * k, 1 + (Pu[3] - 1) * k }
        if S.frame % 3 == 0 then motesAt(S.A.x, S.A.y - 0.2, 1, Pu, 0.7, 0.6) end
        if age >= O then
            A.phase = 1
            P.hidden = true
            flashAt(A.ox, A.oy - 0.1, 1.2, CONFIG.PINK)
            if W and isValid(W.e) then walkerPlace(W.e, A.dx, A.dy); W.x, W.y, W.vx, W.vy = A.dx, A.dy, 0, 0 end
            S.A.x = nil
            if S.user then S.followAt = { x = A.dx, y = A.dy + 0.95, t = S.t + G + E + CONFIG.HOP_HOLD } end
            riftAt(A.dx, A.dy - 0.05, G + E + 0.35, 2.5)
            if A.swap then
                local EP = A.swap.P
                EP.A.x, EP.A.y = A.ox, A.oy
                riftAt(A.ox, A.oy - 0.1, 0.7, 2.5)
                flashAt(A.ox, A.oy, 1.0, CONFIG.PINK)
            end
            S.hops = S.hops + 1
        end
    elseif A.phase == 1 then
        if age >= O + G then
            A.phase = 2
            P.hidden = false
            if A.R and A.R.x and fin(S.A.x) then S.face = (A.R.x >= S.A.x) and 1 or -1 end
            local x, y = S.A.x or A.dx, S.A.y or A.dy
            flashAt(x, y, 1.4, CONFIG.PINK)
            ringAt(x, y - 0.2, 0.35, 2.4, Pu)
            motesAt(x, y - 0.2, 8, CONFIG.PINK, 0.6, 2.2)
            playCues(CONFIG.CUE_HOP_IN)
        end
    else
        local k = clamp((age - O - G) / E, 0, 1)
        animIdle(P, S.t)
        P.alpha = CONFIG.STAND_ALPHA * k
        P.jitter = 0.05 * (1 - k)
        P.tint = { Pu[1] + (1 - Pu[1]) * k, Pu[2] + (1 - Pu[2]) * k, Pu[3] + (1 - Pu[3]) * k }
        if age >= O + G + E then
            S.act = nil
            S.cd.hop = S.t + CONFIG.HOP_COOLDOWN
            log("[Stand] came out of the rift at x " .. string.format("%.1f", S.A.x or A.dx))
        end
    end
end

---------------------------------------------------------------------
-- 14. PARALLEL COPY: a copy of the stand from another world fights beside it, or the same object
--     from another world is thrown at the original and both crumble away when they touch
---------------------------------------------------------------------
local function destroyEnt(e)
    if not e or S.own[e._id] or isDeviceId(e._id) then return false end
    BUD.n = BUD.n + 1
    if e.delete and pcall(e.delete, e) then return true end
    if spawn and spawn.destroy and pcall(spawn.destroy, e._id) then return true end
    return false
end
local function summonEcho(R)
    local EP = S.EP
    if not EP then return busy("its copy has no sprites") end
    local side = (R.x >= S.A.x) and 1 or -1            -- it comes out on the far side: the target is caught between
    EP.A.x = R.x + side * 1.6
    EP.A.y = (abs(R.y - S.A.y) < 1.5) and S.A.y or R.y
    EP.face = -side
    EP.hidden, EP.alpha, EP.tint, EP.jitter = false, 0, CONFIG.ECHO_TINT, 0.02
    EP.pose = newPose()
    S.echo = { P = EP, R = R, t0 = S.t, endT = S.t + CONFIG.ECHO_TIME, hitT = S.t + 0.6, state = "in", punchT = -9, arm = false }
    riftAt(EP.A.x, EP.A.y - 0.15, 0.9, 2.5)
    motesAt(EP.A.x, EP.A.y - 0.2, 8, CONFIG.PINK, 0.8, 1.5)
    playCues(CONFIG.CUE_COPY)
    S.cd.copy = S.t + CONFIG.COPY_COOLDOWN
    S.why = "parallel copy: a copy of the stand came from another world"
    return true
end
local function echoGo()
    local E = S.echo
    if not E or E.state == "out" then return end
    E.state, E.outT = "out", S.t
    riftAt(E.P.A.x, E.P.A.y - 0.15, 0.8, 2.5)
    playCues({ "riftClose" })
end
local function echoStep()
    local E = S.echo
    if not E then return end
    local P = E.P
    local age = S.t - E.t0
    -- its target: the same one while it lives, else the nearest
    local R = E.R
    if not R or R.dead or not S.life.roots[R.rid] then
        R = S.life.near
        if R and R.d and R.d > CONFIG.COPY_RANGE + 4 then R = nil end
        E.R = R
    end
    if (not R or S.t >= E.endT) and E.state ~= "out" then echoGo() end
    if E.state == "out" then
        local k = (S.t - E.outT) / 0.45
        P.alpha = CONFIG.ECHO_ALPHA * max(0, 1 - k)
        animCrouch(P, min(1, k))
        posePuppet(P)
        if k >= 1 then puppetHide(P); P.hidden = true; S.echo = nil end
        return
    end
    if E.state == "in" and age >= 0.4 then E.state = "fight" end
    P.alpha = CONFIG.ECHO_ALPHA * min(1, age / 0.4) * (0.85 + 0.15 * sin(S.t * 17))
    P.tint = CONFIG.ECHO_TINT
    local moving = 0
    if R and R.x then
        local side = (P.A.x >= R.x) and 1 or -1
        local want = R.x + side * CONFIG.ATTACK_DIST
        local d = want - P.A.x
        local step = CONFIG.ECHO_SPEED * S.dt
        if abs(d) > 0.08 then
            P.A.x = P.A.x + clamp(d, -step, step)
            moving = clamp(d / S.dt, -CONFIG.ECHO_SPEED, CONFIG.ECHO_SPEED)
        end
        local wy = (abs(R.y - S.A.y) < 1.5 and fin(S.A.y)) and S.A.y or R.y
        P.A.y = P.A.y + (wy - P.A.y) * perTick(0.2, S.dt)
        P.face = (R.x >= P.A.x) and 1 or -1
        lookAt(P, R.x, R.y)
    end
    -- punching: one arm then the other
    local pk = (S.t - E.punchT) / 0.22
    if pk < 1 then
        local e = sin(pi * pk)
        local arm = E.arm and P.pose.armF or P.pose.armB
        armSet(arm, 30 + 62 * e, 110 * (1 - e))
        P.pose.lean = -10
    elseif abs(moving) > 0.3 then
        animWalk(P, moving)
    else
        animIdle(P, S.t + 1.3)
    end
    if E.state == "fight" and R and R.x and abs(moving) < 0.3 and S.t >= E.hitT then
        E.hitT = S.t + CONFIG.ECHO_EVERY
        E.punchT, E.arm = S.t, not E.arm
        local fx0, fy0 = fistPos(P, E.arm)
        local H, n = partsIn(fx0 + P.face * 0.3, fy0, 0.75, 0.95, 3)
        -- prefer a part that still has health left
        local h
        for i = 1, n do
            local hh = call(H[i].p, "getHealth")
            if not fin(hh) or hh > 0 then h = H[i]; break end
        end
        if h then
            hurt(h.p, CONFIG.ECHO_DAMAGE)
            push(h.p, P.face * CONFIG.ECHO_PUSH * 2, 1.2)
            pushBody(h.R, P.face * CONFIG.ECHO_PUSH * 0.4, 0.3)
            flashAt(h.x, h.y, 0.6, CONFIG.PINK)
            kanjiAt(h.x, h.y, 0.8, P.face)
            if math.random() < 0.4 then bleed(h.x, h.y, 1, P.face) end
            playCues(CONFIG.CUE_PUNCH2)
            S.echoHits = S.echoHits + 1
        end
    end
    posePuppet(P)
end
-- can this object be copied (never anything alive, a device, the floor or something huge)?
local function copyable(id)
    if S.own[id] or isDeviceId(id) then return nil end
    local rid = rootIdOf(id) or id
    if S.own[rid] or S.life.roots[rid] or isDeviceId(rid) then return nil end
    local e = ent(rid)
    if not (e and isValid(e)) then return nil end
    if containsAny(lowName(e), CONFIG.NEVER_COPY) then return nil end
    local w, h = call(e, "getSize")
    if not (fin(w) and fin(h)) or w > CONFIG.OBJ_MAX_SIZE or h > CONFIG.OBJ_MAX_SIZE then return nil end
    local _, parts = collectParts(e, CONFIG.OBJ_MAX_PARTS + 1)
    if seqLen(parts) > CONFIG.OBJ_MAX_PARTS then return nil end
    for i = 1, seqLen(parts) do
        local hp = call(parts[i], "getHealth")
        if S.life.roots[parts[i]._id] then return nil end
    end
    return e
end
local function startCopy()
    if S.act then return busy("busy") end
    if S.t < S.cd.copy then return busy("cooling down") end
    local L = S.life
    if L.near and L.nearD and L.nearD <= CONFIG.COPY_RANGE and not S.echo then return summonEcho(L.near) end
    -- the nearest object it can copy
    local a = trigArray("inside")
    local best, bestD, seen = nil, nil, {}
    if a then
        for i = 1, min(seqLen(a), 80) do
            local id = idOf(a[i])
            if id and not seen[id] and not S.own[id] then
                seen[id] = true
                local e = ent(id)
                local x, y = getPos(e)
                if x then
                    local d = sqrt((x - S.A.x) ^ 2 + (y - S.A.y) ^ 2)
                    if d <= CONFIG.COPY_RANGE and (not bestD or d < bestD) then
                        local o = copyable(id)
                        if o then best, bestD = o, d end
                    end
                end
            end
        end
    end
    if not best then return busy(S.echo and "its copy is already out, and there is no object to copy" or "nothing to copy nearby") end
    if not spawn then return busy("the game cannot copy things") end
    local f = S.face
    local x, y = S.A.x + f * 0.5, S.A.y + 1.3
    local ok, req = false, nil
    if spawn.clone then ok, req = pcall(spawn.clone, best._id, x, y) end
    if (not ok or req == nil) and spawn.cloneTemp then ok, req = pcall(spawn.cloneTemp, best._id, x, y) end
    if not ok or req == nil then return busy("the game would not copy " .. tostring(lowName(best))) end
    S.copyReq[tostring(req)] = { orig = best, t = S.t }
    S.act = { kind = "copy", t0 = S.t, orig = best, x = x, y = y }
    riftAt(x, y, 0.9, 1.2)
    motesAt(x, y, 6, CONFIG.PURPLE, 0.5, 1.0)
    playCues(CONFIG.CUE_COPY)
    S.cd.copy = S.t + CONFIG.COPY_COOLDOWN
    S.why = "parallel copy of " .. tostring(lowName(best))
    return true
end
-- the copy arrived from the game: tinted violet; the stand throws it at the original
local function copyArrived(req, e)
    local q = S.copyReq[tostring(req)]
    if not q then return false end
    S.copyReq[tostring(req)] = nil
    if not (e and isValid(e)) then return true end
    local C = CONFIG.OBJ_TINT
    setColor(e, C[1], C[2], C[3], C[4])
    local c = { e = e, orig = q.orig, t0 = S.t, thrown = false }
    S.copies[seqLen(S.copies) + 1] = c
    if S.act and S.act.kind == "copy" then S.act.copy = c end
    log("[Stand] the copy arrived from the other world")
    return true
end
local function stepCopy(A)
    local P, f = S.P, S.face
    local age = S.t - A.t0
    if not A.thrown then
        armSet(P.pose.armF, 160, 30); armSet(P.pose.armB, 40, 90); P.pose.lean = 10
        local c = A.copy
        if c and isValid(c.e) and age > 0.3 then
            local ox, oy = getPos(c.orig)
            local cx, cy = getPos(c.e)
            if ox and cx then
                local dx, dy = ox - cx, oy - cy
                local d = max(0.1, sqrt(dx * dx + dy * dy))
                local t = d / CONFIG.OBJ_SPEED
                setVel(c.e, dx / t, dy / t + 4.9 * t)            -- aimed so it falls onto the original
                c.thrown, A.thrown, A.throwT = true, true, S.t
                playCues({ "whoosh" })
            end
        elseif age > 1.6 then
            S.act = nil; log("[Stand] parallel copy: the game did not send the copy")
        end
    else
        local k = clamp((S.t - A.throwT) / 0.25, 0, 1)
        armSet(P.pose.armF, 160 - 90 * k, 30 + 20 * k); P.pose.lean = 10 - 20 * k
        if k >= 1 then S.act = nil end
    end
end
-- two of the same thing from different worlds: when they touch, both crumble away
local function crumble(e, col)
    local x, y = getPos(e)
    if x then
        shardsAt(x, y, 7, col, 1.2)
        motesAt(x, y, 4, CONFIG.PURPLE, 0.5, 1.5)
        ringAt(x, y, 0.3, 1.6, CONFIG.PINK)
    end
    destroyEnt(e)
end
local function copiesStep()
    local i = 1
    while i <= seqLen(S.copies) do
        local c = S.copies[i]
        local done = false
        if not isValid(c.e) then done = true
        elseif not isValid(c.orig) then crumble(c.e, CONFIG.PURPLE); done = true
        else
            local cx, cy = getPos(c.e)
            local ox, oy = getPos(c.orig)
            if cx and ox then
                if S.frame % 4 == 0 then orbAt(cx + rand(-0.2, 0.2), cy + rand(-0.2, 0.2), 0.14, 0.4, CONFIG.PURPLE) end
                local d = sqrt((cx - ox) ^ 2 + (cy - oy) ^ 2)
                if c.thrown and d < CONFIG.CRUMBLE_DIST then
                    crumble(c.e, CONFIG.PURPLE)
                    crumble(c.orig, { 0.9, 0.85, 1.0 })
                    playCues(CONFIG.CUE_CRUMBLE)
                    shake(CONFIG.SHAKE_HIT)
                    S.crumbled = S.crumbled + 1
                    log("[Stand] the two touched: both crumbled away")
                    done = true
                end
            end
            if not done and S.t - c.t0 > CONFIG.OBJ_TIMEOUT then
                crumble(c.e, CONFIG.PURPLE); done = true
                log("[Stand] the copy missed and crumbled on its own")
            end
        end
        if done then removeAt(S.copies, i) else i = i + 1 end
    end
end

---------------------------------------------------------------------
-- 15. PHASE GUARD: it slips half out of this world; whatever comes close is thrown back
---------------------------------------------------------------------
local function startGuard()
    if S.guard then return busy("already guarding") end
    if S.t < S.cd.guard then return busy("cooling down") end
    S.guard = { t0 = S.t, endT = S.t + CONFIG.GUARD_TIME, ringT = 0, sndT = 0 }
    playCues(CONFIG.CUE_GUARD)
    ringAt(S.A.x, S.A.y - 0.2, 0.4, CONFIG.GUARD_RADIUS * 2, CONFIG.PURPLE)
    S.why = "phase guard"
    return true
end
local function guardStep()
    local G = S.guard
    if not G then return end
    if S.t >= G.endT then
        S.guard = nil
        S.cd.guard = S.t + CONFIG.GUARD_COOLDOWN
        flashAt(S.A.x, S.A.y, 1.0, CONFIG.PURPLE)
        return
    end
    if S.frame % 3 == 0 then
        local n = repel(S.A.x, S.A.y - 0.2, CONFIG.GUARD_RADIUS, CONFIG.GUARD_PUSH)
        if n > 0 and S.t >= G.sndT then
            G.sndT = S.t + 0.25
            flashAt(S.A.x + S.face * 0.4, S.A.y, 0.9, CONFIG.PINK)
            playCues(CONFIG.CUE_REPEL)
        end
        motesAt(S.A.x, S.A.y - 0.2, 1, CONFIG.PURPLE, 0.9, 0.5)
    end
    if S.t >= G.ringT then
        G.ringT = S.t + 0.45
        ringAt(S.A.x, S.A.y - 0.2, 0.45, CONFIG.GUARD_RADIUS * 2, CONFIG.PURPLE)
    end
end

---------------------------------------------------------------------
-- 16. GOLDEN VEIL: a golden barrier; harm bounces off, enemies inside burn, punches hit twice as hard
---------------------------------------------------------------------
local function endVeil()
    local V = S.veil
    if not V then return end
    for i = 1, seqLen(V.orbs) do give(V.orbs[i]) end
    S.veil = nil
    S.cd.veil = S.t + CONFIG.VEIL_COOLDOWN
    if fin(S.A.x) then flashAt(S.A.x, S.A.y, 1.6, CONFIG.GOLD) end
    playCues(CONFIG.CUE_VEIL_END)
    log("[Stand] golden veil ended")
end
local function startVeil()
    if S.veil then endVeil(); return true end
    if S.t < S.cd.veil then return busy("cooling down") end
    local V = { t0 = S.t, endT = S.t + CONFIG.VEIL_TIME, orbs = {}, ringT = 0, burnT = 0 }
    for _ = 1, CONFIG.VEIL_ORBS do
        local c = take("orb")
        if c then V.orbs[seqLen(V.orbs) + 1] = c end
    end
    S.veil = V
    playCues(CONFIG.CUE_VEIL)
    flashAt(S.A.x, S.A.y, 2.0, CONFIG.GOLD)
    ringAt(S.A.x, S.A.y - 0.2, 0.6, CONFIG.VEIL_RADIUS * 2.4, CONFIG.GOLD)
    shake(CONFIG.SHAKE_HIT)
    S.why = "golden veil"
    return true
end
local function veilStep()
    local V = S.veil
    if not V then return end
    if S.t >= V.endT or not fin(S.A.x) then endVeil(); return end
    local Rr, G = CONFIG.VEIL_RADIUS, CONFIG.GOLD
    local cx, cy = S.A.x, S.A.y - 0.2
    -- golden lights circling the barrier
    local n = seqLen(V.orbs)
    for i = 1, n do
        local c = V.orbs[i]
        local a = S.t * 1.6 + i * 2 * pi / n
        local r = Rr * (0.82 + 0.1 * sin(S.t * 3 + i))
        local s0 = 0.26 + 0.08 * sin(S.t * 5 + i * 1.7)
        local px = CONFIG.TEX_PX.orb
        sprScale(c, s0 / (px[1] * TEXEL), s0 / (px[2] * TEXEL))
        sprMove(c, cx + cos(a) * r, cy + sin(a) * r * 0.85, 0)
        sprColor(c, G[1], G[2], G[3], 0.85)
        sprShow(c)
    end
    if S.t >= V.ringT then
        V.ringT = S.t + 0.5
        ringAt(cx, cy, 1.0, Rr * 2, G)
    end
    if S.frame % 3 == 0 then
        local a = rand(0, 2 * pi)
        orbAt(cx + cos(a) * Rr * rand(0.3, 0.9), cy + sin(a) * Rr * rand(0.3, 0.9), rand(0.08, 0.16), 0.6, G, 0, 0.8)
        -- harm bounces off: objects, and anything alive that rushes in
        for i = 1, seqLen(S.near) do
            local q = S.near[i]
            if q.d < Rr and isValid(q.e) then
                local dx, dy = q.x - cx, q.y - cy
                local d = max(0.05, sqrt(dx * dx + dy * dy))
                local close = -(q.vx * dx + q.vy * dy) / d
                local alive = S.life.roots[rootIdOf(q.id) or q.id] ~= nil
                if d < Rr and (not alive or close > 4) then
                    setVel(q.e, dx / d * CONFIG.VEIL_PUSH, dy / d * CONFIG.VEIL_PUSH * 0.6 + 2)
                    S.repelled = S.repelled + 1
                end
            end
        end
    end
    -- enemies inside the barrier burn
    if S.t >= V.burnT then
        V.burnT = S.t + 0.2
        for _, R in pairs(S.life.roots) do
            if R.x and not R.dead and R.d and R.d < Rr + 1 then
                local burnt = false
                for i = 1, min(seqLen(R.parts), CONFIG.MAX_PARTS) do
                    local p = R.parts[i]
                    local x, y = partPos(p)
                    if x and (x - cx) ^ 2 + (y - cy) ^ 2 < Rr * Rr then
                        hurt(p, CONFIG.VEIL_DAMAGE * 0.2 / CONFIG.VEIL_POWER)
                        if not burnt then burnt = true; flashAt(x, y, 0.5, G) end
                    end
                end
            end
        end
    end
end

---------------------------------------------------------------------
-- 17. THE BODY'S LOOK: normal, half out of the world (guard), golden (veil)
---------------------------------------------------------------------
local function lookStep()
    local P = S.P
    if not P then return end
    P.jitter = 0
    if S.veil then
        local T = CONFIG.VEIL_TINT
        local m = 0.08 * sin(S.t * 6)
        P.tint = { T[1] + m, T[2] + m, T[3] }
        P.alpha = CONFIG.STAND_ALPHA
    elseif S.guard then
        P.tint = { 0.75, 0.55, 1.1 }
        P.alpha = 0.3 + 0.25 * abs(sin(S.t * 23))
        P.jitter = 0.05
    else
        P.tint = { 1, 1, 1 }
        P.alpha = CONFIG.STAND_ALPHA
    end
end

---------------------------------------------------------------------
-- 18. FIGHTING BY ITSELF (AUTO): finds the nearest living thing, walks or hops to it, punches;
--     guards (or hops away) when something rushes at it; wanders and poses when there is nobody

---------------------------------------------------------------------
-- 18a. ITS USER: a melon the stand floats behind and fights for. The melon itself is never posed,
--      frozen or moved by the chip; the stand only reads where it is.
---------------------------------------------------------------------
local FL = {}
function FL.shared()
    if type(shared) ~= "table" then return {} end
    if type(shared.stand_users) ~= "table" then shared.stand_users = {} end
    return shared.stand_users
end
function FL.bind(e)
    if not (e and isValid(e)) then return false end
    local rootId, parts = collectParts(e, CONFIG.MAX_PARTS)
    if not rootId or seqLen(parts) == 0 then return false end
    local core = parts[1]
    for i = 1, seqLen(parts) do
        local nm = lowName(parts[i])
        if nm == "upperbody" then core = parts[i]; break end
        if nm == "middlebody" then core = parts[i] end
    end
    for i = 1, seqLen(parts) do S.own[parts[i]._id] = true end
    S.own[rootId] = true
    S.user = { rootId = rootId, parts = parts, core = core, face = 1 }
    S.userReq, S.engage, S.A.x = nil, nil, nil
    walkerFreeze(true)
    log("[Stand] its user is ready: " .. seqLen(parts) .. " parts")
    return true
end
function FL.ensure()
    if not CONFIG.FOLLOW_USER then return end
    local u = S.user
    if u and not isValid(u.core) then
        log("[Stand] its user is gone: it fights on its own now")
        S.user, S.engage, S.followAt, S.A.x = nil, nil, nil, nil
        S.userGaveUp = true
        if S.on then walkerFreeze(false) end
        return
    end
    if u then
        -- a heartbeat, so a chip the game restarts can take its user back
        if S.t >= (S.userBeatT or 0) then
            S.userBeatT = S.t + 1
            local T, k = FL.shared(), tostring(u.rootId)
            local q = T[k]
            if type(q) ~= "table" then q = {}; T[k] = q end
            q.beat, q.key = (q.beat or 0) + 1, S.key
        end
        return
    end
    if S.userGaveUp then return end
    -- after a restart: a user whose heartbeat has stopped belongs to this chip's old self
    local T = FL.shared()
    if not S.adoptSeen then
        S.adoptSeen, S.adoptT = {}, S.t + 3
        for k, q in pairs(T) do if type(q) == "table" then S.adoptSeen[k] = q.beat end end
    end
    if S.t < S.adoptT then return end
    if not S.adoptDone then
        S.adoptDone = true
        for k, q in pairs(T) do
            if type(q) == "table" and q.key ~= S.key and S.adoptSeen[k] ~= nil and S.adoptSeen[k] == q.beat then
                T[k] = nil
                local id = tonumber(k)
                if id and FL.bind(ent(id)) then log("[Stand] restarted: took back its user"); return end
            end
        end
    end
    if not (spawn and spawn.create) then S.userGaveUp = true; return end
    if S.userReq and S.t - S.userReqT < CONFIG.USER_SPAWN_RETRY then return end
    if (S.userTries or 0) >= CONFIG.USER_SPAWN_TRIES then
        S.userGaveUp = true
        log("[Stand] the game did not give it a user: it fights on its own")
        return
    end
    S.userTries = (S.userTries or 0) + 1
    local x, y = camPos()
    local ok, req = pcall(spawn.create, CONFIG.MELON_ALIAS, x + CONFIG.USER_SPAWN[1], y + CONFIG.USER_SPAWN[2])
    if ok then S.userReq, S.userReqT = tostring(req), S.t
    else log("[Stand] spawn.create failed: " .. tostring(req)) end
end
-- where it floats: behind its user, in front of the target it fights, or where a hop put it
function FL.place()
    local u = S.user
    local ux, uy = getPos(u.core)
    if not (fin(ux) and fin(uy)) then return end
    if u.lx and S.dt > 0 then
        local v = (ux - u.lx) / S.dt
        if abs(v) > 0.6 then u.face = (v > 0) and 1 or -1 end
    end
    u.lx, u.x, u.y = ux, ux, uy
    local tx, ty
    if S.followAt and S.t < S.followAt.t then
        tx, ty = S.followAt.x, S.followAt.y
    elseif S.engage then
        tx, ty = S.engage.x, S.engage.y
    else
        S.followAt = nil
        tx = ux - u.face * CONFIG.FOLLOW_OFFSET[1]
        ty = uy + CONFIG.FOLLOW_OFFSET[2] + CONFIG.FLOAT_BOB * sin(S.t * 2.1)
        if not S.act then S.face = u.face end
    end
    if not fin(S.A.x) or abs(tx - S.A.x) > 25 or abs(ty - S.A.y) > 25 then S.A.x, S.A.y = tx, ty end
    local k = perTick(CONFIG.FOLLOW_SPEED, S.dt)
    S.A.x = S.A.x + (tx - S.A.x) * k
    S.A.y = S.A.y + (ty - S.A.y) * k
    S.P.A.x, S.P.A.y, S.P.face = S.A.x, S.A.y, S.face
end
-- fighting for its user: it goes out to whatever comes close to the user and beats it down
function FL.ai()
    local u = S.user
    if not (u and fin(u.x)) then return end
    local manual = S.t - S.joyT < CONFIG.JOY_HOLD
    if S.threat and not S.guard and not S.veil and not (S.act and S.act.kind == "hop") and S.t >= S.cd.guard then
        startGuard(); log("[Stand] something rushed at it: phase guard")
    end
    local function leash(x) return clamp(x, u.x - CONFIG.LEASH, u.x + CONFIG.LEASH) end
    if manual then
        -- the stick sends the stand out from its user
        local jx = S.joyX or 0
        if abs(jx) > 0.2 then
            S.face = (jx > 0) and 1 or -1
            S.engage = { x = leash(S.A.x + jx * 1.5), y = u.y + 0.4 }
        end
        return
    end
    if not S.auto or S.act or (S.queue or 0) > 0 then return end
    -- the nearest living thing to its user
    local best, bd
    for _, R in pairs(S.life.roots) do
        if R.x and not R.dead then
            local d = sqrt((R.x - u.x) ^ 2 + (R.y - u.y) ^ 2)
            if d <= CONFIG.FOLLOW_ENGAGE and (not bd or d < bd) then best, bd = R, d end
        end
    end
    if best then
        S.lastTarget = best
        local side = (best.x >= u.x) and 1 or -1
        S.face = side
        S.engage = { x = leash(best.x - side * CONFIG.ATTACK_DIST * 0.9), y = best.y + 0.25 }
        local reach = abs(best.x - S.A.x) <= CONFIG.ATTACK_DIST + 0.45 and abs(best.y - S.A.y) < 1.6
        if reach and S.t >= S.cd.attack then
            if (S.life.close or 0) >= 3 and not S.veil and S.t >= S.cd.veil then
                startVeil(); log("[Stand] surrounded: golden veil"); return
            end
            local L = S.life
            local canCatch = L.near == best and L.nearD and L.nearD <= CONFIG.BARRAGE_CATCH
            if S.t >= S.cd.barrage and canCatch then startBarrage() else startCombo() end
            log("[Stand] " .. S.why)
        end
        return
    end
    S.engage = nil
    if S.lastTarget then
        S.lastTarget = nil
        S.poseT, S.poseN = S.t + CONFIG.POSE_TIME, math.random(1, 2)
        log("[Stand] its target is down")
    end
end
-- floating: legs hang loose, arms folded, it leans into where it is going
local function animFloat(P, t)
    local b = sin(t * 2.1)
    local P2 = P.pose
    armSet(P2.armF, 18 + 6 * b, 70); armSet(P2.armB, 10 + 4 * b, 60)
    legSet(P2.legF, 14 + 3 * b, -38); legSet(P2.legB, 4 + 3 * b, -30)
    local tx = (S.engage and S.engage.x) or S.A.x
    if fin(tx) and fin(S.A.x) then P2.lean = -4 + clamp((tx - S.A.x) * S.face * 6, -4, 10) else P2.lean = -4 end
end

---------------------------------------------------------------------
local function aiStep()
    S.move = 0
    if S.on and S.user then FL.ai(); return end
    if not S.on or not fin(S.A.x) then return end
    local manual = S.t - S.joyT < CONFIG.JOY_HOLD
    -- it always defends itself
    if S.threat and not S.guard and not S.veil and not (S.act and S.act.kind == "hop") then
        if S.t >= S.cd.guard then
            startGuard(); log("[Stand] something rushed at it: phase guard")
        elseif S.auto and not manual and S.t >= S.cd.hop then
            startHop("escape"); log("[Stand] something rushed at it: hopped away")
        end
    end
    if manual then
        S.move = (S.joyX or 0) * CONFIG.RUN_SPEED
        if abs(S.move) > 0.2 then S.face = (S.move > 0) and 1 or -1 end
        return
    end
    if not S.auto or S.act or (S.queue or 0) > 0 then return end
    local L = S.life
    local R = L.near
    if R and L.nearD and L.nearD <= CONFIG.ENGAGE_RANGE and R.x then
        S.lastTarget = R
        S.wanderX = nil
        local dx, dy = R.x - S.A.x, R.y - S.A.y
        local adx, side = abs(dx), (dx >= 0) and 1 or -1
        S.face = side
        if adx > CONFIG.ATTACK_DIST + 0.15 then
            if S.t >= S.cd.hop and (adx > CONFIG.HOP_CHASE_DIST or abs(dy) > CONFIG.HOP_CHASE_HEIGHT) and L.nearD <= CONFIG.HOP_RANGE then
                startHop("chase"); log("[Stand] " .. S.why); return
            end
            S.move = side * ((adx > 4) and CONFIG.RUN_SPEED or CONFIG.WALK_SPEED)
            if not S.echo and S.t >= S.cd.copy and L.nearD <= CONFIG.COPY_RANGE and math.random() < 0.01 then
                if startCopy() then log("[Stand] " .. S.why) end
            end
        elseif S.t >= S.cd.attack then
            if (L.close or 0) >= 3 and not S.veil and S.t >= S.cd.veil then
                startVeil(); log("[Stand] surrounded: golden veil"); return
            end
            if S.t >= S.cd.barrage and (S.combos or 0) >= 2 and math.random() < 0.4 then startBarrage()
            elseif not S.echo and S.t >= S.cd.copy and math.random() < 0.25 then startCopy()
            else startCombo() end
            log("[Stand] " .. S.why)
        end
        return
    end
    -- nobody to fight: a pose after a win, a stroll now and then
    if S.lastTarget then
        S.lastTarget = nil
        S.poseT, S.poseN = S.t + CONFIG.POSE_TIME, math.random(1, 2)
        log("[Stand] its target is down")
    end
    if S.t < S.poseT then return end
    if CONFIG.WANDER then
        if not S.wanderX and S.t >= S.wanderT then S.wanderX, S.wander0 = S.A.x + rand(-3.5, 3.5), S.t end
        if S.wanderX then
            local d = S.wanderX - S.A.x
            if abs(d) < 0.25 or S.t - S.wander0 > 6 then
                S.wanderX, S.wanderT = nil, S.t + rand(4, 9)
            else
                S.move = ((d > 0) and 1 or -1) * CONFIG.WALK_SPEED * 0.55
                S.face = (d > 0) and 1 or -1
            end
        end
    end
    if S.move == 0 and S.t - S.lastMoveT > CONFIG.POSE_AFTER and S.t > S.poseT + 4 then
        S.poseT, S.poseN = S.t + CONFIG.POSE_TIME, math.random(1, 2)
    end
end
-- which animation plays when no move is being made
local function animStep()
    local P, W = S.P, S.walker
    if not (P and W) then return end
    local L = S.life
    if L.near and L.nearD and L.nearD < CONFIG.LOOK_RANGE and L.near.x then lookAt(P, L.near.x, L.near.y)
    else lookAt(P, nil, nil) end
    if S.act then return end
    if S.user then
        if S.guard then animGuard(P, S.t)
        elseif S.t < S.poseT then animPose(P, S.poseN)
        else animFloat(P, S.t) end
        return
    end
    local sp = W.vx or 0
    if abs(sp) > 0.35 then animWalk(P, sp); S.lastMoveT = S.t
    elseif S.guard then animGuard(P, S.t)
    elseif S.t < S.poseT then animPose(P, S.poseN)
    else animIdle(P, S.t) end
end

---------------------------------------------------------------------
-- 19. STAND (out / away) and RESET
---------------------------------------------------------------------
local function setOn(on)
    if on == S.on then return end
    S.on = on
    if on then
        if not S.user then walkerFreeze(false) end
        S.P.hidden = false
        if fin(S.A.x) then
            riftAt(S.A.x, S.A.y - 0.15, 0.9, 2.5)
            motesAt(S.A.x, S.A.y - 0.2, 8, CONFIG.PURPLE, 0.8, 1.2)
        end
        playCues(CONFIG.CUE_SUMMON)
        log("[Stand] the stand is out")
    else
        S.act, S.queue, S.queueHeavy = nil, 0, false
        if S.guard then S.guard = nil end
        endVeil()
        echoGo()
        if fin(S.A.x) then riftAt(S.A.x, S.A.y - 0.15, 0.7, 2.5) end
        S.P.hidden = true
        posePuppet(S.P)
        walkerFreeze(true)
        playCues({ "riftClose" })
        log("[Stand] the stand is away")
    end
end
local function resetAll()
    S.act, S.queue, S.queueHeavy, S.guard = nil, 0, false, nil
    endVeil()
    if S.echo then puppetHide(S.echo.P); S.echo.P.hidden = true; S.echo = nil end
    for i = 1, seqLen(S.copies) do destroyEnt(S.copies[i].e) end
    S.copies, S.copyReq = {}, {}
    for k in pairs(S.cd) do S.cd[k] = 0 end
    S.face, S.auto, S.poseT, S.wanderX, S.combos = 1, CONFIG.AUTO_START, 0, nil, 0
    if S.P then S.P.pose, S.P.hidden = newPose(), false end
    S.on = false
    setOn(true)
    local W = S.walker
    if W and isValid(W.e) then
        local cx, cy = camPos()
        walkerPlace(W.e, cx + CONFIG.SPAWN_OFFSET[1], cy + CONFIG.SPAWN_OFFSET[2])
        W.x, W.y, W.vx, W.vy = cx, cy + CONFIG.SPAWN_OFFSET[2], 0, 0
        S.A.x = nil
    end
    S.engage, S.followAt = nil, nil
    if S.user then walkerFreeze(true) end
    log("[Stand] reset")
end
