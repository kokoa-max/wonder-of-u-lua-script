--[[
  TOXIC MELON for the Melon Sandbox Lua Chip
  An original poison power for a melon:
    * POISON TOUCH   anything living the melon bumps into turns sickly green and takes damage over time
    * TOXIC SPRAY    a stream of glowing green droplets fired the way the melon faces
    * TOXIC PUDDLE   a pool of poison under the melon that hurts whatever stands in it
    * POISON CLOUD   a drifting green gas cloud that hurts living things inside it
    * MONSTER FORM   the melon turns dark and toxic, drips poison, poisons everything near it,
                     sprays twice as much and glows green (press again to go back)
    * TURN           flip which way the melon faces (it also faces the way it walks)

  The save holds: this chip, a UI Controller with the buttons, three hidden Synthesizers for sound,
  a hidden lamp for the green glow and the sprite carriers for droplets, puddles, gas and bubbles.
  The chip spawns its own living melon (or uses one wired into "melon").

  API used: Entity methods (getPosition, setVelocity, setColor, getColor, getHealth, setHealth,
  subscribeCollisionEnter, setScale, setVisible, ...), entity.findAll, spawn.create + OnSpawned,
  mechanic.setValue / setActivation for the devices, shared (so several chips do not fight),
  camera.getPosition, env.time.
--]]

---------------------------------------------------------------------
-- 0. CONFIGURATION
---------------------------------------------------------------------
local CONFIG = {
    MELON_INPUT     = "melon",
    MELON_ALIAS     = "living_melon",
    SPAWN_OFFSET    = { 0.0, 1.5 },
    SPAWN_RETRY     = 2.5,
    SPAWN_TRIES     = 5,
    HEAVY_EVERY     = 2,                -- area checks, scanning and effects every 2nd tick

    -- what counts as living (the same lists as the other chips)
    LIVING_KEYWORDS = { "human", "living", "melon", "pumpkin", "corn", "apple", "cactus",
                        "tomato", "dragon", "robot", "coral", "zombie", "android", "golem" },
    NOT_LIVING_KEYWORDS = { "juice", "flag", "seed", "staff", "flask", "syringe", "clothes",
                            "cooler", "lamp", "nature_", "light_melon", "watermelon", "lua", "chip" },
    LIVING_SCAN_PER_TICK = 150,         -- world entries checked per heavy tick
    MAX_TARGET_PARTS = 24,

    -- POISON (on whatever is hit)
    POISON_TINT     = { 0.55, 1.0, 0.35 },  -- sickly green
    POISON_TIME     = 5.0,              -- s a dose lasts (another hit refreshes it)
    POISON_DPS      = 6,                -- health lost per second, per body part
    POISON_STEP     = 0.25,             -- s between damage ticks
    POISON_DRIP     = 0.35,             -- chance per step that a poisoned body drips a droplet
    TOUCH_SPEED     = 0.5,              -- poison touch: at least this relative speed (m/s)

    -- TOXIC SPRAY
    SPRAY_COOLDOWN  = 0.8,
    SPRAY_DROPS     = 14,               -- droplets per spray (x2 in monster form)
    SPRAY_SPEED     = 9.0,
    SPRAY_SPREAD    = 14,               -- degrees
    SPRAY_PUSH      = 1.5,              -- how hard a droplet pushes what it hits
    DROP_LIFE       = 1.3,
    DROP_GRAVITY    = 9.0,
    DROP_SIZE       = 0.16,
    HIT_RADIUS      = 0.35,

    -- TOXIC PUDDLE
    PUDDLE_COOLDOWN = 2.5,
    PUDDLE_LIFE     = 10.0,
    PUDDLE_WIDTH    = 2.4,
    PUDDLE_HEIGHT   = 0.7,              -- how high above the puddle it still hurts

    -- POISON CLOUD
    CLOUD_COOLDOWN  = 6.0,
    CLOUD_LIFE      = 7.0,
    CLOUD_RADIUS    = 2.6,
    CLOUD_PUFFS     = 14,

    -- MONSTER FORM
    FORM_TINT       = { 0.32, 0.72, 0.22 },  -- dark toxic green on the melon itself
    FORM_AURA       = 2.4,              -- poisons living things this close
    FORM_SIZE       = 2.0,              -- the monster shell is this many times bigger than each body part
    FORM_GROW_TIME  = 0.5,              -- s to grow into (and shrink out of) monster form
    FORM_STYLE      = "snake",          -- "snake" = your snake textures, "shell" = the slimy monster shell
    -- SNAKE: your head texture, then the torso texture repeated, then your tail texture.
    -- The body follows the path the melon moves along; when it stands still the snake rears up
    -- with its head where the melon's head is and the body lying on the ground behind it.
    SNAKE_SEGMENTS  = 12,               -- how many torso pieces (the save holds up to 12)
    SNAKE_THICK     = 0.50,             -- body thickness (world units)
    SNAKE_HEAD      = 1.5,              -- head size relative to the body thickness
    SNAKE_TAIL      = 1.25,             -- tail size relative to the body thickness
    SNAKE_GAP       = 0.50,             -- spacing of torso pieces (1 = edge to edge, lower = overlapping)
    SNAKE_TAPER     = 0.65,             -- the last torso piece is this much thinner than the first
    SNAKE_WAVE      = 0.05,             -- slither ripple along the body (0 = still)
    SNAKE_HIT       = 0.55,             -- the whole body poisons living things this close
    SNAKE_HIDE_MELON = true,            -- hide the melon inside the snake
    -- SMOOTH MOTION: every piece keeps its own position and eases towards where it should be,
    -- so the ragdoll's jitter never shows (higher = follows tighter, lower = floatier)
    SNAKE_FOLLOW    = 14,               -- how quickly the head follows the melon
    SNAKE_SMOOTH    = 20,               -- how quickly each body piece settles into place
    SNAKE_GROUND_SMOOTH = 6,            -- how quickly the body's ground level follows the melon's feet
    SNAKE_STEP      = 0.05,             -- the trail is recorded every this many metres (even spacing)
    FORM_DRIP_EVERY = 0.12,             -- s between drips from the melon
    GLOW_COLOR      = { 0.25, 1.0, 0.15 },
    GLOW_BRIGHTNESS = 0.6,

    -- devices
    GLOW_INPUT      = "glow",
    SYNTH_INPUT     = "synth", SYNTH2_INPUT = "synth2", SYNTH3_INPUT = "synth3",
    BUTTONS         = { spray = "spray", cloud = "cloud", puddle = "puddle", form = "form", turn = "turn" },

    -- SOUND: { voice (1-3), start (s), note, wave, volume (0-100), length (s) }
    SOUND_ON        = true,
    SOUND_VOLUME    = 1.0,
    WAVE = { SINE = 0, SQUARE = 1, TRIANGLE = 2, NOISE = 3 },
    SND_SPRAY  = { {1, 0.00, "G6", "NOISE", 80, 0.18}, {1, 0.18, "D6", "NOISE", 50, 0.12}, {2, 0.00, "C5", "TRIANGLE", 35, 0.15} },
    SND_PUDDLE = { {1, 0.00, "C4", "NOISE", 60, 0.10}, {2, 0.05, "E4", "SINE", 60, 0.06}, {2, 0.16, "G4", "SINE", 55, 0.06},
                   {2, 0.27, "C5", "SINE", 50, 0.06}, {3, 0.38, "A4", "SINE", 45, 0.06} },
    SND_CLOUD  = { {1, 0.00, "C3", "NOISE", 70, 0.60}, {1, 0.60, "A2", "NOISE", 45, 0.70}, {3, 0.00, "D3", "TRIANGLE", 40, 0.80} },
    SND_FORM   = { {3, 0.00, "C3", "SQUARE", 55, 0.20}, {3, 0.20, "E3", "SQUARE", 55, 0.20}, {3, 0.40, "G3", "SQUARE", 60, 0.40},
                   {1, 0.00, "C3", "NOISE", 60, 0.70}, {2, 0.40, "G4", "TRIANGLE", 45, 0.40} },
    SND_UNFORM = { {3, 0.00, "G3", "SQUARE", 45, 0.20}, {3, 0.20, "C3", "SQUARE", 40, 0.30} },
    SND_HIT    = { {2, 0.00, "A5", "SINE", 35, 0.05} },

    -- sprite carriers in the save (sorting orders)
    ORD_DROP = 26000, N_DROP = 60,
    ORD_PUDDLE = 26800, N_PUDDLE = 3,
    ORD_PUFF = 26900, N_PUFF = 16,
    ORD_BUBBLE = 27100, N_BUBBLE = 12,
    ORD_SLAB = 27300, N_SLAB = 13,      -- monster shell: one slimy piece per body part
    ORD_MHEAD = 27500, N_MHEAD = 1,     -- monster shell: the head
    ORD_SHEAD = 27600, N_SHEAD = 1,     -- snake head (your texture)
    ORD_SBODY = 27700, N_SBODY = 12,    -- snake torso pieces (your texture)
    ORD_STAIL = 27900, N_STAIL = 1,     -- snake tail (your texture)
    TEX_PX = { drop = {10, 14}, puddle = {40, 10}, puff = {28, 28}, bubble = {9, 9}, slab = {12, 26}, mhead = {26, 26},
               shead = {65, 54}, sbody = {68, 31}, stail = {105, 42} },
    SCAN_PER_TICK   = 300,

    DEBUG = false, EXPOSE_STATE = false,
}

