---------------------------------------------------------------------
-- YOUR STAND'S POWERS  (this is the file you change for every new stand)
--
-- Every button power is one POWER{ ... }. Its id must also be in CONFIG.BUTTON_ORDER to get a button,
-- and its icon is textures/buttons/<id>.png (the builder draws a plain one if the picture is missing).
-- A power that is registered but not in BUTTON_ORDER can still be used by the AI through its roles.
-- The fields are explained above "POWER REGISTRY" in 5_base_b.lua.
--
-- Handy helpers you can use in your own powers (all already in the chip):
--   S.A.x, S.A.y        where the stand is          S.face   1 = facing right, -1 = left
--   S.user              its melon user (S.user.x, S.user.y), or nil
--   S.life.near, S.life.nearD   the nearest living body and how far it is (R.x, R.y, R.parts)
--   partsIn(x, y, halfW, halfH, max)   living body parts in a box -> list of {p, R, x, y}, count
--   hurt(part, damage)   push(part, vx, vy)   pushBody(R, vx, vy)   repel(x, y, radius, speed)
--   ringAt(x, y, life, size, col)   flashAt(x, y, size, col)   dustAt(x, y, n)   sparkAt(x, y, size)
--   bleed(x, y, n, dir)   kanjiAt(x, y, size, dir)   motesAt(x, y, n, col, spread, speed)
--   riftAt(x, y, life, height)   shardsAt(x, y, n, col, size)   shake(amount)
--   playCues({ "boom", "smash" })   the sounds in CONFIG.CUE
--   busy("why")          return this from start when the power cannot start now
--   S.cd.<name>          cooldown end times;  S.t  the time now
---------------------------------------------------------------------

-- the two moves every stand has (the AI also uses them on its own)
POWER{ id = "attack", label = "ATTACK", start = function() return startCombo() end, act = "jab", step = stepJab }
POWER{ id = "barrage", label = "BARRAGE", start = function() return startBarrage() end, act = "barrage", step = stepBarrage }
STEP.punch = stepPunch                              -- the heavy punch that ends every third combo

-- ready-made powers from 6_library.lua: delete a POWER line to drop that power
POWER{ id = "hop", label = "DIMENSION HOP", start = function(role) return LIB.startHop(role == "button" and nil or role) end,
       act = "hop", step = LIB.stepHop, ai = { chase = true, escape = true },
       ready = function() local L = S.life; return S.t >= S.cd.hop and L.nearD ~= nil and L.nearD <= CONFIG.HOP_RANGE end }
POWER{ id = "guard", label = "PHASE GUARD", start = function() return LIB.startGuard() end, tick = LIB.guardStep,
       stop = function() S.guard = nil end, shield = function() return S.guard ~= nil end,
       anim = function(P, t) if S.guard then animGuard(P, t); return true end end,
       ai = { defend = true }, ready = function() return S.t >= S.cd.guard end }
POWER{ id = "veil", label = "GOLDEN VEIL", start = function() return LIB.startVeil() end, tick = LIB.veilStep,
       stop = function() LIB.endVeil() end, shield = function() return S.veil ~= nil end,
       ai = { surrounded = true }, ready = function() return not S.veil and S.t >= S.cd.veil end }
-- PARALLEL COPY is ready too. To use it, add "copy" to CONFIG.BUTTON_ORDER (the panel fits 9 buttons):
POWER{ id = "copy", label = "PARALLEL COPY", start = function() return LIB.startCopy() end, act = "copy", step = LIB.stepCopy,
       tick = function() LIB.echoStep(); LIB.copiesStep() end, spawned = function(req, e) return LIB.copyArrived(req, e) end,
       stop = function(hard)
           LIB.echoGo()
           if hard then
               if S.echo then puppetHide(S.echo.P); S.echo.P.hidden = true; S.echo = nil end
               for i = 1, seqLen(S.copies) do LIB.destroyEnt(S.copies[i].e) end
               S.copies, S.copyReq = {}, {}
           end
       end,
       ai = { approach = true, extra = true },
       ready = function() local L = S.life; return not S.echo and S.t >= S.cd.copy and L.nearD ~= nil and L.nearD <= CONFIG.COPY_RANGE end }

---------------------------------------------------------------------
-- EXAMPLE OF A NEW POWER: SHOCKWAVE
-- The stand crouches, then slams the air: everything living around it is hurt and thrown out and up.
-- Copy this block to start your own power.
---------------------------------------------------------------------
do   -- a do-block keeps this power's locals out of the 200-local limit: wrap every new power like this
local SHOCK = {
    RADIUS   = 3.2,     -- metres around the stand
    DAMAGE   = 35,      -- health taken from every part it reaches
    PUSH     = 15,      -- how hard bodies are thrown outward
    LIFT     = 7,       -- ...and upward
    WIND     = 0.35,    -- seconds of crouching before the blast
    AFTER    = 0.35,    -- seconds it stays crouched after
    COOLDOWN = 6,
}
local function startShockwave()
    if S.act then return busy("busy with another move") end
    if S.t < (S.cd.shockwave or 0) then return busy("cooling down") end
    S.act = { kind = "shockwave", t0 = S.t, hit = false }
    S.cd.shockwave = S.t + SHOCK.COOLDOWN
    playCues(CONFIG.CUE_HEAVY_WIND)
    motesAt(S.A.x, S.A.y - 0.3, 6, CONFIG.GOLD, 0.9, 0.8)
    S.why = "shockwave"
    return true
end
local function stepShockwave(A)
    local age = S.t - A.t0
    animCrouch(S.P, clamp(age / SHOCK.WIND, 0, 1))
    if age < SHOCK.WIND then return end
    if not A.hit then
        A.hit = true
        local cx, cy = S.A.x, S.A.y - 0.4
        flashAt(cx, cy, 2.4, CONFIG.GOLD)
        ringAt(cx, cy, 0.45, SHOCK.RADIUS * 2, CONFIG.GOLD)
        ringAt(cx, cy, 0.7, SHOCK.RADIUS * 2.6, CONFIG.PURPLE)
        dustAt(cx, cy - 0.5, 8)
        shake(CONFIG.SHAKE_FINISH)
        playCues(CONFIG.CUE_HEAVY_HIT)
        local hits, n = partsIn(cx, cy, SHOCK.RADIUS, SHOCK.RADIUS, 40)
        local thrown = {}
        for i = 1, n do
            local h = hits[i]
            hurt(h.p, SHOCK.DAMAGE)
            if not thrown[h.R] then
                thrown[h.R] = true
                local side = (h.x >= cx) and 1 or -1
                pushBody(h.R, side * SHOCK.PUSH, SHOCK.LIFT)
                bleed(h.x, h.y, 2, side)
                kanjiAt(h.x, h.y + 0.5, 1.0, side)
            end
        end
        if n > 0 then sparkAt(cx, cy, 1.6) end
        log("[Stand] shockwave hit " .. n .. " parts")
        return
    end
    if age >= SHOCK.WIND + SHOCK.AFTER then S.act = nil end
end
POWER{ id = "shockwave", label = "SHOCKWAVE", start = startShockwave, act = "shockwave", step = stepShockwave,
       ai = { surrounded = true },
       ready = function() return not S.act and S.t >= (S.cd.shockwave or 0) end }
end
