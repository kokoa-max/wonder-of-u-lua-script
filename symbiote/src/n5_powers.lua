---------------------------------------------------------------------
-- 11. THE HOST: the living it bonds with. Its parts are read once a tick; the strings tie to them.
---------------------------------------------------------------------
local LINKS = { { "Head", "UpperBody" }, { "UpperBody", "MiddleBody" }, { "MiddleBody", "LowerBody" },
                { "UpperBody", "ArmF" }, { "ArmF", "HandF" }, { "UpperBody", "ArmB" }, { "ArmB", "HandB" },
                { "LowerBody", "LegF" }, { "LegF", "LowerLegF" }, { "LowerLegF", "FootF" },
                { "LowerBody", "LegB" }, { "LegB", "LowerLegB" }, { "LowerLegB", "FootB" } }
function K.hostRead()
    local H = S.host
    local alive = 0
    for i = 1, seqLen(H.parts) do
        local P = H.parts[i]
        local x, y = getPos(P.e)
        if x then
            P.x, P.y = x, y
            if P.a == nil or i % 3 == S.frame % 3 then P.a = getAngle(P.e) end
            alive = alive + 1
        end
        P.ok = x ~= nil
    end
    local C = H.core
    if not (C.ok and alive >= 2) then
        H.badT = H.badT or S.t
        if not C.x then return false end
        return S.t - H.badT < CONFIG.HOST_GRACE
    end
    H.badT = nil
    H.x, H.y = C.x, C.y
    -- the floor under it: its lowest part
    local lo = C.y
    for i = 1, seqLen(H.parts) do local P = H.parts[i]; if P.ok and P.y < lo then lo = P.y end end
    S.A.x, S.A.y = C.x, lo - 0.06
    return true
end
-- a point on a part: (lx, ly) metres from its middle, turned with it
local function onPart(P, lx, ly)
    local r = (P.a or 0) * D2R
    return P.x + lx * cos(r) - ly * sin(r), P.y + lx * sin(r) + ly * cos(r)
end
-- the web: which parts are tied together, and where on each part the strings are tied
function K.buildWeb(H)
    local by = H.byName
    local web = {}
    local sp = CONFIG.WEB_SPREAD
    local function add(a, b, n)
        if not (a and b) then return end
        for _ = 1, n do
            web[seqLen(web) + 1] = { a = a, b = b, ax = rand(-sp, sp), ay = rand(-sp, sp) * 1.5, bx = rand(-sp, sp), by = rand(-sp, sp) * 1.5 }
        end
    end
    local melon = by.UpperBody and by.LowerBody
    if melon then
        for i = 1, seqLen(LINKS) do add(by[LINKS[i][1]], by[LINKS[i][2]], CONFIG.WEB_PER_LINK) end
        for i = 1, seqLen(CONFIG.WEB_CROSS) do add(by[CONFIG.WEB_CROSS[i][1]], by[CONFIG.WEB_CROSS[i][2]], 1) end
    else
        -- not shaped like a melon: every part tied to the next and to the middle one
        for i = 2, seqLen(H.parts) do add(H.parts[i - 1], H.parts[i], 1); add(H.core, H.parts[i], 1) end
    end
    -- and one string across every part
    for i = 1, seqLen(H.parts) do
        local P = H.parts[i]
        web[seqLen(web) + 1] = { a = P, b = P, ax = -sp, ay = -sp * 1.6, bx = sp, by = sp * 1.6 }
    end
    -- strings appear from the part it landed on outward (in order of distance)
    for i = 1, seqLen(web) do
        local w = web[i]
        local d = sqrt(((w.a.x or 0) - H.land.x) ^ 2 + ((w.a.y or 0) - H.land.y) ^ 2)
        w.at = H.t0 + CONFIG.SPREAD_TIME * clamp(d / 1.2, 0, 1) + rand(0, 0.25)
    end
    H.web = web
end
function K.webStep()
    local H = S.host
    local half = S.frame % 2
    for i = 1, seqLen(H.web) do
        local w = H.web[i]
        if S.t >= w.at and w.a.ok and w.b.ok then
            if not w.c then
                w.c = K.takeStr(i)
                w.grow0 = S.t
            end
            if w.c and (i % 2 == half or S.t - w.grow0 < 0.4) then
                local x1, y1 = onPart(w.a, w.ax, w.ay)
                local x2, y2 = onPart(w.b, w.bx, w.by)
                -- a new string shoots from its first part to the second
                local q = easeIO((S.t - w.grow0) / 0.3)
                K.str(w.c, x1, y1, lerp(x1, x2, q), lerp(y1, y2, q))
            end
        elseif w.c then give(w.c); w.c = nil end
    end
end
function K.webClear(H)
    for i = 1, seqLen(H.web or {}) do local w = H.web[i]; if w.c then give(w.c); w.c = nil end end
end
-- the host turns black part by part as the strings reach it
function K.colorStep()
    local H = S.host
    local G = CONFIG.GOO_COLOR
    for i = 1, seqLen(H.parts) do
        local P = H.parts[i]
        if P.ok then
            local k = clamp((S.t - P.at) / 0.5, 0, 1)
            if H.leaving then k = 1 - clamp((S.t - H.leaveT) / 0.5, 0, 1) end
            -- a slow ripple of lighter black runs over it
            local sh = (k >= 1) and (CONFIG.SHEEN * max(0, sin(S.t * 2.2 - P.y * 3))) or 0
            local r, g, b = lerp(P.r0, G[1] + sh, k), lerp(P.g0, G[2] + sh, k), lerp(P.b0, G[3] + sh * 1.6, k)
            if not P.cr or abs(r - P.cr) + abs(g - P.cg) + abs(b - P.cb) > 0.04 then
                P.cr, P.cg, P.cb = r, g, b
                BUD.n = BUD.n + 1; pcall(P.e.setColor, P.e, r, g, b, 1)
            end
        end
    end
