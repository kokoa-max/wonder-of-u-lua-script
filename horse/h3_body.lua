---------------------------------------------------------------------
-- 5. THE WALKER: one invisible solid block stands on the floor and slides along it; the drawn horse
--    glides along with it (so little physics jolts never shake the horse or its rider)
---------------------------------------------------------------------
local function camPos()
    if camera and camera.getPosition then
        BUD.n = BUD.n + 1
        local ok, a, b = pcall(camera.getPosition)
        if ok then
            if type(a) == "table" then a, b = a.x or a[1], a.y or a[2] end
            if fin(a) and fin(b) then return a, b end
        end
    end
    return 0, 0
end
-- the game tells the horse whatever bumps into its blocks (only noted here, handled in the next tick)
function K.touchSense(e, what)
    if not e or S.touchSubs[e._id] then return end
    S.touchSubs[e._id] = true
    local ok = pcall(function()
        e:subscribeCollisionEnter(function(other)
            local q = S.touchQ
            if seqLen(q) < 10 then q[seqLen(q) + 1] = other end
        end)
    end)
    log("[Horse] touch sensing on its " .. what .. ": " .. (ok and "on" or "not available"))
end
function K.sizeBlock(e, w, h)
    local sx, sy = call(e, "getScale")
    local w0, h0 = call(e, "getSize")
    if fin(sx) and fin(sy) and fin(w0) and w0 > 0.005 and fin(h0) and h0 > 0.005 then
        setScale(e, sx * w / w0, sy * h / h0)
        return true
    end
    return false
end
function K.walkerPlace(x, y)
    local W = S.walker
    if not W then return end
    call(W.e, "setPosition", x, y); setVel(W.e, 0, 0)
    W.vx, W.vy = 0, 0
end
-- a block is made solid, heavy and awake (never turning)
function K.wake(e)
    BUD.n = BUD.n + 5
    ecall(e, "freeze", 0); ecall(e, "setGravityScale", 1)
    ecall(e, "freezeRotation", 1); ecall(e, "setAngle", 0)
    ecall(e, "setCollisionEnabled", 1)
end
-- from now on it stands on the block e, at (x, y)
function K.walkerSet(e, x, y, vx, vy)
    S.own[e._id] = true
    local Z = CONFIG.HORSE_SIZE
    local W = CONFIG.WALKER_SIZE
    K.sizeBlock(e, W[1] * Z, W[2] * Z)
    BUD.n = BUD.n + 3
    ecall(e, "setVisible", 0); ecall(e, "setColor", 1, 1, 1, 0); ecall(e, "setDraggable", 0)
    K.wake(e)
    S.walker = { e = e, x = x, y = y, vx = vx, vy = vy, lvy = vy, h = W[2] * Z, stillT = 0, hops = 0, stood = 0, hotT = -99, hp = {} }
    call(e, "setPosition", x, y); setVel(e, vx, vy)
    K.touchSense(e, "feet")
    return S.walker
end
-- S.ground: where it last stood for a moment (x, y; ok = it has), where it was a tick ago (lx, ly, lvx), and when it was
-- last put back (backT)
function K.walkerInit()
    if S.walker then return S.walker end
    if S.ground then return K.walkerNext() end              -- (it had one and lost it)
    local id = devId(CONFIG.WALKER_INPUT)
    local e = id and ent(id)
    if not (e and isValid(e)) then
        S.waited = (S.waited or 0) + 1                      -- (the game may name it a moment later: only after a second is it lost)
        if S.waited < CONFIG.TICKS then return nil end
        e = K.spareTake()
        if not e then K.blockAsk("spare"); return nil end
    end
    local cx, cy = camPos()
    local x, y = cx + CONFIG.SPAWN_OFFSET[1], cy + CONFIG.SPAWN_OFFSET[2]
    S.ground = { x = x, y = y, ok = false, lx = x, ly = y, lvx = 0, backT = -99 }
    log("[Horse] the walker is ready")
    return K.walkerSet(e, x, y, 0, 0)
end
-- the block it stood on is gone (burnt, broken, deleted): the spare takes its place on the spot, or where it last stood if it
-- was falling. Without a spare a new block is on its way in a few ticks.
function K.walkerNext()
    local Gr = S.ground
    local e = K.spareTake()
    if not e then K.blockAsk("spare"); return nil end
    local x, y, vx = Gr.lx, Gr.ly, Gr.lvx
    if Gr.ok and y < Gr.y - 1 then x, y, vx = Gr.x, Gr.y, 0 end
    S.swaps = (S.swaps or 0) + 1
    log("[Horse] the block it stands on was lost: another one has taken its place")
    return K.walkerSet(e, x, y + 0.05, vx, 0)
