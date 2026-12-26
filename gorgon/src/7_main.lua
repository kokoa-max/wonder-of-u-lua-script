---------------------------------------------------------------------
-- 15. THE BUTTON on your screen: two pictures at the same place, and only one of them is shown (TAKE OFF or PUT ON). Both do the same: they turn it round
---------------------------------------------------------------------
do
    local PAD = { t = -99, down = {} }
    local function ui() local U = uicontrol or UIControl; return type(U) == "table" and U or nil end
    local function elements(id)
        if PAD.els and (PAD.n > 0 or S.t - PAD.t < 3) then return end
        PAD.t, PAD.els, PAD.n = S.t, {}, 0
        local U = ui()
        if not (U and type(U.getElements) == "function") then return end
        local ok, list = pcall(U.getElements, id)
        if not ok or type(list) ~= "table" then return end
        for i = 1, min(seqLen(list), 32) do             -- (each one is told as "name|kind|number")
            local v = list[i]
            if type(v) == "string" then
                local nm, _, eid = string.match(v, "^([^|]*)|([^|]*)|([^|]*)")
                if nm then PAD.els[string.upper(nm)] = (eid and eid ~= "") and eid or nm; PAD.n = PAD.n + 1 end
            end
        end
        if not PAD.told then PAD.told = true; log("[Gorgon] your panel: " .. PAD.n .. " buttons found") end
    end
    local function pressed(id, name)
        local el, U = PAD.els and PAD.els[name], ui()
        if not el or not U or type(U.getValue) ~= "function" then return false end
        BUD.n = BUD.n + 1
        local ok, v = pcall(U.getValue, id, el, "Button is down")
        local down = ok and yes(v)
        local was = PAD.down[name]
        PAD.down[name] = down
        return down and was == false                    -- (a finger that is already there when the chip starts does not count)
    end
    function K.buttons()
        local id = devId(CONFIG.PAD_INPUT)
        if not id then return end
        S.own[id] = true
        elements(id)
        local a, b = pressed(id, CONFIG.BUTTON_NAMES.off), pressed(id, CONFIG.BUTTON_NAMES.on)
        if not (a or b) then return end
        if S.lost then K.askMelon(); return end
        S.want = 1 - S.want
        log("[Gorgon] " .. (S.want == 1 and "the bandage comes off: do not look into his eyes" or "the bandage goes on again"))
    end
    -- which of the two is shown: two outputs of the chip, wired to "Element shown" (the game hands out new, empty outputs for each tick, so they are written in every one)
    local function tell(bare)
        outputs.num.show_off = bare and 0 or 1
        outputs.num.show_on = bare and 1 or 0
    end
    local bad = 0
    function K.show()
        if bad >= 5 and S.pic % 60 ~= 1 then return end -- (it did not work: from now on it only tries again once a second; then you see both buttons, and both of them work)
        local ok, why = pcall(tell, S.want == 1)
        if ok then bad = 0; return end
        bad = bad + 1
        if bad == 1 then log("[Gorgon] the buttons on the screen cannot change: " .. tostring(why)) end
    end
end

---------------------------------------------------------------------
-- 16. HIS CHIP DOES NOT BURN: a burnt chip would stop everything, so it is felt now and then and cooled
---------------------------------------------------------------------
do
    local F = { t = 0, holdT = 0 }
    function K.fireWatch()
        if S.t < F.t then return end
        F.t = S.t + 0.33
        local id = devId(CONFIG.CHIP_INPUT)
        if not id then return end
        local e = ent(id)
        if S.t >= F.holdT then F.holdT = S.t + 2; call(e, "freeze", 1); call(e, "setCollisionEnabled", 0) end
        local t = call(e, "getTemperature")
        if not F.temp then F.temp = (fin(t) and t > -30 and t < 60) and t or CONFIG.BODY_TEMP end
        local hot = fin(t) and t > F.temp + CONFIG.FIRE_HOT
        if not hot then hot = yes(call(e, "isOnFire")) end
        if hot then call(e, "extinguish"); call(e, "setTemperature", F.temp) end
    end
end

---------------------------------------------------------------------
-- 17. MAIN LOOP: each system runs by itself, so one that fails never stops the rest
---------------------------------------------------------------------
local function run(name, f)
    local ok, err = pcall(f)
    if ok then return end
    local q = S.err[name]
    if not q then q = { n = 0, t = -99 }; S.err[name] = q end
    q.n = q.n + 1
    if S.t - q.t >= 5 then q.t = S.t; log("[Gorgon][error] " .. name .. " (" .. q.n .. "x): " .. tostring(err)) end
