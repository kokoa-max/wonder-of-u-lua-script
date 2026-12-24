---------------------------------------------------------------------
-- 5. THE WALKER: one hidden solid block under the hooves slides along the floor. Everything you see is
--    drawn around it, so nothing is a ragdoll and nothing can come apart.
---------------------------------------------------------------------
local K = {}                        -- the Horseman's own functions (a table keeps the chip under the local limit)
local D2R = pi / 180
local PXM = CONFIG.PX               -- metres per picture pixel
local SC = PXM / TEXEL              -- sprite scale for one picture pixel = PX metres
local function camPos()
    if camera and camera.getPosition then
        local ok, a, b = pcall(camera.getPosition)
        if ok then
            BUD.n = BUD.n + 1
            if type(a) == "table" then a, b = a.x or a[1], a.y or a[2] end
            if fin(a) and fin(b) then return a, b end
        end
    end
    return 0, 0
end
local function lerp(a, b, k) return a + (b - a) * k end
local function easeIO(q) q = clamp(q, 0, 1); return q * q * (3 - 2 * q) end
local function frac(v) return v - floor(v) end
local function smoother01(t) t = clamp(t, 0, 1); return t * t * t * (t * (t * 6 - 15) + 10) end
-- the angle of a bone from (x1, y1) to (x2, y2): 0 = hanging straight down, + = its end swings forward
local function boneAngle(x1, y1, x2, y2) return math.deg(atan2(x2 - x1, -(y2 - y1))) end
-- sizes the block e to w x h metres (from its own size, so any block works)
function K.sizeBlock(e, w, h)
    local sx, sy = call(e, "getScale")
    local w0, h0 = call(e, "getSize")
    if fin(sx) and fin(sy) and fin(w0) and w0 > 0.005 and fin(h0) and h0 > 0.005 then
        setScale(e, sx * w / w0, sy * h / h0)
        return true
    end
    return false
end
-- a block is made solid, heavy and awake (never turning)
local function wake(e)
    BUD.n = BUD.n + 5
    ecall(e, "freeze", 0); ecall(e, "setGravityScale", 1)
    ecall(e, "freezeRotation", 1)
    ecall(e, "setAngle", 0)
    ecall(e, "setCollisionEnabled", 1)
end
-- from now on he stands on the block e, at (x, y)
function K.walkerSet(e, x, y, vx, vy)
    S.own[e._id] = true
    local W = CONFIG.WALKER_SIZE
    K.sizeBlock(e, W[1], W[2])
    BUD.n = BUD.n + 5
    ecall(e, "setVisible", 0); ecall(e, "setColor", 1, 1, 1, 0); ecall(e, "setDraggable", 0)
    wake(e)
    ecall(e, "setPosition", x, y); ecall(e, "setVelocity", vx, vy)
    S.walker = { e = e, x = x, y = y, vx = vx, vy = vy, h = W[2], lastX = nil, stillT = 0, lvy = vy, lvx = vx, stood = 0, hops = 0, hotT = -99 }
    return S.walker
end
-- S.ground: where he last stood for a moment (x, y; ok = he has), where he was a tick ago (lx, ly, lvx), and when he was
-- last put back (backT)
function K.walkerInit()
    if S.walker then return S.walker end
    if S.ground then return K.walkerNext() end              -- (he had one and lost it)
    local id = devId(CONFIG.WALKER_INPUT)
    local e = id and ent(id)
    if not (e and isValid(e)) then
        S.waited = (S.waited or 0) + 1                      -- (the game may name it a moment later: only after a second is it lost)
        if S.waited < 30 then return nil end
        e = K.spareTake()
        if not e then K.blockAsk("spare"); return nil end
    end
    local cx, cy = camPos()
    local x, y = cx + CONFIG.SPAWN_OFFSET[1], cy + CONFIG.SPAWN_OFFSET[2]
    S.ground = { x = x, y = y, ok = false, lx = x, ly = y, lvx = 0, backT = -99 }
    log("[Horsemen] its walker block is ready")
    return K.walkerSet(e, x, y, 0, 0)
end
-- the block he stood on is gone (burnt, broken, deleted): the spare takes its place on the spot, or where he last stood if
-- he was falling. Without a spare a new block is on its way in a few ticks.
function K.walkerNext()
    local Gr = S.ground
    local e = K.spareTake()
    if not e then K.blockAsk("spare"); return nil end
    local x, y, vx = Gr.lx, Gr.ly, Gr.lvx
    if Gr.ok and y < Gr.y - 1 then x, y, vx = Gr.x, Gr.y, 0 end
    S.swaps = (S.swaps or 0) + 1
    log("[Horsemen] the block he stands on was lost: another one has taken its place")
    return K.walkerSet(e, x, y + 0.05, vx, 0)
end
-- the ground did not hold him: back to where he last stood, on a fresh block if there is one (a burnt one may not carry him)
function K.sunk(W, far)
    local Gr = S.ground
    local x, y, where = Gr.x, Gr.y + 0.1, "where he last stood"
    if far or not Gr.ok or S.t - Gr.backT < 8 then
        x, y, where = W.camX + CONFIG.SPAWN_OFFSET[1], W.camY + CONFIG.SPAWN_OFFSET[2], "in the middle of the screen"
        Gr.x, Gr.y, Gr.ok = x, y, false
    end
    Gr.backT = S.t
    local old, e = W.e, K.spareTake()
    if e then BUD.n = BUD.n + 2; ecall(old, "setCollisionEnabled", 0); ecall(old, "delete") end
    K.walkerSet(e or old, x, y, 0, 0)
    S.sunk = (S.sunk or 0) + 1
    log("[Horsemen] " .. (far and "he fell off the map" or "the ground did not hold him") .. ": he is back " .. where)
end
-- where the walker is now; put back if it fell through the ground or off the map
function K.walkerRead()
    local W = S.walker
    if not W then return false end
    -- (a block that is gone may still answer, with a place that means nothing: so first, is it there?)
    local there = isValid(W.e)
    local x, y
    if there then x, y = getPos(W.e) end
    if not x then
        W.lost = (W.lost or 0) + 1
        if there and W.lost < 10 then return false end      -- (it is there, but does not say where: the next tick)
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
    local vx, vy = getVel(W.e)
    W.lvx, W.lvy = W.vx, W.vy
    W.vx, W.vy = vx or 0, vy or 0
    local far = abs(x - W.camX) > CONFIG.FALL_LIMIT or abs(y - W.camY) > CONFIG.FALL_LIMIT
    local deep = Gr.ok and Gr.y - y or 0
    local sunk = far
    if S.t - W.hotT < 3 then sunk = sunk or (deep > CONFIG.SINK_BURNT and W.vy < -4) end
    if deep > CONFIG.SINK and W.vy < -8 then
        -- (down a high cliff, with the screen following him: that is a fall like any other, he may land)
        W.camX, W.camY = camPos()
        sunk = sunk or y < W.camY - CONFIG.SINK / 2 or deep > CONFIG.SINK * 3
    end
    if sunk then
        K.sunk(W, far)
        return false
    end
    W.x, W.y = x, y
    Gr.lx, Gr.ly, Gr.lvx = x, y, W.vx
    -- does something carry him? He stands, or he goes up or down a slope at an even speed; who falls gets faster and faster
    -- (and at the top of a jump he only seems to stand)
    if S.t - S.jumpT > 0.4 and (abs(W.vy) < 1 or (W.vy > -14 and abs(W.vy - W.lvy) < 0.15)) then
        W.stood = min(0.4, W.stood + S.dt)
        if W.stood > 0.35 then Gr.x, Gr.y, Gr.ok = x, y, true end
    else W.stood = max(0, W.stood - S.dt * 2) end
    -- the drawing follows the block smoothly, so physics jitter never shakes the horse
    local fx, fy = x, y - W.h / 2
    if not S.A.x or abs(S.A.x - fx) > 2 or abs(S.A.y - fy) > 2 then S.A.x, S.A.y = fx, fy; S.jumped = true
    else
        S.A.x = S.A.x + (fx - S.A.x) * perTick(CONFIG.FOLLOW[1], S.dt)
        S.A.y = S.A.y + (fy - S.A.y) * perTick(CONFIG.FOLLOW[2], S.dt)
    end
    -- how hard it speeds up (m/s per second, forward = the way it faces): the loose things feel it
    local ax = ((W.vx - W.lvx) / max(S.dt, 0.01)) * S.face
    S.accX = (S.accX or 0) + (clamp(ax, -40, 40) - (S.accX or 0)) * 0.5
    S.air = abs(W.vy) > 1.2 or (S.t - S.jumpT < 0.25)
    return true
end
-- the sideways speed it wants (the floor and gravity do the rest); a small hop when it is stuck
function K.walkerDrive(want)
    local W = S.walker
    if not W then return end
    local k = perTick(CONFIG.ACCEL, S.dt)
    local nv = W.vx + (want - W.vx) * min(1, k * 2)
    if abs(want) < 0.05 and abs(W.vx) < 0.15 then nv = 0 end
    local nvy = W.vy
    if abs(want) > 0.5 and W.lastX and abs(W.x - W.lastX) < 0.004 then
        W.stillT = W.stillT + S.dt
        if W.stillT > 0.5 and abs(W.vy) < 0.3 then
            W.stillT = 0; nvy = CONFIG.STUCK_HOP; S.stuckHops = (S.stuckHops or 0) + 1
            W.hops = W.hops + 1
            if W.hops % 3 == 0 then wake(W.e) end            -- (three hops and still there: it may have been frozen)
        end
    else W.stillT, W.hops = 0, 0 end
    W.lastX = W.x
    if abs(nv - W.vx) > 0.04 or nvy ~= W.vy then setVel(W.e, nv, nvy); W.vx, W.vy = nv, nvy end
end

