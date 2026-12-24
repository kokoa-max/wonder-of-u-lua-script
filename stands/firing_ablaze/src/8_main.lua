---------------------------------------------------------------------
-- 20. BUTTONS AND THE STICK: read straight from the panel (one wire), like the Spider save does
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
    if not ok then PAD.dead = true; log("[Stand] the panel cannot be read: buttons off"); return nil end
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
    -- the stick: walking by hand (AUTO waits while you use it)
    S.joyX, S.joyY = 0, 0
    if PAD.joy then
        local x, y = vec2(padValue(PAD.joy, "Joystick Direction"))
        x, y = clamp(x or 0, -1, 1), clamp(fin(y) and y or 0, -1, 1)
        if abs(x) >= CONFIG.JOY_DEAD then S.joyX, S.joyT = x, S.t end
        if abs(y) >= CONFIG.JOY_DEAD then S.joyY, S.joyT = y, S.t end
    end
    if not (S.P and S.walker) then return end
    if pressed.reset then resetAll(); return end
    if pressed.stand then
        local okS, why = SYS.allow("stand")
        if okS then setOn(not S.on) else log("[Stand] STAND: " .. why) end
    end
    if not S.on or S.dead then return end
    if pressed.auto then
        S.auto = not S.auto
        ringAt(S.A.x, S.A.y - 0.2, 0.3, 1.2, S.auto and CONFIG.PINK or CONFIG.PURPLE)
        log("[Stand] AUTO " .. (S.auto and "on" or "off"))
    end
    for _, g in ipairs(CONFIG.BUTTON_ORDER) do
        local d = POWERS[g]
        local okA, whyA = true, nil
        if pressed[g] and d and d.start then okA, whyA = SYS.allow(g) end
        if pressed[g] and d and d.start and not okA then
            log("[Stand] " .. (d.label or g) .. ": " .. tostring(whyA))
        elseif pressed[g] and d and d.start then
            local ok, r = pcall(d.start, "button")
            if not ok then log("[Stand][error] " .. g .. ".start: " .. tostring(r))
            else log("[Stand] " .. (d.label or g) .. ": " .. tostring(r == false and S.why or "go")) end
        end
    end
end

---------------------------------------------------------------------
-- 21. MAIN LOOP: every system in its own pcall, so one failing part never stops the rest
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
            log("[Stand][error] " .. name .. " (" .. E.n .. "x): " .. tostring(err))
        end
    end
end
local function actStep()
    local A = S.act
    if not A then return end
    local f = STEP[A.kind]
    if f then f(A) else S.act = nil end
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
    -- like the working SCP saves: nothing else starts until every sprite has been found
    if not S.cscan.done then S.status = "loading " .. S.nCar .. "/" .. TOTAL_CAR; return end
    local have = false
    run("walker", function() have = walkerInit() ~= nil end)
    if have then run("body", function() have = bindBody() end) end
    if have and not S.EP then
        run("copy body", function()
            S.EP = bindPuppet("2")
            if S.EP then S.EP.hidden = true; log("[Stand] its copy's body is ready too") end
        end)
    end
    run("buttons", readButtons)                    -- every tick, so even a quick tap is never missed
    if not have then S.status = "waiting for the walker block"; return end
    S.status = S.on and "ready" or "away"
    local ok = false
    run("read", function() ok = walkerRead() end)
    run("user", FL.ensure)
    run("link", SYS.linkStep)
    run("inbox", SYS.inboxStep)
    run("summon", summonStep)
    if S.dead then
        run("death", SYS.deathStep)
        run("pose", function() posePuppet(S.P) end)
        run("aura", SYS.auraStep)
        run("publish", SYS.publish)
        run("status", SYS.statusStep)
        if not over() then run("effects", effectsStep) end
        run("sound", updateSound)
        return
    end
    if ok and S.on then
        run("triggers", trigStep)
        run("enemies", enemyStep)
        run("near", nearScan)
        run("look", lookStep)
        run("approach", SYS.pendingStep)
        run("ai", aiStep)
        run("combo", comboStep)
        run("power", actStep)
        run("anim", animStep)
        if not S.user then run("drive", function() walkerDrive((S.act or (S.queue or 0) > 0) and 0 or S.move) end) end
        run("place", function()
            if S.user then FL.place() else standPlace() end
            if S.act and S.act.lunge and fin(S.P.A.x) then S.P.A.x = S.P.A.x + S.face * S.act.lunge end
        end)
        run("separate", SYS.separate)
        run("threat hits", SYS.threatStep)
        run("steady", SYS.steadyStep)
        run("tint", SYS.tintStep)
        run("pose", function() posePuppet(S.P) end)
        for i = 1, seqLen(POWER_LIST) do
            local d = POWER_LIST[i]
            if d.tick then run(d.id, d.tick) end
        end
        run("strikers", strikeStep)
        run("shake", shakeStep)
    elseif ok then
        run("place", function() if S.user then FL.place() else standPlace() end end)
        run("pose", function() posePuppet(S.P) end)
    end
    run("aura", SYS.auraStep)
    run("target mark", SYS.markStep)
    run("publish", SYS.publish)
    run("status", SYS.statusStep)
    if not over() then run("effects", effectsStep) end
    run("sound", updateSound)
end

function OnInit() log("[Stand] " .. tostring(CONFIG.NAME) .. " loaded") end
function OnTick()
    local ok, err = pcall(tick)
    if not ok then log("[Stand][error] tick: " .. tostring(err)) end
end
function OnSpawned(requestId, entities, reason)
    local ok, err = pcall(function()
        local first = seqLen(entities) > 0 and toEntity(entities[1])
        if not POWERS_DO.spawned(requestId, first) and S.userReq and not S.user and first then FL.bind(first) end
    end)
    if not ok then log("[Stand][error] OnSpawned: " .. tostring(err)) end
end
local function teardown()
    pcall(function()
        if S.shake then pcall(camera.setPosition, S.shake.bx, S.shake.by); S.shake = nil end
        POWERS_DO.each("stop", true)
        if S.auraS then if S.auraS.c then give(S.auraS.c) end; if S.auraS.c2 then give(S.auraS.c2) end; S.auraS = nil end
        local W = SYS.world(); if S.key then W[S.key] = nil end
        for i = 1, seqLen(S.allCar) do pcall(sprHide, S.allCar[i]) end
        local cl = claims()
        for i = 1, seqLen(S.allCar) do cl[S.allCar[i].e._id] = nil end
        for v = 1, NVOICE do mact(devId(VOICE_INPUTS[v]), false) end
        pcall(walkerFreeze, true)
        S.act = nil
    end)
end
function OnDestroy() teardown() end
function OnDeactivated() teardown() end
