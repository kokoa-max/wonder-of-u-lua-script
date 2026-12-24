--[[
=====================================================================
  WONDER OF U  —  "Calamity" Stand behaviour for a Melon Sandbox Lua Chip
=====================================================================

  What this chip does
  -------------------
  * Takes ONE entity you choose (wired to the chip input `stand`) and turns it
    into an autonomous, calm, slow-walking presence.
  * It never attacks. It never shoots anything.
  * Any living thing that PURSUES it (moves toward it, lingers near it,
    touches it, or throws things at it) is "marked" by the flow of calamity.
  * Marked pursuers suffer ACCIDENTS: they slip, loose objects already lying
    in the world roll into them, debris falls on them, nearby things catch
    fire, glass shatters on them, fuel barrels go up...
  * The closer the pursuer gets, the more frequent, more accurate, more
    violent the accidents become, and the more likely they are to CHAIN
    (one accident causing the next).
  * Stop chasing and back off, and the calamity slowly loses interest.

  API used (Melon Sandbox Lua Chip, Update 36+):
    Entity(id) / entity.all_id()       e:getPosition / getVelocity / setVelocity
    e:setAngularVelocity / getMass     e:getRoot / getChildren / getName
    e:getLocalizedName / getHealth     e:isValid / ignite / isOnFire / extinguish
    e:freezeRotation / delete          e:subscribeCollisionEnter / unsubscribe...
    spawn.create / createWithAngle / existsByAlias     OnSpawned(requestId, ents)
    env.time / env.deltaTime           camera.getPosition / camera.getZoom
    inputs.entity / inputs.array_entity / inputs.num   outputs.* (optional)
    OnInit / OnTick / OnActivated / OnDeactivated / OnDestroy

  Every engine call goes through pcall, so a missing method or an entity that
  vanished mid-tick can never crash the chip.
=====================================================================
]]

---------------------------------------------------------------------
-- 0. CONFIGURATION  (everything you may want to tune lives here)
---------------------------------------------------------------------
local CONFIG = {
    -- ---------- Wiring / identity ----------
    STAND_INPUT          = "stand",         -- inputs.entity.<this>  = the Stand's body
    STAND_FALLBACK_NAME  = "",              -- if not wired: entity.find(<name>) (""=off).
                                            -- Keep "" when using several chips, or they
                                            -- would all grab the same body.

    -- ---------- Self-spawning (one chip = one independent Wonder of U) ----------
    -- If nothing is wired into `stand`, the chip spawns its OWN body and
    -- controls only that body.
    SPAWN_MODE           = true,
    -- A body that comes WITH the save (your textures on a real melon): its parts are drawn at
    -- their normal sorting order + BODY_TAG, so the chip can recognise it without a wire.
    BODY_TAG             = 3000,            -- 0 = off
    BODY_SCAN_PER_TICK   = 300,
    BODY_SOURCE          = "melon",         -- "melon": a living melon IS Wonder of U
                                            -- "mod":   your creature mod (MOD_NAME)
    BODY_ALIAS           = "living_melon",  -- spawn-menu alias used when BODY_SOURCE = "melon"
    MOD_NAME             = "Wonder of U",   -- display name (or alias) of your creature mod
    SPAWN_OFFSET         = { 0.0, 2.0 },    -- metres from the camera centre
    RESPAWN_IF_LOST      = false,           -- respawn if its body is deleted
    DESPAWN_WITH_CHIP    = true,            -- deleting the chip deletes its body
    OTHER_STANDS_KEYWORDS = { "wonder of u" }, -- other Wonder of U bodies are never targets
    EXTRA_TARGETS_INPUT  = "extra_targets", -- inputs.array_entity.<this>: force-treat as living
    IGNORE_INPUT         = "ignore",        -- inputs.array_entity.<this>: never target
    POWER_INPUT          = "power",         -- inputs.num.<this>: global multiplier (>0 only)
    ENABLED              = true,            -- master switch
    HEARTBEAT            = 3.0,             -- print a status line every N seconds (0 = off)
    WRITE_OUTPUTS        = true,            -- outputs.string.status / num.threat / entity.target
    REQUIRE_ACTIVATION   = false,           -- true: only runs while the chip is activated
    DEBUG                = false,           -- print decisions to the chip console

    -- ---------- Skin: your textures, carried inside the save ----------
    -- The save holds 14 hidden "sprite carriers" (human ragdolls whose Head shows
    -- one of your PNGs). The chip hides the melon's own body and draws your
    -- textures on its parts every tick.
    SKIN_ENABLED         = false,           -- sprite overlays (old method): not needed with the textured body
    SKIN_FIRST_ORDER     = 21000,           -- sorting order of carrier 1 (+10 per carrier)
    SKIN_SIZE            = 1.0,             -- multiplier on the fitted sprite size
    SKIN_FIT             = "height",        -- "height": fit each sprite to its part's height
                                            -- "native": draw at SKIN_NATIVE_SCALE
    SKIN_NATIVE_SCALE    = 1.0,
    SKIN_HIDE_BODY       = true,            -- hide the melon's own sprites (only with SKIN_ENABLED)
    SKIN_SCAN_PER_TICK   = 250,             -- entities checked per tick while finding carriers

    -- ---------- Global power ----------
    GLOBAL_MULTIPLIER    = 1.0,             -- scales frequency AND violence of everything
    GRAVITY              = 9.81,            -- used for aiming falling objects / arcs

    -- ---------- Distance tiers (metres, measured root -> root) ----------
    -- Ordered FAR -> EXTREME. A target is in the innermost tier whose radius
    -- contains it. Outside FAR radius: no calamity (but still tracked).
    TIERS = {
        { name = "FAR",     radius = 26.0, mult = 0.35 },
        { name = "MEDIUM",  radius = 15.0, mult = 0.85 },
        { name = "CLOSE",   radius = 7.0,  mult = 1.70 },
        { name = "EXTREME", radius = 3.0,  mult = 3.00 },
    },
    PROXIMITY_GAIN       = 1.0,   -- extra continuous ramp inside a tier (0 = pure steps)

    -- ---------- Calamity timing ----------
    BASE_INTERVAL        = 3.0,   -- seconds between accidents at intensity 1.0
    MIN_INTERVAL         = 0.35,  -- hard floor (EXTREME tier hits this)
    MAX_INTERVAL         = 14.0,
    INTERVAL_JITTER      = 0.45,  -- +-45% randomness: accidents feel unpredictable
    FIRST_ACCIDENT_DELAY = { 0.8, 2.5 }, -- after being marked, before the first accident
    MAX_CALAMITIES_PER_TICK = 2,  -- CPU / chaos cap
    TARGET_ACCURACY      = { 0.25, 0.55, 0.80, 0.97 }, -- per tier: 1 = dead-on aim

    -- ---------- Chaining ----------
    CHAIN_CHANCE         = { 0.10, 0.25, 0.45, 0.70 }, -- per tier
    CHAIN_DEPTH_DECAY    = 0.65,  -- chance *= this for every link already in the chain
    CHAIN_MAX_DEPTH      = 5,
    CHAIN_DELAY          = { 0.25, 1.1 }, -- seconds between links
    CHAIN_QUEUE_MAX      = 24,

    -- ---------- Pursuit detection ----------
    AWARENESS_RADIUS     = 30.0,  -- beyond this, nobody is considered a pursuer
    PURSUIT_MIN_SPEED    = 0.4,   -- m/s closing speed that counts as "approaching"
    PURSUIT_REF_SPEED    = 3.0,   -- closing speed that gives the nominal gain
    PURSUIT_GAIN         = 0.55,  -- score/sec when approaching at REF speed
    PERSONAL_SPACE       = 5.0,   -- lingering inside this counts as pursuit
    LINGER_GAIN          = 0.30,  -- score/sec while lingering
    CONTACT_SCORE        = 1.0,   -- touching the Stand = instant full mark
    THROWN_SPEED         = 6.0,   -- a non-living object hitting the Stand faster than this
    THROW_BLAME_RADIUS   = 14.0,  -- ...is blamed on the nearest living thing in this radius
    SCORE_DECAY          = 0.12,  -- score/sec lost when not pursuing (unmarked)
    MARKED_DECAY         = 0.04,  -- once marked, calamity "sticks" (slower decay)
    NOTICE_THRESHOLD     = 0.15,  -- Stand starts paying attention
    ENGAGE_THRESHOLD     = 0.25,  -- calamities begin
    MARK_THRESHOLD       = 0.60,  -- target becomes "marked"
    UNMARK_THRESHOLD     = 0.10,  -- marked target released below this

    -- ---------- Living / object detection ----------
    -- Names are matched case-insensitively against getName() AND getLocalizedName().
    STRONG_LIVING_KEYWORDS = { "human", "living", "zombie", "android", "golem", "person" },
    -- These names also exist as plain props (a fruit "Melon"), so they only
    -- count as living when the root has >= MIN_LIVING_PARTS child parts (ragdoll).
    WEAK_LIVING_KEYWORDS   = { "melon", "pumpkin", "corn", "apple", "cactus",
                               "tomato", "dragon", "robot", "coral" },
    MIN_LIVING_PARTS       = 0,   -- 0: the keyword alone is enough
    NOT_LIVING_KEYWORDS    = { "juice", "flag", "seed", "staff", "flask", "syringe",
                               "clothes", "cooler", "light_", "lamp", "nature_" },
    HEALTH_COUNTS_AS_LIVING = false, -- also treat "getHealth() > 0" as living (risky)
    IGNORE_DEAD            = true,   -- seen with health>0, now <=0  -> stop targeting

    -- ---------- Environmental props (existing objects used as hazards) ----------
    PROP_CACHE_MAX       = 120,
    PROP_REACH           = 9.0,   -- props within this of the target may "come loose"
    PROP_MIN_MASS        = 0.05,
    PROP_MAX_MASS        = 60.0,
    PROP_EXCLUDE_KEYWORDS = { "chip", "wire", "lua", "ground", "floor", "map",
                              "terrain", "background", "nuclear" },

    -- ---------- Scanning (incremental, spread over ticks) ----------
    SCAN_INTERVAL        = 1.0,   -- seconds between full world sweeps
    SCAN_BATCH           = 40,    -- entity ids inspected per tick during a sweep
    FAR_UPDATE_INTERVAL  = 0.5,   -- targets far outside awareness: refresh this often

    -- ---------- Spawned hazards ----------
    MAX_ACTIVE_HAZARDS   = 18,
    HAZARD_LIFETIME      = 9.0,   -- seconds before a spawned hazard is cleaned up
    CLEANUP_ON_DESTROY   = true,
    HAZARD_STAND_CLEARANCE = 1.6, -- never drop things this close to the Stand
    SPAWN_ABOVE_CAMERA   = true,  -- drop from just above the visible area if possible
    DROP_HEIGHT          = { 13.0, 10.0, 7.5, 5.0 },   -- per tier (closer = less warning)
    DROP_SPEED           = { 3.0,  9.0, 16.0, 26.0 },  -- initial downward m/s per tier
    DROP_SPREAD          = 3.0,   -- max horizontal miss (scaled by 1-accuracy)

    -- Real spawn-menu aliases (spawn.create). Missing aliases are skipped safely.
    LIGHT_DEBRIS  = { "cobblestone", "build_brick", "resizable_brick", "wooden_stick",
                      "iceblock", "bowl", "plate" },
    HEAVY_DEBRIS  = { "weight", "crate", "concrete_plate", "metal_plate", "barrel",
                      "log_side" },
    SHARP_DEBRIS  = { "glass_panel", "triplex_glass", "glass_jar" },
    BLADES        = { "circular_saw" },
    BLAST_SOURCES = { "barrel_1", "barrel_2" },   -- fuel barrels, then ignited

    -- ---------- Accident strength (velocity changes, m/s; mass-independent) ----------
    STUMBLE_DV           = 4.5,
    STUMBLE_SPIN         = 4.0,   -- rad/s
    LOOSE_SPEED          = 10.0,   -- base launch speed of a prop rolling into the target
    LOOSE_MAX_SPEED      = 30.0,
    LAUNCH_SPIN          = 6.0,
    MAX_SEVERITY         = 5.0,
    CRUSH_COUNT          = { 2, 4 },  -- heavy objects in one "crush" (CLOSE/EXTREME)   -- clamps the internal severity multiplier

    -- Weights per tier {FAR, MEDIUM, CLOSE, EXTREME}; 0 = unavailable in that tier.
    CALAMITY_WEIGHTS = {
        stumble       = { 5, 4, 3, 2 },
        loose_object  = { 4, 5, 4, 3 },
        falling_light = { 3, 4, 3, 2 },
        fire          = { 0, 2, 4, 5 },
        crush         = { 0, 0, 2, 4 },
        heavy_fall    = { 0, 2, 4, 4 },
        shatter       = { 0, 0, 3, 3 },
        blade         = { 0, 0, 1, 3 },
        blast         = { 0, 0, 0, 2 },
    },
    -- What an accident tends to lead to (chains).
    CHAIN_FOLLOWUPS = {
        stumble       = { "falling_light", "heavy_fall", "loose_object", "shatter" },
        loose_object  = { "stumble", "fire", "falling_light" },
        falling_light = { "stumble", "heavy_fall", "loose_object" },
        heavy_fall    = { "stumble", "shatter", "fire", "crush" },
        fire          = { "blast", "loose_object", "stumble" },
        shatter       = { "stumble", "blade", "heavy_fall" },
        blade         = { "heavy_fall", "stumble" },
        blast         = { "falling_light", "fire", "loose_object" },
        crush         = { "fire", "stumble", "blast" },
    },

    -- ---------- Stand movement / personality ----------
    STAND_MOVES          = true,
    KEEP_UPRIGHT         = true,  -- freezeRotation(1) on the Stand's root
    STAND_FIREPROOF      = true,  -- the flow of calamity does not touch its source
    WALK_SPEED           = 1.1,   -- m/s: an unhurried walk
    WITHDRAW_SPEED_MULT  = 1.25,  -- even when withdrawing it never runs
    ACCEL                = 2.0,   -- m/s^2 smoothing
    COMFORT_DISTANCE     = 6.0,   -- keeps this far from ANY living thing
    HOSTILE_WEIGHT       = 3.0,   -- pursuers push it away harder than bystanders
    WANDER_RADIUS        = 12.0,  -- wanders around where it was first placed
    IDLE_TIME            = { 1.5, 4.5 },
    WANDER_TIME          = { 2.5, 6.0 },
    REGARD_TIME          = { 0.9, 1.8 }, -- stops dead and "regards" a newly marked pursuer
    STUCK_TIME           = 1.2,
}

