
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
    -- (whose part each of them is, is known now: the game need not be asked part by part)
    for i = 1, seqLen(parts) do
        local id = parts[i]._id
        if ROOT[id] == nil then ROOT[id] = rootId; nROOT = nROOT + 1 end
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
local K = {}                            -- the chip's bigger functions live in here (the game allows a script 200 names of its own)
local S = {
    t = 0, dt = 0.0167, frame = 0, key = nil,
    own = {},                           -- ids that belong to the chip (never hurt, never moved, never ridden by)
    pool = {},
    allCar = {}, nCar = 0,
    cscan = { list = nil, i = 0, passes = 0, done = false },
    face = 1,                           -- 1 = it faces right, -1 = left
    A = { x = nil, y = nil },           -- the floor under the middle of the horse
    walker = nil,                       -- the invisible block that carries it
    hull = nil,                         -- its solid body
    spare = nil,                        -- the block that waits to take the walker's place
    ground = nil,                       -- where it last stood
    ask = {}, asked = {}, made = {},    -- new blocks: asked for now, all that were asked for, what was made
    hpUnit = nil, realHit = false, hitFrom = 0, ramT = -99,   -- how the game counts a block's health; from when hits count;
                                        -- when it last ran into somebody itself
    H = nil,                            -- the drawn horse (its pictures and its pose)
    gallop = CONFIG.GALLOP_START,
    air = false, falling = false, landT = -99, jumpT = -99,
    act = nil,                          -- the move it is making now: { kind, t0, ... }
    cd = { kick = 0, rear = 0 },
    rider = nil,                        -- who sits in the saddle
    off = nil,                          -- the last rider, for the moment after it got off
    call = nil,                         -- the living it is trotting to, to let it climb on
    noMount = {},                       -- who got off a moment ago
    touchQ = {}, touchSubs = {}, trampled = {},
    joyX = 0, joyY = 0, joyUp = false,
    life = { roots = {}, objs = {}, n = 0, scanT = 0, trigSet = {}, wait = {}, vit = {} },
    gone = {},
    dust = {}, sparks = {}, blood = {}, rings = {},
    buttons = {}, status = "loading", why = "",
    hp = CONFIG.HEALTH, dead = false, hurtT = -99, lastHurtT = -99, err = {}, runs = {},
    hits = 0, kicks = 0, rears = 0, jumps = 0, mounts = 0, moved = 0,
}
if CONFIG.EXPOSE_STATE then __horse_state = S; __horse_bud = BUD; __horse_k = K end
local function ord(e)
    local _, o = call(e, "getSortingLayer")
    if fin(o) then return floor(o + 0.5) end
    return nil
end

---------------------------------------------------------------------
-- 3. SPRITE CARRIERS: hidden one-part objects in the save, found by their sorting order
---------------------------------------------------------------------
local KINDS = {}
K.PIECES = { "hlowB", "hupB", "flowB", "fupB", "body", "hlowF", "hupF", "flowF", "fupF" }
K.EFFECTS = { "dust", "ring", "spark", "blood1", "blood2", "blood3", "blood4" }
for i = 1, seqLen(K.PIECES) do
    KINDS[seqLen(KINDS) + 1] = { k = K.PIECES[i], o = CONFIG["ORD_" .. string.upper(K.PIECES[i])], n = 1 }
end
for i = 1, seqLen(K.EFFECTS) do
    local U = string.upper(K.EFFECTS[i])
    KINDS[seqLen(KINDS) + 1] = { k = K.EFFECTS[i], o = CONFIG["ORD_" .. U], n = CONFIG["N_" .. U] }
end
local TOTAL_CAR = 0
for i = 1, seqLen(KINDS) do TOTAL_CAR = TOTAL_CAR + KINDS[i].n; S.pool[KINDS[i].k] = {} end
local function kindOf(o)
    for i = 1, seqLen(KINDS) do
        local D = KINDS[i]
        if o >= D.o and o < D.o + D.n * 10 and (o - D.o) % 10 == 0 then return D.k end
    end
    return nil