---------------------------------------------------------------------
-- 5b. NEW BLOCKS: a spare waits far above, hidden and frozen; when it is used, the next one is made. A new block is asked
--     from the game (it arrives a few ticks later): a copy of one he has, or a plate from the game's own list.
---------------------------------------------------------------------
do
    local TRY = {}
    local pinned = false                                    -- the save's own spare has been used
    -- is one of this kind on its way? (what takes longer than 3 s is forgotten)
    function K.asked(kind, slot)
        local q, yes = S.req, false
        for i = seqLen(q), 1, -1 do
            if q[i].t and S.t - q[i].t > 3 then removeAt(q, i)
            elseif q[i].kind == kind and q[i].slot == slot then yes = true end
        end
        return yes
    end
    function K.blockAsk(kind, slot)
        if not spawn or K.asked(kind, slot) then return end
        local x, y = S.A.x, S.A.y
        if not (fin(x) and fin(y)) then x, y = camPos() end
        y = y + CONFIG.PARK_Y
        local n = (TRY[kind] or 0) + 1
        TRY[kind] = n
        -- a spare is made of metal, a block that can be hit is a copy of another one; the next try the other way round
        local src
        for i = 1, seqLen(CONFIG.HITBOX) do
            local B = S.hb[i]
            if B and isValid(B.e) then src = B.e; break end
        end
        local copy = (kind == "hb") == (n % 2 == 1)
        for _ = 1, 2 do
            local ok, id = false, nil
            BUD.n = BUD.n + 1
            if copy then if src and spawn.clone then ok, id = pcall(spawn.clone, src._id, x, y) end
            elseif spawn.create then ok, id = pcall(spawn.create, (kind == "hb") and CONFIG.HIT_ALIAS or CONFIG.SPARE_ALIAS, x, y) end
            if ok and id and id ~= 0 then
                S.req[seqLen(S.req) + 1] = { kind = kind, id = id, slot = slot, t = S.t }
                return
            end
            copy = not copy                                 -- (that way it does not work: at once the other one)
        end
    end
    function K.spareSet(e)
        TRY.spare = 0
        S.own[e._id] = true
        BUD.n = BUD.n + 7
        ecall(e, "freeze", 1); ecall(e, "setGravityScale", 0)
        ecall(e, "setVisible", 0); ecall(e, "setColor", 1, 1, 1, 0); ecall(e, "setDraggable", 0)
        ecall(e, "setPosition", S.A.x or 0, (S.A.y or 0) + CONFIG.PARK_Y)
        ecall(e, "setHealth", 100000)
        S.spare = e
    end
    -- the spare, if there is one (it is his no longer)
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
        if S.frame % 30 ~= 17 then return end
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
-- 5c. HE DOES NOT BURN. The game's fire burns things away, and hidden things carry him: the block he stands on, the blocks
--     that can be hit, the chip, its sensors and other devices. One or two of them are felt each tick: is it hot, is it
--     burning? Then it is put out and cooled at once, and for FIRE_WATCH seconds his blocks and the chip are cooled in turns.
--     The chip and the sensors are frozen, and nothing can touch them: neither fire nor fists, and he does not run into them.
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
    -- something of his is hot: out with it
    function K.onFire(e, name)
        if S.t - F.hotT > CONFIG.FIRE_WATCH then F.n = F.n + 1 end
        F.hotT = S.t
        cool(e)
        if S.t >= F.allT then                               -- (what is next to it will burn in a moment: all of him, at once)
            F.allT = S.t + 0.25
            local W = S.walker
            if W and W.e ~= e then cool(W.e) end
            for i = 1, seqLen(CONFIG.HITBOX) do
                local B = S.hb[i]
                if B then B.hotT = S.t; if B.e ~= e then cool(B.e) end end      -- (what they lose now is a burn, not a hit)
            end
        end
        if S.t - F.logT > 20 then F.logT = S.t; log("[Horsemen] fire on " .. name .. ": put out and cooled (he does not burn)") end
    end
    function K.fireWatch()
        local W = S.walker
        if not F.temp then
            -- what is normal here
            local t = W and call(W.e, "getTemperature")
            F.temp = (fin(t) and t > -30 and t < 60) and t or CONFIG.BODY_TEMP
        end
        F.k = F.k + 1
        local k, hot = F.k, S.t - F.hotT < CONFIG.FIRE_WATCH
        local what = floor(k / 2) % 2 + 1
        if W then
            if k % 2 == 0 and K.isHot(W.e, what) then W.hotT = S.t; K.onFire(W.e, "the block he stands on")
            elseif hot then cool(W.e) end
        end
        if k % 2 == 1 then
            local B = S.hb[floor(k / 2) % seqLen(CONFIG.HITBOX) + 1]
            if B then
                if K.isHot(B.e, what) then B.hotT = S.t; K.onFire(B.e, "one of his blocks") elseif hot then cool(B.e) end
            end
        end
        -- three times a second the chip, and in between one of the devices (when there is a fire, more often)
        if k % 10 == 0 then
            local e = pinned(CONFIG.CHIP_INPUT)
            if e then if K.isHot(e) then K.onFire(e, "the chip") elseif hot then cool(e) end end
        elseif k % 10 == 5 or (hot and k % 5 == 2) then
            if not REST then
                REST = { CONFIG.LAMP_INPUT, "cnt1", CONFIG.PAD_INPUT, "cnt2", "living_trigger", "cnt3", "all_trigger" }
                for i = 1, seqLen(CONFIG.SYNTH_INPUTS) do REST[seqLen(REST) + 1] = CONFIG.SYNTH_INPUTS[i] end
            end
            F.j = F.j % (seqLen(REST) + 1) + 1
            local e = S.spare
            if REST[F.j] then e = pinned(REST[F.j]) end
            if e and K.isHot(e) then K.onFire(e, "one of his devices") end
        end
    end
    -- the chip and the sensors: frozen, and never solid (all of them in the first ticks, then one a second, in case somebody
    -- changes that); once he stands on the ground, the chip is laid down on it instead of hanging in the air
    function K.untouchable()
        if not UNTOUCH then
            UNTOUCH = { CONFIG.CHIP_INPUT }
            for i = 1, seqLen(CONFIG.HITBOX) do UNTOUCH[seqLen(UNTOUCH) + 1] = "cnt" .. i end
            S.devN = 0
        end
        local n = seqLen(UNTOUCH)
        if S.devN < n or S.frame % 30 == 11 then
            local e = pinned(UNTOUCH[S.devN % n + 1])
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
            local floorY = S.ground.y - CONFIG.WALKER_SIZE[2] / 2
            if x and abs(x - S.ground.x) < 25 and y > floorY and y < floorY + 8 then call(e, "setPosition", x, floorY + CONFIG.CHIP_LIES) end
        end
    end
end

---------------------------------------------------------------------
-- 6. DRAWING A PIECE: every picture is placed by one of its pixels (its joint). The horse's frame is
--    in picture pixels from the floor under its middle (x forward, y up); it pitches (rearing, kicking,
--    jumping) about a pivot and bobs with its gait. Mirrored when it faces left; squashed while turning.
---------------------------------------------------------------------
local PIECE = {}                     -- kind -> picture size
for i = 1, seqLen(CONFIG.PIECES) do
    local d = CONFIG.PIECES[i]
    local px = CONFIG.TEX[d.tex]
    PIECE[d.kind] = { w = px[1], h = px[2] }
end
for i = 1, seqLen(CONFIG.FX) do
    local d = CONFIG.FX[i]
    local px = CONFIG.TEX[d.tex]
    PIECE[d.k] = { w = px[1], h = px[2] }
end
-- bones: joint a, joint b, length and the angle the bone has in its own picture
local BN = {}
local function bone(name, a, b)
    BN[name] = { a = a, b = b, len = sqrt((b[1] - a[1]) ^ 2 + (b[2] - a[2]) ^ 2), rest = math.deg(atan2(b[1] - a[1], b[2] - a[2])) }
end
for nm, d in pairs(CONFIG.LEG) do bone(nm, d.a, d.b) end
for nm, d in pairs(CONFIG.BONE) do bone(nm, d.a, d.b) end
bone("tail", CONFIG.TAIL_PIVOT, { 3, 39 })
K.BN = BN
-- the three points the horse can tip about, and the drawing orders (made once, used every tick)
local PIV_BODY, PIV_FRONT, PIV_HIND = { 0, CONFIG.BODY_POS[2] }, { CONFIG.FRONT_AT[1], 0 }, { CONFIG.HIND_AT[1], 0 }
K.HORSE_FAR = { "hlowB", "hupB", "flowB", "fupB" }
K.HORSE_NEAR = { "hbody", "tail", "hupF", "hlowF", "fupF", "flowF", "hneck" }
K.SUN_PARTS = { "sneck", "sbody", "sfupF", "sflowF", "shupF", "shlowF", "stail" }     -- the burning horse, from head to tail
K.RIDER_PARTS = { "legB", "uarmB", "foreB", "cape3", "cape2", "cape1", "trunk", "thighF", "shinF", "footF", "sword",
                      "scabbard", "hilt", "uarmF", "foreF", "handF", "head" }
-- (the sword and its handle are shown by drawSword: the whole sword in his hand, only the handle in the scabbard)
K.RIDER_SHOW = { "legB", "uarmB", "foreB", "cape3", "cape2", "cape1", "trunk", "thighF", "shinF", "footF",
                     "scabbard", "uarmF", "foreF", "handF", "head" }
-- how dark each of the rider's pieces is (his far arm and leg are darker; the burning head and hand never
-- are; the far arm's shade is in its picture, because its hand burns too)
K.RIDER_SHADE = { legB = CONFIG.BACK_SHADE, uarmB = CONFIG.BACK_SHADE }
K.RIDER_FIRE = { head = true, handF = true }
local HS = { pitch = 0, piv = { 0, 0 }, bob = 0, c = 1, s = 0 }   -- the horse frame this tick (c, s: cosine and sine of its pitch)
-- horse-frame pixels -> world
local function HW(lx, ly)
    local px, py, c, s = HS.piv[1], HS.piv[2], HS.c, HS.s
    local dx, dy = lx - px, ly - py
    return S.A.x + S.fs * (px + dx * c - dy * s) * PXM, S.A.y + (py + dx * s + dy * c + HS.bob) * PXM
end
-- world -> horse-frame pixels (for reaching toward things in the world)
local function toLocal(X, Y)
    local f = (abs(S.fs) > 0.06) and S.fs or S.face
    local x, y = (X - S.A.x) / (f * PXM), (Y - S.A.y) / PXM - HS.bob
    local r = -HS.pitch * D2R
    local px, py = HS.piv[1], HS.piv[2]
    local dx, dy = x - px, y - py
    return px + dx * cos(r) - dy * sin(r), py + dx * sin(r) + dy * cos(r)
end
K.HW, K.toLocal, K.PXM = HW, toLocal, PXM
-- the height in the horse's frame that lies g pixels above the ground, under or over the point x of that frame
-- (when he lies there, or gets up, the frame is low and tilted: nothing of him may sink into the floor)
function K.floorAt(x, g)
    local px, py = HS.piv[1], HS.piv[2]
    return py + (g - HS.bob - py - (x - px) * HS.s) / max(0.5, HS.c)
end
function K.pitchNow() return HS.pitch end
local function fsign() return (S.fs >= 0) and 1 or -1 end
local function fsq() return max(abs(S.fs), 0.06) end
-- a piece whose picture pixel (ax, ay) goes to horse-frame point (lx, ly), turned rot degrees
-- (counter-clockwise when it faces right), stretched kx / ky
local function put(c, kind, ax, ay, lx, ly, rot, kx, ky)
    if not c then return end
    local P = PIECE[kind]
    kx, ky = kx or 1, ky or 1
    local ox, oy = (P.w * 0.5 - ax) * kx, (ay - P.h * 0.5) * ky
    local r = rot * D2R
    local X, Y = HW(lx + ox * cos(r) - oy * sin(r), ly + ox * sin(r) + oy * cos(r))
    local f = fsign()
    sprScale(c, f * fsq() * kx * SC, ky * SC)
    sprMove(c, X, Y, f * (rot + HS.pitch))
end
-- the same, but placed in the world (X, Y) and turned in the world (for things gravity hangs: cape, tail)
local function putW(c, kind, ax, ay, X, Y, rot, kx, ky)
    if not c then return end
    local P = PIECE[kind]
    kx, ky = kx or 1, ky or 1
    local ox, oy = (P.w * 0.5 - ax) * kx, (ay - P.h * 0.5) * ky
    local r = rot * D2R
    local f, m = fsign(), fsq()
    sprScale(c, f * m * kx * SC, ky * SC)
    sprMove(c, X + f * m * (ox * cos(r) - oy * sin(r)) * PXM, Y + (ox * sin(r) + oy * cos(r)) * PXM, f * rot)
end
K.put, K.putW = put, putW
-- a bone drawn from joint (x, y) pointing at angle ang (0 = down, + = forward)
local function putBone(c, kind, bname, x, y, ang, kx, ky)
    local B = BN[bname]
    put(c, kind, B.a[1], B.a[2], x, y, ang - B.rest, kx, ky)
end
-- two-bone reaching: from a joint to a target (tx, ty) with bones L1, L2; the middle joint bends to
-- the side `side` (+1: counter-clockwise from the line to the target)
local function solve2(tx, ty, L1, L2, side)
    local d = sqrt(tx * tx + ty * ty)
    if d < 1e-4 then tx, ty, d = 0, -1e-4, 1e-4 end
    local far, near = (L1 + L2) * 0.999, abs(L1 - L2) + 0.5
    if d > far then tx, ty, d = tx / d * far, ty / d * far, far
    elseif d < near then tx, ty, d = tx / d * near, ty / d * near, near end
    local c = clamp((L1 * L1 + d * d - L2 * L2) / (2 * L1 * d), -1, 1)
    local a = atan2(ty, tx) + side * math.acos(c)
    return cos(a) * L1, sin(a) * L1, tx, ty
end
K.solve2 = solve2
local function rotAbout(x, y, cx, cy, deg)
    local r = deg * D2R
    local dx, dy = x - cx, y - cy
    return cx + dx * cos(r) - dy * sin(r), cy + dx * sin(r) + dy * cos(r)
end
K.rotAbout = rotAbout

