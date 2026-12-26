---------------------------------------------------------------------
-- 1. SAFE HELPERS: every call to the game is counted, and none of them can stop the script
---------------------------------------------------------------------
local abs, sqrt, min, max, floor = math.abs, math.sqrt, math.min, math.max, math.floor
local cos, sin, pi = math.cos, math.sin, math.pi
local atan2 = math.atan2 or function(y, x) return math.atan(y, x) end
local log = print or function() end
local D2R = pi / 180
local TEXEL = 1 / 51.1                  -- metres: one stored pixel of a picture at scale 1, and one pixel of the game's own livings
local NAT = 1 / 8                       -- the scale at which my pictures have their natural size (8 stored pixels are one pixel of a living)
local DOT = TEXEL / 2                   -- metres: a dot as I drew it (half a pixel of a living)

local function clamp(v, a, b) if v ~= v then return a end if v < a then return a elseif v > b then return b end return v end
local function fin(v) return type(v) == "number" and v == v and v > -1e6 and v < 1e6 end
local function yes(v) return v == true or (type(v) == "number" and v ~= 0) end
local function rand(a, b) return a + math.random() * (b - a) end
local function sign(v) return (v < 0) and -1 or 1 end
local function ease(k) k = clamp(k, 0, 1); return k * k * (3 - 2 * k) end
local function near180(a) a = a % 360; if a > 180 then a = a - 360 end return a end      -- the shortest way round (degrees)
local BUD = { n = 0, max = CONFIG.CALL_BUDGET }                                            -- game calls of this picture
-- THE GAME'S OWN FUNCTIONS, CALLED STRAIGHT: each time a script writes e.setPosition the game makes a new little function for that one call. Thousands of them a second are what it
-- warns about as MEMORY OVERLOAD. So its functions are called with the thing's number. (Should they ever be hidden, each thing is asked for each of them once, and it is kept.)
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
-- calls a function of the game on a thing; gives nil if there is no such thing or function any more
local function call(e, name, ...)
    if e == nil then return nil end
    BUD.n = BUD.n + 1
    local f, ok, a, b, c, d = rawf(name), nil, nil, nil, nil, nil
    if f then ok, a, b, c, d = pcall(f, e._id, ...)
    else
        f = meth(e, name)
        if not f then return nil end
        ok, a, b, c, d = pcall(f, e, ...)
    end
    if not ok then return nil end
    return a, b, c, d
