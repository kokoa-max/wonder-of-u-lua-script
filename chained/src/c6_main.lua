
---------------------------------------------------------------------
-- 14. MAIN LOOP: every system in its own pcall, so one failing part never stops the rest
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
            log("[Wraith][error] " .. name .. " (" .. E.n .. "x): " .. tostring(err))
        end
    end
end
local function tick()
    BUD.n = 0
    local t = now()
    local prev = S.t
    S.t = t or (S.t + 0.033)
    S.dt = clamp(S.t - prev, 0.001, 0.1)
    if not S.key then S.key = tostring(math.random(1, 1e9)) end
    S.frame = S.frame + 1
    run("sprites", carrierScan)
    run("claims", refreshClaims)
    local ready = false
    run("body", function() ready = ensureMelon() end)
    if not S.cscan.done then S.status = "finding sprites"; return end
    run("bind", bindSprites)
    if not ready then S.status = S.everBound and "destroyed and gone" or "waiting for its body"; return end
    S.status = S.dead and "destroyed" or "ready"
    run("float", floatStep)
    run("floor", probeStep)
    run("triggers", trigStep)
    run("living", enemyStep)
    run("damage", damageStep)
    run("death", deathStep)
    run("ai", aiStep)
    run("hands", handsStep)
    run("draw", drawBody)
    run("chains", drawChains)
    run("sound", updateSound)
end

function OnInit() log("[Wraith] " .. CONFIG.NAME .. " loaded") end
function OnSpawned(requestId, entities, reason)
    local ok, err = pcall(function()
        local first = seqLen(entities) > 0 and toEntity(entities[1])
        if first then spawnArrived(first) end
    end)
    if not ok then log("[Wraith][error] OnSpawned: " .. tostring(err)) end
end
function OnTick()
    local ok, err = pcall(tick)
    if not ok then log("[Wraith][error] tick: " .. tostring(err)) end
end
local function teardown()
    pcall(function()
        for i = 1, seqLen(S.allCar) do pcall(sprHide, S.allCar[i]) end
        local cl = claims()
        for i = 1, seqLen(S.allCar) do cl[S.allCar[i].e._id] = nil end
        for v = 1, NVOICE do mact(devId(VOICE_INPUTS[v]), false) end
        if S.melon and CONFIG.HIDE_MELON then setMelonVisible(true) end
        local W = wraiths()
        if W then W[S.key] = nil end
    end)
end
function OnDestroy() teardown() end
function OnDeactivated() teardown() end
