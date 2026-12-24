
---------------------------------------------------------------------
-- 10. BARRAGE: both arms punch in turn, fist after-images fill the air, everything in front is hit
---------------------------------------------------------------------
local function busy(why) S.why = why; return false end
local SYS = {}      -- the stand system (5_system.lua): state, link with its user, clashes with other stands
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
        local FS, FF = CONFIG.FIST_SIZE, CONFIG.FIST_FROM
        local x = S.A.x + f * (FS[1] * 0.5 + rand(FF[1], FF[2]))
        local y = S.A.y + CONFIG.FIST_HEIGHT + rand(-CONFIG.FIST_SPREAD, CONFIG.FIST_SPREAD * 0.7)
        local tilt = rand(-CONFIG.FIST_TILT, CONFIG.FIST_TILT)
        fx(S.fists, "fist", x, y, f > 0 and tilt or 180 - tilt, FS[1], FS[2], rand(0.08, 0.16), f * 3, 0)
    end
    -- the caught victim: held up and pounded; anyone else in front is hit every few punches
    if A.R and not (A.hold and isValid(A.hold)) then A.R = nil end
    if A.R then holdVictim(A) end
    if S.t >= A.hitT then
        A.hitT = S.t + CONFIG.BARRAGE_HIT_EVERY
        local cfx, cfy = fistPos(S.P, (A.beat or 0) % 2 == 0)
        local clash = SYS.strike and SYS.strike("barrage", cfx + f * 0.2, cfy, CONFIG.BARRAGE_DAMAGE)
        if clash then A.clashN = (A.clashN or 0) + 1 end
        if A.R and not clash then poundVictim(A) end
        A.areaN = A.areaN + 1
        if not clash and (not A.R or A.areaN % 3 == 0) then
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
        local lost = SYS.finish and SYS.finish(A)       -- a barrage clash: only the winner's last punch lands
        if A.R and not lost then finishVictim(A) end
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
            local clash = SYS.strike and SYS.strike("punch", fx0 + f * 0.5, fy0, CONFIG.HEAVY_DAMAGE)
            local H, n = partsIn(fx0 + f * 0.5, fy0, CONFIG.HEAVY_RANGE * 0.5, 1.2, 4)
            if clash then n = 0 end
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
                S.why = clash and "heavy punch clashed with another stand" or "heavy punch hit nothing"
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
        if SYS.strike and SYS.strike("jab", fx0 + f * 0.25, fy0, CONFIG.JAB_DAMAGE) then
            -- the blow met another stand's blow: no hit lands
        else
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