---------------------------------------------------------------------
-- 7. ROPES: the cape and the tail are short chains of points moved by gravity, by the air they drag
--    through and by a weak memory of their drawn shape (verlet: each point keeps its own speed).
---------------------------------------------------------------------
-- R = { pts = {{x, y, px, py}, ...}, len = {...} (metres), rest = {...} (degrees of each piece when
-- hanging still), stiff = shape memory, drag = air }
function K.ropeStep(R, ax, ay, dt, wobble)
    local P = R.pts
    local n = seqLen(P)
    if n == 0 or not (fin(ax) and fin(ay)) then return end
    -- a jump (teleport): the rope is laid out again in its drawn shape
    if not R.ok or abs(P[1][1] - ax) > 3 or abs(P[1][2] - ay) > 3 then
        local x, y = ax, ay
        local dash = S.t - S.sun.dashT < 0.2                -- (an instant charge: they stream back)
        for i = 1, n do
            local q = P[i]
            q[1], q[2], q[3], q[4] = x, y, x, y
            if i < n then
                local a = (dash and -72 or R.rest[i]) * D2R
                x, y = x + S.face * sin(a) * R.len[i], y - cos(a) * R.len[i]
            end
        end
        R.ok = true
        return
    end
    local steps = (dt > 0.022) and 2 or 1
    local h = dt / steps
    local g = 9.8
    -- (he lies on the ground: they lie out flat behind, and never sink into the floor)
    local lay = S.fp and S.fp.k or 0
    local stiff, floorY = R.stiff * (1 + 2 * lay), (S.A.y or -1e9) + 0.05 + 0.08 * lay
    for _ = 1, steps do
        P[1][3], P[1][4] = P[1][1], P[1][2]
        P[1][1], P[1][2] = ax, ay
        for i = 2, n do
            local q, pr = P[i], P[i - 1]
            -- shape memory: a pull toward where this point would be if the piece above hung as drawn
            local a = lerp(R.rest[i - 1], -88, lay) * D2R
            local tx, ty = pr[1] + S.face * sin(a) * R.len[i - 1], pr[2] - cos(a) * R.len[i - 1]
            local fx, fy = (tx - q[1]) * stiff, (ty - q[2]) * stiff - g
            if wobble then fx, fy = fx + wobble * sin(S.t * 9.3 + i * 1.7), fy + wobble * 0.6 * sin(S.t * 7.1 + i * 2.3) end
            local vx, vy = (q[1] - q[3]) * (1 - R.drag), (q[2] - q[4]) * (1 - R.drag)
            q[3], q[4] = q[1], q[2]
            q[1], q[2] = q[1] + vx + fx * h * h, q[2] + vy + fy * h * h
        end
        -- keep each piece its own length (three passes)
        for _ = 1, 3 do
            for i = 2, n do
                local q, pr = P[i], P[i - 1]
                local dx, dy = q[1] - pr[1], q[2] - pr[2]
                local d = sqrt(dx * dx + dy * dy)
                if d > 1e-6 then
                    local L = R.len[i - 1]
                    local k = (d - L) / d
                    if i == 2 then q[1], q[2] = q[1] - dx * k, q[2] - dy * k
                    else
                        q[1], q[2] = q[1] - dx * k * 0.5, q[2] - dy * k * 0.5
                        pr[1], pr[2] = pr[1] + dx * k * 0.5, pr[2] + dy * k * 0.5
                    end
                end
            end
        end
        if lay > 0 then for i = 2, n do if P[i][2] < floorY then P[i][2] = floorY end end end
    end
end
-- the angle of rope piece i (0 = hanging down, + = toward the way it faces)
function K.ropeAngle(R, i)
    local a, b = R.pts[i], R.pts[i + 1]
    return math.deg(atan2((b[1] - a[1]) * S.face, -(b[2] - a[2])))
end
local function newRope(names, stiff, drag)
    local R = { pts = {}, len = {}, rest = {}, names = names, stiff = stiff, drag = drag, ok = false }
    for i = 1, seqLen(names) do
        local B = BN[names[i]]
        R.len[i] = B.len * PXM
        R.rest[i] = B.rest
        R.pts[i] = { 0, 0, 0, 0 }
    end
    R.pts[seqLen(names) + 1] = { 0, 0, 0, 0 }
    return R
end

---------------------------------------------------------------------
-- 8. THE HORSE: body, neck, tail and four legs of two pieces each. The legs reach their hooves with
--    two-bone reaching (hooves step on the floor). Gaits from studies of real horses:
--   walk    four even beats (hind, fore, other hind, other fore); each hoof down ~62% of the stride
--   trot    two beats: diagonal pairs land together; ~44% down; the body bounces twice a stride
--   canter  three beats then a moment in the air; the body rocks once a stride
--   gallop  four beats then a long moment in the air; ~26% down
---------------------------------------------------------------------
local GAITS = {
    walk   = { duty = 0.62, lift = { 7, 5 },   off = { hF = 0.00, fF = 0.25, hB = 0.50, fB = 0.75 }, bob = 0.8, bobN = 2, pitch = 0.8, nod = 3.5, nodN = 2 },
    trot   = { duty = 0.44, lift = { 12, 9 },  off = { hF = 0.00, fB = 0.00, hB = 0.50, fF = 0.50 }, bob = 1.8, bobN = 2, pitch = 1.0, nod = 1.5, nodN = 2 },
    canter = { duty = 0.38, lift = { 14, 11 }, off = { hF = 0.00, hB = 0.27, fF = 0.30, fB = 0.47 }, bob = 2.4, bobN = 1, pitch = 5.0, nod = 6.0, nodN = 1 },
    gallop = { duty = 0.26, lift = { 16, 13 }, off = { hF = 0.00, hB = 0.10, fF = 0.36, fB = 0.48 }, bob = 2.2, bobN = 1, pitch = 4.0, nod = 7.0, nodN = 1 },
}
-- how far a hoof reaches at a gait, and how the body bobs, pitches and nods at a point of the stride
local function gaitReach(GG, st) return min(GG.duty * st / 2 / PXM, 18) end
local function gaitBody(GG, ph)
    return GG.bob * -cos(ph * 2 * pi * GG.bobN), GG.pitch * sin(ph * 2 * pi + 0.9), -GG.nod * cos(ph * 2 * pi * GG.nodN + 0.6)
end
local GAIT_NUM = { walk = 1, trot = 2, canter = 3, gallop = 4 }
local LEGS = {
    { k = "fF", up = "fupF", low = "flowF", sup = "sfupF", slow = "sflowF", ub = "fup", lb = "flow", at = "FRONT_AT", side = 1,  far = false, fore = true },
    { k = "hF", up = "hupF", low = "hlowF", sup = "shupF", slow = "shlowF", ub = "hup", lb = "hlow", at = "HIND_AT",  side = -1, far = false, fore = false },
    { k = "fB", up = "fupB", low = "flowB", ub = "fup", lb = "flow", at = "FRONT_AT", side = 1,  far = true,  fore = true },
    { k = "hB", up = "hupB", low = "hlowB", ub = "hup", lb = "hlow", at = "HIND_AT",  side = -1, far = true,  fore = false },
}
-- where each hoof stands, from under its joint, when it stands still (pixels)
local STAND = { fore = BN.flow.b[1] - BN.flow.a[1] + (BN.fup.b[1] - BN.fup.a[1]), hind = BN.hlow.b[1] - BN.hlow.a[1] + (BN.hup.b[1] - BN.hup.a[1]) }
-- one hoof in one gait at stride phase p: x from its standing spot, height, on the ground?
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
local SHOWN = {}                     -- kind -> carrier
K.SHOWN = SHOWN
-- the pictures are put on a few at a time, so the first drawing never asks the game for everything at once
function K.bindSprites()
    if S.skinBound then return end
    local n = seqLen(CONFIG.PIECES)
    local i = S.bindI or 1
    for _ = 1, 6 do
        if i > n then break end
        local k = CONFIG.PIECES[i].kind
        if not SHOWN[k] then
            local c = take(k)
            if c then SHOWN[k] = c else S.bindMiss = (S.bindMiss or 0) + 1 end
        end
        i = i + 1
    end
    S.bindI = i
    -- (new pictures still need their shade)
    if S.H then S.H.tintKey = -1 end
    if S.R then S.R.tintKey = nil end
    if i > n then
        S.skinBound = true
        log("[Horsemen] drawn from " .. (n - (S.bindMiss or 0)) .. "/" .. n .. " pictures")
    end
    if S.H then return end
    S.H = { phase = 0, gait = "walk", mk = 0, feet = {}, lastPlant = {}, neck = 0, rest = 0, deadK = 0, idleT = 0,
            lowAt = {}, npos = { 0, 0 }, tail = newRope({ "tail" }, CONFIG.TAIL_STIFF, CONFIG.TAIL_DRAG),
            cape = newRope({ "cape1", "cape2", "cape3" }, CONFIG.CAPE_STIFF, CONFIG.CAPE_DRAG),
            seat = { y = 0, v = 0 }, ank = { x = 0, y = 0, vx = 0, vy = 0 }, lbob = 0, lbv = 0, tintKey = -1 }
