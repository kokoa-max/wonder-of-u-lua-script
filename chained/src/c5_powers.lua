
---------------------------------------------------------------------
-- 10. ITS SPRITES: the body textures, two chains of links and the two hands
---------------------------------------------------------------------
local function bindSprites()
    if S.skin then return true end
    local skin = {}
    for i = 1, seqLen(CONFIG.SKIN) do
        local k = CONFIG.SKIN[i].kind
        skin[k] = take(k)
    end
    S.skin = skin
    for _, side in ipairs({ "F", "B" }) do
        local links = {}
        for i = 1, CONFIG.N_LINK do
            local a, b = take("linkA" .. side), take("linkB" .. side)
            if a then links[seqLen(links) + 1] = a end
            if b then links[seqLen(links) + 1] = b end
        end
        S.hands[side] = { side = side, st = "idle", t0 = 0, links = links, n = 0, car = take("hand" .. side),
                          al = 0, k = 0.3 }
    end
    return true
end

---------------------------------------------------------------------
-- 11. DAMAGE IT TAKES: it is a real living. It feels only part of every hit (TOUGHNESS) and remembers
--     who was close when it was hurt.
---------------------------------------------------------------------
local function grudgeNear(r)
    local L = S.life
    if L.near and L.nearD and L.nearD < (r or 3.2) then
        S.grudge[L.near.rid] = S.t + CONFIG.GRUDGE_TIME
        if not S.target then S.target = L.near end
    end
end
local function damageStep()
    local m = S.melon
    if not m or S.dead then return end
    local n = seqLen(m.parts)
    for _ = 1, min(4, n) do
        S.hpI = (S.hpI or 0) % n + 1
        local p = m.parts[S.hpI]
        local h = call(p, "getHealth")
        local seen = S.hpSeen[p._id]
        if fin(h) then
            if seen and h < seen - 0.01 then
                local loss = seen - h
                local back = loss * (1 - clamp(CONFIG.TOUGHNESS, 0, 1))
                if h > 0 and back > 0 then h = h + back; BUD.n = BUD.n + 1; pcall(p.setHealth, p, h) end
                S.taken = S.taken + (loss - back)
                if S.t - S.hurtT > 0.4 then playCues(CONFIG.CUE_HURT) end
                S.hurtT = S.t
                grudgeNear()
            end
            S.hpSeen[p._id] = h
        end
    end
end
-- dead: its head or chest has no health left, or the head is gone or torn off
local function deathStep()
    local m = S.melon
    if not m or S.dead or S.t < (S.deathT or 0) then return end
    S.deathT = S.t + 0.2
    local head, chest = m.byName.Head, m.byName.UpperBody or m.core
    local why
    if not (head and isValid(head)) then why = "its head is gone"
    else
        local hh, ch = call(head, "getHealth"), call(chest, "getHealth")
        if fin(hh) and hh <= 0 then why = "its head was destroyed"
        elseif fin(ch) and ch <= 0 then why = "its chest was destroyed"
        else
            local hx, hy = getPos(head); local cx, cy = getPos(chest)
            if hx and cx and sqrt((hx - cx) ^ 2 + (hy - cy) ^ 2) > 0.75 then why = "its head was torn off" end
        end
    end
    if not why then return end
    S.dead, S.deadT = true, S.t
    pcall(m.core.freezeRotation, m.core, 0)
    for _, H in pairs(S.hands) do
        if H.st ~= "idle" then H.st, H.t0 = "fade", S.t end
        if H.victim then H.victim = nil end
    end
    playCues(CONFIG.CUE_DEATH)
    log("[Wraith] destroyed: " .. why)
    local W = wraiths()
    if W and W[S.key] then W[S.key].dead = true end
end