end
-- it keeps the host alive: takes back most of each hit at once, then heals the rest over time
function K.healStep()
    local H = S.host
    for i = 1, seqLen(H.parts) do
        local P = H.parts[i]
        local gap = S.t - (P.healT or S.t - 0.2)
        if P.ok and i % 4 == S.frame % 4 then
            P.healT = S.t
            local h = call(P.e, "getHealth")
            if fin(h) then
                P.max = max(P.max or h, h)
                H.full = max(H.full or 0, P.max)
                local full = H.full                    -- every part heals up to the healthiest part's level
                local nh = h
                if P.last and h < P.last - 0.5 then
                    nh = h + (P.last - h) * CONFIG.TOUGH
                    S.hostHurtT = S.t
                    K.bleed(P.x, P.y, 1)
                end
                nh = min(full, nh + CONFIG.HEAL_PER_SEC * clamp(gap, 0, 0.5))
                local vital = P == H.byName.Head or P == H.byName.UpperBody
                if nh > h + 0.5 and (h > 0 or not vital) then
                    BUD.n = BUD.n + 1; pcall(P.e.setHealth, P.e, nh)
                    S.healed = S.healed + (nh - h)
                end
                P.last = (h > 0 or not vital) and nh or h
            end
        end
    end
end
function K.hostDead()
    local H = S.host
    if S.frame % 6 ~= 0 then return H.deadT ~= nil and S.t - H.deadT >= CONFIG.HOST_GRACE end
    local by = H.byName
    local dead = false
    for _, n in ipairs({ "Head", "UpperBody" }) do
        local P = by[n]
        if P and P.ok then
            local h = call(P.e, "getHealth")
            if fin(h) and h <= 0 and (P.max or 0) > 0 then dead = true end
        end
    end
    if not dead then H.deadT = nil; return false end
    H.deadT = H.deadT or S.t
    return S.t - H.deadT >= CONFIG.HOST_GRACE
end

---------------------------------------------------------------------
-- 12. FINDING AND BONDING: the knot leaps onto a living and laces itself over it
---------------------------------------------------------------------
-- something bumped its block: if it is a part of a living body, it jumps on that body
function K.touchStep()
    local q = S.touchQ
    if not q or q[1] == nil then return end
    for i = 1, seqLen(q) do
        local v = q[i]; q[i] = nil
        local id = idOf(v)
        if S.form == "free" and id and not S.own[id] and not isDeviceId(id) and S.t - S.freeT >= CONFIG.REBOND_WAIT then
            local rid = rootIdOf(id)
            local living = rid ~= nil and rid ~= id
            if not living then
                local kids = call(ent(id), "getChildren")
                living = type(kids) == "table" and kids[1] ~= nil
            end
            if living and rid and not S.own[rid] and not containsAny(lowName(ent(rid)), CONFIG.NOT_LIVING_KEYWORDS) then
                local R = S.life.roots[rid]
                if not R then
                    local _, parts = collectParts(ent(rid), CONFIG.MAX_PARTS)
                    R = { rid = rid, parts = parts, core = parts[2] or parts[1], refT = S.t }
                end
                local x, y = partPos(R.core)
                if x then
                    R.x, R.y = x, y
                    log("[Nightgraft] it touched a living")
                    K.startLeap(R)
                end
            end
        end
    end
end
function K.canHost(R)
    return R and not R.dead and R.x and not S.own[R.rid] and S.t - S.freeT >= CONFIG.REBOND_WAIT
end
function K.startLeap(R)
    S.form = "leaping"
    S.leap = { R = R, t0 = S.t, x0 = S.A.x, y0 = S.A.y + CONFIG.KNOT_SIZE, info = {}, i = 1 }
    S.face = ((R.x or S.A.x) >= S.A.x) and 1 or -1
    K.walkerPark(true)
    playCues(CONFIG.CUE_GRAB)
    log("[Nightgraft] it leaps at a living")
end
function K.leapStep()
    local L = S.leap
    local R = L.R
    local tx, ty = partPos(R.core)
    if tx then L.tx, L.ty = tx, ty else tx, ty = L.tx, L.ty end
    if not tx then K.endLeap(false); return end
    -- meanwhile it reads its new host, three parts a tick
    if not L.parts then local _, ps = collectParts(ent(R.rid), CONFIG.MAX_PARTS); L.parts = ps end
    for _ = 1, 3 do
        local e = L.parts[L.i]
        if not e then break end
        L.info[L.i] = K.readPart(e)
        L.i = L.i + 1
    end
    local q = clamp((S.t - L.t0) / CONFIG.LEAP_TIME, 0, 1)
    local x = lerp(L.x0, tx, q)
    local y = lerp(L.y0, ty, q) + sin(pi * q) * 0.9
    local ang = math.deg(atan2((ty - L.y0) + cos(pi * q) * 2.8, tx - L.x0))
    K.drawKnot(x, y - CONFIG.KNOT_SIZE * 0.9, 1.5, ang * D2R)
    K.knotLook(x, y)
    if q >= 1 and not L.parts[L.i] then K.bond(R, tx, ty, L) end