---------------------------------------------------------------------
-- 1. SAFE HELPERS
---------------------------------------------------------------------
local unpack = table.unpack or unpack
local abs, sqrt, min, max, floor = math.abs, math.sqrt, math.min, math.max, math.floor
local cos, sin, pi = math.cos, math.sin, math.pi
local rnd = math.random
local log = print or function() end
local lastErrT = -10

local function dbg(...) if CONFIG.DEBUG then log("[Toxic]", ...) end end
local function reportError(where, err, t)
    if (t or 0) - lastErrT >= 1 then
        lastErrT = t or 0
        log("[Toxic][error] " .. tostring(where) .. ": " .. tostring(err))
    end
end
local function truthy(v)
    if v == nil or v == false then return false end
    if type(v) == "number" then return v ~= 0 end
    return true
end
local function clamp(v, a, b) if v < a then return a elseif v > b then return b end return v end
local function seqLen(t)
    if type(t) ~= "table" then return 0 end
    if type(__lua_seq_len) == "function" then return __lua_seq_len(t) end
    local n = 0
    while t[n + 1] ~= nil do n = n + 1 end
    return n
end
local function toEntity(v)
    local t = type(v)
    if t == "number" then
        if v == 0 or v ~= v then return nil end
        return Entity(v)
    elseif t == "table" and not v._nil and v._id ~= nil then
        return v
    end
    return nil
end
local function idOf(v)
    if type(v) == "number" then return v end
    if type(v) == "table" and v._id ~= nil and not v._nil then return v._id end
    return nil
end
local function call(e, method, ...)
    if e == nil then return nil end
    local f = e[method]
    if f == nil then return nil end
    local r = { pcall(f, e, ...) }
    if not r[1] then return nil end
    return unpack(r, 2)
end
local function isValid(e) return e ~= nil and truthy(call(e, "isValid")) end
local function getPos(e)
    if e == nil then return nil end
    local ok, x, y = pcall(e.getPosition, e)
    if ok and type(x) == "number" and type(y) == "number" then return x, y end
    return nil
end
local function getVel(e)
    local ok, x, y = pcall(e.getVelocity, e)
    if ok and type(x) == "number" and type(y) == "number" then return x, y end
    return 0, 0
end
local function rootIdOf(id)
    local r = idOf(call(Entity(id), "getRoot"))
    if r == nil or r == 0 or r == -1 then return id end
    return r
end
local function nameOf(e)
    return string.lower(tostring(call(e, "getName") or "") .. " "
        .. tostring(call(e, "getLocalizedName") or ""))
end
local function containsAny(s, list)
    for i = 1, #list do
        if string.find(s, list[i], 1, true) then return true end
    end
    return false
end
local function now()
    if env and env.time then
        local ok, t = pcall(env.time)
        if ok and type(t) == "number" then return t end
    end
    return nil
end


local TEXEL = 1 / 51.1      -- world units per texture pixel at scale 1

local atan2 = math.atan2 or function(y, x) return math.atan(y, x) end

---------------------------------------------------------------------
-- 2. STATE
---------------------------------------------------------------------
local S = {
    t = 0, dt = 0.033, key = nil, frame = 0,
    melon = nil,            -- { rootId, parts, set, core, head, cols }
    spawnReq = false, spawnTries = 0, spawnAt = -99, spawnPending = 0,
    own = {},               -- our own ids: never poisoned, never treated as carriers twice
    pool = { drop = {}, puddle = {}, puff = {}, bubble = {}, slab = {}, mhead = {}, shead = {}, sbody = {}, stail = {} },
    snake = nil, snakePath = {}, snakePts = {}, melonHidden = false,
    shell = {}, shellK = 0, shellGone = true,
    allCar = {}, nCar = 0,
    scan = { list = nil, i = 0, passes = 0, done = false },
    -- living things in the world
    life = { list = nil, i = 0, next = 0, cls = {}, roots = {} },   -- roots[rid] = { parts, seen, partsT }
    poisoned = {},          -- rid -> { parts, cols, untilT, nextT }
    drops = {}, puddles = {}, clouds = {}, bubbles = {},
    cd = { spray = 0, puddle = 0, cloud = 0 },
    form = false, nextDrip = 0, face = 1, turnHold = 0,
    buttons = {}, status = "loading",
}
if CONFIG.EXPOSE_STATE then __toxic_state = S end

local function ord(e)
    local _, o = call(e, "getSortingLayer")
    if type(o) == "number" then return floor(o + 0.5) end
    return nil
end

