---------------------------------------------------------------------
-- STAND SYSTEM: one state for the stand, its link with its user, the user's aura, flying to a target
-- before a move, the target its user picks, clashes with other stands, and its death.
-- Everything is in the SYS table (the game allows only 200 top-level locals).
---------------------------------------------------------------------

-- 1. STATE: what the stand is doing now, worked out from one place every time it is asked
function SYS.state()
    if S.dead then return "death" end
    local M = S.summon
    if M then return (M.dir > 0) and "summoning" or "dismissing" end
    if not S.on then return "away" end
    if S.clash and S.t < S.clash.till then return "clashing" end
    local A = S.act
    if A then return CONFIG.STATE_NAMES[A.kind] or A.kind end
    if (S.queue or 0) > 0 or S.queueHeavy then return "punch" end
    if S.ward then return "guarding" end
    if S.pending then return "approaching" end
    if S.engage then return "fighting" end
    if S.returning then return "returning" end
    return S.user and "following" or "idle"
end
-- may a button start now? (STAND, AUTO, TARGET and RESET always may, except STAND while dead)
function SYS.allow(id)
    local st = SYS.state()
    if id == "reset" then return true end
    if st == "death" then return false, "its user is dead (press RESET)" end
    if id == "stand" or id == "auto" or id == "target" then return true end
    if st == "summoning" or st == "dismissing" or st == "away" then return false, "the stand is " .. st end
    if id == "guard" then return true end           -- GUARD itself checks that no move is running
    if st == "clashing" then return false, "it is clashing" end
    if st == "guarding" then return false, "it is guarding (press GUARD to lower it)" end
    return true
end
-- the AI stays out of the way while the stand is appearing, going away, dead, clashing, guarding or flying in
function SYS.aiHold()
    if S.dead or S.summon then return true end
    if S.clash and S.t < S.clash.till then return true end
    if S.ward and not S.ward.ai then return true end
    if S.pending then
        if not S.user then                           -- walking stand: it walks to the target
            local x = SYS.target()
            if x and fin(S.A.x) then S.move = ((x >= S.A.x) and 1 or -1) * CONFIG.RUN_SPEED end
        end
        return true
    end
    return false
end

-- 2. TARGETS: the one its user picked with TARGET, else the nearest living thing (or other stand)
function SYS.selected()
    local sel = S.sel
    if not sel then return nil end
    if sel.R then
        if not sel.R.dead and S.life.roots[sel.R.rid] == sel.R and sel.R.x then return sel.R end
    elseif sel.key then
        local E = SYS.other(sel.key)
        if E then return nil, E end
    end
    S.sel = nil
    log("[Stand] its target is gone")
    return nil
end
function SYS.target()
    local R, E = SYS.selected()
    if R then return R.x, R.y, R end
    if E then return E.x, E.y, nil, E end
    local ox = (S.user and S.user.x) or S.A.x
    local oy = (S.user and S.user.y) or S.A.y
    if not fin(ox) then return nil end
    local best, bd, bestE
    for _, Q in pairs(S.life.roots) do
        if Q.x and not Q.dead then
            local d = sqrt((Q.x - ox) ^ 2 + (Q.y - oy) ^ 2)
            if d <= CONFIG.TARGET_RANGE and (not bd or d < bd) then best, bd = Q, d end
        end
    end
    local O = SYS.others()
    for i = 1, seqLen(O) do
        local Q = O[i]
        local d = sqrt((Q.x - ox) ^ 2 + (Q.y - oy) ^ 2)
        if d <= CONFIG.TARGET_RANGE and (not bd or d < bd) then best, bd, bestE = nil, d, Q end
    end
    if bestE then return bestE.x, bestE.y, nil, bestE end
    if best then return best.x, best.y, best end
    return nil