end
-- several chips share the map: each picture is claimed by one of them
local function claims()
    if type(shared) ~= "table" then return {} end
    if type(shared.stand_claims) ~= "table" then shared.stand_claims = {} end
    return shared.stand_claims
end
-- does a running chip of another save (they use the same numbers for their pictures) hold this one? (its claim is fresh)
local function heldElsewhere(id)
    for k, v in pairs(shared) do
        if type(k) == "string" and type(v) == "table" and k ~= "stand_claims" and string.find(k, "_claims", 1, true) then
            local c = v[id]
            if type(c) == "table" and fin(c.t) and abs(S.t - c.t) < 2.5 then return true end
        end
    end
    return false
end
local function sprHide(c)
    if c and c.vis ~= false then
        c.vis = false; sendVis(c.e, 0)
        -- the game can bring a picture back with the look it had when it was hidden (a faded one comes back
        -- faded), so its colour and size are forgotten here and sent again whenever it is next shown
        c.al, c.cr, c.tinted, c.sx = nil, nil, nil, nil
        -- out of the triggers' boxes while it waits (it is moved back when it is shown again)
        if CONFIG.PARK_HIDDEN and c.px ~= nil and fin(c.px) and fin(S.A.y) then
            c.py = S.A.y + CONFIG.PARK_UP; sendPos(c.e, c.px, c.py)
        end
    end
end
local function sprShow(c)
    if c.vis ~= true then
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
    local kind = o and kindOf(o)
    if not kind then return end
    if type(shared) == "table" then
        local okh, yes = pcall(heldElsewhere, e._id)
        if okh and yes then return end
    end
    local cl = claims()
    local c0 = cl[e._id]
    if type(c0) == "table" and c0.key ~= S.key and abs(S.t - (c0.t or -99)) < 2.5 then
        S.cscan.busy = true                 -- owned by a chip that may have just stopped: look again later
        return
    end
    local mine = { key = S.key, t = S.t }
    cl[e._id] = mine
    local c = { e = e, kind = kind, ord = o, claim = mine }
    if kind == "body" then
        -- the layer the horse is drawn in: its rider's parts go between its pieces, so they need the same one
        local ln = call(e, "getSortingLayer")
        S.layer = (type(ln) == "string" and ln ~= "") and ln or "Default"
    end
    S.own[e._id] = true
    S.allCar[seqLen(S.allCar) + 1] = c
    S.nCar = S.nCar + 1
    BUD.n = BUD.n + 4
    ecall(e, "setDraggable", 0)
    ecall(e, "freeze", 1); ecall(e, "setCollisionEnabled", 0)
    ecall(e, "setVisible", 0); c.vis = false
    c.okT = S.t + 10
    local p = S.pool[kind]; p[seqLen(p) + 1] = c