---------------------------------------------------------------------
-- 3. SPRITE CARRIERS (hidden one-part objects in the save, found by their sorting order)
---------------------------------------------------------------------
local KINDS = {
    { k = "drop",   o = CONFIG.ORD_DROP,   n = CONFIG.N_DROP },
    { k = "puddle", o = CONFIG.ORD_PUDDLE, n = CONFIG.N_PUDDLE },
    { k = "puff",   o = CONFIG.ORD_PUFF,   n = CONFIG.N_PUFF },
    { k = "bubble", o = CONFIG.ORD_BUBBLE, n = CONFIG.N_BUBBLE },
    { k = "slab",   o = CONFIG.ORD_SLAB,   n = CONFIG.N_SLAB },
    { k = "mhead",  o = CONFIG.ORD_MHEAD,  n = CONFIG.N_MHEAD },
    { k = "shead",  o = CONFIG.ORD_SHEAD,  n = CONFIG.N_SHEAD },
    { k = "sbody",  o = CONFIG.ORD_SBODY,  n = CONFIG.N_SBODY },
    { k = "stail",  o = CONFIG.ORD_STAIL,  n = CONFIG.N_STAIL },
}
local TOTAL_CAR = CONFIG.N_DROP + CONFIG.N_PUDDLE + CONFIG.N_PUFF + CONFIG.N_BUBBLE + CONFIG.N_SLAB + CONFIG.N_MHEAD
    + CONFIG.N_SHEAD + CONFIG.N_SBODY + CONFIG.N_STAIL

local function kindOf(o)
    for i = 1, #KINDS do
        local K = KINDS[i]
        if o >= K.o and o < K.o + K.n * 10 and (o - K.o) % 10 == 0 then return K.k end
    end
    return nil
end
local function claims()
    if type(shared) ~= "table" then return {} end
    if type(shared.toxic_claims) ~= "table" then shared.toxic_claims = {} end
    return shared.toxic_claims
end
local function sprHide(c)
    if c.vis ~= false then c.vis = false; pcall(c.e.setVisible, c.e, 0) end
end
local function sprDraw(c, x, y, a, w, h, alpha, flipY)
    local px = CONFIG.TEX_PX[c.kind]
    local sx, sy = w / (px[1] * TEXEL), h / (px[2] * TEXEL)
    if flipY then sy = -sy end
    if c.sx == nil or abs(sx - c.sx) > abs(c.sx) * 0.03 + 0.002 or abs(sy - c.sy) > abs(c.sy) * 0.03 + 0.002 then
        c.sx, c.sy = sx, sy; pcall(c.e.setScale, c.e, sx, sy)
    end
    pcall(c.e.setPosition, c.e, x, y)
    pcall(c.e.setAngle, c.e, a or 0)
    if alpha and (c.al == nil or abs(alpha - c.al) > 0.04) then c.al = alpha; pcall(c.e.setColor, c.e, 1, 1, 1, alpha) end
    if c.vis ~= true then c.vis = true; pcall(c.e.setVisible, c.e, 1) end
