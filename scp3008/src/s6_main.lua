
---------------------------------------------------------------------
-- 16. BUTTONS: read straight from the panel (one wire), like the Spider save does
---------------------------------------------------------------------
local PAD = { els = nil, order = nil, t = -99, dead = false }
local function padElements()
    if PAD.els and (next(PAD.els) or S.t - PAD.t < 3) then return end
    PAD.t, PAD.els, PAD.order = S.t, {}, {}
    local UI = uicontrol or UIControl
    local id = devId(CONFIG.PAD_INPUT)
    if not id or type(UI) ~= "table" or type(UI.getElements) ~= "function" then return end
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
                if string.find(t, "button", 1, true) then PAD.order[seqLen(PAD.order) + 1] = key end
            end
        end
    end
end
local function padValue(el, gate)
    local UI = uicontrol or UIControl
    local id = devId(CONFIG.PAD_INPUT)
    if PAD.dead or not el or not id or type(UI) ~= "table" or type(UI.getValue) ~= "function" then return nil end
    local ok, a, b = pcall(UI.getValue, id, el, gate)
    if not ok then PAD.dead = true; log("[3008] the panel cannot be read: buttons off"); return nil end
    return a, b
end
local function btn(gate)
    local el = PAD.els and PAD.els[string.upper(CONFIG.BUTTON_NAMES[gate] or gate)]
    if not el and PAD.order then
        for i, g in ipairs(CONFIG.BUTTON_ORDER) do if g == gate then el = PAD.order[i]; break end end
    end
    local v = padValue(el, "Button is down")
    local down = (fin(v) and v > 0.5) or v == true
    local was = S.buttons[gate] == true
    S.buttons[gate] = down
    return down and not was
end
local function readButtons()
    padElements()
    local pressed = {}
    for _, g in ipairs(CONFIG.BUTTON_ORDER) do pressed[g] = btn(g) end
    if pressed.reset then K.resetAll(); return end
    if pressed.lights then
        if S.night then lightsOn() else lightsOut() end
    end
    if pressed.daystaff then
        S.daystaff = not S.daystaff
        log("[3008] DAY STAFF " .. (S.daystaff and "on: by day the staff wander the aisles, peaceful unless attacked"
                                              or "off: the staff only come at night"))
        if not S.night then
            S.wave.nextT = S.t + 1
            if not S.daystaff then startDay() end
        end
    end
end

---------------------------------------------------------------------
-- 17. MAIN LOOP: every system in its own pcall, so one failing part never stops the rest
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
            log("[3008][error] " .. name .. " (" .. E.n .. "x): " .. tostring(err))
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
    if not S.cscan.done then S.status = "finding sprites"; return end
    if not S.staffBound then run("bind", K.bind) end
    S.status = "ready"
    run("buttons", readButtons)                    -- every tick, so even a quick tap is never missed
    run("floor", probeStep)
    run("clock", clockStep)
    run("triggers", trigStep)
    run("living", livingStep)
    run("waves", K.waveStep)
    run("staff", K.staffStep)
    run("bodies", K.corpseStep)
    run("bubbles", K.bubbleStep)
    run("night", nightStep)
    run("store", decoStep)
    if not over() then run("effects", effectsStep) end
    run("sound", updateSound)
end

function OnInit() log("[3008] SCP-3008 loaded (based on SCP-3008 by Mortos, SCP Wiki, CC BY-SA 3.0)") end
function OnTick()
    local ok, err = pcall(tick)
    if not ok then log("[3008][error] tick: " .. tostring(err)) end
end
local function teardown()
    pcall(function()
        for i = 1, seqLen(S.staff) do
            local P = S.staff[i]
            if P.active then pcall(K.despawn, P) end
        end
        for i = 1, seqLen(S.allCar) do pcall(sprHide, S.allCar[i]) end
        local cl = claims()
        for i = 1, seqLen(S.allCar) do cl[S.allCar[i].e._id] = nil end
        for v = 1, NVOICE do mact(devId(VOICE_INPUTS[v]), false) end
        S.deco = {}; S.decoFloor = nil; S.nightC = nil
    end)
end
function OnDestroy() teardown() end
function OnDeactivated() teardown() end