end
local function carrierScan()
    local sc = S.cscan
    if sc.done then return end
    if not sc.list then
        sc.startT = sc.startT or S.t
        if sc.busy and S.t < (sc.nextT or 0) then return end    -- some are still claimed: look again in a moment
        sc.nextT = S.t + 0.5
        local ok, l = false, nil
        if entity and entity.findAll then ok, l = pcall(entity.findAll) end
        if (not ok or type(l) ~= "table") and entity and entity.all_id then ok, l = pcall(entity.all_id) end
        if not ok or type(l) ~= "table" then sc.done = true; log("[Horse] the world list is not available: no sprites"); return end
        sc.list, sc.i, sc.passes, sc.busy = l, 0, sc.passes + 1, false
    end
    for _ = 1, CONFIG.CARRIER_SCAN_PER_TICK do
        if S.nCar >= TOTAL_CAR then break end
        local v = sc.list[sc.i + 1]
        if v == nil then break end
        sc.i = sc.i + 1
        pcall(tryCarrier, v)
    end
    if S.nCar >= TOTAL_CAR or sc.list[sc.i + 1] == nil then
        sc.list = nil
        -- done once everything is found, or after two passes; sprites still owned by a stopped chip
        -- are looked for again (for up to 12 passes, about 10 s)
        -- (a chip the game just restarted waits until the old chip's claims run out: a few seconds)
        if S.nCar >= TOTAL_CAR or (sc.passes >= 2 and not sc.busy) or S.t - sc.startT > 6 then
            sc.done = true
            log("[Horse] sprites ready: " .. S.nCar .. "/" .. TOTAL_CAR)
        end
    end
end
local function refreshClaims()
    if S.t < (S.claimT or 0) then return end
    S.claimT = S.t + 1
    local cl = claims()
    -- each sprite's claim is the same little table, kept fresh (nothing new is made every second)
    for i = 1, seqLen(S.allCar) do
        local c = S.allCar[i]
        local C = cl[c.e._id]
        if C ~= c.claim then C = c.claim; C.key = S.key; cl[c.e._id] = C end
        C.t = S.t
    end
end

---------------------------------------------------------------------
-- 4. SOUND: six hidden synthesizers, one sound at a time each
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
local VOICE_INPUTS = CONFIG.SYNTH_INPUTS
local NVOICE = seqLen(VOICE_INPUTS)
local VOICES = {}
for v = 1, NVOICE do VOICES[v] = { q = {}, offAt = 0, on = false } end
-- a note name ("C2", "F#5", "D7") as the synthesizer's pitch number (A4 = 1, limited to its 0.05 .. 3)
local NOTE_STEP = { C = -9, D = -7, E = -5, F = -4, G = -2, A = 0, B = 2 }
local PITCH_OF = {}
local function notePitch(note)
    if type(note) == "number" then return clamp(note, 0.05, 3) end
    local p = PITCH_OF[note]
    if p then return p end
    local l, acc, oct = string.match(tostring(note), "^([A-Ga-g])([#b]?)(%-?%d)$")
    if not l then return 1 end
    local st = NOTE_STEP[string.upper(l)] + ((acc == "#") and 1 or (acc == "b") and -1 or 0) + (tonumber(oct) - 4) * 12
    p = clamp(2 ^ (st / 12), 0.05, 3)
    PITCH_OF[note] = p
    return p
end
local NOTE_FREE = {}
local function playSound(list)
    if not CONFIG.SOUND_ON or type(list) ~= "table" then return end
    for k = 1, min(seqLen(list), 16) do
        local n = list[k]
        local V = VOICES[n[1]]
        if V and seqLen(V.q) < 16 then
            -- a note record from the spare ones (given back once played)
            local e = NOTE_FREE[seqLen(NOTE_FREE)]
            if e then NOTE_FREE[seqLen(NOTE_FREE)] = nil else e = {} end
            e.t, e.pitch, e.wave = S.t + n[2], notePitch(n[3]), CONFIG.WAVE[n[4]] or 0
            e.vol, e.len = clamp(n[5] * CONFIG.SOUND_VOLUME, 0, 100), max(n[6] or 0, CONFIG.NOTE_MIN)
            -- keep each voice's queue in time order
            local j = seqLen(V.q)
            while j >= 1 and V.q[j].t > e.t do V.q[j + 1] = V.q[j]; j = j - 1 end
            V.q[j + 1] = e
        end
    end
end
-- a sweep sound on one synthesizer (the method of the SCP-049 save): pitch and volume are worked out
-- from the recipe every tick and only sent when they change enough to hear
local function envl(k, a, hold, rel)
    if k < a then return (a > 0) and (k / a) or 1 end
    if k < a + hold then return 1 end
    return clamp(1 - (k - a - hold) / max(rel, 1e-4), 0, 1)
end
local function playCue(v, name, jit)
    if not CONFIG.SOUND_ON then return end
    local c, V = CONFIG.CUE[name], VOICES[v]
    if not (c and V) then return end
    jit = jit or CONFIG.CUE_JITTER or 0
    V.cue, V.ck, V.cmul = c, 0, 1 + (math.random() * 2 - 1) * jit
end
-- plays a list of cue names on the next free synthesizers, taking turns round all of them
local function playCues(list)
    if not (CONFIG.SOUND_ON and type(list) == "table") then return end
    for i = 1, min(seqLen(list), NVOICE) do
        S.cueRot = (S.cueRot or 0) % NVOICE + 1
        playCue(S.cueRot, list[i])
    end
end
local function cueStep(V, id, dt)
    local c = V.cue
    V.ck = V.ck + dt
    local k = V.ck
    local vol, pitch = 0, V.pitch or 0.3
    if k < c[1] then
        pitch = clamp(c[3] + c[4] * k + c[7] * sin(k * c[8]), c[5], c[6]) * (V.cmul or 1)
        pitch = clamp(pitch, 0.05, 3)
        vol = clamp(c[9] * CONFIG.SOUND_VOLUME * envl(k, c[10], c[11], c[12]), 0, 100)
    else
        V.cue = nil
    end
    if not id then return end
    local w = CONFIG.WAVE[c[2]] or 0
    if V.wave ~= w then V.wave = w; mset(id, "wave type", w) end
    if vol > 0.5 then
        if not V.pitch or math.abs(pitch - V.pitch) > 0.02 then V.pitch = pitch; mset(id, "pitch", pitch) end
        if not V.vol or math.abs(vol - V.vol) > 4 then V.vol = vol; mset(id, "volume", vol) end
        if not V.on then V.on = true; mact(id, true) end
        V.offAt = S.t + 1
    elseif V.on then
        V.on = false; mact(id, false)
    end
end
local function updateSound()
    -- the synthesizers ride with the camera, so they are always heard (the method of the cartoon cat save)
    -- (they are only moved when the camera has gone more than a metre)
    local Wc = S.walker
    local cx, cy = Wc and Wc.camX, Wc and Wc.camY
    if not (fin(cx) and fin(cy)) then cx, cy = S.A.x, S.A.y end
    if fin(cx) and fin(cy) and S.t >= (S.sndMoveT or 0) and (S.sndX == nil or abs(cx - S.sndX) + abs(cy - S.sndY) > 1 or not S.sndCount) then
        S.sndMoveT = S.t + 0.5
        S.sndX, S.sndY = cx, cy
        local n = 0
        for v = 1, NVOICE do
            local id = devId(VOICE_INPUTS[v])
            if id then
                n = n + 1
                if fin(cx) and fin(cy) then call(ent(id), "setPosition", cx, cy - 0.3 * v) end
            end
        end
        if S.sndCount ~= n then S.sndCount = n; log("[Horse] sound: " .. n .. "/" .. NVOICE .. " synthesizers wired") end
    end
    local dt = S.dt or 0.033
    for v = 1, NVOICE do
        local V = VOICES[v]
        local id = devId(VOICE_INPUTS[v])
        if V.cue then cueStep(V, id, dt)
        else
            if V.on and S.t >= V.offAt then V.on = false; mact(id, false) end
            local e = V.q[1]
            if e and S.t >= e.t and not V.on then
                removeAt(V.q, 1)
                if seqLen(NOTE_FREE) < 48 then NOTE_FREE[seqLen(NOTE_FREE) + 1] = e end
                if id then
                    -- the same three values the working SCP saves send: wave type, pitch, volume; then on
                    if V.wave ~= e.wave then V.wave = e.wave; mset(id, "wave type", e.wave) end
                    if V.pitch ~= e.pitch then V.pitch = e.pitch; mset(id, "pitch", e.pitch) end
                    if V.vol ~= e.vol then V.vol = e.vol; mset(id, "volume", e.vol) end
                    mact(id, true)
                    V.on, V.offAt = true, S.t + e.len
                    if not V.told then
                        V.told = true
                        local okv, back = false, nil
                        if mechanic and mechanic.getValue then okv, back = pcall(mechanic.getValue, id, "pitch") end
                        log("[Horse] sound: synthesizer " .. v .. " plays (pitch sent " .. string.format("%.2f", e.pitch)
                            .. ", reads back " .. tostring(okv and back) .. ")")
                    end
                end
            end
        end
    end
end
