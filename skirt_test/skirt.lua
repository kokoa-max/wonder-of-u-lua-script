--[[
  SKIRT TEST for Melon Sandbox: clothing that the legs bend.

  WHAT IT DOES: it makes a melon and hangs a skirt on its waist. The skirt is real cloth to the script: strips side by side, each
  one a chain of short links. Every link has weight, the air holds it back, and it can never leave the link above it. The legs are
  inside: a leg that turns forward pushes the front of the skirt up and forward, a leg that turns back pushes the back of it, and
  the strips between are pulled along. When the leg goes down again the cloth falls back and swings.

  TRY IT: take a leg with your finger and turn it. Or let the melon walk (its own menu), throw it, or let it fall.

  The same cloth can hang on any body: a coat, a robe, a cape, the clothes of a character drawn by a script. Only the line it hangs
  from (WAIST_*) and the legs that push it have to be told to it.

  LIGHT ON THE GAME: about 30 pictures and at most CALL_BUDGET game calls a tick; a melon that stands still costs next to nothing.
]]
local CONFIG = {
    NAME            = "Skirt Test",
    TICKS           = 60,               -- how many times a second the cloth moves (the save is built with the same number)

    -- THE MELON THAT WEARS IT
    MELON_ALIAS     = "living_melon",   -- the game's own name for it
    MELON_AT        = { 0, 0.8 },       -- where it appears, from the middle of the screen
    MELON_TRIES     = 4, MELON_RETRY = 3,
    ARM_IN_FRONT    = true,             -- the near arm is drawn over the skirt, not behind it

    -- THE CLOTH
    STRIPS          = 6,                -- strips side by side, from the back to the front
    LINKS           = 5,                -- links of each strip, one under the other
    LINK_LEN        = 0.098,            -- how long a link is (5 of the melon's pixels)
    WAIST_Y         = 0.030,            -- where it hangs from: this far above the middle of the hips...
    WAIST_HALF      = 0.050,            -- ...and this far to the back and to the front
    FLARE           = 9,                -- degrees: how far the skirt opens towards its hem by itself
    GRAVITY         = 9.0,              -- its weight
    AIR             = 1.2,              -- how much the air holds it back when it moves slowly...
    AIR_FAST        = 2.4,              -- ...and how much more the faster it goes (this is what keeps cloth from whipping about)
    AIR_ALONG       = 0.75,             -- how much of the air round the body goes with it when it moves (1 = nothing trails behind)
    OPEN            = 0.125,            -- how far two strips can be apart at the hem before the pleats between them are pulled tight
    WIND            = 0.55,             -- a breath of wind, so it is never quite still
    HOLD            = 0.10,             -- how much the first link follows the lean of the hips (0..1)
    TOGETHER        = 0.30,             -- how much a strip follows the two beside it (0..1)
    EDGE            = 0.35,             -- how much of that pull reaches the front and the back edge
    SLACK           = 0.55,             -- a crumpled link is still this long (of its full length)
    STIFF           = 1.45,             -- two links that follow each other never fold closer than this (2 = no bend at all)
    ROUNDS          = 3,                -- how many times a tick the rules of the cloth are applied
    GRIP            = 0.45,             -- how much the ground holds cloth that lies on it (0..1)
    MAX_SPEED       = 8,

    -- THE LEGS INSIDE IT
    HIP_DOWN        = 0.072,            -- the hip joint, this far below the middle of the hips
    LEG_LEN         = 0.26,             -- hip to knee, and knee to ankle
    LEG_GAP         = 0.030,            -- the cloth's edge stays this far in front of (or behind) the middle of a leg
    LEG_LIMIT       = 155,              -- a leg turned further than this no longer takes the cloth with it
    RUB             = 0.30,             -- how much cloth that lies on a leg sticks to it (0..1)

    -- HOW IT IS DRAWN
    STRIP_W         = 0.098,            -- how wide a strip is (5 pixels); it gets wider when the skirt opens
    STRIP_OVER      = 1.22,             -- how much strips overlap when the skirt is wide open
    LINK_OVER       = 0.040,            -- how much longer a link is drawn than it is, so no gap shows where it bends
    SHADE           = { 0.80, 0.94, 1.06, 1.12, 1.02, 0.88 },   -- light on each strip, back to front
    BAND_Y          = 0.052, BAND_W = 0.215, BAND_H = 0.0587,
    ORD_CLOTH       = 12000,            -- drawing order of the first link (+10 for each next one)
    ORD_BAND        = 12900, ORD_ARM = 12950,
    TEX             = { cloth = { 20, 28 }, band = { 44, 12 } },   -- picture sizes in pixels

    -- THE GAME'S LIMITS
    CALL_BUDGET     = 110,
    SEND_POS = 0.004, SEND_ANG = 0.6, SEND_SCALE = 0.05,
    SCAN_PER_TICK   = 12,               -- how many things of the map it looks at in a tick while it looks for its pictures
    CHIP_INPUT      = "self_chip", BODY_TEMP = 22, FIRE_HOT = 25,
    EXPOSE_STATE    = false,            -- (for my tests)
}

---------------------------------------------------------------------
-- 1. SAFE HELPERS: every call to the game is counted, and none of them can stop the script
---------------------------------------------------------------------
local abs, sqrt, min, max, floor = math.abs, math.sqrt, math.min, math.max, math.floor
local cos, sin, pi = math.cos, math.sin, math.pi
local atan2 = math.atan2 or function(y, x) return math.atan(y, x) end
local log = print or function() end
local TEXEL = 1 / 51.1                  -- metres per picture pixel at scale 1
local BUD = { n = 0 }
local function clamp(v, a, b) if v ~= v then return a end if v < a then return a elseif v > b then return b end return v end
local function fin(v) return type(v) == "number" and v == v and v > -1e6 and v < 1e6 end
local function over() return BUD.n >= CONFIG.CALL_BUDGET end
local function call(e, method, ...)
    if e == nil then return nil end
    BUD.n = BUD.n + 1
    local f = e[method]
    if f == nil then return nil end
    local ok, a, b, c = pcall(f, e, ...)
    if not ok then return nil end
    return a, b, c
end
local function seqLen(t)
    if type(t) ~= "table" then return 0 end
    local n = 0
    while n < 512 and t[n + 1] ~= nil do n = n + 1 end
    return n
end
local ENT = {}
local function ent(id)
    local e = ENT[id]
    if e == nil then e = Entity(id); ENT[id] = e end
    return e
end
local function toEntity(v)
    if type(v) == "number" then
        if v == 0 or v ~= v then return nil end
        return ent(v)
    elseif type(v) == "table" and not v._nil and v._id ~= nil then return v end
    return nil
end
local function idOf(v)
    if type(v) == "number" then return v end
    if type(v) == "table" and v._id ~= nil and not v._nil then return v._id end
    return nil
end
local function isValid(e)
    local v = call(e, "isValid")
    return v == true or (type(v) == "number" and v ~= 0)
end
local function getPos(e)
    if e == nil then return nil end
    BUD.n = BUD.n + 1
    local ok, x, y = pcall(e.getPosition, e)
    if ok and fin(x) and fin(y) then return x, y end
    return nil
end
local function now()
    if env and env.time then
        local ok, t = pcall(env.time)
        if ok and fin(t) then return t end
    end
    return nil
end
local function camPos()
    if camera and camera.getPosition then
        local ok, a, b = pcall(camera.getPosition)
        if ok then
            if type(a) == "table" then a, b = a.x or a[1], a.y or a[2] end
            if fin(a) and fin(b) then return a, b end
        end
    end
    return 0, 0
end

local S = { t = 0, dt = 1 / 60, frame = 0, key = nil, runs = {}, err = {}, req = nil, tries = 0, askT = -99, melon = nil, near = false }
if CONFIG.EXPOSE_STATE then __skirt_state = S; __skirt_bud = BUD end

---------------------------------------------------------------------
-- 2. ITS PICTURES: hidden one-part things in the save, found by their drawing order. Each one is kept by one script only.
---------------------------------------------------------------------
local N, M = CONFIG.STRIPS, CONFIG.LINKS
local W = M + 1                         -- points of a strip: its waist point and the end of each link
local TOTAL = N * M + 1
local PIC, nPic = {}, 0                 -- PIC[1 .. N * M] = the links, strip by strip; PIC[TOTAL] = the waistband
local SCAN = { i = 0, passes = 0 }
local function claims()
    if type(shared) ~= "table" then return {} end
    if type(shared.skirt_claims) ~= "table" then shared.skirt_claims = {} end
    return shared.skirt_claims
end
local function tryPicture(v)
    local e = toEntity(v)
    if not e then return end
    local _, o = call(e, "getSortingLayer")
    if not fin(o) then return end
    o = floor(o + 0.5)
    local k
    if o == CONFIG.ORD_BAND then k = TOTAL
    elseif o >= CONFIG.ORD_CLOTH and o < CONFIG.ORD_CLOTH + N * M * 10 and (o - CONFIG.ORD_CLOTH) % 10 == 0 then k = (o - CONFIG.ORD_CLOTH) / 10 + 1 end
    if not k or PIC[k] then return end
    local cl = claims()
    local q = cl[e._id]
    if type(q) == "table" and q.key ~= S.key and abs(S.t - (q.t or -99)) < 2.5 then SCAN.busy = true; return end
    cl[e._id] = { key = S.key, t = S.t }
    PIC[k] = { e = e }; nPic = nPic + 1
    call(e, "setDraggable", 0); call(e, "freeze", 1); call(e, "setCollisionEnabled", 0); call(e, "setVisible", 0)
end
local function picturesStep()
    if SCAN.done then
        -- (its claims are renewed once a second)
        if S.t >= (SCAN.keepT or 0) then
            SCAN.keepT = S.t + 1
            local cl = claims()
            for k = 1, TOTAL do local c = PIC[k]; if c then local q = cl[c.e._id]; if q then q.key, q.t = S.key, S.t end end end
        end
        return
    end
    if not SCAN.list then
        if S.t < (SCAN.nextT or 0) then return end
        SCAN.nextT, SCAN.startT = S.t + 0.5, SCAN.startT or S.t
        local ok, l = false, nil
        if entity and entity.findAll then ok, l = pcall(entity.findAll) end
        if (not ok or type(l) ~= "table") and entity and entity.all_id then ok, l = pcall(entity.all_id) end
        if not ok or type(l) ~= "table" then SCAN.done = true; log("[Skirt] the game gives no list of things: no pictures"); return end
        SCAN.list, SCAN.i, SCAN.busy, SCAN.passes = l, 0, false, SCAN.passes + 1
    end
    for _ = 1, CONFIG.SCAN_PER_TICK do
        local v = SCAN.list[SCAN.i + 1]
        if v == nil or nPic >= TOTAL then break end
        SCAN.i = SCAN.i + 1
        pcall(tryPicture, v)
    end
    if nPic >= TOTAL or SCAN.list[SCAN.i + 1] == nil then
        SCAN.list = nil
        if nPic >= TOTAL or (SCAN.passes >= 2 and not SCAN.busy) or S.t - SCAN.startT > 6 then
            SCAN.done = true
            log("[Skirt] pictures ready: " .. nPic .. "/" .. TOTAL)
        end
    end
end
local function hide(c) if c and c.vis ~= false then c.vis = false; call(c.e, "setVisible", 0) end end
-- draws a picture w x h metres big at (x, y), turned a degrees; only what really changed is sent to the game
local function draw(c, px, x, y, a, w, h)
    if not (c and fin(x) and fin(y) and fin(a) and fin(w) and fin(h)) then return end
    if over() and c.vis then return end              -- (out of game calls: this one catches up in the next tick)
    local sx, sy = w / (px[1] * TEXEL), h / (px[2] * TEXEL)
    if c.sx == nil or abs(sx - c.sx) > abs(c.sx) * CONFIG.SEND_SCALE or abs(sy - c.sy) > abs(c.sy) * CONFIG.SEND_SCALE then
        c.sx, c.sy = sx, sy; call(c.e, "setScale", sx, sy)
    end
    if c.x == nil or abs(x - c.x) > CONFIG.SEND_POS or abs(y - c.y) > CONFIG.SEND_POS then c.x, c.y = x, y; call(c.e, "setPosition", x, y) end
    if c.a == nil or abs(a - c.a) > CONFIG.SEND_ANG then c.a = a; call(c.e, "setAngle", a) end
    if not c.vis then c.vis = true; call(c.e, "setVisible", 1) end
end

---------------------------------------------------------------------
-- 3. THE MELON: made once, its body parts are learnt by name, and where they are is read every tick
---------------------------------------------------------------------
local WANTED = { lowerbody = "waist", middlebody = "belly", legf = "thighF", lowerlegf = "shinF", legb = "thighB", lowerlegb = "shinB", armf = "armF", handf = "handF", footf = "footF", footb = "footB" }
local function wearers()
    if type(shared) ~= "table" then return {} end
    if type(shared.skirt_wearers) ~= "table" then shared.skirt_wearers = {} end
    return shared.skirt_wearers
end
local function learnParts(R)
    local seen, list, n = {}, { R.root }, 1
    seen[R.id] = true
    local i, found = 1, 0
    while i <= n and i <= 40 do
        local p = list[i]
        local nm = string.lower(tostring(call(p, "getName") or ""))
        local slot = WANTED[nm]
        if slot and not R[slot] then R[slot] = p; found = found + 1 end
        local ch = call(p, "getChildren")
        for q = 1, min(seqLen(ch), 16) do
            local id = idOf(ch[q])
            if id and id ~= 0 and id ~= -1 and not seen[id] then seen[id] = true; n = n + 1; list[n] = ent(id) end
        end
        i = i + 1
    end
    R.n = n
    return found
end
-- how big this melon is (they are not all the same height), from two parts that hang together
local function measure(R)
    local x1, y1 = getPos(R.waist); local x2, y2 = getPos(R.belly)
    if x1 and x2 then R.size = clamp(sqrt((x2 - x1) ^ 2 + (y2 - y1) ^ 2) / 0.176, 0.7, 1.5) end
end
-- which way it faces (1 = right, -1 = left): a mirrored melon has a negative size. If the game shows no such thing, its toes tell:
-- a foot sticks out to the front of its shin. One look can be wrong (a twisted ankle), so the looks are added up.
local function facing(R)
    local a, b = call(R.root, "getScale"), call(R.waist, "getScale")
    if (fin(a) and a < 0) or (fin(b) and b < 0) then R.face = -1; return end
    for i = 1, 2 do
        local shin, foot = (i == 1) and R.shinF or R.shinB, (i == 1) and R.footF or R.footB
        local x1, y1 = getPos(shin); local x2, y2 = getPos(foot)
        local t = x1 and x2 and call(shin, "getAngle")
        if fin(t) then
            t = t * pi / 180
            local dx, dy = x2 - x1, y2 - y1
            if dx * dx + dy * dy < 0.09 then R.toes = clamp((R.toes or 0) * 0.9 + (sin(t) * dy + cos(t) * dx) / R.size, -0.15, 0.15) end
        end
    end
    if R.toes and abs(R.toes) > 0.02 then R.face = (R.toes < 0) and -1 or 1 end
end
local function wear(e, sure)
    local r = idOf(call(e, "getRoot"))
    if not r or r == 0 or r == -1 then r = idOf(e) end
    if not r then return false end
    local R = { id = r, root = ent(r), size = 1, face = 1, t0 = S.t, lost = 0 }
    learnParts(R)
    if sure and not (R.waist and R.shinF and R.shinB) then return false end      -- (some other thing has its number now)
    S.melon, S.fresh = R, true
    log("[Skirt] the melon is there" .. (R.waist and "" or ": waiting for its body"))
    return true
end
local function melonStep()
    local R = S.melon
    if not R then
        if S.gone then return end
        if not S.adopted then                         -- the game started this script again: take its own melon back
            S.bornT = S.bornT or S.t
            local wait, list = false, wearers()
            for k, q in pairs(list) do
                if type(q) == "table" and q.key ~= S.key then
                    local age = S.t - (q.t or -99)
                    if q.free or age > 1.5 or age < 0 then      -- (nobody looks after it any more)
                        list[k] = nil
                        local e = ent(tonumber(k) or 0)
                        if isValid(e) and wear(e, true) then S.adopted = true; return end
                    else wait = true end                        -- (another skirt of the map, or its own from a moment ago)
                end
            end
            if wait and S.t - S.bornT < 2 then return end
            S.adopted = true
        end
        if S.t - S.askT < CONFIG.MELON_RETRY or S.tries >= CONFIG.MELON_TRIES or not (spawn and spawn.create) then return end
        S.askT, S.tries = S.t, S.tries + 1
        local x, y = camPos()
        BUD.n = BUD.n + 1
        local ok, id = pcall(spawn.create, CONFIG.MELON_ALIAS, x + CONFIG.MELON_AT[1], y + CONFIG.MELON_AT[2])
        if ok and id and id ~= 0 then S.req = id else log("[Skirt] the game did not make a melon: " .. tostring(id)) end
        return
    end
    -- (a melon that was just made can still be growing its parts)
    if not (R.waist and R.shinB and R.shinF) and S.t - R.t0 < 6 and S.t >= (R.moreT or 0) then R.moreT = S.t + 0.25; learnParts(R) end
    if not R.waist then return end
    if S.frame % 30 == 0 then
        R.there = isValid(R.waist)
        facing(R)
        if S.t - R.t0 < 4 then measure(R) end
        local w = wearers(); local k = tostring(R.id)
        local q = w[k]; if type(q) ~= "table" then q = {}; w[k] = q end
        q.key, q.t, q.free = S.key, S.t, nil
        if CONFIG.ARM_IN_FRONT and not R.armUp and R.armF and R.handF then
            R.armUp = true
            for i = 1, 2 do
                local p = (i == 1) and R.armF or R.handF
                local l, o = call(p, "getSortingLayer")
                if fin(o) then if i == 1 then R.armO, R.armL = o, l else R.handO, R.handL = o, l end; call(p, "setSortingLayer", l, CONFIG.ORD_ARM + i) end
            end
        end
    end
end
-- where the hips and the legs are now: B.x, B.y = the middle of the hips, (B.ux, B.uy) = the way up its body
local B = { ok = false, vx = 0, vy = 0, mx = 0, my = 0 }
local LEG = { { on = false }, { on = false } }
local function readLeg(L, thigh, shin, hx, hy, s, face)
    L.on, L.low = false, false
    local tx, ty = getPos(thigh)
    if not tx then return end
    local dx, dy = tx - hx, ty - hy
    local d = sqrt(dx * dx + dy * dy)
    local len = CONFIG.LEG_LEN * s
    if d < 0.03 or d > len then return end            -- (torn off, or not a leg any more)
    dx, dy = dx / d, dy / d
    L.x1, L.y1, L.dx, L.dy, L.len = hx, hy, dx, dy, len
    L.x2, L.y2 = hx + dx * len, hy + dy * len          -- its knee
    -- how far it is turned from hanging straight down its body, forward = plus
    local down, fwd = -(dx * B.ux + dy * B.uy), (dx * B.uy - dy * B.ux) * face
    L.turn = math.deg(atan2(fwd, down))
    local lim = CONFIG.LEG_LIMIT
    if L.off then lim = lim - 15 end
    L.off = abs(L.turn) > lim
    L.on = not L.off
    local sx, sy = getPos(shin)
    if not sx then return end
    dx, dy = sx - L.x2, sy - L.y2
    d = sqrt(dx * dx + dy * dy)
    if d < 0.03 or d > len then return end
    L.low, L.ex, L.ey = true, dx / d, dy / d
    L.x3, L.y3 = L.x2 + L.ex * len, L.y2 + L.ey * len  -- its ankle
end
local function readBody()
    local R = S.melon
    B.ok = false
    if not (R and R.waist) or R.there == false then
        if R and R.there == false then
            R.lost = R.lost + 1
            if R.lost > 3 then S.melon, S.gone = nil, true; log("[Skirt] its melon is gone") end
        end
        return
    end
    R.lost = 0
    local x, y = getPos(R.waist)
    if not x then return end
    local s = R.size
    local bx, by = getPos(R.belly)
    local ux, uy = 0, 1
    local d = bx and sqrt((bx - x) ^ 2 + (by - y) ^ 2) or 0
    if d > 0.05 and d < 0.4 * s then ux, uy = (bx - x) / d, (by - y) / d
    else
        local a = call(R.waist, "getAngle")            -- (its belly is gone: the turn of the hips will do)
        if fin(a) then ux, uy = -sin(a * pi / 180), cos(a * pi / 180) end
    end
    B.vx, B.vy = 0, 0
    if B.x then
        local mx, my = x - B.x, y - B.y
        if abs(mx) > 0.6 or abs(my) > 0.6 then S.jx, S.jy = mx, my                                -- (put somewhere else in one go)
        else B.vx, B.vy = mx / S.dt, my / S.dt end
    end
    B.x, B.y, B.ux, B.uy, B.s, B.face, B.ok = x, y, ux, uy, s, R.face, true
    local hx, hy = x - ux * CONFIG.HIP_DOWN * s, y - uy * CONFIG.HIP_DOWN * s
    readLeg(LEG[1], R.thighF, R.shinF, hx, hy, s, R.face)
    readLeg(LEG[2], R.thighB, R.shinB, hx, hy, s, R.face)
    -- where the ground is (the script cannot ask the game): the lowest place its body reached round here. A melon that lies still
    -- lies on something, so then it is right under its body.
    local low = y - 0.09 * s + min(0, uy * 0.62 * s)
    for i = 1, 2 do
        local L = LEG[i]
        if L.x2 and (L.on or L.off) then low = min(low, L.y2 - 0.04 * s) end
        if L.low then low = min(low, L.y3 - 0.03 * s) end
    end
    if not B.gy or low < B.gy or abs(x - B.gx) > 5 then B.gy, B.gx = low, x else B.gy = B.gy + 0.03 * S.dt end   -- (a pit is forgotten slowly)
    if abs(uy) < 0.6 and abs(B.vx) < 0.2 and abs(B.vy) < 0.2 then B.still = (B.still or 0) + S.dt else B.still = 0 end
    local want = ((B.still > 0.3) and low or B.gy) + 0.035
    B.floor = (B.floor and not S.jx) and min(want, B.floor + 1.5 * S.dt) or want
end

---------------------------------------------------------------------
-- 4. THE CLOTH. Points X, Y (strip by strip, waist point first) with their speeds U, V. Each tick: every point flies on by
--    itself, then the rules pull it back: links keep their length, strips stay beside each other, the legs stay inside.
---------------------------------------------------------------------
local X, Y, U, V, OX, OY = {}, {}, {}, {}, {}, {}
for q = 1, N * W do X[q], Y[q], U[q], V[q], OX[q], OY[q] = 0, 0, 0, 0, 0, 0 end
local WIDE = {}                         -- of each point of a strip: how far the next strip can be from it
do
    local w = (N > 1) and 2 * CONFIG.WAIST_HALF / (N - 1) or 0
    for j = 1, W do WIDE[j] = w + (CONFIG.OPEN - w) * (j - 1) / M end
end
local SIDE, FSIN, FCOS = {}, {}, {}     -- of each strip: -1 = the back edge .. 1 = the front edge, and the way it hangs by itself
for i = 1, N do
    SIDE[i] = (N > 1) and ((i - 1) / (N - 1) * 2 - 1) or 0
    FSIN[i], FCOS[i] = sin(SIDE[i] * CONFIG.FLARE * pi / 180), cos(SIDE[i] * CONFIG.FLARE * pi / 180)
end
local function waistPoint(i)
    local s, f = B.s, B.face
    local side, up = SIDE[i] * CONFIG.WAIST_HALF * s * f, CONFIG.WAIST_Y * s
    return B.x + B.uy * side + B.ux * up, B.y - B.ux * side + B.uy * up
end
-- the cloth as it hangs by itself (when it first appears)
local function hang()
    local L, open = CONFIG.LINK_LEN * B.s, B.face * B.uy
    for i = 1, N do
        local k = (i - 1) * W
        local x, y = waistPoint(i)
        for j = 1, W do
            local q = k + j
            X[q], Y[q], U[q], V[q] = x, y, 0, 0
            x, y = x + FSIN[i] * open * L, y - FCOS[i] * L
        end
    end
end
-- keeps one point of an edge strip outside of a leg's line (way = 1: the front edge, -1: the back edge). Cloth that lies on the
-- leg goes with it and slides along it only slowly.
local function outside(q, ax, ay, dx, dy, len, way, gap, from)
    local rx, ry = X[q] - ax, Y[q] - ay
    local along = rx * dx + ry * dy
    if along < from or along > len + gap then return false end
    local nx, ny = -dy * way, dx * way                 -- the side of the leg this edge lies on
    local out = rx * nx + ry * ny
    if along > len then                                -- round the knee
        gap = sqrt(max(0, gap * gap - (along - len) ^ 2))
    end
    if out >= gap then return false end
    local slide = ((X[q] - OX[q] - B.mx) * dx + (Y[q] - OY[q] - B.my) * dy) * CONFIG.RUB
    X[q], Y[q] = X[q] + nx * (gap - out) - dx * slide, Y[q] + ny * (gap - out) - dy * slide
    return true
end
local function legsPush(i, way)
    local gap, k = CONFIG.LEG_GAP * B.s, (i - 1) * W
    way = way * B.face
    for n = 1, 2 do
        local L = LEG[n]
        if L.on then
            for j = 2, W do
                local q = k + j
                outside(q, L.x1, L.y1, L.dx, L.dy, L.len, way, gap, 0)
                if L.low then outside(q, L.x2, L.y2, L.ex, L.ey, L.len, way, gap, 0) end
            end
        end
    end
end
local function clothTick(h)
    local L, f = CONFIG.LINK_LEN * B.s, B.face
    local open, hold = f * B.uy, CONFIG.HOLD * clamp(0.5 + B.uy, 0, 1)
    local g, vm = CONFIG.GRAVITY, CONFIG.MAX_SPEED + sqrt(B.vx * B.vx + B.vy * B.vy)
    local ax, ay = B.vx * CONFIG.AIR_ALONG, B.vy * CONFIG.AIR_ALONG       -- the air round the body
    B.mx, B.my = B.vx * h, B.vy * h
    -- every point flies on by itself: its weight pulls it the way its strip hangs, the wind breathes on it
    for i = 1, N do
        local k = (i - 1) * W
        local gx, gy = g * FSIN[i] * open, -g * FCOS[i]
        local wind = CONFIG.WIND * (sin(S.t * 1.3 + i * 0.5) + 0.5 * sin(S.t * 2.9 + i * 0.9))
        for j = 2, W do
            local q = k + j
            local u, v = U[q] - ax, V[q] - ay
            local keep = 1 / (1 + (CONFIG.AIR + CONFIG.AIR_FAST * sqrt(u * u + v * v)) * h)
            u = clamp(ax + u * keep + (gx + wind * j / W) * h, -vm, vm)
            v = clamp(ay + v * keep + gy * h, -vm, vm)
            OX[q], OY[q] = X[q], Y[q]
            X[q], Y[q] = X[q] + u * h, Y[q] + v * h
        end
        X[k + 1], Y[k + 1] = waistPoint(i)
        OX[k + 1] = X[k + 1]
        -- the first link leans with the hips a little
        local q = k + 2
        local cx, cy = -B.ux * FCOS[i] + B.uy * FSIN[i] * f, -B.uy * FCOS[i] - B.ux * FSIN[i] * f
        X[q] = X[q] + (X[k + 1] + cx * L - X[q]) * hold
        Y[q] = Y[q] + (Y[k + 1] + cy * L - Y[q]) * hold
    end
    local floorY, tog = B.floor, CONFIG.TOGETHER
    for round = 1, CONFIG.ROUNDS do
        -- a link never gets longer than it is, but it may go slack (cloth is no rod): only a crumpled one pushes back a little
        for i = 1, N do
            local k = (i - 1) * W
            for j = 2, W do
                local q = k + j
                local dx, dy = X[q] - X[q - 1], Y[q] - Y[q - 1]
                local d = sqrt(dx * dx + dy * dy)
                if d < 0.0001 then dx, dy, d = 0, -1, 1 end
                local m = 0
                if d > L then m = (d - L) / d elseif d < L * CONFIG.SLACK then m = (d - L * CONFIG.SLACK) / d * 0.5 end
                local up = (j == 2) and 0 or 0.3
                X[q - 1], Y[q - 1] = X[q - 1] + dx * m * up, Y[q - 1] + dy * m * up
                X[q], Y[q] = X[q] - dx * m * (1 - up), Y[q] - dy * m * (1 - up)
            end
        end
        -- it does not fold sharply: a point and the one after the next keep a little apart
        for i = 1, N do
            local k = (i - 1) * W
            for j = 3, W do
                local q = k + j
                local dx, dy = X[q] - X[q - 2], Y[q] - Y[q - 2]
                local d = sqrt(dx * dx + dy * dy)
                if d < L * CONFIG.STIFF then
                    if d < 0.0001 then dx, dy, d = 0, -1, 1 end
                    local m = (d - L * CONFIG.STIFF) / d * 0.25
                    X[q], Y[q] = X[q] - dx * m, Y[q] - dy * m
                    if j > 3 then X[q - 2], Y[q - 2] = X[q - 2] + dx * m, Y[q - 2] + dy * m end
                end
            end
        end
        -- a strip between two others is pulled along by them
        for i = 2, N - 1 do
            local k = (i - 1) * W
            for j = 2, W do
                local q = k + j
                X[q] = X[q] + ((X[q - W] + X[q + W]) * 0.5 - X[q]) * tog
                Y[q] = Y[q] + ((Y[q - W] + Y[q + W]) * 0.5 - Y[q]) * tog
            end
        end
        -- ...and the two edges are pulled along by the cloth beside them (a leg that pushes is stronger)
        if N > 2 then
            local e = tog * CONFIG.EDGE
            for j = 2, W do
                local a, b = j, (N - 1) * W + j
                X[a] = X[a] + (2 * X[a + W] - X[a + 2 * W] - X[a]) * e; Y[a] = Y[a] + (2 * Y[a + W] - Y[a + 2 * W] - Y[a]) * e
                X[b] = X[b] + (2 * X[b - W] - X[b - 2 * W] - X[b]) * e; Y[b] = Y[b] + (2 * Y[b - W] - Y[b - 2 * W] - Y[b]) * e
            end
        end
        -- the pleats open only so far: then a strip pulls the next one with it
        for i = 1, N - 1 do
            local k = (i - 1) * W
            for j = 2, W do
                local q = k + j
                local dx, dy = X[q + W] - X[q], Y[q + W] - Y[q]
                local d, m = dx * dx + dy * dy, WIDE[j] * B.s
                if d > m * m then
                    d = sqrt(d); m = (d - m) / d * 0.5
                    X[q], Y[q], X[q + W], Y[q + W] = X[q] + dx * m, Y[q] + dy * m, X[q + W] - dx * m, Y[q + W] - dy * m
                end
            end
        end
        -- the legs stay inside: they push the front edge forward and the back edge back
        legsPush(N, 1); legsPush(1, -1)
        for q = 1, N * W do
            if Y[q] < floorY then Y[q] = floorY; X[q] = X[q] + (OX[q] - X[q]) * CONFIG.GRIP end
        end
    end
    for i = 1, N do
        local k = (i - 1) * W
        for j = 2, W do
            local q = k + j
            U[q], V[q] = clamp((X[q] - OX[q]) / h, -vm, vm), clamp((Y[q] - OY[q]) / h, -vm, vm)
        end
    end
end
local function clothStep()
    if not B.ok then return end
    if S.fresh or not fin(X[2]) or not fin(Y[N * W]) then S.fresh = false; S.jx = nil; hang() end
    if S.jx then
        for q = 1, N * W do X[q], Y[q] = X[q] + S.jx, Y[q] + S.jy end
        S.jx = nil
    end
    local n = (S.dt > 0.021) and 2 or 1
    for _ = 1, n do clothTick(S.dt / n) end
end
local function drawCloth()
    if not B.ok then
        if S.shown then S.shown = false; for k = 1, TOTAL do hide(PIC[k]) end end
        return
    end
    if nPic == 0 then return end
    S.shown = true
    local s, f = B.s, B.face
    local px, w0, over1 = CONFIG.TEX.cloth, CONFIG.STRIP_W * s, CONFIG.STRIP_OVER
    for i = 1, N do
        local k = (i - 1) * W
        for j = 1, M do
            local c = PIC[(i - 1) * M + j]
            if c then
                local q = k + j
                local x1, y1, x2, y2 = X[q], Y[q], X[q + 1], Y[q + 1]
                local dx, dy = x2 - x1, y2 - y1
                local len = sqrt(dx * dx + dy * dy)
                if len < 0.001 then dx, dy, len = 0, -1, 1 end
                -- as wide as the way to the strips beside it, measured across the link
                -- (the two edges keep their width: the strip next to an edge closes the gap on its own)
                local w = w0
                if i > 1 and i < N then
                    for side = -1, 1, 2 do
                        local edge = i + side == 1 or i + side == N
                        for e = 0, 1 do
                            local o = q + e + side * W
                            local across = abs((X[o] - X[q + e]) * dy - (Y[o] - Y[q + e]) * dx) / len
                            local need = edge and across * 2 - w0 * 0.8 or across * over1
                            if need > w then w = need end
                        end
                    end
                end
                draw(c, px, (x1 + x2) * 0.5, (y1 + y2) * 0.5, math.deg(atan2(dx, -dy)), w * f, len + CONFIG.LINK_OVER * s)
                if not c.lit then c.lit = true; local b = CONFIG.SHADE[i] or 1; call(c.e, "setColor", b, b, b, 1) end
            end
        end
    end
    local up = CONFIG.BAND_Y * s
    draw(PIC[TOTAL], CONFIG.TEX.band, B.x + B.ux * up, B.y + B.uy * up, math.deg(atan2(-B.ux, B.uy)), CONFIG.BAND_W * s * f, CONFIG.BAND_H * s)
end

---------------------------------------------------------------------
-- 5. ITS CHIP DOES NOT BURN: a burnt chip would stop everything, so it is felt now and then and cooled
---------------------------------------------------------------------
local FIRE = { temp = nil }
local function fireWatch()
    if S.frame % 20 ~= 0 then return end
    local id = inputs and inputs.entity and inputs.entity[CONFIG.CHIP_INPUT]
    local e = id and id ~= 0 and toEntity(id) or nil
    if not e then return end
    if S.frame % 120 == 0 then call(e, "freeze", 1); call(e, "setCollisionEnabled", 0) end
    local t = call(e, "getTemperature")
    if not FIRE.temp then FIRE.temp = (fin(t) and t > -30 and t < 60) and t or CONFIG.BODY_TEMP end
    local hot = fin(t) and t > FIRE.temp + CONFIG.FIRE_HOT
    if not hot then local q = call(e, "isOnFire"); hot = q == true or q == 1 end
    if hot then call(e, "extinguish"); call(e, "setTemperature", FIRE.temp) end
end

---------------------------------------------------------------------
-- 6. MAIN LOOP: each system runs by itself, so one that fails never stops the rest
---------------------------------------------------------------------
local function run(name, f)
    local ok, err = pcall(f)
    if ok then return end
    local q = S.err[name]
    if not q then q = { n = 0, t = -99 }; S.err[name] = q end
    q.n = q.n + 1
    if S.t - q.t >= 5 then q.t = S.t; log("[Skirt][error] " .. name .. " (" .. q.n .. "x): " .. tostring(err)) end
end
local function tick()
    -- the game's clock; should it ever stand still from the start, the script counts its own ticks
    local t = (not S.ownClock) and now() or nil
    if t then
        if S.frame == 0 then S.clock0 = t elseif S.frame == 15 and t == S.clock0 then S.ownClock = true; t = nil end
    end
    t = t or (S.t + 1 / CONFIG.TICKS)
    if not S.key then S.key = tostring(math.random(1, 1000000000)); S.t = t - 1 / CONFIG.TICKS end
    S.dt = clamp(t - S.t, 0.004, 0.05); S.t = t
    S.frame = S.frame + 1
    BUD.n = 0
    run("pictures", picturesStep)
    run("melon", melonStep)
    run("body", readBody)
    run("cloth", clothStep)
    run("drawing", drawCloth)
    run("fire watch", fireWatch)
end
function OnInit() log("[Skirt] " .. CONFIG.NAME .. " loaded: take a leg of the melon and turn it") end
function OnTick()
    local ok, err = pcall(tick)
    if not ok then log("[Skirt][error] tick: " .. tostring(err)) end
end
function OnSpawned(requestId, entities, reason)
    local ok, err = pcall(function()
        if requestId ~= S.req then return end
        S.req = nil
        local e = seqLen(entities) > 0 and toEntity(entities[1]) or nil
        if e then wear(e) else log("[Skirt] the melon did not come: " .. tostring(reason)) end
    end)
    if not ok then log("[Skirt][error] OnSpawned: " .. tostring(err)) end
end
-- the chip is taken away or switched off: the skirt goes with it, and the arm is drawn as before
local function teardown()
    pcall(function()
        for k = 1, TOTAL do hide(PIC[k]) end
        local cl = claims()
        for k = 1, TOTAL do if PIC[k] then cl[PIC[k].e._id] = nil end end
        local R = S.melon
        if R then
            local q = wearers()[tostring(R.id)]
            if q then q.free = true end
            if R.armO then call(R.armF, "setSortingLayer", R.armL, R.armO) end
            if R.handO then call(R.handF, "setSortingLayer", R.handL, R.handO) end
        end
    end)
end
function OnDestroy() teardown() end
function OnDeactivated() teardown() end