end
-- the ground did not hold it: back to where it last stood, on a fresh block if there is one (a burnt one may not carry it)
function K.sunk(W, far)
    local Gr = S.ground
    local x, y, where = Gr.x, Gr.y + 0.1, "where it last stood"
    if far or not Gr.ok or S.t - Gr.backT < 8 then
        x, y, where = W.camX, W.camY + CONFIG.SPAWN_OFFSET[2], "in the middle of the screen"
        Gr.x, Gr.y, Gr.ok = x, y, false
    end
    Gr.backT = S.t
    local old, e = W.e, K.spareTake()
    if e then BUD.n = BUD.n + 2; ecall(old, "setCollisionEnabled", 0); ecall(old, "delete") end
    K.walkerSet(e or old, x, y, 0, 0)
    S.sunk = (S.sunk or 0) + 1
    log("[Horse] " .. (far and "it fell off the map" or "the ground did not hold it") .. ": it is back " .. where)
end
-- where the walker is now and its speed; put back if it fell through the ground or off the map
function K.walkerRead()
    local W = S.walker
    if not W then return false end
    -- (a block that is gone may still answer, with a place that means nothing: so first, is it there?)
    local there = isValid(W.e)
    local x, y
    if there then x, y = getPos(W.e) end
    if not (fin(x) and fin(y)) then
        W.lost = (W.lost or 0) + 1
        if there and W.lost < 20 then return false end      -- (it is there, but does not say where: the next tick)
        S.walker = nil
        W = K.walkerNext()
        if not W then return false end
        x, y = W.x, W.y
    end
    W.lost = 0
    if not W.camX or S.t >= (W.camT or 0) then
        W.camT = S.t + 0.5
        W.camX, W.camY = camPos()
    end
    local Gr = S.ground
    W.lvy = W.vy
    W.vx, W.vy = getVel(W.e)
    local far = abs(x - W.camX) > CONFIG.FALL_LIMIT or abs(y - W.camY) > CONFIG.FALL_LIMIT
    local deep = Gr.ok and Gr.y - y or 0
    local sunk = far
    if S.t - W.hotT < 3 then sunk = sunk or (deep > CONFIG.SINK_BURNT and W.vy < -4) end
    if deep > CONFIG.SINK and W.vy < -8 then
        -- (down a high cliff, with the screen following it: that is a fall like any other, it may land)
        W.camX, W.camY = camPos()
        sunk = sunk or y < W.camY - CONFIG.SINK / 2 or deep > CONFIG.SINK * 3
    end
    if sunk then
        K.sunk(W, far)
        return false
    end
    W.x, W.y = x, y
    Gr.lx, Gr.ly, Gr.lvx = x, y, W.vx
    -- does something carry it? It stands, or it goes up or down a slope at an even speed; what falls gets faster and faster
    -- (and at the top of a jump it only seems to stand)
    if S.t - S.jumpT > 0.4 and (abs(W.vy) < 1 or (W.vy > -14 and abs(W.vy - W.lvy) < 4.5 * S.dt)) then
        W.stood = min(0.4, W.stood + S.dt)
        if W.stood > 0.35 then Gr.x, Gr.y, Gr.ok = x, y, true end
    else W.stood = max(0, W.stood - S.dt * 2) end
    -- the drawing goes at the block's own speed and takes back a share of what is left of the difference
    local fx, fy = x, y - W.h / 2
    local A = S.A
    if not A.x or abs(A.x - fx) > 2 or abs(A.y - fy) > 2 then A.x, A.y = fx, fy; S.jumped = true
    else
        local gx, gy = A.x + W.vx * S.dt, A.y + W.vy * S.dt
        A.x = gx + (fx - gx) * perTick(CONFIG.FOLLOW[1], S.dt)
        A.y = gy + (fy - gy) * perTick(CONFIG.FOLLOW[2], S.dt)
    end
    return true
end
-- the sideways speed it wants: sent only when it differs (the floor and gravity do the rest); a small hop
-- when something low is in the way
function K.walkerDrive(want)
    local W = S.walker
    if not W then return end
    local k = perTick(CONFIG.ACCEL, S.dt)
    local nv = W.vx + (want - W.vx) * min(1, k * 2)
    if abs(want) < 0.05 and abs(W.vx) < 0.15 then nv = 0 end
    local nvy = W.vy
    if abs(want) > 0.8 and W.lastX and abs(W.x - W.lastX) < 0.004 and not S.air then
        W.stillT = W.stillT + S.dt
        if W.stillT > 0.5 and abs(W.vy) < 0.3 then
            W.stillT = 0; nvy = CONFIG.STUCK_HOP; S.stuckHops = (S.stuckHops or 0) + 1
            W.hops = W.hops + 1
            if W.hops % 3 == 0 then K.wake(W.e) end          -- (three hops and still there: it may have been frozen)
        end
    else W.stillT = 0; if abs(W.vx) > 0.5 then W.hops = 0 end end
    W.lastX = W.x
    if abs(nv - W.vx) > 0.04 or nvy ~= W.vy then setVel(W.e, nv, nvy); W.vx, W.vy = nv, nvy end
end