---------------------------------------------------------------------
-- 12. FLOATING: the torso is held up at HOVER over the floor and glides; the legs only hang
---------------------------------------------------------------------
local UPRIGHT_PARTS = { "Head", "UpperBody", "MiddleBody", "LowerBody" }
local function aiStep()
    if S.dead then S.target = nil; return end
    local L = S.life
    local ax = S.A.x
    if not fin(ax) then return end
    -- forget grudges that ran out or whose living is gone
    for rid, untilT in pairs(S.grudge) do
        if S.t > untilT or not L.roots[rid] then S.grudge[rid] = nil end
    end
    -- choose: first one it holds a grudge against, else (when HOSTILE) the nearest one close enough
    local T = S.target
    if T and (T.dead or not L.roots[T.rid] or not T.d or T.d > CONFIG.SIGHT) then T = nil end
    local best, bd = nil, nil
    for rid in pairs(S.grudge) do
        local R = L.roots[rid]
        if R and not R.dead and R.d and R.d < CONFIG.SIGHT * 1.5 and (not bd or R.d < bd) then best, bd = R, R.d end
    end
    if best then T = best
    elseif not T and CONFIG.HOSTILE and L.near and L.nearD and L.nearD < CONFIG.AGGRO then T = L.near end
    if T ~= S.target then
        S.target = T
        if T then S.nextAtk = max(S.nextAtk, S.t + 0.4) end
    end
    if T and T.x then
        local dir = (T.x >= ax) and 1 or -1
        S.face = dir
        S.goalX = T.x - dir * CONFIG.KEEP_AWAY
    elseif CONFIG.WANDER then
        if not S.goalX or S.t > S.wanderT then
            S.wanderT = S.t + rand(3, 6.5)
            S.goalX = (S.home or ax) + rand(-CONFIG.WANDER_RANGE, CONFIG.WANDER_RANGE)
        end
        if abs(S.goalX - ax) > 0.3 then S.face = (S.goalX > ax) and 1 or -1 end
    else
        S.goalX = ax
    end
end
local function floatStep()
    local m = S.melon
    if not m then return end
    local x, y = getPos(m.core)
    if not x then return end
    S.A.x, S.A.y = x, y
    if S.dead then return end
    -- sideways: glide toward the goal, slowing down as it gets there
    local want = 0
    if S.goalX then want = clamp((S.goalX - x) * 1.2, -CONFIG.DRIFT_SPEED, CONFIG.DRIFT_SPEED) end
    local dv = want - S.vx
    local step = CONFIG.DRIFT_ACCEL * S.dt
    S.vx = S.vx + clamp(dv, -step, step)
    -- up and down: a spring to its floating height, with a slow bob
    local vy = 0
    if S.floor then
        local goalY = S.floor + CONFIG.HOVER + CONFIG.BOB * sin(S.t * CONFIG.BOB_SPEED)
        vy = clamp((goalY - y) * CONFIG.HOLD, -CONFIG.MAX_RISE, CONFIG.MAX_RISE)
            + CONFIG.BOB * CONFIG.BOB_SPEED * cos(S.t * CONFIG.BOB_SPEED)
    else
        local _, oy = getVel(m.core)
        vy = max(oy, -2)            -- no floor known yet: sink slowly until the floor finder lands
    end
    for i = 1, seqLen(UPRIGHT_PARTS) do
        local p = m.byName[UPRIGHT_PARTS[i]]
        if p then
            setVel(p, S.vx, vy)
            if p ~= m.core then
                local a = getAngle(p)
                if a > 180 then a = a - 360 end
                BUD.n = BUD.n + 1
                pcall(p.setAngularVelocity, p, clamp(-a * CONFIG.UPRIGHT, -400, 400))
            end
        end
    end
    if S.frame % 30 == 0 then pcall(m.core.setAngle, m.core, 0) end
end