end
function K.endLeap(ok)
    S.leap = nil
    if not ok then
        S.form = "free"
        local x, y = S.A.x, S.A.y
        K.walkerPark(false, x, y + 0.3)
    end
end
-- one part of the new host: where it is, its name and its own colour (to give back when it leaves)
function K.readPart(e)
    local x, y = getPos(e)
    local r0, g0, b0 = call(e, "getColor")
    local hp = call(e, "getHealth")
    if type(r0) == "table" then r0, g0, b0 = r0.r or r0[1], r0.g or r0[2], r0.b or r0[3] end
    return { e = e, x = x, y = y, a = getAngle(e) or 0, ok = x ~= nil,
             name = tostring(call(e, "getName") or ""), max = fin(hp) and hp or nil,
             r0 = fin(r0) and r0 or 1, g0 = fin(g0) and g0 or 1, b0 = fin(b0) and b0 or 1 }
end
function K.bond(R, lx, ly, L)
    local rid = R.rid
    local info = L.info
    if seqLen(info) == 0 then K.endLeap(false); return end
    local H = { rid = rid, parts = {}, byName = {}, t0 = S.t, land = { x = lx, y = ly } }
    S.own[rid] = true
    for i = 1, seqLen(info) do
        local P = info[i]
        local e = P.e
        S.own[e._id] = true
        P.x, P.y = P.x or lx, P.y or ly
        P.at = S.t + CONFIG.SPREAD_TIME * clamp(sqrt((P.x - lx) ^ 2 + (P.y - ly) ^ 2) / 1.2, 0, 1)
        H.parts[i] = P
        if P.name ~= "" and not H.byName[P.name] then H.byName[P.name] = P end
    end
    H.core = H.byName.UpperBody or H.parts[1]
    S.host, S.form, S.leap = H, "bonded", nil
    K.hideKnot()
    K.lookHide()
    K.buildWeb(H)
    S.bonds = S.bonds + 1
    S.life.roots[rid] = nil
    playCues(CONFIG.CUE_BOND)
    K.shake(0.04, 0.3)
    log("[Nightgraft] it bonds with a living (" .. seqLen(info) .. " parts): its strings spread over the body")
end
-- leaves the host: its colours come back, the strings pull off and knot up beside it
function K.leave(why)
    local H = S.host
    if not H or H.leaving then return end
    H.leaving, H.leaveT = true, S.t
    K.actClear()
    S.act = nil
    playCues(CONFIG.CUE_LEAVE)
    log("[Nightgraft] it leaves its host (" .. why .. ")")
end
function K.leaveStep()
    local H = S.host
    local q = (S.t - H.leaveT) / 0.5
    -- the strings pull back into its chest
    for i = 1, seqLen(H.web) do
        local w = H.web[i]
        if w.c and w.a.ok and w.b.ok then
            local x1, y1 = onPart(w.a, w.ax, w.ay)
            local x2, y2 = onPart(w.b, w.bx, w.by)
            local k = clamp(q, 0, 1)
            K.str(w.c, lerp(x1, H.x, k), lerp(y1, H.y, k), lerp(x2, H.x, k), lerp(y2, H.y, k))
        end
    end
    if q < 1 then return end
    for i = 1, seqLen(H.parts) do
        local P = H.parts[i]
        S.own[P.e._id] = nil
        if P.ok then BUD.n = BUD.n + 1; pcall(P.e.setColor, P.e, P.r0, P.g0, P.b0, 1) end
    end
    S.own[H.rid] = nil
    K.webClear(H)
    K.backClear()
    local x, y = H.x or S.A.x, H.y or S.A.y
    S.host, S.form, S.freeT = nil, "free", S.t
    S.A.x, S.A.y = x + S.face * 0.4, y - 0.4
    K.walkerPark(false, x + S.face * 0.4, y + 0.2)
end

---------------------------------------------------------------------
-- 13. TENDRILS: string chains that wave from the host's back, and the lashing, grabbing one
---------------------------------------------------------------------
function K.backPoint(dx, dy)
    local C = S.host.core
    return onPart(C, -S.face * (dx or 0.07), dy or 0.12)
end
function K.backStep()
    local H = S.host
    local n = CONFIG.BACK_SEGS
    local L = CONFIG.BACK_LEN / n
    for j = 1, CONFIG.BACK_TENDRILS do
        local list = S.back[j]
        if not list then list = { seed = j * 2 }; S.back[j] = list end
        -- they grow out once the strings have covered the body
        local grow = clamp((S.t - H.t0 - CONFIG.SPREAD_TIME * 0.8) / 0.6, 0, 1)
        if H.leaving then grow = 1 - clamp((S.t - H.leaveT) / 0.3, 0, 1) end
        if grow <= 0.02 then K.chainClear(list)
        else
            local x, y = K.backPoint(0.07, 0.10 - 0.05 * j)
            local pts = { x, y }
            local a = 100 + j * 22 + (S.spikeLean or 0)
            for k = 1, n do
                a = a + sin(S.t * 2.6 + j * 1.7 + k * 0.9) * 16
                local wa = (S.face > 0) and a or (180 - a)
                x, y = x + cos(wa * D2R) * L * grow, y + sin(wa * D2R) * L * grow
                pts[2 * k + 1], pts[2 * k + 2] = x, y
            end
            K.chain(list, pts, n + 1)
        end
    end
end
function K.backClear()
    for j = 1, seqLen(S.back) do K.chainClear(S.back[j]); S.back[j] = nil end