---------------------------------------------------------------------
-- 5b. NEW BLOCKS: a spare waits far above, hidden and frozen; when it is used, the next one is made. A new block is asked
--     from the game (it arrives a few ticks later): a plate from the game's own list, or a copy of one it has.
---------------------------------------------------------------------
do
    local TRY = {}
    local pinned = false                                    -- the save's own spare has been used
    function K.blockAsk(kind)
        local Q = S.ask[kind]
        if not spawn or (Q and S.t - Q.t < 3) then return end        -- (one is on its way; what takes longer is forgotten)
        local x, y = S.A.x, S.A.y
        if not (fin(x) and fin(y)) then x, y = camPos() end
        y = y + CONFIG.PARK_UP + 5
        TRY[kind] = (TRY[kind] or 0) + 1
        local copy = TRY[kind] % 2 == 0                     -- (the last try brought nothing: the other way first)
        for _ = 1, 2 do
            local ok, id = false, nil
            BUD.n = BUD.n + 1
            if copy then
                local src = (kind == "spare") and S.hull and S.hull.e or S.walker and S.walker.e or S.spare
                if src and spawn.clone and isValid(src) then ok, id = pcall(spawn.clone, src._id, x, y) end
            elseif spawn.create then ok, id = pcall(spawn.create, (kind == "hull") and CONFIG.HULL_BLOCK or CONFIG.SPARE_BLOCK, x, y) end
            if ok and id and id ~= 0 then
                id = tostring(id)
                S.ask[kind] = { id = id, t = S.t }
                S.asked[id] = kind
                return
            end
            copy = not copy                                 -- (that way it does not work: at once the other one)
        end
    end
    -- something came for a request: is it one of these blocks? (e = nil: the game could not make it)
    function K.blockCame(requestId, e)
        local id = tostring(requestId)
        local kind = S.asked[id]
        if not kind then return false end
        S.asked[id] = nil
        if S.ask[kind] and S.ask[kind].id == id then S.ask[kind] = nil end
        if not (e and isValid(e)) then return true end
        local have = S.spare
        if kind == "hull" then have = S.hull and S.hull.e end
        if have and isValid(have) then BUD.n = BUD.n + 1; ecall(e, "delete"); return true end        -- (there is one already)
        TRY[kind] = 0
        S.made[id] = e
        if kind == "hull" then K.hullTake(e); mset(devId(CONFIG.HULL_SENSOR), "entity", e._id) else K.spareSet(e) end
        return true
    end
    function K.spareSet(e)
        S.own[e._id] = true
        BUD.n = BUD.n + 7
        ecall(e, "freeze", 1); ecall(e, "setGravityScale", 0)
        ecall(e, "setVisible", 0); ecall(e, "setColor", 1, 1, 1, 0); ecall(e, "setDraggable", 0)
        ecall(e, "setPosition", S.A.x or 0, (S.A.y or 0) + CONFIG.PARK_UP + 5)
        ecall(e, "setHealth", 100000)
        S.spare = e
    end
    -- the spare, if there is one (it is its no longer)
    function K.spareTake()
        local e = S.spare
        S.spare = nil
        if not e and not pinned then
            local id = devId(CONFIG.SPARE_INPUT)
            e = id and ent(id)
        end
        pinned = true
        if e and isValid(e) then return e end
        return nil
    end
    -- once a second: is there a spare?
    function K.spareStep()
        if S.frame % 60 ~= 37 then return end
        if not S.spare and not pinned then
            local id = devId(CONFIG.SPARE_INPUT)
            local e = id and ent(id)
            pinned = true
            if e and isValid(e) then K.spareSet(e); return end
        end
        if not (S.spare and isValid(S.spare)) then S.spare = nil; K.blockAsk("spare") end
    end
end