end
-- the horse's pose this tick: gait, body, legs, neck and tail (worked out, then drawn)
function K.horseStep()
    local H = S.H
    local Wk = S.walker
    local dt = S.dt
    local v = Wk and Wk.vx or 0
    local sp = abs(v)
    local act = S.act
    -- the gait for this speed, blended from the last one
    local g = "walk"
    if sp >= CONFIG.GALLOP_FROM then g = "gallop" elseif sp >= CONFIG.CANTER_FROM then g = "canter" elseif sp >= CONFIG.TROT_FROM then g = "trot" end
    if g ~= H.gait then H.prevGait, H.gait, H.blendT = H.gait, g, S.t end
    local G = GAITS[g]
    local stride = CONFIG.STRIDE[GAIT_NUM[g]]
    local bw, PG, pstride = 1, nil, nil
    if H.prevGait and H.blendT then
        bw = easeIO((S.t - H.blendT) / max(0.05, CONFIG.GAIT_BLEND))
        if bw >= 1 then H.prevGait = nil else PG = GAITS[H.prevGait]; pstride = CONFIG.STRIDE[GAIT_NUM[H.prevGait]] end
    end
    local rstride = PG and lerp(pstride, stride, bw) or stride
    local dir = (v * S.face >= 0) and 1 or -1
    H.phase = frac(H.phase + dir * sp * dt / rstride)
    local mk = clamp((sp - 0.08) / 0.5, 0, 1)
    H.mk = H.mk + (mk - H.mk) * perTick(0.25, dt)
    local moving = H.mk > 0.02
    H.gaitN = (PG and lerp(GAIT_NUM[H.prevGait], GAIT_NUM[g], bw) or GAIT_NUM[g]) * (moving and 1 or 0)
    local reach, preach = gaitReach(G, stride), PG and gaitReach(PG, pstride)
    local ph = H.phase
    local b1, p1, n1 = gaitBody(G, ph)
    if PG then local b0, p0, n0 = gaitBody(PG, ph); b1, p1, n1 = lerp(b0, b1, bw), lerp(p0, p1, bw), lerp(n0, n1, bw) end
    local tBob, tPitch, tNod = b1 * H.mk, p1 * H.mk, n1 * H.mk
    if not moving then tBob = 0.35 * sin(S.t * 1.7) end                 -- breathing
    -- hurt: a short jolt
    local fl = clamp(1 - (S.t - (S.hurtT or -9)) / 0.35, 0, 1)
    if fl > 0 then tBob = tBob - 2 * fl; tPitch = tPitch + 3 * fl * sin(S.t * 40) end
    -- a blow of the sword: the horse is pushed down under it, and comes up again
    local th, dip = (S.t - S.thumpT) / 0.36, 0
    if th < 1 then dip = S.thumpK * ((th < 0.22) and th / 0.22 or ((1 - th) / 0.78) ^ 2); tBob = tBob - 3.5 * dip end
    -- falling, lying on the ground, rising again: the pose comes from section 14 (deadK: 0 = he rides, 1 = he lies there)
    local FP = S.fp
    local air = S.air and not FP
    H.deadK = FP and FP.k or 0
    local pivot = PIV_BODY
    if air then tPitch = clamp((Wk and Wk.vy or 0) * 2.4, -14, 18) end
    local kickK, rearK, chargeK = 0, 0, 0
    if act and act.horse == "kick" then
        kickK = act.kickK or 0
        tPitch = -18 * kickK
        pivot = PIV_FRONT
    elseif act and act.horse == "rear" then
        rearK = act.rearK or 0
        tPitch = act.rearAngle * rearK
        pivot = PIV_HIND
    elseif act and act.horse == "charge" then
        chargeK = act.chargeK or 0
        tPitch = tPitch - 4 * chargeK
    elseif S.t - S.sun.dashT < 0.45 then                    -- (coming out of an instant charge)
        chargeK = 1 - easeIO((S.t - S.sun.dashT) / 0.45)
        tPitch = tPitch - 5 * chargeK
    end
    H.kickK, H.rearK, H.chargeK = kickK, rearK, chargeK
    tPitch = tPitch - CONFIG.SWING_DIP * dip
    if FP then tBob, tPitch = FP.bob, FP.pitch end
    local k = perTick(0.30, dt)
    local lb = HS.bob
    HS.bob = HS.bob + (tBob - HS.bob) * ((FP or th < 1) and perTick(0.5, dt) or k)
    HS.pitch = HS.pitch + (tPitch - HS.pitch) * ((act or air or FP) and perTick(0.5, dt) or k)
    HS.piv = pivot
    HS.c, HS.s = cos(HS.pitch * D2R), sin(HS.pitch * D2R)
    -- the saddle's up-down speed and its change (px/s, px/s/s): the rider and the loose things feel it
    local bv = (HS.bob - lb) / max(dt, 0.01)
    H.bobAcc = clamp((bv - H.lbv) / max(dt, 0.01), -3000, 3000)
    H.lbv = bv
    -- resting a hind leg after standing a while
    local idle = S.idle
    local rest = (not moving and not act and not S.air and not FP and S.t - H.idleT > 4) and 1 or 0
    if idle and idle.kind == "shift" then rest = 1 end
    H.rest = H.rest + (rest - H.rest) * perTick(0.08, dt)
    -- the hooves
    for i = 1, 4 do
        local L = LEGS[i]
        local at = CONFIG[L.at]
        local shift = L.far and CONFIG.FAR_SHIFT or 0
        local jx, jy = at[1] + shift, at[2]
        local sx = jx + (L.fore and STAND.fore or STAND.hind)
        local fx, fy, down = sx, 0, true
        if air then
            if L.fore then fx, fy = jx + 12, jy - 26 else fx, fy = jx - 20, jy - 34 end
        else
            local hx, hy, d = hoof(G, L, ph, reach)
            if PG then
                local ox, oy, od = hoof(PG, L, ph, preach)
                hx, hy = lerp(ox, hx, bw), lerp(oy, hy, bw)
                d = (bw < 0.5) and od or d
            end
            fx, fy = sx + hx * H.mk, hy * H.mk
            down = d or not moving
            if not L.fore and not L.far and H.rest > 0.01 then fx, fy = fx + 3 * H.rest, fy + 3 * H.rest end
            -- pawing the ground (idle): the near front hoof lifts and scrapes back three times
            if idle and idle.kind == "paw" and L.k == "fF" then
                local q = (S.t - idle.t0) / idle.dur
                local s = sin(q * pi * 6)
                if q < 1 then fx, fy, down = fx + 6 - 9 * (q * 6 % 1), max(0, 9 * s), s < 0.05 end
            end
            local was = H.lastPlant[L.k]
            H.lastPlant[L.k] = down
            if moving and down and was == false and not FP then pcall(K.hoofDown, L, i) end
        end
        if FP then
            fx = jx + (L.fore and FP.fx or FP.hx) + (L.far and 5 or 0)
            fy = (L.fore and FP.fy or FP.hy) + (L.far and 1.5 or 0)
            down = false
        end
        -- kicking: the hind legs shoot out behind; rearing: the front legs paw the air; charging: reach out
        if kickK > 0 and not L.fore then fx, fy = lerp(fx, jx - 40, kickK), lerp(fy, jy - 6, kickK) end
        if rearK > 0 and L.fore then
            local paw = sin((S.t - (act and act.t0 or 0)) * 12 + (L.far and 1.6 or 0))
            fx = lerp(fx, jx + 16 + 7 * paw, rearK)
            fy = lerp(fy, jy - 24 + 6 * paw, rearK)
        end
        -- hooves on the floor stay on the floor whatever the body does: back into the body's own frame
        local bodyLeg = air or (kickK > 0.05 and not L.fore) or (rearK > 0.05 and L.fore)
        if not bodyLeg then fx, fy = rotAbout(fx, fy - HS.bob, pivot[1], pivot[2], -HS.pitch) end
        local F = H.feet[L.k]
        if not F then F = { fx, fy }; H.feet[L.k] = F end
        local s = (down and not bodyLeg) and 1 or perTick(0.55, dt)
        F[1], F[2] = F[1] + (fx - F[1]) * s, F[2] + (fy - F[2]) * s
    end
    -- the neck: nods with the gait, low when galloping or charging, up when rearing or screaming,
    -- looks about when it stands
    local tNeck = tNod
    if moving then
        H.idleT = S.t
        if g == "gallop" then tNeck = tNeck - 5 * bw end
    else
        tNeck = 1.5 * sin(S.t * 0.7) + 1.0 * sin(S.t * 1.7)
    end
    if idle and idle.kind == "look" then tNeck = tNeck + 10 * sin(min(1, (S.t - idle.t0) / idle.dur) * pi) end
    if idle and idle.kind == "snort" then
        local q = (S.t - idle.t0) / idle.dur
        tNeck = tNeck + 14 * sin(min(1, q * 2) * pi) - 6 * sin(clamp(q * 2 - 1, 0, 1) * pi)
    end
    if rearK > 0 then tNeck = lerp(tNeck, 16 + 5 * sin(S.t * 30), rearK) end
    if kickK > 0 then tNeck = lerp(tNeck, -12, kickK) end
    if chargeK > 0 then tNeck = lerp(tNeck, -24, chargeK) end
    tNeck = tNeck + (S.neckAdd or 0) - 7 * dip
    if FP then tNeck = FP.neck end
    H.neck = H.neck + (tNeck - H.neck) * perTick((FP or dip > 0) and 0.4 or 0.2, dt)
end
-- a hoof just came down: a hoofbeat, and (if it bleeds) a red print
function K.hoofDown(L, i)
    if not L.far then playCues((S.sun.k > 0.5) and CONFIG.CUE_HOOF_SUN or (i % 2 == 0) and CONFIG.CUE_HOOF2 or CONFIG.CUE_HOOF) end
    local F = S.H.feet[L.k]
    if F and K.printAt and S.sun.k < 0.5 then local x, y = HW(F[1], 0); K.printAt(x, S.A.y, L.far) end
end
-- a piece of the burning horse, on the joint its dark twin hangs from
local function putSun(kind, lx, ly, rot)
    local at = CONFIG.SUN_AT[kind]
    put(SHOWN[kind], kind, at[1], at[2], lx, ly, rot)
