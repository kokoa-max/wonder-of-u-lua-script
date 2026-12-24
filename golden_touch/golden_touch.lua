--[[
=====================================================================
  GOLDEN TOUCH  ·  Melon Sandbox Lua Chip
=====================================================================
  * Spawns a golden living melon (or uses one wired into input "melon").
  * Its hands are covered with gold blocks (the game's Metal Plate, tinted gold).
  * Its HANDS (only the hands) turn LIVING things they touch to gold:
      - every part of the creature turns metallic gold
      - it is frozen in place, a golden statue
      - a gold sparkle burst + a brief frost flash (the game's own freezing
        effect) play when it transforms
  * Golden statues are destroyable: a solid hit breaks off the limb that was
    hit, a very hard hit shatters the whole statue; the pieces stay gold.
  * Runs continuously; no buttons.
  * Optional devices in the same save, wired to this chip (all stock items):
      Edison Lamp "glow"   -> golden light that follows the melon
      Edison Lamp "flash"  -> golden flash where something turns to gold
      Synthesizer          -> chime on transformation, crack / crash on breaking
      Glow Label           -> golden "GOLDEN TOUCH  n" statue counter
  * Music instruments (Xylophone, Piano, Drums, Guitar, Flutes) are spawned
    by the chip next to the melon and struck (activated) for quick sounds.

  Real API used (Lua Chip, Update 36+):
    Entity(id): getPosition setPosition getVelocity setVelocity
      setAngularVelocity getMass getSize getName getChildren getRoot
      setColor setScale setAngle freeze setCollisionEnabled setGravityScale
      setTemperature isValid delete subscribeCollisionEnter
      unsubscribeCollisionEnter
    spawn.create / OnSpawned   env.time   camera.getPosition   inputs.*
  The Lua API has no material, shader, texture or particle functions, so
  "gold" = the game's colour tint on every part + a metallic glint
  (brightness flicker), and particles = tiny spawned sparks.
=====================================================================
]]

---------------------------------------------------------------------
-- 0. CONFIGURATION
---------------------------------------------------------------------
local CONFIG = {
    -- ---------- The melon ----------
    MELON_INPUT        = "melon",        -- inputs.entity.<this>: use this creature
    HANDS_INPUT        = "hands",        -- inputs.array_entity.<this>: force hand parts
    MELON_ALIAS        = "living_melon", -- spawned if nothing is wired
    SPAWN_OFFSET       = { 0.0, 1.5 },   -- from the camera centre
    -- Parts whose name contains one of these are hands (checked in order:
    -- first list that matches anything wins).
    HAND_KEYWORD_SETS  = {
        { "hand", "palm", "fist" },
        { "forearm", "lowerarm", "lower_arm", "arm_lower", "armlower", "arm2", "armdown" },
    },
    HAND_FALLBACK_COUNT = 2,             -- if no names match: N parts farthest from the body
    -- Gold block covering each hand (stock items: no gold item exists in the game)
    -- white/yellow stock plates take a gold tint brightly (grey ones look dim)
    HAND_BLOCK_ALIASES = { "plastic_plate", "camo_plate_yellow", "metal_plate" },
    HAND_BLOCK_COLOR   = { 1.00, 0.86, 0.10 },
    HAND_BLOCK_SIZE    = 1.15,           -- block size relative to the hand part
    -- Gold "skin": the game's colour tint MULTIPLIES the sprite, so a green melon
    -- tinted gold only turns olive. Grey stock plates tinted gold look like real
    -- gold, so every part gets a thin gold plate laid over it (no collision).
    OVERLAY_ALIAS      = "plastic_plate",
    MELON_OVERLAY      = false,          -- true: also cover the melon's body (default: hands only)
    VICTIM_OVERLAY     = true,           -- cover gold statues in gold plates
    OVERLAY_SIZE       = 1.05,           -- plate size relative to the part it covers
    MAX_OVERLAYS       = 400,
    SPREAD_SPEED       = 6.0,            -- m/s: gold spreads outward from the touching hand
    HAND_GLITTER_EVERY = 0.8,            -- seconds between gold sparks falling from each hand (0 = off)

    -- ---------- Who can be turned to gold ----------
    LIVING_ONLY        = true,           -- false: objects turn to gold too
    LIVING_KEYWORDS    = { "human", "living", "melon", "pumpkin", "corn", "apple",
                           "cactus", "tomato", "dragon", "robot", "coral", "zombie",
                           "android", "golem", "person" },
    NOT_LIVING_KEYWORDS = { "juice", "flag", "seed", "staff", "flask", "syringe",
                            "clothes", "cooler", "lamp", "nature_" },

    -- ---------- Colours ----------
    -- NOTE: the game's tint MULTIPLIES the sprite colour; on a green melon even
    -- the brightest gold only gives yellow-green. The gold plates give real gold.
    MELON_GOLD         = { 1.00, 1.00, 1.00 },  -- body keeps its normal colour
    HAND_GOLD          = { 1.00, 1.00, 0.00 },  -- brightest possible tint on the hands
    GOLD               = { 1.00, 0.88, 0.00 },  -- bright gold
    GOLD_SHADE         = 0.06,                  -- random darker/lighter variation per part
    GLINT_INTERVAL     = 0.25,                  -- seconds between metallic glints
    GLINT_COUNT        = 3,                     -- golden parts that glint each time
    GLINT_BOOST        = 0.25,

    -- ---------- Transformation ----------
    EXCLUDE_KEYWORDS   = { "ground", "floor", "terrain", "chip", "wire", "controller",
                           "background", "map" },
    MAX_GOLD_MASS      = 500,     -- heavier things are ignored (0 = no limit)
    MAX_GOLDEN         = 80,      -- objects tracked as breakable gold
    FROST_FLASH        = false,   -- brief cold snap (off: the game's frost tints parts blue)
    FROST_TEMP         = -60,
    FROST_TIME         = 0.35,
    NORMAL_TEMP        = 20,
    SPARKLE_COUNT      = 6,
    SPARKLE_ALIAS      = "plastic_plate",  -- white stock item: takes the gold tint well
    SPARKLE_SCALE      = 0.12,
    SPARKLE_SPEED      = 4.0,
    SPARKLE_LIFE       = 0.7,

    -- ---------- Shattering ----------
    SHATTER_SPEED      = 6.0,     -- impact speed (m/s) to break off the hit part
    WHOLE_SHATTER_MULT = 2.0,     -- x that speed and impulse: the whole statue shatters
    SHATTER_IMPULSE    = 8.0,     -- speed * mass of the hitting object needed
    SHATTER_GRACE      = 0.4,     -- no shattering this soon after turning gold
    HANDS_CAN_SHATTER  = true,    -- the melon's own hard punch can break gold
    PIECE_ALIASES      = { "plastic_plate", "camo_plate_yellow" }, -- light items: tint to bright gold
    PIECES_PER_M2      = 6,       -- pieces per square metre of object
    PIECES_MIN         = 3,
    PIECES_MAX         = 10,
    PIECE_SCALE        = { 0.35, 0.7 },
    PIECE_SPEED        = 5.0,
    MAX_PIECES         = 60,      -- oldest pieces are removed beyond this
    PIECE_LIFETIME     = 0,       -- seconds (0 = pieces stay)

    -- ---------- Devices (other chips/items in the save) ----------
    GLOW_INPUT         = "glow_lamp",    -- entity inputs: wire each device's "entity" output
    FLASH_INPUT        = "flash_lamp",
    LABEL_INPUT        = "label",
    GLOW_OFFSET        = { 0.0, 0.5 },
    LABEL_OFFSET       = { 0.0, 1.9 },
    GLOW_COLOR         = { 1.00, 0.78, 0.20 },
    GLOW_PULSE         = 0.25,           -- brightness wobble of the glow
    FLASH_COLOR        = { 1.00, 0.92, 0.45 },
    FLASH_TIME         = 0.45,
    LABEL_TEXT         = "GOLDEN TOUCH",
    -- sounds: { note, wave (0 sine,1 square,2 triangle,3 noise), volume 0-100, pitch 0-3, seconds }
    SOUND_GOLD         = { {"E6", 0, 70, 1.0, 0.07}, {"G6", 0, 70, 1.0, 0.07}, {"B6", 0, 80, 1.0, 0.07}, {"E7", 2, 60, 1.0, 0.18} },
    SOUND_LIMB         = { {"C4", 3, 60, 1.0, 0.06}, {"G5", 2, 50, 1.0, 0.08} },
    SOUND_SHATTER      = { {"C3", 3, 90, 1.0, 0.12}, {"E6", 2, 60, 1.0, 0.06}, {"C6", 2, 50, 1.0, 0.06}, {"A5", 2, 40, 1.0, 0.1} },
    SOUND_ENABLED      = false,  -- synthesizer (not in the save any more)

    -- ---------- Music instruments (spawned by the chip) ----------
    INSTRUMENTS_ENABLED = true,
    INSTRUMENTS        = { "xylophone", "piano", "drums", "guitar", "flutes" }, -- spawn aliases
    INSTRUMENTS_VISIBLE = false,   -- true: keep them visible beside the melon
    INSTRUMENT_SCALE   = 0.05,     -- shrunk to almost nothing (and fully transparent)
    INSTRUMENT_OFFSET  = { 0.0, 3.0 },  -- just above the melon (if the game refuses to
                                        -- shrink them they are moved 60 m up instead)
    INSTRUMENT_PULSE   = 0.08,     -- seconds each instrument stays activated
    -- which instruments play, in order, with the gap (seconds) before each
    PLAY_GOLD          = { {"xylophone", 0}, {"piano", 0.06}, {"xylophone", 0.14}, {"flutes", 0.22} },
    PLAY_LIMB          = { {"drums", 0}, {"xylophone", 0.05} },
    PLAY_SHATTER       = { {"drums", 0}, {"guitar", 0.04}, {"drums", 0.08}, {"xylophone", 0.08} },

    FREEZE_REFRESH     = 0.5,
    -- every helper object the chip spawns is re-set for this long (the game can
    -- reset a fresh object's size/colour right after spawning) and then checked:
    -- if the game refused to shrink it, it is deleted instead of left lying around
    FIXUP_TIME         = 0.6,     -- seconds: statues are re-frozen this often, forever
    MAX_EFFECTS        = 40,
    DEBUG              = false,
    EXPOSE_STATE       = false,   -- testing only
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

local function dbg(...) if CONFIG.DEBUG then log("[Midas]", ...) end end
local function reportError(where, err, t)
    if (t or 0) - lastErrT >= 1 then
        lastErrT = t or 0
        log("[Midas][error] " .. tostring(where) .. ": " .. tostring(err))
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

---------------------------------------------------------------------
-- 2. STATE
---------------------------------------------------------------------
local S = {
    t = 0,
    melon = nil,          -- { root, core, parts = {Entity}, set = {id=true} }
    hands = {},           -- { {e=Entity, cb=cbId}, ... }
    melonReq = nil, spawnTried = false,
    golden = {},          -- rootId -> { parts={Entity}, cbs={{e,cb}}, t=time, frostUntil }
    goldenCount = 0,
    goldPart = {},        -- part id -> rootId
    shatterQueue = {},    -- rootIds to break this tick
    pending = {},         -- spawn requestId -> plan
    effects = {}, effectCount = 0,
    pieces = {}, pieceCount = 0, pieceOrder = {},
    nextGlint = 0,
    handBlocks = {},      -- { {e=block, hand=Entity, bw, bh} }
    dev = { glow = nil, flash = nil, label = nil, prepared = {},
            flashUntil = 0, sound = {}, soundIdx = 0, soundUntil = 0,
            note = "C5", wave = 0, vol = 0, pitch = 1, soundOn = 0,
            inst = {}, hits = {}, releases = {} },
    instReq = false,
    blockAliasIdx = 1,
    overlays = {},        -- { {e=plate, part=Entity, static=bool} }
    overlayIds = {},      -- plate id -> true (never turned to gold)
    spread = {},          -- { {part=Entity, at=time} } gold plates still to appear
    nextFreeze = 0, nextGlitter = 0,
    pendingOrder = {},    -- spawn requests in the order they were made
    fixups = {},          -- { {e, apply=fn, check=fn, untilT, onFail=fn} }
    broken = {},          -- helper kinds the game would not shrink -> disabled
    idWarned = false,
}
if CONFIG.EXPOSE_STATE then __golden_state = S end

---------------------------------------------------------------------
-- 3. COLOUR HELPERS (the "gold material")
---------------------------------------------------------------------
local function goldColor(base, variation)
    local v = 1 + (rnd() * 2 - 1) * (variation or 0)
    return clamp(base[1] * v, 0, 1), clamp(base[2] * v, 0, 1), clamp(base[3] * v, 0, 1)
end

local function paint(e, base, variation)
    local r, g, b = goldColor(base, variation)
    pcall(e.setColor, e, r, g, b, 1)
end

---------------------------------------------------------------------
-- 4. THE MELON & ITS HANDS
---------------------------------------------------------------------
local onHandTouch -- forward

local function collectParts(e, extraIds)
    local rootId = rootIdOf(e._id)
    local parts, set = {}, {}
    local function add(id)
        if id and id ~= 0 and id ~= -1 and not set[id] then
            set[id] = true
            parts[#parts + 1] = Entity(id)
        end
    end
    add(rootId); add(e._id)
    if type(extraIds) == "table" then for i = 1, #extraIds do add(extraIds[i]) end end
    -- Ragdolls are a TREE (torso -> upper arm -> forearm -> hand ...), and
    -- getChildren only returns direct children, so walk the whole tree.
    local qi = 1
    while qi <= #parts and #parts < 64 do
        local ch = call(parts[qi], "getChildren")
        for i = 1, min(seqLen(ch), 48) do add(idOf(ch[i])) end
        qi = qi + 1
    end
    -- Safety net: any entity in the world whose root is this creature.
    if entity and entity.all_id then
        local ok, all = pcall(entity.all_id)
        if ok and type(all) == "table" then
            for i = 1, min(seqLen(all), 3000) do
                local id = idOf(all[i])
                if id and not set[id] and not S.overlayIds[id] and not S.effects[id]
                    and not S.pieces[id] and rootIdOf(id) == rootId then add(id) end
            end
        end
    end
    return rootId, parts, set
end

local function heaviest(parts)
    local best, bm = parts[1], -1
    for i = 1, #parts do
        local m = call(parts[i], "getMass")
        if type(m) == "number" and m > bm and getPos(parts[i]) then best, bm = parts[i], m end
    end
    return best
end

-- Decide which parts are hands: wired list > name keywords > farthest parts.
local function findHands(parts, core)
    local wired = type(inputs) == "table" and type(inputs.array_entity) == "table"
        and inputs.array_entity[CONFIG.HANDS_INPUT]
    local out = {}
    for i = 1, seqLen(wired) do
        local e = toEntity(wired[i])
        if e then out[#out + 1] = e end
    end
    if #out > 0 then return out, "wired" end

    for s = 1, #CONFIG.HAND_KEYWORD_SETS do
        for i = 1, #parts do
            if containsAny(nameOf(parts[i]), CONFIG.HAND_KEYWORD_SETS[s]) then
                out[#out + 1] = parts[i]
            end
        end
        if #out > 0 then return out, "names" end
    end

    -- Fallback: the parts farthest from the body core (arm ends).
    local cx, cy = getPos(core)
    local cand = {}
    for i = 1, #parts do
        if parts[i] ~= core and cx then
            local x, y = getPos(parts[i])
            if x then cand[#cand + 1] = { e = parts[i], d = (x - cx) ^ 2 + (y - cy) ^ 2 } end
        end
    end
    table.sort(cand, function(a, b) return a.d > b.d end)
    for i = 1, min(CONFIG.HAND_FALLBACK_COUNT, #cand) do out[#out + 1] = cand[i].e end
    if #out == 0 then out[1] = core end   -- single-body creature: the body is the hand
    return out, "fallback"
end

-- Living = a living keyword in the name of the root or any part.
local function isLiving(root, parts)
    local names = nameOf(root)
    for i = 1, min(#parts, 6) do names = names .. " " .. nameOf(parts[i]) end
    if containsAny(names, CONFIG.NOT_LIVING_KEYWORDS) and not string.find(names, "living", 1, true) then
        return false
    end
    return containsAny(names, CONFIG.LIVING_KEYWORDS)
end

local requestSpawn -- forward

-- Spawn one gold block per hand; it follows the hand every tick.
-- Lay a gold plate over one part. kind: "hand" | "melon" | "gold"
local function coverPart(part, kind)
    if S.broken.plate or #S.overlays >= CONFIG.MAX_OVERLAYS then return end
    local x, y = getPos(part)
    if not x then return end
    local alias = (kind == "hand") and CONFIG.HAND_BLOCK_ALIASES[S.blockAliasIdx] or CONFIG.OVERLAY_ALIAS
    requestSpawn(alias, x, y, { role = "overlay", part = part, kind = kind })
end
local function spawnHandBlocks()
    for i = 1, #S.hands do coverPart(S.hands[i].e, "hand") end
    if CONFIG.MELON_OVERLAY and S.melon then
        local isHand = {}
        for i = 1, #S.hands do isHand[S.hands[i].e._id] = true end
        for i = 1, #S.melon.parts do
            local p = S.melon.parts[i]
            if not isHand[p._id] then coverPart(p, "melon") end
        end
    end
end

-- Keep every gold plate glued to its part; plates of vanished parts go too.
-- Plates on frozen statues only need a re-sync now and then.
local function updateHandBlocks()
    local keep, resync = {}, S.t >= S.nextFreeze
    for i = 1, #S.overlays do
        local o = S.overlays[i]
        if not isValid(o.e) then
            S.overlayIds[o.e._id] = nil
        elseif not isValid(o.part) or (o.kind == "gold" and not S.goldPart[o.part._id]) then
            S.overlayIds[o.e._id] = nil
            pcall(o.e.delete, o.e)
        else
            if o.kind ~= "gold" or resync then
                local x, y = getPos(o.part)
                if x then
                    pcall(o.e.setPosition, o.e, x, y)
                    local a = call(o.part, "getAngle")
                    if type(a) == "number" then pcall(o.e.setAngle, o.e, a) end
                end
            end
            keep[#keep + 1] = o
        end
    end
    S.overlays = keep
    S.handBlocks = keep
end

local function bindMelon(e, extraIds)
    local rootId, parts, set = collectParts(e, extraIds)
    local core = heaviest(parts)
    S.melon = { root = Entity(rootId), core = core, parts = parts, set = set }

    -- Golden body
    for i = 1, #parts do paint(parts[i], CONFIG.MELON_GOLD, 0.04) end

    -- Golden hands + touch detection on the hands ONLY
    local hands, how = findHands(parts, core)
    S.hands = {}
    local names = {}
    for i = 1, #hands do
        local h = hands[i]
        paint(h, CONFIG.HAND_GOLD, 0)
        local ok, cb = pcall(h.subscribeCollisionEnter, h, function(other)
            local ok2, err = pcall(onHandTouch, other, h)
            if not ok2 then reportError("hand touch", err, S.t) end
        end)
        S.hands[#S.hands + 1] = { e = h, cb = ok and cb or nil }
        names[#names + 1] = tostring(h._id)
    end
    local all = {}
    for i = 1, min(#parts, 20) do all[#all + 1] = tostring(parts[i]._id) .. "=" .. nameOf(parts[i]) end
    spawnHandBlocks()
    log("[Midas] golden melon ready: " .. #parts .. " parts, hands (" .. how .. "): "
        .. table.concat(names, ", "))
    dbg("parts: " .. table.concat(all, " | "))
end

local function isMelonPart(id) return S.melon ~= nil and S.melon.set[id] == true end

---------------------------------------------------------------------
-- 5. EFFECTS (sparks) & SPAWN HELPERS
---------------------------------------------------------------------
local function reqKey(r)
    local n = tonumber(r)
    if n then return tostring(floor(n + 0.5)) end
    return tostring(r)
end
requestSpawn = function(alias, x, y, plan)
    if not (spawn and spawn.create) then return false end
    local ok, req = pcall(spawn.create, alias, x, y)
    if not ok or req == nil then return false end
    plan.expire = S.t + 5
    plan.key = reqKey(req)
    S.pending[plan.key] = plan
    S.pendingOrder[#S.pendingOrder + 1] = plan.key
    return true
end
-- Find the plan for a finished spawn. Matches by request id; if the game hands
-- back a different id format, falls back to the oldest request still waiting.
local function takePlan(requestId)
    local key = reqKey(requestId)
    local plan = S.pending[key]
    if not plan then
        while #S.pendingOrder > 0 and not plan do
            local k = table.remove(S.pendingOrder, 1)
            plan = S.pending[k]
            if plan then key = k end
        end
        if plan and not S.idWarned then
            S.idWarned = true
            log("[Midas] note: spawn ids did not match (" .. tostring(requestId) .. "), matching by order")
        end
    end
    if plan then S.pending[key] = nil end
    return plan
end
-- Re-apply a helper's settings for FIXUP_TIME, then make sure they stuck.
local function addFixup(e, kind, apply, wantScale)
    apply(e)
    S.fixups[#S.fixups + 1] = { e = e, kind = kind, apply = apply, wantScale = wantScale,
        untilT = S.t + CONFIG.FIXUP_TIME }
end
local function updateFixups()
    if #S.fixups == 0 then return end
    local keep = {}
    for i = 1, #S.fixups do
        local f = S.fixups[i]
        if isValid(f.e) then
            f.apply(f.e)
            if S.t < f.untilT then
                keep[#keep + 1] = f
            elseif f.wantScale then
                local ok, sx, sy = pcall(f.e.getScale, f.e)
                if ok and type(sx) == "number" and abs(sx - f.wantScale) > 0.15 + f.wantScale * 0.5 then
                    -- the game ignored setScale: remove it rather than leave a big block
                    pcall(f.e.delete, f.e)
                    if not S.broken[f.kind] then
                        S.broken[f.kind] = true
                        log("[Midas] the game would not shrink '" .. f.kind
                            .. "' objects (scale " .. tostring(sx) .. "): turned that effect off")
                    end
                end
            end
        end
    end
    S.fixups = keep
end

local function sparkleBurst(x, y)
    if S.broken.spark then return end
    for i = 1, CONFIG.SPARKLE_COUNT do
        if S.effectCount >= CONFIG.MAX_EFFECTS then return end
        local a = (i / CONFIG.SPARKLE_COUNT) * 2 * pi + rnd() * 0.5
        local sp = CONFIG.SPARKLE_SPEED * (0.6 + 0.6 * rnd())
        requestSpawn(CONFIG.SPARKLE_ALIAS, x + cos(a) * 0.3, y + sin(a) * 0.3,
            { role = "spark", vx = cos(a) * sp, vy = sin(a) * sp + 1.5 })
        S.effectCount = S.effectCount + 1     -- reserve the slot now
    end
end

local function trackPiece(e)
    S.pieces[e._id] = { e = e, t = S.t }
    S.pieceCount = S.pieceCount + 1
    S.pieceOrder[#S.pieceOrder + 1] = e._id
    while S.pieceCount > CONFIG.MAX_PIECES and #S.pieceOrder > 0 do
        local old = table.remove(S.pieceOrder, 1)
        local p = S.pieces[old]
        if p then
            if isValid(p.e) then pcall(p.e.delete, p.e) end
            S.pieces[old] = nil
            S.pieceCount = S.pieceCount - 1
        end
    end
end

---------------------------------------------------------------------
-- 5b. DEVICES — lamps, synthesizer and label wired to this chip
---------------------------------------------------------------------
local function deviceInput(name)
    local t = type(inputs) == "table" and type(inputs.entity) == "table" and inputs.entity
    local e = t and toEntity(t[name])
    if e and isValid(e) then return e end
    return nil
end

-- Devices hover where the script puts them: frozen, no collisions.
local function prepareDevice(e)
    if not e or S.dev.prepared[e._id] then return end
    S.dev.prepared[e._id] = true
    pcall(e.freeze, e, true)
    pcall(e.setCollisionEnabled, e, false)
    if S.melon then S.melon.set[e._id] = true end
end

local function playSound(seq)
    if not CONFIG.SOUND_ENABLED or not seq then return end
    S.dev.sound, S.dev.soundIdx, S.dev.soundUntil = seq, 0, 0
end

local function goldFlash(x, y)
    local f = S.dev.flash
    if f and isValid(f) then
        pcall(f.setPosition, f, x, y + 0.3)
        S.dev.flashUntil = S.t + CONFIG.FLASH_TIME
    end
end

local function updateDevices()
    local d = S.dev
    d.glow = deviceInput(CONFIG.GLOW_INPUT)
    d.flash = deviceInput(CONFIG.FLASH_INPUT)
    d.label = deviceInput(CONFIG.LABEL_INPUT)
    prepareDevice(d.glow); prepareDevice(d.flash); prepareDevice(d.label)

    local cx, cy = getPos(S.melon and S.melon.core)
    if cx then
        if d.glow then pcall(d.glow.setPosition, d.glow, cx + CONFIG.GLOW_OFFSET[1], cy + CONFIG.GLOW_OFFSET[2]) end
        if d.label then pcall(d.label.setPosition, d.label, cx + CONFIG.LABEL_OFFSET[1], cy + CONFIG.LABEL_OFFSET[2]) end
        -- the flash lamp waits inside the glow when idle
        if d.flash and S.t >= d.flashUntil then
            pcall(d.flash.setPosition, d.flash, cx + CONFIG.GLOW_OFFSET[1], cy + CONFIG.GLOW_OFFSET[2])
        end
    end

    -- sound sequencer: one note at a time
    if #d.sound > 0 and S.t >= d.soundUntil then
        d.soundIdx = d.soundIdx + 1
        local n = d.sound[d.soundIdx]
        if n then
            d.note, d.wave, d.vol, d.pitch = n[1], n[2], n[3], n[4]
            d.soundUntil = S.t + n[5]
            d.soundOn = 1
        else
            d.sound, d.soundOn = {}, 0
        end
    end
end

-- Music instruments --------------------------------------------------
local function spawnInstruments()
    if S.instReq or not CONFIG.INSTRUMENTS_ENABLED or not S.melon then return end
    S.instReq = true
    local cx, cy = getPos(S.melon.core)
    if not cx then return end
    for i = 1, #CONFIG.INSTRUMENTS do
        local name = CONFIG.INSTRUMENTS[i]
        requestSpawn(name, cx + CONFIG.INSTRUMENT_OFFSET[1],
            cy + CONFIG.INSTRUMENT_OFFSET[2], { role = "instrument", name = name })
    end
end

-- seq = { {instrument, gap}, ... }: queue quick hits
local function playInstruments(seq)
    if not CONFIG.INSTRUMENTS_ENABLED or not seq then return end
    local t = S.t
    for i = 1, #seq do
        t = t + (seq[i][2] or 0)
        S.dev.hits[#S.dev.hits + 1] = { name = seq[i][1], at = t }
    end
end

local function updateInstruments()
    local d = S.dev
    -- keep them beside the melon
    local cx, cy = getPos(S.melon and S.melon.core)
    if cx then
        local i = 0
        for _, e in pairs(d.inst) do
            if isValid(e) then
                local ox = CONFIG.INSTRUMENTS_VISIBLE and -1.2 - i * 0.3 or CONFIG.INSTRUMENT_OFFSET[1]
                local oy = CONFIG.INSTRUMENTS_VISIBLE and 0.4 or CONFIG.INSTRUMENT_OFFSET[2]
                if not CONFIG.INSTRUMENTS_VISIBLE and not d.instSmall then
                    local ok, sx = pcall(e.getScale, e)
                    if ok and type(sx) == "number" and sx > 0.3 then oy = 60 end
                end
                pcall(e.setPosition, e, cx + ox, cy + oy)
                i = i + 1
            end
        end
    end
    -- strike due notes
    if #d.hits > 0 then
        local keep = {}
        for i = 1, #d.hits do
            local h = d.hits[i]
            if S.t >= h.at then
                local e = d.inst[h.name]
                if e and isValid(e) then
                    pcall(e.activate, e, true)
                    d.releases[#d.releases + 1] = { e = e, at = S.t + CONFIG.INSTRUMENT_PULSE }
                end
            else
                keep[#keep + 1] = h
            end
        end
        d.hits = keep
    end
    -- release
    if #d.releases > 0 then
        local keep = {}
        for i = 1, #d.releases do
            local r = d.releases[i]
            if S.t >= r.at then pcall(r.e.activate, r.e, false) else keep[#keep + 1] = r end
        end
        d.releases = keep
    end
end

local function writeDeviceOutputs()
    if type(outputs) ~= "table" then return end
    local d = S.dev
    local w = 1 + CONFIG.GLOW_PULSE * sin(S.t * 3)
    local gc = CONFIG.GLOW_COLOR
    pcall(function() outputs.color.glow_color = { r = clamp(gc[1] * w, 0, 1), g = clamp(gc[2] * w, 0, 1), b = clamp(gc[3] * w, 0, 1), a = 1 } end)
    pcall(function() outputs.num.glow_on = S.melon and 1 or 0 end)
    local fl = (S.t < d.flashUntil) and 1 or 0
    local fc = CONFIG.FLASH_COLOR
    pcall(function() outputs.color.flash_color = { r = fc[1], g = fc[2], b = fc[3], a = 1 } end)
    pcall(function() outputs.num.flash_on = fl end)
    pcall(function() outputs.num.sfx_on = d.soundOn end)
    pcall(function() outputs.string.sfx_note = d.note end)
    pcall(function() outputs.int.sfx_wave = d.wave end)
    pcall(function() outputs.num.sfx_volume = d.vol end)
    pcall(function() outputs.num.sfx_pitch = d.pitch end)
    pcall(function() outputs.string.label_text = CONFIG.LABEL_TEXT .. "  " .. tostring(S.goldenCount) end)
    pcall(function() outputs.color.label_color = { r = 1, g = 0.82, b = 0.2, a = 1 } end)
end

---------------------------------------------------------------------
-- 6. GOLDEN TOUCH — transform an object
---------------------------------------------------------------------
local onGoldHit -- forward

local function goldify(otherId, hand)
    if S.goldenCount >= CONFIG.MAX_GOLDEN then return end
    local rootId = rootIdOf(otherId)
    if isMelonPart(rootId) or isMelonPart(otherId) then return end
    if S.golden[rootId] or S.goldPart[otherId] then return end
    if S.pieces[otherId] or S.effects[otherId] then return end    -- already gold debris / sparks

    local root = Entity(rootId)
    if not isValid(root) then return end
    if containsAny(nameOf(root), CONFIG.EXCLUDE_KEYWORDS) then return end
    if CONFIG.MAX_GOLD_MASS > 0 then
        local m = call(root, "getMass")
        if type(m) == "number" and m > CONFIG.MAX_GOLD_MASS then return end
    end

    local _, parts = collectParts(Entity(otherId))
    if CONFIG.LIVING_ONLY and not isLiving(root, parts) then return end
    local g = { parts = parts, cbs = {}, t = S.t, frostUntil = S.t + CONFIG.FROST_TIME }
    for i = 1, #parts do
        local p = parts[i]
        pcall(p.setVelocity, p, 0, 0)
        pcall(p.setAngularVelocity, p, 0)
        pcall(p.freeze, p, true)                       -- frozen in place
        paint(p, CONFIG.GOLD, CONFIG.GOLD_SHADE)       -- metallic gold
        if CONFIG.FROST_FLASH then pcall(p.setTemperature, p, CONFIG.FROST_TEMP) end
        S.goldPart[p._id] = rootId
        -- breakable: listen for hard impacts
        local ok, cb = pcall(p.subscribeCollisionEnter, p, function(hitter)
            local ok2, err = pcall(onGoldHit, hitter, rootId, p)
            if not ok2 then reportError("gold hit", err, S.t) end
        end)
        if ok and cb then g.cbs[#g.cbs + 1] = { e = p, cb = cb } end
    end
    S.golden[rootId] = g
    S.goldenCount = S.goldenCount + 1

    -- The gold spreads outward from the touching hand: nearest parts first.
    local hx, hy = getPos(hand)
    if not hx then hx, hy = getPos(root) end
    if CONFIG.VICTIM_OVERLAY and hx then
        for i = 1, #parts do
            local px, py = getPos(parts[i])
            local d = px and sqrt((px - hx) ^ 2 + (py - hy) ^ 2) or 0
            S.spread[#S.spread + 1] = { part = parts[i], at = S.t + d / max(CONFIG.SPREAD_SPEED, 0.1) }
        end
    end
    if hx then sparkleBurst(hx, hy); goldFlash(hx, hy) end
    playSound(CONFIG.SOUND_GOLD)
    playInstruments(CONFIG.PLAY_GOLD)
    dbg("turned to gold:", rootId, nameOf(root))
end

-- A hand touched something.
onHandTouch = function(other, hand)
    local oid = idOf(other)
    if not oid or S.overlayIds[oid] then return end
    goldify(oid, hand)
end

---------------------------------------------------------------------
-- 7. SHATTERING
---------------------------------------------------------------------
onGoldHit = function(hitter, rootId, part)
    local g = S.golden[rootId]
    if not g or g.queued then return end
    if S.t - g.t < CONFIG.SHATTER_GRACE then return end
    local hid = idOf(hitter)
    if not hid or S.goldPart[hid] == rootId then return end
    if S.effects[hid] or S.overlayIds[hid] or S.pieces[hid] then return end   -- our own effects
    if isMelonPart(hid) and not CONFIG.HANDS_CAN_SHATTER then return end

    local h = Entity(hid)
    local vx, vy = getVel(h)
    local speed = sqrt(vx * vx + vy * vy)
    local mass = call(h, "getMass")
    if type(mass) ~= "number" or mass <= 0 then mass = 1 end
    local k = CONFIG.WHOLE_SHATTER_MULT
    if speed >= CONFIG.SHATTER_SPEED * k and speed * mass >= CONFIG.SHATTER_IMPULSE * k then
        g.queued = true                                   -- whole statue
        S.shatterQueue[#S.shatterQueue + 1] = { root = rootId, vx = vx, vy = vy }
        dbg("statue shatter queued:", rootId, "speed", speed)
    elseif speed >= CONFIG.SHATTER_SPEED and speed * mass >= CONFIG.SHATTER_IMPULSE and part then
        S.shatterQueue[#S.shatterQueue + 1] = { root = rootId, part = part, vx = vx, vy = vy }
        dbg("limb break queued:", part._id, "speed", speed)
    end
end

local function forgetGolden(rootId)
    local g = S.golden[rootId]
    if not g then return end
    for i = 1, #g.cbs do
        local c = g.cbs[i]
        pcall(c.e.unsubscribeCollisionEnter, c.e, c.cb)
    end
    for i = 1, #g.parts do S.goldPart[g.parts[i]._id] = nil end
    S.golden[rootId] = nil
    S.goldenCount = S.goldenCount - 1
end

-- Replace a list of parts with golden pieces flying outward.
local function burstIntoPieces(partList, ix, iy)
    local area, sx, sy, n = 0, 0, 0, 0
    local positions = {}
    for i = 1, #partList do
        local p = partList[i]
        local x, y = getPos(p)
        if x then
            local ok, w, h = pcall(p.getSize, p)
            if not ok or type(w) ~= "number" or type(h) ~= "number" then w, h = 0.5, 0.5 end
            area = area + abs(w * h)
            sx, sy, n = sx + x, sy + y, n + 1
            positions[#positions + 1] = { x = x, y = y, w = abs(w), h = abs(h) }
        end
        if isValid(p) then pcall(p.delete, p) end
    end
    if n == 0 then return 0 end
    local cx, cy = sx / n, sy / n
    local count = clamp(floor(area * CONFIG.PIECES_PER_M2 + 0.5), CONFIG.PIECES_MIN, CONFIG.PIECES_MAX)
    local im = sqrt(ix * ix + iy * iy)
    local dirx, diry = 0, 0
    if im > 0.01 then dirx, diry = ix / im, iy / im end
    for i = 1, count do
        local src = positions[(i - 1) % #positions + 1]
        local px = src.x + (rnd() - 0.5) * src.w
        local py = src.y + (rnd() - 0.5) * src.h
        local ax, ay = px - cx, py - cy
        local al = sqrt(ax * ax + ay * ay)
        if al < 0.01 then ax, ay, al = rnd() - 0.5, 0.5, 0.7 end
        local sp = CONFIG.PIECE_SPEED * (0.5 + rnd())
        requestSpawn(CONFIG.PIECE_ALIASES[rnd(1, #CONFIG.PIECE_ALIASES)], px, py, {
            role = "piece",
            vx = ax / al * sp + dirx * sp * 0.6,
            vy = ay / al * sp + diry * sp * 0.6 + 1.5,
            scale = CONFIG.PIECE_SCALE[1] + rnd() * (CONFIG.PIECE_SCALE[2] - CONFIG.PIECE_SCALE[1]),
        })
    end
    sparkleBurst(cx, cy)
    return count
end

-- job = { root, part (optional: break only that limb), vx, vy }
local function shatter(job)
    local g = S.golden[job.root]
    if not g then return end
    if job.part then
        -- break off one limb; the rest of the statue stays frozen gold
        local keep = {}
        for i = 1, #g.parts do
            if g.parts[i]._id ~= job.part._id then keep[#keep + 1] = g.parts[i] end
        end
        if #keep == #g.parts then return end      -- already gone
        for i = #g.cbs, 1, -1 do
            if g.cbs[i].e._id == job.part._id then
                pcall(job.part.unsubscribeCollisionEnter, job.part, g.cbs[i].cb)
                table.remove(g.cbs, i)
            end
        end
        S.goldPart[job.part._id] = nil
        g.parts = keep
        local c = burstIntoPieces({ job.part }, job.vx, job.vy)
        playSound(CONFIG.SOUND_LIMB)
        playInstruments(CONFIG.PLAY_LIMB)
        dbg("limb broke off", job.part._id, "->", c, "pieces")
        if #keep == 0 then forgetGolden(job.root) end
        return
    end
    local parts = g.parts
    forgetGolden(job.root)
    local px, py = getPos(parts[1])
    if px then goldFlash(px, py) end
    local c = burstIntoPieces(parts, job.vx, job.vy)
    playSound(CONFIG.SOUND_SHATTER)
    playInstruments(CONFIG.PLAY_SHATTER)
    dbg("statue shattered", job.root, "->", c, "pieces")
end

---------------------------------------------------------------------
-- 8. SPAWN CALLBACK
---------------------------------------------------------------------
function OnSpawned(requestId, entities, reason)
    local ok, err = pcall(function()
        local plan = takePlan(requestId)
        if not plan then return end
        local n = (type(entities) == "table") and seqLen(entities) or 0
        if plan.role == "spark" and n == 0 then S.effectCount = S.effectCount - 1 end
        if n == 0 then
            if plan.role == "melon" then log("[Midas] could not spawn the melon: " .. tostring(reason)) end
            if plan.role == "overlay" and plan.kind == "hand"
                and S.blockAliasIdx < #CONFIG.HAND_BLOCK_ALIASES then
                S.blockAliasIdx = S.blockAliasIdx + 1          -- try the next block type
                coverPart(plan.part, "hand")
            elseif plan.role == "overlay" then
                log("[Midas] could not spawn gold plate '" .. CONFIG.OVERLAY_ALIAS .. "': " .. tostring(reason))
            end
            return
        end
        if plan.role == "instrument" then
            local e = toEntity(entities[1])
            if e then
                prepareDevice(e)
                if not CONFIG.INSTRUMENTS_VISIBLE then
                    addFixup(e, "instrument", function(o)
                        pcall(o.setCollisionEnabled, o, false)
                        pcall(o.freeze, o, true)
                        pcall(o.setVisible, o, false)
                        pcall(o.setScale, o, CONFIG.INSTRUMENT_SCALE, CONFIG.INSTRUMENT_SCALE)
                        pcall(o.setColor, o, 1, 1, 1, 0)   -- fully transparent as well
                    end, nil)
                end
                S.dev.inst[plan.name] = e
                local can = call(e, "canBeActivated")
                log("[Midas] instrument " .. plan.name .. " ready (can be activated: "
                    .. tostring(truthy(can)) .. ")")
            end
            return
        end
        if plan.role == "overlay" then
            local b = toEntity(entities[1])
            if b then
                S.overlayIds[b._id] = true
                if not isValid(plan.part) or (plan.kind == "gold" and not S.goldPart[plan.part._id]) then
                    pcall(b.delete, b)                    -- part already gone
                    S.overlayIds[b._id] = nil
                    return
                end
                local mult = (plan.kind == "hand") and CONFIG.HAND_BLOCK_SIZE or CONFIG.OVERLAY_SIZE
                local sx, sy = nil, nil
                local ok1, hw, hh = pcall(plan.part.getSize, plan.part)
                local ok2, bw, bh = pcall(b.getSize, b)
                if ok1 and ok2 and type(hw) == "number" and type(bw) == "number"
                    and type(hh) == "number" and type(bh) == "number" and bw > 0 and bh > 0 then
                    sx, sy = clamp(abs(hw / bw) * mult, 0.03, 8), clamp(abs(hh / bh) * mult, 0.03, 8)
                end
                local c = (plan.kind == "hand") and CONFIG.HAND_BLOCK_COLOR
                    or (plan.kind == "melon") and CONFIG.MELON_GOLD or CONFIG.GOLD
                local r, g, bl = goldColor(c, plan.kind == "gold" and CONFIG.GOLD_SHADE or 0)
                addFixup(b, "plate", function(o)
                    pcall(o.setCollisionEnabled, o, false)   -- never hits anything
                    pcall(o.setGravityScale, o, 0)
                    pcall(o.freeze, o, true)
                    pcall(o.setVelocity, o, 0, 0)
                    if sx then pcall(o.setScale, o, sx, sy) end
                    pcall(o.setColor, o, r, g, bl, 1)
                end, sx and max(sx, sy) < 0.8 and max(sx, sy) or nil)
                local x, y = getPos(plan.part)
                if x then pcall(b.setPosition, b, x, y) end
                local a = call(plan.part, "getAngle")
                if type(a) == "number" then pcall(b.setAngle, b, a) end
                S.overlays[#S.overlays + 1] = { e = b, part = plan.part, kind = plan.kind }
                if S.melon then S.melon.set[b._id] = true end   -- never turned to gold
            end
            return
        end
        if plan.role == "melon" then
            local ids = {}
            for i = 1, n do ids[i] = idOf(entities[i]) end
            bindMelon(toEntity(entities[1]), ids)
            return
        end
        for i = 1, n do
            local e = toEntity(entities[i])
            if e then
                if plan.role == "spark" then
                    local r, g, b = goldColor(CONFIG.GOLD, 0.08)
                    S.effects[e._id] = { e = e, expire = S.t + CONFIG.SPARKLE_LIFE }
                    pcall(e.setVelocity, e, plan.vx, plan.vy)
                    addFixup(e, "spark", function(o)
                        pcall(o.setCollisionEnabled, o, false)
                        pcall(o.setScale, o, CONFIG.SPARKLE_SCALE, CONFIG.SPARKLE_SCALE)
                        pcall(o.setGravityScale, o, 0.3)
                        pcall(o.setColor, o, r, g, b, 1)
                    end, CONFIG.SPARKLE_SCALE)
                elseif plan.role == "piece" then
                    pcall(e.setAngle, e, rnd() * 360)
                    local r, g, b = goldColor(CONFIG.GOLD, CONFIG.GOLD_SHADE)
                    addFixup(e, "piece", function(o)
                        pcall(o.setScale, o, plan.scale, plan.scale)
                        pcall(o.setColor, o, r, g, b, 1)
                    end, nil)
                    pcall(e.setVelocity, e, plan.vx, plan.vy)
                    pcall(e.setAngularVelocity, e, (rnd() * 2 - 1) * 8)
                    trackPiece(e)
                end
            end
        end
    end)
    if not ok then reportError("OnSpawned", err, S.t) end
end

---------------------------------------------------------------------
-- 9. CONTINUOUS UPDATE
---------------------------------------------------------------------
local function ensureMelon()
    if S.melon and isValid(S.melon.core) then return true end
    if S.melon then
        log("[Midas] the golden melon is gone")
        for i = 1, #S.handBlocks do
            if isValid(S.handBlocks[i].e) then pcall(S.handBlocks[i].e.delete, S.handBlocks[i].e) end
        end
        S.melon, S.hands, S.handBlocks = nil, {}, {}
    end
    local wired = type(inputs) == "table" and type(inputs.entity) == "table"
        and toEntity(inputs.entity[CONFIG.MELON_INPUT])
    if wired and isValid(wired) then
        bindMelon(wired)
        return true
    end
    if not S.spawnTried then
        S.spawnTried = true
        local x, y = 0, 0
        if camera and camera.getPosition then
            local ok, cx, cy = pcall(camera.getPosition)
            if ok and type(cx) == "number" and type(cy) == "number" then x, y = cx, cy end
        end
        if not requestSpawn(CONFIG.MELON_ALIAS, x + CONFIG.SPAWN_OFFSET[1],
                y + CONFIG.SPAWN_OFFSET[2], { role = "melon" }) then
            log("[Midas] spawn.create is unavailable: wire a creature into input '"
                .. CONFIG.MELON_INPUT .. "'")
        end
    end
    return false
end

local function updateGolden()
    -- gold plates appearing as the gold spreads
    if #S.spread > 0 then
        local keep = {}
        for i = 1, #S.spread do
            local sp = S.spread[i]
            if S.t >= sp.at then
                if S.goldPart[sp.part._id] then coverPart(sp.part, "gold") end
            else
                keep[#keep + 1] = sp
            end
        end
        S.spread = keep
    end
    -- frozen FOREVER: every part of every statue is re-frozen regularly
    if S.t >= S.nextFreeze then
        S.nextFreeze = S.t + CONFIG.FREEZE_REFRESH
        for _, g in pairs(S.golden) do
            for i = 1, #g.parts do
                local p = g.parts[i]
                pcall(p.freeze, p, true)
                pcall(p.setVelocity, p, 0, 0)
                pcall(p.setAngularVelocity, p, 0)
            end
        end
    end
    -- gold glitter falling from the hands
    if CONFIG.HAND_GLITTER_EVERY > 0 and not S.broken.spark and S.t >= S.nextGlitter and S.effectCount < CONFIG.MAX_EFFECTS then
        S.nextGlitter = S.t + CONFIG.HAND_GLITTER_EVERY
        for i = 1, #S.hands do
            local x, y = getPos(S.hands[i].e)
            if x and S.effectCount < CONFIG.MAX_EFFECTS then
                requestSpawn(CONFIG.SPARKLE_ALIAS, x + (rnd() - 0.5) * 0.2, y,
                    { role = "spark", vx = (rnd() - 0.5) * 0.6, vy = -0.5 })
                S.effectCount = S.effectCount + 1
            end
        end
    end
    for rootId, g in pairs(S.golden) do
        if not isValid(g.parts[1]) then
            forgetGolden(rootId)
        elseif g.frostUntil and S.t >= g.frostUntil then
            g.frostUntil = nil
            if CONFIG.FROST_FLASH then
                for i = 1, #g.parts do pcall(g.parts[i].setTemperature, g.parts[i], CONFIG.NORMAL_TEMP) end
            end
        end
    end
    -- metallic glint: a few random golden parts flash brighter for one step
    if S.t >= S.nextGlint and S.goldenCount > 0 then
        S.nextGlint = S.t + CONFIG.GLINT_INTERVAL
        local k = 0
        for _, g in pairs(S.golden) do
            if k >= CONFIG.GLINT_COUNT then break end
            if rnd() < 0.5 then
                local p = g.parts[rnd(1, #g.parts)]
                local b = 1 + CONFIG.GLINT_BOOST
                pcall(p.setColor, p, clamp(CONFIG.GOLD[1] * b, 0, 1),
                    clamp(CONFIG.GOLD[2] * b, 0, 1), clamp(CONFIG.GOLD[3] * b + 0.15, 0, 1), 1)
                g.glintPart = p
                k = k + 1
            elseif g.glintPart then
                paint(g.glintPart, CONFIG.GOLD, CONFIG.GOLD_SHADE)
                g.glintPart = nil
            end
        end
    end
end

local function cleanup()
    for id, fx in pairs(S.effects) do
        if S.t >= fx.expire or not isValid(fx.e) then
            if isValid(fx.e) then pcall(fx.e.delete, fx.e) end
            S.effects[id] = nil
            S.effectCount = S.effectCount - 1
        end
    end
    if CONFIG.PIECE_LIFETIME > 0 then
        for id, p in pairs(S.pieces) do
            if S.t - p.t >= CONFIG.PIECE_LIFETIME then
                if isValid(p.e) then pcall(p.e.delete, p.e) end
                S.pieces[id] = nil
                S.pieceCount = S.pieceCount - 1
            end
        end
    end
    for req, p in pairs(S.pending) do
        if S.t >= p.expire then
            S.pending[req] = nil
            if #S.pendingOrder > 200 then S.pendingOrder = {} end
            if p.role == "spark" then S.effectCount = S.effectCount - 1 end
        end
    end
end

local function tick()
    S.t = now() or (S.t + 0.05)
    if not ensureMelon() then return end
    if #S.shatterQueue > 0 then
        local q = S.shatterQueue
        S.shatterQueue = {}
        for i = 1, #q do shatter(q[i]) end
    end
    updateDevices()
    spawnInstruments()
    updateInstruments()
    updateGolden()
    updateHandBlocks()
    updateFixups()
    cleanup()
    writeDeviceOutputs()
    if type(outputs) == "table" then
        pcall(function() outputs.num.golden = S.goldenCount end)
    end
end

function OnInit()
    pcall(function() math.randomseed((os and os.time and os.time() or 0)) end)
    log("[Midas] Midas chip loaded")
end

function OnTick()
    local ok, err = pcall(tick)
    if not ok then reportError("OnTick", err, S.t) end
end

function OnDestroy()
    for _, e in pairs(S.dev.inst) do if isValid(e) then pcall(e.delete, e) end end
    for i = 1, #S.overlays do
        if isValid(S.overlays[i].e) then pcall(S.overlays[i].e.delete, S.overlays[i].e) end
    end
    for rootId in pairs(S.golden) do pcall(forgetGolden, rootId) end
    for id, fx in pairs(S.effects) do if isValid(fx.e) then pcall(fx.e.delete, fx.e) end end
    for i = 1, #S.hands do
        local h = S.hands[i]
        if h.cb then pcall(h.e.unsubscribeCollisionEnter, h.e, h.cb) end
    end
end