end
-- TARGET: picks the next living thing or stand, nearest to its user first; a marker shows which
function SYS.pickTarget()
    local ox = (S.user and S.user.x) or S.A.x
    local oy = (S.user and S.user.y) or S.A.y
    if not fin(ox) then return busy("it does not know where it is yet") end
    local list = {}
    for _, Q in pairs(S.life.roots) do
        if Q.x and not Q.dead then
            local d = sqrt((Q.x - ox) ^ 2 + (Q.y - oy) ^ 2)
            if d <= CONFIG.TARGET_RANGE then list[seqLen(list) + 1] = { R = Q, d = d } end
        end
    end
    local O = SYS.others()
    for i = 1, seqLen(O) do
        local d = sqrt((O[i].x - ox) ^ 2 + (O[i].y - oy) ^ 2)
        if d <= CONFIG.TARGET_RANGE then list[seqLen(list) + 1] = { key = O[i].key, d = d } end
    end
    if seqLen(list) == 0 then S.sel = nil; return busy("nothing to target") end
    safeSort(list, "d")
    S.selN = ((S.selN or 0) % seqLen(list)) + 1
    if S.sel and S.t - (S.selT or 0) > 4 then S.selN = 1 end      -- a fresh press starts from the nearest
    S.sel, S.selT = list[S.selN], S.t
    S.why = "target " .. S.selN .. " of " .. seqLen(list) .. (S.sel.key and " (a stand)" or "")
    return true
end
function SYS.markStep()
    if not S.sel or not S.on or S.dead or S.t < (S.markT or 0) then return end
    S.markT = S.t + 0.45
    local R, E = SYS.selected()
    local x = (R and R.x) or (E and E.x)
    local y = (R and R.y) or (E and E.y)
    if x then ringAt(x, y + 1.0, 0.4, 0.8, CONFIG.TARGET_COL) end
end

-- 3. FLYING IN: a move pressed far from its target makes the stand fly (or walk) there first
function SYS.request(kind, start, reach)
    if S.act or (S.queue or 0) > 0 or S.queueHeavy then return busy("busy with another move") end
    local x, y = SYS.target()
    if not x or not fin(S.A.x) then return start() end                 -- nothing around: it strikes the air
    local side = (x >= S.A.x) and 1 or -1
    if abs(x - S.A.x) <= reach + 0.2 and abs(y - S.A.y) < 1.4 then S.face = side; return start() end
    if S.user and fin(S.user.x) and sqrt((x - S.user.x) ^ 2 + (y - S.user.y) ^ 2) > CONFIG.REACH_MAX then
        return busy("the target is outside its " .. CONFIG.LEASH .. " m range around its user")
    end
    S.pending = { kind = kind, start = start, reach = reach, t0 = S.t }
    S.returning = nil
    S.why = kind .. ": flying to the target"
    return true
end
function SYS.pendingStep()
    if S.act then S.lastActT = S.t end
    local Pd = S.pending
    if not Pd then
        -- after its move it floats back beside its user (AUTO keeps fighting by itself)
        local u = S.user
        if u and S.engage and not S.act and (S.queue or 0) == 0 and not S.queueHeavy and not S.ward
           and not S.auto and S.t - (S.lastActT or 0) > CONFIG.RETURN_AFTER then
            S.engage, S.returning = nil, true
        end
        if S.returning and u and fin(u.x) then
            local rx = u.x - u.face * CONFIG.FOLLOW_OFFSET[1]
            if abs(S.A.x - rx) < 0.3 or S.engage then S.returning = nil end
        end
        return
    end
    if S.t - Pd.t0 > CONFIG.APPROACH_TIME then
        S.pending, S.engage = nil, nil
        log("[Stand] " .. Pd.kind .. ": could not reach the target")
        return
    end
    local x, y = SYS.target()
    if not x then S.pending = nil; return end
    local side = (x >= S.A.x) and 1 or -1
    S.face = side
    if S.user then S.engage = { x = x - side * Pd.reach * 0.8, y = y + 0.25 } end
    if abs(x - S.A.x) <= Pd.reach + 0.2 and abs(y - S.A.y) < 1.4 then
        S.pending = nil
        local ok, r = pcall(Pd.start)
        if not ok then log("[Stand][error] " .. Pd.kind .. ": " .. tostring(r)) end
    end