end
-- one piece of work for each picture the game draws. Several ticks fall into the same picture: the game's clock stands still meanwhile, and such a tick has nothing new to show.
-- Should the clock never move at all, the script counts its own ticks (and goes back to the game's clock as soon as that one runs)
local CLOCK = { own = 0 }
-- WHEN THE GAME HOLDS THE CHIP UP (its MEMORY OVERLOAD window), whole parts of a second are missing between two pictures although the game itself goes on drawing. Twice in a few
-- seconds: from then on he does less by himself: his snakes move in larger steps and less often. Who looks into his eyes turns to stone all the same. After a quiet while he tries
-- it the full way again, at most twice
local HOLD = { n = 0, t = -99, back = 0, ft = -99 }
local function frames()
    if not (env and env.frameCount) then return nil end
    local ok, n = pcall(env.frameCount)
    return ok and type(n) == "number" and n or nil
end
local function heldUp(gap)
    if gap < CONFIG.EASY_GAP then
        if S.t - HOLD.ft >= 1 then HOLD.f, HOLD.p, HOLD.ft = frames(), S.pic, S.t end
        if S.easy > 0 and HOLD.back < 2 and S.t - HOLD.t > CONFIG.EASY_BACK then S.easy, HOLD.back, HOLD.t = 0, HOLD.back + 1, S.t; log("[Gorgon] his snakes move the full way again") end
        return
    end
    local n = frames()
    -- (so many pictures were drawn without him. Hardly any? Then the whole game stood still, for example while it loads something: not the chip's fault)
    local slow = n and HOLD.f and (n - HOLD.f) - (S.pic - HOLD.p) < 15 * gap + 4
    HOLD.f, HOLD.p, HOLD.ft = n, S.pic, S.t + gap
    if slow then return end
    HOLD.n = (S.t - HOLD.t < 6) and HOLD.n + 1 or 1
    HOLD.t = S.t
    S.n.held = S.n.held + 1
    if HOLD.n >= 2 and S.easy < seqLen(CONFIG.EASY) then
        S.easy = S.easy + 1
        log("[Gorgon] the game holds the chip up: his snakes take it easier now (" .. S.easy .. ")")
    end
end
local function speed()                                  -- the game's speed: below 1 in slow motion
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
            local q = CONFIG.EASY[S.easy]
            local least = q and q[2] or CONFIG.LEAST_TIME
            if S.key and g > S.t and g - S.t < least and g - S.t < least * speed() then return nil end
        end
        CLOCK.g, CLOCK.own = g, 0
        return g
    end
    if CLOCK.runs then return nil end
    CLOCK.own = CLOCK.own + 1
    if CLOCK.own < CONFIG.TICKS * 0.5 then return nil end
    return S.t + 1 / CONFIG.TICKS
end
local function tick()
    run("button pictures", K.show)
    local t = newPicture()
    if not t then return end
    if not S.key then S.key = tostring(math.random(1, 1000000000)); S.t = t - 1 / 60 end
    local dt = t - S.t
    if S.pic > 30 and dt > 0 then heldUp(dt) end
    if dt <= 0 or dt > 0.25 then dt = 1 / 60 end        -- (the clock was set back, or the game stood still for a while)
    S.dt, S.t, S.pic = min(dt, 0.05), t, S.pic + 1
    S.calls = S.calls + (BUD.n / (S.dt * 60) - S.calls) * 0.3   -- (the calls of the last few pictures, as if 60 were drawn a second)
    local busy = clamp((S.calls - CONFIG.BUSY[1]) / (CONFIG.BUSY[2] - CONFIG.BUSY[1]), 0, 1)
    local rough = CONFIG.EASY[S.easy] and CONFIG.EASY[S.easy][1] or 1
    for k = 1, 3 do OFF[k] = (CONFIG.SEND_CALM[k] + (CONFIG.SEND_BUSY[k] - CONFIG.SEND_CALM[k]) * busy) * rough end
    BUD.n = 0
    if S.pic % 6 == 1 then S.camX, S.camY = camPos() end
    run("pictures", K.pictures)
    run("melon", K.melon)
    run("button", K.buttons)
    run("body", K.body)
    run("stones", K.stones)
    run("mind", K.mind)
    run("coils", K.coils)
    run("snakes", K.snakes)
    run("head", K.head)
    run("effects", K.fxStep)
    run("looking round", K.scan)
    run("livings", K.watchAll)
    run("gaze", K.gaze)
    run("sound", K.sound)
    run("fire watch", K.fireWatch)
end
function OnInit() log("[Gorgon] " .. CONFIG.NAME .. " loaded: press " .. CONFIG.BUTTON_NAMES.off .. " and nobody may look into his eyes") end
function OnTick()
    local ok, err = pcall(tick)
    if not ok then log("[Gorgon][error] tick: " .. tostring(err)) end
end
function OnSpawned(requestId, entities, reason)
    local ok, err = pcall(function()
        if requestId ~= S.req then return end
        S.req = nil
        local id = seqLen(entities) > 0 and idOf(entities[1]) or nil
        if id then adopt(ent(id)) else log("[Gorgon] the melon did not come: " .. tostring(reason)) end
    end)
    if not ok then log("[Gorgon][error] OnSpawned: " .. tostring(err)) end
end
-- the chip is taken away or switched off: everything he has changed is put back
local function teardown()
    if S.over then return end
    S.over = true
    pcall(function() K.fxOff() end)
    pcall(function() K.alive() end)
    pcall(function() K.soundOff() end)
    pcall(function()
        local cl = common("gorgon_claims")
        for _, P in pairs(PIC) do
            for i = 1, seqLen(P) do
                local c = P[i]
                hide(c); cl[c.e._id] = nil
                if c.at or c.o < 0 then call(c.e, "setSortingLayer", "Default", c.o) end                                                    -- (the number by which the next script finds it)
            end
        end
    end)
    pcall(function()
        local R = S.melon
        if not R then return end
        local q = common("gorgon_wearers")[tostring(R.id)]
        if q then q.free = true end
    end)
end
function OnDestroy() teardown() end
function OnDeactivated() teardown() end
