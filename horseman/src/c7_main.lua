---------------------------------------------------------------------
-- 29. MAIN LOOP: every system in its own pcall, so one failing part never stops the rest
---------------------------------------------------------------------
local function run(name, f, a)
    S.runs[name] = (S.runs[name] or 0) + 1
    local ok, err = pcall(f, a)
    if not ok then
        local E = S.err[name]
        if not E then E = { n = 0, t = -99 }; S.err[name] = E end
        E.n = E.n + 1
        if S.t - E.t >= 5 then
            E.t = S.t
            log("[Horsemen][error] " .. name .. " (" .. E.n .. "x): " .. tostring(err))
        end
    end
end
-- THE GOVERNOR: once a second it looks at how many ticks really came. If the game cannot keep up, smoke, fire
-- and skeletons get less of the budget, step by step; after ten good seconds they get a step back. The horse,
-- its rider and your buttons are never cut.
S.gov = { n = 0, t0 = nil, level = 0, badT = 0, calls = 0, peak = 0 }
function K.governor()
    local GOV = S.gov
    if not GOV.t0 then GOV.t0, GOV.n, GOV.calls, GOV.peak = S.t, 0, 0, 0; return end
    GOV.n = GOV.n + 1
    local T = S.t - GOV.t0
    if T < 1 then return end
    local rate = GOV.n / T
    GOV.rate, GOV.mean, GOV.top = rate, GOV.calls / GOV.n, GOV.peak
    GOV.t0, GOV.n, GOV.calls, GOV.peak = S.t, 0, 0, 0
    if not CONFIG.GOVERNOR then return end
    if rate < CONFIG.TICKS * 0.75 then
        GOV.badT = S.t
        if GOV.level < CONFIG.GOVERNOR_STEPS then
            GOV.level = GOV.level + 1
            log(string.format("[Horsemen] the game is slow (%.0f of %d ticks a second): fewer effects, step %d", rate, CONFIG.TICKS, GOV.level))
        end
    elseif rate < CONFIG.TICKS * 0.9 then GOV.badT = S.t
    elseif GOV.level > 0 and S.t - GOV.badT > 10 then
        GOV.level, GOV.badT = GOV.level - 1, S.t
    end
    BUD.max = CONFIG.CALL_BUDGET * (1 - CONFIG.GOVERNOR_STEP * GOV.level)
end
local READY, ON = false, false
local function walkerStep() READY = K.walkerInit() ~= nil end
local function readStep() ON = K.walkerRead() end
local function tick()
    S.gov.calls = S.gov.calls + BUD.n
    if BUD.n > S.gov.peak then S.gov.peak = BUD.n end
    BUD.n = 0
    local t = now()
    local prev = S.t
    S.t = t or (S.t + 0.033)
    S.dt = clamp(S.t - prev, 0.001, 0.1)
    if not S.key then S.key = tostring(math.random(1, 1e9)) end
    S.frame = S.frame + 1
    run("governor", K.governor)
    run("sprites", carrierScan)
    run("claims", refreshClaims)
    READY = false
    run("walker", walkerStep)
    local ready = READY
    if not S.cscan.done then S.status = "finding sprites"; return end
    if not ready then S.status = "its walker block is missing"; return end
    if not S.skinBound then
        local first = S.H == nil
        run("bind", K.bindSprites)
        if first then return end                -- its first pictures are claimed one tick before the first drawing
    end
    ON = false
    run("read", readStep)
    local on = ON
    if not on then return end
    run("fire watch", K.fireWatch)
    run("spare", K.spareStep)
    run("devices", K.untouchable)
    S.status = S.down and (S.riseT and "rising" or "down") or (S.act and S.act.kind or "riding")
    run("triggers", K.trigStep)
    run("scan", K.scanStep)
    run("track", K.trackStep)
    run("blows", K.blowStep)
    run("health", K.healthStep)
    run("controls", K.controlStep)
    run("mind", K.aiStep)
    run("idle", K.idleStep)
    K.poseReset()
    run("action", K.actStep)
    run("sun", K.sunStep)
    run("move", K.moveStep)
    run("pose", K.poseStep)
    run("draw", K.drawBody)
    run("actdraw", K.actDraw)
    run("colliders", K.hbStep)
    run("trance", K.tranceStep)
    run("waves", K.wavesStep)
    run("army", K.skelsStep)
    run("effects", K.effectsStep)
    run("blades", K.bladesStep)
    run("fire sound", K.fireSound)
    run("sound", updateSound)
end

function OnInit() log("[Horsemen] " .. CONFIG.NAME .. " loaded") end
function OnSpawned(requestId, entities, reason)
    local ok, err = pcall(function()
        K.arrived(requestId, seqLen(entities) > 0 and toEntity(entities[1]) or nil)
    end)
    if not ok then log("[Horsemen][error] OnSpawned: " .. tostring(err)) end
end
function OnTick()
    local ok, err = pcall(tick)
    if not ok then log("[Horsemen][error] tick: " .. tostring(err)) end
end
local function teardown()
    pcall(function()
        for _, Tr in pairs(S.trance) do if Tr.c then pcall(sprHide, Tr.c) end end
        for i = 1, seqLen(S.allCar) do pcall(sprHide, S.allCar[i]) end
        local cl = claims()
        for i = 1, seqLen(S.allCar) do cl[S.allCar[i].e._id] = nil end
        for v = 1, NVOICE do mact(devId(VOICE_INPUTS[v]), false) end
        if S.shk and camera and camera.setPosition then pcall(camera.setPosition, S.shk.x, S.shk.y) end
        if S.blades then
            for i = 1, seqLen(S.blades.live) do local e = S.blades.live[i].e; ecall(e, "delete") end
        end
        for _, e in pairs(S.made) do ecall(e, "delete") end            -- (blocks made in the game do not stay behind)
    end)
end
function OnDestroy() teardown() end
function OnDeactivated() teardown() end