end

-- 4. THE LINK: its user's damage is the stand's damage and the stand's is its user's.
-- Both are tougher: only part of every hit is kept (less while guarding), hard launches are slowed,
-- and when its user dies the stand dies with it.
function SYS.taken() return S.ward and CONFIG.GUARD_TAKEN or CONFIG.DURABILITY end
function SYS.linkStep()
    local u = S.user
    if not u or S.dead then return end
    if not isValid(u.core) then if CONFIG.LINK_USER then SYS.die("its user is gone") end; return end
    if S.frame % CONFIG.LINK_EVERY ~= 0 then return end
    u.hp = u.hp or {}
    local taken, tot, lost = SYS.taken(), 0, 0
    for i = 1, min(seqLen(u.parts), CONFIG.MAX_PARTS) do
        local p = u.parts[i]
        if isValid(p) then
            local h = call(p, "getHealth")
            if fin(h) then
                local was = u.hp[p._id]
                if was and h < was - 0.01 then
                    -- durability: part of the hit is given back (a part already at 0 stays there: that blow killed)
                    local back = (h > 0) and (was - h) * (1 - taken) or 0
                    if back > 0.01 then
                        h = min(was, h + back)
                        BUD.n = BUD.n + 1; pcall(p.setHealth, p, h)
                    end
                    lost = lost + (was - h)
                end
                u.hp[p._id] = h
                tot = tot + h
                if not u.head and lowName(p) == "head" then u.head = p end
            end
        end
    end
    if not u.hp0 or tot > u.hp0 then u.hp0 = tot end
    u.total = tot
    if lost > 0.5 and S.on then SYS.flinch() end                      -- the stand feels its user's pain
    if lost > 0.5 then S.userHurtT = S.t end
    local core = u.hp[u.core._id]
    local head = u.head and isValid(u.head) and u.hp[u.head._id]
    if (core and core <= 0) or (head and head <= 0) or (u.hp0 > 0 and tot <= u.hp0 * CONFIG.DEATH_AT) then
        if CONFIG.LINK_USER then SYS.die("its user died") end
    end
end
function SYS.flinch()
    S.hurtT = S.t + 0.15
    if S.P then S.P.jitter = max(S.P.jitter or 0, 0.04) end
end
-- damage that reaches the stand (a blow from another stand, something thrown into it):
-- guarding from the front blocks most of it; whatever is left goes to its user
function SYS.standHurt(dmg, fromX, kind)
    if S.dead or not S.on or not fin(S.A.x) or not fin(dmg) or dmg <= 0 then return end
    local front = fromX and ((fromX - S.A.x) * S.face > 0)
    local blocked = S.ward and front
    if blocked then
        SYS.armSparks()
        S.ward.hitN = (S.ward.hitN or 0) + 1
        if S.t >= (S.blockSndT or 0) then S.blockSndT = S.t + 0.12; playCues(CONFIG.CUE_BLOCK) end
    else
        SYS.flinch()
        sparkAt(S.A.x + S.face * 0.2, S.A.y, 0.7)
        if S.t >= (S.hurtSndT or 0) then S.hurtSndT = S.t + 0.15; playCues(CONFIG.CUE_STAND_HURT) end
    end
    -- the same damage reaches its user, shared over its body parts (like a real blow spreads through a body)
    local take = dmg * (blocked and CONFIG.GUARD_TAKEN or CONFIG.DURABILITY)
    local u = S.user
    if u and isValid(u.core) then
        local alive, n = {}, 0
        for i = 1, min(seqLen(u.parts), CONFIG.MAX_PARTS) do
            local p = u.parts[i]
            local h = isValid(p) and ((u.hp and u.hp[p._id]) or call(p, "getHealth"))
            if fin(h) and h > 0 then n = n + 1; alive[n] = p end
        end
        for i = 1, n do
            local p = alive[i]
            local h = call(p, "getHealth")
            if fin(h) then
                local nh = max(0, h - take / n)
                BUD.n = BUD.n + 1; pcall(p.setHealth, p, nh)
                if u.hp then u.hp[p._id] = nh end
            end
        end
    end
    S.standHits = (S.standHits or 0) + 1
