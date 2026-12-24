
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
-- every call to the game is counted, so a tick never asks the game for too much (CALL_BUDGET)
local BUD = { n = 0 }
local function over() return BUD.n >= CONFIG.CALL_BUDGET end
-- calls a game function and never lets it throw
local function call(e, method, ...)
    if e == nil then return nil end
    BUD.n = BUD.n + 1
    local f = e[method]
    if f == nil then return nil end
    local ok, a, b, c, d = pcall(f, e, ...)
    if not ok then return nil end
    return a, b, c, d
end
-- every number the chip sends to the game is checked first: a broken number can lock the physics
local SAFE = { stopped = 0 }
local function setVel(e, vx, vy)
    if e == nil or not fin(vx) or not fin(vy) then SAFE.stopped = SAFE.stopped + 1; return end
    BUD.n = BUD.n + 1
    pcall(e.setVelocity, e, clamp(vx, -60, 60), clamp(vy, -60, 60))
end
local function setColor(e, r, g, b, a)
    if e == nil or not (fin(r) and fin(g) and fin(b) and fin(a)) then return end
    BUD.n = BUD.n + 1
    pcall(e.setColor, e, clamp(r, 0, 2), clamp(g, 0, 2), clamp(b, 0, 2), clamp(a, 0, 1))
end
local function setScale(e, sx, sy)
    if e == nil or not fin(sx) or not fin(sy) or abs(sx) > 400 or abs(sy) > 400 then SAFE.stopped = SAFE.stopped + 1; return end
    if abs(sx) < 0.001 then sx = (sx < 0) and -0.001 or 0.001 end
    if abs(sy) < 0.001 then sy = (sy < 0) and -0.001 or 0.001 end
    BUD.n = BUD.n + 1
    pcall(e.setScale, e, sx, sy)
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
    local ok, x, y = pcall(e.getPosition, e)
    if ok and fin(x) and fin(y) then return x, y end
    return nil
end
local function getVel(e)
    if e == nil then return 0, 0 end
    BUD.n = BUD.n + 1
    local ok, x, y = pcall(e.getVelocity, e)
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
local S = {
    t = 0, dt = 0.033, frame = 0, key = nil,
    on = true,                          -- STAND: out (true) or sent away (false)
    auto = CONFIG.AUTO_START,           -- AUTO: hunts by itself
    own = {},                           -- ids that belong to the chip (never targets, never pushed)
    pool = {},
    allCar = {}, nCar = 0,
    cscan = { list = nil, i = 0, passes = 0, done = false },
    face = 1,
    walker = nil,                       -- { e, x, y, vx, vy }: the invisible block that walks
    A = { x = nil, y = nil },           -- where the stand's chest is
    P = nil,                            -- the stand's drawn body (a puppet)
    echo = nil,                         -- the copy from another world: { P, R, endT, ... }
    act = nil,                          -- the move it is making now: { kind, t0, ... }
    cd = { barrage = 0, punch = 0, hop = 0, copy = 0, guard = 0, veil = 0, attack = 0 },
    guard = nil, veil = nil,            -- PHASE GUARD and GOLDEN VEIL while they are on
    copies = {}, copyReq = {},          -- copied objects (and the clone requests still waiting)
    near = {}, nearT = 0, threat = nil, -- what is right around it, and anything rushing at it
    move = 0,                           -- the sideways speed it wants this tick
    joyT = -99, lastMoveT = 0, poseT = 0, wanderT = 0, wanderX = nil, combo = 0, comboN = 0,
    life = { roots = {}, n = 0, scanT = 0, trigT = 0, trigSet = {}, near = nil, nearD = nil },
    fists = {}, dust = {}, sparks = {}, blood = {}, kanji = {}, slashes = {}, slashFire = {}, flames = {}, rings = {}, rifts = {}, orbs = {}, shards = {},
    buttons = {}, status = "loading", why = "",
    err = {}, runs = {}, hits = 0, hops = 0, crumbled = 0, repelled = 0, echoHits = 0,
}
if CONFIG.EXPOSE_STATE then __stand_state = S; __stand_bud = BUD end
local function ord(e)
    local _, o = call(e, "getSortingLayer")
    if fin(o) then return floor(o + 0.5) end
    return nil
