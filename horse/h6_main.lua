---------------------------------------------------------------------
-- 15. BUTTONS AND THE STICK: read straight from the panel. Three buttons a tick in turn (each one 30 times a second, so
--     even a quick tap is never missed), the stick every second tick.
---------------------------------------------------------------------
do
    local PAD = { els = nil, order = nil, joy = nil, t = -99, dead = false }
    local function padElements()
        if PAD.els and (next(PAD.els) or S.t - PAD.t < 3) then return end
        PAD.t, PAD.els, PAD.order = S.t, {}, {}
        local UI = uicontrol or UIControl
        local id = devId(CONFIG.PAD_INPUT)
        if not id or type(UI) ~= "table" or type(UI.getElements) ~= "function" then return end
        BUD.n = BUD.n + 1
        local ok, list = pcall(UI.getElements, id)
        if not ok or type(list) ~= "table" then return end
        for i = 1, min(seqLen(list), 32) do
            local v = list[i]
            if type(v) == "string" then
                local nm, typ, eid = string.match(v, "^([^|]*)|([^|]*)|([^|]*)")
                if nm then
                    local key = (eid and eid ~= "") and eid or nm
                    PAD.els[string.upper(nm)] = key
                    local t = string.lower((typ or "") .. " " .. nm .. " " .. (eid or ""))
                    if string.upper(nm) == string.upper(CONFIG.JOY_NAME) then PAD.joy = key
                    elseif string.find(t, "joy", 1, true) or string.find(t, "stick", 1, true) then PAD.joy = PAD.joy or key
                    elseif string.find(t, "button", 1, true) then PAD.order[seqLen(PAD.order) + 1] = key end
                end
            end
        end
        if not S.padTold then S.padTold = true; log("[Horse] your panel: " .. seqLen(list) .. " controls found") end
    end
    local function padValue(el, gate)
        local UI = uicontrol or UIControl
        local id = devId(CONFIG.PAD_INPUT)
        if PAD.dead or not el or not id or type(UI) ~= "table" or type(UI.getValue) ~= "function" then return nil end
        BUD.n = BUD.n + 1
        local ok, a, b = pcall(UI.getValue, id, el, gate)
        if not ok then PAD.dead = true; log("[Horse] the panel cannot be read: buttons off"); return nil end
        return a, b
    end
    local function pressed(i)
        local gate = CONFIG.BUTTON_ORDER[i]
        local el = PAD.els and PAD.els[string.upper(CONFIG.BUTTON_NAMES[gate] or gate)]
        if not el and PAD.order then el = PAD.order[i] end
        local v = padValue(el, "Button is down")
        local down = (fin(v) and v > 0.5) or v == true
        local was = S.buttons[gate] == true
        S.buttons[gate] = down
        if down then S.padT = S.t end
        return down and not was
    end
    local function vec2(a, b)
        if fin(a) and fin(b) then return a, b end
        if type(a) == "table" then
            local x, y = a.x or a[1], a.y or a[2]
            if fin(x) and fin(y) then return x, y end
        end
        if type(a) == "string" then
            local x, y = string.match(a, "([%-%d%.eE]+)%s*,%s*([%-%d%.eE]+)")
            x, y = tonumber(x), tonumber(y)
            if fin(x) and fin(y) then return x, y end
        end
        return 0, 0
    end
    local DO = {
        mount = function() K.mountPressed() end,
        jump = function() K.jump() end,
        gallop = function()
            S.gallop = not S.gallop
            playCues(S.gallop and CONFIG.CUE_NEIGH or CONFIG.CUE_SNORT)
            log("[Horse] " .. (S.gallop and "GALLOP: full stick is a gallop" or "TROT: full stick is a trot"))
        end,
        kick = function() K.startKick() end,
        rear = function() K.startRear() end,
        reset = function() K.resetAll() end,
    }
    function K.readButtons()
        padElements()
        local n = seqLen(CONFIG.BUTTON_ORDER)
        for i = 1 + S.frame % 2, n, 2 do
            if pressed(i) and S.H then DO[CONFIG.BUTTON_ORDER[i]]() end
        end
        -- the stick: left and right walks it (further = faster), pushed up it jumps
        if S.frame % 2 == 0 then
            S.joyX, S.joyY = 0, 0
            if PAD.joy then
                local x, y = vec2(padValue(PAD.joy, "Joystick Direction"))
                x, y = clamp(x or 0, -1, 1), clamp(y or 0, -1, 1)
                if sqrt(x * x + y * y) >= CONFIG.JOY_DEAD then S.joyX, S.joyY, S.padT = x, y, S.t end
            end
        end
    end