---------------------------------------------------------------------
-- 5c. IT DOES NOT BURN. The game's fire burns things away, and hidden things carry the horse: the block it stands on, its
--     body block, the chip, its sensor and other devices. Every other tick one of them is felt: is it hot, is it burning?
--     Then it is put out and cooled at once, and for FIRE_WATCH seconds its blocks and the chip are cooled again and again.
--     The chip and the sensor are frozen, and nothing can touch them: the horse and its rider do not run into them.
---------------------------------------------------------------------
do
    local F = { hotT = -99, allT = -99, k = 0, j = 0, n = 0, logT = -99, temp = nil }
    S.fireW = F
    local REST, UNTOUCH = nil, nil
    local function pinned(name)
        local id = devId(name)
        return id and id ~= 0 and ent(id) or nil
    end
    local function cool(e)
        BUD.n = BUD.n + 2
        ecall(e, "extinguish"); ecall(e, "setTemperature", F.temp or CONFIG.BODY_TEMP)
    end
    -- what = 1: is it hot? (lava and fire heat a thing before it burns)   2: is it burning?   nil: either
    function K.isHot(e, what)
        if what ~= 2 then
            local t = call(e, "getTemperature")
            if fin(t) and t > (F.temp or CONFIG.BODY_TEMP) + CONFIG.FIRE_HOT then return true end
        end
        if what ~= 1 then
            local f = call(e, "isOnFire")
            if f == true or f == 1 then return true end
        end
        return false
    end
    -- something of its is hot: out with it
    function K.onFire(e, name)
        if S.t - F.hotT > CONFIG.FIRE_WATCH then F.n = F.n + 1 end
        F.hotT = S.t
        cool(e)
        if S.t >= F.allT then                               -- (what is next to it will burn in a moment: both blocks, at once)
            F.allT = S.t + 0.25
            local W, Hh = S.walker, S.hull
            if W then W.hotT = S.t; if W.e ~= e then cool(W.e) end end      -- (what they lose now is a burn, not a hit)
            if Hh then Hh.hotT = S.t; if Hh.e ~= e then cool(Hh.e) end end
        end
        if S.t - F.logT > 20 then F.logT = S.t; log("[Horse] fire on " .. name .. ": put out and cooled (it does not burn)") end
    end
    -- did a block just lose this much by burning, not by a hit? (it was hot a moment ago, or it is hot right now)
    function K.burnt(B, e, dmg)
        if dmg > CONFIG.FIRE_PROOF then return false end
        if S.t - (B.hotT or -99) < 1 then return true end
        if not K.isHot(e) then return false end
        B.hotT = S.t
        K.onFire(e, "it")
        return true
    end
    function K.fireWatch()
        local W, Hh = S.walker, S.hull
        if not F.temp then
            -- what is normal here
            local t = W and call(W.e, "getTemperature")
            F.temp = (fin(t) and t > -30 and t < 60) and t or CONFIG.BODY_TEMP
        end
        F.k = F.k + 1
        local k, hot = F.k, S.t - F.hotT < CONFIG.FIRE_WATCH
        local what = floor(k / 4) % 2 + 1
        if k % 4 == 0 then
            if W and K.isHot(W.e, what) then W.hotT = S.t; K.onFire(W.e, "the block it stands on") end
        elseif k % 4 == 2 then
            if Hh and K.isHot(Hh.e, what) then Hh.hotT = S.t; K.onFire(Hh.e, "its body") end
        elseif hot then
            if k % 4 == 1 then if W then cool(W.e) end elseif Hh then cool(Hh.e) end
        end
        -- three times a second the chip, and in between one of the devices (when there is a fire, more often)
        if k % 20 == 5 then
            local e = pinned(CONFIG.CHIP_INPUT)
            if e then if K.isHot(e) then K.onFire(e, "the chip") elseif hot then cool(e) end end
        elseif k % 20 == 15 or (hot and k % 10 == 9) then
            if not REST then
                REST = { CONFIG.HULL_SENSOR, CONFIG.PAD_INPUT, "living_trigger", "all_trigger" }
                for i = 1, seqLen(CONFIG.SYNTH_INPUTS) do REST[seqLen(REST) + 1] = CONFIG.SYNTH_INPUTS[i] end
            end
            F.j = F.j % (seqLen(REST) + 1) + 1
            local e = S.spare
            if REST[F.j] then e = pinned(REST[F.j]) end
            if e and K.isHot(e) then K.onFire(e, "one of its devices") end
        end
    end
    -- the chip and the sensor: frozen, and never solid (both in the first ticks, then one a second, in case somebody changes
    -- that); once the horse stands on the ground, the chip is laid down on it instead of hanging in the air
    function K.untouchable()
        if not UNTOUCH then UNTOUCH = { CONFIG.CHIP_INPUT, CONFIG.HULL_SENSOR }; S.devN = 0 end
        if S.devN < 2 or S.frame % 60 == 11 then
            local e = pinned(UNTOUCH[S.devN % 2 + 1])
            S.devN = S.devN + 1
            if e then
                S.own[e._id] = true
                BUD.n = BUD.n + 2
                ecall(e, "freeze", 1); ecall(e, "setCollisionEnabled", 0)
            end
        end
        if not S.chipLaid and S.ground and S.ground.ok then
            S.chipLaid = true
            local e = pinned(CONFIG.CHIP_INPUT)
            local x, y = getPos(e)
            local floorY = S.ground.y - CONFIG.WALKER_SIZE[2] * CONFIG.HORSE_SIZE / 2
            if x and abs(x - S.ground.x) < 25 and y > floorY and y < floorY + 8 then call(e, "setPosition", x, floorY + CONFIG.CHIP_LIES) end
        end
    end
end

---------------------------------------------------------------------
-- 6. THE DRAWN HORSE: body, neck, tail and four legs of two pieces each. Every piece hangs from its
--    joint; the legs reach their hooves with two-bone reaching (the hooves step on the floor).
---------------------------------------------------------------------
local D2R = pi / 180
local function rot(x, y, deg)
    local r = deg * D2R
    local c, s = cos(r), sin(r)
    return x * c - y * s, x * s + y * c
