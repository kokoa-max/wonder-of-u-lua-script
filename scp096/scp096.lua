--[[
  SCP-096 ("The Shy Guy") for the Melon Sandbox Lua Chip
  ------------------------------------------------------
  Based on SCP-096 from the SCP Foundation wiki (CC BY-SA 3.0).
  This chip recreates its BEHAVIOUR with a stock creature; it contains no art.

  How it behaves
    DOCILE    wanders slowly, stops now and then to cry. Harmless.
    SEEN      any living creature that gets a look at its FACE (in front of it,
              in range, or touching it) is marked. Nobody else is ever hunted.
    DISTRESS  it covers up, shakes and screams for a few seconds.
    RAGE      it charges each marked creature in turn at huge speed, straight
              through walls and objects (nothing stops it), and tears it apart.
    CALM      when every viewer is dead or gone, it sits down, cries and goes
              back to being docile.

  Save contents: this chip + a Synthesizer (crying / screaming sounds)
  + a UI Controller with two buttons:  LOOK AT FACE  and  CALM DOWN.

  Real Lua Chip API only: Entity(id) methods (getPosition, setVelocity,
  setAngularVelocity, setCollisionEnabled, setGravityScale, setColor, getChildren,
  getRoot, getName, subscribeCollisionEnter, delete ...), entity.all_id,
  spawn.create + OnSpawned, env.time, camera.getPosition, inputs/outputs.
]]

---------------------------------------------------------------------
-- 0. CONFIGURATION
---------------------------------------------------------------------
local CONFIG = {
    -- ---------- Body ----------
    BODY_INPUT         = "body",          -- inputs.entity.<this>: use this creature as 096
    BODY_ALIAS         = "living_robot",  -- spawned if nothing is wired (grey: tints pale well)
    SPAWN_OFFSET       = { 0.0, 1.5 },    -- from the camera centre
    PALE_COLOR         = { 0.97, 0.95, 0.90 },  -- pale skin tint
    RAGE_COLOR         = { 1.00, 0.88, 0.85 },  -- slightly flushed while raging

    -- ---------- Docile ----------
    WANDER_SPEED       = 0.9,     -- m/s
    WANDER_RANGE       = 6.0,     -- wanders this far either side of where it started
    CRY_EVERY          = { 6, 12 },  -- seconds between crying fits
    CRY_TIME           = 3.0,     -- stands still and sobs this long

    -- ---------- Seeing its face ----------
    VIEW_RANGE         = 14.0,    -- m: further away nobody can make out the face
    VIEW_HEIGHT        = 4.0,     -- m: max height difference to the face
    SEE_CHANCE         = 0.6,     -- per second for someone in front of it at max range
    CLOSE_MULT         = 5.0,     -- chance multiplier right in front of it
    ALWAYS_SEE_RANGE   = 1.6,     -- this close = always sees the face (any side)
    SCAN_EVERY         = 1.0,     -- s between refreshes of the living-creature list
    SEE_CHECK_EVERY    = 0.2,     -- s between face checks
    MAX_SCAN           = 2500,    -- entities read per refresh

    -- ---------- Distress ----------
    DISTRESS_TIME      = 4.0,     -- s of shaking and screaming before the charge
    SHAKE_SPIN         = 9.0,     -- angular speed of the shaking

    -- ---------- Rage ----------
    RAGE_SPEED         = 24.0,    -- m/s top speed
    RAGE_ACCEL         = 60.0,    -- m/s^2
    PHASE_THROUGH      = true,    -- passes through walls/objects while charging
    KILL_RANGE         = 1.3,     -- m: reaches the victim
    TEAR_TIME          = 0.5,     -- s of pulling the victim apart
    TEAR_SPEED         = 28.0,    -- m/s limbs are pulled outward
    DELETE_LIMBS       = 2,       -- limbs removed to make sure it is torn apart (0 = none)
    LOSE_AFTER         = 120,     -- s: gives up a target that cannot be reached (0 = never)
    CALM_TIME          = 5.0,     -- s sitting and crying after the last kill

    -- ---------- Who counts as living ----------
    LIVING_KEYWORDS    = { "human", "living", "melon", "pumpkin", "corn", "apple",
                           "cactus", "tomato", "dragon", "robot", "coral", "zombie",
                           "android", "golem", "person" },
    NOT_LIVING_KEYWORDS = { "juice", "flag", "seed", "staff", "flask", "syringe",
                            "clothes", "cooler", "lamp", "nature_", "light_melon",
                            "watermelon" },

    -- ---------- Sounds (Synthesizer) ----------
    -- { note, wave (0 sine,1 square,2 triangle,3 noise), volume 0-100, pitch 0-3, seconds }
    SOUND_CRY     = { {"E4",2,35,1.0,0.35}, {"D4",2,30,1.0,0.35}, {"C4",2,28,1.0,0.5}, {"B3",2,22,1.0,0.6} },
    SOUND_SCREAM  = { {"C7",3,100,3.0,0.5}, {"A6",1,100,3.0,0.3}, {"C7",3,100,3.0,0.6},
                      {"G6",1,100,3.0,0.3}, {"C7",3,100,3.0,0.8}, {"A6",1,100,3.0,0.4},
                      {"C7",3,100,3.0,0.9} },
    SOUND_CHARGE  = { {"C6",3,90,2.5,0.25}, {"A5",1,70,2.5,0.15} },
    SOUND_KILL    = { {"C3",3,100,1.0,0.3}, {"C7",3,100,3.0,0.4} },
    CHARGE_SOUND_EVERY = 0.8,

    -- ---------- Buttons (UI Controller) ----------
    TRIGGER_INPUT      = "trigger",   -- LOOK AT FACE: nearest creature sees the face
    CALM_INPUT         = "calm",      -- CALM DOWN: forget all viewers

    DEBUG              = false,
    EXPOSE_STATE       = false,       -- testing only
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

local function dbg(...) if CONFIG.DEBUG then log("[096]", ...) end end
local function reportError(where, err, t)
    if (t or 0) - lastErrT >= 1 then
        lastErrT = t or 0
        log("[096][error] " .. tostring(where) .. ": " .. tostring(err))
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
    t = 0, dt = 0.05,
    state = "WAIT",            -- WAIT, DOCILE, DISTRESS, RAGE, CALM
    stateT = 0,
    body = nil,                -- { rootId, parts={Entity}, set={id=true}, core, head }
    spawnReq = nil, spawnTried = false, spawnT = 0,
    home = nil, facing = 1, wanderDir = 1,
    nextCry = 0, cryUntil = 0,
    living = {},               -- rootId -> { e=Entity(core part), parts } (refreshed)
    nextScan = 0, nextSee = 0,
    marked = {},               -- rootId -> { t=time seen }
    target = nil, targetSince = 0,
    tear = nil,                -- { rootId, parts, untilT }
    killed = {},               -- rootId -> true
    vx = 0, vy = 0,            -- current charge velocity
    sound = {}, soundIdx = 0, soundUntil = 0,
    note = "C5", wave = 0, vol = 0, pitch = 1, soundOn = 0,
    nextChargeSound = 0,
    lastTrigger = 0, lastCalm = 0,
    headCb = nil, nextTint = 0,
}
if CONFIG.EXPOSE_STATE then __scp096_state = S end

