---------------------------------------------------------------------
-- 5. THE BODIES OF LIVINGS. In the game a living is a chain: its body holds only its head, the head holds the upper body, that one the belly and the two arms, and so on down to the
--    feet. So its fourteen parts are looked for by name through the whole chain, however it hangs together
---------------------------------------------------------------------
local WANT = {}
for i = 1, 14 do WANT[string.lower(ROLES[i])] = i end
-- from the first part to the last: always the one that holds before the one that is held (moving a part can take along everything that hangs on it)
local CHAIN = { 4, 3, 2, 1, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14 }
-- reads the parts of a living from its root down: R.e[1..14], R.n = how many of the fourteen there are, R.all = everything that hangs on it
function K.learnParts(R)
    local list, seen, n, i = { R.root }, { [R.id] = true }, 1, 1
    R.e, R.n = R.e or {}, 0
    while i <= n and i <= 40 do
        local p = list[i]
        local nm = string.lower(tostring(call(p, "getName") or ""))
        local k = WANT[nm]
        if k and not R.e[k] then R.e[k] = p end
        local ch = call(p, "getChildren")
        for q = 1, min(seqLen(ch), 16) do
            local id = idOf(ch[q])
            if id and not seen[id] and n < 40 then seen[id] = true; n = n + 1; list[n] = ent(id) end
        end
        i = i + 1
    end
    for k = 1, 14 do if R.e[k] then R.n = R.n + 1 end end
    R.all, R.nAll = list, n
end
-- how big it is (1 = the usual size): hips to belly and belly to chest. A bent body looks a little smaller than it is, so the biggest look is kept
function K.measure(R)
    local x1, y1 = getPos(R.e[1]); local x2, y2 = getPos(R.e[2]); local x3, y3 = getPos(R.e[3])
    if not (x1 and x2 and x3) then return end
    local a, b = sqrt((x2 - x1) ^ 2 + (y2 - y1) ^ 2) / 0.176, sqrt((x3 - x2) ^ 2 + (y3 - y2) ^ 2) / 0.176
    if b > a then a, b = b, a end
    if b > 0.4 and a < 2.5 and a - b < 0.08 and (not R.sized or a > R.size) then R.size, R.sized = clamp(a, 0.5, 2.2), true end
end
-- which way it looks (1 = right, -1 = left): a mirrored living has a negative size. If the game shows no such thing its toes tell: a foot sticks out to the front of its shin
function K.facing(R)
    local a, b = call(R.root, "getScale"), call(R.e[1], "getScale")
    local am, bm = fin(a) and a < 0, fin(b) and b < 0
    if am ~= bm or (am and R.e[1] and R.e[1]._id == R.root._id) then R.face = -1; return end
    for i = 1, 2 do
        local shin, foot = R.e[i == 1 and 6 or 9], R.e[i == 1 and 7 or 10]
        local x1, y1 = getPos(shin); local x2, y2 = getPos(foot)
        local t = x1 and x2 and call(shin, "getAngle")
        if fin(t) then
            local dx, dy = x2 - x1, y2 - y1
            if dx * dx + dy * dy < 0.12 * R.size * R.size then R.toes = clamp((R.toes or 0) * 0.8 + (sin(t * D2R) * dy + cos(t * D2R) * dx) / R.size, -0.12, 0.12) end
        end
    end
    if R.toes and abs(R.toes) > 0.015 then R.face = sign(R.toes) end
end

---------------------------------------------------------------------
-- 6. HIS OWN MELON: one of the game's own, made once and learnt. Nothing of it is changed
---------------------------------------------------------------------
local function adopt(e, sure)
    local r = idOf(call(e, "getRoot")) or idOf(e)
    if not r then return false end
    local R = { id = r, root = ent(r), size = 1, face = 1, t0 = S.t, gone = {} }
    K.learnParts(R)
    if sure and R.n < 6 then return false end           -- (some other thing has its number now)
    S.melon = R
    S.own[r] = true
    for i = 1, R.nAll do S.own[R.all[i]._id] = true end
    log("[Gorgon] his melon is there")
    return true
