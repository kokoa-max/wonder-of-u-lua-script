---------------------------------------------------------------------
-- 1. SAFE HELPERS
---------------------------------------------------------------------
local abs, sqrt, min, max, floor = math.abs, math.sqrt, math.min, math.max, math.floor
local cos, sin, pi = math.cos, math.sin, math.pi
local atan2 = math.atan2 or function(y, x) return math.atan(y, x) end
local log = print or function() end
local TEXEL = 1 / 51.1      -- world units per texture pixel at scale 1

local function clamp(v, a, b) if v ~= v then return a end if v < a then return a elseif v > b then return b end return v end
local function fin(v) return type(v) == "number" and v == v and v > -1e6 and v < 1e6 end
local function truthy(v)
    if v == nil or v == false then return false end
    if type(v) == "number" then return v ~= 0 end
    return true
end
local function rand(a, b) return a + math.random() * (b - a) end
-- EVERY call to the game is counted (pictures, livings, buttons, sounds, the camera), so a tick never
-- asks the game for too much (CALL_BUDGET)
local BUD = { n = 0, max = CONFIG.CALL_BUDGET }
local function over() return BUD.n >= BUD.max end
-- THE GAME'S OWN FUNCTIONS, CALLED STRAIGHT: every time a chip asks an object for a method
-- (e.setPosition, e.getHealth ...) the game makes a brand-new little function for that one call and
-- throws it away. So the chip calls the game's functions itself, with the object's id: nothing is made.
-- (If those are ever hidden from a chip, each object is asked for each method only once, and it is kept.)
local RAW = (type(__entity_raw) == "table") and __entity_raw or nil
local RAWF = {}
local function rawf(name)
    local f = RAWF[name]
    if f == nil then
        f = RAW and RAW[name]
        local t = type(f)
        if t ~= "function" and t ~= "userdata" then f = false end
        RAWF[name] = f
    end
    return f
end
local function meth(e, name)
    local m = e.__m
    if m == nil then m = {}; e.__m = m end
    local f = m[name]
    if f == nil then
        f = e[name]
        if type(f) ~= "function" then f = false end
        m[name] = f
    end
    return f
end
-- ecall(e, "method", ...): ok, results; never throws, makes nothing, not counted
local function ecall(e, name, ...)
    if e == nil then return false end
    local f = rawf(name)
    if f then return pcall(f, e._id, ...) end
    f = meth(e, name)
    if not f then return false end
    return pcall(f, e, ...)
end
-- calls a game function, counted, and never lets it throw
local function call(e, method, ...)
    if e == nil then return nil end
    BUD.n = BUD.n + 1
    local ok, a, b, c, d = ecall(e, method, ...)
    if not ok then return nil end
    return a, b, c, d
end
-- the calls made dozens of times a tick, without the detour through ecall
local GAME = { pos = rawf("setPosition"), ang = rawf("setAngle"), scl = rawf("setScale"), col = rawf("setColor"), vis = rawf("setVisible") }
local function sendPos(e, x, y) BUD.n = BUD.n + 1; if GAME.pos then pcall(GAME.pos, e._id, x, y) else ecall(e, "setPosition", x, y) end end
local function sendAng(e, a) BUD.n = BUD.n + 1; if GAME.ang then pcall(GAME.ang, e._id, a) else ecall(e, "setAngle", a) end end
local function sendVis(e, v) BUD.n = BUD.n + 1; if GAME.vis then pcall(GAME.vis, e._id, v) else ecall(e, "setVisible", v) end end
-- every number the chip sends to the game is checked first: a broken number can lock the physics
local SAFE = { stopped = 0 }
local function setVel(e, vx, vy)
    if e == nil or not fin(vx) or not fin(vy) then SAFE.stopped = SAFE.stopped + 1; return end
    BUD.n = BUD.n + 1
    ecall(e, "setVelocity", clamp(vx, -60, 60), clamp(vy, -60, 60))