local function setState(s)
    if S.state ~= s then dbg("state", S.state, "->", s) end
    S.state, S.stateT = s, S.t
end

---------------------------------------------------------------------
-- 3. BODY: parts, colour, collision
---------------------------------------------------------------------
-- Whole ragdoll tree (getChildren only gives direct children) + anything
-- else in the world whose root is this creature.
local function collectParts(e)
    local rootId = rootIdOf(e._id)
    local parts, set = {}, {}
    local function add(id)
        if id and id ~= 0 and id ~= -1 and not set[id] then
            set[id] = true
            parts[#parts + 1] = Entity(id)
        end
    end
    add(rootId); add(e._id)
    local qi = 1
    while qi <= #parts and #parts < 64 do
        local ch = call(parts[qi], "getChildren")
        for i = 1, min(seqLen(ch), 48) do add(idOf(ch[i])) end
        qi = qi + 1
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

local function findHead(parts)
    for i = 1, #parts do
        if string.find(nameOf(parts[i]), "head", 1, true) then return parts[i] end
    end
    local best, by = parts[1], -1e9           -- fallback: the highest part
    for i = 1, #parts do
        local _, y = getPos(parts[i])
        if y and y > by then best, by = parts[i], y end
    end
    return best
end

local function tintBody(c)
    if not S.body then return end
    for i = 1, #S.body.parts do
        local p = S.body.parts[i]
        pcall(p.setColor, p, c[1], c[2], c[3], 1)
    end
end

local function setPhasing(on)
    if not S.body then return end
    for i = 1, #S.body.parts do
        local p = S.body.parts[i]
        if CONFIG.PHASE_THROUGH then pcall(p.setCollisionEnabled, p, not on) end
        pcall(p.setGravityScale, p, on and 0 or 1)
    end
end

local markViewer -- forward

local function bindBody(e)
    local rootId, parts, set = collectParts(e)
    S.body = { rootId = rootId, parts = parts, set = set,
               core = heaviest(parts), head = findHead(parts) }
    local x = getPos(S.body.core)
    S.home = x or 0
    tintBody(CONFIG.PALE_COLOR)
    -- touching its head = seeing its face
    local h = S.body.head
    local ok, cb = pcall(h.subscribeCollisionEnter, h, function(other)
        local ok2, err = pcall(function()
            local oid = idOf(other)
            if oid then markViewer(rootIdOf(oid), "touched its face") end
        end)
        if not ok2 then reportError("head touch", err, S.t) end
    end)
    S.headCb = ok and cb or nil
    S.nextCry = S.t + CONFIG.CRY_EVERY[1]
    setState("DOCILE")
    log("[096] SCP-096 ready: " .. #parts .. " parts, head = " .. nameOf(h))
end

local function isOwn(id) return S.body ~= nil and (S.body.set[id] == true or id == S.body.rootId) end

---------------------------------------------------------------------
-- 4. LIVING CREATURES
---------------------------------------------------------------------
local function isLivingName(names)
    if containsAny(names, CONFIG.NOT_LIVING_KEYWORDS) and not string.find(names, "living", 1, true) then
        return false
    end
    return containsAny(names, CONFIG.LIVING_KEYWORDS)
end

-- Refresh the list of living creatures (grouped by root), once per SCAN_EVERY.
local function scanLiving()
    if not (entity and entity.all_id) then return end
    local ok, all = pcall(entity.all_id)
    if not ok or type(all) ~= "table" then return end
    local found, seenRoot = {}, {}
    for i = 1, min(seqLen(all), CONFIG.MAX_SCAN) do
        local id = idOf(all[i])
        if id and not isOwn(id) then
            local rid = rootIdOf(id)
            if not seenRoot[rid] and not isOwn(rid) and not S.killed[rid] then
                seenRoot[rid] = true
                local root = Entity(rid)
                local names = nameOf(root) .. " " .. nameOf(Entity(id))
                if isLivingName(names) and isValid(root) then
                    found[rid] = { e = root }
                end
            end
        end
    end
    S.living = found
end

local function alive(rid)
    if S.killed[rid] then return false end
    local e = Entity(rid)
    if not isValid(e) then return false end
    local hp = call(e, "getHealth")
    if type(hp) == "number" and hp <= 0 then return false end
    return true
end

markViewer = function(rid, why)
    if not rid or isOwn(rid) or S.killed[rid] or S.marked[rid] then return end
    if not S.living[rid] then
        local names = nameOf(Entity(rid))
        if not isLivingName(names) then return end
    end
    S.marked[rid] = { t = S.t }
    log("[096] " .. nameOf(Entity(rid)) .. " (" .. tostring(rid) .. ") saw its face: " .. why)
    if S.state == "DOCILE" or S.state == "CALM" then
        setState("DISTRESS")
        S.playSound(CONFIG.SOUND_SCREAM)
        tintBody(CONFIG.RAGE_COLOR)
    end
end

-- Who can see the face right now? In front of it, in range, at face height:
-- a random chance that grows the closer they are. Very close = always.
local function checkFace()
    local hx, hy = getPos(S.body.head)
    if not hx then return end
    local dt = CONFIG.SEE_CHECK_EVERY
    for rid, l in pairs(S.living) do
        if not S.marked[rid] then
            local x, y = getPos(l.e)
            if x then
                local dx, dy = x - hx, y - hy
                local d = sqrt(dx * dx + dy * dy)
                if d <= CONFIG.ALWAYS_SEE_RANGE then
                    markViewer(rid, "came too close")
                elseif d <= CONFIG.VIEW_RANGE and abs(dy) <= CONFIG.VIEW_HEIGHT and dx * S.facing > 0 then
                    local close = 1 - d / CONFIG.VIEW_RANGE
                    local p = CONFIG.SEE_CHANCE * dt * (1 + close * (CONFIG.CLOSE_MULT - 1))
                    if math.random() < p then markViewer(rid, "looked at it") end
                end
            end
        end
    end
end

---------------------------------------------------------------------
-- 5. SOUND (Synthesizer driven through the chip's outputs)
---------------------------------------------------------------------
function S.playSound(seq)
    S.sound, S.soundIdx, S.soundUntil = seq, 0, 0
end
local function updateSound()
    if S.soundIdx < #S.sound and S.t >= S.soundUntil then
        S.soundIdx = S.soundIdx + 1
        local n = S.sound[S.soundIdx]
        S.note, S.wave, S.vol, S.pitch, S.soundOn = n[1], n[2], n[3], n[4], 1
        S.soundUntil = S.t + n[5]
    elseif S.soundIdx >= #S.sound and S.t >= S.soundUntil then
        S.soundOn = 0
    end
end

---------------------------------------------------------------------
-- 6. MOVEMENT
---------------------------------------------------------------------
local function moveBody(vx, vy, allParts)
    if allParts then
        for i = 1, #S.body.parts do
            local p = S.body.parts[i]
            pcall(p.setVelocity, p, vx, vy)
        end
    else
        local c = S.body.core
        local _, cvy = getVel(c)
        pcall(c.setVelocity, c, vx, cvy)
    end
end

local function docile()
    local x = getPos(S.body.core)
    if not x then return end
    if S.t >= S.nextCry and S.cryUntil < S.t then
        S.cryUntil = S.t + CONFIG.CRY_TIME
        S.nextCry = S.cryUntil + CONFIG.CRY_EVERY[1] + math.random() * (CONFIG.CRY_EVERY[2] - CONFIG.CRY_EVERY[1])
        S.playSound(CONFIG.SOUND_CRY)
    end
    if S.t < S.cryUntil then
        -- sobbing: stands still, head shakes a little
        moveBody(0, 0, false)
        pcall(S.body.head.setAngularVelocity, S.body.head, (math.random() - 0.5) * 2)
        return
    end
    if x > S.home + CONFIG.WANDER_RANGE then S.wanderDir = -1
    elseif x < S.home - CONFIG.WANDER_RANGE then S.wanderDir = 1 end
    S.facing = S.wanderDir
    moveBody(S.wanderDir * CONFIG.WANDER_SPEED, 0, false)
end

local function distress()
    -- covering its face and shaking violently
    for i = 1, #S.body.parts do
        local p = S.body.parts[i]
        if p ~= S.body.core then
            pcall(p.setAngularVelocity, p, (math.random() * 2 - 1) * CONFIG.SHAKE_SPIN)
        end
    end
    moveBody(0, 0, false)
    if S.t - S.stateT >= CONFIG.DISTRESS_TIME then
        setPhasing(true)
        S.vx, S.vy = 0, 0
        setState("RAGE")
    end
end

-- nearest living viewer
local function pickTarget()
    local cx, cy = getPos(S.body.core)
    local best, bd = nil, 1e18
    for rid in pairs(S.marked) do
        if alive(rid) then
            local x, y = getPos(Entity(rid))
            if x and cx then
                local d = (x - cx) ^ 2 + (y - cy) ^ 2
                if d < bd then best, bd = rid, d end
            end
        else
            S.marked[rid] = nil
        end
    end
    return best
end

local function tearApart(rid)
    local _, parts = collectParts(Entity(rid))
    local cx, cy = getPos(Entity(rid))
    S.tear = { rid = rid, parts = parts, untilT = S.t + CONFIG.TEAR_TIME, cx = cx, cy = cy }
    S.playSound(CONFIG.SOUND_KILL)
    log("[096] reached " .. tostring(rid))
end

local function updateTear()
    local T = S.tear
    if not T then return false end
    local mx, my = getPos(Entity(T.rid))
    mx, my = mx or T.cx, my or T.cy
    for i = 1, #T.parts do
        local p = T.parts[i]
        if isValid(p) and mx then
            local x, y = getPos(p)
            if x then
                local dx, dy = x - mx, y - my
                local d = sqrt(dx * dx + dy * dy)
                if d < 0.05 then dx, dy, d = math.random() - 0.5, 1, 1 end
                -- every part is yanked a different way: the joints give out
                local s = CONFIG.TEAR_SPEED * (0.6 + math.random() * 0.8)
                pcall(p.setVelocity, p, dx / d * s, dy / d * s)
                pcall(p.setAngularVelocity, p, (math.random() * 2 - 1) * 20)
            end
        end
    end
    -- keep 096 on the victim while it tears
    if mx then
        local cx, cy = getPos(S.body.core)
        if cx then moveBody((mx - cx) * 8, (my - cy) * 8, true) end
    end
    if S.t >= T.untilT then
        -- make sure: remove a few limbs (farthest from the torso first)
        if CONFIG.DELETE_LIMBS > 0 and mx then
            local limbs = {}
            for i = 1, #T.parts do
                local p = T.parts[i]
                if p._id ~= T.rid and isValid(p) then
                    local x, y = getPos(p)
                    if x then limbs[#limbs + 1] = { p = p, d = (x - mx) ^ 2 + (y - my) ^ 2 } end
                end
            end
            table.sort(limbs, function(a, b) return a.d > b.d end)
            for i = 1, min(CONFIG.DELETE_LIMBS, #limbs) do pcall(limbs[i].p.delete, limbs[i].p) end
        end
        S.killed[T.rid] = true
        S.marked[T.rid] = nil
        S.living[T.rid] = nil
        S.tear = nil
        S.target = nil
    end
    return true
end

local function rage()
    if updateTear() then return end
    if not S.target or not alive(S.target) then
        if S.target then S.marked[S.target] = nil end
        S.target = pickTarget()
        S.targetSince = S.t
        if not S.target then
            setPhasing(false)
            moveBody(0, 0, true)
            S.playSound(CONFIG.SOUND_CRY)
            setState("CALM")
            return
        end
        log("[096] hunting " .. tostring(S.target))
    end
    if CONFIG.LOSE_AFTER > 0 and S.t - S.targetSince > CONFIG.LOSE_AFTER then
        S.marked[S.target] = nil
        S.target = nil
        return
    end
    local tx, ty = getPos(Entity(S.target))
    local cx, cy = getPos(S.body.core)
    if not (tx and cx) then return end
    local dx, dy = tx - cx, ty - cy
    local d = sqrt(dx * dx + dy * dy)
    if d <= CONFIG.KILL_RANGE then
        tearApart(S.target)
        return
    end
    -- accelerate straight at the victim: nothing in the way matters
    local want = CONFIG.RAGE_SPEED
    local wx, wy = dx / d * want, dy / d * want
    local a = CONFIG.RAGE_ACCEL * S.dt
    local ex, ey = wx - S.vx, wy - S.vy
    local el = sqrt(ex * ex + ey * ey)
    if el > a then ex, ey = ex / el * a, ey / el * a end
    S.vx, S.vy = S.vx + ex, S.vy + ey
    if abs(S.vx) > 0.5 then S.facing = S.vx > 0 and 1 or -1 end
    -- don't overshoot in one step
    local step = sqrt(S.vx * S.vx + S.vy * S.vy) * S.dt
    if step > d then S.vx, S.vy = dx / S.dt, dy / S.dt end
    moveBody(S.vx, S.vy, true)
    -- arms flail toward the victim
    for i = 1, #S.body.parts do
        local p = S.body.parts[i]
        if p ~= S.body.core and p ~= S.body.head then
            pcall(p.setAngularVelocity, p, (math.random() * 2 - 1) * 6)
        end
    end
    if S.t >= S.nextChargeSound then
        S.nextChargeSound = S.t + CONFIG.CHARGE_SOUND_EVERY
        if S.soundIdx >= #S.sound then S.playSound(CONFIG.SOUND_CHARGE) end
    end
end

local function calm()
    moveBody(0, 0, false)
    if S.t - S.stateT >= CONFIG.CALM_TIME then
        tintBody(CONFIG.PALE_COLOR)
        local x = getPos(S.body.core)
        S.home = x or S.home
        S.nextCry = S.t + CONFIG.CRY_EVERY[1]
        setState("DOCILE")
    end
end

---------------------------------------------------------------------
-- 7. SPAWNING THE BODY
---------------------------------------------------------------------
function OnSpawned(requestId, entities, reason)
    local ok, err = pcall(function()
        if S.body or not S.spawnReq then return end
        local n = (type(entities) == "table") and seqLen(entities) or 0
        if n == 0 then
            log("[096] could not spawn '" .. CONFIG.BODY_ALIAS .. "': " .. tostring(reason)
                .. " (wire a creature into the chip's '" .. CONFIG.BODY_INPUT .. "' input)")
            S.spawnReq = nil
            return
        end
        -- only one spawn is ever requested, so any answer is ours
        S.spawnReq = nil
        bindBody(toEntity(entities[1]))
    end)
    if not ok then reportError("OnSpawned", err, S.t) end
end

local function ensureBody()
    if S.body and isValid(S.body.core) then return true end
    if S.body then
        log("[096] the body is gone")
        S.body = nil
        setState("WAIT")
    end
    local wired = type(inputs) == "table" and type(inputs.entity) == "table"
        and toEntity(inputs.entity[CONFIG.BODY_INPUT])
    if wired and isValid(wired) then bindBody(wired); return true end
    if not S.spawnTried and spawn and spawn.create then
        S.spawnTried = true
        local x, y = 0, 0
        if camera and camera.getPosition then
            local ok, cx, cy = pcall(camera.getPosition)
            if ok and type(cx) == "number" and type(cy) == "number" then x, y = cx, cy end
        end
        local ok, req = pcall(spawn.create, CONFIG.BODY_ALIAS,
            x + CONFIG.SPAWN_OFFSET[1], y + CONFIG.SPAWN_OFFSET[2])
        if ok and req ~= nil then S.spawnReq = req; S.spawnT = S.t end
    end
    return false
end

---------------------------------------------------------------------
-- 8. BUTTONS AND OUTPUTS
---------------------------------------------------------------------
local function numInput(name)
    if type(inputs) ~= "table" or type(inputs.num) ~= "table" then return 0 end
    local v = inputs.num[name]
    return type(v) == "number" and v or 0
end

local function buttons()
    local trig, calmB = numInput(CONFIG.TRIGGER_INPUT), numInput(CONFIG.CALM_INPUT)
    if trig > 0.5 and S.lastTrigger <= 0.5 then
        -- LOOK AT FACE: the nearest living creature sees it
        scanLiving()
        local hx, hy = getPos(S.body.head)
        local best, bd = nil, 1e18
        for rid, l in pairs(S.living) do
            local x, y = getPos(l.e)
            if x and hx and not S.marked[rid] then
                local d = (x - hx) ^ 2 + (y - hy) ^ 2
                if d < bd then best, bd = rid, d end
            end
        end
        if best then markViewer(best, "LOOK AT FACE button")
        else log("[096] nobody to look at it: spawn a living creature first") end
    end
    if calmB > 0.5 and S.lastCalm <= 0.5 then
        S.marked, S.target, S.tear = {}, nil, nil
        setPhasing(false)
        moveBody(0, 0, true)
        tintBody(CONFIG.PALE_COLOR)
        setState("DOCILE")
        log("[096] calmed down")
    end
    S.lastTrigger, S.lastCalm = trig, calmB
end

local function writeOutputs()
    if type(outputs) ~= "table" then return end
    pcall(function()
        local n = 0
        for _ in pairs(S.marked) do n = n + 1 end
        outputs.string.status = S.state .. (n > 0 and (" | viewers: " .. n) or "")
        outputs.num.sfx_on = S.soundOn
        outputs.string.sfx_note = S.note
        outputs.int.sfx_wave = S.wave
        outputs.num.sfx_volume = S.soundOn > 0 and S.vol or 0
        outputs.num.sfx_pitch = S.pitch
        outputs.num.rage = (S.state == "RAGE" or S.state == "DISTRESS") and 1 or 0
    end)
end

---------------------------------------------------------------------
-- 9. MAIN LOOP
---------------------------------------------------------------------
local function tick()
    local t = now()
    if t then S.dt = clamp(t - S.t, 0.001, 0.2); S.t = t else S.t = S.t + 0.05 end
    if not ensureBody() then writeOutputs(); return end
    if S.t >= S.nextScan then
        S.nextScan = S.t + CONFIG.SCAN_EVERY
        scanLiving()
    end
    if (S.state == "DOCILE" or S.state == "DISTRESS" or S.state == "RAGE") and S.t >= S.nextSee then
        S.nextSee = S.t + CONFIG.SEE_CHECK_EVERY
        checkFace()
    end
    buttons()
    if S.state == "DOCILE" then docile()
    elseif S.state == "DISTRESS" then distress()
    elseif S.state == "RAGE" then rage()
    elseif S.state == "CALM" then calm() end
    -- the game can reset a fresh body's colour: re-apply it now and then
    if S.t >= S.nextTint then
        S.nextTint = S.t + 1.0
        tintBody((S.state == "RAGE" or S.state == "DISTRESS") and CONFIG.RAGE_COLOR or CONFIG.PALE_COLOR)
    end
    updateSound()
    writeOutputs()
end

function OnInit()
    log("[096] SCP-096 chip loaded")
end

function OnTick()
    local ok, err = pcall(tick)
    if not ok then reportError("OnTick", err, S.t) end
end

function OnDestroy()
    if S.body then
        pcall(setPhasing, false)
        if S.headCb then pcall(S.body.head.unsubscribeCollisionEnter, S.body.head, S.headCb) end
    end
end