end
function SYS.armSparks()
    local P = S.P
    if not P then return end
    for _, front in ipairs({ true, false }) do
        local x, y = fistPos(P, front)
        if x then sparkAt(x + S.face * 0.1, y + rand(-0.15, 0.15), rand(0.45, 0.7)) end
    end
    if S.t >= (S.shieldFlashT or 0) then S.shieldFlashT = S.t + 0.1; flashAt(S.A.x + S.face * 0.45, S.A.y, 1.0, CONFIG.GUARD_COL) end
end
-- something flying fast into the stand hurts it (and so its user)
function SYS.threatStep()
    local T = S.threat
    if not T or not S.on or S.dead or not fin(S.A.x) then return end
    if abs(T.x - S.A.x) > CONFIG.STAND_HITBOX[1] or abs(T.y - S.A.y) > CONFIG.STAND_HITBOX[2] then return end
    S.hitBy = S.hitBy or {}
    local id = T.e and T.e._id
    if id and S.t < (S.hitBy[id] or 0) then return end
    if id then S.hitBy[id] = S.t + 0.4 end
    SYS.standHurt(T.speed * CONFIG.IMPACT_DAMAGE, T.x, "impact")
    if S.ward then push(T.e, ((T.x >= S.A.x) and 1 or -1) * 6, 2) end
end
-- hard to launch: when its user is thrown faster than KNOCK_MAX, every part is slowed to it
function SYS.steadyStep()
    local u = S.user
    if not u or S.dead or S.frame % 2 ~= 0 or not isValid(u.core) then return end
    local vx, vy = getVel(u.core)
    if not (fin(vx) and fin(vy)) then return end
    local sp = sqrt(vx * vx + vy * vy)
    local lim = S.ward and CONFIG.KNOCK_MAX_GUARD or CONFIG.KNOCK_MAX
    if sp <= lim then return end
    local r = lim / sp
    for i = 1, min(seqLen(u.parts), CONFIG.MAX_PARTS) do
        local p = u.parts[i]
        if isValid(p) then
            local ox, oy = getVel(p)
            if fin(ox) and fin(oy) then setVel(p, ox * r, oy * r) end
        end
    end
end
-- a hurt stand flashes red; a guarding one glows with the guard colour
function SYS.tintStep()
    local P = S.P
    if not P or S.dead then return end
    local want = (S.t < (S.hurtT or 0)) and CONFIG.HURT_TINT or (S.ward and CONFIG.GUARD_TINT) or nil
    if want then P.tint, S.tinted = want, true
    elseif S.tinted then P.tint, S.tinted = { 1, 1, 1 }, nil end
    if S.t >= (S.hurtT or 0) and not S.summon and (P.jitter or 0) > 0 then P.jitter = max(0, P.jitter - 0.01) end
end

