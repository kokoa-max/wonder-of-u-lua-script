---------------------------------------------------------------------
-- 27. HIS HEALTH. A hit on one of his two hidden blocks takes some of it: he turns red for a moment, staggers and bleeds, and whoever did it gets an answer (25)
---------------------------------------------------------------------
do
    -- nothing gets through while he is not there at all or on his way into his golden form, and nothing stops the last cut any more
    local function safe()
        if S.down or S.hidden or S.rush or S.t < (S.safeT or -9) then return true end
        local A = S.act
        return A and (A.kind == "change" or (A.kind == "golden" and A.p ~= "call" and A.p ~= "flurry" and A.p ~= "coil" and A.p ~= "calm")) or false
    end
    -- a hit on block i; x = where it came from, when he knows
    function K.hurtSelf(dmg, i, x)
        if not fin(dmg) or safe() then return end
        dmg = min(dmg * CONFIG.DAMAGE_TAKEN, CONFIG.HIT_MOST)
        if dmg <= 0 then return end
        S.hp = max(0, S.hp - dmg)
        S.taken = S.taken + dmg
        S.hurtT, S.lastHurtT = S.t, S.t
        if dmg >= CONFIG.HURT_LEAST and S.hp > 0 then
            K.flinch(x)
            -- (his body stops; under constant fire he can take a step between two stops)
            if S.t - S.stopT > CONFIG.HURT_TIME + CONFIG.HURT_AGAIN then S.stopT = S.t end
        end
        -- blood, from somewhere on the part that was hit (many small hits in a row share it)
        local part = CONFIG.HITBOX[i] and CONFIG.HITBOX[i].k
        local g = part and S.G and S.G.seg[part]
        local big = clamp(dmg / 80, 0, 1)
        if g and S.t - (S.goreT or -9) > ((dmg >= 5) and 0.09 or 0.3) then
            S.goreT = S.t
            local k = rand(0.12, 0.88)
            local x1, y1 = lerp(g[1], g[3], k), lerp(g[2], g[4], k)
            -- (it flies out on the side the hit came from, away from him: so he himself can be seen)
            local d = S.face * S.painSide
            if S.painT == S.t and not S.act then x1 = x1 - d * 0.12 end
            K.gore(x1, y1, lerp(0.8, 1.25, big), (d > 0) and rand(-15, 45) or rand(135, 195))
            K.bleed(x1, y1, floor(lerp(1, 3, big) + 0.5), nil, 0.8 + big)
        end
        if S.t - (S.hurtSndT or -9) > 0.28 then S.hurtSndT = S.t; playCues(CONFIG.CUE_HURT) end
        if S.t - (S.hurtLogT or -9) > 0.8 or S.hp <= 0 then
            S.hurtLogT = S.t
            log(string.format("[Outis] hit: -%d, health %d of %d", floor(dmg + 0.5), floor(S.hp + 0.5), K.fullHealth()))
        end
        if S.hp <= 0 then if S.form ~= 2 and CONFIG.GOLDEN_FORM then K.startChange() else K.die() end elseif dmg >= CONFIG.COUNTER_LEAST then K.answer(x) end
    end
    function K.healthStep()
        if S.down then return end
        -- one block each time, in turn (each fifteen times a second): what has it lost?
        local i = S.frame % max(1, seqLen(CONFIG.HITBOX)) + 1
        if S.hb[i] and S.hbReady then
            if S.hitFrom == 0 then S.hitFrom = S.t + 1.5 end             -- (what happens as he appears is no hit)
            local B = S.hb[i]
            local dmg = K.readHit(i, B)
            if dmg > 0 then
                -- (a blow he felt himself just now counts once: as the bigger of the two)
                local k = (S.t - B.bT < 0.4) and min(dmg, B.bD) or 0
                B.bD = B.bD - k
                B.gT, B.gD = S.t, dmg - k
                if dmg - k >= 0.5 then K.hurtSelf(dmg - k, i) end
            end
        end
        if S.frame % 30 == 5 then K.sensorCare() end
        if CONFIG.REGEN > 0 and S.hp < K.fullHealth() and S.t - S.lastHurtT > 4 then S.hp = min(K.fullHealth(), S.hp + CONFIG.REGEN * S.dt) end
    end