end
local function frac(v) return v - floor(v) end
local FAR = { hlowB = true, hupB = true, flowB = true, fupB = true }
function K.bindHorse()
    if S.H then return true end
    local H = S.binding
    if not H then
        H = { c = {}, phase = 0, bob = 0, pitch = 0, pivot = { 0, 0 }, neck = 0, idleT = 0, feet = {}, gait = "walk", lastPlant = {} }
        S.binding = H
    end
    for i = 1, seqLen(K.PIECES) do
        local k = K.PIECES[i]
        if not H.c[k] then
            local c = take(k)
            if not c then S.why = "the " .. k .. " sprite is missing"; return false end
            H.c[k] = c
            local d = FAR[k] and CONFIG.FAR_SHADE or 1
            sprColor(c, d, d, d, 1)
        end
    end
    S.H, S.binding = H, nil
    log("[Horse] the horse is ready: 9 drawn pieces")
    return true
end
-- local (horse, facing right, from the floor under its middle) to world: pitch about H.pivot, then mirror
local function toWorld(H, lx, ly)
    local Z = CONFIG.HORSE_SIZE
    local px, py = H.pivot[1], H.pivot[2]
    local rx, ry = rot(lx - px, ly - py, H.pitch)
    rx, ry = (rx + px) * Z, (ry + py + H.bob) * Z
    return S.A.x + (H.fs or S.face) * rx, S.A.y + ry