-- 5. AURA: a glow around its user and wisps rising off it while the stand is out
function SYS.auraStep()
    local u = S.user
    local Au = S.auraS
    if not Au then Au = {}; S.auraS = Au end
    local show = CONFIG.AURA_ON and u and fin(u.x) and S.on and not S.dead
    if not show then
        if Au.c then give(Au.c); Au.c = nil end
        if Au.c2 then give(Au.c2); Au.c2 = nil end
        return
    end
    if not Au.c then Au.c = take("aura") end
    if not Au.c2 then Au.c2 = take("aura") end
    local M = S.summon
    local k = 1
    if M then
        k = clamp((S.t - M.t0) / ((M.dir > 0) and CONFIG.SUMMON_TIME or CONFIG.DISMISS_TIME), 0, 1)
        if M.dir < 0 then k = 1 - k end
    end
    local col, W, H = CONFIG.AURA_COL, CONFIG.AURA_SIZE[1], CONFIG.AURA_SIZE[2]
    local x, y = u.x, u.y + CONFIG.AURA_DROP
    if S.frame % 2 == 0 then
        local pulse = 0.5 + 0.5 * sin(S.t * 3.1)
        if Au.c then
            sprDraw(Au.c, x, y, 0, W * (1 + 0.06 * pulse), H * (1 + 0.04 * pulse), nil)
            sprColor(Au.c, col[1], col[2], col[3], k * CONFIG.AURA_ALPHA * (0.8 + 0.2 * pulse))
        end
        if Au.c2 then
            sprDraw(Au.c2, x, y + 0.1, 0, W * 0.62, H * (0.8 + 0.08 * sin(S.t * 5.3)), nil)
            sprColor(Au.c2, 1, 1, 1, k * CONFIG.AURA_ALPHA * 0.55)
        end
    end
    if k > 0.3 and S.t >= (Au.wispT or 0) then
        Au.wispT = S.t + CONFIG.AURA_WISP_EVERY
        orbAt(x + rand(-W * 0.32, W * 0.32), y + rand(-H * 0.35, H * 0.2), rand(0.1, 0.2), rand(0.5, 0.9), col,
              rand(-0.2, 0.2), rand(0.8, 1.6))
    end
end

-- 6. CLASHES WITH OTHER STANDS: every stand chip on the map writes where it is and what it is doing in
-- one shared table; blows that meet in the air clash, blows that land on another stand hurt its user
function SYS.world()
    if type(shared) ~= "table" then return {} end
    if type(shared.stand_world) ~= "table" then shared.stand_world = {} end
    return shared.stand_world
end
function SYS.publish()
    local W = SYS.world()
    local me = W[S.key]
    if type(me) ~= "table" then me = { inbox = {} }; W[S.key] = me end
    local A = S.act
    me.beat = (me.beat or 0) + 1
    me.x, me.y, me.face = S.A.x, S.A.y, S.face
    me.on = S.on and not S.dead and not S.summon and fin(S.A.x)
    me.user = S.user and S.user.rootId
    me.atk = A and A.kind or nil
    me.atkT0 = A and A.t0 or nil
    me.guard = S.ward ~= nil
    me.score = (S.clash and S.clash.score) or 0
    -- the others, once per tick: a stand whose beat stops for a second is gone
    local O, seen = SYS.list or {}, SYS.seen or {}
    SYS.list, SYS.seen = O, seen
    local n = 0
    for key, E in pairs(W) do
        if key ~= S.key and type(E) == "table" then
            local sn = seen[key]
            if not sn then sn = {}; seen[key] = sn end
            if sn.beat ~= E.beat then sn.beat, sn.t = E.beat, S.t end
            if S.t - (sn.t or S.t) > 5 then W[key] = nil; seen[key] = nil
            elseif S.t - sn.t < 1 and E.on and fin(E.x) and fin(E.y) and E.user ~= me.user then
                n = n + 1
                E.key = key
                O[n] = E
            end
        end
    end
    for i = n + 1, seqLen(O) do O[i] = nil end
end
function SYS.others() return SYS.list or {} end
function SYS.other(key)
    local O = SYS.others()
    for i = 1, seqLen(O) do if O[i].key == key then return O[i] end end
    return nil
end
function SYS.send(key, msg)
    local E = SYS.world()[key]
    if type(E) ~= "table" then return end
    if type(E.inbox) ~= "table" then E.inbox = {} end
    if seqLen(E.inbox) < 24 then E.inbox[seqLen(E.inbox) + 1] = msg end
end
function SYS.clashFx(x, y, again)
    sparkAt(x, y, again and rand(0.8, 1.1) or 1.5)
    flashAt(x, y, again and 0.9 or 1.6, CONFIG.CLASH_COL)
    if not again or math.random() < 0.35 then ringAt(x, y, 0.25, again and 1.0 or 2.0, CONFIG.CLASH_COL) end
    if not again then shardsAt(x, y, 3, CONFIG.CLASH_COL, 0.6); shake(CONFIG.SHAKE_HIT * 1.5) end
    if S.t >= (S.clashSndT or 0) then
        S.clashSndT = S.t + (again and 0.14 or 0)
        playCues(again and CONFIG.CUE_CLASH_RAPID or CONFIG.CUE_CLASH)
    end