end

---------------------------------------------------------------------
-- 16. MAIN LOOP: every system in its own pcall, so one failing part never stops the rest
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
            log("[Horse][error] " .. name .. " (" .. E.n .. "x): " .. tostring(err))
        end
    end
end
-- THE GOVERNOR: once a second it looks at how many ticks really came. If the game cannot keep up, the effects get less of the
-- budget, step by step; after ten good seconds they get a step back. The horse, its rider and your buttons are never cut.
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
            log(string.format("[Horse] the game is slow (%.0f of %d ticks a second): fewer effects, step %d", rate, CONFIG.TICKS, GOV.level))
        end
    elseif rate < CONFIG.TICKS * 0.9 then GOV.badT = S.t
    elseif GOV.level > 0 and S.t - GOV.badT > 10 then
        GOV.level, GOV.badT = GOV.level - 1, S.t
    end
    BUD.max = CONFIG.CALL_BUDGET * (1 - CONFIG.GOVERNOR_STEP * GOV.level)
end
local OK1 = false
local function walkerStep() OK1 = K.walkerInit() ~= nil end
local function bindStep() OK1 = K.bindHorse() end
local function readStep() OK1 = K.walkerRead() end
local function tick()
    S.gov.calls = S.gov.calls + BUD.n
    if BUD.n > S.gov.peak then S.gov.peak = BUD.n end
    BUD.n = 0
    local t = now()
    local prev = S.t
    S.t = t or (S.t + 1 / CONFIG.TICKS)
    S.dt = clamp(S.t - prev, 0.001, 0.1)
    -- this run's own mark (with the clock in it: after a restart the random numbers can begin the same way)
    if not S.key then S.key = floor(S.t * 1000) .. "-" .. math.random(1, 1000000) end
    S.frame = S.frame + 1
    run("governor", K.governor)
    run("sprites", carrierScan)
    run("claims", refreshClaims)
    if not S.cscan.done then S.status = "finding its pictures"; return end
    OK1 = false; run("walker", walkerStep)
    if not OK1 then S.status = "its walker block is missing"; return end
    if not S.H then
        OK1 = false; run("bind", bindStep)
        S.status = "waiting for its pictures"
        return
    end
    OK1 = false; run("read", readStep)
    if not OK1 then return end
    S.status = "ready"
    run("fire watch", K.fireWatch)
    run("spare", K.spareStep)
    run("devices", K.untouchable)
    run("buttons", K.readButtons)
    run("triggers", K.trigStep)
    run("scan", K.scanStep)
    run("track", K.trackStep)
    run("finger", K.fingerStep)
    run("touch", K.touchStep)
    run("rider", K.riderEnsure)
    run("act", K.actStep)
    run("trample", K.trampleStep)
    run("move", K.moveStep)
    run("draw", K.drawHorse)
    run("ride", K.rideStep)
    run("hull", K.hullStep)
    run("effects", K.effectsStep)
    run("sound", updateSound)
end

function OnInit() log("[Horse] Horse loaded") end
function OnSpawned(requestId, entities, reason)
    local ok, err = pcall(function()
        K.arrived(requestId, seqLen(entities) > 0 and toEntity(entities[1]) or nil)
    end)
    if not ok then log("[Horse][error] OnSpawned: " .. tostring(err)) end
end
function OnTick()
    local ok, err = pcall(tick)
    if not ok then log("[Horse][error] tick: " .. tostring(err)) end
end
-- when the chip is stopped: the rider is let go (with its own look and size), the pictures are hidden, the sounds stop
local function teardown()
    pcall(function() if S.rider then K.release(0, 1, true) elseif S.off then K.offEnd() end end)
    pcall(function()
        for i = 1, seqLen(S.allCar) do pcall(sprHide, S.allCar[i]) end
        local cl = claims()
        for i = 1, seqLen(S.allCar) do cl[S.allCar[i].e._id] = nil end
        for v = 1, NVOICE do mact(devId(VOICE_INPUTS[v]), false) end
        S.act = nil
        if S.walker then setVel(S.walker.e, 0, 0) end
        for _, e in pairs(S.made) do ecall(e, "delete") end            -- (blocks made in the game do not stay behind)
    end)
end
function OnDestroy() teardown() end
function OnDeactivated() teardown() end
