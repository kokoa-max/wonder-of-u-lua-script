---------------------------------------------------------------------
-- 22. MAIN LOOP: every system in its own pcall, so one failing part never stops the rest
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
            log("[Verity][error] " .. name .. " (" .. E.n .. "x): " .. tostring(err))
        end
    end
end
local function drawStep()
    if S.form == "verity" and S.frame >= (S.showF or 0) then K.drawBody() end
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
    run("walker", function() ready = K.walkerInit() ~= nil end)
    if not S.cscan.done then S.status = "finding sprites"; return end
    if not ready then S.status = "its walker block is missing"; return end
    if not S.skinBound then run("bind", K.bindSprites); return end     -- its pictures are claimed one tick before the first drawing
    local on = false
    run("read", function() on = K.walkerRead() end)
    if not on then return end
    S.status = S.down and "down" or S.form
    run("calibrate", K.calibrate)
    run("triggers", trigStep)
    run("living", enemyStep)
    run("health", K.healthStep)
    run("controls", K.controlStep)
    run("mind", K.aiStep)
    run("idle", K.idleStep)
    run("move", K.moveStep)
    run("draw", drawStep)
    run("puppet", K.puppetStep)
    run("colliders", K.hbStep)
    run("effects", K.effectsStep)
    run("brains", K.brainsStep)
    run("ghosts", K.ghostsStep)
    run("blades", K.bladesStep)
    run("sound", updateSound)
end

function OnInit() log("[Verity] " .. CONFIG.NAME .. " loaded") end
function OnSpawned(requestId, entities, reason)
    local ok, err = pcall(function()
        local first = seqLen(entities) > 0 and toEntity(entities[1])
        if first then K.arrived(requestId, first) end
    end)
    if not ok then log("[Verity][error] OnSpawned: " .. tostring(err)) end
end
function OnTick()
    local ok, err = pcall(tick)
    if not ok then log("[Verity][error] tick: " .. tostring(err)) end
end
local function teardown()
    pcall(function()
        if S.poss then K.unpossess("the chip stopped") end
        for i = 1, seqLen(S.allCar) do pcall(sprHide, S.allCar[i]) end
        local cl = claims()
        for i = 1, seqLen(S.allCar) do cl[S.allCar[i].e._id] = nil end
        for v = 1, NVOICE do mact(devId(VOICE_INPUTS[v]), false) end
        if S.shk and camera and camera.setPosition then pcall(camera.setPosition, S.shk.x, S.shk.y) end
    end)
end
function OnDestroy() teardown() end
function OnDeactivated() teardown() end