end

---------------------------------------------------------------------
-- 3. SPRITE CARRIERS: hidden one-part objects in the save, found by their sorting order
---------------------------------------------------------------------
local KINDS = {
    { k = "fist", o = CONFIG.ORD_FIST, n = CONFIG.N_FIST },
    { k = "ring", o = CONFIG.ORD_RING, n = CONFIG.N_RING },
    { k = "dust", o = CONFIG.ORD_DUST, n = CONFIG.N_DUST },
    { k = "spark", o = CONFIG.ORD_SPARK, n = CONFIG.N_SPARK },
    { k = "blood1", o = CONFIG.ORD_BLOOD1, n = CONFIG.N_BLOOD1 },
    { k = "blood2", o = CONFIG.ORD_BLOOD2, n = CONFIG.N_BLOOD2 },
    { k = "blood3", o = CONFIG.ORD_BLOOD3, n = CONFIG.N_BLOOD3 },
    { k = "blood4", o = CONFIG.ORD_BLOOD4, n = CONFIG.N_BLOOD4 },
    { k = "kanji1", o = CONFIG.ORD_KANJI1, n = CONFIG.N_KANJI1 },
    { k = "kanji2", o = CONFIG.ORD_KANJI2, n = CONFIG.N_KANJI2 },
    { k = "kanji3", o = CONFIG.ORD_KANJI3, n = CONFIG.N_KANJI3 },
    { k = "kanji4", o = CONFIG.ORD_KANJI4, n = CONFIG.N_KANJI4 },
    { k = "kanji5", o = CONFIG.ORD_KANJI5, n = CONFIG.N_KANJI5 },
    { k = "rift", o = CONFIG.ORD_RIFT, n = CONFIG.N_RIFT },
    { k = "orb", o = CONFIG.ORD_ORB, n = CONFIG.N_ORB },
    { k = "aura", o = CONFIG.ORD_AURA, n = CONFIG.N_AURA },
    { k = "wing", o = CONFIG.ORD_WING, n = CONFIG.N_WING },
    { k = "slash", o = CONFIG.ORD_SLASH, n = CONFIG.N_SLASH },
    { k = "flame", o = CONFIG.ORD_FLAME, n = CONFIG.N_FLAME },
    { k = "shard", o = CONFIG.ORD_SHARD, n = CONFIG.N_SHARD },
    { k = "uarmB", o = CONFIG.ORD_UARMB, n = 1 },
    { k = "farmB", o = CONFIG.ORD_FARMB, n = 1 },
    { k = "thighB", o = CONFIG.ORD_THIGHB, n = 1 },
    { k = "shinB", o = CONFIG.ORD_SHINB, n = 1 },
    { k = "footB", o = CONFIG.ORD_FOOTB, n = 1 },
    { k = "low", o = CONFIG.ORD_LOW, n = 1 },
    { k = "mid", o = CONFIG.ORD_MID, n = 1 },
    { k = "chest", o = CONFIG.ORD_CHEST, n = 1 },
    { k = "head", o = CONFIG.ORD_HEAD, n = 1 },
    { k = "thighF", o = CONFIG.ORD_THIGHF, n = 1 },
    { k = "shinF", o = CONFIG.ORD_SHINF, n = 1 },
    { k = "footF", o = CONFIG.ORD_FOOTF, n = 1 },
    { k = "uarmF", o = CONFIG.ORD_UARMF, n = 1 },
    { k = "farmF", o = CONFIG.ORD_FARMF, n = 1 },
    { k = "uarmB2", o = CONFIG.ORD_UARMB2, n = 1 },
    { k = "farmB2", o = CONFIG.ORD_FARMB2, n = 1 },
    { k = "thighB2", o = CONFIG.ORD_THIGHB2, n = 1 },
    { k = "shinB2", o = CONFIG.ORD_SHINB2, n = 1 },
    { k = "footB2", o = CONFIG.ORD_FOOTB2, n = 1 },
    { k = "low2", o = CONFIG.ORD_LOW2, n = 1 },
    { k = "mid2", o = CONFIG.ORD_MID2, n = 1 },
    { k = "chest2", o = CONFIG.ORD_CHEST2, n = 1 },
    { k = "head2", o = CONFIG.ORD_HEAD2, n = 1 },
    { k = "thighF2", o = CONFIG.ORD_THIGHF2, n = 1 },
    { k = "shinF2", o = CONFIG.ORD_SHINF2, n = 1 },
    { k = "footF2", o = CONFIG.ORD_FOOTF2, n = 1 },
    { k = "uarmF2", o = CONFIG.ORD_UARMF2, n = 1 },
    { k = "farmF2", o = CONFIG.ORD_FARMF2, n = 1 },
}
local TOTAL_CAR = 0
for i = 1, seqLen(KINDS) do TOTAL_CAR = TOTAL_CAR + KINDS[i].n; S.pool[KINDS[i].k] = {} end
local function kindOf(o)
    for i = 1, seqLen(KINDS) do
        local K = KINDS[i]
        if o >= K.o and o < K.o + K.n * 10 and (o - K.o) % 10 == 0 then return K.k end
    end
    return nil
