---------------------------------------------------------------------
-- 11. ITS USER: a melon the stand belongs to. The chip never poses or carries it: it reads where it is, gives back a part of
--     the damage it takes and slows it down when it is thrown.
---------------------------------------------------------------------
function K.users()
    if type(shared) ~= "table" then return {} end
    if type(shared.stand_users) ~= "table" then shared.stand_users = {} end
    return shared.stand_users
end
-- the parts of its user's body: what each one is called, and how healthy it was
function K.userParts(u)
    local _, all = collectParts(u.root, CONFIG.MAX_PARTS)
    local n, m = 0, seqLen(all)
    if m == 0 or m == u.m then return false end
    local parts, middle = {}, nil
    u.core, u.head, u.hi = nil, nil, nil
    for i = 1, m do
        local p = all[i]
        S.own[p._id] = true
        local nm = K.nameOf(p)
        if m < 4 or p._id ~= u.rootId or containsAny(nm, CONFIG.BODY_WORDS) then      -- (what only holds the parts together is no part)
            n = n + 1; parts[n] = p
            if nm == "upperbody" then u.core, u.ci = p, n
            elseif nm == "head" then u.head, u.hi = p, n
            elseif nm == "middlebody" then middle = n
            elseif nm == "footf" then u.footF = p
            elseif nm == "footb" then u.footB = p end
        end
    end
    if not u.core then u.ci = middle or 1; u.core = parts[u.ci] end
    u.parts, u.n, u.m, u.hp, u.hp0, u.seen, u.li = parts, n, m, {}, {}, {}, 0
    return true