end

---------------------------------------------------------------------
-- 28. AT 0 HEALTH in his golden form the fire goes out, he sways, falls on his back over his heels and lies still. The black liquid runs out of the golden handle (in his hand, or in his breast pocket) and spreads under him.
--     Any button, and he sinks into the ink and stands up out of it as if nothing had happened
---------------------------------------------------------------------
do
    local D = { a = 0, c = 1, s = 0, px = -10, dx = 0, dy = 0 }           -- how far he has fallen (see K.fallen)
    local Q = { q = 0, hit = nil, n = 0, drip = 0 }                       -- the clock of the fall, when he hit the ground, what has happened already
    local FLAT = -90
    local BACK = { { -10, 1 }, { -11, 62 }, { -13, 118 }, { -16, 152 }, { -14, 170 } }        -- the points of his back that can touch the ground
    -- a point of his body, wherever it is now
    local function at(x, y)
        if S.fell then x, y = K.fallen(x, y) end
        return K.W(x, max(y, 2))
    end
    local function fan(x, y, size, up, late) K.gore(x, y, size, (S.face > 0) and up or 180 - up, late) end
    function K.die()
        if S.down then return end
        local aged = S.gold and true or nil
        K.breakOff(); K.letAllGo(); K.setForm(1)                -- (whatever he was doing: it is over, the fire goes out, and the light comes back)
        S.aged = aged                                           -- (his face stays as it is until he comes back)
        K.lock(CONFIG.START_READY)                              -- (and the red skill has to be earned anew)
        S.down, S.downT, S.backT, S.fell = true, S.t, nil, false
        Q.q, Q.hit, Q.n, Q.drip = 0, nil, 0, 0
        D.a, D.c, D.s, D.dx, D.dy = 0, 1, 0, 0, 0
        S.wantVx = 0
        S.n.deaths = S.n.deaths + 1
        local x, y = K.W(6, 150)
        fan(x, y, 1.15, 20); K.bleed(x, y, 2, S.face, 1.0)
        K.hitStop(0.10); K.shake(0.10, 0.25)
        playCues(CONFIG.CUE_DOWN)
        log("[Outis] his health is at 0. Press any button to bring him back")
    end
    function K.revive(why)
        if not S.down or S.backT or not Q.hit or Q.q < Q.hit + CONFIG.REVIVE_AFTER then return end
        S.backT = S.t
        K.poolGone()
        playCues(CONFIG.CUE_BACK)
        log("[Outis] he is back (" .. why .. ")")
    end
    -- the pose, and how far he has fallen; called for each picture while he is down
    function K.downStep()
        if S.backT then
            local k = (S.t - S.backT) / 0.62
            if k < 0.42 then
                -- (what lies there sinks into the ink)
                S.body = clamp(1 - k / 0.36, 0, 1)
                T.quick = 0
                return
            end
            if S.fell then
                S.fell = nil
                S.out, S.reach, S.aged = false, 0, nil      -- (the handle is back in his pocket, and he is as he was at the start)
                local x, y = S.A.x, S.A.y
                K.whirl(0.20)
                K.flakesAt(x, y + 0.9, 2.0, 0.55)
                T.snap = true
            end
            T.quick = 9
            S.body = clamp((k - 0.42) / 0.40, 0.05, 1)
            if k >= 1 then
                S.down, S.backT, S.hidden, S.body = false, nil, false, 1
                S.hp, S.hurtT, S.safeT = CONFIG.HEALTH, -99, S.t + 1.0
                S.n.revives = S.n.revives + 1
                S.usedT = S.t
            end
            return
        end
        local dt = S.dt
        local F1, F2 = max(0.01, CONFIG.FALL[1]), max(0.05, CONFIG.FALL[2])
        local q = Q.q + dt
        if S.air and q > F1 + 0.5 * F2 and not Q.hit then q = F1 + 0.5 * F2 end           -- (in the air he only turns over halfway: the rest when he has the ground under him)
        Q.q = q
        local sway, u = easeIO(q / F1), clamp((q - F1) / F2, 0, 1)
        local a = FLAT * (0.12 * u + 0.88 * u ^ 2.4)                                      -- (slowly over his heels, then quicker and quicker)
        local z = Q.hit and q - Q.hit or -1                                               -- since he hit the ground
        if z >= 0 then a = FLAT + ((z < 0.16) and 4 * sin(pi * z / 0.16) or 0) end
        -- THE POSE, as if he still stood: his head sinks, his knees give, then his arms fly up; on the ground one of them lies beyond his head and one knee stands up
        local e, g = easeIO(u * 1.1), clamp(z / 0.14, 0, 1)
        T.st, T.deep = 1, 5
        T.over, T.behind, T.low, T.turn, T.away, T.open, T.pocket, T.reach = nil, nil, nil, nil, nil, nil, nil, nil
        T.lean, T.look = lerp(lerp(0, 10, sway), 0, e), 0.4
        T.drop = lerp(lerp(0, 16, sway), 0, e)
        T.nod = lerp(lerp(0, -22, sway), 14, e)
        T.arm, T.fore = lerp(lerp(6, 20, sway), 184, e), lerp(26, 8, e)
        T.farm, T.ffore = lerp(lerp(0, 14, sway), lerp(96, -8, g), e), lerp(30, lerp(24, 10, g), e)
        T.hand, T.fhand = 0, 0
        T.aim = lerp(40, 176, e)
        T.f1x, T.f1y, T.f1p = lerp(16 * sway, 5, e), 0, -20 * e
        T.f2x, T.f2y, T.f2p = lerp(-14 * sway, -3, e), 40 * e, lerp(-16 * sway, -90, e)
        T.quick = (u > 0) and 4 or 2
        if u > 0 or z >= 0 then
            S.fell = D
            D.a, D.c, D.s = a, cos(a * D2R), sin(a * D2R)
            D.dx = 0.30 / PXM * easeIO(u)                                                 -- (his heels slip forward)
            -- he lies on whatever of him is the lowest
            local low = 99
            for i = 1, 5 do low = min(low, -(BACK[i][1] - D.px) * D.s + BACK[i][2] * D.c) end
            D.dy = D.dy + (max(0, -low) - D.dy) * perTick(0.6, dt)
        end
        if Q.n == 0 and u > 0.25 then Q.n = 1; local x, y = at(8, 140); fan(x, y, 1.0, 60) end
        if u >= 1 and not Q.hit then
            -- HE HITS THE GROUND
            Q.hit = q
            local x, y, f = S.A.x, S.A.y, S.face
            K.hitStop(0.07); K.shake(0.15, 0.36); K.kick(0, -0.12)
            for i = 0, 1 do K.dustAt(x - f * (0.35 + 0.95 * i), y, 1, 1.2) end
            local bx, by = at(8, 150); fan(bx, by, 1.1, 105); K.bleed(bx, by, 2, nil, 1.4)
            playCues(CONFIG.CUE_FALL)
            K.poolAt(x - f * 0.75, y - 0.02, CONFIG.POOL)
        end
        -- the liquid runs out of his handle
        if z > 0.2 and Q.drip < 4 and z > 0.2 + 0.18 * Q.drip then
            Q.drip = Q.drip + 1
            local hx, hy = at(S.out and (J.ox or 0) + 2 or (J.px or 0), S.out and J.oy or J.py or 170)
            K.bleed(hx, hy, 1, -S.face, -0.2, 0.08, K.INK)
        end
        if CONFIG.REVIVE_TIME > 0 and z > CONFIG.REVIVE_TIME then K.revive("by himself") end
    end