end
-- a script that is started again by the game takes its own melon back instead of making a second one
local function takeBack()
    local list, wait = common("gorgon_wearers"), false
    for k, q in pairs(list) do
        if type(q) == "table" and q.key ~= S.key then
            local age = S.t - (q.t or -99)
            if age >= 0 and age <= 1.5 and not q.free then wait = true
            else
                list[k] = nil
                local e = ent(tonumber(k) or 0)
                if isValid(e) and adopt(e, true) then return true, wait end
            end
        end
    end
    return false, wait
end
function K.askMelon()                                   -- (a new one is made, with its bandage as at the start)
    S.melon, S.tries, S.askT, S.lost = nil, 0, -99, nil
    S.want = CONFIG.START_BANDAGED and 0 or 1
    S.off, S.open = S.want, S.want
end
local function goneNow(why)                             -- his melon is gone: his pictures go too (the statues and what flies about stay)
    S.melon, S.lost, S.ready, S.target = nil, true, false, nil
    for _, P in pairs(PIC) do for i = 1, seqLen(P) do if not P[i].used then hide(P[i]) end end end
    log("[Gorgon] " .. why .. ": the button makes a new one")
end
function K.melon()
    local R = S.melon
    if not R then
        if S.lost then return end
        if not S.adopted then
            S.bornT = S.bornT or S.t
            local found, wait = takeBack()
            if found then S.adopted = true; return end
            if (wait and S.t - S.bornT < 2) or S.t - S.bornT < 0.3 then return end
            S.adopted = true
        end
        if S.t - S.askT < CONFIG.MELON_RETRY or S.tries >= CONFIG.MELON_TRIES or not (spawn and spawn.create) then return end
        S.askT, S.tries = S.t, S.tries + 1
        local x, y = camPos()
        BUD.n = BUD.n + 1
        local ok, id = pcall(spawn.create, CONFIG.MELON_ALIAS, (x or 0) + CONFIG.MELON_AT[1], (y or 0) + CONFIG.MELON_AT[2])
        if ok and id and id ~= 0 then S.req = id else log("[Gorgon] the game did not make a melon: " .. tostring(id)) end
        return
    end
    if R.n < 14 and S.t - R.t0 < 6 and S.t >= (R.moreT or 0) then                         -- (a melon that was just made can still be growing its parts)
        R.moreT = S.t + 0.25; K.learnParts(R)
        for i = 1, R.nAll do S.own[R.all[i]._id] = true end
    end
    if not (R.e[1] and R.e[3]) then
        if S.t - R.t0 > 8 then goneNow("this is no melon he can use") end
        return
    end
    if S.t >= (R.lookT or 0) then
        R.lookT = S.t + 0.4
        if not isValid(R.e[1]) and not isValid(R.e[3]) and not isValid(R.e[4]) then
            R.miss = (R.miss or 0) + 1
            if R.miss >= 3 then goneNow("his melon is gone"); return end
        else R.miss = 0 end
        K.facing(R)
        if S.t - R.t0 < 4 then K.measure(R) end
        -- dead or alive: the game can say 0 for a melon that is perfectly well, so 0 only counts once the same part has shown more
        local hp = call(R.e[3], "getHealth")
        if fin(hp) then if hp > 0 then R.hpWas, R.dead = hp, false elseif R.hpWas then R.dead = true end end
        local w, k = common("gorgon_wearers"), tostring(R.id)
        local q = w[k]
        if type(q) ~= "table" then q = {}; w[k] = q end
        q.key, q.t, q.free = S.key, S.t, nil
    end
end