end
-- the lashing tendril: from the front of the chest out to (tx, ty), out `q` of the way, with a curve
function K.lashDraw(tx, ty, q, bulge)
    local ox, oy = onPart(S.host.core, S.face * 0.08, 0.08)
    local n = CONFIG.LASH_SEGS
    local dx, dy = tx - ox, ty - oy
    local L = sqrt(dx * dx + dy * dy)
    local nx, ny = -dy / max(L, 0.01), dx / max(L, 0.01)
    local pts = { ox, oy }
    for k = 1, n do
        local u = k / n * q
        local b = sin(pi * u / max(q, 0.01)) * (bulge or 0) * L + sin(S.t * 30 + k) * 0.02
        pts[2 * k + 1], pts[2 * k + 2] = ox + dx * u + nx * b, oy + dy * u + ny * b
    end
    S.lashSeg.seed = 1
    K.chain(S.lashSeg, pts, n + 1)
    return pts[2 * n + 1], pts[2 * n + 2]
end
function K.lashClear() K.chainClear(S.lashSeg) end
-- the nearest living on the side it faces (or on either side when `any`)
function K.target(range, any)
    local best, bd = nil, range
    for _, R in pairs(S.life.roots) do
        if R.x and not R.dead and not S.own[R.rid] then
            local dx = (R.x - S.A.x)
            local d = sqrt(dx * dx + (R.y - S.A.y - 0.6) ^ 2)
            if d < bd and (any or dx * S.face > -0.3) then best, bd = R, d end
        end
    end
    return best, bd
end

---------------------------------------------------------------------
-- 14. ATTACKS: LASH, GRAB, SPIKES (all strings)
---------------------------------------------------------------------
function K.startLash(R)
    if S.t < S.cd.lash or not R then return false end
    local tx, ty = partPos(R.core)
    if not tx then return false end
    S.face = (tx >= S.A.x) and 1 or -1
    S.act = { kind = "lash", R = R, t0 = S.t, hit = false, tx = tx, ty = ty, bulge = rand(-0.25, 0.25) }
    S.cd.lash = S.t + CONFIG.LASH_COOLDOWN
    playCues(CONFIG.CUE_LASH)
    return true
end
function K.lashStep(A)
    local T = CONFIG.LASH_TIME
    local k = S.t - A.t0
    local px, py = partPos(A.R.core)
    if px then A.tx, A.ty = px, py end
    local q
    if k < T[1] then q = easeIO(k / T[1])
    elseif k < T[1] + T[2] then
        q = 1
        if not A.hit then
            A.hit = true
            S.lashes = S.lashes + 1
            local hits, n = partsIn(A.tx, A.ty, 0.45, 0.6, 4)
            for i = 1, n do
                local h = hits[i]
                hurt(h.p, CONFIG.LASH_DAMAGE)
                push(h.p, S.face * CONFIG.LASH_PUSH, 2)
                K.bleed(h.x, h.y, 2, S.face)
            end
            if n > 0 then playCues(CONFIG.CUE_HIT) end
        end
    elseif k < T[1] + T[2] + T[3] then q = 1 - easeIO((k - T[1] - T[2]) / T[3])
    else S.act = nil; K.lashClear(); return end
    K.lashDraw(A.tx, A.ty, q, A.bulge)
end
function K.startGrab(R)
    if S.t < S.cd.grab or not R then return false end
    local tx, ty = partPos(R.core)
    if not tx then return false end
    S.face = (tx >= S.A.x) and 1 or -1
    local _, parts = collectParts(ent(R.rid), CONFIG.MAX_PARTS)
    S.act = { kind = "grab", R = R, parts = parts, t0 = S.t, phase = "out", tx = tx, ty = ty }
    S.cd.grab = S.t + CONFIG.GRAB_COOLDOWN
    playCues(CONFIG.CUE_GRAB)
    return true
end
function K.grabStep(A)
    local k = S.t - A.t0
    local px, py = partPos(A.R.core)
    if not px then S.act = nil; K.lashClear(); return end
    A.tx, A.ty = px, py
    if A.phase == "out" then
        local q = easeIO(k / 0.15)
        K.lashDraw(px, py, q, 0.15)
        if q >= 1 then A.phase, A.t1 = "pull", S.t; log("[Nightgraft] its strings hook a living and drag it in") end
    elseif A.phase == "pull" then
        -- dragged in to just in front of the host
        local hx, hy = onPart(S.host.core, S.face * 0.75, 0.2)
        for i = 1, min(seqLen(A.parts), 16) do
            local p = A.parts[i]
            local x, y = nil, nil
            if i % 2 == S.frame % 2 then x, y = partPos(p) end
            if x then setVel(p, clamp((hx - x) * CONFIG.GRAB_PULL, -20, 20), clamp((hy - y) * CONFIG.GRAB_PULL, -20, 20)) end
        end
        K.lashDraw(px, py, 1, 0)
        if S.t - A.t1 > CONFIG.GRAB_HOLD then
            -- thrown
            local G = CONFIG.GRAB_THROW
            for i = 1, min(seqLen(A.parts), 16) do setVel(A.parts[i], S.face * G[1], G[2]) end
            hurt(A.R.core, CONFIG.GRAB_DAMAGE)
            K.bleed(px, py, 3, S.face)
            playCues(CONFIG.CUE_THROW)
            K.shake(0.05, 0.2)
            S.grabs = S.grabs + 1
            A.phase, A.t2 = "back", S.t
            log("[Nightgraft] it hurls the living away")
        end
    else
        local q = 1 - easeIO((S.t - A.t2) / 0.2)
        if q <= 0 then S.act = nil; K.lashClear(); return end
        K.lashDraw(lerp(S.A.x, px, q), lerp(S.A.y + 1, py, q), q, 0)
    end
