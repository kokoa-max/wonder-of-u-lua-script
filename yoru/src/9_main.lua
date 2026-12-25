---------------------------------------------------------------------
-- 30. MAIN LOOP: one piece of work for each picture the game draws, every system in its own pcall, so one failing part never stops the rest
---------------------------------------------------------------------
local function run(name, f, a)
    S.runs[name] = (S.runs[name] or 0) + 1
    local ok, err = pcall(f, a)
    if ok then return end
    local E = S.err[name]
    if not E then E = { n = 0, t = -99 }; S.err[name] = E end
    E.n = E.n + 1
    if S.t - E.t >= 5 then
        E.t = S.t
        log("[Yoru][error] " .. name .. " (" .. E.n .. "x): " .. tostring(err))
    end
end
-- the chip ticks a little more often than the game draws: a tick in which the game's clock stands still has nothing new to show. Should the
-- clock never move at all, the script counts its own ticks (and goes back to the game's clock as soon as that one runs)
local CLOCK = { own = 0 }
local function newPicture()
    local g = now()
    if g and g ~= CLOCK.g then
        if CLOCK.g and CLOCK.g < g then
            CLOCK.runs = true
            if S.key and g > S.real and g - S.real < CONFIG.LEAST_TIME and g - S.real < CONFIG.LEAST_TIME * K.speed() then return nil end
        end
        CLOCK.g, CLOCK.own = g, 0
        return g
    end
    if CLOCK.runs then return nil end
    CLOCK.own = CLOCK.own + 1
    if CLOCK.own < CONFIG.TICKS * 0.5 then return nil end
    return S.real + 1 / CONFIG.TICKS
end
function K.speed()                                      -- the game's speed: below 1 in slow motion
    if env and env.timeScale then
        local ok, v = pcall(env.timeScale)
        if ok and fin(v) and v > 0 and v < 1 then return v end
    end
    return 1
end
local READY, ON = false, false
local function walkerStep() READY = K.walkerInit() ~= nil end
local function readStep() ON = K.walkerRead() end
-- what does not have to happen for every picture: once every second one (about 30 times a second)
local function slowSteps()
    run("claims", refreshClaims)
    run("fire watch", K.fireWatch)
    run("spare", K.spareStep)
    run("devices", K.untouchable)
    run("triggers", K.trigStep)
    run("scan", K.scanStep)
    run("track", K.trackStep)
    run("blows", K.blowStep)
    run("health", K.healthStep)
    run("controls", K.controlStep)
    run("mind", K.aiStep)
    run("colliders", K.hbStep)
    run("blades", K.bladesStep)
    run("sound", updateSound)
    run("ban", K.banStep)
end
local function tick()
    local real = newPicture()
    if not real then return end
    if not S.key then S.key = tostring(math.random(1, 1e9)); S.real = real - 1 / 60; S.t, S.halfT = S.real, S.real end
    local dt = real - S.real
    if dt <= 0 or dt > 0.25 then dt = 1 / 60 end        -- (the clock was set back, or the game stood still for a while)
    S.real = real
    -- THE HIT STOP: when his sword bites, his own clock (S.t) stands still for a moment. He and his cuts stay like a picture; only the sound, the
    -- camera and your buttons go on
    if S.stop then
        S.stop = S.stop - dt
        if S.stop > 0 then
            BUD.n = 0
            S.half = 1 - S.half
            if S.half == 0 then
                S.dt = min(dt * 2, 0.1)
                run("controls", K.controlStep); run("sound", updateSound)
            end
            S.dt = min(dt, 0.05)
            run("camera", K.shakeStep)
            run("fire", K.fireStep, S.dt)                   -- (fire never stands still)
            run("whirl", K.whirlStep, S.dt)
            return
        end
        S.stop = nil
    end
    S.t = S.t + dt
    dt = min(dt, 0.05)
    S.dt = dt
    local t = S.t
    S.calls = S.calls + (BUD.n / (dt * 60) - S.calls) * 0.3   -- (the calls of the last few pictures, as if 60 were drawn a second)
    local busy = clamp((S.calls - CONFIG.BUSY[1]) / (CONFIG.BUSY[2] - CONFIG.BUSY[1]), 0, 1)
    for k = 1, 3 do OFF[k] = CONFIG.SEND_CALM[k] + (CONFIG.SEND_BUSY[k] - CONFIG.SEND_CALM[k]) * busy end
    BUD.n = 0
    S.pic = S.pic + 1
    -- (buttons, livings and the like take turns with the pictures; when few pictures are drawn or the chip was set slower
    -- they come on every one, so that a very quick tap on a button is never missed)
    local slow = S.half == 1 or (S.bound and t - S.halfT > 0.021)
    S.half = slow and 0 or 1
    if slow then S.frame = S.frame + 1 end
    if not S.cscan.done then run("pictures", carrierScan) end
    READY = false
    run("walker", walkerStep)
    if not S.cscan.done then S.status = "finding pictures"; return end
    if not READY then S.status = "its walking block is missing"; return end
    if not S.bound and slow then run("bind", K.bindPictures) end
    if not S.phase then run("phase", K.setPhase, (CONFIG.PHASE2 and CONFIG.START_PHASE2) and 2 or 1); if S.phase == 2 then S.hp = CONFIG.HEALTH2 end end
    ON = false
    run("read", readStep)
    if not ON then return end
    if slow then
        S.dt = clamp(t - S.halfT, 0.001, 0.1); S.halfT = t
        slowSteps()
        S.dt = dt
    end
    S.status = S.down and "down" or (S.act and S.act.kind or "ready")
    run("thrown", K.throwStep)
    run("move", K.moveStep)
    run("turn", K.turnStep)
    run("pose", K.basePose)
    run("idle", K.idlePose)
    run("action", K.actStep)
    run("hurt", K.hurtPose)
    run("joints", K.solve)
    run("still frame", K.frameStep)
    run("cloth", K.clothStep)
    run("glitch", K.glitchStep)
    run("draw", K.drawBody)
    run("draw cloth", K.drawCloth)
    run("colour", K.tintStep)
    run("held", K.heldStep)
    run("effects", K.effectsStep)
    run("fire", K.fireStep, dt)
    run("whirl", K.whirlStep, dt)
    run("eye", K.trailStep)
    run("blood", K.stainStep)
end

function OnInit() log("[Yoru] " .. CONFIG.NAME .. " loaded") end
function OnSpawned(requestId, entities, reason)
    local ok, err = pcall(function()
        K.arrived(requestId, seqLen(entities) > 0 and toEntity(entities[1]) or nil)
    end)
    if not ok then log("[Yoru][error] OnSpawned: " .. tostring(err)) end
end
function OnTick()
    K.showButtons()                                         -- (first of all, whatever happens after it)
    local ok, err = pcall(tick)
    if not ok then log("[Yoru][error] tick: " .. tostring(err)) end
end
-- the chip is taken away or switched off: he goes with it
local function teardown()
    pcall(function()
        for i = 1, seqLen(S.allCar) do pcall(sprHide, S.allCar[i]) end
        local cl = claims()
        for i = 1, seqLen(S.allCar) do cl[S.allCar[i].e._id] = nil end
        K.soundOff()
        if K.letAllGo then pcall(K.letAllGo) end
        if S.act and (S.act.kind == "white" or S.act.kind == "last") then pcall(K.endAct) end       -- (what he has made black gets its colours back)
        pcall(K.camNow)                                     -- (and your camera is where you had it)
        if S.blades then
            for i = 1, seqLen(S.blades.live) do local e = S.blades.live[i].e; ecall(e, "delete") end
        end
        for _, e in pairs(S.made) do ecall(e, "delete") end            -- (blocks made in the game do not stay behind)
    end)
end
function OnDestroy() teardown() end
function OnDeactivated() teardown() end