---------------------------------------------------------------------
-- 1. SMALL SAFE HELPERS
---------------------------------------------------------------------
local unpack = table.unpack or unpack
local abs, sqrt, min, max, floor = math.abs, math.sqrt, math.min, math.max, math.floor
local rnd = math.random

local log = print or function() end
local lastErrorAt, errorCount = -100, 0

local function dbg(...)
    if CONFIG.DEBUG then log("[WoU]", ...) end
end

-- Errors are logged at most once per second so a broken entity can't spam.
local function reportError(where, err, now)
    errorCount = errorCount + 1
    if (now or 0) - lastErrorAt >= 1.0 then
        lastErrorAt = now or 0
        log("[WoU][error] " .. tostring(where) .. ": " .. tostring(err)
            .. " (total " .. errorCount .. ")")
    end
end

-- The engine returns 1/0 for booleans; in Lua 0 is truthy, so normalise.
local function truthy(v)
    if v == nil or v == false then return false end
    if type(v) == "number" then return v ~= 0 end
    return true
end

local function clamp(v, a, b) if v < a then return a elseif v > b then return b end return v end
local function randRange(r) return r[1] + (r[2] - r[1]) * rnd() end
local function sign(v) if v < 0 then return -1 end return 1 end
local function pick(list, n)
    n = n or #list
    if n <= 0 then return nil end
    return list[rnd(1, n)]
end

