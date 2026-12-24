import sys; sys.path.insert(0, '/tmp/claude-0/s/411227670288/scratchpad/yoru/y2')
from ed import rep
rep('1_config.lua', [
('''and stops when you let go; flick it up to jump
''', '''and stops when you let go
'''),
('''    JUMP      jump
''', '''    JUMP      jump. Only this button makes him jump, he never does it by himself
'''),
('''    JOY_NAME        = "MOVE", JOY_DEAD = 0.18, JOY_UP = 0.75,
''', '''    WALK_LEAST      = 1.35,             -- the joystick is only pushed a little: this speed (any slower, and the friction of the floor would hold him)
    JOY_NAME        = "MOVE", JOY_DEAD = 0.18,
    JOY_FLAT        = 0.4,              -- the joystick pulled down or up: he only walks when it points at least so much to the side for that
    JOY_JUMP        = false, JOY_UP = 0.75,     -- true: the joystick pushed up makes him jump too, not only the JUMP button
    JOY_STALE       = 0.6,              -- (only if the game does not tell whether your thumb is on the joystick: the very same value for so long means it is not)
'''),
('''    STUCK_HOP       = 5.0,
''', '''    STUCK_STEP      = 1.7, STUCK_TRIES = 2,     -- something low is in his way and he does not get on: a push upwards (metres a second: 1.7 lifts him a hand's breadth), so often at most
'''),
])
rep('4_carrier.lua', [
('stillT = 0, lvy = vy, lvx = vx, stood = 0, hops = 0, hotT = -99 }', 'stillT = 0, lvy = vy, lvx = vx, stood = 0, way = 0, tries = 0, triedX = x, stepT = -9, hotT = -99 }'),
('''    S.air = abs(W.vy) > 1.2 or S.t - S.jumpT < 0.25 or (S.air and W.fallT ~= nil and S.t - W.fallT < 0.06)
''', '''    S.air = abs(W.vy) > 1.2 or S.t - S.jumpT < 0.25 or (S.air and W.fallT ~= nil and S.t - W.fallT < 0.06)
    if S.air and S.t - W.stepT < 0.40 and S.t - S.jumpT > 0.6 and W.vy > -2.2 then S.air = false end     -- (a step over something low is no jump)
'''),
('''-- the sideways speed it wants (the floor and gravity do the rest); a small hop when it is stuck
''', '''-- the sideways speed it wants (the floor and gravity do the rest). HE NEVER JUMPS BY HIMSELF: when he wants to go on and does not get forward, something is in his way. Then he is
-- lifted a hand's breadth, STUCK_TRIES times at most. If that does not help either, he just stands there until he wants to go somewhere else
'''),
('''    if abs(want) > 0.5 and W.lastX and abs(W.x - W.lastX) < 0.004 then
        W.stillT = W.stillT + S.dt
        if W.stillT > 0.5 and abs(W.vy) < 0.3 then
            W.stillT = 0; nvy = CONFIG.STUCK_HOP; S.stuckHops = (S.stuckHops or 0) + 1
            W.hops = W.hops + 1
            if W.hops % 3 == 0 then wake(W.e) end            -- (three hops and still there: it may have been frozen)
        end
    else W.stillT, W.hops = 0, 0 end
    W.lastX = W.x
''', '''    local way = (want > 0.5) and 1 or (want < -0.5) and -1 or 0
    if way ~= W.way then W.way, W.tries, W.stillT, W.triedX = way, 0, 0, W.x end
    if way ~= 0 and W.lastX and abs(W.x - W.lastX) < 0.004 then
        W.stillT = W.stillT + S.dt
        if W.stillT > 0.5 and abs(W.vy) < 0.3 then
            W.stillT, W.tries = 0, W.tries + 1
            if W.tries <= CONFIG.STUCK_TRIES then nvy, W.stepT = CONFIG.STUCK_STEP, S.t; S.steps = (S.steps or 0) + 1
            elseif W.tries % 4 == 3 then wake(W.e) end      -- (still there: it may have been frozen)
        end
    else
        W.stillT = 0
        if abs(W.x - W.triedX) > 0.5 then W.tries, W.triedX = 0, W.x end
    end
    W.lastX = W.x
'''),
])
rep('7_world.lua', [
('''function K.stick()
    local a, b = K.padValue(PAD.joy, "Joystick Direction")
''', '''local function stickValue()
    local a, b = K.padValue(PAD.joy, "Joystick Direction")
'''),
('''        x, y = tonumber(x), tonumber(y)
        if fin(x) and fin(y) then return x, y end
    end
    return 0, 0
end
''', '''        x, y = tonumber(x), tonumber(y)
        if fin(x) and fin(y) then return x, y end
    end
    return 0, 0
end
-- IS YOUR THUMB ON IT? When you let go, the stick on the screen jumps back to the middle, but the game goes on telling the last direction (seen in the real game: he walked on for
-- eight seconds). So it only counts while (1) the stick itself says that it is held, and (2) a finger is down that came down on a stick or a button. Each of the two is only believed
-- once it has been seen working; if neither can be had, (3) the very same value for JOY_STALE seconds means that it was let go
do
    local Th = { x = 0, y = 0, same = 0, seen = false, off = false, lies = 0, good = 0, bad = 0, on = false }
    S.thumb = Th
    local function held(v) return v == true or (fin(v) and v > 0.5) end
    local function finger()                                 -- true: there is such a finger, false: there is none, nil: the game does not tell
        local I = input
        if type(I) ~= "table" or type(I.touchCount) ~= "function" then return nil end
        BUD.n = BUD.n + 1
        local ok, n = pcall(I.touchCount)
        if not ok or not fin(n) then return nil end
        if n < 1 then                                       -- (a mouse is no finger)
            if type(I.pointerDown) ~= "function" then return nil end
            BUD.n = BUD.n + 1
            local ok2, d = pcall(I.pointerDown)
            return ok2 and held(d)
        end
        if type(I.touchStartedOverUI) ~= "function" then return true end
        for i = 1, min(n, 5) do
            BUD.n = BUD.n + 1
            local ok2, u = pcall(I.touchStartedOverUI, i)
            if not ok2 or held(u) then return true end
        end
        return false
    end
    function K.stick()
        local x, y = stickValue()
        if x == 0 and y == 0 then
            Th.x, Th.y, Th.same, Th.on = 0, 0, 0, false
            if not Th.off and S.frame % 40 == 9 then local a = K.padValue(PAD.joy, "Joystick Activation"); Th.off = fin(a) and a < 0.5 or a == false end
            return 0, 0
        end
        local moves = abs(x - Th.x) + abs(y - Th.y) > 0.002
        Th.x, Th.y = x, y
        Th.same = moves and 0 or Th.same + S.dt
        Th.on = false
        local a, on = K.padValue(PAD.joy, "Joystick Activation"), false
        if held(a) then on, Th.seen, Th.lies = true, true, 0
        else
            if fin(a) or a == false then Th.off = true end
            if Th.seen then
                if moves then Th.lies = Th.lies + 1 end     -- (it moves and says that nobody holds it: that is not to be believed)
                if Th.lies < 8 then return 0, 0 end
            end
        end
        local f = finger()
        if moves and f ~= nil then if f then Th.good = min(Th.good + 1, 200) else Th.bad = min(Th.bad + 1, 200) end end
        local sure = Th.good > 5 and Th.bad * 8 < Th.good
        if f == false and sure then return 0, 0 end
        if Th.same > CONFIG.JOY_STALE and not (on and Th.off) and not (f and sure) then return 0, 0 end
        Th.on = true
        return x, y
    end
end
'''),
])
rep('8_moves.lua', [
('''            if abs(jx) > CONFIG.JOY_DEAD then
                local f = (jx > 0) and 1 or -1
''', '''            if abs(jx) > max(CONFIG.JOY_DEAD, CONFIG.JOY_FLAT * abs(jy)) then
                local f = (jx > 0) and 1 or -1
'''),
('else v = lerp(0.6, CONFIG.WALK_SPEED, p) end', 'else v = lerp(CONFIG.WALK_LEAST, CONFIG.WALK_SPEED, p) end'),
('if B.jump or (jy > CONFIG.JOY_UP and not S.stickUp) then K.jump() end', 'if B.jump or (CONFIG.JOY_JUMP and jy > CONFIG.JOY_UP and not S.stickUp) then K.jump() end'),
])