end

---------------------------------------------------------------------
-- 29. WHICH ACTION GOES ON, AND WHAT COMES NEXT
---------------------------------------------------------------------
function K.actStep()
    if S.down then K.downStep(); return end
    if S.answerAt then K.answerStep() end
    local A = S.act
    if not A then return end
    if A.kind == "attack" then K.attackStep(A) elseif A.kind == "golden" then K.goldenStep(A) elseif A.kind == "change" then K.changeStep(A) else K.endAct() end
end
-- the red skill while it is still locked: a dull click, nothing more
function K.refuse()
    playCues(CONFIG.CUE_LOCKED)
    if S.t - (S.lockLogT or -9) > 0.8 then S.lockLogT = S.t; local k, n = K.used(); log("[Outis] RED is still locked: " .. k .. " of his " .. n .. " weapons used") end
end
-- begins a skill if he is free for it; else it is kept and comes right after
function K.ask(name)
    if K.locked(name) then K.refuse(); return end
    local A = S.act
    if (A and not A.free) or S.air or S.rush then S.next, S.nextT = name, S.t; return end
    local wait = S.cd.attack - S.t
    if wait > 0 then
        if wait < 0.6 then S.next, S.nextT = name, S.t
        elseif S.t - (S.cdLogT or -9) > 0.8 then S.cdLogT = S.t; log(string.format("[Outis] %s: not ready yet (%.1f s)", CONFIG.BUTTON_NAMES[name] or name, wait)) end
        return
    end
    S.next, S.answerAt = nil, nil
    if A then K.endAct() end
    K.startSkill(name, K.target())