---------------------------------------------------------------------
-- 13. THE CHAINS AND THE HANDS
--     A chain runs from the torso to the foot on its side. To attack, a hand forms at the chain's end,
--     rises beside the wraith and flies at the target (the chain pulls taut behind it), rakes or grabs,
--     comes back and falls apart again; then the chain hangs back down to the foot.
---------------------------------------------------------------------
local function lerp(a, b, k) return a + (b - a) * k end
local function ease(k) k = clamp(k, 0, 1); return k * k * (3 - 2 * k) end
-- where a chain is fixed on the torso, and where it hangs to when no hand is out
local function chainStart(H)
    local m = S.melon
    local c = m.byName.UpperBody or m.core
    local x, y = getPos(c)
    if not x then return nil end
    local s = (H.side == "F") and 1 or -1
    return x + 0.07 * s * S.face, y - 0.03
end
local function chainRest(H, sx, sy)
    local f = S.melon.byName["Foot" .. H.side]
    local x, y
    if f then x, y = getPos(f) end
    if x then return x, y - 0.04 end
    return sx + 0.05 * S.face, sy - 1.1
end
local function armGone(H)
    local a = S.melon.byName["Arm" .. H.side]
    return a ~= nil and not isValid(a)
end
-- the wrist point beside the wraith where a hand forms and returns to
local function readyPoint(H, sx, sy)
    local s = (H.side == "F") and 1 or 0.6
    return sx + S.face * 0.55 * s, sy - 0.25 + ((H.side == "F") and 0 or 0.15)
end
-- clamp a point to the chain's reach from its start
local function inReach(sx, sy, x, y)
    local dx, dy = x - sx, y - sy
    local d = sqrt(dx * dx + dy * dy)
    if d > CONFIG.CHAIN_REACH then local k = CONFIG.CHAIN_REACH / d; return sx + dx * k, sy + dy * k end
    return x, y
end
local function handLen() return (CONFIG.HAND_TIP[2] - CONFIG.HAND_PIN[2]) * CONFIG.PX * CONFIG.HAND_SIZE end

local function startAttack(H, T)
    local p = T.parts[1]
    -- aim at a random part of the target that is still there
    for _ = 1, 3 do
        local q = T.parts[math.random(1, max(1, min(seqLen(T.parts), CONFIG.MAX_PARTS)))]
        if q and isValid(q) then p = q; break end
    end
    H.st, H.t0, H.T, H.aim = "form", S.t, T, p
    H.grab = math.random() < CONFIG.GRAB_CHANCE
    S.nextAtk = S.t + CONFIG.FORM_TIME + rand(CONFIG.COOLDOWN[1], CONFIG.COOLDOWN[2])
    playCues(CONFIG.CUE_FORM)
end
local function strike(H, tx, ty, dirx, diry)
    local hits, n = partsIn(tx, ty, CONFIG.HIT_BOX, CONFIG.HIT_BOX, CONFIG.SWIPE_PARTS)
    if n == 0 then return false end
    if H.grab then
        local h = hits[1]
        H.victim, H.vR, H.st, H.t0 = h.p, h.R, "grab", S.t
        H.gx, H.gy = H.x, H.y
        S.grabs = S.grabs + 1
        hurt(h.p, CONFIG.SWIPE_DAMAGE * 0.5)
        playCues(CONFIG.CUE_HIT)
        return true
    end
    for i = 1, n do
        local h = hits[i]
        hurt(h.p, CONFIG.SWIPE_DAMAGE)
        push(h.p, dirx * CONFIG.SWIPE_PUSH, diry * CONFIG.SWIPE_PUSH + 2)
    end
    S.swipes = S.swipes + 1
    playCues(CONFIG.CUE_HIT)
    return true
