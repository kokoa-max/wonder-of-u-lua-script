---------------------------------------------------------------------
-- 26d. HIS PRESCRIPT. The golden handle gives it to him: he takes it out, looks at it, it gives two notes, and three different things to do stand on the card on your screen: one of moving, one of his skills
--      and weapons, one of fighting. Which ones, and how much of each, is drawn by chance every time. When all three are done it beeps three times and says CLEAR_, and until he has used the red skill he
--      has his power boost: quicker, harder, wilder. The red skill is only free when the prescript is done and all of his weapons have been used. A while after he has used it the next one comes.
--      After every two normal ones a SECRET one comes: SAIKAI, NURTURING WAY. Its card is red and carries its name, its three things are always the same, and when it is done he has the secret
--      weapon that belongs to it (S.secret): his clone, his motorcycle.
--      (in the script it is called his mission. S.mission.st: "none" = there is none yet, "open" = he is at it, "done" = CLEAR_; secret = the secret one it is, or nothing; cleared = so many normal ones since)
---------------------------------------------------------------------
do
    local M = { st = "none", due = nil, n = 0, t = 0, way = 0, secret = nil, cleared = 0, last = nil, slowT = 0, line = { { c = 0, n = 1 }, { c = 0, n = 1 }, { c = 0, n = 1 } } }
    local LINE = M.line                                     -- each one: k = what, n = how much of it, c = how much is done, w = with which weapon, fresh = your screen doesn't show it yet
    S.mission = M
    local OF = { green = "s1", darkblue = "s2", lightblue = "s3", yellow = "yellow" }

    -- HOW HE LOOKS WHEN IT IS DONE: quicker and harder at once
    function K.boost(on) S.boost = on and true or false; K.pace(S.act ~= nil and S.act.gold == true) end
    function K.missionDone() return not CONFIG.MISSION or M.st == "done" end

    -- WHAT A MISSION CAN ASK FOR: how it stands on the card (%s = the name of the weapon), what comes behind the numbers, the numbers there go up in steps of ...
    local KIND = {
        run = { "RUN", " M", 5 }, walk = { "WALK", " M", 5 }, jump = { "JUMP" }, switch = { "SWITCH" },
        s1 = { "S1" }, s2 = { "S2" }, s3 = { "S3" }, yellow = { "YELLOW" }, weapon = { "%s HIT" }, weapons = { "WEAPONS" },
        kill = { "KILL" }, hit = { "HIT" }, combo = { "COMBO" }, killwith = { "%s KILL" }, marked = { "KILL MARKED" }, both = { "HIT 2 AT ONCE" },
        again = { "SAME SKILL AGAIN" }, still = { "STAND STILL", " S" }, unhurt = { "KILL UNHURT" }, nonstop = { "NEVER STOP", " M", 10 }, ram = { "RUN OVER" },
    }
    function K.lineCount(L)                                 -- (what the card shows of it: -1 = done)
        local step = KIND[L.k] and KIND[L.k][3] or 1
        return L.done and -1 or step * floor(L.c / step)
    end
    local function words(L, c, done)                        -- (the line with so much of it done)
        local Q = KIND[L.k]
        local word = Q and Q[1] or string.upper(tostring(L.k))
        if L.w then
            local name = CONFIG.WEAPON_NAMES[L.w] or "WEAPON"
            word = done and name or string.format(word, name)
        end
        if done then return "- " .. word .. "  DONE" end
        return string.format("- %s %d/%d%s", word, c, L.n, Q and Q[2] or "")
    end
    function K.lineText(L) return words(L, K.lineCount(L), L.done) end
    -- how big the letters of this mission are: the same for all three lines, and so that the longest one stays on the card, from its beginning until it says DONE
    function K.lineLetters()
        local C = CONFIG.LINE_LETTERS
        local size = C[1]
        for i = 1, 3 do size = min(size, K.fit(words(LINE[i], LINE[i].n, false), size, C[2]), K.fit(words(LINE[i], 0, true), size, C[2])) end
        return size
    end
    -- the weapons that can come just now: how many there are, and one of them by chance
    local function some()
        local W, n, w = CONFIG.WEAPONS, 0, 1
        for i = 1, seqLen(W) do if K.can(W[i]) then n = n + 1; if math.random(n) == 1 then w = W[i] end end end
        return w, n
    end
    -- THE THREE THINGS
    local HAD = {}                                          -- (with these weapons he has struck since the mission is open)
    local function forget() for i = 1, 9 do HAD[i] = false end end
    local function many(k, least)
        local Q = CONFIG.MISSION_MANY[k]
        local a = Q and fin(Q[1]) and max(1, floor(Q[1])) or 1
        local b = Q and fin(Q[2]) and max(a, floor(Q[2])) or a
        local n = least and a or math.random(a, b)
        if not least and KIND[k][3] then n = max(a, 10 * floor(n / 10)) end                   -- (metres: tens)
        if k == "weapons" then local _, all = some(); n = max(1, min(n, all)) end
        return n
    end
    local function fill(i, k, least)
        local L = LINE[i]
        if not KIND[k] then k = "hit" end
        L.k, L.n, L.c, L.t0, L.done, L.fresh = k, many(k, least), 0, S.t, false, true
        L.w = (k == "weapon" or k == "killwith") and some() or nil
    end
    -- one thing out of each list, but not the one of the mission before
    local LIST = { "MISSION_MOVE", "MISSION_SKILL", "MISSION_FIGHT" }
    local function byChance()
        for i = 1, 3 do
            local P, was, k, left = CONFIG[LIST[i]], LINE[i].k, nil, 0
            for j = 1, seqLen(P) do if P[j] ~= was and KIND[P[j]] then left = left + 1; if math.random(left) == 1 then k = P[j] end end end
            fill(i, k or was or "hit")
        end
    end
    -- A SECRET ONE: the first of them whose weapon he does not have yet
    local function nextSecret()
        local Q = CONFIG.SECRET
        for i = 1, seqLen(Q) do if S.secret[Q[i].gear] ~= true then return Q[i] end end
    end
    local function fillSecret(Q)
        for i = 1, 3 do
            local L, E = LINE[i], Q[i]
            L.k, L.n, L.c, L.t0, L.done, L.fresh = E[1], E[2], 0, S.t, false, true
            L.w = (E[1] == "killwith" or E[1] == "weapon") and ((E[3] and K.can(E[3])) and E[3] or some()) or nil
        end
    end
    -- (your game doesn't let the script write on the card: then it is always the one that stands on it in the save)
    local function plain() M.plain = true; for i = 1, 3 do fill(i, CONFIG.MISSION_PLAIN[i], true) end end
    -- it is there: two notes, the card, the little screen over the handle
    function K.giveMission()
        -- (a secret one comes after two normal ones. If you take another one instead with the button, it comes the next time again)
        local mute = K.padMute()
        local Q = (not mute and M.cleared >= CONFIG.SECRET_AFTER and not (M.secret and M.st == "open")) and nextSecret() or nil
        M.n, M.st, M.t, M.due, M.way, M.secret, M.last, M.slowT = M.n + 1, "open", S.t, nil, 0, Q, nil, S.t
        if not S.redOver then K.boost(false) end
        forget()
        if mute then plain() else M.plain = false; if Q then fillSecret(Q) else byChance() end end
        playCues(Q and CONFIG.CUE_SECRET or CONFIG.CUE_MISSION)
        K.screen("new")
        log(string.format("[Outis] prescript %d%s: %s %s %s", M.n, Q and (" (secret: " .. Q.name .. ")") or "", K.lineText(LINE[1]), K.lineText(LINE[2]), K.lineText(LINE[3])))
    end
    -- ALL THREE ARE DONE: beep, beep, beep. CLEAR_
    function K.clearMission(why)
        if M.st == "done" or S.down then return end
        M.st, M.t, M.due = "done", S.t, nil
        K.boost(true)
        playCues(CONFIG.CUE_CLEAR)
        K.screen("clear")
        log("[Outis] CLEAR_ " .. (why or "his prescript is done") .. ": power boost until he has used the red skill")
        local Q = M.secret
        if Q then                                           -- (he has its weapon now)
            M.cleared = 0
            K.own(Q.gear, true)
            playCues(CONFIG.CUE_GEAR)
            K.flakesAt(S.A.x, S.A.y + 0.9, 1.7, 0.6)
            log("[Outis] " .. Q.name .. ": he has a new weapon: " .. (CONFIG.GEAR_NAMES[Q.gear] or Q.gear) .. ". SWITCH reaches it after the scythe")
        else M.cleared = M.cleared + 1 end
        K.unlock()
        K.startCheck("clear")                               -- (if he has time he takes it out and looks at it)
    end
    local function lineDone(i)
        LINE[i].done, LINE[i].fresh = true, true
        for j = 1, 3 do if not LINE[j].done then playCues(CONFIG.CUE_LINE); return end end
        K.clearMission()
    end
    -- something has happened that a line may ask for. w: with this weapon
    function K.did(k, n, w)
        if M.st ~= "open" then return end
        for i = 1, 3 do
            local L = LINE[i]
            if L.k == k and not L.done and (not L.w or L.w == w) then
                L.c, L.fresh = min(L.n, L.c + n), true
                if L.c >= L.n then lineDone(i) end
                if M.st ~= "open" then return end
            end
        end
    end
    function K.skillUsed(name)
        if not OF[name] then return end
        K.did(OF[name], 1)
        if M.last == name then K.did("again", 1) end
        M.last = name
    end
    function K.weaponUsed(w) if M.st == "open" and not HAD[w] then HAD[w] = true; K.did("weapons", 1) end end          -- (he strikes with this one)

    -- WHOM HE HAS HIT, and whom he has killed: somebody who is dead or gone within a few seconds after he has hit it
    local HIT = {}
    local BLOW = { t = -9, rid = nil, two = false }         -- (the blow that is landing just now: when, on whom first, was there a second one)
    function K.hitBy(R, dmg, n)                             -- (every hit; n = with this weapon, nothing: one of the further cuts of his power boost)
        R.hisT, R.dealt = S.t, (R.dealt or 0) + dmg
        if R.piece then return end
        if n then                                           -- (two at once: somebody who lies there already counts as well)
            if S.t - BLOW.t > CONFIG.MISSION_AT_ONCE then BLOW.t, BLOW.rid, BLOW.two = S.t, R.rid, false
            elseif BLOW.rid ~= R.rid and not BLOW.two then BLOW.two = true; K.did("both", 1) end
        end
        if R.killed or R.dead then return end
        HIT[R.rid] = R
        R.marked = (R == S.mark)
        if not n then return end
        R.by = n
        K.did("hit", 1); K.did("combo", 1); K.did("weapon", 1, n)
    end
    local function killed(R)
        if R.dead or R.gone then return true end
        if S.life.roots[R.rid] ~= R then return not isValid(R.core) end       -- (nobody knows it any more: does it still exist, or is it only far away?)
        if R.hpT or R.hpH then return false end             -- (the game tells how healthy it is, and it lives)
        return (R.dealt or 0) >= CONFIG.KILL_DEALT
    end
    local function killStep()
        for rid, R in pairs(HIT) do
            if killed(R) then
                HIT[rid], R.killed = nil, true
                S.n.kills = S.n.kills + 1
                K.did("kill", 1); K.did("unhurt", 1)
                K.did("killwith", 1, R.by)
                if R.marked then K.did("marked", 1) end
            elseif S.t - R.hisT > 8 then HIT[rid] = nil end
        end
    end
    -- HE RUNS SOMEBODY OVER, on foot: only while a prescript asks for it
    local function bump(v, f)
        local x, y = S.A.x, S.A.y
        local hits, n = bodiesIn(x + f * 0.55, y + 0.75, 0.50, 0.75, 4)
        for i = 1, n do
            local R = hits[i].R
            if S.t - (R.ramT or -9) > 1.0 and not R.piece then
                R.ramT, S.ramT = S.t, S.t - 0.05
                K.hurtBody(R, 40); K.hitBy(R, 40)
                pushBody(R, f * v * 0.85 + f * 1.2, 3.6, -0.3)
                K.starAt(hits[i].x, min(hits[i].y, y + 1.1))
                playCues(CONFIG.CUE_RAM); K.shake(0.10, 0.20)
                if not R.dead then K.did("ram", 1) end
                if M.st ~= "open" then return end
            end
        end
    end
    function K.starAt(x, y) K.star(x, y, 0.7, 0.08); K.sparkAt(x, y, 1.0); K.bleed(x, y, 1, S.face, 1.1) end
    -- about thirty times a second
    function K.missionStep()
        if S.down then return end
        killStep()
        if not CONFIG.MISSION then return end
        if M.st == "none" then
            if S.redOver then return end                    -- (the red skill is still going on)
            M.due = M.due or S.t + CONFIG.MISSION_AFTER[(M.n == 0) and 1 or 2]
            if S.t < M.due or (S.act and S.act.kind == "check") then return end
            if not K.startCheck("new") and S.t > M.due + CONFIG.MISSION_LATE then K.giveMission() end
            return
        end
        if M.st ~= "open" then return end
        if not M.plain and K.padMute() then plain() end
        -- the metres he runs and walks (while he fights on his own every metre counts for both)
        local v = abs(S.vx or 0)
        if v > 1 and not (S.act or S.ride or S.rush or S.hidden) then
            M.way = M.way + min(v, CONFIG.RUN_SPEED * 1.2) * S.dt
            if M.way >= 1 then
                local w = floor(M.way)
                M.way = M.way - w
                if S.running or S.auto then K.did("run", w) end
                if not S.running or S.auto then K.did("walk", w) end
            end
        end
        local A = S.act
        for i = 1, 3 do
            local L = LINE[i]
            local k = L.k
            if L.done then -- (that one is over)
            elseif k == "combo" or k == "unhurt" then       -- in a row, or unhurt: when something hits him, he begins again
                if S.lastHurtT > L.t0 then
                    L.t0 = S.t
                    if L.c > 0 then L.c, L.fresh = 0, true end
                end
            elseif k == "still" then                        -- he has to stand still, in one go
                if v > 0.35 or S.air or S.ride or S.rush or S.lastHurtT > L.t0 or (A and A.kind ~= "check" and A.kind ~= "show") then
                    L.t0 = S.t
                    if L.c > 0 then L.c, L.fresh = 0, true end
                elseif S.t - L.t0 >= L.c + 1 then K.did("still", floor(S.t - L.t0) - L.c) end
            elseif k == "nonstop" then                      -- he has to keep on running
                if v > 5 and not (A or S.ride or S.rush) then
                    M.slowT = S.t
                    L.run = (L.run or 0) + min(v, CONFIG.RUN_SPEED * 1.2) * S.dt
                    if L.run >= 1 then local w = floor(L.run); L.run = L.run - w; K.did("nonstop", w) end
                elseif S.t - M.slowT > CONFIG.NONSTOP_PAUSE then
                    L.run = 0
                    if L.c > 0 then L.c, L.fresh = 0, true end
                end
            elseif k == "ram" and v > CONFIG.RAM_SPEED and not (A or S.ride or S.rush or S.air) then bump(v, (S.vx > 0) and 1 or -1) end
            if M.st ~= "open" then return end
        end
    end
    -- AUTO: what his prescript asks for, and what he would not do by himself: he jumps, he takes another weapon, he uses the one that is asked for in his yellow skill, he goes for the one with his mark first,
    -- he uses a skill twice, he stands still, he runs to and fro without stopping, he runs right through somebody. (Gives true when he is busy with it and shall not attack)
    local helpT = 0
    local H = { x0 = nil, lo = 0, hi = 0, d = 1, t = 0, goal = nil, goalT = 0 }
    local function toAndFro()
        if not H.x0 then H.x0, H.lo, H.hi, H.d, H.t = S.A.x, S.A.x - 26, S.A.x + 26, S.face, S.t end
        if S.A.x > H.hi and H.d > 0 then H.d, H.t = -1, S.t elseif S.A.x < H.lo and H.d < 0 then H.d, H.t = 1, S.t end
        if abs(S.vx or 0) > 3 then H.t = S.t
        elseif S.t - H.t > 0.6 then                         -- (something is in his way: only up to there from now on)
            if H.d > 0 then H.hi = max(H.lo + 4, S.A.x - 3) else H.lo = min(H.hi - 4, S.A.x + 3) end
            H.d, H.t = -H.d, S.t
        end
        S.wantFace, S.wantVx = H.d, H.d * CONFIG.RUN_SPEED
        return true
    end
    local function rightThrough()
        if not H.goal then
            local R = K.target(CONFIG.AUTO_SEEK)
            if not (R and R.x) or R.dead then return false end
            H.goal, H.goalT = R.x + ((R.x > S.A.x) and 4 or -4), S.t + 3
        end
        local dx = H.goal - S.A.x
        if abs(dx) < 0.6 or S.t > H.goalT then H.goal = nil; return true end
        S.wantFace = (dx > 0) and 1 or -1; S.wantVx = S.wantFace * CONFIG.RUN_SPEED
        return true
    end
    -- HIS PATIENCE: some lines cannot be done where he is just now (two at once, and there is only one). When nothing on the card has moved for a long time although there is somebody to fight, he takes the
    -- handle out and gets another prescript, as if you had pressed the button. (A secret one comes again after the next)
    local Wait = { n = 0, sum = -1, t = 0 }
    local function stuck()
        local sum = 0
        for i = 1, 3 do sum = sum + (LINE[i].done and 1000 or LINE[i].c) * i end
        if Wait.n ~= M.n or Wait.sum ~= sum then Wait.n, Wait.sum, Wait.t = M.n, sum, S.t; return false end
        if CONFIG.MISSION_PATIENCE <= 0 or S.t - Wait.t < CONFIG.MISSION_PATIENCE then return false end
        local R = K.target(CONFIG.AUTO_SEEK)
        if not (R and R.x) or R.dead then Wait.t = S.t; return false end                     -- (nobody is there: that is no reason)
        S.wantVx = 0                                        -- (he stops first: he can only take out his handle and look at it while he stands)
        if not K.idles() and S.t - Wait.t < CONFIG.MISSION_PATIENCE + 2 then return true end
        Wait.t = S.t
        log("[Outis] AUTO: this prescript gets nowhere here, he asks for another one")
        K.askMission()
        return true
    end
    function K.missionHelp()
        S.markFirst, S.twoFirst, S.same = false, false, nil
        if M.st ~= "open" then H.x0, H.goal = nil, nil; return end
        if stuck() then return true end
        for i = 1, 3 do
            local L = LINE[i]
            if not L.done then
                if L.k == "marked" then S.markFirst = true
                elseif L.k == "both" then S.twoFirst = true
                elseif L.k == "again" then S.same = M.last
                elseif L.k == "still" then if S.t - S.lastHurtT > 4 then S.wantVx = 0; return true end       -- (nobody leaves him alone: he fights first)
                elseif L.k == "nonstop" then return toAndFro()
                elseif L.k == "ram" then if rightThrough() then return true end
                elseif L.w then if K.can(L.w) then S.yellow = L.w end
                elseif S.t - helpT > 1.9 and (L.k == "jump" or L.k == "switch") then
                    helpT = S.t
                    if L.k == "jump" then K.jump() else K.switch(nil, true) end
                end
            end
        end
    end

    -- THE RED SKILL IS USED: what he has earned lasts until it is over. Then the next mission comes
    function K.redUsed() S.redOver = true; M.st, M.due = "none", nil end
    function K.boostOver()
        S.redOver = nil
        K.boost(M.st == "done")
    end
    -- he falls for good: from the beginning
    function K.missionReset() S.redOver = nil; M.st, M.due = "none", nil; K.boost(false) end
    -- the debug window: not done
    function K.missionBack()
        if M.st == "open" then return end
        if M.st == "done" and CONFIG.RED_LOCKED then S.ready = false end
        if M.n == 0 or M.st == "none" then K.giveMission(); return end
        M.st, M.t, M.way, M.last, M.slowT = "open", S.t, 0, nil, S.t
        forget()
        for i = 1, 3 do local L = LINE[i]; L.c, L.t0, L.done, L.fresh = 0, S.t, false, true end
        if not S.redOver then K.boost(false) end
        K.missionCare()                                     -- (a weapon may have been switched off meanwhile)
        log("[Outis] his prescript is open again")
    end
    -- a weapon has been switched off: no line may ask for it, or for more weapons than there are
    function K.missionCare()
        if M.st ~= "open" then return end
        local _, all = some()
        for i = 1, 3 do
            local L = LINE[i]
            if L.done then -- (that one is over)
            elseif L.w and not K.can(L.w) then L.w, L.c, L.fresh = some(), 0, true
            elseif L.k == "weapons" and L.n > max(1, all) then
                L.n, L.fresh, L.shown = max(1, all), true, nil
                if L.c >= L.n then lineDone(i) end
            end
            if M.st ~= "open" then return end
        end
    end

    -- HE CHECKS THE HANDLE: he takes it out of his pocket and holds it up like a watch. Whatever you do meanwhile: he drops that and does what you want, and the mission comes all the same
    function K.startCheck(what)
        local A = S.act
        if not K.idles() or S.t - S.jumpT < 0.3 or (A and A.kind == "check" and not A.told) then return false end
        if A then K.endAct() end
        A = K.newAct("check")
        A.still, A.free, A.what = false, true, what
        K.phase(A, "take")
        K.takeOut(true)
        return true
    end
    local function tell(A)
        if A.told then return end
        A.told = true
        if A.what == "new" then K.giveMission() elseif M.st == "done" then K.screen("clear") end
    end
    function K.checkStep(A)
        local q = S.t - A.p0
        S.usedT = S.t
        if abs(S.wantVx or 0) > 0.1 or S.air or S.t - S.painT < CONFIG.HURT_TIME then tell(A); K.endAct(); return end
        T.quick = 4
        if A.p == "take" then
            K.watchPose(q)
            if (S.out and S.reach == 0 and q > 0.26) or q > 1.0 then
                S.out, S.reach, S.left = true, 0, true
                K.phase(A, "look")
                playCues(CONFIG.CUE_OPEN)
            end
        else
            K.pose(POSE.watch)
            local k = easeIO(clamp(q / 0.20, 0, 1)) * (1 - easeIO(clamp((q - 1.35) / 0.20, 0, 1)))
            S.slide = CONFIG.WATCH_UP * k
            T.nod = -15 * k
            if A.did == 0 and q > 0.24 then
                A.did = 1
                tell(A)
                if S.act ~= A then return end
                local x, y = K.W(J.gx + J.dx * (S.slide + 8), J.gy + J.dy * (S.slide + 8))
                K.star(x, y, 0.16, 0.16)
            end
            if q > 1.6 then K.endAct() end                  -- (and by himself he puts it back)
        end
    end
    -- the button PRESCRIPT: he looks at the handle and gets another one. When it is done already it only says so once more
    function K.askMission()
        if S.down or not CONFIG.MISSION then return end
        local A = S.act
        if A and A.kind == "check" and not A.told then return end
        if M.st == "done" then
            playCues(CONFIG.CUE_CLEAR)
            K.screen("clear")
            K.startCheck("clear")
            log("[Outis] PRESCRIPT: it is done. The next one comes when he has used the red skill")
        elseif not K.startCheck("new") then K.giveMission() end
    end
end