end
function K.startSpikes()
    if S.t < S.cd.spikes then return false end
    S.act = { kind = "spikes", t0 = S.t, hit = false, list = {} }
    S.cd.spikes = S.t + CONFIG.SPIKE_COOLDOWN
    playCues(CONFIG.CUE_SPIKES)
    return true
end
function K.spikesStep(A)
    local k = S.t - A.t0
    local T = CONFIG.SPIKE_TIME
    if k >= T then K.actClear(); S.act = nil; return end
    local grow = (k < 0.08) and (k / 0.08) or ((k > T - 0.15) and ((T - k) / 0.15) or 1)
    local cx, cy = S.host.core.x, S.host.core.y
    local n = CONFIG.SPIKES
    local m = 0
    for i = 1, n do
        -- spread over the upper side and both flanks (not into the floor)
        local a = (-15 + (i - 1) / (n - 1) * 210) * D2R
        local L = CONFIG.SPIKE_LEN * grow * (0.8 + 0.2 * sin(i * 2.1))
        local ex, ey = cx + cos(a) * L, cy + sin(a) * L
        -- each spike is two strings twisted together, meeting at the point
        for s2 = -1, 1, 2 do
            m = m + 1
            local c = A.list[m]
            if not c then c = K.takeStr(m); A.list[m] = c end
            if c then K.str(c, cx + cos(a + pi / 2) * 0.05 * s2, cy + sin(a + pi / 2) * 0.05 * s2, ex, ey) end
        end
    end
    if not A.hit and grow >= 1 then
        A.hit = true
        S.bursts = S.bursts + 1
        local R = CONFIG.SPIKE_RANGE
        local hits, nh = partsIn(cx, cy, R, R, 10)
        for i = 1, nh do
            local h = hits[i]
            if not S.own[h.p._id] then
                hurt(h.p, CONFIG.SPIKE_DAMAGE)
                local dx, dy = h.x - cx, h.y - cy
                local d = max(0.1, sqrt(dx * dx + dy * dy))
                push(h.p, dx / d * CONFIG.SPIKE_PUSH, dy / d * CONFIG.SPIKE_PUSH + 2)
                K.bleed(h.x, h.y, 1, (dx >= 0) and 1 or -1)
            end
        end
        K.shake(0.06, 0.2)
        log("[Nightgraft] strings burst out of it like spikes" .. ((nh > 0) and (" and hit " .. nh .. " parts") or ""))
    end
end

-- STAB: each string curves out from the chest, goes through one body part and out the other side
local function bez(a, c, b, u) return (1 - u) * (1 - u) * a + 2 * (1 - u) * u * c + u * u * b end
function K.startStab(R)
    if S.t < S.cd.stab or not R then return false end
    local tx, ty = partPos(R.core)
    if not tx then return false end
    S.face = (tx >= S.A.x) and 1 or -1
    -- the parts it stabs: spread over the body (head to legs), each one once
    local parts, picked, list = R.parts or {}, {}, {}
    local n = seqLen(parts)
    local k = min(CONFIG.STAB_STRINGS, n)
    for j = 1, k do
        local i = (k > 1) and (1 + floor((j - 1) * (n - 1) / (k - 1) + 0.5)) or 1
        local p = parts[i]
        if p and not picked[p._id] and partPos(p) then picked[p._id] = true; list[seqLen(list) + 1] = { p = p, chain = { seed = j * 3 } } end
    end
    if seqLen(list) == 0 then list[1] = { p = R.core, chain = { seed = 3 } } end
    S.act = { kind = "stab", R = R, t0 = S.t, list = list, hit = false, rip = false }
    S.cd.stab = S.t + CONFIG.STAB_COOLDOWN
    playCues(CONFIG.CUE_STAB)
    return true