end
local function handStep(H)
    local m = S.melon
    local sx, sy = chainStart(H)
    if not sx then return end
    H.sx, H.sy = sx, sy
    if armGone(H) then
        H.gone, H.st, H.victim = true, "idle", nil
        return
    end
    local rx, ry = readyPoint(H, sx, sy)
    local fx, fy = chainRest(H, sx, sy)
    local k = S.t - H.t0
    local st = H.st
    if st == "idle" then
        H.x, H.y, H.al, H.k = fx, fy, 0, 0.3
        H.dx, H.dy = 0, -1
        return
    end
    if st == "form" then
        local q = ease(k / CONFIG.FORM_TIME)
        H.x, H.y = lerp(fx, rx, q), lerp(fy, ry, q)
        H.al, H.k = q, 0.3 + 0.7 * q
        H.dx, H.dy = lerp(0, S.face * 0.35, q), -1
        if k >= CONFIG.FORM_TIME then
            H.st, H.t0, H.fromX, H.fromY = "lunge", S.t, H.x, H.y
            playCues(CONFIG.CUE_LUNGE)
        end
    elseif st == "lunge" then
        -- fly the claw tips onto the target part (it is followed while it moves)
        local px, py = partPos(H.aim)
        if not px and H.T then px, py = H.T.x, H.T.y end
        if not px then H.st, H.t0 = "back", S.t; return end
        local dx, dy = px - H.fromX, py - H.fromY
        local d = max(0.01, sqrt(dx * dx + dy * dy))
        dx, dy = dx / d, dy / d
        local L = handLen() * 0.8
        local gx, gy = inReach(sx, sy, px - dx * L, py - dy * L)
        local q = ease(k / CONFIG.LUNGE_TIME)
        H.x, H.y = lerp(H.fromX, gx, q), lerp(H.fromY, gy, q)
        H.dx, H.dy, H.al, H.k = dx, dy, 1, 1
        if k >= CONFIG.LUNGE_TIME then
            local hit = strike(H, H.x + dx * L, H.y + dy * L, dx, dy)
            if H.st == "lunge" then H.st, H.t0 = "hold", S.t end
            H.missed = not hit
        end
    elseif st == "hold" then
        if k >= CONFIG.HOLD_TIME then H.st, H.t0, H.fromX, H.fromY = "back", S.t, H.x, H.y; playCues(CONFIG.CUE_BACK) end
    elseif st == "grab" then
        -- holds the victim, lifts it, squeezes, then slams it down
        local p = H.victim
        if not (p and isValid(p)) or S.dead then H.victim = nil; H.st, H.t0, H.fromX, H.fromY = "back", S.t, H.x, H.y; return end
        local q = ease(k / CONFIG.GRAB_TIME)
        local gx, gy = inReach(sx, sy, H.gx - S.face * 0.4 * q, H.gy + CONFIG.GRAB_LIFT * q)
        H.x, H.y = gx, gy
        H.dx, H.dy = lerp(H.dx, S.face * 0.3, 0.2), lerp(H.dy, -1, 0.2)
        local L = handLen() * 0.8
        local hx, hy = H.x + H.dx * L, H.y + H.dy * L
        local px, py = partPos(p)
        if px then
            setVel(p, clamp((hx - px) * 12, -14, 14), clamp((hy - py) * 12, -14, 14))
            local R = H.vR
            if R and R.core and R.core ~= p then
                local cx, cy = partPos(R.core)
                if cx then setVel(R.core, clamp((hx - cx) * 6, -10, 10), clamp((hy - 0.3 - cy) * 6, -10, 10)) end
            end
        end
        if S.frame % 6 == 0 then hurt(p, CONFIG.GRAB_SQUEEZE * 0.2) end
        if k >= CONFIG.GRAB_TIME then
            hurt(p, CONFIG.SLAM_DAMAGE)
            local R = H.vR
            if R then pushBody(R, S.face * 2, -CONFIG.SLAM_SPEED) else push(p, 0, -CONFIG.SLAM_SPEED) end
            playCues(CONFIG.CUE_SLAM)
            H.victim, H.vR = nil, nil
            H.st, H.t0, H.fromX, H.fromY = "back", S.t, H.x, H.y
        end
    elseif st == "back" then
        local q = ease(k / CONFIG.BACK_TIME)
        H.x, H.y = lerp(H.fromX, rx, q), lerp(H.fromY, ry, q)
        H.dx, H.dy = lerp(H.dx, S.face * 0.35, q), lerp(H.dy, -1, q)
        if k >= CONFIG.BACK_TIME then H.st, H.t0 = "fade", S.t end
    elseif st == "fade" then
        local q = ease(k / CONFIG.FADE_TIME)
        H.x, H.y = lerp(H.x, fx, q * 0.5), lerp(H.y, fy, q * 0.5)
        H.al, H.k = 1 - q, 1 - 0.6 * q
        if k >= CONFIG.FADE_TIME then H.st = "idle" end
    end