end
function K.nextStep()
    local n, A = S.next, S.act
    if not n then return end
    if (A and not A.free) or S.air then S.nextT = S.t end   -- (pressed in the middle of a skill or of a jump: it waits until he is through)
    if S.t - S.nextT > 0.75 then S.next = nil; return end
    if (A and not A.free) or S.t < S.cd.attack or S.air or S.rush then return end
    S.next = nil
    K.ask(n)
end

---------------------------------------------------------------------
-- 30. AUTO: he fights on his own. Calm: he walks up to the one with his mark, stands before it and only looks at it for a moment; then he begins to count
---------------------------------------------------------------------
function K.wander()
    S.home = S.home or S.A.x
    if not S.goalX or S.t > (S.wanderT or 0) or abs(S.goalX - S.A.x) < 0.4 then
        S.goalX = S.home + rand(-6, 6)
        S.wanderT = S.t + rand(5, 9)
    end
    local dx = S.goalX - S.A.x
    if abs(dx) < 0.4 then S.wantVx = 0 else S.wantFace = (dx > 0) and 1 or -1; S.wantVx = S.wantFace * CONFIG.WANDER_SPEED end
end
function K.aiStep()
    if not S.auto or S.down then return end
    if S.act then S.lookAt, S.wantVx = nil, 0; return end
    if S.answerAt then S.wantVx = 0; return end
    local R = K.target(CONFIG.AUTO_SEEK)
    if not (R and R.x) then S.lookAt = nil; K.wander(); return end
    S.home = S.A.x
    local d = abs(R.x - S.A.x)
    K.faceTo(R.x)
    local f = S.wantFace or S.face
    S.wantVx = (d > CONFIG.AUTO_RUN) and f * CONFIG.RUN_SPEED * 0.8 or (d > CONFIG.AUTO_FAR) and f * CONFIG.WALK_SPEED or 0
    -- (somebody who walks away from him is not followed for ever: after a while he is simply there)
    if not S.lookAt then
        if d > CONFIG.AUTO_FAR then
            S.chaseT = S.chaseT or S.t
            if S.t - S.chaseT < CONFIG.AUTO_CHASE or d > CONFIG.SEEK then return end
        end
        S.lookAt = S.t + rand(CONFIG.AUTO_WAIT[1], CONFIG.AUTO_WAIT[2])
    end
    if S.t < S.lookAt or S.air or S.t < S.cd.attack then return end
    S.lookAt, S.chaseT = nil, nil
    -- the red skill as soon as it is ready; else the next one of AUTO_ROW that is not locked
    local L = CONFIG.AUTO_ROW
    local n, name = seqLen(L), nil
    if S.ready then for i = 1, n do if K.isBig(L[i]) then name = L[i] end end end
    for _ = 1, n do
        if name then break end
        S.row = (S.row or 0) % n + 1
        if not K.locked(L[S.row]) then name = L[S.row] end
    end
    K.startSkill(name or "green", R)