end
function K.stabStep(A)
    local T = CONFIG.STAB_TIME
    local k = S.t - A.t0
    local n = seqLen(A.list)
    local q, phase
    if k < T[1] then q, phase = easeIO(k / T[1]), "out"
    elseif k < T[1] + T[2] then q, phase = 1, "hold"
    elseif k < T[1] + T[2] + T[3] then q, phase = 1 - easeIO((k - T[1] - T[2]) / T[3]), "back"
    else K.actClear(); S.act = nil; return end
    for j = 1, n do
        local L = A.list[j]
        local px, py = partPos(L.p)
        if px then L.x, L.y = px, py end
        if L.x then
            local ox, oy = onPart(S.host.core, S.face * 0.08, 0.12 - 0.06 * (j - 1) / max(1, n - 1) * 2)
            local dx, dy = L.x - ox, L.y - oy
            local d = max(0.05, sqrt(dx * dx + dy * dy))
            local ux, uy = dx / d, dy / d
            local tipx, tipy = L.x + ux * CONFIG.STAB_THROUGH, L.y + uy * CONFIG.STAB_THROUGH
            -- they fan out sideways while flying, and pull straight once they are in
            local bend = ((j - (n + 1) / 2) * 0.18 + 0.08) * ((phase == "out") and 1 or 0.25) * d
            local cx, cy = (ox + tipx) / 2 - uy * bend, (oy + tipy) / 2 + ux * bend
            local pts = {}
            for m = 0, 4 do
                local u = m / 4 * q
                pts[2 * m + 1], pts[2 * m + 2] = bez(ox, cx, tipx, u), bez(oy, cy, tipy, u)
            end
            K.chain(L.chain, pts, 5)
            L.ux, L.uy = ux, uy
        end
    end
    if phase ~= "out" and not A.hit then
        -- the strings go in
        A.hit = true
        S.stabs = S.stabs + 1
        for j = 1, n do
            local L = A.list[j]
            if L.x then
                hurt(L.p, CONFIG.STAB_DAMAGE)
                K.bleed(L.x, L.y, 2, (L.ux or S.face) >= 0 and 1 or -1)
                L.pinX, L.pinY = L.x, L.y
            end
        end
        playCues(CONFIG.CUE_HIT)
        K.shake(0.05, 0.2)
        log("[Nightgraft] its strings stab through a living (" .. n .. " strings)")
    end
    if phase == "hold" then
        -- pinned in the air where the strings caught it
        for j = 1, n do
            local L = A.list[j]
            if L.pinX and L.x then setVel(L.p, clamp((L.pinX - L.x) * 12, -15, 15), clamp((L.pinY - L.y) * 12 + 0.3, -15, 15)) end
        end
        if S.frame % 8 == 0 then local L = A.list[1 + S.frame % n]; if L.x then K.bleed(L.x, L.y, 1, S.face) end end
    elseif phase == "back" and not A.rip then
        -- torn out: the living is yanked toward it and bleeds
        A.rip = true
        for j = 1, n do
            local L = A.list[j]
            if L.x then
                push(L.p, -(L.ux or S.face) * CONFIG.STAB_RIP, 2.5)
                K.bleed(L.x, L.y, 2, -(L.ux or S.face) >= 0 and 1 or -1)
            end
        end
        playCues(CONFIG.CUE_RIP)
    end
end
-- whatever attack is running stops and its strings are put away
function K.actClear()
    local A = S.act
    K.lashClear()
    if not A then return end
    if A.kind == "spikes" and A.list then for i = 1, seqLen(A.list) do if A.list[i] then give(A.list[i]); A.list[i] = nil end end end
    if A.kind == "stab" then for j = 1, seqLen(A.list) do K.chainClear(A.list[j].chain) end end
end