end
local function handsStep()
    if not S.melon then return end
    for _, side in ipairs({ "F", "B" }) do
        local H = S.hands[side]
        if H and not H.gone then handStep(H) end
    end
    -- start an attack: the free hand nearest to it; both can be out at close range
    local T = S.target
    if S.dead or not T or not T.d or S.t < S.nextAtk then return end
    if T.d > CONFIG.CHAIN_REACH + 0.6 then return end
    local F, B = S.hands.F, S.hands.B
    local free = nil
    if F and not F.gone and F.st == "idle" then free = F end
    if B and not B.gone and B.st == "idle" and (not free or (S.lastSide == "F")) then free = B end
    if free then S.lastSide = free.side; startAttack(free, T) end
end

-- the chain: links of your two textures, taking turns, along a curve that sags when slack
local function drawChain(H, r, g, b)
    local links = H.links
    local nL = seqLen(links)
    if H.gone or not H.sx then
        for i = 1, nL do sprHide(links[i]) end
        if H.car then sprHide(H.car) end
        return
    end
    local sx, sy, ex, ey = H.sx, H.sy, H.x, H.y
    local dx, dy = ex - sx, ey - sy
    local L = sqrt(dx * dx + dy * dy)
    local slack = (H.st == "idle" or H.st == "fade" or S.dead) and 1 or 0
    -- the middle of a slack chain hangs down and away, and sways a little
    local sag = CONFIG.CHAIN_SAG * slack * (0.5 + 0.5 * min(L, 2))
    local mx = (sx + ex) / 2 - S.face * sag * 0.35 + CONFIG.CHAIN_SWAY * sin(S.t * 1.9 + (H.side == "F" and 0 or 2))
    local my = (sy + ey) / 2 - sag
    local unit = 14.5 * CONFIG.PX
    local step = unit * CONFIG.LINK_STEP
    local n = clamp(floor(L / step + 0.5), 1, nL)
    local scale = max(1, (L / n) / step)            -- a long chain uses bigger links rather than gaps
    for i = 1, nL do
        local c = links[i]
        if i <= n then
            local t = (i - 0.5) / n
            local u = 1 - t
            local x = u * u * sx + 2 * u * t * mx + t * t * ex
            local y = u * u * sy + 2 * u * t * my + t * t * ey
            local tx = 2 * u * (mx - sx) + 2 * t * (ex - mx)
            local ty = 2 * u * (my - sy) + 2 * t * (ey - my)
            local a = math.deg(atan2(tx, -ty))
            local sz = CONFIG.TEX_PX[c.kind]
            local w, h = sz[1] * CONFIG.PX * scale, sz[2] * CONFIG.PX * scale
            sprScale(c, w / (sz[1] * TEXEL), h / (sz[2] * TEXEL))
            sprMove(c, x, y, a)
            sprColor(c, r, g, b, 1)
            sprShow(c)
        else
            sprHide(c)
        end
    end
    -- the hand
    local c = H.car
    if c then
        if H.al > 0.02 then
            local a = math.deg(atan2(H.dx or 0, -(H.dy or -1)))
            drawPinned(c, H.x, H.y, a, CONFIG.HAND_PIN[1], CONFIG.HAND_PIN[2], CONFIG.HAND_SIZE * H.k, r, g, b, H.al)
        else
            sprHide(c)
        end
    end
end
local function drawChains()
    if not S.melon then return end
    local r, g, b = tint()
    for _, side in ipairs({ "B", "F" }) do
        local H = S.hands[side]
        if H then drawChain(H, r, g, b) end
    end
end