end
-- called at the moment one of its blows lands; true = the blow clashed and lands on nothing
function SYS.strike(kind, fx0, fy0, dmg)
    if not fin(S.A.x) then return false end
    local O = SYS.others()
    for i = 1, seqLen(O) do
        local E = O[i]
        local dx = E.x - S.A.x
        if abs(dx) < CONFIG.CLASH_RANGE and abs(E.y - S.A.y) < 1.5 and dx * S.face > 0 then
            local facing = E.face == ((dx > 0) and -1 or 1)
            if E.atk and facing then
                -- the two blows meet half-way between the stands
                local mx, my = (fx0 + E.x - E.face * 0.55) * 0.5, (fy0 + E.y) * 0.5
                local C = S.clash
                local again = C and C.key == E.key and S.t < C.till + 0.3
                if not again then C = { key = E.key, score = 0, n = 0 }; S.clash = C end
                C.till, C.n = S.t + CONFIG.CLASH_HOLD, C.n + 1
                SYS.clashFx(mx, my, again and kind == "barrage")
                -- strength, plus a bonus for the stand whose move started first
                local mine = (CONFIG.CLASH_POWER[kind] or 1) * rand(0.85, 1.15)
                if S.act and E.atkT0 and S.act.t0 < E.atkT0 then mine = mine + CONFIG.CLASH_FIRST end
                C.score = C.score + mine
                if kind == "barrage" and E.atk == "barrage" then return true end   -- decided by the last punch
                local theirs = CONFIG.CLASH_POWER[E.atk] or 1
                if mine > theirs + CONFIG.CLASH_MARGIN then
                    -- it wins: its blow drives on into the other stand, which is knocked back
                    SYS.send(E.key, { dmg = dmg * 0.6, x = S.A.x, dir = S.face, stagger = 0.45, kind = kind })
                    log("[Stand] clash won (" .. kind .. " against " .. tostring(E.atk) .. ")")
                    return false
                end
                if theirs > mine + CONFIG.CLASH_MARGIN then log("[Stand] clash lost (" .. kind .. " against " .. tostring(E.atk) .. ")")
                else log("[Stand] clash: even (" .. kind .. " against " .. tostring(E.atk) .. ")") end
                return true
            end
            -- the other stand is not swinging at it: the blow lands on that stand (and so on its user)
            if abs(fx0 - E.x) < CONFIG.STAND_HITBOX[1] + 0.3 and abs(fy0 - E.y) < CONFIG.STAND_HITBOX[2] then
                SYS.send(E.key, { dmg = dmg, x = S.A.x, dir = S.face, kind = kind,
                                  stagger = (kind == "punch" or kind == "stab") and 0.35 or nil })
            end
        end
    end
    return false
end
-- the end of a barrage that clashed with another barrage: the higher score's finishing punch lands
function SYS.finish(A)
    local C = S.clash
    if not C or not A.clashN or A.clashN == 0 then return false end
    local E = SYS.other(C.key)
    local theirs = (E and E.score) or 0
    S.clash = nil
    if C.score >= theirs then
        if E then
            SYS.send(C.key, { dmg = CONFIG.FINISH_DAMAGE, x = S.A.x, dir = S.face, stagger = 0.8, kind = "finish" })
            SYS.clashFx(E.x - E.face * 0.4, E.y, false)
        end
        log("[Stand] won the barrage clash (" .. string.format("%.0f to %.0f", C.score, theirs) .. ")")
        return false
    end
    log("[Stand] lost the barrage clash (" .. string.format("%.0f to %.0f", C.score, theirs) .. ")")
    return true