---------------------------------------------------------------------
-- 14b. ITS EYE AND SHINE: one white eye (on its host's head, or in the knot) that blinks and narrows
--      when it attacks, and soft lights that slide over its black skin
---------------------------------------------------------------------
local LOOK = { eye = nil, blinkT = 0, gl = {} }
function K.eyeAt(x, y, ang, w, alpha)
    local c = LOOK.eye
    if not c then c = take("eye"); LOOK.eye = c end
    if not c then return end
    if alpha <= 0.02 then sprHide(c); return end
    if S.t > LOOK.blinkT + 0.14 and S.t > (LOOK.nextBlink or 0) then
        LOOK.blinkT = S.t; LOOK.nextBlink = S.t + rand(CONFIG.BLINK_EVERY[1], CONFIG.BLINK_EVERY[2])
    end
    local h = w * 64 / 96
    if S.t - LOOK.blinkT < 0.14 then h = h * 0.15 elseif S.act then h = h * 0.7 end
    sprDraw(c, x, y, ang, w * S.face, h, alpha)
end
function K.glintsAt(list, n, size)
    for j = 1, CONFIG.GLINTS do
        local G = LOOK.gl[j]
        if not G then G = { t0 = S.t + j * 0.7, dur = 1 }; LOOK.gl[j] = G end
        if j > n then if G.c then give(G.c); G.c = nil end
        else
            local q = (S.t - G.t0) / G.dur
            if q >= 1 or q < 0 and not G.i then
                G.t0, G.dur, G.i = S.t + rand(0, 0.8), rand(1.2, 2.2), math.random(1, max(1, seqLen(list)))
                G.lx, G.ly = rand(-0.03, 0.03), rand(-0.05, 0.05)
                q = -1
            end
            local p = list[G.i or 1]
            if q < 0 or not p then if G.c then sprHide(G.c) end
            else
                if not G.c then G.c = take("glint") end
                if G.c then
                    local x, y = p.fx(p, G.lx + q * 0.04, G.ly - q * 0.08)
                    sprDraw(G.c, x, y, 0, size, size * 0.8, CONFIG.GLINT_ALPHA * sin(pi * q) ^ 2)
                end
            end
        end
    end
end
function K.lookHide()
    if LOOK.eye then sprHide(LOOK.eye) end
    for j = 1, seqLen(LOOK.gl) do local G = LOOK.gl[j]; if G.c then give(G.c); G.c = nil end end
end
-- on its host: the eye on the head, lights over the black parts
function K.hostLook()
    local H = S.host
    local hd = H.byName.Head
    local alpha = 1
    if hd and hd.ok then
        alpha = clamp((S.t - hd.at) / 0.5, 0, 1)
        if H.leaving then alpha = alpha * (1 - clamp((S.t - H.leaveT) / 0.4, 0, 1)) end
        local x, y = onPart(hd, S.face * CONFIG.EYE_FORWARD, CONFIG.EYE_UP)
        K.eyeAt(x, y, hd.a or 0, CONFIG.EYE_SIZE, alpha)
    elseif LOOK.eye then sprHide(LOOK.eye) end
    local L = H.lookList
    if not L then
        L = {}
        for i = 1, seqLen(H.parts) do
            local P = H.parts[i]
            if P.name ~= "" and not string.find(P.name, "Foot", 1, true) and not string.find(P.name, "Hand", 1, true) then
                L[seqLen(L) + 1] = { P = P, fx = function(me, lx, ly) return onPart(me.P, lx, ly) end }
            end
        end
        H.lookList = L
    end
    local ok = {}
    for i = 1, seqLen(L) do if L[i].P.ok and S.t >= L[i].P.at + 0.5 then ok[seqLen(ok) + 1] = L[i] end end
    K.glintsAt(ok, H.leaving and 0 or min(CONFIG.GLINTS, seqLen(ok)), CONFIG.GLINT_SIZE)
end
-- in the free knot: the eye in its middle, one light
local KNOTP = { { fx = function(me, lx, ly) return LOOK.kx + lx, LOOK.ky + ly end } }
function K.knotLook(x, y)
    LOOK.kx, LOOK.ky = x, y
    K.eyeAt(x, y, 0, CONFIG.EYE_FREE_SIZE, 1)
    K.glintsAt(KNOTP, 1, CONFIG.GLINT_SIZE * 0.8)
end

---------------------------------------------------------------------
-- 15. MOVING THE HOST: a sideways speed on all its parts (every 3rd tick), and jumping
---------------------------------------------------------------------
function K.drive(want)
    local H = S.host
    if not H then return end
    if S.frame % 3 == 0 then H.cvx = getVel(H.core.e) end
    local cvx = H.cvx or 0
    if abs(want) < 0.05 and abs(cvx or 0) < 0.3 then return end
    if abs(want - (cvx or 0)) < 0.1 then return end
    local k = CONFIG.HOST_ACCEL
    for i = 1, min(seqLen(H.parts), CONFIG.MAX_PARTS) do
        local P = H.parts[i]
        if P.ok and i % 3 == S.frame % 3 then
            local vx, vy = getVel(P.e)
            setVel(P.e, vx + (want - vx) * k, vy)
        end
    end
end
function K.jump()
    local H = S.host
    if S.t - S.jumpT < CONFIG.JUMP_COOLDOWN then return end
    if H then
        local _, vy = getVel(H.core.e)
        if abs(vy or 0) > 1.5 then return end
        S.jumpT = S.t
        for i = 1, min(seqLen(H.parts), CONFIG.MAX_PARTS) do
            local P = H.parts[i]
            if P.ok then local vx = getVel(P.e); setVel(P.e, vx, CONFIG.JUMP_SPEED) end
        end
    elseif S.walker and not S.walker.parked then
        S.jumpT = S.t
        setVel(S.walker.e, S.walker.vx, CONFIG.JUMP_SPEED * 0.8); S.walker.vy = CONFIG.JUMP_SPEED * 0.8
    end
    playCues(CONFIG.CUE_CREEP)
end

---------------------------------------------------------------------
-- 16. THE MIND (AUTO): free, it goes after the nearest living; bonded, it fights with its host
---------------------------------------------------------------------
function K.wander(speed)
    if not S.goalX or S.t > S.wanderT or abs(S.goalX - S.A.x) < 0.3 then
        S.goalX = (S.home or S.A.x) + rand(-CONFIG.WANDER_RANGE, CONFIG.WANDER_RANGE)
        S.wanderT = S.t + rand(3, 7)
    end
    local dx = S.goalX - S.A.x
    if abs(dx) < 0.3 then S.wantVx = 0 else S.face = (dx > 0) and 1 or -1; S.wantVx = S.face * speed end
end
function K.freeAuto()
    S.home = S.home or S.A.x
    local R = S.life.near
    if R and K.canHost(R) and (S.life.nearD or 99) < CONFIG.SEEK_RANGE then
        local dx = R.x - S.A.x
        S.face = (dx >= 0) and 1 or -1
        if abs(dx) < CONFIG.LEAP_RANGE and abs(R.y - S.A.y) < 2.2 then K.startLeap(R); S.wantVx = 0
        else S.wantVx = S.face * CONFIG.CREEP_SPEED end
    else
        K.wander(CONFIG.CREEP_SPEED * 0.5)
    end
end
function K.bondedAuto()
    local R, d = K.target(CONFIG.LASH_RANGE + 3, true)
    if not R then S.wantVx = 0; return end
    local dx = R.x - S.A.x
    S.face = (dx >= 0) and 1 or -1
    if S.act then S.wantVx = 0; return end
    -- strings burst out when it is crowded, or when its host is being hurt up close
    local close = 0
    for _, Q in pairs(S.life.roots) do
        if Q.x and not Q.dead and abs(Q.x - S.A.x) < CONFIG.SPIKE_RANGE and abs(Q.y - S.A.y - 0.6) < CONFIG.SPIKE_RANGE then close = close + 1 end
    end
    if close >= CONFIG.AUTO_SPIKES_AT or (close >= 1 and S.t - (S.hostHurtT or -99) < 1) then
        if K.startSpikes() then return end
    end
    if d <= CONFIG.STAB_RANGE and S.t >= S.cd.stab and math.random() < CONFIG.AUTO_STAB_CHANCE then
        if K.startStab(R) then return end
    end
    if d <= CONFIG.LASH_RANGE then
        if d >= CONFIG.AUTO_LASH_FROM and math.random() < CONFIG.AUTO_GRAB_CHANCE and S.t >= S.cd.grab then
            if K.startGrab(R) then return end
        end
        if K.startLash(R) then return end
    end
    -- drives its host toward the prey, stopping within lashing reach
    if abs(dx) > CONFIG.LASH_RANGE * 0.6 then S.wantVx = S.face * CONFIG.HOST_SPEED else S.wantVx = 0 end
end

---------------------------------------------------------------------
-- 17. YOUR CONTROLS: the joystick and buttons are read straight from the panel (one wire)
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
    if not S.padTold then S.padTold = true; log("[Nightgraft] your panel: " .. seqLen(list) .. " controls found") end
end
function K.padValue(el, gate)
    local UI = uicontrol or UIControl
    local id = devId(CONFIG.PAD_INPUT)
    if PAD.dead or not el or not id or type(UI) ~= "table" or type(UI.getValue) ~= "function" then return nil end
    local ok, a, b = pcall(UI.getValue, id, el, gate)
    if not ok then PAD.dead = true; log("[Nightgraft] the panel cannot be read: controls off"); return nil end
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
function K.controlStep()
    K.padElements()
    local jx, jy = K.stick()
    local B = {}
    for _, n in ipairs(CONFIG.BUTTONS) do B[n] = K.pressed(n) end
    if B.auto then
        S.auto = not S.auto
        S.wantVx = 0
        log("[Nightgraft] AUTO " .. (S.auto and "on: it acts on its own" or "off: you have control"))
    end
    local moved = abs(jx) > CONFIG.JOY_DEAD or abs(jy) > CONFIG.JOY_DEAD
    local anyBtn = B.lash or B.grab or B.spikes or B.stab or B.bond or B.jump
    if S.auto and (moved or anyBtn) then
        S.auto = false
        log("[Nightgraft] you have control (" .. (moved and "joystick" or "button") .. "). Press AUTO to let it act on its own.")
    end
    if S.auto then return end
    S.wantVx = 0
    if abs(jx) > CONFIG.JOY_DEAD then
        S.face = (jx > 0) and 1 or -1
        local sp = (S.form == "bonded") and CONFIG.HOST_SPEED or CONFIG.CREEP_SPEED * 1.6
        S.wantVx = S.face * sp * clamp(abs(jx) / 0.85, 0.3, 1)
    end
    if (jy > CONFIG.JOY_UP and not S.stickUp) or B.jump then K.jump() end
    S.stickUp = jy > CONFIG.JOY_UP
    if B.bond then
        if S.form == "bonded" then K.leave("you pressed BOND")
        elseif S.form == "free" then
            local R = S.life.near
            S.freeT = -99
            if R and R.x and abs(R.x - S.A.x) < CONFIG.BOND_RANGE and not R.dead then K.startLeap(R)
            else log("[Nightgraft] bond: no living within " .. CONFIG.BOND_RANGE .. " m (it senses " .. S.life.n .. ")") end
        end
    end
    if S.form ~= "bonded" or S.act or (S.host and S.host.leaving) then return end
    if B.lash then
        local R = K.target(CONFIG.LASH_RANGE)
        if R then K.startLash(R) else log("[Nightgraft] lash: no living in reach on that side") end
    elseif B.grab then
        local R = K.target(CONFIG.GRAB_RANGE)
        if R then K.startGrab(R) else log("[Nightgraft] grab: no living in reach on that side") end
    elseif B.spikes then K.startSpikes()
    elseif B.stab then
        local R = K.target(CONFIG.STAB_RANGE)
        if R then K.startStab(R) else log("[Nightgraft] stab: no living in reach on that side") end
    end
end

---------------------------------------------------------------------
-- 18. EACH TICK
---------------------------------------------------------------------
function K.step()
    if S.form == "free" then
        if S.auto then K.freeAuto() end
        -- touching a living: it jumps on and bonds, whether you are steering it or not
        if S.form == "free" then K.touchStep() end
        if S.form == "free" then
            local R = S.life.near
            if R and K.canHost(R) and abs(R.x - S.A.x) < CONFIG.TOUCH_BOND and abs(R.y - S.A.y) < 2.2 then K.startLeap(R) end
        end
        if S.form ~= "free" then return end
        if S.life.n ~= S.sensedN then
            S.sensedN = S.life.n
            log("[Nightgraft] it senses " .. S.life.n .. " living(s)" .. (S.life.nearD and string.format(", nearest %.1f m away", S.life.nearD) or ""))
        end
        K.walkerDrive(S.wantVx)
        local Wk = S.walker
        local move = Wk and abs(Wk.vx or 0) or 0
        K.drawKnot(S.A.x, S.A.y, 1 + min(move, 2) * 0.08, 0)
        K.knotLook(S.A.x, S.A.y + CONFIG.KNOT_SIZE * 0.9)
        if move > 0.5 and S.t - (S.creepT or 0) > 0.6 then S.creepT = S.t; playCues(CONFIG.CUE_CREEP) end
    elseif S.form == "leaping" then
        K.leapStep()
    elseif S.form == "bonded" then
        local H = S.host
        if not K.hostRead() then K.leave("its host is gone"); H.leaveT = S.t - 1; K.leaveStep(); return end
        if H.leaving then K.colorStep(); K.backStep(); K.hostLook(); K.leaveStep(); return end
        if K.hostDead() then K.leave("its host died"); return end
        if S.auto then K.bondedAuto() end
        local A = S.act
        if A then
            if A.kind == "lash" then K.lashStep(A)
            elseif A.kind == "grab" then K.grabStep(A)
            elseif A.kind == "spikes" then K.spikesStep(A)
            elseif A.kind == "stab" then K.stabStep(A)
            else S.act = nil end
        end
        K.drive(S.wantVx)
        K.colorStep()
        K.healStep()
        K.webStep()
        K.backStep()
        K.hostLook()
    end
end
