--[[
=====================================================================
  PHILIP — E.G.O. (Wedge Office Reception)  ·  Melon Sandbox Lua Chip
=====================================================================

  Buttons (UI Controller, wired into this chip's number inputs):
    ACTIVATE E.G.O.   -> input "activate"
    DEACTIVATE E.G.O. -> input "deactivate"
    FIRE SLASH        -> input "slash"
    E.G.O. WALK       -> input "walk"     (toggle: walk / stop)
    TURN              -> input "turn"     (flip facing direction)

  Your textures live in Melon Sandbox MODS (the Lua API cannot load
  images). The chip spawns / uses them:
    Normal Philip     creature mod  CONFIG.NORMAL_BODY_MOD  (or wire input "philip")
    E.G.O. Philip     creature mod  CONFIG.EGO_BODY_MOD     (or wire input "philip_ego")
    E.G.O. weapon     item mod      CONFIG.WEAPON_MOD       (or wire input "weapon")
    Fire effect       item mod      CONFIG.FIRE_MOD
    Slash effect      item mod      CONFIG.SLASH_MOD
  Anything missing falls back to a stock game item (CONFIG.*_FALLBACK)
  or, for the E.G.O. body, to tinting the normal body.

  Real API used (Lua Chip, Update 36+):
    Entity(id): getPosition setPosition getAngle setAngle getVelocity
      setVelocity getColor setColor setVisible setScale freeze
      freezeRotation setCollisionEnabled setGravityScale ignite extinguish
      setTemperature getChildren getRoot getMass isValid delete
      subscribeCollisionEnter
    spawn.create / spawn.createMod / spawn.getMods / OnSpawned
    env.time  camera.getPosition  inputs.*  outputs.*
  Not in the API (see README): image/sprite loading, sound, particles.
=====================================================================
]]

---------------------------------------------------------------------
-- 0. CONFIGURATION
---------------------------------------------------------------------
local CONFIG = {
    -- ---------- Bodies / items (mod display names; "" = don't use) ----------
    NORMAL_BODY_MOD      = "Philip",
    EGO_BODY_MOD         = "Philip EGO",
    WEAPON_MOD           = "Philip EGO Weapon",
    FIRE_MOD             = "Philip Fire",
    SLASH_MOD            = "Philip Slash",

    -- Fallbacks (stock spawn-menu aliases) when a mod is not installed
    NORMAL_BODY_FALLBACK = "living_melon",
    WEAPON_FALLBACK      = "spiked_staff",
    FIRE_FALLBACK        = "wooden_stick",
    SLASH_FALLBACK       = "wooden_lath",
    EGO_TINT             = { 1.0, 0.55, 0.35 }, -- used if no E.G.O. body exists

    -- ---------- Inputs ----------
    IN_NORMAL = "philip", IN_EGO = "philip_ego", IN_WEAPON = "weapon",
    IN_HAND   = "hand",   -- optional: wire the forearm so the weapon sits in the hand
    BTN_ACTIVATE = "activate", BTN_DEACTIVATE = "deactivate",
    BTN_SLASH = "slash", BTN_WALK = "walk", BTN_TURN = "turn",

    -- ---------- Animation speed ----------
    ANIM_SPEED           = 1.0,   -- global: 2.0 = everything twice as fast
    ACTIVATE_TIME        = 1.6,   -- seconds
    ACTIVATE_FRAMES      = 16,
    DEACTIVATE_TIME      = 1.2,
    DEACTIVATE_FRAMES    = 12,
    SLASH_TIME           = 0.45,
    SLASH_FRAMES         = 9,
    WALK_FRAMES          = 8,     -- frames per walk cycle
    WALK_CYCLE_TIME      = 0.8,
    IDLE_CYCLE_TIME      = 2.4,

    -- ---------- Fire intensity ----------
    FIRE_INTENSITY       = 1.0,   -- scales aura size/count, embers, heat
    AURA_COUNT           = 8,     -- flames circling Philip while transforming
    AURA_RADIUS          = 1.3,
    AURA_SPIN            = 4.0,   -- rad/s
    WEAPON_ON_FIRE       = true,  -- weapon burns while E.G.O. is active
    EMBER_INTERVAL       = 0.5,   -- seconds between walking embers (0 = none)
    EMBER_LIFETIME       = 0.8,
    HEAT                 = 600,   -- setTemperature on things the slash hits

    -- ---------- Fire slash ----------
    SLASH_SIZE           = 1.0,   -- scale of each slash piece and of the arc
    SLASH_SEGMENTS       = 7,     -- pieces forming the crescent
    SLASH_ARC_DEG        = 120,
    SLASH_RADIUS         = 1.4,
    SLASH_FORWARD        = 1.2,   -- distance in front of Philip
    SLASH_SPEED          = 14.0,  -- travel speed (m/s)
    SLASH_LIFETIME       = 0.9,
    SLASH_PUSH           = 6.0,   -- knock-back on hit (m/s)
    SLASH_COOLDOWN       = 1.2,   -- seconds
    SLASH_COLORS         = { {1.0, 0.45, 0.05}, {1.0, 0.85, 0.15}, {0.95, 0.15, 0.05} },

    -- ---------- Movement / weapon ----------
    WALK_SPEED           = 2.2,
    WALK_ACCEL           = 8.0,
    STEP_BOB             = 0.9,   -- upward dv on each step (walk animation)
    WEAPON_OFFSET        = { 0.55, 0.15 }, -- from body core when no hand is wired
    WEAPON_REST_ANGLE    = -35,   -- degrees (mirrored by facing)
    WEAPON_SWING_FROM    = 110,   -- slash swing start angle
    WEAPON_SWING_TO      = -80,   -- slash swing end angle
    KEEP_UPRIGHT         = true,
    START_FACING         = 1,     -- 1 = right, -1 = left

    MAX_EFFECTS          = 40,
    DEBUG                = false,
}

---------------------------------------------------------------------
-- 1. SAFE HELPERS
---------------------------------------------------------------------
local unpack = table.unpack or unpack
local abs, sqrt, min, max, floor = math.abs, math.sqrt, math.min, math.max, math.floor
local cos, sin, rad, pi = math.cos, math.sin, math.rad, math.pi
local rnd = math.random
local log = print or function() end
local lastErrT = -10

local function dbg(...) if CONFIG.DEBUG then log("[Philip]", ...) end end
local function reportError(where, err, t)
    if (t or 0) - lastErrT >= 1 then
        lastErrT = t or 0
        log("[Philip][error] " .. tostring(where) .. ": " .. tostring(err))
    end
end
local function truthy(v)
    if v == nil or v == false then return false end
    if type(v) == "number" then return v ~= 0 end
    return true
end
local function clamp(v, a, b) if v < a then return a elseif v > b then return b end return v end
local function lerp(a, b, t) return a + (b - a) * t end
local function smooth(t) return t * t * (3 - 2 * t) end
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
    t = 0, lastT = nil,
    mode = "loading",       -- loading | normal | activating | ego | deactivating
    walking = false, facing = CONFIG.START_FACING,
    normal = nil, ego = nil,  -- body records (see makeBody)
    egoIsTint = false,        -- no E.G.O. body: tint the normal one instead
    weapon = nil, weaponSpawned = false, hand = nil,
    anim = nil,               -- current exclusive animation
    slashReadyAt = 0, nextEmber = 0, walkPhase = 0, lastStep = 0,
    buttons = {},             -- previous button values (edge detection)
    pending = {},             -- spawn requestId -> plan
    effects = {}, effectCount = 0,
    aura = {},                -- flames orbiting during (de)activation
    modAliases = nil,
    status = "loading",
}

---------------------------------------------------------------------
-- 3. INPUTS / BUTTONS
---------------------------------------------------------------------
local function inputSub(kind)
    if type(inputs) ~= "table" or type(inputs[kind]) ~= "table" then return nil end
    return inputs[kind]
end
local function inputEntity(name)
    local t = inputSub("entity")
    local e = t and toEntity(t[name])
    if e and isValid(e) then return e end
    return nil
end
-- true only on the tick the button goes from up to down (rising edge)
local function pressed(name)
    local t = inputSub("num")
    local v = t and t[name]
    local down = type(v) == "number" and v > 0.5
    local was = S.buttons[name] == true
    S.buttons[name] = down
    return down and not was
end

---------------------------------------------------------------------
-- 4. BODIES (normal / E.G.O.) — collect parts, store original colours
---------------------------------------------------------------------
local function makeBody(e, extraIds)
    local root = Entity(rootIdOf(e._id))
    local parts, seen = {}, {}
    local function add(id)
        if id and id ~= 0 and id ~= -1 and not seen[id] then
            seen[id] = true
            local p = Entity(id)
            local r, g, b, a = call(p, "getColor")
            parts[#parts + 1] = { e = p, r = r or 1, g = g or 1, b = b or 1, a = a or 1 }
        end
    end
    add(root._id); add(e._id)
    local ch = call(root, "getChildren")
    for i = 1, min(seqLen(ch), 32) do add(idOf(ch[i])) end
    if type(extraIds) == "table" then for i = 1, #extraIds do add(extraIds[i]) end end

    local core, best = e, -1
    for i = 1, #parts do
        local m = call(parts[i].e, "getMass")
        if type(m) == "number" and m > best and getPos(parts[i].e) then
            best, core = m, parts[i].e
        end
    end
    local set = {}
    for i = 1, #parts do set[parts[i].e._id] = true end
    return { root = root, core = core, parts = parts, set = set }
end

local function bodyValid(b) return b ~= nil and isValid(b.core) end

-- colour: blend original colour toward tint by k, with alpha a
local function paintBody(b, a, tint, k)
    if not b then return end
    for i = 1, #b.parts do
        local p = b.parts[i]
        local r, g, bl = p.r, p.g, p.b
        if tint and k and k > 0 then
            r, g, bl = lerp(r, r * tint[1], k), lerp(g, g * tint[2], k), lerp(bl, bl * tint[3], k)
        end
        pcall(p.e.setColor, p.e, r, g, bl, p.a * a)
    end
end

local function showBody(b, flag)
    if not b then return end
    for i = 1, #b.parts do pcall(b.parts[i].e.setVisible, b.parts[i].e, flag) end
end

-- active = takes part in physics; inactive = frozen ghost without collisions
local function setBodyActive(b, active)
    if not b then return end
    for i = 1, #b.parts do
        local p = b.parts[i].e
        pcall(p.setCollisionEnabled, p, active)
        pcall(p.freeze, p, not active)
        if active then pcall(p.setVelocity, p, 0, 0) end
    end
    if active and CONFIG.KEEP_UPRIGHT then pcall(b.core.freezeRotation, b.core, true) end
end

-- Move a whole (ragdoll) body so its core lands on (x, y), keeping the
-- relative layout of all parts (proportions preserved).
local function moveBodyTo(b, x, y)
    local cx, cy = getPos(b.core)
    if not cx then return end
    local dx, dy = x - cx, y - cy
    for i = 1, #b.parts do
        local p = b.parts[i].e
        local px, py = getPos(p)
        if px then pcall(p.setPosition, p, px + dx, py + dy) end
    end
end

local function activeBody()
    if (S.mode == "ego" or S.mode == "deactivating") and S.ego and not S.egoIsTint then
        return S.ego
    end
    return S.normal
end

local function isOwn(id)
    return (S.normal and S.normal.set[id]) or (S.ego and S.ego.set[id])
        or (S.weapon and id == S.weapon._id)
end

---------------------------------------------------------------------
-- 5. SPAWNING (mods with fallbacks) & EFFECT LIFETIMES
---------------------------------------------------------------------
-- Map mod display name -> alias using spawn.getMods() ("Display|alias").
local function modAlias(name)
    if name == nil or name == "" then return nil end
    if S.modAliases == nil then
        S.modAliases = {}
        if spawn and spawn.getMods then
            local ok, list = pcall(spawn.getMods)
            if ok and type(list) == "table" then
                for i = 1, seqLen(list) do
                    local entry = tostring(list[i])
                    local d, a = string.match(entry, "^(.-)|([^|]+)$")
                    d, a = d or entry, a or entry
                    S.modAliases[string.lower(d)] = a
                    S.modAliases[string.lower(a)] = a
                end
            end
        end
    end
    return S.modAliases[string.lower(name)]
end

-- Spawn a mod if installed, else the stock fallback alias. plan.role tells
-- OnSpawned what to do with the result.
local function spawnThing(modName, fallback, x, y, plan)
    if not spawn then return false end
    local ok, req
    local alias = modAlias(modName)
    if alias and spawn.createMod then
        ok, req = pcall(spawn.createMod, alias, x, y)
        plan.source = "mod " .. alias
    end
    if (not ok or req == nil) and fallback and fallback ~= "" and spawn.create then
        ok, req = pcall(spawn.create, fallback, x, y)
        plan.source = "item " .. fallback
    end
    if not ok or req == nil then return false end
    plan.expireReq = S.t + 6
    S.pending[req] = plan
    return true
end

local function addEffect(e, life)
    S.effectCount = S.effectCount + 1
    S.effects[e._id] = { e = e, expire = S.t + life }
end

local function removeEffect(id)
    local fx = S.effects[id]
    if not fx then return end
    if isValid(fx.e) then pcall(fx.e.delete, fx.e) end
    S.effects[id] = nil
    S.effectCount = S.effectCount - 1
end

local function cleanupEffects()
    for id, fx in pairs(S.effects) do
        if S.t >= fx.expire or not isValid(fx.e) then removeEffect(id) end
    end
    for req, p in pairs(S.pending) do
        if S.t >= p.expireReq then S.pending[req] = nil end
    end
end

-- A visual flame: a spawned object, ghosted (no collision, no gravity), on fire.
local function spawnFlame(x, y, life, plan)
    if S.effectCount >= CONFIG.MAX_EFFECTS then return false end
    plan = plan or {}
    plan.role = plan.role or "fx"
    plan.life = life
    plan.ghost = (plan.ghost ~= false)
    plan.ignite = true
    return spawnThing(CONFIG.FIRE_MOD, CONFIG.FIRE_FALLBACK, x, y, plan)
end

---------------------------------------------------------------------
-- 6. WEAPON — appear / follow hand / disappear
---------------------------------------------------------------------
local function weaponAnchor()
    local b = activeBody()
    if S.hand and isValid(S.hand) then
        local hx, hy = getPos(S.hand)
        if hx then return hx, hy end
    end
    local cx, cy = getPos(b and b.core)
    if not cx then return nil end
    return cx + S.facing * CONFIG.WEAPON_OFFSET[1], cy + CONFIG.WEAPON_OFFSET[2]
end

-- Place weapon each tick. extraAngle = swing/bob from animations.
local function updateWeapon(extraAngle, bob)
    local w = S.weapon
    if not (w and isValid(w)) then return end
    local x, y = weaponAnchor()
    if not x then return end
    pcall(w.setPosition, w, x, y + (bob or 0))
    pcall(w.setAngle, w, S.facing * (CONFIG.WEAPON_REST_ANGLE + (extraAngle or 0)))
    pcall(w.setVelocity, w, 0, 0)
end

local function weaponAlpha(a, glow)
    local w = S.weapon
    if not (w and isValid(w)) then return end
    local g = glow or 1
    pcall(w.setColor, w, 1, clamp(0.75 * g + 0.25, 0, 1), clamp(0.5 * g, 0, 1), a)
end

local function showWeapon(flag)
    local w = S.weapon
    if not (w and isValid(w)) then return end
    pcall(w.setVisible, w, flag)
    pcall(w.setCollisionEnabled, w, false)   -- never collides with Philip
    pcall(w.freeze, w, true)                 -- positioned by script, not physics
    if flag and CONFIG.WEAPON_ON_FIRE then pcall(w.ignite, w)
    elseif not flag then pcall(w.extinguish, w) end
end

local function ensureWeapon()
    if S.weapon and isValid(S.weapon) then return end
    local wired = inputEntity(CONFIG.IN_WEAPON)
    if wired then
        S.weapon = wired
        S.weaponSpawned = false
        showWeapon(false)
        return
    end
    if S.weaponReq then return end
    local x, y = weaponAnchor()
    if not x then return end
    S.weaponReq = spawnThing(CONFIG.WEAPON_MOD, CONFIG.WEAPON_FALLBACK, x, y, { role = "weapon" })
end

---------------------------------------------------------------------
-- 7. ANIMATION SYSTEM — one exclusive animation at a time, frame based
---------------------------------------------------------------------
-- def = { name, time, frames, onStart(), onFrame(k, p), onTick(p), onEnd() }
local function playAnim(def)
    if S.anim then return false end
    local dur = def.time / max(0.05, CONFIG.ANIM_SPEED)
    S.anim = { def = def, t0 = S.t, dur = dur, frame = -1 }
    if def.onStart then def.onStart() end
    dbg("anim start", def.name)
    return true
end

local function stepAnim()
    local a = S.anim
    if not a then return end
    local p = clamp((S.t - a.t0) / a.dur, 0, 1)
    local frame = min(a.def.frames - 1, floor(p * a.def.frames))
    if frame ~= a.frame then
        a.frame = frame
        if a.def.onFrame then a.def.onFrame(frame, (frame + 1) / a.def.frames) end
    end
    if a.def.onTick then a.def.onTick(p) end
    if p >= 1 then
        S.anim = nil
        if a.def.onEnd then a.def.onEnd() end
        dbg("anim end", a.def.name)
    end
end

-- Flames orbiting the body; radius/alpha driven by the current animation.
local function spawnAura(life)
    local b = activeBody()
    local cx, cy = getPos(b and b.core)
    if not cx then return end
    S.aura = {}
    local n = max(1, floor(CONFIG.AURA_COUNT * CONFIG.FIRE_INTENSITY + 0.5))
    for i = 1, n do
        local a0 = (i - 1) / n * 2 * pi
        spawnFlame(cx + cos(a0) * CONFIG.AURA_RADIUS, cy + sin(a0) * CONFIG.AURA_RADIUS, life,
            { role = "aura", a0 = a0, scale = 0.6 * CONFIG.FIRE_INTENSITY })
    end
end

local function updateAura(radiusK)
    local b = activeBody()
    local cx, cy = getPos(b and b.core)
    if not cx then return end
    local R = CONFIG.AURA_RADIUS * radiusK
    for i = 1, #S.aura do
        local f = S.aura[i]
        if isValid(f.e) then
            local a = f.a0 + S.t * CONFIG.AURA_SPIN
            pcall(f.e.setPosition, f.e, cx + cos(a) * R, cy + sin(a) * R * 1.2)
        end
    end
end

---------------------------------------------------------------------
-- 8. TRANSFORMATION — activation / deactivation
---------------------------------------------------------------------
local ANIM_ACTIVATE, ANIM_DEACTIVATE -- defined below

local function activateEGO()
    if S.mode ~= "normal" then
        S.status = "E.G.O. unavailable (" .. S.mode .. ")"
        return
    end
    if not bodyValid(S.normal) then return end
    ensureWeapon()
    if playAnim(ANIM_ACTIVATE) then S.mode = "activating" end
end

local function deactivateEGO()
    if S.mode ~= "ego" then
        S.status = "E.G.O. is not active"
        return
    end
    if S.anim then return end          -- wait for the slash to finish
    S.walking = false
    if playAnim(ANIM_DEACTIVATE) then S.mode = "deactivating" end
end

ANIM_ACTIVATE = {
    name = "activate", time = CONFIG.ACTIVATE_TIME, frames = CONFIG.ACTIVATE_FRAMES,
    onStart = function()
        local cx, cy = getPos(S.normal.core)
        if S.ego and not S.egoIsTint and cx then
            -- E.G.O. body appears exactly where Philip stands, as a ghost
            moveBodyTo(S.ego, cx, cy)
            setBodyActive(S.ego, false)
            paintBody(S.ego, 0)
            showBody(S.ego, true)
        end
        setBodyActive(S.normal, false)       -- hold still while transforming
        spawnAura(CONFIG.ACTIVATE_TIME / max(0.05, CONFIG.ANIM_SPEED) + 0.4)
        S.status = "activating E.G.O."
    end,
    onFrame = function(k, p)
        local e = smooth(p)
        if S.egoIsTint or not S.ego then
            paintBody(S.normal, 1, CONFIG.EGO_TINT, e)          -- fallback "texture"
        else
            paintBody(S.normal, 1 - e, CONFIG.EGO_TINT, e)      -- burn away
            paintBody(S.ego, e)                                 -- E.G.O. fades in
        end
        if S.weapon and isValid(S.weapon) then
            if k == 0 then showWeapon(true) end
            weaponAlpha(e, 1.5 - 0.5 * e)
        end
        -- extra bursts of flame on some frames
        if k % 4 == 3 then
            local cx, cy = getPos(S.normal.core)
            if cx then spawnFlame(cx + (rnd() - 0.5), cy - 0.4, 0.6, { scale = 0.8 * CONFIG.FIRE_INTENSITY }) end
        end
    end,
    onTick = function(p)
        updateAura(1 - 0.35 * sin(p * pi))
        updateWeapon(lerp(90, 0, smooth(p)), 0)
    end,
    onEnd = function()
        if S.ego and not S.egoIsTint then
            showBody(S.normal, false)        -- normal Philip stays hidden & frozen
            setBodyActive(S.ego, true)
            paintBody(S.ego, 1)
        else
            setBodyActive(S.normal, true)
        end
        S.mode = "ego"
        S.status = "E.G.O. active"
        log("[Philip] E.G.O. ACTIVE")
    end,
}

ANIM_DEACTIVATE = {
    name = "deactivate", time = CONFIG.DEACTIVATE_TIME, frames = CONFIG.DEACTIVATE_FRAMES,
    onStart = function()
        local b = activeBody()
        local cx, cy = getPos(b.core)
        if S.ego and not S.egoIsTint and cx then
            moveBodyTo(S.normal, cx, cy)
            setBodyActive(S.normal, false)
            paintBody(S.normal, 0)
            showBody(S.normal, true)
            setBodyActive(S.ego, false)
        else
            setBodyActive(S.normal, false)
        end
        spawnAura(CONFIG.DEACTIVATE_TIME / max(0.05, CONFIG.ANIM_SPEED) + 0.3)
        S.status = "deactivating E.G.O."
    end,
    onFrame = function(k, p)
        local e = smooth(p)
        if S.egoIsTint or not S.ego then
            paintBody(S.normal, 1, CONFIG.EGO_TINT, 1 - e)
        else
            paintBody(S.ego, 1 - e)
            paintBody(S.normal, e, CONFIG.EGO_TINT, 1 - e)
        end
        weaponAlpha(1 - e, 1 - e)
    end,
    onTick = function(p)
        updateAura(1 - p)                    -- flames collapse inward
        updateWeapon(lerp(0, -60, p), -0.3 * p)
    end,
    onEnd = function()
        if S.ego and not S.egoIsTint then showBody(S.ego, false) end
        paintBody(S.normal, 1)
        setBodyActive(S.normal, true)
        showWeapon(false)
        if S.weaponSpawned and S.weapon and isValid(S.weapon) then
            pcall(S.weapon.delete, S.weapon)
            S.weapon, S.weaponSpawned, S.weaponReq = nil, false, nil
        end
        for i = 1, #S.aura do if isValid(S.aura[i].e) then removeEffect(S.aura[i].e._id) end end
        S.aura = {}
        -- deactivation puff
        local cx, cy = getPos(S.normal.core)
        if cx then
            for i = 1, 3 do spawnFlame(cx + (i - 2) * 0.5, cy + 0.6, 0.4, { scale = 0.5 }) end
        end
        S.mode = "normal"
        S.status = "normal"
        log("[Philip] E.G.O. deactivated")
    end,
}

---------------------------------------------------------------------
-- 9. FIRE SLASH
---------------------------------------------------------------------
local function slashPiece(index, cx, cy)
    local n = max(1, CONFIG.SLASH_SEGMENTS)
    local half = rad(CONFIG.SLASH_ARC_DEG) / 2
    -- sweep from top to bottom of the crescent
    local th = half - (index - 1) / max(1, n - 1) * 2 * half
    local R = CONFIG.SLASH_RADIUS * CONFIG.SLASH_SIZE
    local x = cx + S.facing * (CONFIG.SLASH_FORWARD + cos(th) * R)
    local y = cy + sin(th) * R
    local angleDeg = S.facing * (90 + th * 180 / pi)   -- tangent to the arc
    local col = CONFIG.SLASH_COLORS[(index - 1) % #CONFIG.SLASH_COLORS + 1]
    spawnThing(CONFIG.SLASH_MOD, CONFIG.SLASH_FALLBACK, x, y, {
        role = "slash", angle = angleDeg, life = CONFIG.SLASH_LIFETIME,
        vx = S.facing * CONFIG.SLASH_SPEED, vy = 0,
        scale = CONFIG.SLASH_SIZE, color = col, ignite = true,
    })
end

local ANIM_SLASH = {
    name = "slash", time = CONFIG.SLASH_TIME, frames = CONFIG.SLASH_FRAMES,
    onStart = function()
        S.status = "FIRE SLASH"
        local b = activeBody()
        local vx, vy = getVel(b.core)
        pcall(b.core.setVelocity, b.core, vx * 0.3 + S.facing * 1.5, vy) -- lunge
    end,
    onFrame = function(k, p)
        -- wind-up on the first frames, crescent pieces released during the swing
        local first = 2
        local pieces = CONFIG.SLASH_SEGMENTS
        local swingFrames = max(1, CONFIG.SLASH_FRAMES - first - 1)
        if k >= first and k < first + swingFrames then
            local b = activeBody()
            local cx, cy = getPos(b.core)
            if cx then
                local from = floor((k - first) / swingFrames * pieces) + 1
                local to = floor((k - first + 1) / swingFrames * pieces)
                for i = from, to do slashPiece(i, cx, cy) end
            end
        end
    end,
    onTick = function(p)
        local a
        if p < 0.25 then a = lerp(0, CONFIG.WEAPON_SWING_FROM, p / 0.25)          -- wind-up
        else a = lerp(CONFIG.WEAPON_SWING_FROM, CONFIG.WEAPON_SWING_TO, smooth((p - 0.25) / 0.75)) end
        updateWeapon(a, 0)
    end,
    onEnd = function()
        S.slashReadyAt = S.t + CONFIG.SLASH_COOLDOWN
        S.status = S.walking and "E.G.O. walking" or "E.G.O. active"
    end,
}

local function fireSlash()
    if S.mode ~= "ego" then S.status = "activate E.G.O. first" return end
    if S.anim then return end
    if S.t < S.slashReadyAt then
        S.status = string.format("slash cooldown %.1fs", S.slashReadyAt - S.t)
        return
    end
    playAnim(ANIM_SLASH)
end

-- Slash piece hit something: set it ablaze and knock it back.
local function onSlashHit(other, vxSign)
    local oid = idOf(other)
    if not oid or isOwn(oid) or isOwn(rootIdOf(oid)) or S.effects[oid] then return end
    local e = Entity(oid)
    pcall(e.ignite, e)
    pcall(e.setTemperature, e, CONFIG.HEAT * CONFIG.FIRE_INTENSITY)
    local vx, vy = getVel(e)
    pcall(e.setVelocity, e, vx + vxSign * CONFIG.SLASH_PUSH, vy + CONFIG.SLASH_PUSH * 0.3)
end

---------------------------------------------------------------------
-- 10. MOVEMENT — E.G.O. walk (toggle) & idle
---------------------------------------------------------------------
local function toggleWalk()
    if S.mode ~= "ego" then S.status = "activate E.G.O. first" return end
    S.walking = not S.walking
    S.status = S.walking and "E.G.O. walking" or "E.G.O. active"
end

local function turnAround()
    if S.anim and S.anim.def.name == "slash" then return end
    S.facing = -S.facing
end

-- Runs every tick while in E.G.O. and no exclusive animation is playing.
local function egoLocomotion(dt)
    local b = activeBody()
    if not bodyValid(b) then return end
    local vx, vy = getVel(b.core)
    if S.walking then
        local target = S.facing * CONFIG.WALK_SPEED
        local step = CONFIG.WALK_ACCEL * dt
        pcall(b.core.setVelocity, b.core, vx + clamp(target - vx, -step, step), vy)

        -- walk animation: frame index from cycle phase, a step bob each half cycle
        local cycle = CONFIG.WALK_CYCLE_TIME / max(0.05, CONFIG.ANIM_SPEED)
        S.walkPhase = (S.walkPhase + dt / cycle) % 1
        local frame = floor(S.walkPhase * CONFIG.WALK_FRAMES)
        local half = floor(CONFIG.WALK_FRAMES / 2)
        if (frame == 0 or frame == half) and S.lastStep ~= frame then
            pcall(b.core.setVelocity, b.core, vx, vy + CONFIG.STEP_BOB)
        end
        S.lastStep = frame
        local swing = sin(S.walkPhase * 2 * pi)
        updateWeapon(swing * 12, 0.06 * abs(swing))

        -- embers at the feet
        if CONFIG.EMBER_INTERVAL > 0 and S.t >= S.nextEmber then
            S.nextEmber = S.t + CONFIG.EMBER_INTERVAL / max(0.1, CONFIG.FIRE_INTENSITY)
            local cx, cy = getPos(b.core)
            if cx then
                spawnFlame(cx - S.facing * 0.3, cy - 0.5, CONFIG.EMBER_LIFETIME,
                    { scale = 0.35 * CONFIG.FIRE_INTENSITY })
            end
        end
    else
        -- E.G.O. idle: brake, weapon breathes and glows
        pcall(b.core.setVelocity, b.core, vx * 0.85, vy)
        local cycle = CONFIG.IDLE_CYCLE_TIME / max(0.05, CONFIG.ANIM_SPEED)
        local ph = sin(S.t / cycle * 2 * pi)
        updateWeapon(ph * 4, ph * 0.04)
        weaponAlpha(1, 0.85 + 0.15 * ph)
    end
end

---------------------------------------------------------------------
-- 11. SPAWN CALLBACK — applies each spawn plan
---------------------------------------------------------------------
function OnSpawned(requestId, entities, reason)
    local ok, err = pcall(function()
        local plan = S.pending[requestId]
        if not plan then return end
        S.pending[requestId] = nil
        local n = (type(entities) == "table") and seqLen(entities) or 0
        if n == 0 then
            log("[Philip] spawn failed (" .. tostring(plan.source) .. "): " .. tostring(reason))
            if plan.role == "weapon" then S.weaponReq = nil end
            if plan.role == "ego" then S.egoIsTint = true end      -- colour fallback
            if plan.role == "normal" then S.status = "cannot spawn Philip" end
            return
        end
        local ids = {}
        for i = 1, n do ids[i] = idOf(entities[i]) end
        local first = toEntity(entities[1])

        if plan.role == "normal" then
            S.normal = makeBody(first, ids)
            setBodyActive(S.normal, true)
            log("[Philip] normal body ready (" .. plan.source .. ")")
            return
        elseif plan.role == "ego" then
            S.ego = makeBody(first, ids)
            showBody(S.ego, false)
            setBodyActive(S.ego, false)
            log("[Philip] E.G.O. body ready (" .. plan.source .. ")")
            return
        elseif plan.role == "weapon" then
            S.weapon, S.weaponSpawned, S.weaponReq = first, true, nil
            showWeapon(S.mode ~= "normal")
            weaponAlpha(0, 1)
            return
        end

        -- effects: aura / flames / slash pieces
        for i = 1, n do
            local e = toEntity(entities[i])
            if e then
                addEffect(e, plan.life or 1)
                if plan.scale then pcall(e.setScale, e, plan.scale, plan.scale) end
                if plan.angle then pcall(e.setAngle, e, plan.angle) end
                if plan.color then pcall(e.setColor, e, plan.color[1], plan.color[2], plan.color[3], 1) end
                if plan.role == "slash" then
                    pcall(e.setGravityScale, e, 0)
                    pcall(e.setVelocity, e, plan.vx or 0, plan.vy or 0)
                    local sign = (plan.vx or 0) >= 0 and 1 or -1
                    pcall(e.subscribeCollisionEnter, e, function(other)
                        local ok2, err2 = pcall(onSlashHit, other, sign)
                        if not ok2 then reportError("slash hit", err2, S.t) end
                    end)
                else
                    if plan.ghost then
                        pcall(e.setCollisionEnabled, e, false)
                        pcall(e.freeze, e, true)
                    end
                    pcall(e.setColor, e, 1.0, 0.5 + 0.4 * rnd(), 0.1, 1)
                end
                if plan.ignite then pcall(e.ignite, e) end
                if plan.role == "aura" then S.aura[#S.aura + 1] = { e = e, a0 = plan.a0 or 0 } end
            end
        end
    end)
    if not ok then reportError("OnSpawned", err, S.t) end
end

---------------------------------------------------------------------
-- 12. SETUP — find or spawn the bodies
---------------------------------------------------------------------
local function spawnPoint()
    local x, y = 0, 0
    if camera and camera.getPosition then
        local ok, cx, cy = pcall(camera.getPosition)
        if ok and type(cx) == "number" and type(cy) == "number" then x, y = cx, cy end
    end
    return x, y + 1.5
end

local function setupBodies()
    -- normal body
    if not bodyValid(S.normal) then
        local wired = inputEntity(CONFIG.IN_NORMAL)
        if wired then
            S.normal = makeBody(wired)
            setBodyActive(S.normal, true)
        elseif not S.normalReq then
            local x, y = spawnPoint()
            S.normalReq = spawnThing(CONFIG.NORMAL_BODY_MOD, CONFIG.NORMAL_BODY_FALLBACK, x, y,
                { role = "normal" })
            if not S.normalReq then S.status = "cannot spawn Philip" end
        end
    end
    if not bodyValid(S.normal) then return false end

    -- E.G.O. body: wired, else mod, else tint fallback
    if S.ego == nil and not S.egoReq and not S.egoIsTint then
        local wired = inputEntity(CONFIG.IN_EGO)
        if wired then
            S.ego = makeBody(wired)
            showBody(S.ego, false)
            setBodyActive(S.ego, false)
        elseif modAlias(CONFIG.EGO_BODY_MOD) then
            local x, y = getPos(S.normal.core)
            S.egoReq = spawnThing(CONFIG.EGO_BODY_MOD, nil, x, y + 3, { role = "ego" })
        else
            S.egoIsTint = true
            log("[Philip] no E.G.O. body mod '" .. CONFIG.EGO_BODY_MOD
                .. "': using colour change as fallback")
        end
        if not S.egoReq and not S.ego then S.egoIsTint = true end
    end
    S.hand = inputEntity(CONFIG.IN_HAND)
    return true
end

---------------------------------------------------------------------
-- 13. INTERFACE (buttons) + OUTPUTS
---------------------------------------------------------------------
local function handleButtons()
    -- read every button each tick so edges are never missed
    local a, d = pressed(CONFIG.BTN_ACTIVATE), pressed(CONFIG.BTN_DEACTIVATE)
    local s, w = pressed(CONFIG.BTN_SLASH), pressed(CONFIG.BTN_WALK)
    local tr = pressed(CONFIG.BTN_TURN)
    if a then activateEGO() end
    if d then deactivateEGO() end
    if s then fireSlash() end
    if w then toggleWalk() end
    if tr then turnAround() end
end

local function writeOutputs()
    if type(outputs) ~= "table" then return end
    pcall(function() outputs.string.status = S.status end)
    pcall(function() outputs.num.ego = (S.mode == "ego") and 1 or 0 end)
    pcall(function() outputs.num.cooldown = max(0, S.slashReadyAt - S.t) end)
end

---------------------------------------------------------------------
-- 14. LIFECYCLE
---------------------------------------------------------------------
local function tick()
    local t = now()
    S.t = t or (S.t + 0.05)
    local dt = S.lastT and clamp(S.t - S.lastT, 0, 0.25) or 0
    S.lastT = S.t

    if not setupBodies() then writeOutputs() return end
    if S.mode == "loading" then
        S.mode, S.status = "normal", "normal"
        log("[Philip] ready. Press ACTIVATE E.G.O.")
    end
    -- the active body was deleted: reset to normal
    if S.mode == "ego" and not bodyValid(activeBody()) then
        S.mode, S.walking, S.anim = "normal", false, nil
    end

    handleButtons()
    stepAnim()
    if S.mode == "ego" and not S.anim then egoLocomotion(dt) end
    if S.mode == "ego" and (S.weapon == nil or not isValid(S.weapon)) then ensureWeapon() end
    cleanupEffects()
    writeOutputs()
end

function OnInit()
    pcall(function()
        math.randomseed((os and os.time and os.time() or 0) + (env and env.frameCount and env.frameCount() or 0))
    end)
    log("[Philip] E.G.O. chip loaded")
end

function OnTick()
    local ok, err = pcall(tick)
    if not ok then reportError("OnTick", err, S.t) end
end

function OnDestroy()
    for id in pairs(S.effects) do pcall(removeEffect, id) end
    if S.weaponSpawned and S.weapon and isValid(S.weapon) then pcall(S.weapon.delete, S.weapon) end
end