end
-- TWO HORSES IN ONE: the dark one, and the burning one of the sun form (your picture, cut at the same joints).
-- Only one of them is drawn; both only for a moment, until the hot one covers the dark one. The far legs are the
-- same pictures in both: tinted dark, or glowing.
function K.drawHorse()
    local H = S.H
    local dt = S.dt
    local G = S.G
    local N = S.sun
    local dark, sun = N.k < 0.4, N.a > 0.02
    -- legs
    for i = 1, 4 do
        local L = LEGS[i]
        local at = CONFIG[L.at]
        local shift = L.far and CONFIG.FAR_SHIFT or 0
        local jx, jy = at[1] + shift, at[2]
        local F = H.feet[L.k]
        if F then
            local L1, L2 = BN[L.ub].len, BN[L.lb].len
            local kx, ky, tx, ty = solve2(F[1] - jx, F[2] - jy, L1, L2, L.side)
            local kxw, kyw = jx + kx, jy + ky
            local a1, a2 = boneAngle(jx, jy, kxw, kyw), boneAngle(kxw, kyw, jx + tx, jy + ty)
            if dark or L.far then
                putBone(SHOWN[L.up], L.up, L.ub, jx, jy, a1)
                putBone(SHOWN[L.low], L.low, L.lb, kxw, kyw, a2)
            end
            local Lw = H.lowAt[i]                                       -- (its lower leg: the coat of fire is hung on it)
            if not Lw then Lw = { 0, 0, 0 }; H.lowAt[i] = Lw end
            Lw[1], Lw[2], Lw[3] = kxw, kyw, a2 - BN[L.lb].rest
            if sun and not L.far then
                putSun(L.sup, jx, jy, a1 - BN[L.ub].rest)
                putSun(L.slow, kxw, kyw, a2 - BN[L.lb].rest)
            end
            local hx, hy = HW(jx + tx, jy + ty)
            G.hooves[i] = G.hooves[i] or {}
            G.hooves[i][1], G.hooves[i][2] = hx, hy
        end
    end
    -- body and neck
    local bp = CONFIG.BODY_POS
    local np = H.npos
    np[1], np[2] = CONFIG.NECK_POS[1] - 8 * H.deadK, CONFIG.NECK_POS[2] + 1.5 * H.deadK   -- (no notch at the withers when it lies)
    if dark then
        put(SHOWN.hbody, "hbody", CONFIG.BODY_AT[1], CONFIG.BODY_AT[2], bp[1], bp[2], 0)
        put(SHOWN.hneck, "hneck", CONFIG.NECK_PIVOT[1], CONFIG.NECK_PIVOT[2], np[1], np[2], H.neck)
    end
    if sun then
        putSun("sbody", bp[1], bp[2], 0)
        putSun("sneck", np[1], np[2], H.neck)
    end
    local mx, my = rotAbout(CONFIG.MUZZLE[1], CONFIG.MUZZLE[2], np[1], np[2], H.neck)
    G.muzzle[1], G.muzzle[2] = HW(mx, my)
    -- the tail: hangs from the rump, streams back when it runs, swishes now and then
    local tp = CONFIG.TAIL_POS
    local ax, ay = HW(tp[1], tp[2])
    G.rump[1], G.rump[2] = ax, ay
    local T = H.tail
    local sw = 0
    if S.t >= (H.swishT or 0) then H.swishT = S.t + rand(3, 7); H.swishK = (math.random() < 0.5) and -1 or 1; H.swish0 = S.t end
    local sq = (S.t - (H.swish0 or -9)) / 0.6
    if sq < 1 then sw = (H.swishK or 1) * CONFIG.TAIL_SWISH * sin(sq * pi) end
    K.ropeStep(T, ax, ay, dt, sw)
    local ta = K.ropeAngle(T, 1)
    H.tailA = ta - BN.tail.rest
    if dark then putW(SHOWN.tail, "tail", CONFIG.TAIL_PIVOT[1], CONFIG.TAIL_PIVOT[2], ax, ay, ta - BN.tail.rest) end
    if sun then putW(SHOWN.stail, "stail", CONFIG.SUN_AT.stail[1], CONFIG.SUN_AT.stail[2], ax, ay, ta - BN.tail.rest) end
    -- the colliders' places
    G.seg.hbody[1], G.seg.hbody[2] = HW(-34, 62); G.seg.hbody[3], G.seg.hbody[4] = HW(36, 64)
    local n1x, n1y = rotAbout(40, 70, np[1], np[2], H.neck)
    local n2x, n2y = rotAbout(66, 86, np[1], np[2], H.neck)
    G.seg.hneck[1], G.seg.hneck[2] = HW(n1x, n1y); G.seg.hneck[3], G.seg.hneck[4] = HW(n2x, n2y)
    -- tint: far legs darker (or glowing, as it burns); dimmer when down. Red when hurt: the far legs and the burning
    -- horse are tinted (their pictures are bright), the dark horse gets red pictures over it (redStep)
    local red, HR = S.redK or 0, CONFIG.HURT_RED
    local dim = 1 - 0.25 * H.deadK
    if dark ~= H.wasDark then H.wasDark = dark; H.tintKey = -1 end          -- (hidden pictures forget their colour)
    local key = floor(dim * 40) + floor(N.k * 8) * 1000
    local fresh = key ~= H.tintKey
    if fresh then H.tintKey, H.farT = key, S.t end
    local redder = red > 0 or H.wasRed
    local clear = red <= 0 and H.wasRed                                     -- (back to exactly its own colour)
    H.wasRed = red > 0
    if fresh and dark then
        for _, kname in ipairs(K.HORSE_NEAR) do
            local c = SHOWN[kname]
            if c then sprColor(c, dim, dim, dim, 1) end
        end
    end
    -- (the far legs' pictures are bright ones: their dark tint is sent again right after any change, and now and
    -- then, so they never stay bright)
    if fresh or redder or S.t - H.farT < 0.2 or S.frame % 30 == 0 then
        local shade, F, k = dim * CONFIG.FAR_SHADE / CONFIG.FAR_BRIGHT, CONFIG.SUN_FAR, N.k
        local rk = red * 0.9
        for _, kname in ipairs(K.HORSE_FAR) do
            local c = SHOWN[kname]
            if c then
                if fresh or clear then c.cr = nil end
                sprColor(c, lerp(lerp(shade, F[1] * dim, k), HR[1] * 0.62, rk), lerp(lerp(shade, F[2] * dim, k), HR[2] * 0.62, rk),
                         lerp(lerp(shade, F[3] * dim, k), HR[3] * 0.62, rk), 1)
            end
        end
    end
    -- the burning horse: it heats up like iron (red, orange, then the picture's own colours), and cools down the same
    -- way. While it burns a faint darker wave runs through it, from its head to its tail; in the last moments of the
    -- form it glows lower and lower
    if sun then
        local all = fresh or N.k < 1 or redder
        local hg, hb = lerp(0.14, 1, N.k ^ 1.3), N.k ^ 2.4
        local low = N.on and clamp((S.t - N.t1) / CONFIG.SUN_LOW + 1, 0, 1) * (0.5 + 0.5 * sin(S.t * 11)) or 0
        local HF = CONFIG.HURT_RED_FIRE
        N.low = low
        for i = 1, 7 do
            local c = SHOWN[K.SUN_PARTS[i]]
            if c and (all or (S.frame + i) % 4 == 0) then
                local w = max(0, sin(S.t * 7 - i * 0.9)) ^ 3
                sprColor(c, lerp(dim, HF[1], red), lerp(dim * hg * (1 - 0.08 * w) * (1 - 0.30 * low), HF[2], red),
                         lerp(dim * hb * (1 - 0.18 * w) * (1 - 0.55 * low), HF[3], red), N.a)
            end
        end
    end
    for _, kname in ipairs(K.HORSE_FAR) do if SHOWN[kname] then sprShow(SHOWN[kname]) end end
    for _, kname in ipairs(K.HORSE_NEAR) do
        local c = SHOWN[kname]
        if c then if dark then sprShow(c) else sprHide(c) end end
    end
    for _, kname in ipairs(K.SUN_PARTS) do
        local c = SHOWN[kname]
        if c then if sun then sprShow(c) else sprHide(c) end end
    end
end

---------------------------------------------------------------------
-- 9. THE RIDER: seated on the horse's back, bouncing with it; the upper body leans about the seat; the
--    arms reach (two-bone) for the reins, the sword or whatever an action wants; the legs hang down the
--    horse's side with springy feet; the cape is a rope; the flame head flickers and streams back.
---------------------------------------------------------------------
local HIP = CONFIG.HIP
local ANKLE_REST = { HIP[1] + (BN.thigh.b[1] - BN.thigh.a[1]) + (BN.shin.b[1] - BN.shin.a[1]),
                     HIP[2] - (BN.thigh.b[2] - BN.thigh.a[2]) - (BN.shin.b[2] - BN.shin.a[2]) }
local WRIST_REST = { CONFIG.SHOULDER[1] + (BN.uarm.b[1] - BN.uarm.a[1]) + (BN.fore.b[1] - BN.fore.a[1]),
                     CONFIG.SHOULDER[2] - (BN.uarm.b[2] - BN.uarm.a[2]) - (BN.fore.b[2] - BN.fore.a[2]) }
K.WRIST_REST = WRIST_REST
-- an upper-body point (rest picture pixels) where it is now: leaned about the seat, bounced
local function up(x, y)
    local R = S.R
    local nx, ny = rotAbout(x, y, HIP[1], HIP[2], R.U)
    return nx + (R.ox or 0), ny + R.seatY + (R.oy or 0)
end
K.up = up
function K.riderStep()
    local H, dt = S.H, S.dt
    S.R = S.R or { U = 0, seatY = 0 }
    local R = S.R
    -- the lean: forward with the gait (and whatever an action adds); slumped when down
    local gl = 0
    if H.gaitN and H.gaitN > 0 then
        local gi = clamp(H.gaitN, 1, 4)
        local i0 = floor(gi)
        local i1 = min(4, i0 + 1)
        gl = lerp(CONFIG.LEAN_GAIT[i0], CONFIG.LEAN_GAIT[i1], gi - i0) * H.mk
    end
    local tl = gl + (S.leanAdd or 0) + 0.8 * sin(S.t * 1.9)
    tl = tl - 10 * clamp(1 - (S.t - S.hurtT) / 0.3, 0, 1)               -- (a hit throws him back)
    local FP = S.fp
    if FP then tl = FP.lean end
    R.ox, R.oy = FP and FP.rx or 0, FP and FP.ry or 0                   -- (where he slides off the horse to)
    S.lean = S.lean + (tl - S.lean) * perTick(FP and 0.4 or S.quick and 0.55 or 0.2, dt)
    R.U = -S.lean
    -- bouncing in the saddle: a spring the horse's up-and-down shakes (landing from a jump: a big bump)
    local st = H.seat
    local land = 0
    local Wk = S.walker
    if Wk and Wk.lvy < -3 and abs(Wk.vy) < 1 then land = Wk.lvy * 60 end
    local acc = -CONFIG.SEAT_STIFF * st.y - CONFIG.SEAT_DAMP * st.v - CONFIG.SEAT_BOUNCE * H.bobAcc + land
    st.v = clamp(st.v + acc * dt, -200, 200)
    st.y = clamp(st.y + st.v * dt, -6, 6)
    R.seatY = st.y + ((H.gaitN or 0) >= 3.5 and 1.5 * H.mk or 0)
    -- the dangling feet: a spring on the ankle that the bumps and the speeding up throw about
    local A = H.ank
    local ay = -CONFIG.FEET_STIFF * A.y - CONFIG.FEET_DAMP * A.vy - CONFIG.FEET_BOUNCE * H.bobAcc + land * 0.6
    local ax = -CONFIG.FEET_STIFF * A.x - CONFIG.FEET_DAMP * A.vx - (S.accX or 0) / PXM * 0.05
    A.vy, A.vx = clamp(A.vy + ay * dt, -150, 150), clamp(A.vx + ax * dt, -150, 150)
    A.y, A.x = clamp(A.y + A.vy * dt, -7, 7), clamp(A.x + A.vx * dt, -7, 7)
end
-- the names of the pieces on each side (made once: gluing them together each tick would be garbage)
local SIDE = { F = { uarm = "uarmF", fore = "foreF", foreBone = "fore", hand = "handF" },
               B = { uarm = "uarmB", fore = "foreB", foreBone = "fararm" } }
local CAPES = { "cape1", "cape2", "cape3" }
-- one arm: shoulder (sx, sy) to the wrist target (tx, ty); returns the elbow, the wrist and the forearm angle
local function arm(cu, cf, ch, sx, sy, tx, ty, sfx, flick)
    local ex, ey, wx, wy = solve2(tx - sx, ty - sy, BN.uarm.len, BN.fore.len, -1)
    ex, ey, wx, wy = sx + ex, sy + ey, sx + wx, sy + wy
    local a1, a2 = boneAngle(sx, sy, ex, ey), boneAngle(ex, ey, wx, wy)
    putBone(cu, SIDE[sfx].uarm, "uarm", sx, sy, a1)
    putBone(cf, SIDE[sfx].fore, SIDE[sfx].foreBone, ex, ey, a2)
    local hk = 1 + (flick or 0)
    if ch then put(ch, SIDE[sfx].hand, BN.hand.a[1], BN.hand.a[2], wx, wy, a2 - BN.fore.rest, hk, hk) end
    return ex, ey, wx, wy, a2, hk
end
-- one leg: hip to the ankle target, the foot hanging from the ankle
-- (the far leg: its thigh is always hidden behind the horse, its shin and foot are one picture)
local function legDraw(far, hx, hy, tx, ty, footRot)
    local kx, ky, ax, ay = solve2(tx - hx, ty - hy, BN.thigh.len, BN.shin.len, 1)
    kx, ky, ax, ay = hx + kx, hy + ky, hx + ax, hy + ay
    local sa = boneAngle(kx, ky, ax, ay)
    if far then putBone(SHOWN.legB, "legB", "farleg", kx, ky, sa); return ax, ay end
    putBone(SHOWN.thighF, "thighF", "thigh", hx, hy, boneAngle(hx, hy, kx, ky))
    putBone(SHOWN.shinF, "shinF", "shin", kx, ky, sa)
    putBone(SHOWN.footF, "footF", "foot", ax, ay, sa - (BN.shin.rest - BN.foot.rest) + footRot)
    return ax, ay
end
function K.drawRider()
    local H, R, G = S.H, S.R, S.G
    local U = R.U
    local hx, hy = HIP[1] + (R.ox or 0), HIP[2] + R.seatY + (R.oy or 0)
    -- the legs: the far one first (behind the horse), then the near one
    local A = H.ank
    local gal = clamp(((H.gaitN or 0) - 2) / 2, 0, 1) * H.mk
    local tx, ty = ANKLE_REST[1] - 3 * gal + A.x, ANKLE_REST[2] + 2 * gal + A.y
    local fr = -A.y * 2.5 + 6 * gal
    if S.fp then
        -- fallen: his legs lie stretched out on the ground behind him
        local k = H.deadK
        tx = lerp(tx + R.ox, hx - 50, k)
        ty = max(lerp(ty + R.oy, hy - 9, k), K.floorAt(tx, lerp(17, 6, k)))        -- (his boots stay on the floor)
        fr = lerp(fr, -52, k)
    end
    local fl = CONFIG.FAR_LEG_SHIFT
    legDraw(true, hx + fl[1], hy + fl[2], tx + fl[1] + 1, ty + fl[2])
    legDraw(false, hx, hy, tx, ty, fr)
    -- the upper body
    local tp = CONFIG.TRUNK_POS
    local x, y = up(tp[1], tp[2]); put(SHOWN.trunk, "trunk", PIECE.trunk.w / 2, PIECE.trunk.h / 2, x, y, U)
    -- the cape: a rope from the hood, hanging and streaming
    local cx0, cy0 = up(CONFIG.CAPE_TOP[1], CONFIG.CAPE_TOP[2])
    local CX, CY = HW(cx0, cy0)
    local sp = S.walker and abs(S.walker.vx) or 0
    K.ropeStep(H.cape, CX, CY, S.dt, 1.5 + CONFIG.CAPE_FLUTTER * clamp(sp / CONFIG.GALLOP_SPEED, 0, 1))
    local P = H.cape.pts
    for i = 1, 3 do
        local nm = CAPES[i]
        putW(SHOWN[nm], nm, BN[nm].a[1], BN[nm].a[2], P[i][1], P[i][2], K.ropeAngle(H.cape, i) - BN[nm].rest)
    end
    -- the arms: far one (behind), near one; where the hands go comes from the pose (reins or an action)
    local sx, sy = up(CONFIG.SHOULDER[1], CONFIG.SHOULDER[2])
    local RF, RB = S.reach.F, S.reach.B
    local nod = H.neck * 0.35
    local rx, ry = WRIST_REST[1] + 4 * gal, WRIST_REST[2] - 3 * gal + nod * 0.4
    local wfx, wfy = rx, ry
    if RF then wfx, wfy = RF.x, RF.y end
    local wbx, wby = rx + 3, ry + 1
    if RB then wbx, wby = RB.x, RB.y end
    local flick = 0.06 * sin(S.t * 17) + 0.04 * sin(S.t * 31)
    local fa = CONFIG.FAR_ARM_SHIFT
    local _, _, bwx, bwy = arm(SHOWN.uarmB, SHOWN.foreB, nil, sx + fa[1], sy + fa[2], wbx, wby, "B", flick)
    G.handB[1], G.handB[2] = HW(bwx, bwy)
    local _, _, wx, wy, fang, hk = arm(SHOWN.uarmF, SHOWN.foreF, SHOWN.handF, sx, sy, wfx, wfy, "F", flick)
    G.wrist[1], G.wrist[2] = HW(wx, wy)
    G.hand[1], G.hand[2] = HW(K.fistAt(wx, wy, fang, hk))
    G.seg.rider[1], G.seg.rider[2] = HW(hx, hy + 4); G.seg.rider[3], G.seg.rider[4] = HW(sx, sy)
    -- the sword: in its scabbard at the hip, or in his hand
    K.drawSword(wx, wy, fang, U, hk)
    -- the flame head: flickers, flares, stretches back with speed
    local nx, ny = up(CONFIG.NECK_TOP[1], CONFIG.NECK_TOP[2])
    local w = clamp(sp / 7, 0, 1)
    local flare = S.flareK or 0
    local fk = 1 + 0.07 * sin(S.t * 13.1) + 0.05 * sin(S.t * 29.3) + 0.35 * flare
    local dead = 1 - 0.6 * H.deadK
    local hs = CONFIG.HEAD_SCALE
    local HA, HT = CONFIG.HEAD_AT, CONFIG.HEAD_FLAMES
    local hr = U * 0.4 - 10 * w + 3 * sin(S.t * 7.7)
    local hkx, hky = (fk + CONFIG.FLAME_STRETCH * w) * dead * hs, (1 + 0.06 * sin(S.t * 11.3) + 0.25 * flare) * dead * hs
    put(SHOWN.head, "head", HA[1], HA[2], nx, ny, hr, hkx, hky)
    G.head[1], G.head[2] = HW(nx, ny + CONFIG.HEAD_FIRE)
    -- where its little flames come out (from the back of its crown to the end of its tail, wherever that streams just now),
    -- and the middle of its glow
    local HG, hc, hn = CONFIG.HEAD_GLOW_AT, cos(hr * D2R), sin(hr * D2R)
    local q1, q2 = (HT[1][1] - HA[1]) * hkx, (HA[2] - HT[1][2]) * hky
    G.flameTop[1], G.flameTop[2] = HW(nx + q1 * hc - q2 * hn, ny + q1 * hn + q2 * hc)
    q1, q2 = (HT[2][1] - HA[1]) * hkx, (HA[2] - HT[2][2]) * hky
    G.flameEnd[1], G.flameEnd[2] = HW(nx + q1 * hc - q2 * hn, ny + q1 * hn + q2 * hc)
    q1, q2 = (HG[1] - HA[1]) * hkx, (HA[2] - HG[2]) * hky
    G.flameMid[1], G.flameMid[2] = HW(nx + q1 * hc - q2 * hn, ny + q1 * hn + q2 * hc)
    -- tints: far limbs darker; red when hurt (his body, his near arm and leg get red pictures over them instead: they are
    -- too dark to turn red by a tint; the sword keeps its colours)
    local rq = floor((S.redK or 0) * 5 + 0.5) / 5
    local key = rq * 5 + 20 * floor(H.deadK * 4)
    if key ~= R.tintKey then
        R.tintKey = key
        local dim, HR = 1 - 0.3 * H.deadK, CONFIG.HURT_RED
        for _, kname in ipairs(K.RIDER_PARTS) do
            local c = SHOWN[kname]
            if c then
                local d = K.RIDER_FIRE[kname] and 1 or dim * (K.RIDER_SHADE[kname] or 1)
                local q = K.RED_NOT[kname] and 0 or rq
                sprColor(c, lerp(d, HR[1], q), lerp(d, HR[2], q), lerp(d, HR[3], q), 1)
            end
        end
        R.dim = dim
    end
    for _, kname in ipairs(K.RIDER_SHOW) do
        if SHOWN[kname] then sprShow(SHOWN[kname]) end
    end
end
-- RED WHEN HE IS HURT. The dark horse, and the rider's body, near arm and near leg, are so dark that a tint cannot turn
-- them red: a bright red picture of each lies over it for that moment, exactly where it is, and fades away
local RED = {}
for i = 1, seqLen(CONFIG.RED_OVER) do RED[i] = { src = CONFIG.RED_OVER[i][1], k = CONFIG.RED_OVER[i][2] } end
K.RED_NOT = { sword = true, hilt = true }
for i = 1, seqLen(RED) do K.RED_NOT[RED[i].src] = true end
function K.redNow()
    local F = CONFIG.HURT_FLASH
    return clamp(1 - (S.t - S.hurtT - F[1]) / max(0.01, F[2]), 0, 1)
end
function K.redStep()
    local f = S.redK or 0
    if f <= 0.02 and not S.redOn then return end
    S.redOn = f > 0.02
    local fresh = 0                                                     -- (new ones come over two ticks: the big pieces first)
    for i = 1, seqLen(RED) do
        local d = RED[i]
        local c, o = SHOWN[d.src], d.c
        if S.redOn and c and c.vis == true and c.px and c.sx then
            if not o and fresh < 8 then fresh = fresh + 1; o = take(d.k); d.c = o end
            if o then
                sprScale(o, c.sx, c.sy)
                sprMove(o, c.px, c.py, c.pa)
                sprColor(o, 1, 1, 1, floor(f * 6 + 0.5) / 6)
                sprShow(o)
            end
        elseif o then give(o); d.c = nil end
    end
end
-- the scabbard hangs at his hip; the sword is in it (only the hilt shows) or in his hand
-- where the scabbard hangs: its mouth (scx, scy), its angle sa, the sword's stretch ky, how far above
-- the mouth the grip sits when the sword is in it (out), and the scabbard's stretch (sky) so the
-- whole blade fits inside it
function K.scabbardPose(U)
    local scx, scy = up(-5, 71)
    local sa = CONFIG.SCABBARD_ANGLE + (U or 0) * 0.3
    local ky = CONFIG.SWORD_LEN / (BN.sword.len * PXM)
    local guard = BN.sword.a[2] - CONFIG.SWORD_GUARD           -- grip to guard, in sword picture rows
    local blade = CONFIG.SWORD_GUARD - BN.sword.b[2]           -- guard to tip
    if S.fp then
        -- (its tip may not sink into the floor: the lower he is, the flatter it lies)
        local h = (scy - K.floorAt(scx, 4)) / (blade * ky + 3)
        local flat = -math.deg(math.acos(clamp(h, 0, 1)))
        if sa + HS.pitch > flat then sa = flat - HS.pitch end
    end
    return scx, scy, sa, ky, guard * ky, (blade * ky + 1.5) / BN.scabbard.len
end
-- the middle of the fist (the hand bone's far end), for a wrist at (wx, wy) on a forearm at angle fang,
-- with the hand's flicker scale hk: the sword's grip and the burning hand's fire are here
function K.fistAt(wx, wy, fang, hk)
    local hb = BN.hand
    local r = (fang - BN.fore.rest) * D2R
    local dx, dy = (hb.b[1] - hb.a[1]) * (hk or 1), (hb.a[2] - hb.b[2]) * (hk or 1)
    return wx + dx * cos(r) - dy * sin(r), wy + dx * sin(r) + dy * cos(r)
end
function K.drawSword(wx, wy, fang, U, hk)
    local G = S.G
    local scx, scy, sa, ky, out, sky = K.scabbardPose(U)
    putBone(SHOWN.scabbard, "scabbard", "scabbard", scx, scy, sa, CONFIG.SCABBARD_WIDTH, sky)
    local inHand = S.swordInHand
    local gx, gy, ang
    if inHand then
        -- the grip in his fist: the middle of the grip sits on the middle of the fist picture (the hand
        -- bone's end, turned and flickering with the hand), so the fist closes round it
        gx, gy = K.fistAt(wx, wy, fang, hk)
        -- the blade at the angle the pose wants, but only as far as a wrist bends: from a little below
        -- the line of the forearm to well up past square to it (never back along the arm)
        local d = ((S.swordAng or CONFIG.SWORD_READY_ANGLE) - fang + 180) % 360 - 180
        ang = fang + clamp(d, -55, 130)
    else
        -- in the scabbard: the grip just above its mouth, the blade pointing the way the scabbard does
        ang = sa
        local r = sa * D2R
        gx, gy = scx - sin(r) * out, scy + cos(r) * out
    end
    -- one picture at a time: the whole sword in his hand, only its handle above the scabbard. Both are
    -- scaled evenly, so from grip to tip the sword is SWORD_LEN long
    local on, off = SHOWN.hilt, SHOWN.sword
    if inHand then on, off = off, on end
    if off then sprHide(off) end
    local D = inHand and S.thrown
    if D then
        -- he has lost it: it flies, sticks in the ground, or comes back to his hand (section 14)
        local X, Y, a = D.x, D.y, D.a
        if D.back then
            local e = easeIO(D.back)
            local hX, hY = HW(gx, gy)
            X, Y = lerp(X, hX, e), lerp(Y, hY, e) + 0.8 * sin(pi * e)
            a = lerp(a, ang + HS.pitch + 360, e)
        end
        local r, L, f = a * D2R, BN.sword.len * ky * PXM, fsign()
        if on then
            putW(on, "sword", BN.sword.a[1], BN.sword.a[2], X, Y, a - BN.sword.rest, ky, ky)
            if on.vis ~= true then sprColor(on, 1, 1, 1, 1); sprShow(on) end
        end
        G.grip[1], G.grip[2] = X, Y
        G.tip[1], G.tip[2] = X + f * sin(r) * L, Y - cos(r) * L
        G.mid[1], G.mid[2] = (X + G.tip[1]) / 2, (Y + G.tip[2]) / 2
        G.swordB = a
        G.scab[1], G.scab[2] = HW(scx, scy)
        return
    end
    if on then
        putBone(on, inHand and "sword" or "hilt", "sword", gx, gy, ang, ky, ky)
        if on.vis ~= true then
            local d = S.R.dim or 1
            sprColor(on, d, d, d, 1)
            sprShow(on)
        end
    end
    local tx, ty = gx + sin(ang * D2R) * BN.sword.len * ky, gy - cos(ang * D2R) * BN.sword.len * ky
    G.grip[1], G.grip[2] = HW(gx, gy)
    G.tip[1], G.tip[2] = HW(tx, ty)
    G.mid[1], G.mid[2] = HW((gx + tx) / 2, (gy + ty) / 2)
    local wa = ang + HS.pitch                                   -- the same, as 0 = down, 90 = ahead, 180 = up, 230 = back over his head
    G.swordB = (wa < -90) and wa + 360 or wa
    G.scab[1], G.scab[2] = HW(scx, scy)
end
function K.drawBody()
    if not S.G then
        S.G = { hooves = {}, muzzle = { 0, 0 }, rump = { 0, 0 }, hand = { 0, 0 }, handB = { 0, 0 }, wrist = { 0, 0 }, head = { 0, 0 },
                flameTop = { 0, 0 }, flameEnd = { 0, 0 }, flameMid = { 0, 0 },          -- (of his head; grip, tip and mid are the SWORD's)
                grip = { 0, 0 }, tip = { 0, 0 }, mid = { 0, 0 }, scab = { 0, 0 },
                seg = { hbody = { 0, 0, 0, 0 }, hneck = { 0, 0, 0, 0 }, rider = { 0, 0, 0, 0 } } }
    end
    S.redK = K.redNow()
    K.horseStep()
    K.riderStep()
    K.drawHorse()
    K.drawRider()
    K.redStep()
end

---------------------------------------------------------------------
-- 10. WHERE HE CAN BE HIT: hidden solid blocks over the horse's body, its neck and the rider, placed on the drawing in
--     turns, one a tick. Each is watched by one of the game's own Damage Sensors, and its own health is read too.
---------------------------------------------------------------------
function K.hbInit()
    if S.hbReady then return end
    S.hbI = S.hbI or 0
    S.hbN = S.hbN or 0
    for _ = 1, 3 do
        S.hbI = S.hbI + 1
        local i = S.hbI
        if i > seqLen(CONFIG.HITBOX) then
            S.hbReady = true
            log("[Horsemen] colliders ready: " .. S.hbN .. "/" .. seqLen(CONFIG.HITBOX))
            return
        end
        local id = devId("hb" .. i)
        local e = id and ent(id)
        if e and isValid(e) then K.hbTake(i, e); S.hbN = S.hbN + 1 end
    end
end
function K.hbTake(i, e)
    local Hb = CONFIG.HITBOX[i]
    S.own[e._id] = true
    S.hbHad[i] = true
    ecall(e, "setVisible", 0); ecall(e, "setColor", 1, 1, 1, 0); ecall(e, "setDraggable", 0)
    ecall(e, "setGravityScale", 0); ecall(e, "freeze", 1); ecall(e, "setCollisionEnabled", 1)
    S.hb[i] = { e = e, k = Hb.k, w = Hb.w, len = nil, solid = true, x = nil, y = nil, a = nil, ownT = 0, hotT = -9, tapT = -9,
                -- what it has lost: the sensor's last totals (dm, hits), the last value of its own health; and in the hit
                -- going on now: by the sensor (sa), by its health (sb), and how much of that he has been hurt with (used)
                dm = nil, hits = nil, base = nil, last = nil, sa = 0, sb = 0, used = 0, wT = -9,
                -- a hit is often told twice, by the game and as a blow he felt himself (10c): when and how much each was last
                bT = -9, bD = 0, gT = -9, gD = 0 }
    -- (a new block in place of a broken one: its sensor is told to watch this one)
    if S.hbReady then mset(devId(K.SENSOR[i]), "entity", e._id) end
end
function K.hbStep()
    K.hbInit()
    if not (S.hbReady and S.G) then return end
    local hide = S.down
    for i = 1, seqLen(CONFIG.HITBOX) do
        local Hb = S.hb[i]
        if not Hb and S.hbHad[i] and S.frame % 30 == i then K.blockAsk("hb", i) end       -- (a lost one, until it is there again)
        if Hb and (S.frame % 3 == i - 1 or Hb.solid == hide) then
            local gone = false
            if S.t >= (Hb.okT or 0) then Hb.okT = S.t + 1; gone = not isValid(Hb.e) end
            if gone then
                S.hb[i] = nil
                K.blockAsk("hb", i)
                log("[Horsemen] collider " .. CONFIG.HITBOX[i].k .. " broke: making a new one")
            else
                local g = S.G.seg[Hb.k]
                local x1, y1, x2, y2 = g[1], g[2], g[3], g[4]
                local L = max(0.1, sqrt((x2 - x1) ^ 2 + (y2 - y1) ^ 2))
                if not Hb.len or abs(L - Hb.len) > 0.06 then
                    if K.sizeBlock(Hb.e, Hb.w, L) then Hb.len = L end
                end
                -- (it is placed every third tick, so a little ahead of the drawing when he rides)
                local cx, cy = (x1 + x2) / 2 + (S.walker and S.walker.vx or 0) * S.dt, (y1 + y2) / 2
                local a = boneAngle(x1, y1, x2, y2)
                if not Hb.x or abs(cx - Hb.x) + abs(cy - Hb.y) > CONFIG.HB_SEND_POS then
                    Hb.x, Hb.y = cx, cy; call(Hb.e, "setPosition", cx, cy)
                end
                if not Hb.a or abs(a - Hb.a) > CONFIG.HB_SEND_ANG then Hb.a = a; call(Hb.e, "setAngle", a) end
                local solid = not hide
                if solid ~= Hb.solid then Hb.solid = solid; call(Hb.e, "setCollisionEnabled", solid and 1 or 0) end
            end
        end
    end
end
---------------------------------------------------------------------
-- 10b. HOW HARD WAS HE HIT? The game tells it in two ways: the Damage Sensor on a block counts up (all the damage, and the
--      number of hits), and the block's own health goes down. Some weapons show in one, some in the other, many in both: so
--      a hit counts once, as the bigger of the two. What he does himself is no hit: his own sabers, what he runs into, his
--      own fire.
---------------------------------------------------------------------
do
    local DMG, HITS = {}, {}
    K.SENSOR = {}
    for i = 1, seqLen(CONFIG.HITBOX) do DMG[i], HITS[i], K.SENSOR[i] = "dmg" .. i, "hits" .. i, "cnt" .. i end
    local function pinRead(name) return inputs.num[name] end
    local function pin(name)
        BUD.n = BUD.n + 1
        local ok, v = pcall(pinRead, name)
        if ok and fin(v) then return v end
        return nil
    end
    -- the first look at a block: its health is filled up far beyond what any weapon takes, so it never breaks. (The game counts
    -- the health of some blocks from 0 to 1 and of others to 100 or more: "unit" makes both the same damage)
    local function firstLook(B, hp)
        local U = S.hpUnit
        if not U then
            local whole = (hp > 0) and hp or 100
            U = { unit = (whole < 20) and 100 / whole or 1, full = (whole < 20) and whole * 1000 or 100000 }
            S.hpUnit = U
            log(string.format("[Horsemen] his blocks have %.4g health each in this game: a hit of %.3g there costs him %.3g", hp, whole / 4, whole / 4 * U.unit))
        end
        BUD.n = BUD.n + 1
        ecall(B.e, "setHealth", U.full)
        local h2 = call(B.e, "getHealth")
        B.base = (fin(h2) and h2 > hp) and h2 or hp          -- (as far as the game lets it be filled up)
        B.last = fin(h2) and h2 or hp
    end
    -- how far (x, y) is from the surface of block i (less than 0: inside it)
    function K.gapTo(i, x, y)
        local Hb = CONFIG.HITBOX[i]
        local g = Hb and S.G and S.G.seg[Hb.k]
        if not g then return 99 end
        local ax, ay = g[3] - g[1], g[4] - g[2]
        local k = clamp(((x - g[1]) * ax + (y - g[2]) * ay) / max(0.01, ax * ax + ay * ay), 0, 1)
        return sqrt((x - g[1] - ax * k) ^ 2 + (y - g[2] - ay * k) ^ 2) - Hb.w / 2
    end
    -- is a living or a thing right next to block i?
    local function touched(i, B)
        if not B.x then return false end
        for _, R in pairs(S.life.roots) do
            if R.x and not R.gone and abs(R.x - B.x) < 2.5 and K.gapTo(i, R.x, clamp(B.y, R.y - 0.75, R.y + 0.55)) < 0.55 then return true end      -- (an arm's length)
        end
        for _, O in pairs(S.life.objs) do
            if O.x and not O.gone and K.gapTo(i, O.x, O.y) < min(O.r or 0.3, 1) + 0.15 then return true end
        end
        return false
    end
    -- ...and is it a saw, or something like it?
    local function toolAt(i)
        for _, O in pairs(S.life.objs) do
            if O.x and not O.gone and K.gapTo(i, O.x, O.y) < min(O.r or 0.3, 1) + 0.15 and containsAny(K.nameOf(O.core), CONFIG.BLUNT_TOOLS) then return true end
        end
        return false
    end
    -- what block i has been hurt with since the last look
    function K.readHit(i, B)
        local t = S.t
        local grow, taps, lost = 0, 0, 0
        local a, h = pin(DMG[i]), pin(HITS[i])
        if a then if B.dm and a > B.dm then grow = a - B.dm end; B.dm = a end
        if h then if B.hits and h > B.hits then taps = h - B.hits end; B.hits = h end
        local hp = call(B.e, "getHealth")
        if fin(hp) then
            if B.last == nil then firstLook(B, hp)
            elseif hp < B.last - 0.002 / S.hpUnit.unit then
                lost = (B.last - hp) * S.hpUnit.unit
                BUD.n = BUD.n + 1
                ecall(B.e, "setHealth", B.base)
                local h2 = call(B.e, "getHealth")            -- (what it really is now: the next look counts from there)
                B.last = fin(h2) and h2 or hp
            else B.last = hp end
        end
        if grow > 0 or lost > 0 or taps > 0 then B.wT = t
        elseif t - B.wT > 0.7 then B.sa, B.sb, B.used = 0, 0, 0; return 0 end
        B.sa, B.sb = B.sa + grow, B.sb + lost
        local dmg = max(B.sa, B.sb) - B.used
        if dmg <= 0 and taps <= 0 then return 0 end
        -- (a burn, not a hit? asked right now, so not even the first lick of a flame counts)
        if dmg <= CONFIG.FIRE_PROOF and t - B.hotT >= 1 and K.isHot(B.e) then B.hotT = t; K.onFire(B.e, "one of his blocks") end
        local fast = S.walker and abs(S.walker.vx) > 3.5
        local per = dmg / max(1, taps)                       -- (a body that rubs against him makes many small hits: each one counts)
        local least = fast and CONFIG.HIT_TOUCH or 0
        -- something slow next to him only leans on him: its little bumps are no hits. (But if something struck him just now, or
        -- came at him fast, or it is a saw, then every bit counts)
        local struck = t - S.blowT < 0.4 or t - S.fastT < 0.4
        if not struck and per < CONFIG.HIT_RUN and touched(i, B) and not toolAt(i) then least = fast and CONFIG.HIT_RUN or CONFIG.HIT_TOUCH end
        if t < S.hitFrom or t < B.ownT or t - S.ramT < 0.3 or per < least or (dmg <= CONFIG.FIRE_PROOF and t - B.hotT < 1) then
            B.used = max(B.sa, B.sb)                         -- (his own doing, or only a touch: not counted)
            return 0
        end
        if dmg >= CONFIG.HIT_IGNORE then
            B.used = B.used + dmg
            S.realHit = true
            return dmg
        end
        -- hits, but the game gives no damage for them: they count a little, until it has shown once that it does give damage
        -- (a blow he felt himself has already been counted: 10c)
        if taps > 0 and (not S.realHit or t - S.fastT < 0.4) and t - S.blowT > 0.5 and t - B.tapT > 0.4 then
            B.tapT = t
            B.used = B.used + CONFIG.HIT_LEAST
            return CONFIG.HIT_LEAST
        end
        return 0
    end
    -- one sensor a second: if somebody switched it off, it is switched on again
    function K.sensorCare()
        local n = seqLen(CONFIG.HITBOX)
        local id = devId(K.SENSOR[floor(S.frame / 30) % n + 1])
        if id and mechanic and mechanic.getActivation then
            BUD.n = BUD.n + 1
            local ok, v = pcall(mechanic.getActivation, id)
            if ok and (v == 0 or v == false) then mact(id, true) end
        end
    end
    -- one of his own sabers flies from (x, y) along (ux, uy), so far: the blocks it passes near do not count what it does
    function K.ownBlade(x, y, ux, uy, far, half)
        S.bladeT = S.t
        for i = 1, seqLen(CONFIG.HITBOX) do
            local B = S.hb[i]
            if B and B.x then
                local k = clamp((B.x - x) * ux + (B.y - y) * uy, 0, far)
                local dx, dy = B.x - x - ux * k, B.y - y - uy * k
                if sqrt(dx * dx + dy * dy) < half + (B.len or 1) * 0.5 then B.ownT = S.t + CONFIG.BLADE_LIFE + 0.2 end
            end
        end
    end
end
---------------------------------------------------------------------
-- 10c. BLUNT BLOWS: fists, kicks, bats, hammers, things that are thrown or fall on him, a car. The game wears a block down
--      when a bullet hits it, but gives little or nothing for something blunt. So he feels those himself, the way working
--      creature saves do: the game tells him what bumped into one of his blocks, and how fast that thing came AT him and how
--      heavy it is says how hard it was. (What hits him stops dead in that very moment, so whatever is near him is watched all
--      the time, and the speed it had just before is what counts.) Leaning on him, walking into him and being pushed along by
--      the horse are too slow to be a blow; and what he himself has just hit, thrown, hauled on his chain or holds in a trance
--      does not hurt him when it bumps into him.
---------------------------------------------------------------------
do
    local Q, nQ = {}, 0                                      -- what bumped into him since the last tick
    for i = 1, 8 do Q[i] = { id = 0, i = 1, vx = 0, vy = 0 } end
    local W, nW, AT = {}, 0, {}                              -- what is watched (id -> its record)
    local POOL, nPOOL = {}, 0                                -- (records that are free again: no new ones are made all the time)
    local pass, lastScan, nearI, farI = 0, nil, 0, 0
    local LAST, HARD, nLAST = {}, {}, 0                      -- when each body last struck him, and how hard
    local FELT = {}                                          -- the blocks that feel already
    local LIMBS = { "handf", "handb", "footf", "footb", "head" }
    -- called by the game itself: only noted here, judged in the next tick
    local function bump(other, i, real)
        if real then S.bumped = true end
        if nQ >= 8 then return end
        local id = idOf(other)
        if not id or id == 0 or S.own[id] then return end
        local vx, vy = getVel(toEntity(other))               -- (what it has left of its speed)
        if not real and vx == 0 and vy == 0 and not AT[id] then return end       -- (the ground under his walking block)
        nQ = nQ + 1
        local q = Q[nQ]
        q.id, q.i, q.vx, q.vy = id, i, vx, vy
    end
    local function feel(e, i, real)
        local id = e and e._id
        if not id or FELT[id] then return end
        FELT[id] = true
        BUD.n = BUD.n + 1
        local ok = pcall(function() e:subscribeCollisionEnter(function(other) pcall(bump, other, i, real) end) end)
        if not S.feelTold then
            S.feelTold = true
            log("[Horsemen] he feels what bumps into him: " .. (ok and "on" or "not in this version of the game (he watches it instead)"))
        end
    end
    local function watch(e, R, r, near)
        local id = e and e._id
        if not id then return end
        local w = AT[id]
        if not w then
            if nW >= 24 then return end
            if nPOOL > 0 then w = POOL[nPOOL]; POOL[nPOOL] = nil; nPOOL = nPOOL - 1 else w = {} end
            w.id, w.t, w.ap, w.apT, w.hot = id, -9, 0, -9, false
            nW = nW + 1; W[nW] = w; AT[id] = w
        end
        w.e, w.R, w.r, w.near, w.pass = e, R, r, near, pass
    end
    -- what is near enough to be watched: the trunk, hands, feet and head of livings; things; further off only whole bodies
    local function relist()
        pass = pass + 1
        local L, D = S.life, CONFIG.BLUNT_LOOK
        for rid, R in pairs(L.roots) do
            local d = R.d or 99
            if d < D[2] and not R.gone and not S.trance[rid] then
                watch(K.trunk(R), R, 0.16, d < D[1])
                if d < D[1] then
                    for j = 1, 5 do watch(K.partNamed(R, LIMBS[j]), R, 0.1, true) end
                end
            end
        end
        for _, O in pairs(L.objs) do
            local d = O.d or 99
            if d < D[2] and not O.gone then watch(O.core, O, min(O.r or 0.3, 0.35), d < D[1]) end
        end
        -- what has just come in and has not been looked at yet (a thing flying at him has no time for that)
        for j = 1, L.nFresh or 0 do
            local rid = L.fresh[j]
            if not L.roots[rid] and not L.objs[rid] then watch(ent(rid), nil, 0.3, not L.big[rid]) end
        end
        local i = 1
        while i <= nW do
            local w = W[i]
            if w.pass ~= pass then
                AT[w.id] = nil
                W[i] = W[nW]; W[nW] = nil; nW = nW - 1
                w.e, w.R = nil, nil
                nPOOL = nPOOL + 1; POOL[nPOOL] = w
            else i = i + 1 end
        end
    end
    -- how fast does it come AT him? (its best in the last quarter of a second is kept)
    local function look(w)
        local vx, vy = getVel(w.e)
        local R, x, y = w.R, nil, nil
        if R then x, y = R.x, R.y elseif vx ~= 0 or vy ~= 0 then x, y = getPos(w.e) end
        local dx, dy = S.A.x - (x or S.A.x), S.A.y + 0.9 - (y or S.A.y)
        local d, v = sqrt(dx * dx + dy * dy), sqrt(vx * vx + vy * vy)
        local ap = (d > 0.3) and (vx * dx + vy * dy) / d or v
        if ap > 0.3 * v then ap = max(ap, 0.8 * v) end       -- (a bat is swung in an arc: it never flies straight at his middle)
        w.t, w.hot = S.t, ap > CONFIG.BLUNT_SLOW
        if ap >= w.ap or S.t - w.apT > 0.25 then w.ap, w.apT = ap, S.t end
        if ap > CONFIG.BLUNT_SPEED and d < CONFIG.BLUNT_LOOK[1] and S.t - (R and R.mineT or -9) > CONFIG.BLUNT_MINE then S.fastT = S.t end
    end
    -- which of his blocks is within r of (x, y)?
    local function blockAt(x, y, r)
        for i = 1, seqLen(CONFIG.HITBOX) do
            if S.hb[i] and K.gapTo(i, x, y) < r then return i end
        end
        return nil
    end
    -- a thing (id) bumped into block i with (vx, vy) left of its speed: was it a blow, and how hard? (guess: the game has not told
    -- him so, he only sees it at his block: then it must be a good deal faster)
    local function judge(id, i, vx, vy, guess)
        local rid, L = rootIdOf(id), S.life
        if not rid or S.own[rid] or S.trance[rid] then return end
        local R = L.roots[rid] or L.objs[rid]
        if R and S.t - (R.mineT or -9) < CONFIG.BLUNT_MINE then return end
        if not R and S.t - S.bladeT < 1 then return end      -- (a piece his own sabers have just cut off)
        local v, w = 0, AT[id] or AT[rid]
        if w and S.t - w.apT < 0.3 then v = w.ap end
        if R and R.living then
            w = K.trunk(R); w = w and AT[w._id]              -- (a whole body thrown at him: its trunk is watched from further off)
            if w and S.t - w.apT < 0.3 then v = max(v, w.ap) end
        end
        -- he moves himself: what goes the same way may only be pushed along by him
        local Wk = S.walker
        local wx, wy = Wk and Wk.vx or 0, Wk and Wk.vy or 0
        local ws = sqrt(wx * wx + wy * wy)
        -- (what it has left of its speed says less: a body that is squeezed against him twitches. So that must be a good deal more)
        local rest = sqrt(vx * vx + vy * vy)
        if rest > 1.5 * CONFIG.BLUNT_SPEED and (ws < 0.7 or vx * wx + vy * wy < 0) then v = max(v, rest) end
        local e = ent(id)
        -- it was not even near him half a second ago: it came fast. (If it hardly moves, it is the ground, a wall, or it has just been
        -- put there; and livings are known from far off, so one he does not know has just been put there, too. Right after a charge
        -- everything around him is new to him)
        if v < CONFIG.BLUNT_SUDDEN and not (R and R.living) and ws < 0.7 and rest > 1 and L.seen and S.t - (L.fullT or -9) > 1 and S.t - S.ramT > 1 then
            local sn = L.seen[rid]
            if (sn == nil or L.scanN - sn >= 2) and not containsAny(K.nameOf(e), CONFIG.BODY_WORDS) then v = CONFIG.BLUNT_SUDDEN end
        end
        if v < CONFIG.BLUNT_SLOW + 0.5 * ws then return end
        local m = call(e, "getMass")
        if not (fin(m) and m > 0) then m = 1 end
        local least = CONFIG.BLUNT_SPEED
        if R and R.living then m = clamp(m, 1, 3)            -- (a fist has an arm behind it)
        elseif m > 1 then least = max(CONFIG.BLUNT_SLOW, least / m ^ 0.4) end
        if v < least * (guess and 1.4 or 1) + 0.5 * ws then return end
        local nm = K.nameOf(e)
        if containsAny(nm, CONFIG.BLUNT_NOT) then return end
        local dmg = CONFIG.BLUNT_DAMAGE * min(v, CONFIG.BLUNT_FAST) * min(m, CONFIG.BLUNT_HEAVY[2]) ^ CONFIG.BLUNT_HEAVY[1]
        -- the same blow still? Then only what it is harder than before
        local t0, more = LAST[rid], dmg
        if t0 and S.t - t0 < CONFIG.BLUNT_GAP then
            more = dmg - HARD[rid]
            if more <= 0 then return end
        else
            if not t0 then
                if nLAST >= 40 then LAST, HARD, nLAST = {}, {}, 0 end
                nLAST = nLAST + 1
            end
            LAST[rid] = S.t
        end
        HARD[rid] = dmg
        -- (if the game has just told of this hit as well, it counts once: as the bigger of the two)
        local B = S.hb[i]
        if B then
            if B.gD > 0 and S.t - B.gT < 0.35 then
                local k = min(more, B.gD)
                more = more - k; B.gD = B.gD - k
            end
            if S.t - B.bT > 0.4 then B.bD = 0 end
            B.bT, B.bD = S.t, B.bD + more
        end
        S.blowT = S.t
        if more < 0.5 then return end
        if S.t - (S.blowLogT or -9) > 0.8 then
            S.blowLogT = S.t
            log(string.format("[Horsemen] a blow: %s, %.0f metres a second, weight %.1f", nm, v, m))
        end
        K.hurtSelf(more, i)
    end
    function K.blowStep()
        if not CONFIG.HURT_BLUNT then nQ = 0; return end
        if S.frame % 15 == 3 then                            -- (new blocks get their feeling, too)
            for i = 1, seqLen(CONFIG.HITBOX) do
                if S.hb[i] and S.hbReady then feel(S.hb[i].e, i, true) end
            end
            if S.walker then feel(S.walker.e, 1, false) end
        end
        if S.down or S.riseT or S.hitFrom == 0 or S.t < S.hitFrom or not S.A.x then nQ = 0; return end
        if S.life.scanN ~= lastScan then lastScan = S.life.scanN; relist() end
        if S.t - S.ramT >= 0.3 then                          -- (what he runs into himself is no blow)
            for k = 1, nQ do
                local q = Q[k]
                judge(q.id, q.i, q.vx, q.vy)
                if S.down then break end
            end
        end
        nQ = 0
        if nW == 0 or S.down or over() then return end
        -- the looks of this tick: what comes fast is looked at every time, the rest in turn (near things often, far ones seldom)
        local left = CONFIG.BLUNT_LOOKS
        for i = 1, nW do
            local w = W[i]
            if w.hot and left > 1 then
                look(w); left = left - 1
                -- (as long as the game has not told him of a single bump, he checks for himself whether it has reached him)
                if not S.bumped and w.ap >= CONFIG.BLUNT_SLOW and S.t - w.apT < 0.1 and S.t - S.ramT >= 0.3 then
                    local x, y = getPos(w.e)
                    local at = x and blockAt(x, y, w.r + 0.1 + min(w.ap, 20) * S.dt * 0.5)
                    if at then
                        judge(w.id, at, 0, 0, true)
                        if S.down then return end
                    end
                end
            end
        end
        local far = false
        for _ = 1, nW do
            nearI = nearI % nW + 1
            local w = W[nearI]
            if w.near and w.t ~= S.t then
                look(w); left = left - 1
                if left <= 0 then break end
            elseif not w.near then far = true end
        end
        if far then
            for _ = 1, nW do
                farI = farI % nW + 1
                local w = W[farI]
                if not w.near and w.t ~= S.t then look(w); break end
            end
        end
    end
end