-- Length of an engine-provided sequence (preamble's safe helper if available).
local function seqLen(t)
    if type(t) ~= "table" then return 0 end
    if type(__lua_seq_len) == "function" then return __lua_seq_len(t) end
    local n = 0
    while t[n + 1] ~= nil do n = n + 1 end
    return n
end

-- Accept a number id, an Entity table, or nil. Returns Entity or nil.
local function toEntity(v)
    local t = type(v)
    if t == "number" then
        if v == 0 or v ~= v then return nil end
        return Entity(v)
    elseif t == "table" then
        if v._nil then return nil end
        if v._id ~= nil then return v end
    end
    return nil
end

local function idOf(v)
    local t = type(v)
    if t == "number" then return v end
    if t == "table" and v._id ~= nil and not v._nil then return v._id end
    return nil
end

-- Protected method call: call(e, "getMass") -> value or nil
local function call(e, method, ...)
    if e == nil then return nil end
    local f = e[method]
    if f == nil then return nil end
    local res = { pcall(f, e, ...) }
    if not res[1] then return nil end
    return unpack(res, 2)
end

local function isValid(e)
    if e == nil then return false end
    return truthy(call(e, "isValid"))
end

local function getPos(e)
    local ok, x, y = pcall(e.getPosition, e)
    if ok and type(x) == "number" and type(y) == "number" then return x, y end
    return nil
end

local function getVel(e)
    local ok, x, y = pcall(e.getVelocity, e)
    if ok and type(x) == "number" and type(y) == "number" then return x, y end
    return 0, 0
end

local function setVel(e, vx, vy)
    return pcall(e.setVelocity, e, vx, vy)
end

-- Root of a ragdoll / assembly, so all limbs of one creature = one target.
local function rootIdOf(id)
    local e = Entity(id)
    local r = call(e, "getRoot")
    local rid = idOf(r)
    if rid == nil or rid == 0 or rid == -1 then return id end
    return rid
end

local function lowerName(e)
    local a = call(e, "getName")
    local b = call(e, "getLocalizedName")
    return string.lower(tostring(a or "") .. " " .. tostring(b or ""))
end

local function containsAny(s, list)
    for i = 1, #list do
        if string.find(s, list[i], 1, true) then return true end
    end
    return false
end

local function childCount(e)
    local c = call(e, "getChildren")
    return seqLen(c)
end

local function now()
    if env and env.time then
        local ok, t = pcall(env.time)
        if ok and type(t) == "number" then return t end
    end
    return nil
end

---------------------------------------------------------------------
-- 2. STATE
---------------------------------------------------------------------
local S = {
    t = 0, lastT = nil, active = true, power = 1.0,
    launched = {},                       -- prop id -> time until which it is 'ours'
    stand = nil, standId = nil,          -- root entity of the Stand
    standX = 0, standY = 0, standVX = 0, standVY = 0,
    homeX = nil,
    collisionSubs = {},                  -- { {e=..., cb=...}, ... }

    targets = {},                        -- rootId -> target record
    props = {}, propCount = 0,           -- cached non-living roots usable as hazards
    classCache = {},                     -- rootId -> "living" | "prop" | "skip"
    classCacheSize = 0,
    ignore = {}, extra = {},             -- from chip inputs

    scan = { ids = nil, n = 0, idx = 1, seen = nil, living = nil,
             props = nil, propCount = 0, nextAt = 0 },

    hazards = {}, hazardCount = 0,       -- spawned objects: id -> {e, expire}
    pending = {},                        -- spawn requestId -> spawn plan
    pendingCount = 0,
    chain = {}, chainCount = 0,          -- queued chain links
    nextCleanup = 0,

    ownStandId = nil, ownParts = nil, standReq = nil, spawnTried = false,
    standParts = {},                     -- every entity id belonging to our body
    core = nil,                          -- the body part we read / move (has physics)
    nextHeartbeat = 0, started = false,
    ai = { mode = "idle", untilT = 0, dir = 1, wanderX = nil, stuck = 0, regardId = nil },
    topTarget = nil, topThreat = 0,
    aliasOk = {},                        -- alias -> true/false cache
}

---------------------------------------------------------------------
-- 3. INPUTS (wiring). All sub-tables may be missing in edge cases.
---------------------------------------------------------------------
local function inputTable(kind)
    if type(inputs) ~= "table" then return nil end
    local t = inputs[kind]
    if type(t) ~= "table" then return nil end
    return t
end

local function readEntityArray(name)
    local set = {}
    local arr = inputTable("array_entity")
    arr = arr and arr[name]
    local n = seqLen(arr)
    for i = 1, n do
        local id = idOf(arr[i])
        if id then set[rootIdOf(id)] = true end
    end
    return set
end

local function powerInput()
    local t = inputTable("num")
    local v = t and t[CONFIG.POWER_INPUT]
    -- An unset number input reads 0 in-game; only a positive value counts.
    if type(v) == "number" and v > 0 then return v end
    return 1.0
end

---------------------------------------------------------------------
-- 4. STAND BINDING
--    Finds the Stand's body, subscribes to its collisions (to detect
--    anything touching / attacking it) and keeps it upright.
---------------------------------------------------------------------
local onStandCollision -- forward declaration

local function unbindStand()
    local reg = (type(shared) == "table") and shared.wonder_of_u_bodies
    if type(reg) == "table" and S.standId then reg[S.standId] = nil end
    for i = 1, #S.collisionSubs do
        local sub = S.collisionSubs[i]
        pcall(sub.e.unsubscribeCollisionEnter, sub.e, sub.cb)
    end
    S.collisionSubs = {}
    if type(reg) == "table" then
        for id in pairs(S.standParts) do reg[id] = nil end
    end
    S.standParts = {}
    S.stand, S.standId, S.core = nil, nil, nil
end

-- Every chip registers its body in the inter-chip `shared` table, so several
-- Wonder of U melons never treat each other as pursuers.
local function standRegistry()
    if type(shared) ~= "table" then return nil end
    if type(shared.wonder_of_u_bodies) ~= "table" then shared.wonder_of_u_bodies = {} end
    return shared.wonder_of_u_bodies
end

-- Is this id (or its root) part of OUR body?
local function isOwnPart(id)
    return id ~= nil and (id == S.standId or S.standParts[id] == true)
end