end
local function setColor(e, r, g, b, a)
    if e == nil or not (fin(r) and fin(g) and fin(b) and fin(a)) then return end
    BUD.n = BUD.n + 1
    r, g, b, a = clamp(r, 0, 2), clamp(g, 0, 2), clamp(b, 0, 2), clamp(a, 0, 1)
    if GAME.col then pcall(GAME.col, e._id, r, g, b, a) else ecall(e, "setColor", r, g, b, a) end
end
local function setScale(e, sx, sy)
    if e == nil or not fin(sx) or not fin(sy) or abs(sx) > 400 or abs(sy) > 400 then SAFE.stopped = SAFE.stopped + 1; return end
    if abs(sx) < 0.001 then sx = (sx < 0) and -0.001 or 0.001 end
    if abs(sy) < 0.001 then sy = (sy < 0) and -0.001 or 0.001 end
    BUD.n = BUD.n + 1
    if GAME.scl then pcall(GAME.scl, e._id, sx, sy) else ecall(e, "setScale", sx, sy) end
end
local function seqLen(t)
    if type(t) ~= "table" then return 0 end
    local n = 0
    while n < 512 and t[n + 1] ~= nil do n = n + 1 end
    return n
end
-- removes item i and closes the gap (the game's Lua is not reliable with table.remove, like the SCP saves say)
local function removeAt(t, i)
    local n = seqLen(t)
    for k = i, n - 1 do t[k] = t[k + 1] end
    t[n] = nil
end
local ENT, nENT = {}, 0
local function ent(id)
    local e = ENT[id]
    if e == nil then
        if nENT > 300 then ENT, nENT = {}, 0 end
        e = Entity(id); ENT[id] = e; nENT = nENT + 1
    end
    return e
end
local function toEntity(v)
    if type(v) == "number" then
        if v == 0 or v ~= v then return nil end
        return ent(v)
    elseif type(v) == "table" and not v._nil and v._id ~= nil then
        return v
    end
    return nil
end
local function idOf(v)
    if type(v) == "number" then return v end
    if type(v) == "table" and v._id ~= nil and not v._nil then return v._id end
    return nil
end
local function isValid(e) return e ~= nil and truthy(call(e, "isValid")) end
local function getPos(e)
    if e == nil then return nil end
    BUD.n = BUD.n + 1
    local ok, x, y = ecall(e, "getPosition")
    if ok and fin(x) and fin(y) then return x, y end
    return nil
end
local function getVel(e)
    if e == nil then return 0, 0 end
    BUD.n = BUD.n + 1
    local ok, x, y = ecall(e, "getVelocity")
    if ok and fin(x) and fin(y) then return x, y end
    return 0, 0
end
local function getAngle(e)
    local a = call(e, "getAngle")
    if fin(a) then return a end
    return 0
end
local ROOT, nROOT = {}, 0
local function rootIdOf(id)
    if id == nil then return nil end
    local r = ROOT[id]
    if r ~= nil then return r end
    r = idOf(call(ent(id), "getRoot"))
    if r == nil or r == 0 or r == -1 then r = id end
    if nROOT > 1500 then ROOT, nROOT = {}, 0 end
    ROOT[id] = r; nROOT = nROOT + 1
    return r
end
local function lowName(e)
    return string.lower(tostring(call(e, "getName") or ""))
end
local function containsAny(s, list)
    for i = 1, seqLen(list) do
        if string.find(s, list[i], 1, true) then return true end
    end
    return false
end
local function now()
    if env and env.time then
        local ok, t = pcall(env.time)
        if ok and fin(t) then return t end
    end
    return nil
end
-- children first-to-last from the root: parts[1] is the root, the last ones are the tips of the limbs
local function collectParts(e, cap)
    local rootId = rootIdOf(e._id)
    local parts, set = {}, {}
    local function add(id)
        if id and id ~= 0 and id ~= -1 and not set[id] and seqLen(parts) < cap then set[id] = true; parts[seqLen(parts) + 1] = ent(id) end
    end
    add(rootId); add(e._id)
    local qi = 1
    while qi <= seqLen(parts) and qi <= cap do
        local ch = call(parts[qi], "getChildren")
        local n = seqLen(ch)
        for i = 1, min(n, 16) do add(idOf(ch[i])) end
        qi = qi + 1
    end
    return rootId, parts, set
end
-- a sort that always finishes (insertion sort on at most 64 items, broken numbers go last)
local function safeSort(list, key)
    local n = min(seqLen(list), 64)
    for i = n + 1, seqLen(list) do list[i] = nil end
    for i = 2, n do
        local v = list[i]
        local k = v[key]
        if not fin(k) then k = 1e9; v[key] = k end
        local j = i - 1
        while j >= 1 and list[j][key] > k do list[j + 1] = list[j]; j = j - 1 end
        list[j + 1] = v
    end
end
local function perTick(k, dt) return 1 - (1 - k) ^ (min(0.1, dt) * 60) end

---------------------------------------------------------------------
-- 2. STATE
---------------------------------------------------------------------
local K = {}                        -- Outis' own functions (a table keeps the chip under the limit of 200 local names)
function K.rootsAnew() ROOT, nROOT = {}, 0 end      -- (a limb that was cut off is no part of that body any more: who belongs to whom is asked again)
local D2R = pi / 180
local PXM = CONFIG.PX               -- metres for one picture pixel
local S = {
    t = 0, dt = 0.017, frame = 0, half = 0, key = nil,      -- frame counts every second picture (about 30 a second)
    real = 0, stop = nil,               -- the game's own clock (t is his: it stands still in a hit stop); how long that still goes on
    own = {},                           -- ids that belong to the chip (never hunted, never hurt by it)
    pool = {},
    allCar = {}, nCar = 0, nEarly = 0,
    cscan = { list = nil, i = 0, passes = 0, done = false, all = false },       -- (done: he can appear; all: the pictures he only needs later are there too)
    face = 1, fs = 1, turnT = -99,
    A = { x = nil, y = nil },           -- the point on the floor under his hips
    up = 0,                             -- how high he is above it in a leap of his own (metres; his block stays on the ground)
    walker = nil, hb = {}, hbHad = {}, req = {}, made = {},
    auto = CONFIG.START_AUTO, running = CONFIG.START_RUN, buttons = {}, jumpT = -99,
    act = nil, cd = { attack = 0 },
    off = {},                           -- the weapons that are switched off in the debug window
    yellow = nil,                       -- the weapon of the yellow skill
    boost = false, window = CONFIG.START_DEBUG,          -- he has his power boost; the debug window is open
    usedT = -99,                        -- when he last did something with a weapon
    hidden = false,                     -- he himself cannot be seen (he shoots from one place to another)
    form = 1, gold = nil,               -- 2: he is in his golden form, and then gold is its fire
    mark = nil,                         -- the living that carries his mark
    hp = CONFIG.HEALTH, down = false, downT = 0, hurtT = -99, lastHurtT = -99, painT = -99, stopT = -99, painSide = 1, hitFrom = 0, ramT = -99, blowT = -99, fastT = -99,
    bladeT = -99, bumped = false,
    drops = {},
    held = {},                          -- livings that have to stand still
    life = { roots = {}, objs = {}, n = 0, scanT = 0, trigSet = {} },
    gone = {}, trance = {},
    status = "loading", err = {}, runs = {}, hits = 0,
    n = { cuts = 0, attacks = 0, kills = 0, golden = 0, rushes = 0, deaths = 0, revives = 0 }, taken = 0,
    accX = 0, calls = 0, pic = 0,       -- (pic counts every picture)
    body = 1,                           -- how much of him can be seen (0..1)
    spin = nil,                         -- he turns once all the way round
    F = { dmg = 1, reach = 1, pace = 1 },       -- what his golden form changes: his damage, his reach, his speed
}
if CONFIG.EXPOSE_STATE then __outis_state = S; __outis_bud = BUD; __outis_k = K; __outis_config = CONFIG end
local function ord(e)
    local _, o = call(e, "getSortingLayer")
    if fin(o) then return floor(o + 0.5) end
    return nil
end

---------------------------------------------------------------------
-- 3. HIS PICTURES: hidden one-part objects in the save, found by their sorting order
---------------------------------------------------------------------
-- (LIGHT AT THE START: the game calls a chip overloaded that does too much in its first moments. So the lists are gone through once, and AT says at once which picture has which order)
local AT, TOTAL_CAR, EARLY_CAR = {}, 0, nil
CONFIG.TEX_PX = {}
do
    local function add(k, o, n, low, px, body, more)
        local Q = { k = k, o = o, low = low, more = more, body = body, late = EARLY_CAR ~= nil }
        for j = 0, n - 1 do AT[o + 10 * j] = Q end
        if low then AT[low] = Q end                         -- (a weapon that was just resting on his shoulder when the chip was started again)
        if more then AT[more] = Q end                       -- (the golden handle, plugged into his motorcycle)
        S.pool[k], CONFIG.TEX_PX[k], TOTAL_CAR = {}, px, TOTAL_CAR + n
    end
    for _, d in ipairs(CONFIG.PIECES) do local s = SHAPE[d[2]]; add(d[1], d[3], 1, d[4], { s.w * 2, s.h * 2 }, true, d[5]) end
    for _, d in ipairs(CONFIG.FX) do
        if d[1] == CONFIG.LATE_FROM then EARLY_CAR = TOTAL_CAR end
        add(d[1], d[3], d[4], d[5], EFFECT[d[2]])
    end
    EARLY_CAR = EARLY_CAR or TOTAL_CAR
end
-- several chips share the map: each carrier is claimed by one of them
local function claims()
    if type(shared) ~= "table" then return {} end
    if type(shared.outis_claims) ~= "table" then shared.outis_claims = {} end
    return shared.outis_claims
end
local function sprHide(c)
    if c and c.vis ~= false then
        c.vis = false; sendVis(c.e, 0)
        -- (SLASHES THAT VANISHED AFTER ONE USE) the game can bring a picture back with the look it had
        -- when it was hidden (a slash hidden as it faded out came back faded), so its colour and size
        -- are forgotten here and sent again whenever it is next shown
        c.al, c.cr, c.tinted, c.sx = nil, nil, nil, nil
        -- out of the triggers' boxes while it waits (it is moved back when it is shown again)
        if CONFIG.PARK_HIDDEN and c.px ~= nil and fin(c.px) and fin(S.A.y) then
            c.py = S.A.y + CONFIG.PARK_UP; sendPos(c.e, c.px, c.py)
        end
    end
end
-- a hidden picture cannot be touched and nothing runs into it (it is told so before it is seen for the first time, or some time before that: settleStep)
local function settle(c)
    if not c.raw then return end
    c.raw = nil
    BUD.n = BUD.n + 3
    ecall(c.e, "setDraggable", 0); ecall(c.e, "freeze", 1); ecall(c.e, "setCollisionEnabled", 0)
end
local function sprShow(c)
    if c.vis ~= true then
        if c.raw then settle(c) end
        c.vis = true; sendVis(c.e, 1)
        -- its colour goes right after it is shown, and once more on the next tick
        if c.al ~= nil then
            c.rcT = S.t + CONFIG.COLOR_AGAIN
            setColor(c.e, c.cr or 1, c.cg or 1, c.cb or 1, c.al)
        end
        c.recol = S.frame + 1
    end
end
-- a picture's colour is sent again when it was just shown, and every COLOR_AGAIN seconds while it stays
-- the same (if the game ever resets it, it comes back)
local function recolDue(c)
    if c.recol and S.frame >= c.recol then c.recol = nil; return true end
    return S.t >= (c.rcT or 0)
end
local function sprMove(c, x, y, a)
    a = a or 0
    if not (fin(x) and fin(y) and fin(a)) then SAFE.stopped = SAFE.stopped + 1; return end
    if c.px == nil or abs(x - c.px) > CONFIG.SEND_POS or abs(y - c.py) > CONFIG.SEND_POS then
        c.px, c.py = x, y; sendPos(c.e, x, y)
    end
    if c.pa == nil or abs(a - c.pa) > CONFIG.SEND_ANG then c.pa = a; sendAng(c.e, a) end
end
local function sprScale(c, sx, sy)
    if c.sx == nil or abs(sx - c.sx) > abs(c.sx) * CONFIG.SEND_SCALE + 0.002 or abs(sy - c.sy) > abs(c.sy) * CONFIG.SEND_SCALE + 0.002 then
        c.sx, c.sy = sx, sy; setScale(c.e, sx, sy)
    end
end
local function sprAlpha(c, a)
    if not fin(a) then return end
    if c.vis ~= true then c.cr, c.cg, c.cb, c.al, c.tinted = 1, 1, 1, a, false; return end     -- sent when it is shown
    if c.al == nil or abs(a - c.al) > CONFIG.SEND_ALPHA or c.tinted or recolDue(c) then
        c.al, c.tinted, c.rcT = a, false, S.t + CONFIG.COLOR_AGAIN; setColor(c.e, 1, 1, 1, a)
    end
end
-- a tinted sprite: colour (r, g, b) and alpha, sent only when they change enough to see
local function sprColor(c, r, g, b, a)
    if not (fin(r) and fin(g) and fin(b) and fin(a)) then return end
    if c.vis ~= true then c.cr, c.cg, c.cb, c.al, c.tinted = r, g, b, a, true; return end     -- sent when it is shown
    if c.cr == nil or not c.tinted or abs(r - c.cr) + abs(g - c.cg) + abs(b - c.cb) > 0.06 or abs(a - (c.al or -1)) > CONFIG.SEND_ALPHA
       or recolDue(c) then
        c.cr, c.cg, c.cb, c.al, c.tinted, c.rcT = r, g, b, a, true, S.t + CONFIG.COLOR_AGAIN
        setColor(c.e, r, g, b, a)
    end
end
-- draws a pooled sprite w x h world units big at (x, y), turned a degrees
local function sprDraw(c, x, y, a, w, h, alpha)
    local px = CONFIG.TEX_PX[c.kind]
    if not px then return end
    sprScale(c, w / (px[1] * TEXEL), h / (px[2] * TEXEL))
    sprMove(c, x, y, a)
    if alpha then sprAlpha(c, alpha) end
    sprShow(c)
end
local function take(kind)
    local p = S.pool[kind]
    for _ = 1, 8 do
        local c = p[seqLen(p)]
        if not c then return nil end
        p[seqLen(p)] = nil
        if S.t < (c.okT or 0) then return c end
        if isValid(c.e) then c.okT = S.t + 10; return c end
    end
    return nil
end
local function give(c)
    if not c then return end
    sprHide(c)
    local p = S.pool[c.kind]; p[seqLen(p) + 1] = c
end
local function tryCarrier(v)
    local e = toEntity(v)
    if not e or S.own[e._id] then return end
    local o = ord(e)
    if not o then return end
    local Q = AT[o]
    if not Q then return end
    local kind, low = Q.k, Q.low
    local stored = (o == low or o == Q.more) and Q.o or o
    local cl = claims()
    local c0 = cl[e._id]
    if type(c0) == "table" and c0.key ~= S.key and abs(S.real - (c0.t or -99)) < 2.5 then
        S.cscan.busy = true                 -- owned by a chip that may have just stopped: look again later
        return
    end
    local mine = { key = S.key, t = S.real }
    cl[e._id] = mine
    local c = { e = e, kind = kind, ord = stored, lowO = low, low = (o == Q.more and o) or o ~= stored, claim = mine, raw = true, vis = false, okT = S.t + 10 }
    S.own[e._id] = true
    S.nCar = S.nCar + 1
    if not Q.late then S.nEarly = S.nEarly + 1 end
    S.allCar[S.nCar] = c
    sendVis(e, 0)
    if Q.body then settle(c) end
    local p = S.pool[kind]; p[seqLen(p) + 1] = c
end
local function carrierScan()
    local sc = S.cscan
    if sc.all or (sc.done and S.t < sc.lateT) then return end
    if not sc.list then
        sc.startT = sc.startT or S.t
        if sc.busy and S.t < (sc.nextT or 0) then return end    -- some are still claimed: look again in a moment
        sc.nextT = S.t + 0.5
        local ok, l = false, nil
        if entity and entity.findAll then ok, l = pcall(entity.findAll) end
        if (not ok or type(l) ~= "table") and entity and entity.all_id then ok, l = pcall(entity.all_id) end
        if not ok or type(l) ~= "table" then sc.done, sc.all = true, true; log("[Outis] the world list is not available: no sprites"); return end
        sc.list, sc.i, sc.passes, sc.busy = l, 0, sc.passes + 1, false
    end
    local n0 = S.nCar
    for _ = 1, CONFIG.CARRIER_SCAN_PER_TICK do
        if S.nCar >= TOTAL_CAR or BUD.n > CONFIG.START_CALLS or (sc.done and S.nCar - n0 >= 2) or (not sc.done and S.nEarly >= EARLY_CAR) then break end
        local v = sc.list[sc.i + 1]
        if v == nil then break end
        sc.i = sc.i + 1
        pcall(tryCarrier, v)
    end
    if not sc.done and S.nEarly >= EARLY_CAR and S.nCar < TOTAL_CAR then      -- (he can appear; the others follow in a moment, from here on in the list)
        sc.done, sc.lateT, sc.startT = true, S.t + CONFIG.LATE_AFTER, S.t + CONFIG.LATE_AFTER
        log("[Outis] sprites ready: " .. S.nCar .. "/" .. TOTAL_CAR .. ", the others follow")
        return
    end
    if S.nCar >= TOTAL_CAR or sc.list[sc.i + 1] == nil then
        sc.list = nil
        -- done once everything is found, or after two passes; sprites still owned by a stopped chip
        -- are looked for again (for up to 12 passes, about 10 s)
        -- (a chip the game just restarted waits until the old chip's claims run out: a few seconds)
        if S.nCar >= TOTAL_CAR or (sc.passes >= 2 and not sc.busy) or S.t - sc.startT > 6 then
            sc.done, sc.all = true, true
            log("[Outis] sprites ready: " .. S.nCar .. "/" .. TOTAL_CAR)
        end
    end
end
-- the rest of what every picture is told once: two of them at a time, when he is already there
local function settleStep()
    local i = S.settled or 0
    if i >= S.nCar then return end
    for k = i + 1, min(i + 2, S.nCar) do settle(S.allCar[k]); S.settled = k end
end
local function refreshClaims()
    if S.t < (S.claimT or 0) then return end
    S.claimT = S.t + 1
    local cl = claims()
    -- each sprite's claim is the same little table, kept fresh (nothing new is made every second)
    for i = 1, S.nCar do
        local c = S.allCar[i]
        local C = cl[c.e._id]
        if C ~= c.claim then C = c.claim; C.key = S.key; cl[c.e._id] = C end
        C.t = S.real
    end
end

---------------------------------------------------------------------
-- 4. SOUND: a pool of hidden synthesizers. A recipe (CUE in the settings) takes one of them for each of its notes (or as many as it wants for hiss); each one works
--    out its volume again and again, and only sends what has changed enough to be heard. A cut is nearly all of them at once
---------------------------------------------------------------------
local function devId(name)
    if type(inputs) ~= "table" or type(inputs.entity) ~= "table" then return nil end
    return idOf(inputs.entity[name])
end
local function mset(id, key, v)
    if type(v) == "number" and not fin(v) then return end
    if id and mechanic and mechanic.setValue then BUD.n = BUD.n + 1; pcall(mechanic.setValue, id, key, v) end
end
local function mact(id, on)
    if id and mechanic and mechanic.setActivation then BUD.n = BUD.n + 1; pcall(mechanic.setActivation, id, on and 1 or 0) end
end
local playCues, updateSound
do
    local INPUTS = CONFIG.SYNTH_INPUTS
    local N = seqLen(INPUTS)
    local VOICES = {}                                       -- (one for each synthesizer: its recipe, its note, how far it is; and what the game was told last)
    for v = 1, N do VOICES[v] = { k = 0, on = false } end
    -- LOUDER THAN 100 %: the synthesizers are quiet beside the game's own sounds. In the save their highest volume is stored as SOUND_LIMIT; once at the start the chip
    -- asks a silent one for more than 100 and reads what the game has made of it: only if that is more than 100 the hard sounds are played louder than that
    local Bo = { k = 1, step = 0, t = 0 }
    local function boostStep(V)
        if Bo.step == 2 or not (V and V.id) then return end
        if CONFIG.SOUND_BOOST <= 1 or not (mechanic and mechanic.setValue and mechanic.getValue) then Bo.step = 2; return end
        if Bo.step == 0 then Bo.step, Bo.t = 1, S.real; mset(V.id, "volume", 100 * CONFIG.SOUND_BOOST); return end
        if S.real - Bo.t < 0.4 then return end
        local ok, v = pcall(mechanic.getValue, V.id, "volume")
        BUD.n = BUD.n + 1
        if ok and fin(v) and v > 101 then Bo.k = min(CONFIG.SOUND_BOOST, v / 100) end
        Bo.step, V.vol = 2, 0
        mset(V.id, "volume", 0)
        log(string.format("[Outis] sound: volume asked for %d, the game says %s", 100 * CONFIG.SOUND_BOOST, tostring(ok and v)))
    end
    local function shape(k, a, hold, rel)                   -- (fades in, stays, dies away like struck metal, quickly at first: 0..1)
        if k < a then return (a > 0) and k / a or 1 end
        if k < a + hold then return 1 end
        local f = clamp(1 - (k - a - hold) / max(rel, 1e-4), 0, 1)
        return f * f
    end
    -- the synthesizer for a new note: the next free one, taking turns round all of them, if possible one that already has this kind of wave; if they are all busy, the
    -- one whose sound is nearest its end (the last one is left alone while it is asked about its volume)
    local function voice(w)
        local best, bk = 1, -9
        local free
        local n = (Bo.step < 2 and N > 1) and N - 1 or N
        for i = 1, n do
            local v = ((S.cueRot or 0) + i - 1) % n + 1
            local V = VOICES[v]
            local c = V.cue
            if not c then
                if V.wave == w then S.cueRot = v; return V end
                free = free or v
            elseif not free then
                local k = V.k / (c[4] + c[5] + c[6])
                if k > bk then best, bk = v, k end
            end
        end
        best = free or best
        S.cueRot = best
        return VOICES[best]
    end
    -- plays a list of sounds together. loud: so much of their volume
    playCues = function(list, loud)
        if not (CONFIG.SOUND_ON and type(list) == "table") or S.real < (S.hushT or -9) or N < 1 then return end
        local mul = 1 - math.random() * CONFIG.CUE_JITTER   -- (the same for the whole list: synthesizers with the same note must stay in step, only then they are so much louder)
        local left = N                                      -- (never more than there are: a sound must not take the synthesizers of the one it comes with)
        for i = 1, min(seqLen(list), 12) do
            local c = CONFIG.CUE[list[i]]
            if c then
                local notes, w = type(c[2]) == "table" and c[2] or nil, CONFIG.WAVE[c[1]] or 0
                for j = 1, min(left, notes and seqLen(notes) or floor(tonumber(c[2]) or 1)) do
                    local V = voice(w)
                    V.cue, V.k, V.loud, V.note = c, -(c[7] or 0), loud or 1, notes and notes[j] * mul or nil
                    left = left - 1
                end
            end
        end
    end
    -- all of them are silent at once, for so long
    function K.hushSound(time)
        for v = 1, N do VOICES[v].cue = nil end
        S.hushT = S.real + time - 0.02
    end
    local function play(V, dt)
        local c = V.cue
        local vol = 0
        if c then
            V.k = V.k + dt
            local k = V.k
            if k >= c[4] + c[5] + c[6] then V.cue = nil
            elseif k >= 0 then
                vol = c[3] * V.loud * shape(k, c[4], c[5], c[6])
                if (c[8] or 0) > 0 then vol = vol * (1 - c[8] * (0.5 + 0.5 * sin(k * (c[9] or 60)))) end
                vol = min(vol, 100) * CONFIG.SOUND_VOLUME * ((c[3] >= 50) and Bo.k or sqrt(Bo.k))
            end
        end
        local id = V.id
        if not id then return end
        if vol > 1 then
            local w = CONFIG.WAVE[c[1]] or 0
            if V.wave ~= w then V.wave = w; mset(id, "wave type", w) end
            if V.note then
                local pitch = V.note
                -- (torn metal: a new note each time, but the same one for all that play it together)
                if (c[10] or 0) > 0 then
                    local r = abs(sin(S.pic * 12.9898 + V.note * 78.233)) * 4375.85
                    pitch = pitch * (1 - c[10] * (r - floor(r)))
                end
                pitch = clamp(pitch, 0.05, 3)
                if not V.pitch or abs(pitch - V.pitch) > 0.02 then V.pitch = pitch; mset(id, "pitch", pitch) end
            end
            if not V.vol or abs(vol - V.vol) > 6 * Bo.k then V.vol = vol; mset(id, "volume", vol) end
            if not V.on then V.on = true; mact(id, true) end
        elseif V.on then V.on = false; mact(id, false) end
    end
    function K.soundOff()
        for v = 1, N do VOICES[v].cue, VOICES[v].on = nil, false; mact(devId(INPUTS[v]), false) end
    end
    updateSound = function()
        local calls = BUD.n
        -- (which object hangs on which pin: looked up once a second)
        if S.real >= (S.sndIdT or 0) then
            S.sndIdT = S.real + 1
            local n = 0
            for v = 1, N do
                local V, id = VOICES[v], devId(INPUTS[v])
                if id then n = n + 1 end
                if V.id ~= id then V.id, V.wave, V.pitch, V.vol, V.on = id, nil, nil, nil, false; S.sndX = nil end
            end
            if S.sndCount ~= n then S.sndCount = n; log("[Outis] sound: " .. n .. "/" .. N .. " synthesizers wired") end
        end
        -- the synthesizers ride with the camera, so they are always heard: they are only moved when the camera has gone more than a metre, four of them each time
        local Wc = S.walker
        local cx, cy = Wc and Wc.camX, Wc and Wc.camY
        if not (fin(cx) and fin(cy)) then cx, cy = S.A.x, S.A.y end
        if not S.sndRow and fin(cx) and fin(cy) and S.real >= (S.sndMoveT or 0) and (S.sndX == nil or abs(cx - S.sndX) + abs(cy - S.sndY) > 1) then
            S.sndMoveT, S.sndRow = S.real + 0.5, 1
            S.sndX, S.sndY = cx, cy
        end
        if S.sndRow then
            for v = S.sndRow, min(N, S.sndRow + 3) do
                local id = VOICES[v].id
                if id then call(ent(id), "setPosition", (S.sndX or cx) + 0.3 * ((v - 1) % 2), (S.sndY or cy) - 0.3 * floor((v + 1) / 2)) end
            end
            S.sndRow = S.sndRow + 4
            if S.sndRow > N then S.sndRow = nil end
        end
        if Bo.step < 2 then boostStep(VOICES[N]) end
        local dt = S.dt or 0.033
        for v = 1, N do
            local V = VOICES[v]
            if V.cue or V.on then play(V, dt) end
        end
        BUD.n = calls + min(BUD.n - calls, 10)              -- (a loud cut must not take anything away from the drawing: see CALL_BUDGET)
    end
end
