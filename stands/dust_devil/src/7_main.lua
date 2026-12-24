---------------------------------------------------------------------
-- 27. ITS CHIP DOES NOT BURN. Everything stops when the chip burns up, so the chip and the hidden devices are felt in turns:
--     hot or burning? Then they are put out and cooled. The chip is frozen, and nothing can touch it.
---------------------------------------------------------------------
do
    local F = { k = 0, temp = nil, hotT = -99, logT = -99 }
    local REST = nil
    function K.fireWatch()
        F.k = F.k + 1
        if F.k % 6 ~= 0 then return end
        if not REST then
            REST = { CONFIG.CHIP_INPUT, "living_trigger", CONFIG.CHIP_INPUT, "all_trigger", CONFIG.CHIP_INPUT, CONFIG.PAD_INPUT }
            for i = 1, seqLen(CONFIG.SYNTH_INPUTS) do local n = seqLen(REST); REST[n + 1] = CONFIG.CHIP_INPUT; REST[n + 2] = CONFIG.SYNTH_INPUTS[i] end
        end
        F.i = (F.i or 0) % seqLen(REST) + 1
        local id = devId(REST[F.i])
        local e = id and id ~= 0 and ent(id) or nil
        if not e then return end
        local chip = REST[F.i] == CONFIG.CHIP_INPUT
        if chip and F.k % 60 == 6 then                      -- (in case somebody wakes it: frozen, never solid)
            S.own[e._id] = true
            BUD.n = BUD.n + 2
            ecall(e, "freeze", 1); ecall(e, "setCollisionEnabled", 0)
        end
        local t = call(e, "getTemperature")
        if not F.temp then F.temp = (fin(t) and t > -30 and t < 60) and t or CONFIG.BODY_TEMP end
        local hot = fin(t) and t > F.temp + CONFIG.FIRE_HOT
        if not hot then local f = call(e, "isOnFire"); hot = f == true or f == 1 end
        if not hot then return end
        F.hotT = S.t
        BUD.n = BUD.n + 2
        ecall(e, "extinguish"); ecall(e, "setTemperature", F.temp)
        if S.t - F.logT > 20 then F.logT = S.t; log("[Dust Devil] fire on " .. (chip and "the chip" or "one of its devices") .. ": put out and cooled") end
    end
end

---------------------------------------------------------------------
-- 28. MAIN LOOP: every system in its own pcall, so one failing part never stops the rest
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
            log("[Dust Devil][error] " .. name .. " (" .. E.n .. "x): " .. tostring(err))
        end
    end
end
-- THE GOVERNOR: once a second it looks at how many ticks really came. If the game cannot keep up, the effects get less of
-- the budget, step by step; after ten good seconds they get a step back. The stand itself and your buttons are never cut.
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
            log(string.format("[Dust Devil] the game is slow (%.0f of %d ticks a second): fewer effects, step %d", rate, CONFIG.TICKS, GOV.level))
        end
    elseif rate < CONFIG.TICKS * 0.9 then GOV.badT = S.t
    elseif GOV.level > 0 and S.t - GOV.badT > 10 then
        GOV.level, GOV.badT = GOV.level - 1, S.t
    end
    BUD.max = CONFIG.CALL_BUDGET * (1 - CONFIG.GOVERNOR_STEP * GOV.level)
end
-- what the stand does this tick: exactly one of these sets its pose
local function mindBody()
    if S.dead then run("death", K.deathStep)
    elseif S.summon then run("summon", K.summonStep)
    else
        run("summon", K.summonStep)                         -- (calls it out, or sends it away once its move is over)
        if S.summon or not S.on then return end
        local G = S.stag
        if G and S.t >= G.t then S.stag, G = nil, nil end
        if G then K.pose(PS.hurt); S.snap = 0.5
        elseif S.pending then run("flying in", K.pendingStep)
        elseif S.act then run("move", K.actStep)
        elseif S.ward then run("guard", K.wardStep)
        else run("rest", K.idleStep) end
    end
end
local function tick()
    S.gov.calls = S.gov.calls + BUD.n
    if BUD.n > S.gov.peak then S.gov.peak = BUD.n end
    BUD.n = 0
    local t = now()
    local prev = S.t
    S.t = t or (S.t + 0.033)
    S.dt = clamp(S.t - prev, 0.001, 0.1)
    if not S.key then S.key = "dd" .. tostring(math.random(1, 1e9)) end
    S.frame = S.frame + 1
    run("governor", K.governor)
    run("sprites", carrierScan)
    run("claims", refreshClaims)
    if not S.cscan.done then S.status = "finding its pictures"; return end
    if not S.H then
        if S.t >= (S.bindT or 0) then S.bindT = S.t + 2; run("bind", K.bind) end
        return                                              -- (its pictures are claimed one tick before the first drawing)
    end
    run("fire watch", K.fireWatch)
    run("user", K.userStep)
    run("triggers", K.trigStep)
    run("scan", K.scanStep)
    run("track", K.trackStep)
    run("other stands", K.publish)
    run("their blows", K.inboxStep)
    run("one body", K.linkStep)
    run("danger", K.threatStep)
    run("steady", K.steadyStep)
    run("controls", K.controlStep)
    run("queue", K.queueStep)
    run("mind", K.aiStep)
    run("auto guard", K.autoGuard)
    K.poseReset()
    mindBody()
    run("thrown", K.laterStep)
    run("whirlwind", K.twisterStep)
    run("screws", K.screwsStep)
    run("spin", K.spinsStep)
    if S.on then
        if not S.dead then run("place", K.placeStep); run("head", K.headStep) end
        run("draw", K.drawBody)
        run("draw its move", K.actDraw)
    end
    run("aura", K.auraStep)
    run("effects", K.effectsStep)
    run("blades", K.bladesStep)
    run("shake", K.shakeStep)
    run("sound", updateSound)
    S.status = S.dead and "dead" or not S.user and "waiting for its user" or not S.on and "away" or S.summon and "appearing"
        or S.act and S.act.kind or S.ward and "guard" or "at rest"
end

function OnInit() log("[Dust Devil] " .. CONFIG.NAME .. " loaded") end
function OnSpawned(requestId, entities, reason)
    local ok, err = pcall(function()
        K.arrived(requestId, seqLen(entities) > 0 and toEntity(entities[1]) or nil)
    end)
    if not ok then log("[Dust Devil][error] OnSpawned: " .. tostring(err)) end
end
function OnTick()
    local ok, err = pcall(tick)
    if not ok then log("[Dust Devil][error] tick: " .. tostring(err)) end
end
-- the chip is taken away or switched off: no picture, sound or blade of it stays behind (its user does)
local function teardown()
    pcall(function()
        for i = 1, seqLen(S.allCar) do pcall(sprHide, S.allCar[i]) end
        local cl = claims()
        for i = 1, seqLen(S.allCar) do cl[S.allCar[i].e._id] = nil end
        for v = 1, NVOICE do mact(devId(VOICE_INPUTS[v]), false) end
        if S.shk and camera and camera.setPosition then pcall(camera.setPosition, S.shk.x, S.shk.y) end
        for i = 1, seqLen(S.blades.live) do ecall(S.blades.live[i].e, "delete") end
        for i = 1, seqLen(S.blades.ready) do ecall(S.blades.ready[i], "delete") end
        if S.key then K.world()[S.key] = nil end
    end)
end
function OnDestroy() teardown() end
function OnDeactivated() teardown() end