-- extraIds: ids returned by OnSpawned (all the spawned body parts)
local function bindStand(e, extraIds)
    unbindStand()
    local rid = rootIdOf(e._id)
    local root = Entity(rid)
    S.stand, S.standId = root, rid
    S.homeX = nil

    -- Collect every part: root, its children, the wired entity, spawned ids.
    local parts, seen = {}, {}
    local function add(id)
        if id and id ~= 0 and id ~= -1 and not seen[id] then
            seen[id] = true
            parts[#parts + 1] = Entity(id)
        end
    end
    add(rid); add(e._id)
    if type(extraIds) == "table" then
        for i = 1, #extraIds do add(extraIds[i]) end
    end
    -- walk the whole ragdoll tree (getChildren only returns direct children)
    local qi = 1
    while qi <= #parts and #parts < 48 do
        local ch = call(parts[qi], "getChildren")
        for i = 1, min(seqLen(ch), 32) do add(idOf(ch[i])) end
        qi = qi + 1
    end
    S.standPartList = parts
    S.chipKey = rid          -- owner key for the texture carriers this chip claims

    -- The heaviest part with a position becomes the "core" we steer.
    local bestMass = -1
    local reg = standRegistry()
    for i = 1, #parts do
        local p = parts[i]
        S.standParts[p._id] = true
        S.targets[p._id] = nil
        S.classCache[p._id] = "skip"
        if reg then reg[p._id] = true end
        local m = call(p, "getMass")
        if type(m) == "number" and m > bestMass and getPos(p) then
            bestMass, S.core = m, p
        end
    end
    if S.core == nil then S.core = e end

    if CONFIG.KEEP_UPRIGHT then pcall(S.core.freezeRotation, S.core, 1) end

    -- Any touch on any part counts as contact.
    for i = 1, min(#parts, 16) do
        local p = parts[i]
        local ok, cb = pcall(p.subscribeCollisionEnter, p, function(other, selfE, nx, ny)
            local ok2, err = pcall(onStandCollision, other)
            if not ok2 then reportError("collision", err, S.t) end
        end)
        if ok and cb then S.collisionSubs[#S.collisionSubs + 1] = { e = p, cb = cb } end
    end
    if S.skinBind then pcall(S.skinBind, parts) end
    log("[WoU] Wonder of U bound: body " .. tostring(rid) .. ", " .. #parts
        .. " parts, core " .. tostring(S.core._id) .. " (" .. lowerName(root) .. ")")
end

-- Find the creature mod's spawn alias. spawn.getMods() returns entries
-- formatted "DisplayName|alias".

---------------------------------------------------------------------
-- SKIN: your textures drawn on the body (sprite carriers in the save)
---------------------------------------------------------------------
-- slot -> texture file, the melon part it covers, texture size in pixels
local SKIN_SLOTS = {
    { tex = "head",         part = "Head",       w = 50, h = 35 },
    { tex = "upper_torso",  part = "UpperBody",  w = 30, h = 36 },
    { tex = "middle_torso", part = "MiddleBody", w = 30, h = 26 },
    { tex = "lower_torso",  part = "LowerBody",  w = 27, h = 24 },
    { tex = "upper_leg",    part = "LegF",       w = 27, h = 38 },
    { tex = "upper_leg",    part = "LegB",       w = 27, h = 38 },
    { tex = "lower_leg",    part = "LowerLegF",  w = 30, h = 50 },
    { tex = "lower_leg",    part = "LowerLegB",  w = 30, h = 50 },
    { tex = "foot",         part = "FootF",      w = 29, h = 21 },
    { tex = "foot",         part = "FootB",      w = 29, h = 21 },
    { tex = "upper_arm",    part = "ArmF",       w = 28, h = 40 },
    { tex = "upper_arm",    part = "ArmB",       w = 28, h = 40 },
    { tex = "forearm",      part = "LowerArmF",  w = 36, h = 55 },
    { tex = "forearm",      part = "LowerArmB",  w = 36, h = 55 },
}
local TEXEL = 1 / 51.1        -- world units per texture pixel at scale 1
local SK = {
    car = {},                 -- slot -> { e, id, baseLayer, baseOrder, sx, sy, x, y, a }
    nCar = 0, order2slot = {},
    part = {},                -- slot -> Entity of the melon part
    list = nil, li = 0, passes = 0, done = false,
    trim = {}, trimI = 0,
    nextRefresh = 0, logged = false,
}
for i = 1, #SKIN_SLOTS do SK.order2slot[CONFIG.SKIN_FIRST_ORDER + (i - 1) * 10] = i end

local function skinClaims()
    if type(shared) ~= "table" then return {} end
    if type(shared.wou_skin_claims) ~= "table" then shared.wou_skin_claims = {} end
    return shared.wou_skin_claims
end
local function partName(e) return tostring(call(e, "getName") or "") end

-- queue every part of a carrier except its Head for deletion
local function queueTrim(head)
    local rid = idOf(call(head, "getRoot")) or head._id
    local stack, seen = { Entity(rid) }, {}
    if rid ~= head._id then stack[2] = head end
    while #stack > 0 and #SK.trim < 400 do
        local p = table.remove(stack)
        if p and not seen[p._id] then
            seen[p._id] = true
            -- keep the Head (shows the sprite) and the ragdoll root; delete the rest
            if p._id ~= head._id and p._id ~= rid then SK.trim[#SK.trim + 1] = p end
            local ch = call(p, "getChildren")
            for k = 1, min(seqLen(ch), 32) do
                local c = toEntity(ch[k])
                if c then stack[#stack + 1] = c end
            end
        end
    end
end

local function tryCarrier(v)
    local e = toEntity(v)
    if not e or S.standParts[e._id] then return end
    if partName(e) ~= "Head" then return end
    local layer, order = call(e, "getSortingLayer")
    if type(order) ~= "number" then return end
    local slot = SK.order2slot[floor(order + 0.5)]
    if not slot or SK.car[slot] then return end
    local claims = skinClaims()
    local owner = claims[e._id]
    if owner ~= nil and owner ~= S.chipKey and isValid(Entity(owner)) then return end
    claims[e._id] = S.chipKey
    pcall(e.freeze, e, 1); pcall(e.setCollisionEnabled, e, 0)
    pcall(e.setDraggable, e, 0); pcall(e.setVisible, e, 0)
    SK.car[slot] = { e = e, baseLayer = (type(layer) == "string" and layer ~= "") and layer or "Default",
                     baseOrder = floor(order + 0.5) }
    SK.nCar = SK.nCar + 1
    queueTrim(e)
end

-- find the carriers a few hundred entities per tick
local function skinScan()
    if SK.done then return end
    if not SK.list then
        local ok, l = false, nil
        if entity and entity.findAll then ok, l = pcall(entity.findAll) end
        if (not ok or type(l) ~= "table") and entity and entity.all_id then ok, l = pcall(entity.all_id) end
        if not ok or type(l) ~= "table" then SK.done = true; return end
        SK.list, SK.li, SK.passes = l, 0, SK.passes + 1
    end
    local n = 0
    while n < CONFIG.SKIN_SCAN_PER_TICK do
        local v = SK.list[SK.li + 1]
        if v == nil then break end
        SK.li = SK.li + 1; n = n + 1
        pcall(tryCarrier, v)
        if SK.nCar >= #SKIN_SLOTS then break end
    end
    if SK.nCar >= #SKIN_SLOTS or SK.list[SK.li + 1] == nil then
        SK.list = nil
        if SK.nCar >= #SKIN_SLOTS or SK.passes >= 2 then
            SK.done = true
            log("[WoU] skin: " .. SK.nCar .. "/" .. #SKIN_SLOTS .. " texture carriers found"
                .. (SK.nCar == 0 and " (none in the world: the body keeps its normal look)" or ""))
            if SK.nCar == 0 and CONFIG.SKIN_HIDE_BODY then
                for i = 1, #(S.standPartList or {}) do
                    local p = S.standPartList[i]; pcall(p.setVisible, p, 1)
                end
            end
        end
    end
end

-- match carriers to the melon's parts by name and work out sprite sizes
function S.skinBind(parts)
    SK.part = {}
    if not CONFIG.SKIN_ENABLED then return end
    local byName = {}
    for i = 1, #parts do byName[partName(parts[i])] = parts[i] end
    local missing = {}
    for slot, d in ipairs(SKIN_SLOTS) do
        local p = byName[d.part]
        if p then
            SK.part[slot] = p
            local scale = CONFIG.SKIN_NATIVE_SCALE
            if CONFIG.SKIN_FIT == "height" then
                local ok, _, _, bw, bh = pcall(p.getBounds, p)
                if ok and type(bh) == "number" and bh > 0.02 then
                    local fit = bh / (d.h * TEXEL)
                    if fit > 0.15 and fit < 6 then scale = fit end
                end
            end
            d.scale = scale * CONFIG.SKIN_SIZE
        else
            missing[#missing + 1] = d.part
        end
    end
    if #missing > 0 then
        local names = {}
        for i = 1, min(#parts, 20) do names[#names + 1] = partName(parts[i]) end
        log("[WoU] skin: no part named " .. table.concat(missing, ", ")
            .. ". Body parts are: " .. table.concat(names, ", "))
    end
    if CONFIG.SKIN_HIDE_BODY and CONFIG.SKIN_ENABLED then
        for i = 1, #parts do pcall(parts[i].setVisible, parts[i], 0) end
    end
end

-- draw: every carrier follows its part (position, angle, facing, draw order)
local function skinDraw()
    -- delete the carriers' unused parts, a few per tick
    local k = 0
    while SK.trimI < #SK.trim and k < 20 do
        SK.trimI = SK.trimI + 1; k = k + 1
        local p = SK.trim[SK.trimI]
        if p and isValid(p) then pcall(p.delete, p) end
    end
    local refresh = S.t >= SK.nextRefresh
    if refresh then SK.nextRefresh = S.t + 0.5 end
    for slot, c in pairs(SK.car) do
        local p = SK.part[slot]
        if not isValid(c.e) then
            SK.car[slot] = nil; SK.nCar = SK.nCar - 1
        elseif p and isValid(p) then
            local d = SKIN_SLOTS[slot]
            local x, y = getPos(p)
            if x then
                local a = call(p, "getAngle")
                if refresh then
                    -- mirrored part (facing the other way) -> mirrored sprite
                    local psx = call(p, "getScale")
                    local flip = (type(psx) == "number" and psx < 0) and -1 or 1
                    local sx, sy = (d.scale or 1) * flip, d.scale or 1
                    if c.sx ~= sx or c.sy ~= sy then c.sx, c.sy = sx, sy; pcall(c.e.setScale, c.e, sx, sy) end
                    -- same draw order as the part it covers (back limbs behind)
                    local ln, ord = call(p, "getSortingLayer")
                    if type(ord) == "number" and c.ord ~= ord then
                        c.ord = ord
                        pcall(c.e.setSortingLayer, c.e, (type(ln) == "string" and ln ~= "") and ln or "Default", ord)
                    end
                    pcall(c.e.setVisible, c.e, 1)
                    if CONFIG.SKIN_HIDE_BODY then pcall(p.setVisible, p, 0) end
                end
                pcall(c.e.setPosition, c.e, x, y)
                if type(a) == "number" then pcall(c.e.setAngle, c.e, a) end
            end
        elseif refresh then
            pcall(c.e.setVisible, c.e, 0)   -- part gone (cut off): hide its sprite
        end
    end
end

-- put the carriers back as they were saved (so a saved world finds them again)
local function skinRelease()
    local claims = skinClaims()
    for slot, c in pairs(SK.car) do
        if isValid(c.e) then
            pcall(c.e.setVisible, c.e, 0)
            pcall(c.e.setSortingLayer, c.e, c.baseLayer, c.baseOrder)
        end
        claims[c.e._id] = nil
    end
end

function S.skinTick()
    if not CONFIG.SKIN_ENABLED then return end
    skinScan()
    skinDraw()
end
S.skinRelease = skinRelease

local function findModAlias()
    local want = string.lower(CONFIG.MOD_NAME)
    if spawn and spawn.getMods then
        local ok, list = pcall(spawn.getMods)
        if ok and type(list) == "table" then
            for i = 1, seqLen(list) do
                local entry = tostring(list[i])
                local display, alias = string.match(entry, "^(.-)|([^|]+)$")
                display, alias = display or entry, alias or entry
                if string.lower(display) == want or string.lower(alias) == want then
                    return alias
                end
            end
            if spawn.getModsString then
                local ok2, str = pcall(spawn.getModsString, ", ")
                if ok2 then log("[WoU] mod '" .. CONFIG.MOD_NAME .. "' not found. Installed mods: " .. tostring(str)) end
            end
        end
    end
    return CONFIG.MOD_NAME
end

-- Ask the game to spawn this chip's own body (once).
local function requestOwnStand()
    if S.spawnTried or S.standReq ~= nil then return end
    S.spawnTried = true
    local x, y = 0, 0
    if camera and camera.getPosition then
        local ok, cx, cy = pcall(camera.getPosition)
        if ok and type(cx) == "number" and type(cy) == "number" then x, y = cx, cy end
    end
    x, y = x + CONFIG.SPAWN_OFFSET[1], y + CONFIG.SPAWN_OFFSET[2]
    local ok, req, alias
    if CONFIG.BODY_SOURCE == "mod" then
        if not (spawn and spawn.createMod) then
            log("[WoU] spawn.createMod is not available in this game version.")
            return
        end
        alias = findModAlias()
        ok, req = pcall(spawn.createMod, alias, x, y)
    else
        if not (spawn and spawn.create) then
            log("[WoU] spawn.create is not available in this game version.")
            return
        end
        alias = CONFIG.BODY_ALIAS
        ok, req = pcall(spawn.create, alias, x, y)
    end
    if ok and req ~= nil then
        S.standReq = req
        log("[WoU] spawning body '" .. tostring(alias) .. "'")
    else
        log("[WoU] could not spawn '" .. tostring(alias) .. "': " .. tostring(req))
    end
end

local function resolveStand()
    -- 1) an entity wired into the `stand` input always wins
    local t = inputTable("entity")
    local e = t and toEntity(t[CONFIG.STAND_INPUT])
    if e ~= nil and not isValid(e) then e = nil end

    -- 2) the body this chip spawned itself
    if e == nil and S.ownStandId ~= nil then
        local own = Entity(S.ownStandId)
        if isValid(own) then
            e = own
        else
            S.ownStandId = nil
            if CONFIG.RESPAWN_IF_LOST then S.spawnTried = false end
        end
    end

    -- 3) the textured body that came with the save (tagged by sorting order)
    if e == nil and CONFIG.BODY_TAG ~= 0 and not S.tagDone then
        S.tag = S.tag or { li = 0 }
        local T = S.tag
        if not T.list then
            local ok, l = false, nil
            if entity and entity.findAll then ok, l = pcall(entity.findAll) end
            if (not ok or type(l) ~= "table") and entity and entity.all_id then ok, l = pcall(entity.all_id) end
            if not ok or type(l) ~= "table" then S.tagDone = true else T.list = l end
        end
        local reg = (type(shared) == "table") and shared.wonder_of_u_bodies or nil
        local n = 0
        while T.list and n < CONFIG.BODY_SCAN_PER_TICK do
            local v = T.list[T.li + 1]
            if v == nil then S.tagDone = true; break end
            T.li, n = T.li + 1, n + 1
            local c = toEntity(v)
            if c and isValid(c) then
                local ok, _, o = pcall(c.getSortingLayer, c)
                if ok and type(o) == "number" and o >= CONFIG.BODY_TAG - 10 and o <= CONFIG.BODY_TAG + 10 then
                    local rid = rootIdOf(c._id)
                    if not (reg and reg[rid] and reg[rid] ~= S.chipKey) then
                        S.ownStandId = rid
                        if type(shared) == "table" then
                            shared.wonder_of_u_bodies = shared.wonder_of_u_bodies or {}
                            shared.wonder_of_u_bodies[rid] = S.chipKey or true
                        end
                        log("[WoU] found the textured body from the save: entity " .. tostring(rid))
                        e = Entity(rid); S.tagDone = true
                        break
                    end
                end
            end
        end
        if S.tagDone and e == nil then log("[WoU] no textured body in the save: spawning a plain one") end
        if e == nil and not S.tagDone then return false end
    end

    -- 4) spawn one from the creature mod
    if e == nil and CONFIG.SPAWN_MODE then requestOwnStand() end

    -- 4) optional: find by name
    if e == nil and CONFIG.STAND_FALLBACK_NAME ~= "" and entity and entity.find then
        local ok, id = pcall(entity.find, CONFIG.STAND_FALLBACK_NAME)
        if ok then e = toEntity(id) end
        if e ~= nil and not isValid(e) then e = nil end
    end

    if e == nil then
        if S.stand then unbindStand() end
        return false
    end
    local rid = rootIdOf(e._id)
    if rid ~= S.standId then
        bindStand(e, (S.ownStandId ~= nil and rid == S.ownStandId) and S.ownParts or nil)
    end
    return S.stand ~= nil
end

---------------------------------------------------------------------
-- 5. LIVING vs INANIMATE CLASSIFICATION
--    Cached per root id. Living = name keyword (+ ragdoll parts for
--    ambiguous names). Everything else is a potential environmental prop.
---------------------------------------------------------------------
local function classify(rid)
    if S.extra[rid] then return "living" end
    local cached = S.classCache[rid]
    if cached then return cached end

    local e = Entity(rid)
    local name = lowerName(e)
    local result = "prop"

    local reg = (type(shared) == "table") and shared.wonder_of_u_bodies
    if type(reg) == "table" and reg[rid] then
        return "skip"     -- another chip's Wonder of U (not cached: may change)
    end
    if containsAny(name, CONFIG.OTHER_STANDS_KEYWORDS) then
        result = "skip"   -- another Wonder of U: neither target nor prop
    elseif containsAny(name, CONFIG.NOT_LIVING_KEYWORDS) then
        result = "prop"
    elseif containsAny(name, CONFIG.STRONG_LIVING_KEYWORDS) then
        result = "living"
    elseif containsAny(name, CONFIG.WEAK_LIVING_KEYWORDS)
        and childCount(e) >= CONFIG.MIN_LIVING_PARTS then
        result = "living"
    elseif CONFIG.HEALTH_COUNTS_AS_LIVING then
        local hp = call(e, "getHealth")
        if type(hp) == "number" and hp > 0 then result = "living" end
    end

    if result == "prop" then
        if containsAny(name, CONFIG.PROP_EXCLUDE_KEYWORDS) then
            result = "skip"
        else
            local m = call(e, "getMass")
            if type(m) ~= "number" or m < CONFIG.PROP_MIN_MASS or m > CONFIG.PROP_MAX_MASS then
                result = "skip"
            end
        end
    end

    -- Bounded cache: reset when it grows large (ids are recycled by the game).
    if S.classCacheSize > 2000 then S.classCache, S.classCacheSize = {}, 0 end
    S.classCache[rid] = result
    S.classCacheSize = S.classCacheSize + 1
    return result
end

local function newTarget(rid)
    return {
        id = rid, e = Entity(rid),
        x = 0, y = 0, vx = 0, vy = 0, d = 1e9, tier = nil,
        score = 0, marked = false, engaged = false,
        nextCalamity = 0, nextRefresh = 0, hpSeenAlive = false,
    }
end

---------------------------------------------------------------------
-- 6. INCREMENTAL WORLD SCAN
--    Instead of looping over every entity every tick, one sweep is spread
--    over several ticks (SCAN_BATCH ids per tick), once per SCAN_INTERVAL.
---------------------------------------------------------------------
local function scanStep()
    local sc = S.scan
    if sc.ids == nil then
        if S.t < sc.nextAt then return end
        if not (entity and entity.all_id) then return end
        local ok, ids = pcall(entity.all_id)
        if not ok or type(ids) ~= "table" then
            sc.nextAt = S.t + CONFIG.SCAN_INTERVAL
            return
        end
        sc.ids, sc.n, sc.idx = ids, seqLen(ids), 1
        sc.seen, sc.living, sc.props, sc.propCount = {}, {}, {}, 0
        S.ignore = readEntityArray(CONFIG.IGNORE_INPUT)
        S.extra = readEntityArray(CONFIG.EXTRA_TARGETS_INPUT)
    end

    local last = min(sc.n, sc.idx + CONFIG.SCAN_BATCH - 1)
    for i = sc.idx, last do
        local id = idOf(sc.ids[i])
        if id then
            local rid = rootIdOf(id)
            if not sc.seen[rid] then
                sc.seen[rid] = true
                if not isOwnPart(rid) and not isOwnPart(id) and not S.ignore[rid] and not S.hazards[rid] then
                    local cls = classify(rid)
                    if cls == "living" then
                        sc.living[rid] = true
                    elseif cls == "prop" and sc.propCount < CONFIG.PROP_CACHE_MAX then
                        sc.propCount = sc.propCount + 1
                        sc.props[sc.propCount] = rid
                    end
                end
            end
        end
    end
    sc.idx = last + 1

    if sc.idx > sc.n then
        -- Sweep finished: commit results.
        for rid in pairs(sc.living) do
            if not S.targets[rid] then S.targets[rid] = newTarget(rid) end
        end
        for rid in pairs(S.extra) do
            if not isOwnPart(rid) and not S.targets[rid] then S.targets[rid] = newTarget(rid) end
        end
        for rid, _ in pairs(S.targets) do
            if not sc.living[rid] and not S.extra[rid] then S.targets[rid] = nil end
        end
        S.props, S.propCount = sc.props, sc.propCount
        sc.ids, sc.seen, sc.living, sc.props = nil, nil, nil, nil
        sc.nextAt = S.t + CONFIG.SCAN_INTERVAL
    end
end

---------------------------------------------------------------------
-- 7. DISTANCE TIERS & INTENSITY
---------------------------------------------------------------------
local function tierFor(d)
    local tiers, found = CONFIG.TIERS, nil
    for i = 1, #tiers do
        if d <= tiers[i].radius then found = i end
    end
    return found -- nil = outside FAR radius
end

-- Continuous intensity: tier multiplier * proximity ramp * pursuit * power
local function intensityFor(T)
    local tier = CONFIG.TIERS[T.tier]
    local outer = tier.radius
    local inner = 0
    if CONFIG.TIERS[T.tier + 1] then inner = CONFIG.TIERS[T.tier + 1].radius end
    local span = max(0.001, outer - inner)
    local ramp = 1 + CONFIG.PROXIMITY_GAIN * clamp((outer - T.d) / span, 0, 1)
    local pursuit = 0.5 + T.score            -- 0.85 .. 1.5
    return tier.mult * ramp * pursuit * CONFIG.GLOBAL_MULTIPLIER * S.power
end

---------------------------------------------------------------------
-- 8. PURSUIT DETECTION
--    score rises when a living thing closes distance, lingers in personal
--    space, touches the Stand or throws something at it. It decays when the
--    target stops. Once "marked", the calamity sticks (slower decay).
---------------------------------------------------------------------
local function updateTarget(T, dt)
    -- Far targets are refreshed less often (efficiency).
    if T.d > CONFIG.AWARENESS_RADIUS * 1.5 and S.t < T.nextRefresh then return true end
    T.nextRefresh = S.t + CONFIG.FAR_UPDATE_INTERVAL

    if not isValid(T.e) then return false end
    local x, y = getPos(T.e)
    if not x then return false end

    if CONFIG.IGNORE_DEAD then
        local hp = call(T.e, "getHealth")
        if type(hp) == "number" then
            if hp > 0 then T.hpSeenAlive = true
            elseif T.hpSeenAlive then return false end -- it died: calamity ends
        end
    end

    local vx, vy = getVel(T.e)
    T.x, T.y, T.vx, T.vy = x, y, vx, vy

    local dx, dy = S.standX - x, S.standY - y
    local d = sqrt(dx * dx + dy * dy)
    T.d = d
    T.tier = tierFor(d)

    local gaining = false
    if d < CONFIG.AWARENESS_RADIUS and d > 0.001 then
        -- Closing speed: the TARGET's own velocity toward the Stand. (Using
        -- relative velocity would blame bystanders the Stand walks toward.)
        local closing = (vx * dx + vy * dy) / d
        if closing > CONFIG.PURSUIT_MIN_SPEED then
            local k = clamp(closing / CONFIG.PURSUIT_REF_SPEED, 0, 2.5)
            T.score = T.score + CONFIG.PURSUIT_GAIN * k * dt
            gaining = true
        end
        -- Lingering only counts if the target isn't backing off and the
        -- Stand isn't the one walking into it.
        local standApproach = -(S.standVX * dx + S.standVY * dy) / d
        if d < CONFIG.PERSONAL_SPACE and closing > -0.2 and standApproach < 0.3 then
            T.score = T.score + CONFIG.LINGER_GAIN * dt
            gaining = true
        end
    end
    if not gaining then
        local decay = T.marked and CONFIG.MARKED_DECAY or CONFIG.SCORE_DECAY
        T.score = T.score - decay * dt
    end
    T.score = clamp(T.score, 0, 1.0)

    if not T.marked and T.score >= CONFIG.MARK_THRESHOLD then
        T.marked = true
        S.ai.regardId = T.id   -- the Stand stops and regards its new pursuer
        dbg("marked target", T.id, "d=", floor(d * 10) / 10)
    elseif T.marked and T.score <= CONFIG.UNMARK_THRESHOLD then
        T.marked = false
        dbg("released target", T.id)
    end
    return true
end

-- Something touched the Stand.
onStandCollision = function(other)
    local oid = idOf(other)
    if not oid then return end
    local rid = rootIdOf(oid)
    if isOwnPart(rid) or isOwnPart(oid) then return end
    -- Our own accidents brushing past the Stand are not anybody's attack.
    if S.hazards[rid] or (S.launched[rid] and S.launched[rid] > S.t) then return end

    local T = S.targets[rid]
    if T == nil and classify(rid) == "living" then
        T = newTarget(rid)
        S.targets[rid] = T
    end
    if T then
        -- Direct contact = clear hostile intent.
        T.score = max(T.score, CONFIG.CONTACT_SCORE)
        T.marked = true
        T.nextCalamity = min(T.nextCalamity, S.t + 0.2)
        dbg("contact by", rid)
        return
    end

    -- A fast non-living object (thrown weapon, projectile): blame the
    -- nearest living thing that could have thrown it.
    local e = Entity(rid)
    local vx, vy = getVel(e)
    if vx * vx + vy * vy < CONFIG.THROWN_SPEED * CONFIG.THROWN_SPEED then return end
    local best, bestD = nil, CONFIG.THROW_BLAME_RADIUS
    for _, C in pairs(S.targets) do
        if C.d < bestD then best, bestD = C, C.d end
    end
    if best then
        best.score = max(best.score, CONFIG.CONTACT_SCORE)
        best.marked = true
        best.nextCalamity = min(best.nextCalamity, S.t + 0.3)
        dbg("thrown object blamed on", best.id)
    end
end

---------------------------------------------------------------------
-- 9. SPAWNED HAZARDS (requests, OnSpawned, cleanup)
---------------------------------------------------------------------
local function aliasExists(alias)
    local c = S.aliasOk[alias]
    if c ~= nil then return c end
    local ok = true
    if spawn and spawn.existsByAlias then
        local okc, r = pcall(spawn.existsByAlias, alias)
        ok = okc and truthy(r)
    end
    S.aliasOk[alias] = ok
    return ok
end

local function pickAlias(list)
    -- try a few random picks, skipping aliases the game does not know
    for _ = 1, 4 do
        local a = pick(list)
        if a and aliasExists(a) then return a end
    end
    return nil
end

local function canSpawn()
    return spawn ~= nil and spawn.create ~= nil
        and (S.hazardCount + S.pendingCount) < CONFIG.MAX_ACTIVE_HAZARDS
end

-- Queue a spawn; `plan` is applied in OnSpawned once the object exists.
local function requestSpawn(alias, x, y, angle, plan)
    local ok, req
    if angle and spawn.createWithAngle then
        ok, req = pcall(spawn.createWithAngle, alias, x, y, angle)
    else
        ok, req = pcall(spawn.create, alias, x, y)
    end
    if not ok or req == nil then
        reportError("spawn " .. tostring(alias), req, S.t)
        return false
    end
    plan.alias = alias
    plan.expire = S.t + 5.0 -- pending timeout
    S.pending[req] = plan
    S.pendingCount = S.pendingCount + 1
    return true
end

local function registerHazard(e)
    local id = idOf(e)
    if not id or S.hazards[id] then return end
    S.hazards[id] = { e = e, expire = S.t + CONFIG.HAZARD_LIFETIME }
    S.hazardCount = S.hazardCount + 1
    S.classCache[id] = "skip"
end

local function deleteHazard(id, h)
    if isValid(h.e) then
        if not pcall(h.e.delete, h.e) and spawn and spawn.destroy then
            pcall(spawn.destroy, id)
        end
    end
    S.hazards[id] = nil
    S.hazardCount = S.hazardCount - 1
end

local function cleanup(force)
    if not force and S.t < S.nextCleanup then return end
    S.nextCleanup = S.t + 0.5
    for id, h in pairs(S.hazards) do
        if force or S.t >= h.expire or not isValid(h.e) then deleteHazard(id, h) end
    end
    for id, untilT in pairs(S.launched) do
        if S.t >= untilT then S.launched[id] = nil end
    end
    for req, p in pairs(S.pending) do
        if force or S.t >= p.expire then
            S.pending[req] = nil
            S.pendingCount = S.pendingCount - 1
        end
    end
end

-- Engine callback: spawned objects now exist.
function OnSpawned(requestId, entities, reason)
    local ok, err = pcall(function()
        -- This chip's own Wonder of U body?
        if S.standReq ~= nil and requestId == S.standReq then
            S.standReq = nil
            local n = (type(entities) == "table") and seqLen(entities) or 0
            if n == 0 then
                log("[WoU] body spawn failed: " .. tostring(reason))
                return
            end
            local ids = {}
            for i = 1, n do ids[#ids + 1] = idOf(entities[i]) end
            local first = toEntity(entities[1])
            if first then
                S.ownStandId = rootIdOf(first._id)
                S.ownParts = ids
                log("[WoU] body spawned: entity " .. tostring(S.ownStandId)
                    .. " (" .. n .. " parts)")
            end
            return
        end
        local plan = S.pending[requestId]
        if not plan then return end
        S.pending[requestId] = nil
        S.pendingCount = S.pendingCount - 1
        if type(entities) ~= "table" then
            if reason then S.aliasOk[plan.alias] = false end
            dbg("spawn failed", plan.alias, tostring(reason))
            return
        end
        for i = 1, seqLen(entities) do
            local e = toEntity(entities[i])
            if e then
                registerHazard(e)
                if plan.vx or plan.vy then setVel(e, plan.vx or 0, plan.vy or 0) end
                if plan.spin then pcall(e.setAngularVelocity, e, plan.spin) end
                if plan.ignite then pcall(e.ignite, e) end
            end
        end
    end)
    if not ok then reportError("OnSpawned", err, S.t) end
end

---------------------------------------------------------------------
-- 10. CALAMITY HELPERS
---------------------------------------------------------------------
-- Pick where to drop something: lead the target by its velocity, miss by an
-- amount that shrinks the closer it is to the Stand, never onto the Stand.
local function aimPoint(T, leadTime)
    local acc = CONFIG.TARGET_ACCURACY[T.tier] or 0.5
    local miss = CONFIG.DROP_SPREAD * (1 - acc)
    local x = T.x + T.vx * leadTime + (rnd() * 2 - 1) * miss
    local side = sign(T.x - S.standX)
    if abs(x - S.standX) < CONFIG.HAZARD_STAND_CLEARANCE then
        x = S.standX + side * CONFIG.HAZARD_STAND_CLEARANCE
    end
    return x
end

-- Height to drop from: above the camera view if we can read it (so things
-- "come from somewhere" instead of appearing in mid-air), else tier height.
local function dropY(T)
    local h = T.y + CONFIG.DROP_HEIGHT[T.tier]
    if CONFIG.SPAWN_ABOVE_CAMERA and camera and camera.getPosition and camera.getZoom then
        local ok1, _, cy = pcall(camera.getPosition)
        local ok2, z = pcall(camera.getZoom)
        if ok1 and ok2 and type(cy) == "number" and type(z) == "number" and z > 0 then
            local top = cy + z + 1.0  -- orthographic half-height + margin
            -- Only use it if it doesn't make the fall absurdly long.
            if top > h and top - T.y < CONFIG.DROP_HEIGHT[1] * 1.6 then h = top end
        end
    end
    return h
end

local function fallTime(h, v0)
    -- solve h = v0 t + g t^2 / 2  (v0 downward, positive)
    local g = CONFIG.GRAVITY
    return (-v0 + sqrt(v0 * v0 + 2 * g * max(0, h))) / g
end

local function dropOn(T, sev, list, extraPlan)
    if not canSpawn() then return false end
    local alias = pickAlias(list)
    if not alias then return false end
    local y = dropY(T)
    local v0 = CONFIG.DROP_SPEED[T.tier] * min(sev, CONFIG.MAX_SEVERITY) / 2 + CONFIG.DROP_SPEED[T.tier] / 2
    local x = aimPoint(T, fallTime(y - T.y, v0))
    local plan = { vx = 0, vy = -v0, spin = (rnd() * 2 - 1) * CONFIG.LAUNCH_SPIN }
    if extraPlan then for k, v in pairs(extraPlan) do plan[k] = v end end
    return requestSpawn(alias, x, y, rnd() * 360, plan)
end

-- Nearest cached prop within reach of the target (not the target itself).
local function nearbyProp(T, reach)
    local best, bestD2 = nil, reach * reach
    for i = 1, S.propCount do
        local rid = S.props[i]
        if rid ~= T.id and not isOwnPart(rid) and not S.hazards[rid] then
            local e = Entity(rid)
            local x, y = getPos(e)
            if x then
                local dx, dy = x - T.x, y - T.y
                local d2 = dx * dx + dy * dy
                if d2 < bestD2 and d2 > 0.04 then best, bestD2 = e, d2 end
            end
        end
    end
    return best
end

-- Ballistic launch of an existing object at the target (leads the target).
local function launchAt(e, T, sev)
    local x, y = getPos(e)
    if not x then return false end
    local dist = sqrt((T.x - x) ^ 2 + (T.y - y) ^ 2)
    local speed = clamp(CONFIG.LOOSE_SPEED * sev, 2, CONFIG.LOOSE_MAX_SPEED)
    local t = clamp(dist / speed, 0.25, 2.0)
    local acc = CONFIG.TARGET_ACCURACY[T.tier] or 0.5
    local tx = T.x + T.vx * t + (rnd() * 2 - 1) * (1 - acc) * 1.5
    local ty = T.y + T.vy * t * 0.5
    local g = CONFIG.GRAVITY
    local vx = (tx - x) / t
    local vy = (ty - y) / t + 0.5 * g * t
    setVel(e, vx, vy)
    pcall(e.setAngularVelocity, e, (rnd() * 2 - 1) * CONFIG.LAUNCH_SPIN)
    S.launched[e._id] = S.t + 4.0
    return true
end

-- A random part (limb) of the target, or its root.
local function randomPart(T)
    local ch = call(T.e, "getChildren")
    local n = seqLen(ch)
    if n > 0 then
        local c = toEntity(ch[rnd(1, n)])
        if c and isValid(c) then return c end
    end
    return T.e
end

---------------------------------------------------------------------
-- 11. THE CALAMITIES
--     Each returns true if it actually happened. None of them come "from"
--     the Stand: they are slips, loose objects, falling debris, fires.
---------------------------------------------------------------------
local CALAMITY = {}

-- Footing gives way: a limb slides out, the body twists and falls.
CALAMITY.stumble = function(T, sev)
    local part = randomPart(T)
    local vx, vy = getVel(part)
    local dir = (abs(T.vx) > 0.3) and sign(T.vx) or (rnd() < 0.5 and -1 or 1)
    local dv = CONFIG.STUMBLE_DV * min(sev, CONFIG.MAX_SEVERITY)
    setVel(part, vx + dir * dv, vy + dv * 0.25)
    pcall(T.e.setAngularVelocity, T.e, -dir * CONFIG.STUMBLE_SPIN * min(sev, CONFIG.MAX_SEVERITY))
    return true
end

-- Something already lying in the world "comes loose" and rolls / flies into them.
CALAMITY.loose_object = function(T, sev)
    local p = nearbyProp(T, CONFIG.PROP_REACH)
    if not p then return false end
    return launchAt(p, T, sev)
end

-- Light debris (bricks, stones, plates) falls from above.
CALAMITY.falling_light = function(T, sev)
    return dropOn(T, sev, CONFIG.LIGHT_DEBRIS)
end

-- Heavy things (weights, crates, barrels) fall from above.
CALAMITY.heavy_fall = function(T, sev)
    return dropOn(T, sev, CONFIG.HEAVY_DEBRIS)
end

-- Glass falls and shatters on them.
CALAMITY.shatter = function(T, sev)
    return dropOn(T, sev * 1.2, CONFIG.SHARP_DEBRIS)
end

-- A spinning blade drops — only when they are close.
CALAMITY.blade = function(T, sev)
    return dropOn(T, sev, CONFIG.BLADES, { spin = (rnd() < 0.5 and -1 or 1) * 40 })
end

-- Something nearby catches fire (and is knocked toward them); at close range
-- their own body may catch fire.
CALAMITY.fire = function(T, sev)
    local p = nearbyProp(T, CONFIG.PROP_REACH * 0.7)
    if p then
        pcall(p.ignite, p)
        launchAt(p, T, sev * 0.7)
        return true
    end
    if T.tier >= 3 then
        local part = randomPart(T)
        pcall(part.ignite, part)
        return true
    end
    return false
end

-- Several heavy things come down on them at once (CLOSE / EXTREME).
CALAMITY.crush = function(T, sev)
    local n = rnd(CONFIG.CRUSH_COUNT[1], CONFIG.CRUSH_COUNT[2])
    local any = false
    for _ = 1, n do
        if dropOn(T, sev * 1.3, CONFIG.HEAVY_DEBRIS) then any = true end
    end
    return any
end

-- A fuel barrel rolls in from the side away from the Stand and goes up in flames.
CALAMITY.blast = function(T, sev)
    if not canSpawn() then return false end
    local alias = pickAlias(CONFIG.BLAST_SOURCES)
    if not alias then return false end
    local side = sign(T.x - S.standX)
    local x = T.x + side * (3.0 + rnd() * 2.0)
    local y = T.y + 1.5
    local speed = clamp(4 + 2 * sev, 4, 14)
    return requestSpawn(alias, x, y, nil, {
        vx = -side * speed, vy = 1.0, spin = side * 6, ignite = true,
    })
end

---------------------------------------------------------------------
-- 12. CALAMITY DIRECTOR: selection, scheduling, chaining
---------------------------------------------------------------------
local CALAMITY_NAMES = {}
for name, _ in pairs(CONFIG.CALAMITY_WEIGHTS) do CALAMITY_NAMES[#CALAMITY_NAMES + 1] = name end
table.sort(CALAMITY_NAMES) -- deterministic order

local function chooseCalamity(T, restrictTo, exclude)
    local list = restrictTo or CALAMITY_NAMES
    local total, weights = 0, {}
    for i = 1, #list do
        local name = list[i]
        local w = CONFIG.CALAMITY_WEIGHTS[name]
        w = w and w[T.tier] or 0
        if CALAMITY[name] == nil or (exclude and exclude[name]) then w = 0 end
        weights[i] = w
        total = total + w
    end
    if total <= 0 then return nil end
    local r = rnd() * total
    for i = 1, #list do
        r = r - weights[i]
        if r <= 0 and weights[i] > 0 then return list[i] end
    end
    return nil
end

local function queueChain(name, T, depth)
    if S.chainCount >= CONFIG.CHAIN_QUEUE_MAX then return end
    S.chainCount = S.chainCount + 1
    S.chain[S.chainCount] = { at = S.t + randRange(CONFIG.CHAIN_DELAY),
                              name = name, id = T.id, depth = depth }
end

-- Run one calamity (with fallbacks if the chosen one was impossible here).
local function perform(T, name, depth)
    local sev = min(intensityFor(T), CONFIG.MAX_SEVERITY)
    local done = false
    local tried = {}
    for _ = 1, 4 do
        -- if the chosen accident is impossible here (no prop nearby, spawn
        -- cap reached...), fall back to another one that hasn't been tried
        if name == nil or tried[name] then name = chooseCalamity(T, nil, tried) end
        if name == nil then break end
        tried[name] = true
        local ok, res = pcall(CALAMITY[name], T, sev)
        if not ok then reportError("calamity " .. name, res, S.t) end
        if ok and res then done = true break end
        name = nil
    end
    if not done then return false end
    dbg(string.format("%s -> %s tier=%s d=%.1f sev=%.2f depth=%s",
        name, tostring(T.id), CONFIG.TIERS[T.tier].name, T.d, sev, tostring(depth)))

    -- Chaining: one accident leads to the next.
    if depth < CONFIG.CHAIN_MAX_DEPTH then
        local p = (CONFIG.CHAIN_CHANCE[T.tier] or 0) * (CONFIG.CHAIN_DEPTH_DECAY ^ depth)
        p = clamp(p * min(S.power * CONFIG.GLOBAL_MULTIPLIER, 2), 0, 0.95)
        if rnd() < p then
            local nextName = chooseCalamity(T, CONFIG.CHAIN_FOLLOWUPS[name])
            if nextName then queueChain(nextName, T, depth + 1) end
        end
    end
    return true
end

local function runChains()
    if S.chainCount == 0 then return end
    local keep, n = {}, 0
    for i = 1, S.chainCount do
        local c = S.chain[i]
        if S.t >= c.at then
            local T = S.targets[c.id]
            -- chains continue only while the target is still in range
            if T and T.tier and T.score >= CONFIG.UNMARK_THRESHOLD then
                perform(T, c.name, c.depth)
            end
        else
            n = n + 1
            keep[n] = c
        end
    end
    S.chain, S.chainCount = keep, n
end

local function scheduleNext(T)
    local inten = max(0.01, intensityFor(T))
    local interval = clamp(CONFIG.BASE_INTERVAL / inten, CONFIG.MIN_INTERVAL, CONFIG.MAX_INTERVAL)
    local j = CONFIG.INTERVAL_JITTER
    T.nextCalamity = S.t + interval * (1 - j + 2 * j * rnd())
end

local function direct()
    -- Gather engaged targets, most threatening first.
    local list, n = {}, 0
    S.topTarget, S.topThreat = nil, 0
    for _, T in pairs(S.targets) do
        local threat = T.score * (T.tier and CONFIG.TIERS[T.tier].mult or 0)
        if threat > S.topThreat then S.topTarget, S.topThreat = T, threat end
        if T.tier and T.score >= CONFIG.ENGAGE_THRESHOLD then
            n = n + 1
            list[n] = T
            T.prio = threat
            if not T.engaged then
                T.engaged = true
                T.nextCalamity = max(T.nextCalamity, S.t + randRange(CONFIG.FIRST_ACCIDENT_DELAY))
            end
        else
            T.engaged = false
        end
    end
    if n == 0 or S.power <= 0 then return end
    if n > 1 then table.sort(list, function(a, b) return a.prio > b.prio end) end

    local budget = CONFIG.MAX_CALAMITIES_PER_TICK
    for i = 1, n do
        if budget <= 0 then break end
        local T = list[i]
        if S.t >= T.nextCalamity then
            perform(T, nil, 0)
            scheduleNext(T)
            budget = budget - 1
        end
    end
end

---------------------------------------------------------------------
-- 13. STAND AI: calm, unhurried, keeps its distance, never attacks
--     modes: idle (stands still) / wander (strolls) /
--            regard (stops and faces a newly marked pursuer) /
--            withdraw (walks — never runs — away from living things)
---------------------------------------------------------------------
local function standAI(dt)
    local ai = S.ai
    if S.homeX == nil then S.homeX = S.standX end

    -- Repulsion from every living thing inside comfort distance.
    local push, crowd = 0, false
    for _, T in pairs(S.targets) do
        if T.d < CONFIG.COMFORT_DISTANCE then
            local w = (T.score >= CONFIG.NOTICE_THRESHOLD) and CONFIG.HOSTILE_WEIGHT or 1
            local dx = S.standX - T.x
            push = push + w * sign(dx) * (1 - T.d / CONFIG.COMFORT_DISTANCE)
            crowd = true
        end
    end

    -- Mode transitions
    if ai.regardId then
        ai.mode, ai.untilT, ai.regardId = "regard", S.t + randRange(CONFIG.REGARD_TIME), nil
    elseif ai.mode == "regard" and S.t < ai.untilT then
        -- keep regarding: perfectly still
    elseif crowd and abs(push) > 0.05 then
        ai.mode = "withdraw"
    elseif ai.mode == "withdraw" or S.t >= ai.untilT then
        if ai.mode == "wander" then
            ai.mode, ai.untilT = "idle", S.t + randRange(CONFIG.IDLE_TIME)
        else
            ai.mode, ai.untilT = "wander", S.t + randRange(CONFIG.WANDER_TIME)
            -- stroll toward a point around home
            ai.wanderX = S.homeX + (rnd() * 2 - 1) * CONFIG.WANDER_RADIUS
        end
    end

    local desired = 0
    if ai.mode == "withdraw" then
        desired = sign(push) * CONFIG.WALK_SPEED * CONFIG.WITHDRAW_SPEED_MULT
    elseif ai.mode == "wander" and ai.wanderX then
        local dx = ai.wanderX - S.standX
        if abs(dx) > 0.4 then desired = sign(dx) * CONFIG.WALK_SPEED
        else ai.untilT = S.t end
    end

    -- Stuck against a wall: give up the stroll (calmly) instead of pushing.
    if abs(desired) > 0.2 and abs(S.standVX) < 0.05 then
        ai.stuck = ai.stuck + dt
        if ai.stuck > CONFIG.STUCK_TIME then
            ai.stuck = 0
            if ai.mode == "wander" then
                ai.wanderX = S.standX - sign(desired) * CONFIG.WANDER_RADIUS * 0.5
            else
                ai.mode, ai.untilT = "idle", S.t + randRange(CONFIG.IDLE_TIME)
                desired = 0
            end
        end
    else
        ai.stuck = 0
    end

    if not CONFIG.STAND_MOVES then return end
    local step = CONFIG.ACCEL * dt
    local nvx = S.standVX + clamp(desired - S.standVX, -step, step)
    setVel(S.core, nvx, S.standVY)

    if CONFIG.STAND_FIREPROOF and truthy(call(S.stand, "isOnFire")) then
        pcall(S.stand.extinguish, S.stand)
    end
end

---------------------------------------------------------------------
-- 14. OUTPUTS (optional; ignored if the chip doesn't declare them)
---------------------------------------------------------------------
local function writeOutputs()
    if not CONFIG.WRITE_OUTPUTS or type(outputs) ~= "table" then return end
    local top = S.topTarget
    local status = "calm"
    if top and top.tier and top.score >= CONFIG.ENGAGE_THRESHOLD then
        status = "calamity:" .. CONFIG.TIERS[top.tier].name
    elseif top and top.score >= CONFIG.NOTICE_THRESHOLD then
        status = "watching"
    end
    if not S.stand then status = "no stand wired" end
    -- Each write is protected separately: undeclared outputs may be rejected.
    pcall(function() outputs.string.status = status end)
    pcall(function() outputs.num.threat = S.topThreat end)
    pcall(function() outputs.entity.target = top and top.id or 0 end)
end

---------------------------------------------------------------------
-- 15. LIFECYCLE
---------------------------------------------------------------------
local function tick()
    local t = now()
    if t == nil then
        local ok, dtE = false, nil
        if env and env.deltaTime then ok, dtE = pcall(env.deltaTime) end
        S.t = S.t + ((ok and type(dtE) == "number") and dtE or 0.05)
    else
        S.t = t
    end
    local dt = S.lastT and clamp(S.t - S.lastT, 0, 0.25) or 0
    S.lastT = S.t
    S.power = powerInput()
    if not S.started then
        S.started = true
        log("[WoU] chip running (tick 1). Waiting for a body...")
    end
    if not CONFIG.ENABLED then return end

    if CONFIG.REQUIRE_ACTIVATION and not S.active then
        writeOutputs()
        return
    end

    if not resolveStand() then
        cleanup(false)
        writeOutputs()
        return
    end
    if S.skinTick then
        local okS, errS = pcall(S.skinTick)
        if not okS then reportError("skin", errS, S.t) end
    end

    local sx, sy = getPos(S.core)
    if not sx then unbindStand() return end
    S.standX, S.standY = sx, sy
    S.standVX, S.standVY = getVel(S.core)

    scanStep()

    for rid, T in pairs(S.targets) do
        if not updateTarget(T, dt) then S.targets[rid] = nil end
    end

    runChains()
    direct()
    standAI(dt)
    cleanup(false)
    writeOutputs()

    -- Heartbeat: tells you in the console what it sees.
    if CONFIG.HEARTBEAT > 0 and S.t >= S.nextHeartbeat then
        S.nextHeartbeat = S.t + CONFIG.HEARTBEAT
        local n = 0
        for _ in pairs(S.targets) do n = n + 1 end
        local top = S.topTarget
        local line = string.format("[WoU] body=%s pos=(%.1f,%.1f) living=%d props=%d hazards=%d",
            tostring(S.standId), S.standX, S.standY, n, S.propCount, S.hazardCount)
        if top then
            line = line .. string.format(" | top=%s dist=%.1f score=%.2f tier=%s",
                tostring(top.id), top.d, top.score,
                top.tier and CONFIG.TIERS[top.tier].name or "out")
        end
        log(line)
    end
end

function OnInit()
    pcall(function()
        local seed = (os and os.time and os.time() or 0)
        if env and env.frameCount then seed = seed + (env.frameCount() or 0) end
        math.randomseed(seed)
        rnd(); rnd()
    end)
    local body = (CONFIG.BODY_SOURCE == "mod") and ("mod '" .. CONFIG.MOD_NAME .. "'")
        or ("'" .. CONFIG.BODY_ALIAS .. "'")
    log("[WoU] Wonder of U chip initialised. Body: wired '" .. CONFIG.STAND_INPUT
        .. "' input, otherwise spawns " .. body .. ".")
end

function OnTick()
    local ok, err = pcall(tick)
    if not ok then reportError("OnTick", err, S.t) end
end

function OnActivated()
    S.active = true
    -- re-activating a chip whose body is gone spawns a new one
    if S.ownStandId == nil and S.standReq == nil then S.spawnTried = false end
end
function OnDeactivated() S.active = false end

function OnDestroy()
    if S.skinRelease then pcall(S.skinRelease) end
    pcall(unbindStand)
    if CONFIG.CLEANUP_ON_DESTROY then pcall(cleanup, true) end
    if CONFIG.DESPAWN_WITH_CHIP and S.ownStandId then
        local own = Entity(S.ownStandId)
        if isValid(own) then pcall(own.delete, own) end
    end
end