end
-- what other stands did to this one since the last tick
function SYS.inboxStep()
    local me = SYS.world()[S.key]
    if type(me) ~= "table" or type(me.inbox) ~= "table" then return end
    local box = me.inbox
    local n = seqLen(box)
    if n == 0 then return end
    me.inbox = {}
    for i = 1, n do
        local m = box[i]
        if type(m) == "table" then
            local blocked = S.ward and m.x and ((m.x - S.A.x) * S.face > 0)
            if m.dmg then SYS.standHurt(m.dmg, m.x, m.kind) end
            if m.stagger and not blocked and not S.dead then
                S.act, S.queue, S.queueHeavy, S.pending = nil, 0, false, nil
                local d = m.dir or ((m.x and m.x < S.A.x) and 1 or -1)
                S.followAt = { x = S.A.x + d * CONFIG.STAGGER_DIST * m.stagger / 0.5, y = S.A.y + 0.2, t = S.t + m.stagger }
                S.clash = nil
                if S.P then S.P.jitter = 0.06 end
                log("[Stand] knocked back by another stand's " .. tostring(m.kind))
            end
        end
    end
end
-- two stands never pass through each other: each keeps a little room
function SYS.separate()
    if not fin(S.A.x) or not S.P then return end
    local O = SYS.others()
    for i = 1, seqLen(O) do
        local E = O[i]
        local dx = S.A.x - E.x
        if abs(dx) < CONFIG.STAND_ROOM and abs(S.A.y - E.y) < 1.4 then
            local side = (dx >= 0) and 1 or -1
            S.A.x = E.x + side * CONFIG.STAND_ROOM
            S.P.A.x = S.A.x
        end
    end
end

-- 7. DEATH: its user died (or is gone): it stops, goes limp, sinks and crumbles away
function SYS.die(why)
    if S.dead then return end
    S.dead = { t0 = S.t, why = why }
    S.act, S.queue, S.queueHeavy, S.pending, S.ward, S.clash, S.summon, S.dismissWanted = nil, 0, false, nil, nil, nil, nil, nil
    S.engage, S.sel = nil, nil
    POWERS_DO.each("stop", true)
    if S.P and not S.on then S.dead.done = true end
    playCues(CONFIG.CUE_DEATH)
    log("[Stand] " .. why .. ": the stand dies with it (RESET brings both back)")
end
function SYS.deathStep()
    local D = S.dead
    if not D or D.done or not S.P then return end
    local P = S.P
    local k = clamp((S.t - D.t0) / CONFIG.DEATH_TIME, 0, 1)
    local Q = P.pose
    armSet(Q.armF, 8 - 4 * k, 15); armSet(Q.armB, 4, 12)
    legSet(Q.legF, 6, -8); legSet(Q.legB, -4, -6)
    Q.lean, Q.head = 18 * k, -25 * k
    if fin(S.A.y) then S.A.y = S.A.y - S.dt * 0.5; P.A.y = S.A.y end
    P.alpha = CONFIG.STAND_ALPHA * (1 - k)
    P.tint, P.jitter = CONFIG.DEATH_TINT, 0.03 * k
    if S.frame % 3 == 0 and fin(S.A.x) then shardsAt(S.A.x + rand(-0.3, 0.3), S.A.y + rand(-0.9, 0.5), 1, CONFIG.DEATH_TINT, 0.5) end
    if k >= 1 then
        D.done = true
        P.hidden, P.alpha, P.jitter = true, CONFIG.STAND_ALPHA, 0
        posePuppet(P)
        S.on = false
        walkerFreeze(true)
        log("[Stand] the stand is gone")
    end
end

-- 8. STATUS: the state now, shown in the console whenever it changes
function SYS.statusStep()
    local st = SYS.state()
    if st ~= S.lastState then
        S.lastState = st
        if CONFIG.LOG_STATES then log("[Stand] state: " .. st) end
    end
    S.status = st
end

-- TARGET is a button every stand has
POWER{ id = "target", label = "TARGET", start = function() return SYS.pickTarget() end }