end
K.toWorld = toWorld
-- draws one piece: its pivot (px, py: 0..1 from the picture's top left) at local (lx, ly), turned a
-- degrees (local, facing right; 0 = as drawn), w x h metres
local function piece(c, lx, ly, a, w, h, pvx, pvy)
    local Z = CONFIG.HORSE_SIZE
    local dx, dy = rot((0.5 - pvx) * w, (pvy - 0.5) * h, a)
    local wx, wy = toWorld(S.H, lx + dx, ly + dy)
    -- while it turns round, the picture narrows to nothing and widens again the other way
    local fs = S.H.fs or S.face
    local f = (fs >= 0) and 1 or -1
    local m = max(abs(fs), 0.06)
    sprDraw(c, wx, wy, f * (a + S.H.pitch), f * m * w * Z, h * Z)
end
-- two-bone reaching: the joint at (jx, jy), the hoof at (fx, fy); the knee bends toward `bend` (+1 forward)
local function leg(cu, cl, jx, jy, fx, fy, upSize, lowSize, len, bend)
    local L1, L2 = len[1], len[2]
    local dx, dy = fx - jx, fy - jy
    local d = sqrt(dx * dx + dy * dy)
    if d < 0.05 then dx, dy, d = 0, -0.05, 0.05 end
    d = min(d, L1 + L2 - 0.001)
    local base = atan2(dy, dx)
    local cosA = clamp((L1 * L1 + d * d - L2 * L2) / (2 * L1 * d), -1, 1)
    local A = math.acos(cosA)
    -- the knee goes to the side that makes it point toward `bend`
    local k1x, k1y = jx + L1 * cos(base + A), jy + L1 * sin(base + A)
    local k2x, k2y = jx + L1 * cos(base - A), jy + L1 * sin(base - A)
    local kx, ky = k1x, k1y
    if (k2x - k1x) * bend > 0 then kx, ky = k2x, k2y end
    -- a picture hanging down has angle 0; turning it by a moves its bottom to (sin a, -cos a)
    local a1 = math.deg(atan2(kx - jx, -(ky - jy)))
    local a2 = math.deg(atan2(fx - kx, -(fy - ky)))
    piece(cu, jx, jy, a1, upSize[1], upSize[2], 0.5, 0.0)
    piece(cl, kx, ky, a2, lowSize[1], lowSize[2], 0.5, 0.0)
end
-- THE GAITS. Timings from studies of real horses:
--   walk    four even beats in the lateral order hind, fore, other hind, other fore; each hoof is on
--           the ground about 62% of the stride; the head nods twice a stride
--   trot    two beats: diagonal pairs land together; about 44% on the ground; the body bounces twice
--   canter  three beats: one hind, then the other hind with the opposite fore, then the leading fore,
--           then a moment with all four hooves in the air; the body rocks once a stride
--   gallop  four beats: hind, hind, fore, fore, then a long moment in the air; about 25% on the ground
-- The near legs (in front) are its left legs. `lift` is how high a hoof is lifted (fore, hind).
local GAITS = {
    walk   = { duty = 0.62, lift = { 0.13, 0.10 }, off = { hF = 0.00, fF = 0.25, hB = 0.50, fB = 0.75 },
               bob = 0.020, bobN = 2, pitch = 0.8, nod = 3.5, nodN = 2 },
    trot   = { duty = 0.44, lift = { 0.22, 0.16 }, off = { hF = 0.00, fB = 0.00, hB = 0.50, fF = 0.50 },
               bob = 0.045, bobN = 2, pitch = 1.0, nod = 1.5, nodN = 2 },
    canter = { duty = 0.38, lift = { 0.26, 0.20 }, off = { hF = 0.00, hB = 0.27, fF = 0.30, fB = 0.47 },
               bob = 0.060, bobN = 1, pitch = 5.0, nod = 6.0, nodN = 1 },
    gallop = { duty = 0.26, lift = { 0.30, 0.24 }, off = { hF = 0.00, hB = 0.10, fF = 0.36, fB = 0.48 },
               bob = 0.055, bobN = 1, pitch = 4.0, nod = 7.0, nodN = 1 },
}
local GAIT_NUM = { walk = 1, trot = 2, canter = 3, gallop = 4 }
local LEGS = {
    { k = "fF", up = "fupF", low = "flowF", at = "FRONT_AT", size = "UPPER_F", lsize = "LOWER_F", len = "LEN_F", bend = 1, far = false, fore = true },
    { k = "hF", up = "hupF", low = "hlowF", at = "HIND_AT", size = "UPPER_H", lsize = "LOWER_H", len = "LEN_H", bend = -1, far = false, fore = false },
    { k = "fB", up = "fupB", low = "flowB", at = "FRONT_AT", size = "UPPER_F", lsize = "LOWER_F", len = "LEN_F", bend = 1, far = true, fore = true },
    { k = "hB", up = "hupB", low = "hlowB", at = "HIND_AT", size = "UPPER_H", lsize = "LOWER_H", len = "LEN_H", bend = -1, far = true, fore = false },
}
local function smooth01(t) t = clamp(t, 0, 1); return t * t * (3 - 2 * t) end
local function smoother01(t) t = clamp(t, 0, 1); return t * t * t * (t * (t * 6 - 15) + 10) end
K.smooth01 = smooth01
-- one hoof in one gait at stride phase p: (x from under its joint, height, on the ground?)
--   stance: the hoof stays where it landed while the body moves over it (reach = exactly the distance
--           the body travels in that time, so it never slides)
--   swing:  it breaks over (heel first), folds up quickly (the highest point comes early, as the knee
--           or hock folds), swings forward with an ease-in-out and reaches a little before landing
local function hoof(G, L, p, reach)
    local q = frac(p + G.off[L.k])
    local duty = G.duty
    if q < duty then return reach * (1 - 2 * q / duty), 0, true end
    local s = (q - duty) / (1 - duty)
    local lift = G.lift[L.fore and 1 or 2]
    local x = -reach + 2 * reach * smoother01(s) + reach * 0.12 * sin(pi * s) ^ 2
    local y = lift * sin(pi * s ^ 0.72)
    return x, y, false
end
local function reachOf(G, st) return min(G.duty * st / 2, 0.36) end
-- how the body goes with the gait at stride phase ph: bob, rock, nod
local function bodyOf(G, ph)
    return G.bob * -cos(ph * 2 * pi * G.bobN), G.pitch * sin(ph * 2 * pi + 0.9), -G.nod * cos(ph * 2 * pi * G.nodN + 0.6)
end
function K.drawHorse()
    local H = S.H
    if not (H and S.A.x) then return end
    local W = S.walker
    local dt = S.dt
    local Z = CONFIG.HORSE_SIZE
    local v = W and W.vx or 0
    local sp = abs(v)
    local by = CONFIG.BODY_Y
    -- turning round: a short squash through nothing instead of a sudden flip
    H.fs = H.fs or S.face
    local turnRate = 2 / max(0.05, CONFIG.TURN_TIME)
    if H.fs < S.face then H.fs = min(S.face, H.fs + turnRate * dt) elseif H.fs > S.face then H.fs = max(S.face, H.fs - turnRate * dt) end
    -- the gait for this speed, and a blend from the last one
    local g = "walk"
    if sp >= CONFIG.GALLOP_FROM then g = "gallop" elseif sp >= CONFIG.CANTER_FROM then g = "canter" elseif sp >= CONFIG.TROT_FROM then g = "trot" end
    if g ~= H.gait then H.prevGait, H.gait, H.blendT = H.gait, g, S.t end
    local G = GAITS[g]
    local stride = CONFIG.STRIDE[GAIT_NUM[g]]
    local bw = 1
    local PG, pstride
    if H.prevGait and H.blendT then
        bw = smooth01((S.t - H.blendT) / max(0.05, CONFIG.GAIT_BLEND))
        if bw >= 1 then H.prevGait = nil else PG = GAITS[H.prevGait]; pstride = CONFIG.STRIDE[GAIT_NUM[H.prevGait]] end
    end
    local rstride = stride
    if PG then rstride = pstride + (stride - pstride) * bw end
    local dir = (v * S.face >= 0) and 1 or -1           -- walking backwards runs the steps backwards
    H.phase = frac(H.phase + dir * sp * dt / (rstride * Z))
    -- moving at all: fades in and out, so starting and stopping are not sudden
    local mk = clamp((sp - 0.08) / 0.5, 0, 1)
    H.mk = (H.mk or 0) + (mk - (H.mk or 0)) * perTick(0.25, dt)
    local moving = H.mk > 0.02
    local reach, preach = reachOf(G, stride), PG and reachOf(PG, pstride)
    -- the body: bob, rock and nod with the gait (blended); pitch for jumps, kicks and rearing
    local act = S.act
    local ph = H.phase
    local b1, p1, n1 = bodyOf(G, ph)
    if PG then local b0, p0, n0 = bodyOf(PG, ph); b1, p1, n1 = b0 + (b1 - b0) * bw, p0 + (p1 - p0) * bw, n0 + (n1 - n0) * bw end
    local tBob, tPitch, tNod = b1 * H.mk, p1 * H.mk, n1 * H.mk
    if not moving then
        tBob = 0.008 * sin(S.t * 1.9)                    -- breathing
    end
    -- hurt: a short jolt; down: it sinks to the floor and lies there
    local fl = clamp(1 - (S.t - (S.hurtT or -9)) / 0.35, 0, 1)
    if fl > 0 then tBob = tBob - 0.05 * fl * (S.hurtK or 1); tPitch = tPitch + 4 * fl * (S.hurtK or 1) * sin(S.t * 40) end
    H.deadK = (H.deadK or 0) + ((S.dead and 1 or 0) - (H.deadK or 0)) * perTick(0.12, dt)
    if H.deadK > 0.01 then tBob = tBob * (1 - H.deadK) - (by - 0.52) * H.deadK; tPitch = tPitch * (1 - H.deadK) - 3 * H.deadK end
    local pvx, pvy = 0, by
    if S.air then tPitch = clamp((W and W.vy or 0) * 2.2, -14, 16) end
    local kickK, rearK = 0, 0
    if act and act.kind == "kick" then
        local k = (S.t - act.t0) / CONFIG.KICK_TIME
        kickK = (k < 0.35) and smooth01(k / 0.35) or smooth01(1 - (k - 0.35) / 0.65)
        tPitch = -16 * kickK
        pvx, pvy = CONFIG.FRONT_AT[1], 0
    elseif act and act.kind == "rear" then
        local t = S.t - act.t0
        if t < CONFIG.REAR_UP then rearK = t / CONFIG.REAR_UP
        elseif t < CONFIG.REAR_DOWN then rearK = 1
        else rearK = max(0, 1 - (t - CONFIG.REAR_DOWN) / 0.18) end
        rearK = smooth01(rearK)
        tPitch = CONFIG.REAR_ANGLE * rearK
        pvx, pvy = CONFIG.HIND_AT[1], 0
    end
    local k = perTick(0.30, dt)
    H.bob = H.bob + (tBob - H.bob) * k
    H.pitch = H.pitch + (tPitch - H.pitch) * ((act or S.air) and perTick(0.5, dt) or k)
    H.pivot[1], H.pivot[2] = pvx, pvy
    H.kickK, H.rearK = kickK, rearK
    -- standing a while: it rests one hind leg (hip dropped, hoof tipped)
    local rest = (not moving and not act and not S.air and S.t - (H.idleT or 0) > 4) and 1 or 0
    H.rest = (H.rest or 0) + (rest - (H.rest or 0)) * perTick(0.08, dt)
    -- the hooves
    for i = 1, 4 do
        local L = LEGS[i]
        local at = CONFIG[L.at]
        local shift = L.far and CONFIG.FAR_SHIFT or 0
        local jx, jy = at[1] + shift, by + at[2]
        local fx, fy
        local down = true
        if S.air then
            -- tucked up in a jump: front hooves folded under the chest, back legs stretched behind
            if L.fore then fx, fy = jx + 0.22, jy - 0.50 else fx, fy = jx - 0.42, jy - 0.68 end
        else
            local hx, hy, d = hoof(G, L, ph, reach)
            if PG then
                local ox, oy, od = hoof(PG, L, ph, preach)
                hx, hy = ox + (hx - ox) * bw, oy + (hy - oy) * bw
                d = (bw < 0.5) and od or d
            end
            fx, fy = jx + hx * H.mk, hy * H.mk
            down = d or not moving
            if not L.fore and not L.far and H.rest > 0.01 then
                fx, fy = fx + 0.06 * H.rest, fy + 0.05 * H.rest
            end
            -- a hoof that just touched the floor: a hoofbeat (near legs only, so it is not too busy)
            if moving and down and H.lastPlant[L.k] == false and not L.far then playCues(CONFIG.CUE_HOOF) end
            H.lastPlant[L.k] = down
        end
        -- down: legs stretched out along the floor
        if H.deadK > 0.01 then
            local tx, ty = jx + (L.fore and 0.62 or -0.66) + (L.far and 0.08 or 0), 0
            fx, fy = fx + (tx - fx) * H.deadK, fy + (ty - fy) * H.deadK
        end
        -- kicking: the back legs shoot out behind; rearing: the front legs paw the air
        if kickK > 0 and not L.fore then fx, fy = jx - 0.35 - 0.75 * kickK, jy - 0.85 + 0.75 * kickK end
        if rearK > 0 and L.fore then
            local paw = sin((S.t - act.t0) * 12 + (L.far and 1.6 or 0))
            fx = fx + (0.32 + 0.14 * paw - (fx - jx)) * rearK
            fy = fy + ((jy - 0.50 + 0.12 * paw) - fy) * rearK
        end
        -- hooves on the floor stay on the floor whatever the body does (bob, rock, pitch): back to
        -- the body's own frame
        local bodyLeg = S.air or (kickK > 0.05 and not L.fore) or (rearK > 0.05 and L.fore)
        if not bodyLeg then
            local cx, cy = rot(fx - pvx, fy - H.bob - pvy, -H.pitch)
            fx, fy = cx + pvx, cy + pvy
        end
        local F = H.feet[L.k]
        if not F then F = { fx, fy }; H.feet[L.k] = F end
        -- planted hooves follow exactly; lifted ones and posed ones (jump, kick, rear) ease in
        local s = (down and not bodyLeg and not S.air) and 1 or perTick(0.55, dt)
        F[1], F[2] = F[1] + (fx - F[1]) * s, F[2] + (fy - F[2]) * s
    end
    -- the head (part of your body picture, so it nods with the body): with the gait, down when
    -- galloping, up when rearing, grazing after standing still a while
    local tNeck = tNod
    if moving then
        H.idleT = S.t
        if g == "gallop" or (PG and H.prevGait == "gallop") then tNeck = tNeck - 6 * (g == "gallop" and bw or (1 - bw)) end
    elseif S.t - (H.idleT or 0) > CONFIG.GRAZE_AFTER and not act and not S.air then
        local gt = (S.t - H.idleT - CONFIG.GRAZE_AFTER) % 9
        if gt < 4 then tNeck = -50 + 3 * sin(S.t * 5) end
    else
        tNeck = 1.2 * sin(S.t * 0.7) + 0.8 * sin(S.t * 1.7)   -- looking about
    end
    if rearK > 0 then tNeck = 18 * rearK end
    if kickK > 0 then tNeck = -10 * kickK end
    if H.deadK > 0.01 then tNeck = tNeck * (1 - H.deadK) - 22 * H.deadK end
    H.neck = H.neck + (tNeck - H.neck) * perTick(0.18, dt)
    -- draw: far legs, body, near legs (each picture has its own depth already)
    for i = 1, 4 do
        local L = LEGS[i]
        local at = CONFIG[L.at]
        local shift = L.far and CONFIG.FAR_SHIFT or 0
        local F = H.feet[L.k]
        leg(H.c[L.up], H.c[L.low], at[1] + shift, by + at[2], F[1], F[2], CONFIG[L.size], CONFIG[L.lsize], CONFIG[L.len], L.bend)
    end
    local B = CONFIG.BODY_SIZE
    piece(H.c.body, 0, by, H.neck * 0.06, B[1], B[2], 0.5, 0.5)
    -- its colour: a red flash when it is hurt, a little darker when it is badly hurt or down; when nothing changes,
    -- one piece's colour is sent again now and then (if the game ever resets it, it comes back)
    local red = fl
    local dim = 1 - 0.25 * H.deadK - ((S.hp and S.hp < CONFIG.HEALTH * CONFIG.LIMP_BELOW) and 0.1 or 0)
    local key = floor(red * 20) * 100 + floor(dim * 40)
    local i1, i2 = 1, 9
    if key == H.tintKey then
        H.tintI = (H.tintI or 0) % 9 + 1
        i1, i2 = H.tintI, H.tintI
        if S.frame % 8 ~= 0 then i2 = 0 end
    end
    H.tintKey = key
    for i = i1, i2 do
        local kname = K.PIECES[i]
        local d = dim * (FAR[kname] and CONFIG.FAR_SHADE or 1)
        sprColor(H.c[kname], d, d * (1 - 0.6 * red), d * (1 - 0.6 * red), 1)
    end
end
-- the saddle's seat in the world (its rider's hip joints go there) and how the horse is tilted (degrees, world)
function K.seatPos()
    local H = S.H
    if not (H and S.A.x) then return nil end
    local x, y = toWorld(H, CONFIG.SEAT_AT[1], CONFIG.BODY_Y + CONFIG.SEAT_AT[2])
    return x, y + CONFIG.SEAT_UP, S.face * H.pitch
end
-- a point in front of (dx > 0) or behind it, from the floor under its middle (world)
function K.localPoint(dx, dy)
    local Z = CONFIG.HORSE_SIZE
    return S.A.x + S.face * dx * Z, S.A.y + dy * Z
end