end
-- several stand chips share the map: each carrier is claimed by one of them
local function claims()
    if type(shared) ~= "table" then return {} end
    if type(shared.stand_claims) ~= "table" then shared.stand_claims = {} end
    return shared.stand_claims
end
local function sprHide(c)
    if c and c.vis ~= false then c.vis = false; BUD.n = BUD.n + 1; pcall(c.e.setVisible, c.e, 0) end
end
local function sprShow(c)
    if c.vis ~= true then c.vis = true; BUD.n = BUD.n + 1; pcall(c.e.setVisible, c.e, 1) end
end
local function sprMove(c, x, y, a)
    a = a or 0
    if not (fin(x) and fin(y) and fin(a)) then SAFE.stopped = SAFE.stopped + 1; return end
    if c.px == nil or abs(x - c.px) > CONFIG.SEND_POS or abs(y - c.py) > CONFIG.SEND_POS then
        c.px, c.py = x, y; BUD.n = BUD.n + 1; pcall(c.e.setPosition, c.e, x, y)
    end
    if c.pa == nil or abs(a - c.pa) > CONFIG.SEND_ANG then c.pa = a; BUD.n = BUD.n + 1; pcall(c.e.setAngle, c.e, a) end
end
local function sprScale(c, sx, sy)
    if c.sx == nil or abs(sx - c.sx) > abs(c.sx) * CONFIG.SEND_SCALE + 0.002 or abs(sy - c.sy) > abs(c.sy) * CONFIG.SEND_SCALE + 0.002 then
        c.sx, c.sy = sx, sy; setScale(c.e, sx, sy)
    end
end
local function sprAlpha(c, a)
    if fin(a) and (c.al == nil or abs(a - c.al) > CONFIG.SEND_ALPHA or c.tinted) then
        c.al, c.tinted = a, false; setColor(c.e, 1, 1, 1, a)
    end
end
-- a tinted sprite: colour (r, g, b) and alpha, sent only when they change enough to see
local function sprColor(c, r, g, b, a)
    if not (fin(r) and fin(g) and fin(b) and fin(a)) then return end
    if c.cr == nil or not c.tinted or abs(r - c.cr) + abs(g - c.cg) + abs(b - c.cb) > 0.06 or abs(a - (c.al or -1)) > CONFIG.SEND_ALPHA then
        c.cr, c.cg, c.cb, c.al, c.tinted = r, g, b, a, true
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
        if isValid(c.e) then return c end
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
    local cl = claims()
    local c0 = cl[e._id]
    if type(c0) == "table" and c0.key ~= S.key and abs(S.t - (c0.t or -99)) < 2.5 then
        S.cscan.busy = true                 -- owned by a chip that may have just stopped: look again later
        return
    end
    cl[e._id] = { key = S.key, t = S.t }
    local c = { e = e, kind = kind, ord = o }
    local ln = call(e, "getSortingLayer")
    c.layer = (type(ln) == "string" and ln ~= "") and ln or "Default"
    S.own[e._id] = true
    S.allCar[seqLen(S.allCar) + 1] = c
    S.nCar = S.nCar + 1
    pcall(e.setDraggable, e, 0)
    pcall(e.freeze, e, 1); pcall(e.setCollisionEnabled, e, 0)
    pcall(e.setVisible, e, 0); c.vis = false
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
        if not ok or type(l) ~= "table" then sc.done = true; log("[Stand] the world list is not available: no sprites"); return end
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
            log("[Stand] sprites ready: " .. S.nCar .. "/" .. TOTAL_CAR)
        end
    end
