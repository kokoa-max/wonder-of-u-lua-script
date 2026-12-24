--[[
  MIDAS  (Melon Sandbox Lua Chip)  v2
  ------------------------------------
  A melon with golden hands. Every LIVING creature its hands touch turns into a
  solid gold statue, frozen forever, and can be shattered into gold chunks.

  How it looks real (textures inside this save, all original art):
    * The save carries 122 one-part "sprite carriers": hidden human parts whose
      texture is a gold PNG packed in the save (gold hands, gold skin, sparkles,
      gold chunks). Each carrier has its own sorting order, read back with
      getSortingLayer(), so the chip knows which is which.
    * Gold hands: two gold-glove sprites drawn over the melon's hands.
    * Statue: every part of the victim is frozen, hidden, and covered by a gold
      skin sprite of exactly its size and angle. The gold spreads outward from
      the hand that touched it.
    * Sparkles burst from the touch and glitter falls from the hands.
    * Shatter: a hard hit breaks a part off into falling gold chunks
      (a very hard hit breaks the whole statue).
    * Hidden devices in the save (no wire labels): an Edison Lamp glowing gold
      at the hands, a second one flashing where gold appears, and a Synthesizer
      for the chime and the crack, all driven from Lua with mechanic.*.

  Flags are passed as 1/0 (the game's own saves do this).
]]

---------------------------------------------------------------------
-- 0. CONFIGURATION
---------------------------------------------------------------------
local CONFIG = {
    -- body
    MELON_INPUT     = "melon",          -- inputs.entity.<this>: use this creature instead
    MELON_ALIAS     = "living_melon",
    SPAWN_OFFSET    = { 0.0, 1.5 },
    HEAVY_EVERY     = 3,                -- gold pieces, shards and lights update every 3rd tick (arms: every tick)
    SPAWN_RETRY     = 2.5,              -- s to wait for the melon before asking the game again
    SPAWN_TRIES     = 5,
    HAND_NAMES      = { "HandF", "HandB" },
    HAND_FALLBACK   = { "LowerArmF", "LowerArmB" },
    -- your gold arm texture replaces BOTH arms (upper arm, forearm and hand)
    -- (a melon's hand is the end of its lower arm; a separate hand part is used only if there is one)
    ARM_PARTS       = { F = { "ArmF", "LowerArmF", "HandF" }, B = { "ArmB", "LowerArmB", "HandB" } },
    ARM_THICKNESS   = 0.75,             -- arm texture thickness relative to the melon's arm
    ARM_ORDER_UP    = 3,                -- arm texture is drawn this many layers above the real arm
    ARM_RETRY       = 10,               -- s to keep looking for the arms if the body is not ready yet
    ARM_LENGTH      = 1.00,             -- arm texture length relative to the melon's arm

    -- who turns to gold
    LIVING_KEYWORDS = { "human", "living", "melon", "pumpkin", "corn", "apple", "cactus",
                        "tomato", "dragon", "robot", "coral", "zombie", "android", "golem",
                        "head", "body", "arm", "leg", "foot", "hand" },
    NOT_LIVING_KEYWORDS = { "juice", "flag", "seed", "staff", "flask", "syringe", "clothes",
                            "cooler", "lamp", "nature_", "light_melon", "watermelon" },
    MAX_STATUE_PARTS = 40,
    SPREAD_SPEED    = 5.0,              -- m/s the gold spreads from the touch
    SKIN_SIZE       = 1.06,             -- (old gold-skin mode only)
    -- WHAT TURNS TO GOLD
    GOLD_EVERYTHING = true,             -- true: anything the hands touch; false: only living things
    NEVER_GOLD      = { "lua", "chip", "ground", "terrain", "map_", "wall_map" },
    -- HOW GOLD LOOKS: the object's own sprite is recoloured, so its exact shape and pixels stay.
    -- Values above 1 push the colour brighter where the game allows it.
    -- the brightest yellow a recolour can give: full red and green, almost no blue
    -- REAL GOLD colours, sampled from gold-bar photos (shadow / mid / highlight / specular):
    GOLD_TINT       = { 1.0, 0.70, 0.16 },   -- the mid gold of a bar
    GOLD_TINT_DIM   = { 0.66, 0.40, 0.05 },  -- the deep gold in the shadow between shine bands
    GOLD_TINT_HI    = { 1.0, 0.92, 0.55 },   -- the pale specular flash of polished gold
    NO_OUTLINE      = true,                  -- remove the dark outline from gold things (cleaner, brighter)
    -- GLOWING GOLD BLOCKS: the save holds one hidden glowing white plastic block; the chip copies it and lays a
    -- glowing gold block (no outline) on every part that turns gold. Glow ignores the object's own colours,
    -- so the gold is bright on anything. If the copies run out, the see-through gold sprites below are used.
    GLOW_TEMPLATE_INPUT = "glowblock",
    GLOW_BLOCKS     = 0,                -- 0 = no blocks: gold is only the object's own recolour
    GLOW_PER_TICK   = 6,                -- copies asked for per tick while preparing
    GLOW_COLOR      = { 1.0, 0.80, 0.12 },
    GLOW_COLOR_HI   = { 1.0, 0.95, 0.55 },  -- colour at the top of the shine wave
    GLOW_ALPHA      = 0.92,             -- 1 = solid glowing gold, lower lets the object's detail show through
    GLOW_SIZE       = 1.0,              -- block size relative to the part
    -- plus a see-through bright gold layer on each part, so the gold is bright even on green or blue things
    OVERLAY_ON      = false,
    OVERLAY_ALPHA   = 0.72,             -- 0 = invisible, 1 = solid gold (hides the object's own detail)
    OVERLAY_SIZE    = 1.0,              -- overlay size relative to the part
    SHINE_AMOUNT    = 0,                -- how strongly a shine wave sweeps over gold things (0 = off)
    SHINE_SPEED     = 0.8,              -- shine waves per second
    SHINE_EVERY     = 0.1,              -- s between shine updates
    SHINE_MAX_PARTS = 60,               -- parts recoloured per shine update (spread over updates)
    GLINT_EVERY     = 1.2,              -- s between sparkle glints on gold things (0 = off)
    -- GOLD FLECKS: your gold shard texture sits on gold things, follows them and twinkles
    FLECK_EVERY     = 0.03,             -- s between new batches of flecks (0 = off)
    FLECK_BURST     = 2,                -- flecks added per batch
    FLECK_LIFE      = 0,                -- 0 = gold pieces stay put for good; otherwise s before one is replaced
    FLECK_TWINKLE   = 0,                -- how much the pieces pulse in size (0 = perfectly still)
    FLECK_SIZE      = { 0.30, 0.50 },   -- world units (height of one gold piece)
    FLECK_TILE      = true,             -- pieces fill a grid and fit into each other (false = scattered)
    FLECK_FIT       = 1.7,              -- tiled pieces: size relative to their cell (above 1 = edges overlap a bit)
    FLECK_TILT      = 8,                -- tiled pieces: random tilt in degrees (0 = perfectly lined up)
    FLECK_SPACING   = 0.24,             -- grid spacing on each part: smaller = more pieces, denser cover
    FLECK_PER_STATUE = 16,              -- gold pieces per gold statue (16 x 8 statues = 128 of the 132 in the save)
    FLECK_PER_PART  = 8,                -- at most this many flecks on one part at once
    FALLBACK_TINT   = { 1.0, 0.85, 0.15 },  -- if the gold sprites run out
    TINT_BARE_HANDS = false,            -- tint the hands if the arm texture can't be drawn

    -- shattering
    SHATTER_SPEED   = 6.0,              -- m/s of the hitting object
    SHATTER_IMPULSE = 8.0,              -- speed * mass needed
    WHOLE_MULT      = 2.2,              -- this much harder: the whole statue breaks
    SHATTER_GRACE   = 0.5,              -- s after turning gold before it can break
    CHUNKS_PER_PART = 4,
    CHUNK_SPEED     = 5.0,
    CHUNK_SIZE      = { 0.12, 0.26 },   -- world units
    CHUNK_LIFE      = 6.0,              -- s before a chunk is recycled
    SHARD_SIZE      = 1.6,              -- size of the shard pieces (x CHUNK_SIZE, by height)
    SHARD_TWINKLE   = 0.25,             -- how much the shards' glow flickers (0 = steady)

    -- sparkles
    BURST_SPARKS    = 9,
    SPARK_SPEED     = 3.0,
    SPARK_LIFE      = 0.6,
    SPARK_SIZE      = 0.35,
    GLITTER_EVERY   = 0.35,             -- s between glitter specks per hand (0 = off)

    -- lights and sound (devices wired in the save)
    GLOW_INPUT      = "glow", FLASH_INPUT = "flash", SYNTH_INPUT = "synth",
    GLOW_ON         = false,            -- a gold light following the hand (lit the whole room, so off)
    STATUE_LIGHT    = true,             -- the gold light shines on the newest gold statue: light adds
                                        -- brightness, so even green things look truly gold under it
    FLASH_TIME      = 0.25,
    LAMP_COLOR      = { 1.0, 0.72, 0.22 },   -- warm gold light (also set in the save)
    STATUE_LAMPS    = { "glow", "lit1", "lit2", "lit3" },   -- one yellow light on each of the 4 newest statues
    LAMP_BRIGHTNESS = 0.45,             -- how bright the gold lights are (1 = full)
    LAMP_PULSE      = 0,                -- the statue lights gently breathe (0 = steady)
    -- GOLD SOUNDS: three hidden Synthesizers play together like a little chime set.
    -- each note: { voice (1-3), start (s), note, wave, volume (0-100), length (s) }
    SYNTH2_INPUT    = "synth2", SYNTH3_INPUT = "synth3",
    SOUND_ON        = true,
    SOUND_VOLUME    = 1.0,              -- master volume multiplier
    WAVE = { SINE = 0, SQUARE = 1, TRIANGLE = 2, NOISE = 3 },   -- Synthesizer "wave type" numbers
    -- SLASH: the game cannot play an audio file, so this rebuilds the shape of your slash sound with the
    -- synthesizers: a bright hissing swish (~1.7-2 kHz), a sweep falling to ~500 Hz, and a fading tail.
    SLASH_ON = true,                    -- false = use the older chime / crack / crash sounds below
    SND_SLASH = {
        -- voice 1: the hiss of the blade, falling in pitch like the recording
        {1, 0.00, "B6", "NOISE", 70, 0.10}, {1, 0.10, "C7", "NOISE", 95, 0.12}, {1, 0.22, "B6", "NOISE", 90, 0.12},
        {1, 0.34, "G6", "NOISE", 80, 0.12}, {1, 0.46, "E6", "NOISE", 80, 0.12}, {1, 0.58, "D6", "NOISE", 85, 0.14},
        {1, 0.72, "C6", "NOISE", 85, 0.14}, {1, 0.86, "A5", "NOISE", 80, 0.14}, {1, 1.00, "E5", "NOISE", 70, 0.16},
        {1, 1.16, "D5", "NOISE", 60, 0.16}, {1, 1.32, "C5", "NOISE", 45, 0.16}, {1, 1.48, "B4", "NOISE", 25, 0.14},
        -- voice 2: the metallic "shing" sliding down under the hiss
        {2, 0.02, "A6", "TRIANGLE", 55, 0.16}, {2, 0.18, "F6", "TRIANGLE", 50, 0.16}, {2, 0.34, "D6", "TRIANGLE", 50, 0.16},
        {2, 0.50, "A5", "TRIANGLE", 45, 0.18}, {2, 0.68, "F5", "TRIANGLE", 40, 0.18}, {2, 0.86, "D5", "TRIANGLE", 35, 0.20},
        {2, 1.06, "B4", "TRIANGLE", 25, 0.24},
        -- voice 3: a sharp edge at the start and a low body as it lands
        {3, 0.00, "E7", "SQUARE", 30, 0.05}, {3, 0.84, "B3", "TRIANGLE", 55, 0.55},
    },
    -- a shorter cut of the slash for a single limb breaking off
    SND_SLASH_SHORT = {
        {1, 0.00, "C7", "NOISE", 90, 0.10}, {1, 0.10, "G6", "NOISE", 80, 0.10}, {1, 0.20, "D6", "NOISE", 70, 0.12},
        {1, 0.32, "A5", "NOISE", 50, 0.12}, {2, 0.02, "A6", "TRIANGLE", 45, 0.14}, {2, 0.16, "D6", "TRIANGLE", 35, 0.16},
        {3, 0.30, "B3", "TRIANGLE", 40, 0.30},
    },
    -- the touch: a bright rising sparkle, a ringing bell underneath and a metallic "ting"
    SND_GOLD = {
        {3, 0.00, "C8", "SQUARE", 30, 0.04}, {3, 0.10, "G7", "SQUARE", 22, 0.04},
        {2, 0.00, "C5", "TRIANGLE", 70, 0.45}, {2, 0.50, "G5", "TRIANGLE", 45, 0.30}, {2, 0.85, "C6", "TRIANGLE", 25, 0.35},
        {1, 0.02, "C6", "SINE", 70, 0.05}, {1, 0.09, "E6", "SINE", 70, 0.05}, {1, 0.16, "G6", "SINE", 70, 0.05},
        {1, 0.23, "C7", "SINE", 70, 0.05}, {1, 0.30, "E7", "SINE", 65, 0.05}, {1, 0.37, "G7", "SINE", 60, 0.05},
        {1, 0.44, "C8", "SINE", 55, 0.12}, {3, 0.60, "E8", "SINE", 25, 0.05}, {3, 0.75, "G8", "SINE", 18, 0.05},
    },
    -- a tiny "tink" each time another body part turns gold
    SND_TINK        = { "E7", "G7", "A7", "C8", "D8" },
    TINK_VOLUME     = 35,
    -- a limb breaking off: a crack and a gold ring
    SND_LIMB = {
        {1, 0.00, "C4", "NOISE", 85, 0.08},
        {2, 0.03, "A6", "TRIANGLE", 60, 0.20}, {3, 0.10, "E7", "SINE", 40, 0.10},
    },
    -- the whole statue shattering: a crash and gold coins pouring down
    SND_SHATTER = {
        {1, 0.00, "C3", "NOISE", 100, 0.22}, {1, 0.30, "C4", "NOISE", 60, 0.08},
        {3, 0.00, "C4", "TRIANGLE", 80, 0.60},
        {2, 0.05, "C8", "SINE", 60, 0.04}, {2, 0.12, "A7", "SINE", 60, 0.04}, {2, 0.19, "G7", "SINE", 55, 0.04},
        {2, 0.26, "E7", "SINE", 55, 0.04}, {2, 0.33, "D7", "SINE", 50, 0.04}, {2, 0.40, "C7", "SINE", 45, 0.04},
        {2, 0.47, "A6", "SINE", 40, 0.04}, {2, 0.54, "G6", "SINE", 35, 0.04}, {2, 0.61, "E6", "SINE", 30, 0.10},
    },

    -- carriers in the save (sorting orders)
    ORD_ARMU = 22000, N_ARMU = 2,      -- upper half of the arm texture (shoulder to elbow)
    ORD_ARML = 22050, N_ARML = 2,      -- lower half (elbow to hand)
    ORD_SKIN = 22100, N_SKIN = 0,       -- gold overlay sprites (off: set OVERLAY_ON and add them to the save)
    ORD_SKINH = 22500, N_SKINH = 0,
    ORD_SKINT = 22700, N_SKINT = 0,
    ORD_SPARK = 23000, N_SPARK = 12,
    ORD_FLECK = 24000, N_FLECK = 44,   -- x3 gold piece textures (orders 24000, 24200, 24400)
    ORD_CHUNK = 23500, N_CHUNK = 12,   -- x3 shard textures (orders 23500, 23700, 23900)
    TEX_PX = { armU = {12, 10}, armL = {14, 10}, skin = {8, 24}, skinH = {16, 16}, skinT = {12, 14}, spark = {17, 17}, fleck1 = {23, 36}, fleck2 = {24, 27}, fleck3 = {21, 22}, shard1 = {31, 32}, shard2 = {34, 37}, shard3 = {33, 46} },
    SCAN_PER_TICK   = 300,

    DEBUG = false, EXPOSE_STATE = false,
}
-- the slash replaces the gold sounds: gold appearing, a limb breaking and a statue shattering
if CONFIG.SLASH_ON then
    CONFIG.SND_GOLD, CONFIG.SND_LIMB, CONFIG.SND_SHATTER = CONFIG.SND_SLASH, CONFIG.SND_SLASH_SHORT, CONFIG.SND_SLASH
    CONFIG.TINK_VOLUME = 0
end

---------------------------------------------------------------------
-- 1. SAFE HELPERS
---------------------------------------------------------------------
local unpack = table.unpack or unpack
local abs, sqrt, min, max, floor = math.abs, math.sqrt, math.min, math.max, math.floor
local cos, sin, pi = math.cos, math.sin, math.pi
local rnd = math.random
local log = print or function() end
local lastErrT = -10

local function dbg(...) if CONFIG.DEBUG then log("[Midas Melon]", ...) end end
local function reportError(where, err, t)
    if (t or 0) - lastErrT >= 1 then
        lastErrT = t or 0
        log("[Midas Melon][error] " .. tostring(where) .. ": " .. tostring(err))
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

---------------------------------------------------------------------
-- 2. STATE
---------------------------------------------------------------------
local S = {
    t = 0, dt = 0.033, key = nil,
    melon = nil,            -- { rootId, parts, set, core }
    hands = {},             -- { {e, cb, w, h} }
    arms = {},              -- { {up, lo, hand, sprU, sprL} }
    spawnReq = false, spawnTried = false, spawnTries = 0, spawnAt = -99, spawnPending = 0,
    own = {},               -- ids we must never turn to gold
    pool = { armU = {}, armL = {}, skin = {}, skinH = {}, skinT = {}, spark = {}, fleck1 = {}, fleck2 = {}, fleck3 = {}, shard1 = {}, shard2 = {}, shard3 = {} },   -- free sprites
    allCar = {}, nCar = 0,  -- every claimed carrier
    scan = { list = nil, i = 0, passes = 0, done = false },
    statues = {},           -- rootId -> { parts = { {e, spr, w, h, at, cb} }, t }
    statuePart = {},        -- part id -> rootId
    sparks = {}, chunks = {}, flecks = {}, nextFleck = 0,
    breakQ = {},
    nextGlitter = 0, nextUpkeep = 0, nextClaim = 0,
    flashUntil = 0, flashOn = false,
    snd = { seq = nil, i = 0, untilT = 0, on = false },
}
if CONFIG.EXPOSE_STATE then __midas_state = S end

local function ord(e)
    local _, o = call(e, "getSortingLayer")
    if type(o) == "number" then return floor(o + 0.5) end
    return nil
end

---------------------------------------------------------------------
-- 3. SPRITE CARRIERS (find, claim, draw)
---------------------------------------------------------------------
local KINDS = {
    { k = "armU",  o = CONFIG.ORD_ARMU,  n = CONFIG.N_ARMU },
    { k = "armL",  o = CONFIG.ORD_ARML,  n = CONFIG.N_ARML },
    { k = "skin",  o = CONFIG.ORD_SKIN,  n = CONFIG.N_SKIN },
    { k = "skinH", o = CONFIG.ORD_SKINH, n = CONFIG.N_SKINH },
    { k = "skinT", o = CONFIG.ORD_SKINT, n = CONFIG.N_SKINT },
    { k = "spark", o = CONFIG.ORD_SPARK, n = CONFIG.N_SPARK },
    { k = "fleck1", o = CONFIG.ORD_FLECK,       n = CONFIG.N_FLECK },
    { k = "fleck2", o = CONFIG.ORD_FLECK + 200, n = CONFIG.N_FLECK },
    { k = "fleck3", o = CONFIG.ORD_FLECK + 400, n = CONFIG.N_FLECK },
    { k = "shard1", o = CONFIG.ORD_CHUNK,       n = CONFIG.N_CHUNK },
    { k = "shard2", o = CONFIG.ORD_CHUNK + 200, n = CONFIG.N_CHUNK },
    { k = "shard3", o = CONFIG.ORD_CHUNK + 400, n = CONFIG.N_CHUNK },
}
local TOTAL_CAR = CONFIG.N_ARMU + CONFIG.N_ARML + CONFIG.N_SKIN + CONFIG.N_SKINH + CONFIG.N_SKINT + CONFIG.N_SPARK + 3 * CONFIG.N_FLECK + 3 * CONFIG.N_CHUNK

local function kindOf(o)
    for i = 1, #KINDS do
        local K = KINDS[i]
        if o >= K.o and o < K.o + K.n * 10 and (o - K.o) % 10 == 0 then return K.k end
    end
    return nil
end

local function claims()
    if type(shared) ~= "table" then return {} end
    if type(shared.midas_claims) ~= "table" then shared.midas_claims = {} end
    return shared.midas_claims
end

local function sprHide(c)
    if c.vis ~= false then c.vis = false; pcall(c.e.setVisible, c.e, 0) end
end
local function sprPark(c)
    sprHide(c)
    if c.free_ ~= true then
        pcall(c.e.freeze, c.e, 1); pcall(c.e.setCollisionEnabled, c.e, 0); pcall(c.e.setGravityScale, c.e, 0)
    end
end
-- draw sprite c centred at x,y, angle a (deg), size w x h world units
local function sprDraw(c, x, y, a, w, h, flip, flipY)
    local px = CONFIG.TEX_PX[c.kind]
    local sx, sy = w / (px[1] * TEXEL), h / (px[2] * TEXEL)
    if flip then sx = -sx end
    if flipY then sy = -sy end
    if c.sx == nil or abs(sx - c.sx) > abs(c.sx) * 0.02 + 0.002 or abs(sy - c.sy) > abs(c.sy) * 0.02 + 0.002 then
        c.sx, c.sy = sx, sy; pcall(c.e.setScale, c.e, sx, sy)
    end
    pcall(c.e.setPosition, c.e, x, y)
    pcall(c.e.setAngle, c.e, a or 0)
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
    sprPark(c)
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
    local L0, O0 = call(e, "getSortingLayer")
    local c = { e = e, kind = kind, L0 = L0, O0 = O0 }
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
        if not ok or type(l) ~= "table" then sc.done = true; return end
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
            log("[Midas Melon] gold sprites ready: " .. S.nCar .. "/" .. TOTAL_CAR
                .. " (arms " .. (#S.pool.armU + #S.pool.armL) .. ", skin " .. (#S.pool.skin + #S.pool.skinH + #S.pool.skinT) .. ", sparkles "
                .. #S.pool.spark .. ", shards " .. (#S.pool.shard1 + #S.pool.shard2 + #S.pool.shard3) .. ")")
        end
    end
end

-- keep our claims fresh so other Midas chips leave our sprites alone
local function refreshClaims()
    if S.t < S.nextClaim then return end
    S.nextClaim = S.t + 2
    local cl = claims()
    for i = 1, #S.allCar do
        local c = S.allCar[i]
        cl[c.e._id] = { key = S.key, t = S.t }
    end
end

---------------------------------------------------------------------
-- 4. SIZE OF A PART (from its bounds and angle)
---------------------------------------------------------------------
local function partSize(p)
    if p.getBaseSize then
        local ok, w, h = pcall(p.getBaseSize, p)
        if ok and type(w) == "number" and type(h) == "number" and w > 0.02 and h > 0.02 and w < 4 and h < 4 then
            local sx, sy = call(p, "getScale")
            sx = type(sx) == "number" and abs(sx) or 1; sy = type(sy) == "number" and abs(sy) or sx
            return w * sx, h * sy
        end
    end
    local ok, _, _, W, H = pcall(p.getBounds, p)
    if not ok or type(W) ~= "number" or type(H) ~= "number" or W <= 0 or H <= 0 then return 0.3, 0.3 end
    local a = call(p, "getAngle")
    a = (type(a) == "number" and a or 0) * math.pi / 180
    local c, s = abs(math.cos(a)), abs(math.sin(a))
    local det = c * c - s * s
    local w, h
    if abs(det) > 0.3 then
        w = (W * c - H * s) / det
        h = (H * c - W * s) / det
    end
    if not w or w <= 0.03 or h <= 0.03 then w, h = min(W, H), min(W, H) end
    return w, h
end

-- height/width of a part from its name (used when the part is tilted near 45 degrees)
local function shapeRatio(name)
    name = string.lower(name or "")
    if string.find(name, "head", 1, true) then return 1.0 end
    if string.find(name, "foot", 1, true) or string.find(name, "hand", 1, true) then return 0.7 end
    if string.find(name, "body", 1, true) or string.find(name, "torso", 1, true) or string.find(name, "human", 1, true) then return 1.1 end
    return 3.0
end
local function baseSize(p)
    local ok, w, h = pcall(p.getBaseSize, p)
    if not ok or type(w) ~= "number" or type(h) ~= "number" then return nil end
    local sx, sy = call(p, "getScale")
    sx = type(sx) == "number" and abs(sx) or 1; sy = type(sy) == "number" and abs(sy) or sx
    w, h = abs(w) * sx, abs(h) * sy
    if w < 0.02 or h < 0.02 or w > 4 or h > 4 then return nil end
    return w, h
end
local function partSizeN(p, name)
    local bw, bh = baseSize(p)
    if bw then return bw, bh end
    local ok, _, _, W, H = pcall(p.getBounds, p)
    if not ok or type(W) ~= "number" or type(H) ~= "number" or W <= 0 or H <= 0 then return 0.3, 0.3 end
    local a = call(p, "getAngle")
    a = (type(a) == "number" and a or 0) * math.pi / 180
    local c, s = abs(math.cos(a)), abs(math.sin(a))
    if abs(c * c - s * s) > 0.5 then return partSize(p) end
    local r = shapeRatio(name)
    local w = W / (c + r * s)          -- W = w*c + h*s with h = r*w
    return w, r * w
end
local function skinKind(name)
    name = string.lower(name or "")
    if string.find(name, "head", 1, true) then return "skinH" end
    if string.find(name, "body", 1, true) or string.find(name, "torso", 1, true) or string.find(name, "human", 1, true) then return "skinT" end
    return "skin"
end

---------------------------------------------------------------------
-- 5. SOUND AND LIGHT (hidden devices, driven with mechanic.*)
---------------------------------------------------------------------
local function devId(name)
    if type(inputs) ~= "table" or type(inputs.entity) ~= "table" then return nil end
    return idOf(inputs.entity[name])
end
local function mset(id, key, v) if id and mechanic and mechanic.setValue then pcall(mechanic.setValue, id, key, v) end end
local function mact(id, on) if id and mechanic and mechanic.setActivation then pcall(mechanic.setActivation, id, on and 1 or 0) end end

-- three-voice sequencer: each voice is one hidden Synthesizer
local VOICE_INPUTS = { CONFIG.SYNTH_INPUT, CONFIG.SYNTH2_INPUT, CONFIG.SYNTH3_INPUT }
S.voices = { {}, {}, {} }      -- per voice: { q = {events}, offAt, on }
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
local function tink()
    local V = S.voices[3]
    if not CONFIG.SOUND_ON or CONFIG.TINK_VOLUME <= 0 or #V.q > 0 or V.on then return end
    V.q[1] = { t = S.t, note = CONFIG.SND_TINK[math.random(1, #CONFIG.SND_TINK)], wave = CONFIG.WAVE.SINE,
               vol = clamp(CONFIG.TINK_VOLUME * CONFIG.SOUND_VOLUME, 0, 100), len = 0.05 }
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
                -- a new note while one is held: drop the old one first, start this one next tick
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

-- lamps never collide, fall or break, and always shine gold
local lampReady = {}
local function lampSetup(id)
    if not id or lampReady[id] then return end
    lampReady[id] = true
    local e = Entity(id)
    pcall(e.freeze, e, 1); pcall(e.setCollisionEnabled, e, 0); pcall(e.setGravityScale, e, 0)
    pcall(e.setDraggable, e, 0)
    local g, b = CONFIG.LAMP_COLOR, CONFIG.LAMP_BRIGHTNESS
    if mechanic and mechanic.setValue then pcall(mechanic.setValue, id, "color", { x = g[1] * b, y = g[2] * b, z = g[3] * b, w = 1 }) end
end
local function flashAt(x, y)
    local id = devId(CONFIG.FLASH_INPUT)
    lampSetup(id)
    local e = id and Entity(id)
    if e then pcall(e.setPosition, e, x, y); mact(id, true) end
    S.flashUntil, S.flashOn = S.t + CONFIG.FLASH_TIME, true
end
local function updateLights()
    if S.flashOn and S.t >= S.flashUntil then
        S.flashOn = false; mact(devId(CONFIG.FLASH_INPUT), false)
    end
    local gid = devId(CONFIG.GLOW_INPUT)
    if CONFIG.STATUE_LIGHT and gid then
        -- the newest statues that still have parts, newest first
        S.litOrder = S.litOrder or {}
        local alive, seen = {}, {}
        for i = #S.litOrder, 1, -1 do
            local rid = S.litOrder[i]
            local st = S.statues[rid]
            if st and not seen[rid] then
                seen[rid] = true
                local sx, sy, n = 0, 0, 0
                for j = 1, #st.parts do
                    local q = st.parts[j]
                    if not q.gone then local x, y = getPos(q.e); if x then sx, sy, n = sx + x, sy + y, n + 1 end end
                end
                if n > 0 then alive[#alive + 1] = { sx / n, sy / n } end
            end
        end
        S.lampOn = S.lampOn or {}
        local pulse = CONFIG.LAMP_PULSE > 0 and (1 - CONFIG.LAMP_PULSE * (0.5 + 0.5 * math.sin(S.t * 2.2))) or 1
        local LC = CONFIG.LAMP_COLOR
        for i = 1, #CONFIG.STATUE_LAMPS do
            local id = devId(CONFIG.STATUE_LAMPS[i])
            if id then
                lampSetup(id)
                local pos = alive[i]
                if pos then
                    local g = Entity(id)
                    pcall(g.setPosition, g, pos[1], pos[2])
                    if not S.lampOn[i] then S.lampOn[i] = true; mact(id, true) end
                    if CONFIG.LAMP_PULSE > 0 and mechanic and mechanic.setValue and (S.t * 10) % 2 < 1 then
                        pcall(mechanic.setValue, id, "color", { x = LC[1] * pulse * CONFIG.LAMP_BRIGHTNESS, y = LC[2] * pulse * CONFIG.LAMP_BRIGHTNESS, z = LC[3] * CONFIG.LAMP_BRIGHTNESS, w = 1 })
                    end
                elseif S.lampOn[i] then
                    S.lampOn[i] = false; mact(id, false)
                end
            end
        end
        return
    end
    if not CONFIG.GLOW_ON then
        if gid and not S.glowOff then S.glowOff = true; mact(gid, false) end
        return
    end
    lampSetup(gid)
    local h = S.hands[1]
    if gid and h and isValid(h.e) then
        local x, y = getPos(h.e)
        local g = Entity(gid)
        if x then pcall(g.setPosition, g, x, y); mact(gid, true) end
    end
end

---------------------------------------------------------------------
-- 6. SPARKLES AND CHUNKS
---------------------------------------------------------------------
local function spark(x, y, vx, vy, life, size)
    local c = take("spark")
    if not c then return end
    S.sparks[#S.sparks + 1] = { c = c, x = x, y = y, vx = vx, vy = vy, t0 = S.t,
        life = life or CONFIG.SPARK_LIFE, size = size or CONFIG.SPARK_SIZE, rot = math.random() * 90 }
end
local function burst(x, y, n)
    for i = 1, n do
        local a = (i / n) * 2 * math.pi + math.random() * 0.4
        local sp = CONFIG.SPARK_SPEED * (0.5 + math.random() * 0.8)
        spark(x, y, math.cos(a) * sp, math.sin(a) * sp, CONFIG.SPARK_LIFE * (0.7 + math.random() * 0.6))
    end
end
local function updateSparks()
    local keep = {}
    for i = 1, #S.sparks do
        local s = S.sparks[i]
        local k = (S.t - s.t0) / s.life
        if k >= 1 or not isValid(s.c.e) then
            give(s.c)
        else
            s.x, s.y = s.x + s.vx * S.dt, s.y + s.vy * S.dt
            s.vx, s.vy = s.vx * 0.9, s.vy * 0.9 - 0.4 * S.dt
            local sz = s.size * (k < 0.2 and (0.4 + 3 * k) or (1 - (k - 0.2) / 0.8))
            sprDraw(s.c, s.x, s.y, s.rot + k * 180, max(sz, 0.02), max(sz, 0.02))
            keep[#keep + 1] = s
        end
    end
    S.sparks = keep
end

-- one of your three gold piece textures, at random (any free one if that kind is used up)
local function takeFleck()
    local first = math.random(3)
    for j = 0, 2 do
        local c = take("fleck" .. ((first + j - 1) % 3 + 1))
        if c then return c end
    end
end

local function chunk(x, y, vx, vy)
    -- one of your three gold shard textures, picked at random (any free one if that kind is used up)
    local kinds = { "shard1", "shard2", "shard3" }
    local first = math.random(3)
    local c
    for j = 0, 2 do
        c = take(kinds[(first + j - 1) % 3 + 1])
        if c then break end
    end
    if not c then return end
    pcall(c.e.setColor, c.e, 1, 1, 1, 1)
    local px = CONFIG.TEX_PX[c.kind]
    local sz = CONFIG.CHUNK_SIZE[1] + math.random() * (CONFIG.CHUNK_SIZE[2] - CONFIG.CHUNK_SIZE[1])
    sz = sz * CONFIG.SHARD_SIZE
    sprDraw(c, x, y, math.random() * 360, sz * px[1] / px[2], sz)
    c.glow0 = S.t + math.random() * 6
    -- a real falling physics piece
    c.free_ = true
    pcall(c.e.freeze, c.e, 0); pcall(c.e.setGravityScale, c.e, 1); pcall(c.e.setCollisionEnabled, c.e, 1)
    pcall(c.e.setVelocity, c.e, vx, vy); pcall(c.e.setAngularVelocity, c.e, (math.random() * 2 - 1) * 400)
    S.chunks[#S.chunks + 1] = { c = c, t0 = S.t }
end
local function updateChunks()
    local keep = {}
    for i = 1, #S.chunks do
        local ch = S.chunks[i]
        if S.t - ch.t0 >= CONFIG.CHUNK_LIFE or not isValid(ch.c.e) then
            ch.c.free_ = false
            give(ch.c)
        else
            if CONFIG.SHARD_TWINKLE > 0 then
                local k = 1 - CONFIG.SHARD_TWINKLE * (0.5 + 0.5 * math.sin((S.t - (ch.c.glow0 or 0)) * 9))
                local fade = math.min(1, (CONFIG.CHUNK_LIFE - (S.t - ch.t0)) / 0.8)
                pcall(ch.c.e.setColor, ch.c.e, 1, k * 0.15 + 0.85, k, fade)
            end
            keep[#keep + 1] = ch
        end
    end
    S.chunks = keep
end

---------------------------------------------------------------------
-- 7. THE MELON AND ITS HANDS
---------------------------------------------------------------------
local onHandTouch -- forward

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

local function bindMelon(e)
    if not S.rebinding then S.bindT = S.t end
    local rootId, parts, set = collectParts(e)
    local core, bm = parts[1], -1
    for i = 1, #parts do
        local m = call(parts[i], "getMass")
        if type(m) == "number" and m > bm then core, bm = parts[i], m end
        S.own[parts[i]._id] = true
    end
    S.melon = { rootId = rootId, parts = parts, set = set, core = core }
    local byName = {}
    for i = 1, #parts do byName[tostring(call(parts[i], "getName") or "")] = parts[i] end
    local hands = {}
    for _, n in ipairs(CONFIG.HAND_NAMES) do if byName[n] then hands[#hands + 1] = byName[n] end end
    if #hands == 0 then
        for _, n in ipairs(CONFIG.HAND_FALLBACK) do if byName[n] then hands[#hands + 1] = byName[n] end end
    end
    local guessedHands = #hands == 0
    if #hands == 0 then
        -- unknown body: the two parts farthest from the core
        local cx, cy = getPos(core)
        local cand = {}
        for i = 1, #parts do
            local x, y = getPos(parts[i])
            if x and cx and parts[i] ~= core then cand[#cand + 1] = { p = parts[i], d = (x - cx) ^ 2 + (y - cy) ^ 2 } end
        end
        table.sort(cand, function(a, b) return a.d > b.d end)
        for i = 1, min(2, #cand) do hands[#hands + 1] = cand[i].p end
        if #hands == 0 then hands[1] = core end
    end
    -- arm parts: exact names first, else any part whose name says arm/hand (side from its last letter)
    local fuzzy = {}
    for i = 1, #parts do
        local n = string.lower(tostring(call(parts[i], "getName") or ""))
        if (string.find(n, "arm", 1, true) or string.find(n, "hand", 1, true))
            and not string.find(n, "leg", 1, true) and not string.find(n, "foot", 1, true) then
            local side = string.sub(n, -1)
            if not string.find("fblr12", side, 1, true) then side = "x" end
            fuzzy[side] = fuzzy[side] or {}
            local kind = string.find(n, "hand", 1, true) and 3
                or ((string.find(n, "lower", 1, true) or string.find(n, "fore", 1, true)) and 2) or 1
            fuzzy[side][kind] = fuzzy[side][kind] or parts[i]
        end
    end
    S.arms = {}
    local sides = {}
    for side, list in pairs(CONFIG.ARM_PARTS) do sides[#sides + 1] = { byName[list[1]], byName[list[2]], byName[list[3]] } end
    local function full(t) return t and t[1] and (t[2] or t[3]) end
    if not (full(sides[1]) or full(sides[2])) then
        sides = {}
        for _, f in pairs(fuzzy) do sides[#sides + 1] = { f[1], f[2], f[3] } end
    end
    for _, list in ipairs(sides) do
        local up, lo, hd = list[1], list[2], list[3]
        -- in the game a melon's forearm is the part named HandF / HandB (ArmF -> HandF): use it as the lower arm
        if up and not lo and hd then lo, hd = hd, nil end
        if up and lo then
            local A = { up = up, lo = lo, hand = hd }
            A.uw, A.uh = partSizeN(up, "arm"); A.lw, A.lh = partSizeN(lo, "arm")
            if hd then local hw, hh = partSizeN(hd, "hand"); A.hh = max(hw, hh) end
            S.arms[#S.arms + 1] = A
        end
    end
    if #S.arms < 2 and (not S.rebinding or S.t + 0.5 >= (S.bindT or 0) + CONFIG.ARM_RETRY) then
        local all = {}
        for i = 1, #parts do all[#all + 1] = tostring(call(parts[i], "getName") or "?") end
        log("[Midas Melon] could not find both arms. Part names: " .. table.concat(all, ", "))
    end
    if guessedHands and #S.arms > 0 then
        hands = {}
        for i = 1, #S.arms do hands[#hands + 1] = S.arms[i].hand or S.arms[i].lo end
    end
    S.hands = {}
    local names = {}
    for i = 1, #hands do
        local h = hands[i]
        local w, hh = partSize(h)
        local ok, cb = pcall(h.subscribeCollisionEnter, h, function(other)
            local ok2, err = pcall(onHandTouch, other, h)
            if not ok2 then reportError("hand touch", err, S.t) end
        end)
        S.hands[i] = { e = h, cb = ok and cb or nil, w = w, h = hh, spr = nil }
        names[#names + 1] = tostring(call(h, "getName") or h._id)
    end
    if S.rebinding and #S.arms < 2 then return end
    log("[Midas Melon] golden melon ready: " .. #parts .. " parts, gold hands: " .. table.concat(names, ", ")
        .. ", gold arms: " .. #S.arms .. "/2")
end

local function copyOrder(c, part)
    local L, O = call(part, "getSortingLayer")
    if O ~= nil and (c.cL ~= L or c.cO ~= O) then
        c.cL, c.cO = L, O
        pcall(c.e.setSortingLayer, c.e, L, O + CONFIG.ARM_ORDER_UP)
    end
end

-- one arm piece: the texture laid along a real arm part (shoulder end up, hand end down)
local function drawPiece(c, part, len, thick)
    local x, y = getPos(part)
    if not x then return false end
    local a = call(part, "getAngle"); a = type(a) == "number" and a or 0
    local sx = call(part, "getScale")
    copyOrder(c, part)
    sprDraw(c, x, y, a - 90, len, thick, false, type(sx) == "number" and sx < 0)
    return true
end

local function drawArm(A)
    if not A.sprU then A.sprU = take("armU") end
    if not A.sprL then A.sprL = take("armL") end
    if not (A.sprU and A.sprL) then
        if not S.armNoSpr then S.armNoSpr = true; log("[Midas Melon] arm texture: no free arm sprite in the save (were they claimed by another Gold chip?)") end
        return false
    end
    local L, T = CONFIG.ARM_LENGTH, CONFIG.ARM_THICKNESS
    -- the lower texture holds the forearm AND the hand: stretch it over the hand part too, if there is one
    local lowLen = A.lh * L + (A.hand and A.hh or 0)
    local okU = drawPiece(A.sprU, A.up, A.uh * L, A.uw * T)
    local okL
    if A.hand then
        local bx, by = getPos(A.lo); local cx, cy = getPos(A.hand)
        local a = call(A.lo, "getAngle"); a = type(a) == "number" and a or 0
        if bx and cx then
            copyOrder(A.sprL, A.lo)
            local r = math.rad(a - 90)
            local mx, my = bx + math.cos(r) * A.hh * 0.5, by + math.sin(r) * A.hh * 0.5
            local sx = call(A.lo, "getScale")
            sprDraw(A.sprL, mx, my, a - 90, lowLen, A.lw * T, false, type(sx) == "number" and sx < 0)
            okL = true
        end
    else
        okL = drawPiece(A.sprL, A.lo, lowLen, A.lw * T)
    end
    if not (okU and okL) then
        if not A.warned then A.warned = true; log("[Midas Melon] arm texture: could not read the arm's position") end
        return false
    end
    if not A.hidden then
        A.hidden = true
        local L, O = call(A.up, "getSortingLayer")
        log(string.format("[Midas Melon] arm texture on %s + %s: %.2f x %.2f, layer %s order %s",
            tostring(call(A.up, "getName")), tostring(call(A.lo, "getName")), A.uh, A.uw, tostring(L), tostring(O)))
        pcall(A.up.setVisible, A.up, 0); pcall(A.lo.setVisible, A.lo, 0)
        if A.hand then pcall(A.hand.setVisible, A.hand, 0) end
    end
    return true
end

local function drawHands()
    if #S.arms < 2 and S.melon and S.melon.core and isValid(S.melon.core)
        and S.t < (S.bindT or 0) + CONFIG.ARM_RETRY and S.t >= (S.armRetryAt or 0) then
        S.armRetryAt = S.t + 0.5
        for i = 1, #S.hands do
            local H = S.hands[i]
            if H.cb then pcall(H.e.unsubscribeCollisionEnter, H.e, H.cb) end
        end
        for i = 1, #S.arms do
            local A = S.arms[i]
            if A.sprU then give(A.sprU) end
            if A.sprL then give(A.sprL) end
        end
        S.rebinding = true
        bindMelon(S.melon.core)
        S.rebinding = false
    end
    local done = {}
    for i = 1, #S.arms do
        local A = S.arms[i]
        if isValid(A.up) and isValid(A.lo) and (not A.hand or isValid(A.hand)) and drawArm(A) then
            done[(A.hand or A.lo)._id] = true
        else
            if A.sprU then give(A.sprU); A.sprU = nil end
            if A.sprL then give(A.sprL); A.sprL = nil end
        end
    end
    -- any hand without a gold arm sprite: plain gold tint
    for i = 1, #S.hands do
        local H = S.hands[i]
        if CONFIG.TINT_BARE_HANDS and isValid(H.e) and not done[H.e._id] and not H.tinted then
            H.tinted = true
            local c = CONFIG.FALLBACK_TINT
            pcall(H.e.setColor, H.e, c[1], c[2], c[3], 1)
        end
    end
    -- glitter falling from the hands
    if CONFIG.GLITTER_EVERY > 0 and S.t >= S.nextGlitter then
        S.nextGlitter = S.t + CONFIG.GLITTER_EVERY
        for i = 1, #S.hands do
            local x, y = getPos(S.hands[i].e)
            if x then spark(x + (math.random() - 0.5) * 0.25, y, (math.random() - 0.5) * 0.3, -0.6,
                0.9, CONFIG.SPARK_SIZE * 0.45) end
        end
    end
end

---------------------------------------------------------------------
-- 8. TURNING TO GOLD
---------------------------------------------------------------------
local function isLivingNames(names)
    if containsAny(names, CONFIG.NOT_LIVING_KEYWORDS) and not string.find(names, "living", 1, true) then return false end
    return containsAny(names, CONFIG.LIVING_KEYWORDS)
end

local onStatueHit -- forward

local function goldify(otherId, hand)
    local rid = rootIdOf(otherId)
    if S.own[otherId] or S.own[rid] or S.statues[rid] or S.statuePart[otherId] then return end
    local root = Entity(rid)
    if not isValid(root) then return end
    local _, parts = collectParts(Entity(otherId), CONFIG.MAX_STATUE_PARTS)
    local names = nameOf(root)
    for i = 1, min(#parts, 6) do names = names .. " " .. nameOf(parts[i]) end
    if containsAny(names, CONFIG.NEVER_GOLD) then return end
    if not CONFIG.GOLD_EVERYTHING and not isLivingNames(names) then return end
    for i = 1, #parts do if S.own[parts[i]._id] then return end end

    local hx, hy = getPos(hand)
    if not hx then hx, hy = getPos(root) end
    local st = { parts = {}, t = S.t }
    for i = 1, #parts do
        local p = parts[i]
        pcall(p.setVelocity, p, 0, 0); pcall(p.setAngularVelocity, p, 0)
        pcall(p.freeze, p, 1)
        local x, y = getPos(p)
        local d = (x and hx) and sqrt((x - hx) ^ 2 + (y - hy) ^ 2) or 0
        local nm = nameOf(p)
        local w, h = partSizeN(p, nm)
        local P = { e = p, w = w, h = h, kind = skinKind(nm), at = S.t + d / CONFIG.SPREAD_SPEED }
        local ok, cb = pcall(p.subscribeCollisionEnter, p, function(hitter)
            local ok2, err = pcall(onStatueHit, hitter, rid, p)
            if not ok2 then reportError("statue hit", err, S.t) end
        end)
        P.cb = ok and cb or nil
        st.parts[#st.parts + 1] = P
        S.statuePart[p._id] = rid
    end
    S.statues[rid] = st
    S.lastStatue = rid
    S.litOrder = S.litOrder or {}
    S.litOrder[#S.litOrder + 1] = rid
    if #S.litOrder > 16 then table.remove(S.litOrder, 1) end
    if hx then burst(hx, hy, CONFIG.BURST_SPARKS); flashAt(hx, hy) end
    playSound(CONFIG.SND_GOLD)
    log("[Midas Melon] turned to gold: " .. nameOf(root) .. " (" .. #parts .. " parts)")
end

onHandTouch = function(other, hand)
    local oid = idOf(other)
    if oid then goldify(oid, hand) end
end

-- glowing gold blocks: copies of the hidden glowing template, parked far away until needed
S.glow = { tpl = nil, base = nil, pool = {}, asked = {}, nAsked = 0, nGot = 0, failed = false, all = {} }
local PARK_X, PARK_Y = -14800, 13900
local function quietBlock(e)
    pcall(e.freeze, e, 1); pcall(e.setGravityScale, e, 0); pcall(e.setCollisionEnabled, e, 0)
    pcall(e.setDraggable, e, 0)
    pcall(function() e:setOutlineEnabled(0) end)
end
local function glowPrepare()
    local G = S.glow
    if G.failed or CONFIG.GLOW_BLOCKS <= 0 then return end
    if not G.tpl then
        local id = type(inputs) == "table" and type(inputs.entity) == "table" and idOf(inputs.entity[CONFIG.GLOW_TEMPLATE_INPUT])
        if not id then return end
        G.tpl = Entity(id)
        if not isValid(G.tpl) then G.tpl = nil; return end
        S.own[id] = true
        quietBlock(G.tpl); pcall(G.tpl.setVisible, G.tpl, 0)
        local ok, bw, bh = pcall(function() return G.tpl:getBaseSize() end)
        if not ok or type(bw) ~= "number" or bw <= 0.01 then bw, bh = 1, 1 end
        G.base = { w = bw, h = bh }
        pcall(G.tpl.setPosition, G.tpl, PARK_X, PARK_Y)
    end
    local n = 0
    while G.nAsked < CONFIG.GLOW_BLOCKS and n < CONFIG.GLOW_PER_TICK do
        local x = PARK_X - (G.nAsked % 20) * 3
        local ok, rq = false, nil
        if spawn.cloneTemp and not G.noTemp then
            ok, rq = pcall(spawn.cloneTemp, G.tpl._id, x, PARK_Y)
            if not ok or not rq then G.noTemp = true end
        end
        if not ok or not rq then ok, rq = pcall(spawn.clone, G.tpl._id, x, PARK_Y) end
        if not ok or not rq then
            if G.nGot == 0 then G.failed = true; log("[Midas Melon] could not copy the glowing block: using gold sprites") end
            return
        end
        G.asked[rq] = true
        G.nAsked = G.nAsked + 1; n = n + 1
    end
end
local function glowAdopt(e)
    local G = S.glow
    if not isValid(e) or S.own[e._id] then return end
    S.own[e._id] = true
    quietBlock(e); pcall(e.setVisible, e, 0)
    local c = { e = e, glow = true }
    G.all[#G.all + 1] = c
    G.pool[#G.pool + 1] = c
    G.nGot = G.nGot + 1
    if G.nGot == CONFIG.GLOW_BLOCKS then log("[Midas Melon] glowing gold blocks ready: " .. G.nGot) end
end
local function glowTake()
    local p = S.glow.pool
    local c = p[#p]
    if c then p[#p] = nil end
    if c and not isValid(c.e) then return glowTake() end
    return c
end
local function glowGive(c)
    pcall(c.e.setVisible, c.e, 0); pcall(c.e.setPosition, c.e, PARK_X, PARK_Y)
    c.x, c.vis, c.col = nil, false, nil
    local p = S.glow.pool; p[#p + 1] = c
end
-- lay block c over a part: centre x,y, angle a, size w x h, colour col
local function glowDraw(c, x, y, a, w, h, col, alpha, L, O)
    local b = S.glow.base or { w = 1, h = 1 }
    if c.w == nil or abs(w - c.w) > w * 0.04 + 0.002 or abs(h - c.h) > h * 0.04 + 0.002 then
        c.w, c.h = w, h; pcall(c.e.setScale, c.e, w / b.w, h / b.h)
    end
    if c.x == nil or abs(x - c.x) > 0.002 or abs(y - c.y) > 0.002 then c.x, c.y = x, y; pcall(c.e.setPosition, c.e, x, y) end
    if c.a == nil or abs(((a - c.a) + 540) % 360 - 180) > 0.6 then c.a = a; pcall(c.e.setAngle, c.e, a) end
    local key = col[1] .. "," .. col[2] .. "," .. alpha
    if c.col ~= key then c.col = key; pcall(c.e.setColor, c.e, col[1], col[2], col[3], alpha) end
    if O ~= nil and c.O ~= O then c.O = O; pcall(c.e.setSortingLayer, c.e, L, O + 1) end
    if not c.vis then c.vis = true; pcall(c.e.setVisible, c.e, 1) end
end

-- statues: gold appears as it spreads, stays frozen forever
local function updateStatues()
    local upkeep = S.t >= S.nextUpkeep
    if upkeep then S.nextUpkeep = S.t + 0.5 end
    for rid, st in pairs(S.statues) do
        local alive = 0
        for i = 1, #st.parts do
            local P = st.parts[i]
            if P.gone then
            elseif not isValid(P.e) then
                P.gone = true; if P.spr then give(P.spr); P.spr = nil end
                if P.glow then glowGive(P.glow); P.glow = nil end
            else
                alive = alive + 1
                if not P.shown and S.t >= P.at then
                    P.shown = true
                    if S.t - st.t > 0.15 then tink() end
                    local g = CONFIG.GOLD_TINT
                    pcall(P.e.setColor, P.e, g[1], g[2], g[3], 1)
                    if CONFIG.NO_OUTLINE then pcall(function() P.e:setOutlineEnabled(0) end) end
                    P.glow = glowTake()
                    if not P.glow and CONFIG.OVERLAY_ON then
                        P.spr = take(P.kind) or take("skinT") or take("skin") or take("skinH")
                        if P.spr then pcall(P.spr.e.setColor, P.spr.e, 1, 1, 1, CONFIG.OVERLAY_ALPHA) end
                    end
                    local x, y = getPos(P.e)
                    if x then spark(x, y, 0, 0.3, 0.35, CONFIG.SPARK_SIZE * 0.8) end
                    upkeep = true
                end
                if upkeep then
                    pcall(P.e.freeze, P.e, 1); pcall(P.e.setVelocity, P.e, 0, 0)
                    if P.glow then
                        local x, y = getPos(P.e)
                        local a = call(P.e, "getAngle")
                        if x then
                            local L, O = call(P.e, "getSortingLayer")
                            glowDraw(P.glow, x, y, type(a) == "number" and a or 0, P.w * CONFIG.GLOW_SIZE,
                                P.h * CONFIG.GLOW_SIZE, P.col or CONFIG.GLOW_COLOR, CONFIG.GLOW_ALPHA, L, O)
                        end
                    end
                    if P.spr then
                        local x, y = getPos(P.e)
                        local a = call(P.e, "getAngle")
                        if x then
                            if not P.ordSet then
                                P.ordSet = true
                                local L, O = call(P.e, "getSortingLayer")
                                if O ~= nil then P.spr.cO = O; pcall(P.spr.e.setSortingLayer, P.spr.e, L, O + 1) end
                            end
                            sprDraw(P.spr, x, y, type(a) == "number" and a or 0,
                                P.w * CONFIG.OVERLAY_SIZE, P.h * CONFIG.OVERLAY_SIZE)
                        end
                    end
                end
            end
        end
        if alive == 0 then S.statues[rid] = nil end
    end
end

-- the gold shines: a bright wave sweeps across every statue, and sparkles glint on it
S.shineI, S.nextShine, S.nextGlint = 0, 0, 0
local function updateShine()
    if S.t >= S.nextShine and CONFIG.SHINE_AMOUNT > 0 then
        S.nextShine = S.t + CONFIG.SHINE_EVERY
        local list = {}
        for _, st in pairs(S.statues) do
            for i = 1, #st.parts do local P = st.parts[i]; if P.shown and not P.gone then list[#list + 1] = P end end
        end
        local n = #list
        local g = CONFIG.GOLD_TINT
        for k = 1, min(n, CONFIG.SHINE_MAX_PARTS) do
            S.shineI = S.shineI % n + 1
            local P = list[S.shineI]
            local x, y = getPos(P.e)
            if x then
                local wave = sin(2 * pi * (S.t * CONFIG.SHINE_SPEED - (x + y) * 0.35))
                local b = 1 + CONFIG.SHINE_AMOUNT * (wave > 0.6 and (wave - 0.6) * 2.5 or (wave - 0.6) * 0.25)
                local k = clamp((b - 1) / max(CONFIG.SHINE_AMOUNT, 0.01), -1, 1)
                local T = k > 0 and CONFIG.GOLD_TINT_HI or CONFIG.GOLD_TINT_DIM
                local f = abs(k)
                pcall(P.e.setColor, P.e, g[1] + (T[1] - g[1]) * f, g[2] + (T[2] - g[2]) * f, g[3] + (T[3] - g[3]) * f, 1)
                if P.spr then pcall(P.spr.e.setColor, P.spr.e, 1, 1, 1, clamp(CONFIG.OVERLAY_ALPHA * b, 0, 1)) end
                if P.glow then
                    local k = clamp((b - 1) / max(CONFIG.SHINE_AMOUNT, 0.01), -1, 1)
                    local A, H = CONFIG.GLOW_COLOR, CONFIG.GLOW_COLOR_HI
                    local col
                    if k > 0 then col = { A[1] + (H[1] - A[1]) * k, A[2] + (H[2] - A[2]) * k, A[3] + (H[3] - A[3]) * k }
                    else col = { A[1] * (1 + 0.25 * k), A[2] * (1 + 0.25 * k), A[3] * (1 + 0.25 * k) } end
                    col[1] = floor(col[1] * 50 + 0.5) / 50; col[2] = floor(col[2] * 50 + 0.5) / 50; col[3] = floor(col[3] * 50 + 0.5) / 50
                    P.col = col
                    local x, y = getPos(P.e); local a = call(P.e, "getAngle")
                    if x then glowDraw(P.glow, x, y, type(a) == "number" and a or 0, P.w * CONFIG.GLOW_SIZE,
                        P.h * CONFIG.GLOW_SIZE, col, CONFIG.GLOW_ALPHA) end
                end
            end
        end
    end
    -- gold flecks (your shard texture) riding on gold parts
    if CONFIG.FLECK_EVERY > 0 then
        if S.t >= S.nextFleck then
            S.nextFleck = S.t + CONFIG.FLECK_EVERY
            local all = {}
            -- every gold statue gets a fair share (FLECK_PER_STATUE), so 8 melons all get covered
            for _, st in pairs(S.statues) do
                if (st.nfl or 0) < CONFIG.FLECK_PER_STATUE then
                    for i = 1, #st.parts do
                        local P = st.parts[i]
                        P.st = st
                        if P.shown and not P.gone and (P.nfl or 0) < CONFIG.FLECK_PER_PART then all[#all + 1] = P end
                    end
                end
            end
            for _ = 1, CONFIG.FLECK_BURST do
                if #all == 0 then break end
                -- the least covered statue first, and on it the least covered part, so the gold spreads evenly
                local idx, best = 1, math.huge
                for j = 1, #all do
                    local q = all[j]
                    local sc = (q.st.nfl or 0) * 100 + (q.nfl or 0) * 10 + math.random()
                    if sc < best then best, idx = sc, j end
                end
                local P = all[idx]
                if (P.st.nfl or 0) >= CONFIG.FLECK_PER_STATUE then
                    -- this statue has its share: drop all its parts from the list
                    local keepA = {}
                    for j = 1, #all do if all[j].st ~= P.st then keepA[#keepA + 1] = all[j] end end
                    all = keepA
                else
                -- each part is divided into a grid; every fleck takes a free cell, so the gold covers it evenly
                if not P.flCols then
                    local sp = max(CONFIG.FLECK_SPACING, 0.02)
                    P.flCols = max(1, math.floor((P.w or 0.3) / sp + 0.5))
                    P.flRows = max(1, math.floor((P.h or 0.3) / sp + 0.5))
                    P.flMax = min(P.flCols * P.flRows, CONFIG.FLECK_PER_PART)
                    P.flUsed = {}
                end
                local free = {}
                for ci = 1, P.flCols * P.flRows do if not P.flUsed[ci] then free[#free + 1] = ci end end
                local c = (#free > 0 and (P.nfl or 0) < P.flMax) and takeFleck() or nil
                if not c then
                    table.remove(all, idx)
                else
                    P.st.nfl = (P.st.nfl or 0) + 1
                    local cell = free[math.random(1, #free)]
                    P.flUsed[cell] = true
                    P.nfl = (P.nfl or 0) + 1
                    if P.nfl >= P.flMax then table.remove(all, idx) end
                    local col = (cell - 1) % P.flCols
                    local row = math.floor((cell - 1) / P.flCols)
                    local PW, PH = P.w or 0.3, P.h or 0.3
                    local cw, ch = PW / P.flCols, PH / P.flRows
                    local FS = CONFIG.FLECK_SIZE
                    local lx, ly, rot, h
                    if CONFIG.FLECK_TILE then
                        -- tiled: each piece fills its own grid cell, lined up with the part, so the pieces
                        -- sit edge to edge and fit into each other like a gold mosaic
                        local px = CONFIG.TEX_PX[c.kind] or CONFIG.TEX_PX.fleck1
                        local a = px[1] / px[2]
                        local hA = max(ch, cw / a)          -- piece upright
                        local hB = max(cw, ch / a)          -- piece lying on its side
                        local turn = (col + row) % 2 == 1 and 180 or 0   -- neighbours flipped so edges nest
                        if hB < hA then h, rot = hB, 90 + turn else h, rot = hA, turn end
                        h = min(h * CONFIG.FLECK_FIT, max(cw, ch) * 2.2)
                        rot = rot + (math.random() - 0.5) * 2 * CONFIG.FLECK_TILT
                        lx = -PW * 0.5 + (col + 0.5) * cw
                        ly = -PH * 0.5 + (row + 0.5) * ch
                    else
                        lx = -PW * 0.45 + (col + 0.5 + (math.random() - 0.5) * 0.6) * cw * 0.9
                        ly = -PH * 0.45 + (row + 0.5 + (math.random() - 0.5) * 0.6) * ch * 0.9
                        rot = math.random() * 360; h = FS[1] + math.random() * (FS[2] - FS[1])
                    end
                    S.flecks[#S.flecks + 1] = { c = c, P = P, t0 = S.t, cell = cell, lx = lx, ly = ly,
                        rot = rot, h = h, ph = math.random() * 6 }
                end
                end   -- statue still under its share
            end
        end
        local keep = {}
        for i = 1, #S.flecks do
            local f = S.flecks[i]
            local k = CONFIG.FLECK_LIFE > 0 and (S.t - f.t0) / CONFIG.FLECK_LIFE or min(0.5, (S.t - f.t0) / 2.5)
            local P = f.P
            if k >= 1 or P.gone or not isValid(P.e) or not isValid(f.c.e) then
                P.nfl = max(0, (P.nfl or 1) - 1)
                if P.st then P.st.nfl = max(0, (P.st.nfl or 1) - 1) end
                if P.flUsed and f.cell then P.flUsed[f.cell] = nil end
                pcall(f.c.e.setColor, f.c.e, 1, 1, 1, 1)
                give(f.c)
            else
                local x, y = getPos(P.e)
                local a = call(P.e, "getAngle"); a = type(a) == "number" and a or 0
                if x then
                    local r = math.rad(a)
                    local wx = x + f.lx * math.cos(r) - f.ly * math.sin(r)
                    local wy = y + f.lx * math.sin(r) + f.ly * math.cos(r)
                    local pop = k < 0.06 and k / 0.06 or (k > 0.9 and (1 - k) / 0.1 or 1)
                    local tw = 1 - CONFIG.FLECK_TWINKLE + CONFIG.FLECK_TWINKLE * math.sin((S.t + f.ph) * 11)
                    local h = f.h * pop * tw
                    local px = CONFIG.TEX_PX[f.c.kind] or CONFIG.TEX_PX.fleck1
                    local L, O = call(P.e, "getSortingLayer")
                    if O ~= nil and f.c.cO ~= O then f.c.cO = O; pcall(f.c.e.setSortingLayer, f.c.e, L, O + 2) end
                    sprDraw(f.c, wx, wy, a + f.rot, max(h * px[1] / px[2], 0.01), max(h, 0.01))
                    pcall(f.c.e.setColor, f.c.e, 1, 1, 1, clamp(pop, 0, 1))
                end
                keep[#keep + 1] = f
            end
        end
        S.flecks = keep
    end
    if CONFIG.GLINT_EVERY > 0 and S.t >= S.nextGlint then
        S.nextGlint = S.t + CONFIG.GLINT_EVERY
        local all = {}
        for _, st in pairs(S.statues) do
            for i = 1, #st.parts do local P = st.parts[i]; if P.shown and not P.gone then all[#all + 1] = P end end
        end
        if #all > 0 then
            local P = all[math.random(1, #all)]
            local x, y = getPos(P.e)
            if x then spark(x + (math.random() - 0.5) * P.w, y + (math.random() - 0.5) * P.h, 0, 0, 0.45,
                CONFIG.SPARK_SIZE * (0.5 + math.random() * 0.5)) end
        end
    end
end

---------------------------------------------------------------------
-- 9. SHATTERING
---------------------------------------------------------------------
onStatueHit = function(hitter, rid, part)
    local st = S.statues[rid]
    if not st or S.t - st.t < CONFIG.SHATTER_GRACE then return end
    local hid = idOf(hitter)
    if not hid or S.statuePart[hid] == rid then return end
    if S.own[hid] and not (S.melon and S.melon.set[hid]) then return end   -- our own sprites/chunks
    local h = Entity(hid)
    local vx, vy = getVel(h)
    local sp = sqrt(vx * vx + vy * vy)
    local m = call(h, "getMass"); if type(m) ~= "number" or m <= 0 then m = 1 end
    if sp >= CONFIG.SHATTER_SPEED * CONFIG.WHOLE_MULT and sp * m >= CONFIG.SHATTER_IMPULSE * CONFIG.WHOLE_MULT then
        S.breakQ[#S.breakQ + 1] = { rid = rid, vx = vx, vy = vy }
    elseif sp >= CONFIG.SHATTER_SPEED and sp * m >= CONFIG.SHATTER_IMPULSE then
        S.breakQ[#S.breakQ + 1] = { rid = rid, part = part, vx = vx, vy = vy }
    end
end

local function breakPart(P, vx, vy)
    if P.gone then return end
    P.gone = true
    local x, y = getPos(P.e)
    if P.cb then pcall(P.e.unsubscribeCollisionEnter, P.e, P.cb) end
    if P.spr then give(P.spr); P.spr = nil end
    if P.glow then glowGive(P.glow); P.glow = nil end
    S.statuePart[P.e._id] = nil
    pcall(P.e.delete, P.e)
    if x then
        local n = CONFIG.CHUNKS_PER_PART
        for i = 1, n do
            local a = math.random() * 2 * math.pi
            local s = CONFIG.CHUNK_SPEED * (0.4 + math.random())
            chunk(x + (math.random() - 0.5) * P.w, y + (math.random() - 0.5) * P.h,
                math.cos(a) * s + vx * 0.3, math.sin(a) * s + vy * 0.3 + 2)
        end
        spark(x, y, 0, 0.5, 0.4, CONFIG.SPARK_SIZE * 1.4)
    end
end

local function processBreaks()
    if #S.breakQ == 0 then return end
    local q = S.breakQ; S.breakQ = {}
    for i = 1, #q do
        local j = q[i]
        local st = S.statues[j.rid]
        if st then
            if j.part then
                for k = 1, #st.parts do
                    if st.parts[k].e._id == j.part._id then breakPart(st.parts[k], j.vx, j.vy) end
                end
                playSound(CONFIG.SND_LIMB)
            else
                for k = 1, #st.parts do breakPart(st.parts[k], j.vx, j.vy) end
                S.statues[j.rid] = nil
                local x, y = getPos(st.parts[1].e)
                playSound(CONFIG.SND_SHATTER)
                log("[Midas Melon] a gold statue shattered")
            end
        end
    end
end

---------------------------------------------------------------------
-- 10. SPAWNING THE MELON
---------------------------------------------------------------------
function OnSpawned(requestId, entities, reason)
    local ok, err = pcall(function()
        local n = (type(entities) == "table") and seqLen(entities) or 0
        if S.glow.asked[requestId] then
            S.glow.asked[requestId] = nil
            for i = 1, n do glowAdopt(toEntity(entities[i])) end
            return
        end
        local first = n > 0 and toEntity(entities[1])
        local isMelon = first and string.find(string.lower(nameOf(first)), "melon", 1, true)
        if S.spawnPending > 0 and isMelon then
            S.spawnPending = S.spawnPending - 1
            if S.melon then
                -- a late answer to a retry: we already have a melon, remove the extra one
                local id = idOf(first)
                local r = id and Entity(rootIdOf(id)) or first
                pcall(r.delete, r)
                log("[Midas Melon] removed an extra melon from a late spawn")
                return
            end
            S.spawnReq = false
            bindMelon(first)
            return
        end
        if S.melon or not S.spawnReq then
            -- a copy we lost track of (ids in another form): adopt plastic blocks while still preparing
            if S.glow.nGot < S.glow.nAsked then
                for i = 1, n do
                    local e = toEntity(entities[i])
                    if e and string.find(string.lower(nameOf(e)), "plastic", 1, true) then glowAdopt(e) end
                end
            end
            return
        end
        S.spawnReq = false
        if n == 0 then log("[Midas Melon] could not spawn the melon: " .. tostring(reason)); return end
        bindMelon(toEntity(entities[1]))
    end)
    if not ok then reportError("OnSpawned", err, S.t) end
end

local function ensureMelon()
    if S.melon and isValid(S.melon.core) then return true end
    if S.melon then
        log("[Midas Melon] the golden melon is gone")
        for i = 1, #S.arms do
            if S.arms[i].sprU then give(S.arms[i].sprU) end
            if S.arms[i].sprL then give(S.arms[i].sprL) end
        end
        S.melon, S.hands, S.arms = nil, {}, {}
    end
    local wired = type(inputs) == "table" and type(inputs.entity) == "table" and toEntity(inputs.entity[CONFIG.MELON_INPUT])
    if wired and isValid(wired) then bindMelon(wired); return true end
    -- ask for the melon; if it has not arrived after SPAWN_RETRY s, ask again (up to SPAWN_TRIES times)
    if spawn and spawn.create and S.spawnTries < CONFIG.SPAWN_TRIES and S.t - S.spawnAt >= CONFIG.SPAWN_RETRY then
        S.spawnTries = S.spawnTries + 1; S.spawnAt = S.t
        if S.spawnTries > 1 then log("[Midas Melon] the melon has not appeared yet, spawning it again (try " .. S.spawnTries .. ")") end
        local x, y = 0, 0
        if camera and camera.getPosition then
            local ok, cx, cy = pcall(camera.getPosition)
            if ok and type(cx) == "number" then x, y = cx, cy end
        end
        local ok = pcall(spawn.create, CONFIG.MELON_ALIAS, x + CONFIG.SPAWN_OFFSET[1], y + CONFIG.SPAWN_OFFSET[2])
        if ok then S.spawnReq = true; S.spawnPending = S.spawnPending + 1
        else log("[Midas Melon] spawn.create failed") end
    end
    return false
end

---------------------------------------------------------------------
-- 11. MAIN LOOP
---------------------------------------------------------------------
local function tick()
    local t = now()
    if t then S.dt = clamp(t - S.t, 0.001, 0.2); S.t = t else S.t = S.t + 0.033 end
    if not S.key then S.key = tostring(math.random(1, 1e9)) .. "@" .. tostring(S.t) end
    -- the arms are redrawn on EVERY tick (the chip runs at 90 ticks a second), so they keep up with
    -- the melon smoothly; the heavier gold work runs on every HEAVY_EVERY-th tick to avoid lag
    S.frame = (S.frame or 0) + 1
    local heavy = (S.frame % max(1, CONFIG.HEAVY_EVERY)) == 0
    if heavy then scanStep(); refreshClaims(); glowPrepare() end
    if ensureMelon() and S.scan.done then drawHands() end
    processBreaks()
    if heavy then
        updateStatues()
        updateShine()
        updateSparks()
        updateChunks()
        updateLights()
    end
    updateSound()
    if type(outputs) == "table" then
        pcall(function()
            local n = 0; for _ in pairs(S.statues) do n = n + 1 end
            outputs.num.statues = n
        end)
    end
end

function OnInit() log("[Midas Melon] Midas Melon chip loaded") end
function OnTick()
    local ok, err = pcall(tick)
    if not ok then reportError("OnTick", err, S.t) end
end
function OnDestroy()
    for i = 1, #S.glow.all do pcall(S.glow.all[i].e.delete, S.glow.all[i].e) end
    for i = 1, #S.allCar do
        local c = S.allCar[i]; pcall(sprPark, c)
        if c.cO ~= nil and c.O0 ~= nil then pcall(c.e.setSortingLayer, c.e, c.L0, c.O0) end
    end
    local cl = claims()
    for i = 1, #S.allCar do cl[S.allCar[i].e._id] = nil end
    mact(devId(CONFIG.GLOW_INPUT), false); mact(devId(CONFIG.FLASH_INPUT), false); for v = 1, 3 do mact(devId(VOICE_INPUTS[v]), false) end
end