end
local function seqLen(t)                                -- (the game's Lua is not reliable with # on its own tables)
    if type(t) ~= "table" then return 0 end
    local n = 0
    while n < 512 and t[n + 1] ~= nil do n = n + 1 end
    return n
end
local ENT, nENT = {}, 0
local function ent(id)
    local e = ENT[id]
    if e == nil then
        if nENT > 600 then ENT, nENT = {}, 0 end
        e = Entity(id); ENT[id] = e; nENT = nENT + 1
    end
    return e
end
local function idOf(v)
    if type(v) == "number" then return (v == v and v ~= 0 and v ~= -1) and v or nil end
    if type(v) == "table" and v._id ~= nil and not v._nil then return v._id end
    return nil
end
local function isValid(e) return e ~= nil and yes(call(e, "isValid")) end
local function getPos(e)
    local x, y = call(e, "getPosition")
    if fin(x) and fin(y) then return x, y end
    return nil
end
local function now()
    if env and env.time then
        local ok, t = pcall(env.time)
        if ok and fin(t) then return t end
    end
    return nil
end
local function camPos()
    if camera and camera.getPosition then
        local ok, a, b = pcall(camera.getPosition)
        if ok then
            if type(a) == "table" then a, b = a.x or a[1], a.y or a[2] end
            if fin(a) and fin(b) then return a, b end
        end
    end
    return nil
end
-- several scripts share one table of the game: each of mine keeps its own notes there
local function common(name)
    if type(shared) ~= "table" then return {} end
    local t = shared[name]
    if type(t) ~= "table" then t = {}; shared[name] = t end
    return t
end

---------------------------------------------------------------------
-- 2. WHAT THE SCRIPT REMEMBERS
---------------------------------------------------------------------
local K = {}                                            -- the functions of the bigger systems (a table keeps the script under the limit of 200 local names)
local S = {
    t = 0, dt = 0.0167, pic = 0, key = nil,             -- the clock; pictures drawn so far; this script's own number
    own = {},                                           -- everything that belongs to him: it never turns to stone and never protects anybody
    melon = nil, req = nil, askT = -99, tries = 0,      -- his body
    want = CONFIG.START_BANDAGED and 0 or 1,            -- what you want: 0 = bandage on, 1 = off
    off = CONFIG.START_BANDAGED and 0 or 1,             -- how far it is off (0..1)
    open = CONFIG.START_BANDAGED and 0 or 1,            -- how far his eye is open
    alert = 0, hissT = -99,                             -- how excited the snakes are; when one of them hisses next
    target = nil,                                       -- the living he looks at
    calls = 0, err = {}, easy = 0,                      -- game calls for one picture; errors; how much less he does than he could (0..3)
    n = { stones = 0, plain = 0, broken = 0, halves = 0, off = 0, on = 0, hisses = 0, lists = 0, held = 0 },
}
if CONFIG.EXPOSE_STATE then __gorgon = { S = S, K = K, BUD = BUD, CONFIG = CONFIG, POSE = POSE, ROLES = ROLES } end

---------------------------------------------------------------------
-- 3. HIS PICTURES: hidden one-part things in the save, found by their drawing order. Each one is kept by one script only
---------------------------------------------------------------------
local PIC, SLOT, TOTAL, nPic = {}, {}, 0, 0             -- PIC[kind][number]
local function texOf(kind) return TEX[kind] or TEX[string.sub(kind, 1, -2)] end           -- (ha_b2 is the picture ha_b at another drawing order)
for i = 1, seqLen(CONFIG.PICS) do
    local d = CONFIG.PICS[i]
    PIC[d[1]] = {}
    for j = 1, d[3] do SLOT[d[2] + (j - 1) * 10] = { d[1], j }; TOTAL = TOTAL + 1 end
end
local SEND = { pos = rawf("setPosition"), ang = rawf("setAngle"), scl = rawf("setScale"), col = rawf("setColor"), vis = rawf("setVisible") }
local function hide(c)
    if not c or c.vis == false then return end
    c.vis = false; call(c.e, "setVisible", 0)
    -- (the game can bring a picture back with the look it had when it was hidden: so everything is sent again the next time it is shown)
    c.a, c.sx, c.sy, c.al = 1e4, 0, 0, -1
    if S.parkY and fin(c.x) and c.x < 1e6 then c.y = S.parkY; call(c.e, "setPosition", c.x, c.y) end
end
local OFF = { 0.002, 0.5, 0.04 }                        -- how far off a picture may be right now (metres, degrees, share of its size)
-- draws a picture with its middle at (x, y), turned a degrees, kx and ky times its natural size (below 0 = mirrored). Only what really changed is sent to the game
local function draw(c, x, y, a, kx, ky, al)
    if not c then return end
    al = al or 1
    local z = x + y + a + kx + ky + al
    if z ~= z or z > 1e6 or z < -1e6 then return end                                       -- (not a number: never sent to the game)
    local full = BUD.n >= BUD.max
    if not c.vis and full then return end                                                  -- (not shown yet: it can wait for the next picture)
    local e = c.e
    local id, d, n = e._id, OFF[1], BUD.n
    local dx, dy = x - c.x, y - c.y
    if dx > d or dx < -d or dy > d or dy < -d then
        c.x, c.y = x, y; n = n + 1
        if SEND.pos then pcall(SEND.pos, id, x, y) else call(e, "setPosition", x, y) end
    end
    -- (its turn and its size can wait when the game calls run out: its place cannot, or it would hang in the air)
    if not full or not c.vis then
        local turn = (a - c.a) % 360
        if turn > 180 then turn = 360 - turn end
        if turn > OFF[2] or c.a > 9000 then
            c.a = a; n = n + 1
            if SEND.ang then pcall(SEND.ang, id, a) else call(e, "setAngle", a) end
        end
        local sx, sy = kx * NAT, ky * NAT
        if abs(sx) < 0.002 then sx = sign(sx) * 0.002 end
        if abs(sy) < 0.002 then sy = sign(sy) * 0.002 end
        if abs(sx - c.sx) > abs(c.sx) * OFF[3] or abs(sy - c.sy) > abs(c.sy) * OFF[3] then
            c.sx, c.sy = sx, sy; n = n + 1
            if SEND.scl then pcall(SEND.scl, id, sx, sy) else call(e, "setScale", sx, sy) end
        end
        if al ~= c.al and (abs(al - c.al) > 0.03 or al <= 0 or al >= 1) then
            c.al = al; n = n + 1
            local v = c.tone or 1                       -- (1 = as drawn, less = darker)
            if SEND.col then pcall(SEND.col, id, v, v, v, al) else call(e, "setColor", v, v, v, al) end
        end
    end
    if not c.vis then
        c.vis = true; n = n + 1
        if SEND.vis then pcall(SEND.vis, id, 1) else call(e, "setVisible", 1) end
    end
    BUD.n = n
end
-- free pictures of a kind (stone pixels, rocks, dust ...): one is taken and later given back
local function take(kind)
    local P = PIC[kind]
    for i = 1, seqLen(P) do
        local c = P[i]
        if c and not c.used then c.used = true; return c end
    end
    return nil
end
local function give(c)
    if not c then return end
    hide(c); c.used = false
    if c.at then c.at, c.tone = nil, nil; call(c.e, "setSortingLayer", "Default", c.o) end                                                      -- (it gets its own drawing order back)
end
local function hideKind(kind) local P = PIC[kind]; for i = 1, seqLen(P) do hide(P[i]) end end

local SCAN = { i = 0, passes = 0 }
local function tryPicture(v)
    local id = idOf(v)
    if not id or S.own[id] then return end
    local e = ent(id)
    local _, o = call(e, "getSortingLayer")
    if not fin(o) then return end
    o = floor(o + 0.5)
    local cl = common("gorgon_claims")
    local q = cl[id]
    local lent = false
    if type(q) == "table" and q.o then lent = o ~= q.o; o = q.o end                         -- (while it lies on a statue it has another drawing order: its own number is in the notes)
    local s = SLOT[o]
    if not s or PIC[s[1]][s[2]] then return end
    if type(q) == "table" and q.key ~= S.key and abs(S.t - (q.t or -99)) < 2.5 then SCAN.busy = true; return end
    cl[id] = { key = S.key, t = S.t, o = o }
    -- (its place, turn and size: numbers that nothing has, so all of it is sent the first time it is drawn)
    local kind = s[1]
    if string.sub(kind, 1, 2) == "rk" then              -- (a group of stones also remembers where it lies on somebody)
        PIC[kind][s[2]] = { e = e, kind = kind, o = o, claim = cl[id], x = 1e9, y = 1e9, a = 1e4, sx = 0, sy = 0, al = -1, vis = false, used = false,
            at = nil, tone = nil, part = 0, rx = 0, ry = 0, ra = 0, rkx = 1, rky = 1, rt = 0, rset = false }
    else PIC[kind][s[2]] = { e = e, kind = kind, o = o, claim = cl[id], x = 1e9, y = 1e9, a = 1e4, sx = 0, sy = 0, al = -1, vis = false, used = false } end
    S.own[id] = true; nPic = nPic + 1
    call(e, "setDraggable", 0); call(e, "freeze", 1); call(e, "setCollisionEnabled", 0); call(e, "setVisible", 0)
    -- (what belongs behind him is stored with numbers nobody else uses, so it is found for certain; now it goes right behind the melon, whose own parts have -2 to 2)
    if o < 0 then call(e, "setSortingLayer", "Default", CONFIG.BEHIND + floor((o + 1000) / 10)) elseif lent then call(e, "setSortingLayer", "Default", o) end
end
-- everything there is on the map. The game's own function gives plain numbers, which cost next to nothing; the one for scripts makes a thing with all its functions for each of them
function K.allThings()
    BUD.n = BUD.n + 1
    S.n.lists = S.n.lists + 1
    local ok, l = false, nil
    local f = rawf("findAll")
    if f then ok, l = pcall(f); if ok and type(l) == "table" and l[1] ~= nil then return l end end
    if entity and entity.findAll then ok, l = pcall(entity.findAll) end
    if (not ok or type(l) ~= "table") and entity and entity.all_id then ok, l = pcall(entity.all_id) end
    return (ok and type(l) == "table") and l or nil
end
function K.pictures()
    if SCAN.done then
        if S.t >= (SCAN.keepT or 0) then                -- (its claims are renewed once a second)
            SCAN.keepT = S.t + 1
            local cl = common("gorgon_claims")
            for _, P in pairs(PIC) do
                for i = 1, seqLen(P) do local c = P[i]; c.claim.key, c.claim.t = S.key, S.t; if cl[c.e._id] ~= c.claim then cl[c.e._id] = c.claim end end
            end
        end
        return
    end
    if not SCAN.list then
        if S.t < (SCAN.nextT or 0) then return end
        SCAN.nextT, SCAN.startT = S.t + 0.5, SCAN.startT or S.t
        local l = K.allThings()
        if not l then SCAN.done = true; log("[Gorgon] the game gives no list of things: no pictures"); return end
        SCAN.list, SCAN.i, SCAN.busy, SCAN.passes = l, 0, false, SCAN.passes + 1
    end
    local before = nPic
    for _ = 1, 40 do
        local v = SCAN.list[SCAN.i + 1]
        if v == nil or nPic >= TOTAL or nPic - before >= 16 then break end                         -- (a few at a time: all of them at once would be a jolt for the game)
        SCAN.i = SCAN.i + 1
        pcall(tryPicture, v)
    end
    if nPic >= TOTAL or SCAN.list[SCAN.i + 1] == nil then
        SCAN.list = nil
        if nPic >= TOTAL or (SCAN.passes >= 2 and not SCAN.busy) or S.t - SCAN.startT > 6 then
            SCAN.done = true
            log("[Gorgon] pictures ready: " .. nPic .. "/" .. TOTAL)
        end
    end
end

---------------------------------------------------------------------
-- 4. SOUND: hidden synthesizers. A recipe (CUE in the settings) takes one of them for each of its notes, or as many as it wants for hiss; each works out its volume again and
--    again and only sends what has changed enough to be heard
---------------------------------------------------------------------
local function devId(name)
    if type(inputs) ~= "table" or type(inputs.entity) ~= "table" then return nil end
    return idOf(inputs.entity[name])
end
do
    local INPUTS = CONFIG.SYNTH_INPUTS
    local N = seqLen(INPUTS)
    local V, boost, step, stepT, idT, lastX, lastY, row, turnV = {}, 1, 0, 0, 0, nil, nil, nil, 0
    for v = 1, N do V[v] = { k = 0, on = false } end
    local function set(id, key, v) if id and mechanic and mechanic.setValue then BUD.n = BUD.n + 1; pcall(mechanic.setValue, id, key, v) end end
    local function switch(id, on) if id and mechanic and mechanic.setActivation then BUD.n = BUD.n + 1; pcall(mechanic.setActivation, id, on and 1 or 0) end end
    -- LOUDER THAN 100 %: the synthesizers are quiet beside the game's own sounds. One silent synthesizer is asked for more than 100 once at the start; only if the game takes it,
    -- the loud sounds are played louder than that
    local function boostStep(q)
        if step == 2 or not (q and q.id) then return end
        if CONFIG.SOUND_BOOST <= 1 or not (mechanic and mechanic.setValue and mechanic.getValue) then step = 2; return end
        if step == 0 then step, stepT = 1, S.t; set(q.id, "volume", 100 * CONFIG.SOUND_BOOST); return end
        if S.t - stepT < 0.4 then return end
        local ok, v = pcall(mechanic.getValue, q.id, "volume")
        if ok and fin(v) and v > 101 then boost = min(CONFIG.SOUND_BOOST, v / 100) end
        step, q.vol = 2, 0
        set(q.id, "volume", 0)
    end
    -- a synthesizer for a new note: a free one, if possible one that has this kind of wave already; else the one whose sound is nearest its end
    local function voice(w)
        local free, best, bk = nil, 1, -9
        local n = (step < 2 and N > 1) and N - 1 or N
        for i = 1, n do
            local v = (turnV + i - 1) % n + 1
            local q = V[v]
            if not q.cue then
                if q.wave == w then turnV = v; return q end
                free = free or v
            else
                local k = q.k / (q.cue[4] + q.cue[5] + q.cue[6])
                if k > bk then best, bk = v, k end
            end
        end
        turnV = free or best
        return V[turnV]
    end
    function K.play(list, loud)
        if not CONFIG.SOUND_ON or N < 1 then return end
        local mul = 1 - math.random() * CONFIG.CUE_JITTER
        local left = N
        for i = 1, min(seqLen(list), 12) do
            local c = CONFIG.CUE[list[i]]
            if c then
                local notes, w = type(c[2]) == "table" and c[2] or nil, CONFIG.WAVE[c[1]] or 0
                for j = 1, min(left, notes and seqLen(notes) or c[2]) do
                    local q = voice(w)
                    q.cue, q.k, q.loud, q.note = c, -(c[7] or 0), loud or 1, notes and notes[j] * mul or nil
                    left = left - 1
                end
            end
        end
    end
    local function sound(q, dt)
        local c, vol = q.cue, 0
        if c then
            q.k = q.k + dt
            local k, a, h, r = q.k, c[4], c[5], c[6]
            if k >= a + h + r then q.cue = nil
            elseif k >= 0 then
                local v = k < a and k / a or 1
                if k > a + h then v = clamp(1 - (k - a - h) / r, 0, 1); v = v * v end
                if (c[8] or 0) > 0 then v = v * (1 - c[8] * (0.5 + 0.5 * sin(k * (c[9] or 60)))) end
                vol = min(100, c[3] * q.loud * v) * CONFIG.SOUND_VOLUME * ((c[3] >= 50) and boost or sqrt(boost))
            end
        end
        local id = q.id
        if not id then return end
        if vol > 1 then
            local w = CONFIG.WAVE[c[1]] or 0
            if q.wave ~= w then q.wave = w; set(id, "wave type", w) end
            local p = q.note and clamp(q.note, 0.05, 3)
            if p and (not q.pitch or abs(p - q.pitch) > 0.02) then q.pitch = p; set(id, "pitch", p) end
            if not q.vol or abs(vol - q.vol) > 6 * boost then q.vol = vol; set(id, "volume", vol) end
            if not q.on then q.on = true; switch(id, true) end
        elseif q.on then q.on = false; switch(id, false) end
    end
    function K.soundOff() for v = 1, N do V[v].cue, V[v].on = nil, false; switch(devId(INPUTS[v]), false) end end
    function K.sound()
        local before = BUD.n
        if S.t >= idT then                              -- (which one hangs on which wire: looked up once a second)
            idT = S.t + 1
            for v = 1, N do
                local q, id = V[v], devId(INPUTS[v])
                if q.id ~= id then q.id, q.wave, q.pitch, q.vol, q.on = id, nil, nil, nil, false; lastX = nil; if id then S.own[id] = true end end
            end
        end
        -- they ride with the camera, so they are always heard: moved only when it has gone more than a metre, four of them for each picture
        if not row and S.camX and (not lastX or abs(S.camX - lastX) + abs(S.camY - lastY) > 1) then row, lastX, lastY = 1, S.camX, S.camY end
        if row then
            for v = row, min(N, row + 3) do if V[v].id then call(ent(V[v].id), "setPosition", lastX + 0.3 * (v % 2), lastY - 0.3 * floor(v / 2)) end end
            row = row + 4
            if row > N then row = nil end
        end
        if step < 2 then boostStep(V[N]) end
        for v = 1, N do if V[v].cue or V[v].on then sound(V[v], S.dt) end end
        BUD.n = before + min(BUD.n - before, 10)        -- (a loud moment must not take anything away from the drawing)
    end
end

