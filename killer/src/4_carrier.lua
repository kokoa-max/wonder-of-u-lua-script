---------------------------------------------------------------------
-- 5. THE WALKER: one hidden solid block slides along the floor. Everything you see is drawn around it, so nothing is a ragdoll
--    and nothing can come apart.
---------------------------------------------------------------------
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
    S.walker = { e = e, x = x, y = y, vx = vx, vy = vy, h = W[2], lastX = nil, stillT = 0, lvy = vy, lvx = vx, stood = 0, way = 0, tries = 0, triedX = x, stepT = -9, hotT = -99 }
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
        if S.waited < 60 then return nil end
        e = K.spareTake()
        if not e then K.blockAsk("spare"); return nil end
    end
    local cx, cy = camPos()
    local x, y = cx + CONFIG.SPAWN_OFFSET[1], cy + CONFIG.SPAWN_OFFSET[2]
    S.ground = { x = x, y = y, ok = false, lx = x, ly = y, lvx = 0, backT = -99 }
    log("[Outis] his walking block is ready")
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
    log("[Outis] the block he stands on was lost: another one has taken its place")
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
    if e then BUD.n, S.n.mine = BUD.n + 2, (S.n.mine or 0) - 1; ecall(old, "setCollisionEnabled", 0); ecall(old, "delete") end
    K.walkerSet(e or old, x, y, 0, 0)
    S.sunk = (S.sunk or 0) + 1
    log("[Outis] " .. (far and "he fell off the map" or "the ground did not hold him") .. ": he is back " .. where)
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
    -- (at the top of a jump he hardly moves, but his speed still changes evenly: he is in the air until something stops that)
    if W.vy > W.lvy + 0.8 then W.fallT = nil elseif W.vy < W.lvy - 0.05 then W.fallT = S.t end
    S.air = abs(W.vy) > 1.2 or S.t - S.jumpT < 0.25 or (S.air and W.fallT ~= nil and S.t - W.fallT < 0.06)
    if S.air and S.t - W.stepT < 0.40 and S.t - S.jumpT > 0.6 and W.vy > -2.2 then S.air = false end     -- (a step over something low is no jump)
    K.follow(W, x, y - W.h / 2)
    return true
end
-- THE DRAWING GOES ITS OWN EVEN WAY. The game moves the block 40 times a second but draws about 60 pictures: drawn right on the block
-- he would jerk. So he goes on at the block's speed and is only drawn softly to where it is. (fx, fy = the floor under the block)
function K.follow(W, fx, fy)
    local A, D = S.A, S.rush
    if D then
        -- in a dash the block is already at the end; he is drawn on his way there
        local q = clamp((S.t - D.t0) / D.T, 0, 1)
        local x = D.x0 + (D.x1 - D.x0) * (1 - (1 - q) ^ 1.6)
        S.vx, S.vy = D.dir * 14, 0
        A.x = x
        A.y = A.y + (fy - A.y) * 0.5
        if q >= 1 then S.rush = nil; S.vx = W.vx end
        return
    end
    if not A.x or abs(A.x - fx) > 1.2 or abs(A.y - fy) > 1.6 then
        A.x, A.y = fx, fy; S.vx, S.vy = W.vx, W.vy
        S.jumped = true
        return
    end
    local dt = S.dt
    S.vx = W.vx
    A.x = A.x + W.vx * dt
    A.x = A.x + (fx - A.x) * perTick((abs(W.vx) < 0.3) and CONFIG.FOLLOW[1] * 2 or CONFIG.FOLLOW[1], dt)
    if S.air then A.y = A.y + W.vy * dt; S.vy = W.vy else S.vy = 0 end
    A.y = A.y + (fy - A.y) * perTick(CONFIG.FOLLOW[2], dt)
end
-- the sideways speed it wants (the floor and gravity do the rest). HE NEVER JUMPS BY HIMSELF: when he wants to go on and does not get forward, something is in his way. Then he is
-- lifted a hand's breadth, STUCK_TRIES times at most. If that does not help either, he just stands there until he wants to go somewhere else
function K.walkerDrive(want)
    local W = S.walker
    if not W then return end
    local k = perTick(CONFIG.ACCEL, S.dt)
    local nv = W.vx + (want - W.vx) * min(1, k * 2)
    if S.ride and S.ride.k >= 1 then nv = K.rideSpeed(W.vx, want) end            -- (his motorcycle has its own way of getting faster and slower)
    if abs(want) < 0.05 and abs(W.vx) < 0.15 then nv = 0 end
    local nvy = W.vy
    local way = (want > 0.5) and 1 or (want < -0.5) and -1 or 0
    if way ~= W.way then W.way, W.tries, W.stillT, W.triedX = way, 0, 0, W.x end
    if way ~= 0 and W.lastX and abs(W.x - W.lastX) < 0.004 then
        W.stillT = W.stillT + S.dt
        if W.stillT > 0.5 and abs(W.vy) < 0.3 then
            W.stillT, W.tries = 0, W.tries + 1
            if W.tries <= CONFIG.STUCK_TRIES then nvy, W.stepT = CONFIG.STUCK_STEP, S.t; S.steps = (S.steps or 0) + 1
            elseif W.tries % 4 == 3 then wake(W.e) end      -- (still there: it may have been frozen)
        end
    else
        W.stillT = 0
        if abs(W.x - W.triedX) > 0.5 then W.tries, W.triedX = 0, W.x end
    end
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
        if S.t - F.logT > 20 then F.logT = S.t; log("[Outis] fire on " .. name .. ": put out and cooled (he does not burn)") end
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
                REST = { "cnt1", "cnt2", "living_trigger", "all_trigger", CONFIG.LAMP_INPUT }
                for i = 1, seqLen(CONFIG.PAD_INPUTS) do REST[seqLen(REST) + 1] = CONFIG.PAD_INPUTS[i] end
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