end

---------------------------------------------------------------------
-- 31. YOUR CONTROL: the joystick and the buttons
---------------------------------------------------------------------
do
    local B = {}                                            -- the buttons pressed just now (one table, filled again each time)
    function K.controlStep()
        K.padElements()
        local jx, jy = K.stick()
        local any, skill = false, nil
        for i = 1, seqLen(CONFIG.BUTTONS) do
            local n = CONFIG.BUTTONS[i]
            B[n] = K.pressed(n)
            any = any or B[n]
            if B[n] and CONFIG.SKILLS[n] then skill = n end
        end
        if S.down then
            S.wantVx = 0
            if any then K.revive("a button was pressed") end
            return
        end
        local moved = abs(jx) > CONFIG.JOY_DEAD or abs(jy) > CONFIG.JOY_DEAD
        if B.run then
            S.running = not S.running
            playCues(CONFIG.CUE_BUTTON)
            log("[Outis] RUN " .. (S.running and "on: the joystick makes him run" or "off: he walks"))
        end
        if B.mark then playCues(CONFIG.CUE_BUTTON); K.nextMark() end
        if B.auto then
            S.auto, S.autoT, S.lookAt, S.chaseT = not S.auto, S.t, nil, nil
            S.wantVx, S.next = 0, nil
            playCues(CONFIG.CUE_BUTTON)
            log("[Outis] AUTO " .. (S.auto and "on: he fights on his own" or "off: you have control"))
        elseif S.auto and (moved or skill or B.jump) then
            S.auto, S.wantVx = false, 0
            log("[Outis] you have control. Press AUTO to let him fight on his own")
        end
        if not S.auto then
            -- he walks, slowly or at his own pace; with RUN on he runs. The joystick let go: he stops
            S.wantVx = 0
            if abs(jx) > max(CONFIG.JOY_DEAD, CONFIG.JOY_FLAT * abs(jy)) then
                local f = (jx > 0) and 1 or -1
                local p = clamp((abs(jx) - CONFIG.JOY_DEAD) / (CONFIG.JOY_FULL - CONFIG.JOY_DEAD), 0, 1)
                local v
                if S.running then v = lerp(CONFIG.RUN_SPEED * CONFIG.RUN_LEAST, CONFIG.RUN_SPEED, p) else v = lerp(CONFIG.WALK_LEAST, CONFIG.WALK_SPEED, p) end
                S.wantVx, S.wantFace = f * v, f
            end
            if B.jump or (CONFIG.JOY_JUMP and jy > CONFIG.JOY_UP and not S.stickUp) then K.jump() end
            S.stickUp = jy > CONFIG.JOY_UP
            if skill then K.ask(skill) end
        end
        if B.gray then K.refuse() end
        K.nextStep()
    end
    -- THE BUTTON OF THE RED SKILL exists twice: in its colours, and gray. This chip has two outputs for that, wired to "Element shown" of the two: 1 = you see it, 0 = you don't.
    -- (The game hands out new, empty outputs each tick: so they are written in every one. As long as your finger is still on the red one it stays, or it would vanish under it)
    local function tell(on) outputs.num.red_on = on and 1 or 0; outputs.num.red_off = on and 0 or 1 end
    local bad = 0
    function K.showButtons()
        if bad >= 5 and S.frame % 60 ~= 1 then return end   -- (it did not work: from now on it only tries again once a second)
        local on = S.ready or (S.redOn and S.buttons.red) or false
        S.redOn = on
        BUD.n = BUD.n + 2
        local ok, why = pcall(tell, on)
        if ok then bad = 0; return end
        bad = bad + 1
        if bad == 1 then log("[Outis] the red button cannot turn gray: " .. tostring(why)) end
    end
end
