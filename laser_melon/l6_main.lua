
---------------------------------------------------------------------
-- 15. BUTTONS AND THE STICK: read straight from the panel (one wire), like the Spider save does
---------------------------------------------------------------------
local PAD = { els = nil, order = nil, joy = nil, t = -99, dead = false }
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
                if string.upper(nm) == string.upper(CONFIG.JOY_NAME) then PAD.joy = key
                elseif string.find(t, "joy", 1, true) or string.find(t, "stick", 1, true) then PAD.joy = PAD.joy or key
                elseif string.find(t, "button", 1, true) then PAD.order[seqLen(PAD.order) + 1] = key end
            end
        end
    end
end
local function padValue(el, gate)
    local UI = uicontrol or UIControl
    local id = devId(CONFIG.PAD_INPUT)
    if PAD.dead or not el or not id or type(UI) ~= "table" or type(UI.getValue) ~= "function" then return nil end
    local ok, a, b = pcall(UI.getValue, id, el, gate)
    if not ok then PAD.dead = true; log("[Laser] the panel cannot be read: buttons off"); return nil end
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
local function readButtons()
    padElements()
    local pressed = {}
    for _, g in ipairs(CONFIG.BUTTON_ORDER) do pressed[g] = btn(g) end
    -- the stick aims the beam
    S.joyX, S.joyY = 0, 0
    if PAD.joy then
        local x, y = vec2(padValue(PAD.joy, "Joystick Direction"))
        x, y = clamp(x or 0, -1, 1), clamp(y or 0, -1, 1)
        if sqrt(x * x + y * y) >= CONFIG.JOY_DEAD then S.joyX, S.joyY, S.joyT = x, y, S.t end
    end
    local used = nil
    if pressed.reset then resetAll(); used = true end
    if pressed.turn then turn(); used = true end
    if pressed.laser then startLaser(); used = true end
    if used then log("[Laser] " .. tostring(S.why)) end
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
            log("[Laser][error] " .. name .. " (" .. E.n .. "x): " .. tostring(err))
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
    S.status = "ready"
    run("melon", melonEnsure)
    run("buttons", readButtons)                    -- every tick, so even a quick tap is never missed
    run("head", headStep)
    run("aim", aimStep)
    run("triggers", trigStep)
    run("laser", laserStep)
    run("dying", dyingStep)
    if not over() then run("effects", effectsStep) end
    run("sound", updateSound)
end

function OnInit() log("[Laser] Laser Melon loaded") end
function OnTick()
    local ok, err = pcall(tick)
    if not ok then log("[Laser][error] tick: " .. tostring(err)) end
end
local function teardown()
    pcall(function()
        for i = 1, seqLen(S.allCar) do pcall(sprHide, S.allCar[i]) end
        local cl = claims()
        for i = 1, seqLen(S.allCar) do cl[S.allCar[i].e._id] = nil end
        for v = 1, NVOICE do mact(devId(VOICE_INPUTS[v]), false) end
        local m = S.melon
        if m and m.hidden and isValid(m.head) then pcall(m.head.setVisible, m.head, 1) end
        S.laser = nil
    end)
end
function OnSpawned(requestId, entities, reason)
    local ok, err = pcall(function()
        local first = seqLen(entities) > 0 and toEntity(entities[1])
        if S.melonReq and not S.melon and first then bindMelon(first, "its melon is ready") end
    end)
    if not ok then log("[Laser][error] OnSpawned: " .. tostring(err)) end
end
function OnDestroy() teardown() end
function OnDeactivated() teardown() end