end
local function take(kind)
    local p = S.pool[kind]
    local c = p[#p]
    if c then p[#p] = nil end
    if c and not isValid(c.e) then return take(kind) end
    return c
end
local function give(c)
    if not c then return end
    sprHide(c)
    local p = S.pool[c.kind]; p[#p + 1] = c
end
local function tryCarrier(v)
    local e = toEntity(v)
    if not e or S.own[e._id] then return end
    local o = ord(e)
    local kind = o and kindOf(o)
    if not kind then return end
    local cl = claims()
    local c0 = cl[e._id]
    if type(c0) == "table" and c0.key ~= S.key and S.t - (c0.t or -99) < 5 then return end
    cl[e._id] = { key = S.key, t = S.t }
    local c = { e = e, kind = kind }
    S.own[e._id] = true
    S.allCar[#S.allCar + 1] = c
    S.nCar = S.nCar + 1
    pcall(e.setDraggable, e, 0)
    pcall(e.freeze, e, 1); pcall(e.setCollisionEnabled, e, 0); pcall(e.setGravityScale, e, 0)
    pcall(e.setVisible, e, 0); c.vis = false
    local p = S.pool[kind]; p[#p + 1] = c
end
local function scanStep()
    local sc = S.scan
    if sc.done then return end
    if not sc.list then
        local ok, l = false, nil
        if entity and entity.findAll then ok, l = pcall(entity.findAll) end
        if (not ok or type(l) ~= "table") and entity and entity.all_id then ok, l = pcall(entity.all_id) end
        if not ok or type(l) ~= "table" then sc.done = true; log("[Toxic] the world list is not available: no effects"); return end
        sc.list, sc.i, sc.passes = l, 0, sc.passes + 1
    end
    local n = 0
    while n < CONFIG.SCAN_PER_TICK and S.nCar < TOTAL_CAR do
        local v = sc.list[sc.i + 1]
        if v == nil then break end
        sc.i = sc.i + 1; n = n + 1
        pcall(tryCarrier, v)
    end
    if S.nCar >= TOTAL_CAR or sc.list[sc.i + 1] == nil then
        sc.list = nil
        if S.nCar >= TOTAL_CAR or sc.passes >= 2 then
            sc.done = true
            log("[Toxic] poison sprites ready: " .. S.nCar .. "/" .. TOTAL_CAR .. " (droplets " .. #S.pool.drop
                .. ", puddles " .. #S.pool.puddle .. ", gas " .. #S.pool.puff .. ", bubbles " .. #S.pool.bubble .. ")")
        end
    end
end
local nextClaim = 0
local function refreshClaims()
    if S.t < nextClaim then return end
    nextClaim = S.t + 2
    local cl = claims()
    for i = 1, #S.allCar do cl[S.allCar[i].e._id] = { key = S.key, t = S.t } end
end

---------------------------------------------------------------------
-- 4. SOUND AND LIGHT (hidden devices, driven with mechanic.*)
---------------------------------------------------------------------
local function devId(name)
    if type(inputs) ~= "table" or type(inputs.entity) ~= "table" then return nil end
    return idOf(inputs.entity[name])
end
local function mset(id, key, v) if id and mechanic and mechanic.setValue then pcall(mechanic.setValue, id, key, v) end end
local function mact(id, on) if id and mechanic and mechanic.setActivation then pcall(mechanic.setActivation, id, on and 1 or 0) end end

local VOICE_INPUTS = { CONFIG.SYNTH_INPUT, CONFIG.SYNTH2_INPUT, CONFIG.SYNTH3_INPUT }
S.voices = {}
for v = 1, 3 do S.voices[v] = { q = {}, offAt = 0, on = false } end
local function playSound(list)
    if not CONFIG.SOUND_ON or type(list) ~= "table" then return end
    for k = 1, #list do
        local n = list[k]
        local V = S.voices[n[1]]
        if V then
            V.q[#V.q + 1] = { t = S.t + n[2], note = n[3], wave = CONFIG.WAVE[n[4]] or 0,
                              vol = clamp(n[5] * CONFIG.SOUND_VOLUME, 0, 100), len = n[6] }
        end
    end
    for v = 1, 3 do table.sort(S.voices[v].q, function(a, b) return a.t < b.t end) end
end
local function updateSound()
    for v = 1, 3 do
        local V = S.voices[v]
        local id = devId(VOICE_INPUTS[v])
        if V.on and S.t >= V.offAt then V.on = false; mact(id, false) end
        local e = V.q[1]
        if e and S.t >= e.t then
            table.remove(V.q, 1)
            if V.on then
                V.on = false; mact(id, false); e.t = S.t + 0.001; table.insert(V.q, 1, e)
            elseif id then
                mset(id, "wave type", e.wave); mset(id, "volume", e.vol)
                mset(id, "pitch", 1); mset(id, "music note", e.note)
                mact(id, true)
                V.on, V.offAt = true, S.t + e.len
            end
        end
    end
end
local glowReady, glowOn = false, false
local function updateGlow()
    local id = devId(CONFIG.GLOW_INPUT)
    if not id then return end
    if not glowReady then
        glowReady = true
        local e = Entity(id)
        pcall(e.freeze, e, 1); pcall(e.setCollisionEnabled, e, 0); pcall(e.setGravityScale, e, 0); pcall(e.setDraggable, e, 0)
        local g, b = CONFIG.GLOW_COLOR, CONFIG.GLOW_BRIGHTNESS
        mset(id, "color", { x = g[1] * b, y = g[2] * b, z = g[3] * b, w = 1 })
    end
    local want = S.form and S.melon ~= nil
    if want then
        local x, y = getPos(S.melon.core)
        if x then local e = Entity(id); pcall(e.setPosition, e, x, y + 0.4) end
    end
    if want ~= glowOn then glowOn = want; mact(id, want) end
end

---------------------------------------------------------------------
-- 5. LIVING THINGS (found slowly in the background, never the toxic melon itself)
---------------------------------------------------------------------
local function collectParts(e, cap)
    local rootId = rootIdOf(e._id)
    local parts, set = {}, {}
    local function add(id)
        if id and id ~= 0 and id ~= -1 and not set[id] then set[id] = true; parts[#parts + 1] = Entity(id) end
    end
    add(rootId); add(e._id)
    local qi = 1
    while qi <= #parts and #parts < (cap or 48) do
        local ch = call(parts[qi], "getChildren")
        for i = 1, min(seqLen(ch), 32) do add(idOf(ch[i])) end
        qi = qi + 1
    end
    return rootId, parts, set
end
local function isLivingName(names)
    if containsAny(names, CONFIG.NOT_LIVING_KEYWORDS) and not string.find(names, "living", 1, true) then return false end
    return containsAny(names, CONFIG.LIVING_KEYWORDS)
end
local function isOwnRoot(rid)
    return S.own[rid] or (S.melon and S.melon.rootId == rid)
end
local function lifeStep()
    local L = S.life
    if not L.list then
        if S.t < L.next then return end
        L.next = S.t + 1.0
        local ok, l = false, nil
        if entity and entity.findAll then ok, l = pcall(entity.findAll) end
        if (not ok or type(l) ~= "table") and entity and entity.all_id then ok, l = pcall(entity.all_id) end
        if not ok or type(l) ~= "table" then return end
        L.list, L.i = l, 0
    end
    local n = 0
    while n < CONFIG.LIVING_SCAN_PER_TICK do
        local v = L.list[L.i + 1]
        if v == nil then L.list = nil; break end
        L.i = L.i + 1; n = n + 1
        local id = idOf(v)
        if id and not S.own[id] then
            local rid = rootIdOf(id)
            if not isOwnRoot(rid) then
                local c = L.cls[rid]
                if c == nil then
                    c = isLivingName(nameOf(Entity(rid)) .. " " .. nameOf(Entity(id)))
                    L.cls[rid] = c
                end
                if c then
                    local R = L.roots[rid]
                    if not R then R = {}; L.roots[rid] = R end
                    R.seen = S.t
                end
            end
        end
    end
    -- forget things not seen for a while or gone
    for rid, R in pairs(L.roots) do
        if S.t - (R.seen or 0) > 4 or not isValid(Entity(rid)) then L.roots[rid] = nil end
    end
end
local function rootParts(rid)
    local R = S.life.roots[rid]
    if R and R.parts and S.t - (R.partsT or -9) < 2 then return R.parts end
    local _, parts = collectParts(Entity(rid), CONFIG.MAX_TARGET_PARTS)
    if R then R.parts, R.partsT = parts, S.t end
    return parts
end

---------------------------------------------------------------------
-- 6. POISON (tint green, damage over time, drips)
---------------------------------------------------------------------
local spawnDrop -- forward
local function poison(rid, strength)
    if isOwnRoot(rid) then return end
    local P = S.poisoned[rid]
    local dur = CONFIG.POISON_TIME * (strength or 1)
    if P then P.untilT = max(P.untilT, S.t + dur); return end
    local parts = rootParts(rid)
    local cols = {}
    local g = CONFIG.POISON_TINT
    for i = 1, #parts do
        local r, gg, b = call(parts[i], "getColor")
        cols[i] = (type(r) == "number") and { r, gg, b } or { 1, 1, 1 }
        pcall(parts[i].setColor, parts[i], cols[i][1] * g[1], cols[i][2] * g[2], cols[i][3] * g[3], 1)
    end
    S.poisoned[rid] = { parts = parts, cols = cols, untilT = S.t + dur, nextT = S.t + CONFIG.POISON_STEP }
    playSound(CONFIG.SND_HIT)
    dbg("poisoned " .. tostring(rid))
end
local healthWarned = false
local function updatePoison()
    for rid, P in pairs(S.poisoned) do
        if not isValid(Entity(rid)) then
            S.poisoned[rid] = nil
        elseif S.t >= P.untilT then
            for i = 1, #P.parts do
                local c = P.cols[i]
                if isValid(P.parts[i]) then pcall(P.parts[i].setColor, P.parts[i], c[1], c[2], c[3], 1) end
            end
            S.poisoned[rid] = nil
        elseif S.t >= P.nextT then
            P.nextT = S.t + CONFIG.POISON_STEP
            local dmg = CONFIG.POISON_DPS * CONFIG.POISON_STEP
            for i = 1, #P.parts do
                local p = P.parts[i]
                local ok, h = pcall(p.getHealth, p)
                if ok and type(h) == "number" then
                    pcall(p.setHealth, p, max(0, h - dmg))
                elseif not healthWarned then
                    healthWarned = true; log("[Toxic] this game version does not report health: poison only tints")
                end
            end
            if math.random() < CONFIG.POISON_DRIP and #P.parts > 0 then
                local x, y = getPos(P.parts[math.random(1, #P.parts)])
                if x then spawnDrop(x, y - 0.1, (math.random() - 0.5) * 0.6, -0.5, false) end
            end
        end
    end
end
-- every living thing with a part inside a test(x, y) area gets poisoned
local function poisonArea(test, strength)
    for rid in pairs(S.life.roots) do
        local parts = rootParts(rid)
        for i = 1, #parts do
            local x, y = getPos(parts[i])
            if x and test(x, y) then poison(rid, strength); break end
        end
    end
end

---------------------------------------------------------------------
-- 7. THE MELON (spawn, parts, facing, poison touch)
---------------------------------------------------------------------
local function bindMelon(e)
    if not e then return end
    local rootId, parts, set = collectParts(e)
    local core, bm, head = parts[1], -1, nil
    for i = 1, #parts do
        local m = call(parts[i], "getMass")
        if type(m) == "number" and m > bm then core, bm = parts[i], m end
        S.own[parts[i]._id] = true
        if string.find(nameOf(parts[i]), "head", 1, true) then head = parts[i] end
    end
    S.own[rootId] = true
    local cols = {}
    for i = 1, #parts do
        local r, g, b = call(parts[i], "getColor")
        cols[i] = (type(r) == "number") and { r, g, b } or { 1, 1, 1 }
    end
    S.melon = { rootId = rootId, parts = parts, set = set, core = core, head = head or core, cols = cols }
    -- POISON TOUCH: every part of the melon poisons living things it bumps into
    for i = 1, #parts do
        local p = parts[i]
        pcall(p.subscribeCollisionEnter, p, function(other)
            local ok, err = pcall(function()
                local oid = idOf(other)
                if not oid or S.own[oid] then return end
                local rid = rootIdOf(oid)
                if isOwnRoot(rid) then return end
                local c = S.life.cls[rid]
                if c == nil then c = isLivingName(nameOf(Entity(rid)) .. " " .. nameOf(Entity(oid))); S.life.cls[rid] = c end
                if not c then return end
                local ax, ay = getVel(p); local bx, by = getVel(Entity(oid))
                if sqrt((ax - bx) ^ 2 + (ay - by) ^ 2) < CONFIG.TOUCH_SPEED and not S.form then return end
                poison(rid, S.form and 1.5 or 1)
            end)
            if not ok then reportError("touch", err, S.t) end
        end)
    end
    log("[Toxic] toxic melon ready: " .. #parts .. " parts")
end
local function melonPos()
    if not S.melon then return nil end
    return getPos(S.melon.core)
end
local function melonFeetY()
    local lo
    for i = 1, #S.melon.parts do
        local _, y = getPos(S.melon.parts[i])
        if y and (not lo or y < lo) then lo = y end
    end
    return lo
end
local function setFormTint(on)
    local m = S.melon
    if not m then return end
    local f = CONFIG.FORM_TINT
    for i = 1, #m.parts do
        local c = m.cols[i]
        if isValid(m.parts[i]) then
            if on then pcall(m.parts[i].setColor, m.parts[i], c[1] * f[1], c[2] * f[2], c[3] * f[3], 1)
            else pcall(m.parts[i].setColor, m.parts[i], c[1], c[2], c[3], 1) end
        end
    end
end

function OnSpawned(requestId, entities, reason)
    local ok, err = pcall(function()
        local n = (type(entities) == "table") and seqLen(entities) or 0
        local first = n > 0 and toEntity(entities[1])
        if S.spawnPending <= 0 or not first then
            if S.spawnPending > 0 and n == 0 then log("[Toxic] could not spawn the melon: " .. tostring(reason)) end
            return
        end
        S.spawnPending = S.spawnPending - 1
        if S.melon then
            local id = idOf(first)
            local r = id and Entity(rootIdOf(id)) or first
            pcall(r.delete, r)
            log("[Toxic] removed an extra melon from a late spawn")
            return
        end
        bindMelon(first)
    end)
    if not ok then reportError("OnSpawned", err, S.t) end
end
local function ensureMelon()
    if S.melon and isValid(S.melon.core) then return true end
    if S.melon then log("[Toxic] the toxic melon is gone"); S.melon = nil; S.form = false; shellFree(); snakeFree(); S.shellK = 0; S.melonHidden = false end
    local wired = type(inputs) == "table" and type(inputs.entity) == "table" and toEntity(inputs.entity[CONFIG.MELON_INPUT])
    if wired and isValid(wired) then bindMelon(wired); return true end
    if spawn and spawn.create and S.spawnTries < CONFIG.SPAWN_TRIES and S.t - S.spawnAt >= CONFIG.SPAWN_RETRY then
        S.spawnTries = S.spawnTries + 1; S.spawnAt = S.t
        if S.spawnTries > 1 then log("[Toxic] the melon has not appeared yet, spawning it again (try " .. S.spawnTries .. ")") end
        local x, y = 0, 0
        if camera and camera.getPosition then
            local ok, cx, cy = pcall(camera.getPosition)
            if ok and type(cx) == "number" then x, y = cx, cy end
        end
        local ok = pcall(spawn.create, CONFIG.MELON_ALIAS, x + CONFIG.SPAWN_OFFSET[1], y + CONFIG.SPAWN_OFFSET[2])
        if ok then S.spawnPending = S.spawnPending + 1 else log("[Toxic] spawn.create failed") end
    end
    return false
end
local function updateFacing()
    local vx = getVel(S.melon.core)
    if S.t >= S.turnHold and abs(vx) > 0.8 then S.face = vx > 0 and 1 or -1 end
end

---------------------------------------------------------------------
-- 7b. MONSTER SHELL: a big slimy body drawn over the melon, FORM_SIZE times each part, following it
---------------------------------------------------------------------
local function partSize(p)
    local ok, w, h = pcall(p.getBaseSize, p)
    if ok and type(w) == "number" and type(h) == "number" and w > 0.02 and h > 0.02 and w < 4 and h < 4 then
        local sx, sy = call(p, "getScale")
        sx = type(sx) == "number" and abs(sx) or 1; sy = type(sy) == "number" and abs(sy) or sx
        return w * sx, h * sy
    end
    local ok2, _, _, W, H = pcall(p.getBounds, p)
    if ok2 and type(W) == "number" and type(H) == "number" and W > 0 and H > 0 then return W, H end
    return 0.3, 0.3
end
local function shellBuild()
    if #S.shell > 0 or not S.melon then return end
    for i = 1, #S.melon.parts do
        local p = S.melon.parts[i]
        local isHead = (p == S.melon.head)
        local c = take(isHead and "mhead" or "slab") or take("slab")
        if c then
            local w, h = partSize(p)
            if isHead then local m = max(w, h); w, h = m, m end
            S.shell[#S.shell + 1] = { c = c, p = p, w = w, h = h }
        end
    end
    if #S.shell == 0 then log("[Toxic] no monster shell sprites in the save: monster form only changes colour") end
end
local function shellFree()
    for i = 1, #S.shell do give(S.shell[i].c) end
    S.shell = {}
end
local function updateShell()
    -- grow towards 1 in monster form, shrink towards 0 out of it
    local target = S.form and 1 or 0
    local step = S.dt / max(0.05, CONFIG.FORM_GROW_TIME)
    if S.shellK < target then S.shellK = min(target, S.shellK + step) elseif S.shellK > target then S.shellK = max(target, S.shellK - step) end
    if S.shellK <= 0 then if #S.shell > 0 then shellFree() end; return end
    shellBuild()
    local k = S.shellK
    local ease = k * k * (3 - 2 * k)
    local F = 1 + (CONFIG.FORM_SIZE - 1) * ease
    for i = 1, #S.shell do
        local sh = S.shell[i]
        if isValid(sh.p) then
            local x, y = getPos(sh.p)
            if x then
                local a = call(sh.p, "getAngle"); a = type(a) == "number" and a or 0
                local L, O = call(sh.p, "getSortingLayer")
                if O ~= nil and sh.c.cO ~= O then sh.c.cO = O; pcall(sh.c.e.setSortingLayer, sh.c.e, L, O + 2) end
                -- a slow ooze: each piece breathes a little out of step with the others
                local b = 1 + 0.05 * sin(S.t * 3 + i)
                sprDraw(sh.c, x, y, a, sh.w * F * b, sh.h * F * b, min(1, ease * 1.5))
            end
        else
            sprHide(sh.c)
        end
    end
end

---------------------------------------------------------------------
-- 7c. SNAKE FORM: head, repeated torso, tail; the body follows the melon's path
---------------------------------------------------------------------
local function setMelonVisible(on)
    if not S.melon or S.melonHidden == (not on) then return end
    S.melonHidden = not on
    for i = 1, #S.melon.parts do pcall(S.melon.parts[i].setVisible, S.melon.parts[i], on and 1 or 0) end
end
local function lerpAngle(a, b, k)
    local d = (b - a + 180) % 360 - 180
    return a + d * k
end
local function snakeFree()
    S.sm, S.snakeSt = nil, {}
    if S.snake then
        give(S.snake.head); give(S.snake.tail)
        for i = 1, #S.snake.body do give(S.snake.body[i]) end
    end
    S.snake, S.snakePath, S.snakePts = nil, {}, {}
end
local function snakeBuild()
    if S.snake then return true end
    local sn = { head = take("shead"), tail = take("stail"), body = {} }
    for i = 1, min(CONFIG.SNAKE_SEGMENTS, CONFIG.N_SBODY) do
        local c = take("sbody")
        if c then sn.body[#sn.body + 1] = c end
    end
    if not sn.head or #sn.body == 0 then
        if sn.head then give(sn.head) end
        if sn.tail then give(sn.tail) end
        for i = 1, #sn.body do give(sn.body[i]) end
        if not S.snakeWarned then S.snakeWarned = true; log("[Toxic] no snake sprites in the save: monster form only changes colour") end
        return false
    end
    S.snake = sn
    return true
end
-- a point and direction at distance d along a polyline (pts[1] is the front)
local function along(pts, d)
    local acc = 0
    for i = 1, #pts - 1 do
        local a, b = pts[i], pts[i + 1]
        local L = sqrt((b[1] - a[1]) ^ 2 + (b[2] - a[2]) ^ 2)
        if L > 1e-6 and acc + L >= d then
            local f = (d - acc) / L
            return a[1] + (b[1] - a[1]) * f, a[2] + (b[2] - a[2]) * f, (a[1] - b[1]) / L, (a[2] - b[2]) / L
        end
        acc = acc + L
    end
    local n = #pts
    local a, b = pts[n - 1] or pts[n], pts[n]
    local dx, dy = a[1] - b[1], a[2] - b[2]
    local L = sqrt(dx * dx + dy * dy)
    if L < 1e-6 then dx, dy, L = S.face, 0, 1 end
    dx, dy = dx / L, dy / L
    return b[1] - dx * (d - acc), b[2] - dy * (d - acc), dx, dy
end
local function updateSnake()
    local target = S.form and 1 or 0
    local step = S.dt / max(0.05, CONFIG.FORM_GROW_TIME)
    if S.shellK < target then S.shellK = min(target, S.shellK + step) elseif S.shellK > target then S.shellK = max(target, S.shellK - step) end
    if S.shellK <= 0 then
        if S.snake then snakeFree() end
        setMelonVisible(true)
        return
    end
    if not snakeBuild() then return end
    if CONFIG.SNAKE_HIDE_MELON then setMelonVisible(S.shellK < 0.5) end
    local m = S.melon
    local hx, hy = getPos(m.head)
    local cx = getPos(m.core)
    local gy = melonFeetY()
    if not hx or not cx or not gy then return end
    -- smooth the ragdoll's shaky positions (frame-rate independent easing)
    local sm = S.sm
    if not sm then sm = { hx = hx, hy = hy, cx = cx, gy = gy, spd = 0, dist = 0 }; S.sm = sm; S.snakeSt = {} end
    local function ease(rate) return 1 - math.exp(-S.dt * rate) end
    local fH, fG = ease(CONFIG.SNAKE_FOLLOW), ease(CONFIG.SNAKE_GROUND_SMOOTH)
    local ocx = sm.cx
    sm.hx, sm.hy = sm.hx + (hx - sm.hx) * fH, sm.hy + (hy - sm.hy) * fH
    sm.cx = sm.cx + (cx - sm.cx) * fH
    sm.gy = sm.gy + (gy - sm.gy) * fG
    local moved = abs(sm.cx - ocx)
    sm.dist = sm.dist + moved
    sm.spd = sm.spd + (moved / max(S.dt, 1e-3) - sm.spd) * ease(5)      -- averaged speed
    hx, hy, cx, gy = sm.hx, sm.hy, sm.cx, sm.gy
    local k = S.shellK
    local eased = k * k * (3 - 2 * k)
    local T = CONFIG.SNAKE_THICK * (0.3 + 0.7 * eased)
    gy = gy + T * 0.45
    -- the path along the ground, newest first
    local path = S.snakePath
    local g = path[1]
    if not g then
        table.insert(path, 1, { cx, gy })
    else
        -- add points every SNAKE_STEP metres, so the trail is evenly spaced and the body bends smoothly
        local dx, dy = cx - g[1], gy - g[2]
        local L = sqrt(dx * dx + dy * dy)
        local st = CONFIG.SNAKE_STEP
        if L >= st then
            local n = min(20, floor(L / st))
            for j = 1, n do table.insert(path, 1, { g[1] + dx * (j * st / L), g[2] + dy * (j * st / L) }) end
        end
    end
    local pxB = CONFIG.TEX_PX.sbody
    local segL = T * pxB[1] / pxB[2] * CONFIG.SNAKE_GAP
    local need = (#S.snake.body + 3) * segL + 2
    local acc = 0
    for i = 2, #path do
        acc = acc + sqrt((path[i][1] - path[i - 1][1]) ^ 2 + (path[i][2] - path[i - 1][2]) ^ 2)
        if acc > need then for j = #path, i + 1, -1 do path[j] = nil end; break end
    end
    -- head, a neck bending down to the ground, then the path
    local pts = { { hx, hy }, { cx - S.face * T * 0.6, (hy + gy) * 0.5 } }
    for i = 1, #path do pts[#pts + 1] = path[i] end
    if #pts == 2 then pts[3] = { cx - S.face * T, gy } end
    -- past the end of its trail the body always lies flat on the ground, away from the head
    local last, prev = path[#path], path[#path - 1]
    local dir = -S.face
    if last and prev and abs(last[1] - prev[1]) > 1e-4 then dir = (last[1] > prev[1]) and 1 or -1 end
    local tip = pts[#pts]
    pts[#pts + 1] = { tip[1] + dir * need, gy }
    local alpha = min(1, eased * 1.6)
    -- slithering: a ripple that travels down the body as the snake moves, calmer when it is still
    local amp = CONFIG.SNAKE_WAVE * eased * (0.35 + 0.65 * min(1, sm.spd / 2))
    local function slither(i) return amp * sin(sm.dist * 6 + S.t * 2.5 - i * 0.8) end
    local fS = ease(CONFIG.SNAKE_SMOOTH)
    local function settle(key, x, y, a)
        local st = S.snakeSt[key]
        if not st then st = { x = x, y = y, a = a }; S.snakeSt[key] = st
        else
            st.x, st.y = st.x + (x - st.x) * fS, st.y + (y - st.y) * fS
            st.a = lerpAngle(st.a, a, fS)
        end
        return st.x, st.y, st.a
    end
    local function drawAt(c, d, w, h, wave, key)
        local x, y, dx, dy = along(pts, d)
        y = y + wave
        local a = math.deg(atan2(dy, dx))
        x, y, a = settle(key, x, y, a)
        local up = math.cos(math.rad(a))
        sprDraw(c, x, y, a, w, h, alpha, up < 0)
        return x, y
    end
    local sp = {}
    -- head
    local pxH, pxT = CONFIG.TEX_PX.shead, CONFIG.TEX_PX.stail
    local Hh = T * CONFIG.SNAKE_HEAD
    local Hw = Hh * pxH[1] / pxH[2]
    local hx2, hy2, hdx, hdy = along(pts, 0)
    local sx, sy, sa = settle("head", hx2 + hdx * Hw * 0.15, hy2 + hdy * Hw * 0.15, math.deg(atan2(hdy, hdx)))
    sprDraw(S.snake.head, sx, sy, sa, Hw, Hh, alpha, math.cos(math.rad(sa)) < 0)
    sp[#sp + 1] = { hx2, hy2 }
    -- torso pieces, thinning towards the tail
    local d = Hw * 0.25                 -- the first torso piece tucks under the head
    local n = #S.snake.body
    for i = 1, n do
        local f = 1 - (1 - CONFIG.SNAKE_TAPER) * (i - 1) / max(1, n - 1)
        local h = T * f
        local w = h * pxB[1] / pxB[2]
        d = d + w * CONFIG.SNAKE_GAP * 0.5
        local wave = slither(i)
        local x, y = drawAt(S.snake.body[i], d, w, h, wave, i)
        sp[#sp + 1] = { x, y }
        d = d + w * CONFIG.SNAKE_GAP * 0.5
    end
    -- tail
    if S.snake.tail then
        local h = T * CONFIG.SNAKE_TAPER * CONFIG.SNAKE_TAIL
        local w = h * pxT[1] / pxT[2]
        local x, y = drawAt(S.snake.tail, d + w * 0.3, w, h, slither(n + 1), "tail")
        sp[#sp + 1] = { x, y }
    end
    S.snakePts = sp
end

---------------------------------------------------------------------
-- 8. DROPLETS (spray, drips): moved by the chip, they poison what they touch
---------------------------------------------------------------------
spawnDrop = function(x, y, vx, vy, hurts)
    local c = take("drop")
    if not c then return false end
    S.drops[#S.drops + 1] = { c = c, x = x, y = y, vx = vx, vy = vy, t0 = S.t, hurts = hurts,
                              size = CONFIG.DROP_SIZE * (0.75 + math.random() * 0.5) }
    return true
end
local function updateDrops(dt)
    if #S.drops == 0 then return end
    -- the living parts to test against, gathered once per tick
    local targets = {}
    for rid in pairs(S.life.roots) do
        local parts = rootParts(rid)
        for i = 1, #parts do
            local x, y = getPos(parts[i])
            if x then targets[#targets + 1] = { rid, x, y, parts[i] } end
        end
    end
    local keep, R2 = {}, CONFIG.HIT_RADIUS * CONFIG.HIT_RADIUS
    for i = 1, #S.drops do
        local d = S.drops[i]
        d.vy = d.vy - CONFIG.DROP_GRAVITY * dt
        d.x, d.y = d.x + d.vx * dt, d.y + d.vy * dt
        local dead = S.t - d.t0 > CONFIG.DROP_LIFE
        if not dead and d.hurts then
            for j = 1, #targets do
                local T = targets[j]
                if (T[2] - d.x) ^ 2 + (T[3] - d.y) ^ 2 < R2 then
                    poison(T[1], S.form and 1.5 or 1)
                    local p = T[4]
                    local ax, ay = getVel(p)
                    pcall(p.setVelocity, p, ax + d.vx * 0.1 * CONFIG.SPRAY_PUSH, ay + d.vy * 0.05 * CONFIG.SPRAY_PUSH)
                    dead = true; break
                end
            end
        end
        if dead then
            give(d.c)
        else
            local a = math.deg(atan2(d.vx, -d.vy))
            local px = CONFIG.TEX_PX.drop
            sprDraw(d.c, d.x, d.y, a, d.size * px[1] / px[2], d.size, 1)
            keep[#keep + 1] = d
        end
    end
    S.drops = keep
end

---------------------------------------------------------------------
-- 9. ABILITIES
---------------------------------------------------------------------
local function doSpray()
    if S.t < S.cd.spray then return false end
    S.cd.spray = S.t + CONFIG.SPRAY_COOLDOWN
    local hx, hy = getPos(S.melon.head)
    if not hx then return false end
    local n = CONFIG.SPRAY_DROPS * (S.form and 2 or 1)
    for k = 1, n do
        local a = math.rad((math.random() - 0.5) * 2 * CONFIG.SPRAY_SPREAD + 6)
        local sp = CONFIG.SPRAY_SPEED * (0.8 + math.random() * 0.4)
        -- staggered a little so it reads as a stream
        local lag = (k / n) * 0.25
        spawnDrop(hx + S.face * (0.25 + lag), hy - 0.05, S.face * cos(a) * sp, sin(a) * sp, true)
    end
    playSound(CONFIG.SND_SPRAY)
    return true
end
local function doPuddle()
    if S.t < S.cd.puddle then return false end
    local c = take("puddle")
    if not c then
        -- reuse the oldest puddle
        local old = table.remove(S.puddles, 1)
        if not old then return false end
        c = old.c
    end
    S.cd.puddle = S.t + CONFIG.PUDDLE_COOLDOWN
    local x = melonPos()
    local y = melonFeetY()
    if not x or not y then give(c); return false end
    S.puddles[#S.puddles + 1] = { c = c, x = x + S.face * 0.6, y = y - 0.12, t0 = S.t, nextB = S.t }
    playSound(CONFIG.SND_PUDDLE)
    return true
end
local function doCloud()
    if S.t < S.cd.cloud then return false end
    local x, y = melonPos()
    if not x then return false end
    S.cd.cloud = S.t + CONFIG.CLOUD_COOLDOWN
    local cl = { x = x + S.face * 1.2, y = y + 0.4, t0 = S.t, puffs = {} }
    for k = 1, CONFIG.CLOUD_PUFFS do
        local c = take("puff")
        if not c then break end
        cl.puffs[#cl.puffs + 1] = { c = c, a = math.random() * 2 * pi, r = math.random() * CONFIG.CLOUD_RADIUS * 0.75,
                                   s = 0.9 + math.random() * 0.9, w = (math.random() - 0.5) * 0.8, ph = math.random() * 6 }
    end
    S.clouds[#S.clouds + 1] = cl
    playSound(CONFIG.SND_CLOUD)
    return true
end
local function toggleForm()
    S.form = not S.form
    if CONFIG.FORM_STYLE ~= "snake" then setFormTint(S.form) end
    playSound(S.form and CONFIG.SND_FORM or CONFIG.SND_UNFORM)
    log("[Toxic] monster form " .. (S.form and "ON" or "OFF"))
end

local function updatePuddles()
    local keep = {}
    for i = 1, #S.puddles do
        local P = S.puddles[i]
        local age = S.t - P.t0
        if age > CONFIG.PUDDLE_LIFE then
            give(P.c)
        else
            local grow = min(1, age / 0.35)
            local fade = age > CONFIG.PUDDLE_LIFE - 1 and (CONFIG.PUDDLE_LIFE - age) or 1
            local W = CONFIG.PUDDLE_WIDTH * grow
            local px = CONFIG.TEX_PX.puddle
            sprDraw(P.c, P.x, P.y, 0, W, W * px[2] / px[1], 0.9 * fade)
            poisonArea(function(x, y) return abs(x - P.x) < W * 0.5 and y > P.y - 0.3 and y < P.y + CONFIG.PUDDLE_HEIGHT end, 0.6)
            if S.t >= P.nextB then
                P.nextB = S.t + 0.25 + math.random() * 0.3
                local b = take("bubble")
                if b then S.bubbles[#S.bubbles + 1] = { c = b, x = P.x + (math.random() - 0.5) * W * 0.8, y = P.y, t0 = S.t, s = 0.08 + math.random() * 0.08 } end
            end
            keep[#keep + 1] = P
        end
    end
    S.puddles = keep
    local kb = {}
    for i = 1, #S.bubbles do
        local B = S.bubbles[i]
        local age = S.t - B.t0
        if age > 0.7 then give(B.c)
        else
            sprDraw(B.c, B.x + sin(age * 9) * 0.03, B.y + age * 0.45, 0, B.s * (1 + age), B.s * (1 + age), 1 - age / 0.7)
            kb[#kb + 1] = B
        end
    end
    S.bubbles = kb
end
local function updateClouds()
    local keep = {}
    for i = 1, #S.clouds do
        local C = S.clouds[i]
        local age = S.t - C.t0
        if age > CONFIG.CLOUD_LIFE then
            for k = 1, #C.puffs do give(C.puffs[k].c) end
        else
            local grow = min(1, age / 0.8)
            local fade = age > CONFIG.CLOUD_LIFE - 1.5 and (CONFIG.CLOUD_LIFE - age) / 1.5 or 1
            C.y = C.y + 0.08 * S.dt * CONFIG.HEAVY_EVERY
            for k = 1, #C.puffs do
                local p = C.puffs[k]
                p.a = p.a + p.w * S.dt * CONFIG.HEAVY_EVERY
                local r = p.r * grow
                local sz = p.s * (0.6 + 0.4 * grow) * (1 + 0.08 * sin(S.t * 2 + p.ph))
                sprDraw(p.c, C.x + cos(p.a) * r, C.y + sin(p.a) * r * 0.6, p.a * 20, sz, sz, 0.75 * fade)
            end
            local R = CONFIG.CLOUD_RADIUS * grow
            poisonArea(function(x, y) return (x - C.x) ^ 2 + ((y - C.y) / 0.8) ^ 2 < R * R end, 0.8)
            keep[#keep + 1] = C
        end
    end
    S.clouds = keep
end
local function updateForm()
    if not S.form then return end
    local x, y = melonPos()
    if not x then return end
    local A = CONFIG.FORM_AURA
    local sp = S.snakePts
    if CONFIG.FORM_STYLE == "snake" and #sp > 0 then
        local R2 = CONFIG.SNAKE_HIT * CONFIG.SNAKE_HIT
        poisonArea(function(px, py)
            if (px - x) ^ 2 + (py - y) ^ 2 < A * A then return true end
            for i = 1, #sp do if (px - sp[i][1]) ^ 2 + (py - sp[i][2]) ^ 2 < R2 then return true end end
            return false
        end, 1)
    else
        poisonArea(function(px, py) return (px - x) ^ 2 + (py - y) ^ 2 < A * A end, 1)
    end
    if S.t >= S.nextDrip then
        S.nextDrip = S.t + CONFIG.FORM_DRIP_EVERY
        local p = S.melon.parts[math.random(1, #S.melon.parts)]
        local dx, dy = getPos(p)
        if CONFIG.FORM_STYLE == "snake" and #S.snakePts > 0 then
            local q = S.snakePts[math.random(1, #S.snakePts)]; dx, dy = q[1], q[2] - CONFIG.SNAKE_THICK * 0.3
        end
        local r = 0.15 * CONFIG.FORM_SIZE
        if dx then spawnDrop(dx + (math.random() - 0.5) * r * 2, dy - r, (math.random() - 0.5) * 0.4, -0.3, true) end
    end
end

---------------------------------------------------------------------
-- 10. BUTTONS (UI Controller; true only on the tick a button goes down)
---------------------------------------------------------------------
local function pressed(name)
    local t = type(inputs) == "table" and inputs.num
    local v = type(t) == "table" and t[name]
    local down = type(v) == "number" and v > 0.5
    local was = S.buttons[name] == true
    S.buttons[name] = down
    return down and not was
end
local function readButtons()
    local B = CONFIG.BUTTONS
    local sp, pu, cl, fo, tu = pressed(B.spray), pressed(B.puddle), pressed(B.cloud), pressed(B.form), pressed(B.turn)
    if not S.melon then return end
    if tu then S.face = -S.face; S.turnHold = S.t + 1.5 end
    if fo then toggleForm() end
    if sp and not doSpray() then S.status = "spray cooling down" end
    if pu and not doPuddle() then S.status = "puddle cooling down" end
    if cl and not doCloud() then S.status = "cloud cooling down" end
end

---------------------------------------------------------------------
-- 11. MAIN LOOP
---------------------------------------------------------------------
local function tick()
    local t = now()
    local prev = S.t
    if t then S.t = t else S.t = S.t + 0.033 end
    S.dt = clamp(S.t - prev, 0.001, 0.1)
    if not S.key then S.key = tostring(math.random(1, 1e9)) .. "@" .. tostring(S.t) end
    S.frame = S.frame + 1
    local heavy = (S.frame % max(1, CONFIG.HEAVY_EVERY)) == 0
    if heavy then scanStep(); refreshClaims(); lifeStep() end
    local have = ensureMelon()
    readButtons()
    if have then
        updateFacing()
        if CONFIG.FORM_STYLE == "snake" then updateSnake() else updateShell() end
        updateDrops(S.dt)
        if heavy then
            updatePuddles()
            updateClouds()
            updateForm()
            updatePoison()
        end
    end
    updateGlow()
    updateSound()
    if type(outputs) == "table" then
        pcall(function()
            local n = 0; for _ in pairs(S.poisoned) do n = n + 1 end
            S.status = (S.form and "MONSTER FORM" or "normal") .. " | facing " .. (S.face > 0 and "right" or "left")
                .. " | poisoned " .. n
            outputs.string.status = S.status
            outputs.num.poisoned = n
        end)
    end
end

function OnInit() log("[Toxic] Toxic Melon chip loaded") end
function OnTick()
    local ok, err = pcall(tick)
    if not ok then reportError("OnTick", err, S.t) end
end
function OnDestroy()
    for rid, P in pairs(S.poisoned) do
        for i = 1, #P.parts do local c = P.cols[i]; pcall(P.parts[i].setColor, P.parts[i], c[1], c[2], c[3], 1) end
    end
    if S.melon then pcall(function() local r = Entity(S.melon.rootId); r:delete() end) end
    for i = 1, #S.allCar do pcall(sprHide, S.allCar[i]) end
    local cl = claims()
    for i = 1, #S.allCar do cl[S.allCar[i].e._id] = nil end
    for v = 1, 3 do mact(devId(VOICE_INPUTS[v]), false) end
    mact(devId(CONFIG.GLOW_INPUT), false)
end
