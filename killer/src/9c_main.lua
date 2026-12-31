---------------------------------------------------------------------
-- 32. MAIN LOOP: one piece of work for each picture the game draws, every system in its own pcall, so one failing part never stops the rest
---------------------------------------------------------------------
local function run(name, f, a)
    S.runs[name] = (S.runs[name] or 0) + 1
    local ok, err = pcall(f, a)
    if ok then return true end
    local E = S.err[name]
    if not E then E = { n = 0, t = -99 }; S.err[name] = E end
    E.n = E.n + 1
    if S.t - E.t >= 5 then
        E.t = S.t
        log("[Outis][error] " .. name .. " (" .. E.n .. "x): " .. tostring(err))
    end
    return false
end
-- the chip ticks a little more often than the game draws: a tick in which the game's clock stands still has nothing new to show. Should the
-- clock never move at all, the script counts its own ticks (and goes back to the game's clock as soon as that one runs)
local CLOCK = { own = 0 }
function K.speed()                                      -- the game's speed: below 1 in slow motion
    if env and env.timeScale then
        local ok, v = pcall(env.timeScale)
        if ok and fin(v) and v > 0 and v < 1 then return v end
    end
    return 1
end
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
local READY, ON = false, false
local function walkerStep() READY = K.walkerInit() ~= nil end
local function readStep() ON = K.walkerRead() end
-- what does not have to happen for every picture: once every second one (about 30 times a second)
local function slowSteps()
    run("claims", refreshClaims)
    run("settle", settleStep)
    run("fire watch", K.fireWatch)
    run("spare", K.spareStep)
    run("devices", K.untouchable)
    run("triggers", K.trigStep)
    run("scan", K.scanStep)
    run("track", K.trackStep)
    run("mark", K.markCare)
    run("blows", K.blowStep)
    run("health", K.healthStep)
    run("controls", K.controlStep)
    run("mission", K.missionStep)
    run("mind", K.aiStep)
    run("your screen", K.panelStep)
    run("colliders", K.hbStep)
    run("blades", K.bladesStep)
    run("sound", updateSound)
end
local function tick()
    local real = newPicture()
    if not real then return end
    if not S.key then S.key = tostring(math.random(1, 1e9)); S.real = real - 1 / 60; S.t, S.halfT = S.real, S.real; K.setForm((CONFIG.GOLDEN_FORM and CONFIG.START_GOLDEN) and 2 or 1); S.hp = K.fullHealth(); K.lock(CONFIG.START_READY); S.yellow = K.can(CONFIG.YELLOW_FIRST) and CONFIG.YELLOW_FIRST or math.random(9); if not K.can(S.yellow) then K.switch(true) end end
    local dt = real - S.real
    if dt <= 0 then dt = 1 / 60 elseif dt > CONFIG.LONGEST then dt = CONFIG.LONGEST end      -- (the clock was set back, or the game let him wait for a while: he makes up for a part of it)
    S.real = real
    -- THE HIT STOP: when his weapon bites, his own clock (S.t) stands still for a moment. He and his cuts stay like a picture; only the light where it bites, the
    -- sound, the camera, the flames and your buttons go on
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
            run("light", K.lightStep)
            run("camera", K.shakeStep)
            run("word", K.sayStep, S.dt); run("screen", K.screenStep, S.dt)
            run("auras", K.auraStep, S.dt)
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
    local C0, C1 = CONFIG.SEND_CALM, CONFIG.SEND_BUSY
    CONFIG.SEND_POS, CONFIG.SEND_ANG, CONFIG.SEND_SCALE = lerp(C0[1], C1[1], busy), lerp(C0[2], C1[2], busy), lerp(C0[3], C1[3], busy)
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
    ON = false
    run("read", readStep)
    if not ON then return end
    if slow then
        S.dt = clamp(t - S.halfT, 0.001, 0.1); S.halfT = t
        slowSteps()
        S.dt = dt
    end
    S.status = S.down and "down" or (S.act and S.act.kind or S.ride and "bike" or "ready")
    run("thrown", K.throwStep)
    run("gear", K.gearStep)
    run("move", K.moveStep)
    run("turn", K.turnStep)
    run("pose", K.basePose)
    if not run("action", K.actStep) then pcall(K.breakOff); S.gear, S.face, S.hidden, S.up = nil, S.face or 1, false, 0 end       -- (something went wrong in a move: he drops it and stands there, ready again)
    run("pocket", K.pocketStep)
    run("hurt", K.hurtPose)
    run("joints", K.solve)
    run("draw", K.drawBody)
    if S.ride then run("motorcycle", K.drawBike) end
    run("clone", K.twinStep)
    run("colour", K.tintStep)
    run("held", K.heldStep)
    run("effects", K.effectsStep)
    run("screen", K.screenStep, dt)
    run("auras", K.auraStep, dt)
end

function OnInit() log("[Outis] " .. CONFIG.NAME .. " loaded") end
function OnSpawned(requestId, entities, reason)
    local ok, err = pcall(function()
        K.arrived(requestId, seqLen(entities) > 0 and toEntity(entities[1]) or nil)
    end)
    if not ok then log("[Outis][error] OnSpawned: " .. tostring(err)) end
end
function OnTick()
    pcall(K.showButtons)
    local ok, err = pcall(tick)
    if not ok then log("[Outis][error] tick: " .. tostring(err)) end
end
-- the chip is taken away or switched off: he goes with it
local function teardown()
    pcall(function()
        for i = 1, seqLen(S.allCar) do pcall(sprHide, S.allCar[i]) end
        local cl = claims()
        for i = 1, seqLen(S.allCar) do cl[S.allCar[i].e._id] = nil end
        K.soundOff()
        pcall(K.letAllGo)
        pcall(K.camNow)                                     -- (your camera is where you had it)
        if S.blades then
            for i = 1, seqLen(S.blades.live) do local e = S.blades.live[i].e; ecall(e, "delete") end
        end
        for _, e in pairs(S.made) do ecall(e, "delete") end            -- (blocks made in the game do not stay behind)
    end)
end
function OnDestroy() teardown() end
function OnDeactivated() teardown() end