end
local function refreshClaims()
    if S.t < (S.claimT or 0) then return end
    S.claimT = S.t + 1
    local cl = claims()
    for i = 1, seqLen(S.allCar) do cl[S.allCar[i].e._id] = { key = S.key, t = S.t } end
end

---------------------------------------------------------------------
-- 4. SOUND: three hidden synthesizers, one note at a time each
---------------------------------------------------------------------
local function devId(name)
    if type(inputs) ~= "table" or type(inputs.entity) ~= "table" then return nil end
    return idOf(inputs.entity[name])
end
local function mset(id, key, v)
    if type(v) == "number" and not fin(v) then return end
    if id and mechanic and mechanic.setValue then pcall(mechanic.setValue, id, key, v) end
end
local function mact(id, on) if id and mechanic and mechanic.setActivation then pcall(mechanic.setActivation, id, on and 1 or 0) end end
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
    local l, acc, oct = string.match(tostring(note), "^([A-Ga-g])([seqLen(b)]?)(%-?%d)$")
    if not l then return 1 end
    local st = NOTE_STEP[string.upper(l)] + ((acc == "#") and 1 or (acc == "b") and -1 or 0) + (tonumber(oct) - 4) * 12
    p = clamp(2 ^ (st / 12), 0.05, 3)
    PITCH_OF[note] = p
    return p
end
local function playSound(list)
    if not CONFIG.SOUND_ON or type(list) ~= "table" then return end
    for k = 1, min(seqLen(list), 16) do
        local n = list[k]
        local V = VOICES[n[1]]
        if V and seqLen(V.q) < 16 then
            local e = { t = S.t + n[2], pitch = notePitch(n[3]), wave = CONFIG.WAVE[n[4]] or 0,
                        vol = clamp(n[5] * CONFIG.SOUND_VOLUME, 0, 100), len = max(n[6] or 0, CONFIG.NOTE_MIN) }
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
        if not V.pitch or math.abs(pitch - V.pitch) > 0.004 then V.pitch = pitch; mset(id, "pitch", pitch) end
        if not V.vol or math.abs(vol - V.vol) > 0.5 then V.vol = vol; mset(id, "volume", vol) end
        if not V.on then V.on = true; mact(id, true) end
        V.offAt = S.t + 1
    elseif V.on then
        V.on = false; mact(id, false)
    end
end
local function updateSound()
    -- the synthesizers ride with the camera, so they are always heard (the method of the cartoon cat save)
    if S.t >= (S.sndMoveT or 0) then
        S.sndMoveT = S.t + 0.25
        local cx, cy = nil, nil
        if camera and camera.getPosition then
            local ok, a, b = pcall(camera.getPosition)
            if ok then if type(a) == "table" then cx, cy = a.x or a[1], a.y or a[2] else cx, cy = a, b end end
        end
        if not (fin(cx) and fin(cy)) and fin(S.A.x) then cx, cy = S.A.x, S.A.y end
        local n = 0
        for v = 1, NVOICE do
            local id = devId(VOICE_INPUTS[v])
            if id then
                n = n + 1
                if fin(cx) and fin(cy) then call(ent(id), "setPosition", cx, cy - 0.3 * v) end
            end
        end
        if S.sndCount ~= n then S.sndCount = n; log("[Stand] sound: " .. n .. "/" .. NVOICE .. " synthesizers wired") end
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
                        log("[Stand] sound: synthesizer " .. v .. " plays (pitch sent " .. string.format("%.2f", e.pitch)
                            .. ", reads back " .. tostring(okv and back) .. ")")
                    end
                end
            end
        end
    end
end