---------------------------------------------------------------------
-- 7. WHERE HIS BODY IS. His real body is to be seen, so whatever lies on it has to be exactly where it is, in every picture. The game moves bodies 40 times a second and draws up to
--    120 pictures a second: in most pictures nothing has moved. Three questions tell that (his head, the part that moved most the last time, and one of the others in turn), and only
--    then the parts that carry something are read again
---------------------------------------------------------------------
local D = { x = {}, y = {}, a = {}, ok = {} }           -- where each part is
do
    local CARRY = { 4, 3, 2, 1, 12, 5, 6 }              -- the parts that carry something: head, chest, belly, hips, forearm, thigh, shin
    local C = { turn = 0, hot = 2 }
    local function read(R, i, turnToo)                  -- gives how far it has gone (metres; its turn counts too)
        local e = R.e[i]
        if not e or R.gone[i] then D.ok[i] = false; return 0 end
        local x, y = getPos(e)
        if not x then
            C.miss[i] = (C.miss[i] or 0) + 1
            if C.miss[i] >= 4 then R.gone[i] = true end -- (this part has been destroyed)
            D.ok[i] = false
            return 1
        end
        C.miss[i] = nil
        local d = D.ok[i] and abs(x - D.x[i]) + abs(y - D.y[i]) or 1
        if turnToo then
            local a = call(e, "getAngle")
            if fin(a) then d = d + (D.a[i] and abs(near180(a - D.a[i])) * 0.003 or 1); D.a[i] = a end
        end
        D.x[i], D.y[i], D.ok[i] = x, y, true
        return d
    end
    local function moved(R, i)
        local e = R.e[i]
        if not e or R.gone[i] then return false end
        local x, y = getPos(e)
        return not x or not D.ok[i] or abs(x - D.x[i]) + abs(y - D.y[i]) > 0.0003
    end
    function K.body()
        local R = S.melon
        if not R or not (R.e[1] and R.e[3]) then return end
        local fresh = R.id ~= C.id
        if fresh then C.id, C.miss = R.id, {}; for i = 1, 14 do D.ok[i], D.a[i] = false, 0 end end
        C.turn = C.turn % 14 + 1
        local c = C.turn
        local lazy = false
        for i = 1, 7 do if CARRY[i] == c then lazy = true end end
        local go = fresh or moved(R, 4) or (C.hot ~= 4 and moved(R, C.hot)) or (lazy and c ~= 4 and c ~= C.hot and moved(R, c))
        if go then
            local most, md = C.hot, 0.0002
            for k = 1, 7 do local i = CARRY[k]; local d = read(R, i, true); if d > md and i ~= 4 then most, md = i, d end end
            C.hot = most
        end
        if fresh then for i = 1, 14 do read(R, i, true) end elseif not lazy then read(R, c, false) end    -- (the others are only needed to know where the ground is)
        -- the ground under him (the lowest sole), how upright he is, and whether he is dead
        local lo = 1e9
        for i = 1, 14 do if D.ok[i] and D.y[i] < lo then lo = D.y[i] end end
        S.floor = lo - 0.035 * R.size
        S.limp = R.dead or false
        if D.ok[1] then S.parkY = D.y[1] + CONFIG.PARK_UP end
        S.ready = true
    end
end

---------------------------------------------------------------------
-- 8. WHAT LIES ON HIS BODY: the coils of the snakes, and the golden one's tail
---------------------------------------------------------------------
local ROLE = {}
for i = 1, 14 do ROLE[ROLES[i]] = i end
do
    local function on(c, i, lx, ly, m)                  -- a picture that sits on part i, lx forward and ly up from its middle
        if not c then return end
        if not D.ok[i] then hide(c); return end
        local z, a = S.melon.size, D.a[i]
        local ca, sa = cos(a * D2R), sin(a * D2R)
        lx, ly = lx * m * z, ly * z
        draw(c, D.x[i] + lx * ca - ly * sa, D.y[i] + lx * sa + ly * ca, a, z * m, z)
    end
    function K.coils()
        local R = S.melon
        if not (R and S.ready and SCAN.done) then return end
        local m = R.face
        for i = 1, seqLen(CONFIG.COILS) do local q = CONFIG.COILS[i]; on(PIC[q[1]] and PIC[q[1]][1], ROLE[q[2]], q[3], q[4], m) end
        -- the golden one's tail hangs behind his leg and curls a little
        local q = CONFIG.TAIL_AT
        local i, c = ROLE[q[1]], PIC.g_tail[1]
        if c then
            if D.ok[i] then
                local z, a = R.size, D.a[i]
                local th = q[4] + 7 * sin(S.t * 1.3)
                local ca, sa = cos(a * D2R), sin(a * D2R)
                local lx, ly = (q[2] + cos(th * D2R) * 8.8 * DOT) * m * z, (q[3] + sin(th * D2R) * 8.8 * DOT) * z
                draw(c, D.x[i] + lx * ca - ly * sa, D.y[i] + lx * sa + ly * ca, a + (m > 0 and th or 180 - th), z, z * m)
            else hide(c) end
        end
    end
end