end
function K.userBind(e)
    if not (e and isValid(e)) then return false end
    local rootId = rootIdOf(e._id)
    if not rootId then return false end
    local u = { rootId = rootId, root = ent(rootId), face = 1, t0 = S.t, vx = 0, vy = 0, lost = 0, savedT = -99, li = 0 }
    if not K.userParts(u) then return false end
    S.own[rootId] = true
    S.life.roots[rootId] = nil                              -- (its own user is nobody's prey)
    S.user, S.userAsk = u, nil
    u.x, u.y = getPos(u.core)
    S.outT = S.t + 0.5                                      -- a moment later the stand comes out
    log("[Dust Devil] its user is ready (" .. u.n .. " parts)")
    return true
end
-- finding a user: one it had before the game restarted the chip, else a new melon, else the nearest living there is
local function userFind()
    local T = K.users()
    if not S.adopt then
        S.adopt = { t = S.t + 2.2, beat = {} }
        for k, q in pairs(T) do if type(q) == "table" then S.adopt.beat[k] = q.beat or 0; S.adopt.any = true end end
        if not S.adopt.any then S.adopt.t = S.t end
    end
    if S.t < S.adopt.t then return end
    if not S.adopt.done then
        S.adopt.done = true
        for k, q in pairs(T) do
            -- (a user whose heartbeat has stopped belonged to this chip's old self)
            if type(q) == "table" and q.kind == CONFIG.NAME and q.key ~= S.key and S.adopt.beat[k] ~= nil and S.adopt.beat[k] == (q.beat or 0) then
                T[k] = nil
                local id = tonumber(k)
                if id and K.userBind(ent(id)) then log("[Dust Devil] restarted: it took back its user"); return end
            end
        end
    end
    if S.userAsk and S.t - S.userAsk < CONFIG.USER_RETRY then return end
    S.tries = (S.tries or 0) + 1
    if S.tries <= CONFIG.USER_TRIES and spawn and spawn.create then
        local x, y = camPos()
        BUD.n = BUD.n + 1
        local ok, id = pcall(spawn.create, CONFIG.MELON_ALIAS, x + CONFIG.USER_SPAWN[1], y + CONFIG.USER_SPAWN[2])
        S.userAsk = S.t
        if ok and id and id ~= 0 then S.req[seqLen(S.req) + 1] = { kind = "user", id = id, t = S.t }
        else log("[Dust Devil] the game did not make a melon: " .. tostring(id)) end
        return
    end
    S.userAsk = S.t
    local best, bd = nil, 1e9
    for _, R in pairs(S.life.roots) do
        if R.x and not R.piece and not R.dead then
            local d = abs(R.x - S.A.x) + abs(R.y - S.A.y)
            if d < bd then best, bd = R, d end
        end
    end
    if best and K.userBind(best.parts[1]) then log("[Dust Devil] it took the nearest living as its user")
    elseif not S.noUserTold then S.noUserTold = true; log("[Dust Devil] no user: put a melon on the map") end
end
function K.userStep()
    if S.t >= (S.camT or 0) then S.camT = S.t + 0.5; S.camX, S.camY = camPos() end
    local u = S.user
    if not u then
        if not S.A.x then S.A.x, S.A.y = S.camX, S.camY end
        if not S.dead then userFind() end
        return
    end
    local x, y = getPos(u.core)
    -- (the game can still answer for a melon that was deleted: so it is asked now and then whether it is there at all)
    if S.frame % 6 == 0 then u.there = isValid(u.core) end
    if not x or u.there == false then
        u.lost = u.lost + 1
        if u.lost > 8 then K.die("its user is gone") end
        return
    end
    u.lost = 0
    -- (a melon that was just made can still be growing its parts)
    if u.n < 14 and S.t - u.t0 < 6 and S.t >= (u.moreT or 0) then u.moreT = S.t + 0.3; K.userParts(u) end
    if u.x and S.dt > 0.005 then
        local v = (x - u.x) / S.dt
        u.vx, u.vy = u.vx + (v - u.vx) * 0.5, u.vy + ((y - u.y) / S.dt - u.vy) * 0.5
        if abs(u.vx) > 0.7 and abs(u.vx) < 12 and not S.act and S.t - S.joyT > 1 then u.face = (u.vx > 0) and 1 or -1 end
    end
    u.x, u.y = x, y
    -- the ground under its user, from its feet: the stand's boots stay above it
    if S.frame % 5 == 0 then
        local p = (S.frame % 10 == 0) and u.footF or u.footB
        local _, fy = getPos(p)
        if fy then
            if p == u.footF then u.fyF = fy else u.fyB = fy end
            local low = min(u.fyF or fy, u.fyB or fy) - 0.08
            u.floor = min(low, y - 0.3)
        end
    end
    -- a heartbeat, so a chip that the game restarts can take its user back
    if S.t >= (u.beatT or 0) then
        u.beatT = S.t + 1
        local T, k = K.users(), tostring(u.rootId)
        local q = T[k]
        if type(q) ~= "table" then q = {}; T[k] = q end
        q.beat, q.key, q.kind = (q.beat or 0) + 1, S.key, CONFIG.NAME
    end
end

---------------------------------------------------------------------
-- 12. STAND AND USER ARE ONE. Every hit on its user is felt by the stand, and only a part of it is kept; every hit on the
--     stand reaches its user. A deadly blow is survived once in a while; if its user dies all the same, the stand dies too.
---------------------------------------------------------------------
function K.taken() return S.ward and CONFIG.GUARD_TAKEN or CONFIG.DURABILITY end
function K.linkStep()
    local u = S.user
    if not u or S.dead then return end
    local lost, taken = 0, K.taken()
    for j = 1, 4 do
        -- its chest and its head are looked at more often than the rest
        local i
        if j == 1 then i = (S.frame % 2 == 0) and u.ci or u.hi or u.ci else u.li = u.li % u.n + 1; i = u.li end
        local p = u.parts[i]
        local h = call(p, "getHealth")
        if fin(h) then
            local was = u.hp[i]
            if h > 0 then u.seen[i] = true; if h > (u.hp0[i] or 0) then u.hp0[i] = h end end
            if was and h < was - 0.01 then
                local vital = i == u.ci or i == u.hi
                if h > 0 then
                    local back = h + (was - h) * (1 - taken)
                    BUD.n = BUD.n + 1; ecall(p, "setHealth", back)
                    lost = lost + (was - back); h = back
                elseif vital and S.on and CONFIG.LAST_STAND > 0 and S.t - u.savedT > CONFIG.LAST_STAND then
                    -- the deadly blow: the stand takes it
                    u.savedT = S.t
                    h = min(CONFIG.LAST_STAND_HP, u.hp0[i] or CONFIG.LAST_STAND_HP)
                    BUD.n = BUD.n + 1; ecall(p, "setHealth", h)
                    lost = lost + (was - h)
                    S.n.saved = S.n.saved + 1
                    S.jit = 0.09
                    K.ring(u.x, u.y, 0.7, TINT_TEAL, 0.5)
                    log("[Dust Devil] a deadly blow on its user: the stand takes it")
                else lost = lost + was end
            end
            u.hp[i] = h
        end
    end
    -- (the game can say 0 for a melon that is perfectly well: 0 is only death if the same part has shown more before)
    if u.seen[u.ci] and (u.hp[u.ci] or 1) <= 0 or u.hi and u.seen[u.hi] and (u.hp[u.hi] or 1) <= 0 then
        u.deadN = (u.deadN or 0) + 1
        if u.deadN > 6 then K.die("its user died"); return end
    else u.deadN = 0 end
    if lost > 0.4 then
        S.hurtT, S.userHurtT = S.t, S.t
        if S.on then S.jit = max(S.jit or 0, 0.035) end
    end
end
-- damage that reaches the stand: behind the guard, from the front, most of it is stopped; the rest goes to its user
function K.standHurt(dmg, fromX, kind)
    if S.dead or not S.on or not fin(dmg) or dmg <= 0 then return end
    local front = fromX and (fromX - S.A.x) * S.face > 0
    local blocked = S.ward and front
    if blocked then K.guardSpark(fromX) 
    else
        S.hurtT, S.jit = S.t, 0.06
        K.star(S.A.x + S.face * 0.2, S.A.y + rand(-0.2, 0.2), 0.8)
        if S.t >= (S.hurtSnd or 0) then S.hurtSnd = S.t + 0.15; playCues(CONFIG.SND_HURT) end
    end
    local u = S.user
    if not u then return end
    -- shared over the parts of its user that can still be hurt, as a blow spreads through a body
    local n, take_ = 0, dmg * (blocked and CONFIG.GUARD_TAKEN or CONFIG.DURABILITY)
    for i = 1, u.n do if (u.hp[i] or 0) > 0 then n = n + 1 end end
    if n == 0 then return end
    for i = 1, u.n do
        if (u.hp[i] or 0) > 0 then
            local h = max(0, u.hp[i] - take_ / n)
            u.hp[i] = h
            BUD.n = BUD.n + 1; ecall(u.parts[i], "setHealth", h)
        end
    end
end
-- what flies fast into the stand hurts it; the guard throws it back
function K.threatStep()
    local T = S.threat
    if not T then return end
    if S.t - T.t > 0.3 or T.X.gone then S.threat = nil; return end
    local X = T.X
    if not S.on or S.dead or S.summon or X.living or not X.x then return end
    local bx = CONFIG.STAND_HITBOX
    local reach = S.ward and 0.6 or 0
    if abs(X.x - S.A.x) < bx[1] + reach and abs(X.y - S.A.y) < bx[2] and S.t - (X.hitT or -99) > 0.5 then
        X.hitT = S.t
        K.standHurt(T.speed * CONFIG.IMPACT_DAMAGE, X.x, "impact")
        if S.ward then K.pushObj(X, ((X.x >= S.A.x) and 1 or -1) * CONFIG.GUARD_PUSH, 3); S.threat = nil end
    end
end
-- its user is hard to throw: faster than KNOCK_MAX, it is slowed down
function K.steadyStep()
    local u = S.user
    if not u or S.dead or not S.on or S.frame % 2 ~= 0 then return end
    local lim = S.ward and CONFIG.KNOCK_MAX_GUARD or CONFIG.KNOCK_MAX
    if u.vx * u.vx + u.vy * u.vy < lim * lim * 0.6 then return end
    local vx, vy = getVel(u.core)
    local sp = sqrt(vx * vx + vy * vy)
    if sp <= lim or (vy < -lim and abs(vx) < 2) then return end                 -- (a plain fall is left alone)
    local r = lim / sp
    for i = 1, u.n do
        local ox, oy = getVel(u.parts[i])
        setVel(u.parts[i], ox * r, oy * r)
    end
end

---------------------------------------------------------------------
-- 13. OUT AND AWAY. Its pieces whirl in out of a spiral of dust and put themselves together; away: the other way round.
---------------------------------------------------------------------
-- streaks of wind that turn round a point (cx, cy): h = how high, w = how wide at the bottom and at the top, k = how strong
S.whirls = {}
function K.whirlFx(cx, cy, h, w0, w1, k, n)
    local L = S.whirls
    for _ = 1, 2 do                                         -- (two more a tick, so they do not all come in one)
        local c = (seqLen(L) < n) and take("wind") or nil
        if not c then break end
        L[seqLen(L) + 1] = c
    end
    local m = seqLen(L)
    for i = 1, m do
        local q = (m > 1) and (i - 1) / (m - 1) or 0.5
        if (i + S.frame) % 2 == 0 or L[i].vis ~= true then
            local ph = S.t * 13 + i * 1.9
            local w = lerp(w0, w1, q) * (0.85 + 0.15 * sin(ph))
            local f = (cos(ph * 0.5) >= 0) and 1 or -1
            sprDraw(L[i], cx + cos(ph) * w * 0.13, cy + (q - 0.5) * h, 4 * sin(ph * 0.7), f * w, w * 0.34)
            sprColor(L[i], 1, 0.95, 0.85, clamp(k, 0, 1) * 0.95)
        end
    end
end
function K.whirlEnd()
    local L = S.whirls
    for i = seqLen(L), 1, -1 do give(L[i]); L[i] = nil end
end
function K.home()
    local u = S.user
    return u.x - u.face * CONFIG.FOLLOW_OFFSET[1], u.y + CONFIG.FOLLOW_OFFSET[2] + CONFIG.BOB * sin(S.t * 1.9)
end
function K.setOn(on)
    if S.dead or S.summon then return end
    local u = S.user
    if on then
        if S.on or not (u and u.x) then return end
        S.on = true
        S.face = u.face; S.fs = S.face
        S.A.x, S.A.y = K.home(); S.vx, S.vy = 0, 0
        S.summon = { dir = 1, t0 = S.t }
        S.engage, S.pending, S.act = nil, nil, nil
        K.dustAt(S.A.x, (u.floor or u.y - 1) + 0.1, 3, 0.6, 2)
        K.ring(S.A.x, S.A.y - 0.3, 0.7, TINT_TEAL, 0.5)
        playCues(CONFIG.SND_SUMMON)
        log("[Dust Devil] the stand comes out")
    else
        if not S.on then return end
        if S.act then S.goAway = true; return end           -- (it finishes its move first)
        S.goAway, S.pending, S.engage, S.queued = nil, nil, nil, nil
        K.guardEnd(false)
        S.summon = { dir = -1, t0 = S.t }
        playCues(CONFIG.SND_AWAY)
        log("[Dust Devil] the stand goes away")
    end
end
function K.summonStep()
    if S.goAway and not S.act then S.goAway = nil; K.setOn(false) end
    if S.outT and S.t >= S.outT and S.user then S.outT = nil; K.setOn(true) end
    local M = S.summon
    if not M then return end
    local k = clamp((S.t - M.t0) / ((M.dir > 0) and CONFIG.SUMMON_TIME or CONFIG.DISMISS_TIME), 0, 1)
    local a = (M.dir > 0) and k or 1 - k
    S.look.rev = a
    -- it turns round and round and stands still as it is whole
    S.whirl = (a < 0.8) and (1 - a / 0.8) ^ 1.4 * 15 or nil
    S.wheel.v = 540 * (1 - a) + 60
    K.whirlFx(S.A.x, S.A.y - 0.35, 1.9, 0.8, 1.9, min(1, 3.2 * (1 - k), k * 8), 6)
    if S.frame % 3 == 0 then K.shardsAt(S.A.x + rand(-0.5, 0.5), S.A.y + rand(-1, 0.6), 1, (S.frame % 2 == 0) and TINT_TEAL or TINT_COPPER, 3) end
    K.pose(PS.low, PS.proud, easeIO(a)); S.snap = 0.5
    if k < 1 then return end
    S.summon, S.whirl = nil, nil
    S.look.rev = (M.dir > 0) and 1 or 0
    K.whirlEnd()
    if M.dir > 0 then
        S.showT, S.showP = S.t + 0.9, PS.proud              -- it shows itself off for a moment
        K.star(S.A.x, S.A.y, 1.8); K.shake(0.03, 0.15)
        playCues(CONFIG.SND_READY)
        log("[Dust Devil] the stand is out")
    else
        S.on = false
        K.hideBody()
        K.dustAt(S.A.x, S.A.y - 0.2, 3, 0.6, 1.5)
        log("[Dust Devil] the stand is away")
    end
end

-- 13a. DEATH: its user is dead or gone: it goes limp, sinks and crumbles to dust. RESET brings both back.
function K.die(why)
    if S.dead then return end
    local D = { t0 = S.t }
    S.dead = D
    K.stopAll()
    S.summon, S.whirl, S.goAway, S.queued = nil, nil, nil, nil
    if not S.on then D.done = true end
    if S.user then K.users()[tostring(S.user.rootId)] = nil end
    playCues(CONFIG.SND_DEATH)
    log("[Dust Devil] " .. why .. ": the stand dies with it (RESET brings both back)")
end
function K.deathStep()
    local D = S.dead
    if not D or D.done then return end
    local k = clamp((S.t - D.t0) / CONFIG.DEATH_TIME, 0, 1)
    K.pose(PS.limp); S.snap = 0.05
    S.wheel.want = 0
    S.A.y = S.A.y - S.dt * 0.35
    local L = S.look
    L.r, L.g, L.b = lerp(1, 0.6, k), lerp(1, 0.55, k), lerp(1, 0.5, k)
    L.rev = 1 - clamp((k - 0.4) / 0.6, 0, 1)
    if S.frame % 4 == 0 then K.dustAt(S.A.x + rand(-0.3, 0.3), S.A.y + rand(-1, 0.5), 1, 0.5, 0.6) end
    if k < 1 then return end
    D.done = true
    S.on = false
    K.hideBody()
    L.r, L.g, L.b, L.rev = 1, 1, 1, 1
    log("[Dust Devil] the stand is gone")
end
-- every move, guard, whirlwind, screw and spin ends now
function K.stopAll()
    S.act, S.pending, S.engage, S.clash, S.stag, S.row = nil, nil, nil, nil, nil, 0
    K.guardEnd(false); K.whirlEnd()
    if K.twisterEnd then K.twisterEnd(true) end
    if K.screwsEnd then K.screwsEnd() end
    if K.spinsEnd then K.spinsEnd() end
    if K.drillHide then K.drillHide() end
    if K.fistsHide then K.fistsHide() end
end
function K.resetAll()
    local gone = S.dead
    K.stopAll()
    for k in pairs(S.cd) do S.cd[k] = 0 end
    S.auto = CONFIG.START_AUTO
    S.summon, S.whirl, S.goAway, S.queued, S.threat = nil, nil, nil, nil, nil
    local L = S.look
    L.r, L.g, L.b, L.a, L.rev = 1, 1, 1, 1, 1
    S.wheel.want = 40
    local u = S.user
    if gone or not u then
        S.dead, S.user, S.on = nil, nil, false
        K.hideBody()
        S.tries, S.userAsk, S.noUserTold = 0, nil, nil
        log("[Dust Devil] reset: a new user is on its way")
        return
    end
    for i = 1, u.n do                                       -- its user is as good as new
        local h = u.hp0[i]
        if h and h > 0 then u.hp[i] = h; BUD.n = BUD.n + 1; ecall(u.parts[i], "setHealth", h) end
    end
    if not S.on then K.setOn(true) end
    log("[Dust Devil] reset")
end

---------------------------------------------------------------------
-- 14. WHERE IT FLOATS: behind its user, in front of whom it fights, or where the joystick sends it; never further from its
--     user than LEASH, and its boots never in the ground
---------------------------------------------------------------------
-- it goes to a spot (reused, so nothing new is made)
-- the nearest spot to (x, y) it may be at: inside the sphere round its user, its boots above the floor
function K.fit(x, y)
    local u = S.user
    if u.floor and not S.dead then y = max(y, u.floor - (S.lowest or -1.5) + 0.05) end
    local cx, cy = u.x, u.y + 0.4
    local dx, dy = x - cx, y - cy
    local d = sqrt(dx * dx + dy * dy)
    if d > CONFIG.LEASH then return cx + dx * CONFIG.LEASH / d, cy + dy * CONFIG.LEASH / d end
    return x, y
end
function K.goTo(x, y)
    local q, u = S.spot, S.user
    if u and u.x then x, y = K.fit(x, y) end
    q.x, q.y = x, y; S.engage = q; S.idleT = S.t
end
function K.placeStep()
    local u = S.user
    if not (u and u.x) or not S.A.x then return end
    local tx, ty, st
    local G = S.stag
    if G and S.t < G.t then tx, ty, st = G.x, G.y, 0.1
    elseif S.engage then tx, ty, st = S.engage.x, S.engage.y, CONFIG.SMOOTH[2]
    else tx, ty = K.home(); st = CONFIG.SMOOTH[1]; if not S.act then S.face = u.face end end
    tx, ty = K.fit(tx, ty)
    if abs(tx - S.A.x) > 12 or abs(ty - S.A.y) > 12 then S.A.x, S.A.y, S.vx, S.vy = tx, ty, 0, 0; return end
    S.A.x, S.vx = damp(S.A.x, tx, S.vx, st, S.dt)
    S.A.y, S.vy = damp(S.A.y, ty, S.vy, st, S.dt)
    -- two stands never float into each other
    local O = K.others()
    for i = 1, seqLen(O) do
        local ox = S.A.x - O[i].x
        if abs(ox) < CONFIG.STAND_ROOM and abs(S.A.y - O[i].y) < 1.4 then S.A.x = O[i].x + ((ox >= 0) and 1 or -1) * CONFIG.STAND_ROOM end
    end
end

---------------------------------------------------------------------
-- 15. THE AURA of its user and your kanji: as long as the stand is out
---------------------------------------------------------------------
local AU = { wispT = 0, kanjiT = 0 }
function K.auraStep()
    local u = S.user
    if not (CONFIG.AURA_ON and u and u.x and S.on and not S.dead) then
        if AU.a then give(AU.a); AU.a = nil end
        if AU.b then give(AU.b); AU.b = nil end
        return
    end
    if not AU.a then AU.a = take("aura") end
    if not AU.b then AU.b = take("aura") end
    local k = S.summon and S.look.rev or 1
    local C, W, H = CONFIG.AURA_COL, CONFIG.AURA_SIZE[1], CONFIG.AURA_SIZE[2]
    local x, y = u.x, u.y + CONFIG.AURA_DROP
    local pulse = 0.5 + 0.5 * sin(S.t * 3.1)
    if S.frame % 2 == 0 then
        if AU.a then
            sprDraw(AU.a, x, y, 0, W * (1 + 0.07 * pulse), H * (1 + 0.05 * pulse))
            sprColor(AU.a, C[1], C[2], C[3], k * CONFIG.AURA_ALPHA * (0.8 + 0.2 * pulse))
        end
    elseif AU.b then
        sprDraw(AU.b, x, y + 0.1, 0, W * 0.6, H * (0.8 + 0.09 * sin(S.t * 5.3)))
        sprColor(AU.b, 1, 1, 1, k * CONFIG.AURA_ALPHA * 0.5)
    end
    if S.summon or over() then return end
    if S.t >= AU.wispT then
        AU.wispT = S.t + CONFIG.AURA_WISP * rand(0.8, 1.3)
        local w = rand(0.10, 0.19)
        fx(S.orbs, "orb", x + rand(-W, W) * 0.32, y + rand(-H * 0.4, H * 0.15), 0, w, w, rand(0.6, 1), rand(-0.15, 0.15), rand(0.7, 1.4), X(C, 0.9))
    end
    if CONFIG.KANJI_ON and S.t >= AU.kanjiT then
        AU.kanjiT = S.t + CONFIG.KANJI_EVERY * rand(0.8, 1.25)
        local side = (math.random() < 0.5) and -1 or 1
        K.kanjiAt(u.x + side * rand(0.5, 1.05), u.y + rand(-0.4, 0.8), rand(CONFIG.KANJI_SIZE[1], CONFIG.KANJI_SIZE[2]))
    end
end

---------------------------------------------------------------------
-- 16. OTHER STANDS. Every stand chip on the map writes in one shared table where it is and what it is doing (the table of
--     The Gold and the older stands). Blows that meet in the air clash; a blow that lands on another stand hurts its user.
---------------------------------------------------------------------
local ACT_AS = { jab = "jab", drill = "punch", barrage = "barrage" }        -- (what its moves are called there)
local OTHERS, SEEN = {}, {}
function K.others() return OTHERS end
function K.world()
    if type(shared) ~= "table" then return {} end
    if type(shared.stand_world) ~= "table" then shared.stand_world = {} end
    return shared.stand_world
end
function K.publish()
    local W = K.world()
    local me = W[S.key]
    if type(me) ~= "table" then me = { inbox = {} }; W[S.key] = me end
    local A = S.act
    me.beat = (me.beat or 0) + 1
    me.x, me.y, me.face = S.A.x, S.A.y, S.face
    me.on = S.on and not S.dead and not S.summon and fin(S.A.x)
    me.user = S.user and S.user.rootId
    me.atk = A and not A.over and ACT_AS[A.kind] or nil
    me.atkT0 = me.atk and A.t0 or nil
    me.guard = S.ward ~= nil
    local C = S.clash
    me.score = (C and C.score) or (S.t < (S.keepT or 0) and S.keepScore) or 0       -- (still there for the other to read when it is over)
    -- the others: one whose beat stops for a second is gone
    local n = 0
    for key, E in pairs(W) do
        if key ~= S.key and type(E) == "table" then
            local sn = SEEN[key]
            if not sn then sn = {}; SEEN[key] = sn end
            if sn.beat ~= E.beat or not sn.t then sn.beat, sn.t = E.beat, S.t end
            if sn.atkT0 ~= E.atkT0 then sn.atkT0, sn.atkAt = E.atkT0, S.t end           -- (when its move began, on this chip's own clock)
            if C and C.key == key and fin(E.score) then C.theirs = max(C.theirs or 0, E.score) end
            if S.t - (sn.t or S.t) > 5 then W[key] = nil; SEEN[key] = nil
            elseif S.t - sn.t < 1 and E.on and fin(E.x) and fin(E.y) and E.user ~= me.user then
                n = n + 1; E.key = key; OTHERS[n] = E
            end
        end
    end
    for i = seqLen(OTHERS), n + 1, -1 do OTHERS[i] = nil end
end
function K.other(key)
    for i = 1, seqLen(OTHERS) do if OTHERS[i].key == key then return OTHERS[i] end end
    return nil
end
function K.send(key, msg)
    local E = K.world()[key]
    if type(E) ~= "table" then return end
    if type(E.inbox) ~= "table" then E.inbox = {} end
    local n = seqLen(E.inbox)
    if n < 24 then E.inbox[n + 1] = msg end
end
function K.clashFx(x, y, small)
    K.star(x, y, small and rand(0.8, 1.2) or 1.9)
    if not small then
        K.ring(x, y, 0.5, TINT_HOT, 0.4); K.shardsAt(x, y, 3, TINT_COPPER, 6); K.shake(0.07, 0.18)
    end
    if S.t >= (S.clashSnd or 0) then
        S.clashSnd = S.t + (small and 0.14 or 0)
        playCues(small and CONFIG.SND_CLASH_FAST or CONFIG.SND_CLASH)
    end
end
-- called as one of its blows lands at (x, y); true = it met another stand's blow, and lands on nothing
function K.strike(kind, x, y, dmg)
    for i = 1, seqLen(OTHERS) do
        local E = OTHERS[i]
        local dx = E.x - S.A.x
        if abs(dx) < CONFIG.CLASH_RANGE and abs(E.y - S.A.y) < 1.5 and dx * S.face > 0 then
            if E.atk and E.face == ((dx > 0) and -1 or 1) then
                local C = S.clash
                local again = C and C.key == E.key and S.t < C.till + 0.3
                if not again then C = { key = E.key, score = 0, n = 0 }; S.clash = C; S.n.clash = S.n.clash + 1 end
                C.till, C.n = S.t + CONFIG.CLASH_HOLD, C.n + 1
                K.clashFx((x + E.x - E.face * 0.55) * 0.5, (y + E.y) * 0.5, again and kind == "barrage")
                -- how strong it is, and a little more for the stand that began first
                local mine = (CONFIG.CLASH_POWER[kind] or 1) * rand(0.85, 1.15)
                local sn = SEEN[E.key]
                if S.act and sn and sn.atkAt and S.act.t0 < sn.atkAt then mine = mine + CONFIG.CLASH_FIRST end
                C.score = C.score + mine
                if kind == "barrage" and E.atk == "barrage" then return true end        -- (the last blow decides)
                local theirs = CONFIG.CLASH_POWER[E.atk] or 1
                if mine > theirs + CONFIG.CLASH_MARGIN then
                    K.send(E.key, { dmg = dmg * 0.6, x = S.A.x, dir = S.face, stagger = 0.45, kind = kind })
                    log("[Dust Devil] clash won (" .. kind .. " against " .. tostring(E.atk) .. ")")
                    return false
                end
                log("[Dust Devil] clash " .. ((theirs > mine + CONFIG.CLASH_MARGIN) and "lost" or "even") .. " (" .. kind .. " against " .. tostring(E.atk) .. ")")
                return true
            end
            if abs(x - E.x) < CONFIG.STAND_HITBOX[1] + 0.3 and abs(y - E.y) < CONFIG.STAND_HITBOX[2] then
                K.send(E.key, { dmg = dmg, x = S.A.x, dir = S.face, kind = kind, stagger = (kind == "punch") and 0.35 or nil })
                K.star(E.x - S.face * 0.2, y, 0.9)
            end
        end
    end
    return false
end
-- the end of a barrage that met another barrage: only the winner's last blow lands. true = it lost
function K.finish(A)
    local C = S.clash
    if not C or not A.clashN then return false end
    local E = K.other(C.key)
    local theirs = C.theirs or 0
    S.clash, S.keepT, S.keepScore = nil, S.t + 1.2, C.score
    local won = C.score >= theirs
    if won and E then
        K.send(C.key, { dmg = CONFIG.CLASH_END, x = S.A.x, dir = S.face, stagger = 0.8, kind = "finish" })
        K.clashFx(E.x - E.face * 0.4, E.y, false)
    end
    log(string.format("[Dust Devil] %s the barrage clash (%.0f to %.0f)", won and "won" or "lost", C.score, theirs))
    return not won
end
-- what other stands did to this one since the last tick
function K.inboxStep()
    local me = K.world()[S.key]
    local box = type(me) == "table" and me.inbox
    local n = seqLen(box)
    for i = 1, n do
        local m = box[i]
        box[i] = nil
        if type(m) == "table" and S.on and not S.dead then
            local blocked = S.ward and m.x and (m.x - S.A.x) * S.face > 0
            if m.dmg then K.standHurt(m.dmg, m.x, m.kind) end
            if m.stagger and not blocked and not S.dead then
                K.letGo()
                S.act, S.pending, S.clash, S.row = nil, nil, nil, 0
                local d = m.dir or ((m.x and m.x < S.A.x) and 1 or -1)
                S.stag = { x = S.A.x + d * CONFIG.STAGGER_DIST * m.stagger / 0.5, y = S.A.y + 0.15, t = S.t + m.stagger }
                S.jit = 0.08
                log("[Dust Devil] knocked back by another stand's " .. tostring(m.kind))
            end
        end
    end
end
