--[[
  BLUE SKIRT for Melon Sandbox: your own long blue skirt, as cloth with physics on a melon.

  WHAT IT DOES: it makes a melon and hangs the skirt on its waist, exactly where your second picture has it. At rest it looks like
  your first picture (only a little shorter: see LENGTH). The skirt is cut into 6 strips of 6 links with joints. Every link has weight, the air holds it back, and it can never
  leave the link above it. The legs are inside: a leg that turns forward lifts the front of the skirt, a leg that turns back lifts
  the back of it, and the strips between are pulled along. When the leg goes down again the cloth falls back and swings.

  TRY IT: take a leg with your finger and turn it. Or let the melon walk (its own menu), throw it, or let it fall.

  SMOOTH: the chip ticks 180 times a second, so every picture the phone draws shows the skirt in a new place. The game itself moves a
  melon's body only about 40 times a second, so on the screen it goes jump, jump, stop. The script foresees the body's way between two of
  those steps and lets the cloth hang on that even way.

  LIGHT ON THE GAME: 37 pictures, at most CALL_BUDGET game calls for one drawn picture, and next to no memory (see section 1).
]]
local CONFIG = {
    NAME            = "Blue Skirt",
    TICKS           = 180,              -- how many times a second the chip looks for a new picture to draw (the save is built with the same
                                        -- number). It works once per drawn picture: the ticks between cost nothing. Any other number works too.

    -- THE MELON THAT WEARS IT
    MELON_ALIAS     = "living_melon",   -- the game's own name for it
    MELON_AT        = { 0, 0.8 },       -- where it appears, from the middle of the screen
    MELON_TRIES     = 4, MELON_RETRY = 3,
    ARM_IN_FRONT    = true,             -- the near arm is drawn over the skirt, not behind it

    -- THE SKIRT'S OWN SHAPE, measured on your picture (24 x 76 pixels, each half as big as a pixel of the melon)
    PIXEL           = 0.5 / 51.1,       -- one pixel of the picture in metres
    AXIS            = 14,               -- the column of the picture that lies on the middle of the waist
    LENGTH          = 0.863,            -- 1 = as long as drawn (longer than the melon's legs, it would lie on the ground); this just touches the ground
    STRIPS          = 6,                -- strips side by side, from the back to the front
    LINKS           = 6,                -- links of each strip, one under the other
    SHAPE           = {                 -- the rows of the picture where the joints are, and the skirt's left and right edge there
        { 4, 4.6, 22 }, { 16, 3.4, 23.2 }, { 28, 2.2, 24 }, { 40, 1, 24 }, { 52, 0, 24 }, { 64, 0, 24 }, { 76, 0, 24 } },

    -- THE CLOTH
    GRAVITY         = 9.0,              -- its weight
    AIR             = 1.2,              -- how much the air holds it back when it moves slowly...
    AIR_FAST        = 2.4,              -- ...and how much more the faster it goes (this is what keeps cloth from whipping about)
    AIR_ALONG       = 0.75,             -- how much of the air round the body goes with it when it moves (1 = nothing trails behind)
    OPEN            = 0.125,            -- how far two strips can be apart at the hem before the cloth between them is pulled tight
    WIND            = 0.35,             -- a breath of wind, so it is never quite still
    HOLD            = 0.14,             -- how much the first link follows the lean of the hips (0..1)
    TOGETHER        = 0.30,             -- how much a strip follows the two beside it (0..1)
    EDGE            = 0.35,             -- how much of that pull reaches the front and the back edge
    TOP_TURN        = 28,               -- right under the waist the cloth goes no further than this past the legs and past hanging straight (degrees)
    SLACK           = 0.55,             -- a crumpled link is still this long (of its full length)
    STIFF           = 1.45,             -- two links that follow each other never fold closer than this (2 = no bend at all)
    RAISED          = { 55, 90 },       -- between these two angles a leg counts more and more as raised: the cloth lies on it and gathers
    ROUNDS          = 3,                -- how many times the rules of the cloth are applied in one step
    GRIP            = 0.45,             -- how much the ground holds cloth that lies on it (0..1)
    THICK           = 0.040,            -- the line of a strip that lies flat on the ground is this far above it
    MAX_SPEED       = 8,

    -- THE LEGS INSIDE IT
    HIP_DOWN        = 0.072,            -- the hip joint, this far below the middle of the waist
    LEG_LEN         = 0.26,             -- hip to knee, and knee to ankle
    FOOT            = 0.055,            -- the sole is this far below the ankle
    LEG_GAP         = 0.032,            -- the middle of the edge strips stays this far in front of (or behind) the middle of a leg
    LEG_LIMIT       = 155,              -- a leg turned further than this no longer takes the cloth with it
    RUB             = { 0.30, 0.75 },   -- how much cloth that lies on a leg sticks to it (0..1): on a leg that hangs, and on one that is raised

    -- HOW IT IS DRAWN: every piece is a window on the picture; it reaches over its neighbours and shows the same pixels there
    WINDOW          = { 12, 18 },       -- a strip's window in pixels of the picture
    REACH           = 2.5,              -- it covers this many pixels of the strip beside it
    LAP             = 3,                -- and this many of the link above and below
    TOP             = { 24, 12, 12, 6 },-- the top piece that stays on the waist: its size, and where its middle is in the picture
    ORD_CLOTH       = 12400,            -- drawing order of the first link (+10 for each next one)
    ORD_BAND        = 12800, ORD_ARM = 12860,
    TEX             = { cloth = { 48, 72 }, band = { 96, 48 } },   -- picture sizes in pixels

    -- SMOOTHNESS
    BODY_STEP       = 0.025,            -- the game moves bodies every 0.025 seconds (the script asks the game for it and checks it by itself)
    CLOTH_STEP      = 0.021,            -- the cloth takes no step longer than this
    MIDDLE          = 0.65,             -- the foreseen way between two body steps: 0 = it runs ahead of the body, 1 = it stays behind it
    GLIDE           = { 0.17, 0.33, 0.50, 0.67, 0.83, 1 },   -- from the waist to the hem: 0 = drawn exactly on the jumping body, 1 = drawn on
                                        -- the even way
    LEAST_TIME      = 0.007,            -- never more than one drawing in this time (about 140 a second), however fast the game is

    -- THE GAME'S LIMITS
    CALL_BUDGET     = 110,
    -- a picture is only moved, turned or resized again when it is this far off (metres, degrees, share of its size):
    SEND_CALM       = { 0.002, 0.5, 0.04 },   -- while the skirt hangs quietly, so it comes to rest exactly right
    SEND_BUSY       = { 0.005, 3.2, 0.11 },   -- while everything moves fast, when nobody can see so little
    BUSY            = { 25, 75 },       -- from this many game calls for a picture it goes from the first to the second
    SCAN_PER_TICK   = 12,               -- how many things of the map it looks at in one go while it looks for its pictures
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
-- MEMORY: each time a script writes "e.setPosition" the game builds a new little function (about 240 bytes). Thousands of them a second are
-- what it warns about as MEMORY OVERLOAD. So every function is looked up once for each thing and kept.
local FN = {}
local function method(e, name)
    local m = FN[name]
    if m == nil then m = {}; FN[name] = m end
    local f = m[e]
    if f == nil then f = e[name] or false; m[e] = f end
    return f
end
local function call(e, name, ...)
    if e == nil then return nil end
    BUD.n = BUD.n + 1
    local f = method(e, name)
    if not f then return nil end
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
    local ok, x, y = pcall(method(e, "getPosition"), e)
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

local S = { t = 0, dt = 1 / 60, calls = 0, key = nil, runs = {}, err = {}, req = nil, tries = 0, askT = -99, melon = nil, near = false }
if CONFIG.EXPOSE_STATE then __skirt_state = S; __skirt_bud = BUD end

---------------------------------------------------------------------
-- 2. ITS PICTURES: hidden one-part things in the save, found by their drawing order. Each one is kept by one script only.
---------------------------------------------------------------------
local N, M = CONFIG.STRIPS, CONFIG.LINKS
local W = M + 1                         -- points of a strip: its waist point and the end of each link
local TOTAL = N * M + 1
local PIC, nPic = {}, 0                 -- PIC[1 .. N * M] = the links, strip by strip; PIC[TOTAL] = the top piece on the waist
local SCAN = { i = 0, passes = 0 }
local function claims()
    if type(shared) ~= "table" then return {} end
    if type(shared.blue_skirt_claims) ~= "table" then shared.blue_skirt_claims = {} end
    return shared.blue_skirt_claims
end
local function tryPicture(v)
    local e = toEntity(v)
    if not e then return end
    BUD.n = BUD.n + 1
    local ok, _, o = pcall(e.getSortingLayer, e)             -- (looked at once only: nothing to keep)
    if not ok or not fin(o) then return end
    o = floor(o + 0.5)
    local k
    if o == CONFIG.ORD_BAND then k = TOTAL
    elseif o >= CONFIG.ORD_CLOTH and o < CONFIG.ORD_CLOTH + N * M * 10 and (o - CONFIG.ORD_CLOTH) % 10 == 0 then k = (o - CONFIG.ORD_CLOTH) / 10 + 1 end
    if not k or PIC[k] then return end
    local cl = claims()
    local q = cl[e._id]
    if type(q) == "table" and q.key ~= S.key and abs(S.t - (q.t or -99)) < 2.5 then SCAN.busy = true; return end
    cl[e._id] = { key = S.key, t = S.t }
    PIC[k] = { e = e, pos = e.setPosition, ang = e.setAngle, scl = e.setScale }; nPic = nPic + 1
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
        if not ok or type(l) ~= "table" then SCAN.done = true; log("[Blue Skirt] the game gives no list of things: no pictures"); return end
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
            log("[Blue Skirt] pictures ready: " .. nPic .. "/" .. TOTAL)
        end
    end
end
local function hide(c) if c and c.vis ~= false then c.vis = false; call(c.e, "setVisible", 0) end end
-- draws a picture w x h metres big at (x, y), turned a degrees; only what really changed is sent to the game
local OFF = { 0.002, 0.5, 0.04 }        -- how far off a picture may be right now (metres, degrees, share of its size)
local function send(c, f, a, b)
    BUD.n = BUD.n + 1
    pcall(f, c.e, a, b)
end
local function draw(c, px, x, y, a, w, h)
    if not (c and fin(x) and fin(y) and fin(a) and fin(w) and fin(h)) then return end
    if over() and c.vis then return end              -- (out of game calls: this one catches up next time)
    local sx, sy = w / (px[1] * TEXEL), h / (px[2] * TEXEL)
    local off = OFF
    if c.x == nil or abs(x - c.x) > off[1] or abs(y - c.y) > off[1] then c.x, c.y = x, y; send(c, c.pos, x, y) end
    if c.a == nil or abs(a - c.a) > off[2] then c.a = a; send(c, c.ang, a) end
    if c.sx == nil or abs(sx - c.sx) > abs(c.sx) * off[3] or abs(sy - c.sy) > abs(c.sy) * off[3] then
        c.sx, c.sy = sx, sy; send(c, c.scl, sx, sy)
    end
    if not c.vis then c.vis = true; call(c.e, "setVisible", 1) end
end

---------------------------------------------------------------------
-- 3. THE MELON: made once, its body parts are learnt by name, and where they are is read for every picture the game draws
---------------------------------------------------------------------
local WANTED = { lowerbody = "waist", middlebody = "belly", legf = "thighF", lowerlegf = "shinF", legb = "thighB", lowerlegb = "shinB", armf = "armF", handf = "handF", footf = "footF", footb = "footB" }
local function wearers()
    if type(shared) ~= "table" then return {} end
    if type(shared.blue_skirt_wearers) ~= "table" then shared.blue_skirt_wearers = {} end
    return shared.blue_skirt_wearers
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
    local a = x1 and x2 and sqrt((x2 - x1) ^ 2 + (y2 - y1) ^ 2) / 0.176
    -- (a bent body looks a little smaller than it is, so the biggest look counts; one that is torn apart does not count at all)
    if a and a > 0.65 and a < 1.6 and (not R.sized or (a > R.size and a < R.size * 1.12)) then R.size, R.sized = clamp(a, 0.7, 1.5), true end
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
    log("[Blue Skirt] the melon is there" .. (R.waist and "" or ": waiting for its body"))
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
        if ok and id and id ~= 0 then S.req = id else log("[Blue Skirt] the game did not make a melon: " .. tostring(id)) end
        return
    end
    -- (a melon that was just made can still be growing its parts)
    if not (R.waist and R.shinB and R.shinF) and S.t - R.t0 < 6 and S.t >= (R.moreT or 0) then R.moreT = S.t + 0.25; learnParts(R) end
    if not R.waist then return end
    if S.t >= (R.lookT or 0) then
        R.lookT = S.t + 0.5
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
-- THE BODY'S OWN STEPS. The phone draws about 60 pictures a second (some 90 or 120), but the game moves a body only about 40 times a
-- second. Seen from the skirt a walking melon jumps, jumps, stands still, jumps, jumps, stands still. So the script finds out when the
-- body really makes a step and how long its steps are. With that it knows the even way the body is really going (readBody, further down).
local STEP = { len = CONFIG.BODY_STEP, H = CONFIG.BODY_STEP, count = 0 }
local function bodyStep(moved)                          -- the length of the step to take now, or nil
    local t = S.t
    if t >= (STEP.askT or 0) and not STEP.learnt then
        STEP.askT = t + 2
        local ok, v = false, nil
        if env and env.fixedDeltaTime then ok, v = pcall(env.fixedDeltaTime) end
        if ok and fin(v) and v > 0.004 and v < 0.05 then STEP.len = v end
    end
    if not STEP.last or t < STEP.last then STEP.last = t; return STEP.len end
    local due = floor((t - STEP.last) / STEP.len + 0.001)
    if moved then
        -- how long are its steps really? The mean of 24 in a row (a game that moves bodies faster or slower is noticed this way)
        if STEP.from and t - STEP.movedT < 0.07 then STEP.count = STEP.count + 1 else STEP.from, STEP.count = t, 0 end
        STEP.movedT = t
        if STEP.count >= 24 then
            local mean = (t - STEP.from) / STEP.count
            if abs(mean - STEP.len) > 0.08 * STEP.len then STEP.len, STEP.learnt = clamp(mean, 0.004, 0.05), true end
            STEP.from, STEP.count = t, 0
        end
        due = max(due, 1)
    elseif due >= 1 and STEP.going and not STEP.late then
        STEP.late = true                                -- (its step is due but not there yet: look again in the next picture)
        return nil
    end
    if due < 1 then return nil end
    STEP.late, STEP.going = false, moved
    local l = STEP.last + due * STEP.len
    if moved then l = clamp(l, t - S.dt, t) end         -- (it happened after the last picture and before this one)
    STEP.H = clamp(l - STEP.last, 0.4 * STEP.len, 0.06)
    STEP.last = l
    return STEP.H
end
-- where the hips and the legs are: B.x, B.y = the middle of the hips, (B.ux, B.uy) = the way up its body. NEW and OLD = the places of
-- its waist, belly, thighs and shins (x, y each) at the last body step and at the one before; WAY = the foreseen places in this picture
local B = { ok = false, vx = 0, vy = 0, mx = 0, my = 0 }
local LEG = { { on = false }, { on = false } }
local NEW, OLD, GOT, WAY, WAS, MIX = {}, {}, {}, {}, {}, {}
local PARTS = { "waist", "belly", "thighF", "shinF", "thighB", "shinB" }
for i = 1, 12 do NEW[i], OLD[i], GOT[i], WAY[i], WAS[i], MIX[i] = false, false, false, false, false, false end
local function readLeg(L, P, i, hx, hy, s, face)
    L.on, L.low = false, false
    local tx, ty = P[i], P[i + 1]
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
    local sx, sy = P[i + 2], P[i + 3]
    if not sx then return end
    dx, dy = sx - L.x2, sy - L.y2
    d = sqrt(dx * dx + dy * dy)
    if d < 0.03 or d > len then return end
    L.low, L.ex, L.ey = true, dx / d, dy / d
    L.x3, L.y3 = L.x2 + L.ex * len, L.y2 + L.ey * len  -- its ankle
end
local function setBody(P)                               -- P = NEW (where it is drawn) or WAY (where the cloth sees it)
    local R = S.melon
    local s, x, y, bx, by = R.size, P[1], P[2], P[3], P[4]
    local ux, uy = 0, 1
    local d = bx and sqrt((bx - x) ^ 2 + (by - y) ^ 2) or 0
    if d > 0.05 and d < 0.4 * s then ux, uy = (bx - x) / d, (by - y) / d
    elseif S.hipTurn then ux, uy = -sin(S.hipTurn), cos(S.hipTurn) end      -- (its belly is gone: the turn of the hips will do)
    B.x, B.y, B.ux, B.uy, B.s, B.face = x, y, ux, uy, s, R.face
    local hx, hy = x - ux * CONFIG.HIP_DOWN * s, y - uy * CONFIG.HIP_DOWN * s
    readLeg(LEG[1], P, 5, hx, hy, s, R.face)
    readLeg(LEG[2], P, 9, hx, hy, s, R.face)
end
-- where the ground is (the script cannot ask the game): the lowest place its body reached round here. A melon that lies still lies on
-- something, so then it is right under its body.
local function findGround(H)
    local s, uy = B.s, B.uy
    local low = B.y - 0.09 * s + min(0, uy * 0.62 * s)
    for i = 1, 2 do
        local L = LEG[i]
        if L.x2 and (L.on or L.off) then low = min(low, L.y2 - 0.04 * s) end
        if L.low then low = min(low, L.y3 - (0.04 + (CONFIG.FOOT - 0.04) * abs(L.ey)) * s) end
    end
    if not B.gy or low < B.gy or abs(B.x - B.gx) > 5 then B.gy, B.gx = low, B.x else B.gy = B.gy + 0.03 * H end   -- (a pit is forgotten slowly)
    if abs(uy) < 0.6 and abs(B.vx) < 0.2 and abs(B.vy) < 0.2 then B.still = (B.still or 0) + H else B.still = 0 end
    local want = ((B.still > 0.3) and low or B.gy) + 0.006
    B.floor = (B.floor and not S.jx) and min(want, B.floor + 1.5 * H) or want
end
local function readBody()
    local R = S.melon
    B.ok = false
    if not (R and R.waist) or R.there == false then
        if R and R.there == false then
            if S.t >= (R.goneT or 0) then R.goneT = S.t + 0.02; R.lost = R.lost + 1 end
            if R.lost > 3 then S.melon, S.gone = nil, true; log("[Blue Skirt] its melon is gone") end
        end
        return
    end
    R.lost = 0
    -- its six places in this picture. Is any of them somewhere else than at its last step? Then it took one
    local first = S.fresh or not NEW[1]
    local moved = first
    for i = 1, 6 do
        local a = 2 * i - 1
        local x, y = getPos(R[PARTS[i]])
        if not x then
            if i == 1 then return end
            x, y = false, false
        end
        if not moved then
            local o = NEW[a]
            if x and o then moved = abs(x - o) + abs(y - NEW[a + 1]) > 0.00001 else moved = x ~= o end
        end
        GOT[a], GOT[a + 1] = x, y
    end
    B.ok = true
    if first then STEP.last = nil end
    local H = bodyStep(moved)
    if H then
        for i = 1, 12 do OLD[i] = first and GOT[i] or NEW[i]; NEW[i] = GOT[i] end
        S.hipTurn = nil
        local x, y = NEW[1], NEW[2]
        if not NEW[3] or abs(NEW[3] - x) + abs(NEW[4] - y) > 0.6 then local a = call(R.waist, "getAngle"); if fin(a) then S.hipTurn = a * pi / 180 end end
        local mx, my = x - OLD[1], y - OLD[2]
        if abs(mx) > 0.9 or abs(my) > 0.9 then             -- (put somewhere else in one go: the cloth goes with it)
            S.jx, S.jy = mx, my
            for i = 1, 11, 2 do
                if OLD[i] then OLD[i], OLD[i + 1] = OLD[i] + mx, OLD[i + 1] + my end
                if WAY[i] then WAY[i], WAY[i + 1] = WAY[i] + mx, WAY[i + 1] + my end
            end
            mx, my = 0, 0
        end
        B.vx, B.vy = mx / H, my / H
        setBody(NEW)
        findGround(H)
    end
    -- the way between its steps goes on as it went from the step before to the last one
    local k = clamp((S.t - STEP.last) / STEP.H, 0, 1) - CONFIG.MIDDLE     -- (never past its next step: it may stop there)
    for i = 1, 12 do
        local n, o = NEW[i], OLD[i]
        WAS[i] = WAY[i]
        WAY[i] = (n and o) and n + (n - o) * k or n
    end
end

---------------------------------------------------------------------
-- 4. THE CLOTH. Points X, Y (strip by strip, waist point first) with their speeds U, V. For every picture: each point flies on by
--    itself, then the rules pull it back: links keep their length, strips stay beside each other, the legs stay inside.
---------------------------------------------------------------------
local X, Y, U, V, OX, OY = {}, {}, {}, {}, {}, {}
local DX, DY = {}, {}                   -- DX, DY = where the points are drawn in this picture
for q = 1, N * W do X[q], Y[q], U[q], V[q], OX[q], OY[q], DX[q], DY[q] = 0, 0, 0, 0, 0, 0, 0, 0 end
-- THE RESTING SHAPE, from the picture: RX, RY = every point of a strip measured from the middle of the waist (forward, up); RL = how long
-- the link above it is; RDX, RDY = the way that link hangs; RA = its angle in the picture; GX, GY = the pull that makes the whole strip
-- come to rest in just that shape; WIDE = how far the strip beside it can be away; HALF = how far its picture reaches to each side
local GIVE = 0.3                        -- when a link is too long: the share its upper point moves (the lower one does the rest)
local RX, RY, RL, RDX, RDY, RA, GX, GY, WIDE, HALF = {}, {}, {}, {}, {}, {}, {}, {}, {}, {}
do
    local px, C = CONFIG.PIXEL, CONFIG.SHAPE
    for j = 1, W do
        local gap = (C[j][3] - C[j][2]) / N
        for i = 1, N do
            local q = (i - 1) * W + j
            RX[q], RY[q] = (C[j][2] + gap * (i - 0.5) - CONFIG.AXIS) * px, -C[j][1] * px * CONFIG.LENGTH
        end
        WIDE[j] = gap * px + (CONFIG.OPEN - gap * px) * (j - 1) / M
        HALF[j] = (gap * 0.5 + CONFIG.REACH) * px
    end
    for i = 1, N do
        for j = 2, W do
            local q = (i - 1) * W + j
            local dx, dy = RX[q] - RX[q - 1], RY[q] - RY[q - 1]
            local d = sqrt(dx * dx + dy * dy)
            RL[q], RDX[q], RDY[q], RA[q] = d, dx / d, dy / d, math.deg(atan2(dx, -dy))
        end
        -- (a link pulls the point above it only GIVE / (1 - GIVE) as much as the point below it: counted from the hem up)
        local r, below = GIVE / (1 - GIVE), 0
        for j = W, 2, -1 do
            local q, pull = (i - 1) * W + j, 1 + r * below
            GX[q], GY[q] = RDX[q] * pull, RDY[q] * pull
            if j < W then GX[q], GY[q] = GX[q] - RDX[q + 1] * r * below, GY[q] - RDY[q + 1] * r * below end
            below = pull
        end
    end
end
local function waistPoint(i)
    local q, s = (i - 1) * W + 1, B.s
    local fwd, up = RX[q] * s * B.face, RY[q] * s
    return B.x + B.uy * fwd + B.ux * up, B.y - B.ux * fwd + B.uy * up
end
-- the cloth as it hangs by itself (when it first appears)
local function hang()
    local s, open = B.s, B.face * B.uy
    for i = 1, N do
        local k = (i - 1) * W
        local x, y = waistPoint(i)
        for j = 1, W do
            local q = k + j
            if j > 1 then x, y = x + RDX[q] * RL[q] * open * s, y + RDY[q] * RL[q] * s end
            X[q], Y[q], U[q], V[q] = x, y, 0, 0
        end
    end
end
-- the measures of this melon's skirt: how long each link is (LEN), how far it may go slack (LOW), how far apart a point and the one after
-- the next stay (FAR), how far the pleats open (OPENS, squared), how wide the pictures are at each link (HALFS)
local LEN, LOW, FAR, OPENS, HALFS = {}, {}, {}, {}, {}
local function sizes(s)
    if S.sized == s then return end
    S.sized = s
    for q = 1, N * W do local l = (RL[q] or 0) * s; LEN[q], LOW[q], FAR[q] = l, l * CONFIG.SLACK, l * CONFIG.STIFF end
    for j = 1, W do OPENS[j], HALFS[j] = (WIDE[j] * s) ^ 2, (HALF[j] + (HALF[j + 1] or HALF[j])) * 0.5 * s end
end
-- the legs as lines: hip to knee, and knee to foot. PUSH holds seven numbers for each: x, y, direction x, y, length, hold on the cloth
local PUSH, nPush = {}, 0
local function legLines(k60)
    nPush = 0
    for n = 1, 2 do
        local L = LEG[n]
        if L.on then
            local rub = 1 - (1 - CONFIG.RUB[1] - (CONFIG.RUB[2] - CONFIG.RUB[1]) * L.raised) ^ k60
            local p = nPush * 6
            PUSH[p + 1], PUSH[p + 2], PUSH[p + 3], PUSH[p + 4], PUSH[p + 5], PUSH[p + 6] = L.x1, L.y1, L.dx, L.dy, L.len, rub
            nPush = nPush + 1
            if L.low then
                p = p + 6
                PUSH[p + 1], PUSH[p + 2], PUSH[p + 3], PUSH[p + 4], PUSH[p + 5], PUSH[p + 6] = L.x2, L.y2, L.ex, L.ey, L.len + CONFIG.FOOT * B.s, rub
                nPush = nPush + 1
            end
        end
    end
end
-- keeps an edge strip outside of the legs' lines (way = 1: the front edge, -1: the back edge). Cloth that lies on a leg goes with it
-- and slides along it only slowly. X, Y = the points to push (the cloth itself, or only the picture that is about to be drawn)
local function legsPush(X, Y, i, way, slides)
    local gap0, k = CONFIG.LEG_GAP * B.s, (i - 1) * W
    way = way * B.face
    for n = 1, nPush do
        local p = (n - 1) * 6
        local ax, ay, dx, dy, len, rub = PUSH[p + 1], PUSH[p + 2], PUSH[p + 3], PUSH[p + 4], PUSH[p + 5], PUSH[p + 6]
        local nx, ny = -dy * way, dx * way             -- the side of the leg this edge lies on
        for q = k + 2, k + W do
            local x, y = X[q], Y[q]
            local rx, ry = x - ax, y - ay
            local out = rx * nx + ry * ny
            if out < gap0 then
                local along, gap = rx * dx + ry * dy, gap0
                if along >= 0 and along <= len + gap then
                    if along > len then gap = sqrt(max(0, gap * gap - (along - len) * (along - len))) end      -- (round the knee)
                    if out < gap then
                        local slide = slides and ((x - OX[q] - B.mx) * dx + (y - OY[q] - B.my) * dy) * rub or 0
                        X[q], Y[q] = x + nx * (gap - out) - dx * slide, y + ny * (gap - out) - dy * slide
                    end
                end
            end
        end
    end
end
-- right under the waist the cloth cannot stick out: its first link stays between the legs, the way the body points and the way
-- it hangs, and TOP_TURN more. (angles as seen from the hips: 0 = straight down the body, forward = plus)
local function waistLimits()
    local hangs = math.deg(atan2(B.ux * B.face, B.uy))
    local lo, hi, r = min(0, hangs), max(0, hangs), 0
    for n = 1, 2 do
        local L = LEG[n]
        if L.on then
            lo, hi = min(lo, L.turn), max(hi, L.turn)
            L.raised = clamp((abs(L.turn) - CONFIG.RAISED[1]) / (CONFIG.RAISED[2] - CONFIG.RAISED[1]), 0, 1)
            r = max(r, L.raised)
        end
    end
    B.raised = r
    B.lo, B.hi, B.limit = (lo - CONFIG.TOP_TURN) * pi / 180, (hi + CONFIG.TOP_TURN) * pi / 180, B.uy > 0.2
end
local function keepTop(X, Y)
    local f, ux, uy, lo, hi = B.face, B.ux, B.uy, B.lo, B.hi
    for i = 1, N do
        local q = (i - 1) * W + 2
        local dx, dy = X[q] - X[q - 1], Y[q] - Y[q - 1]
        local fwd, down = (dx * uy - dy * ux) * f, -(dx * ux + dy * uy)
        local a = atan2(fwd, down)
        if a < lo or a > hi then
            local c = (a < lo) and lo or hi
            local d = sqrt(dx * dx + dy * dy)
            fwd, down = sin(c) * d * f, cos(c) * d
            X[q], Y[q] = X[q - 1] + uy * fwd - ux * down, Y[q - 1] - ux * fwd - uy * down
        end
    end
end
local function clothTick(h)
    -- (lists and numbers used thousands of times a second are kept close at hand)
    local X, Y, U, V, OX, OY, GX, GY, LEN, LOW, FAR, OPENS = X, Y, U, V, OX, OY, GX, GY, LEN, LOW, FAR, OPENS
    local sz, f, ux, uy, k60 = B.s, B.face, B.ux, B.uy, h * 60
    -- (the numbers in the settings are meant for 60 cloth steps a second: k60 fits them to the real length of a step)
    local open, hold = f * uy, (1 - (1 - CONFIG.HOLD) ^ k60) * clamp(0.5 + uy, 0, 1)
    local g, vm = CONFIG.GRAVITY, CONFIG.MAX_SPEED + sqrt(B.vx * B.vx + B.vy * B.vy)
    local ax, ay = B.vx * CONFIG.AIR_ALONG, B.vy * CONFIG.AIR_ALONG       -- the air round the body
    local air, fast, breath = CONFIG.AIR, CONFIG.AIR_FAST, CONFIG.WIND
    B.mx, B.my = B.vx * h, B.vy * h
    -- every point flies on by itself: its weight pulls it the way its strip hangs, the wind breathes on it
    for i = 1, N do
        local k = (i - 1) * W
        local wind = breath * (sin(S.t * 1.3 + i * 0.5) + 0.5 * sin(S.t * 2.9 + i * 0.9)) / W
        for j = 2, W do
            local q = k + j
            local x, y = X[q], Y[q]
            local u, v = U[q] - ax, V[q] - ay
            local keep = 1 / (1 + (air + fast * sqrt(u * u + v * v)) * h)
            u = ax + u * keep + (g * GX[q] * open + wind * j) * h
            v = ay + v * keep + g * GY[q] * h
            if u > vm then u = vm elseif u < -vm then u = -vm end
            if v > vm then v = vm elseif v < -vm then v = -vm end
            OX[q], OY[q] = x, y
            X[q], Y[q] = x + u * h, y + v * h
        end
        X[k + 1], Y[k + 1] = waistPoint(i)
        -- the first link leans with the hips a little
        local q = k + 2
        local L = LEN[q]
        local cx, cy = ux * RDY[q] + uy * RDX[q] * f, uy * RDY[q] - ux * RDX[q] * f
        X[q] = X[q] + (X[k + 1] + cx * L - X[q]) * hold
        Y[q] = Y[q] + (Y[k + 1] + cy * L - Y[q]) * hold
    end
    waistLimits()
    legLines(k60)
    local tog, grip = 1 - (1 - CONFIG.TOGETHER) ^ k60, 1 - (1 - CONFIG.GRIP) ^ k60
    local edge, raised, stiff, limit = tog * CONFIG.EDGE, B.raised, CONFIG.STIFF * 0.5, B.limit
    local floorY, thick = B.floor, CONFIG.THICK * sz
    local ground = floorY + thick
    local last = (N - 1) * W
    for round = 1, CONFIG.ROUNDS do
        for i = 1, N do
            local a = (i - 1) * W + 1
            local b = a + M
            -- a link never gets longer than it is, but it may go slack (cloth is no rod): only a crumpled one pushes back a little
            local x0, y0 = X[a], Y[a]
            for q = a + 1, b do
                local x1, y1, L = X[q], Y[q], LEN[q]
                local dx, dy = x1 - x0, y1 - y0
                local d = dx * dx + dy * dy
                if d > L * L or d < LOW[q] * LOW[q] then
                    d = sqrt(d)
                    if d < 0.0001 then dx, dy, d = 0, -1, 1 end
                    local m = (d > L) and (d - L) / d or (d - LOW[q]) / d * 0.5
                    if q > a + 1 then
                        X[q - 1], Y[q - 1] = x0 + dx * m * GIVE, y0 + dy * m * GIVE
                        m = m * (1 - GIVE)
                    end
                    x1, y1 = x1 - dx * m, y1 - dy * m
                    X[q], Y[q] = x1, y1
                end
                x0, y0 = x1, y1
            end
            -- it does not fold sharply: a point and the one after the next keep a little apart
            for q = a + 2, b do
                local x2, y2, x1, y1 = X[q - 2], Y[q - 2], X[q], Y[q]
                local dx, dy, far = x1 - x2, y1 - y2, FAR[q]
                local d = dx * dx + dy * dy
                if d < far * far then
                    d = sqrt(d)
                    -- (over a raised leg it is measured on the links as long as they are now: pushed together they gather, they do not stand up)
                    if raised > 0 then
                        local mx, my = X[q - 1], Y[q - 1]
                        far = far + ((sqrt((mx - x2) ^ 2 + (my - y2) ^ 2) + sqrt((x1 - mx) ^ 2 + (y1 - my) ^ 2)) * stiff - far) * raised
                    end
                    if d < far then
                        if d < 0.0001 then dx, dy, d = 0, -1, 1 end
                        local m = (d - far) / d * 0.25
                        X[q], Y[q] = x1 - dx * m, y1 - dy * m
                        if q > a + 2 then X[q - 2], Y[q - 2] = x2 + dx * m, y2 + dy * m end
                    end
                end
            end
        end
        -- a strip between two others is pulled along by them
        for q = W + 2, last do
            if q % W ~= 1 then
                local x, y = X[q], Y[q]
                X[q] = x + ((X[q - W] + X[q + W]) * 0.5 - x) * tog
                Y[q] = y + ((Y[q - W] + Y[q + W]) * 0.5 - y) * tog
            end
        end
        -- ...and the two edges are pulled along by the cloth beside them (a leg that pushes is stronger)
        if N > 2 then
            for a = 2, W do
                local b = last + a
                X[a] = X[a] + (2 * X[a + W] - X[a + 2 * W] - X[a]) * edge; Y[a] = Y[a] + (2 * Y[a + W] - Y[a + 2 * W] - Y[a]) * edge
                X[b] = X[b] + (2 * X[b - W] - X[b - 2 * W] - X[b]) * edge; Y[b] = Y[b] + (2 * Y[b - W] - Y[b - 2 * W] - Y[b]) * edge
            end
        end
        -- the pleats open only so far: then a strip pulls the next one with it
        for i = 1, N - 1 do
            local k = (i - 1) * W
            for j = 2, W do
                local q, o = k + j, k + j + W
                local dx, dy = X[o] - X[q], Y[o] - Y[q]
                local d = dx * dx + dy * dy
                if d > OPENS[j] then
                    local m = 0.5 - 0.5 * sqrt(OPENS[j] / d)
                    X[q], Y[q], X[o], Y[o] = X[q] + dx * m, Y[q] + dy * m, X[o] - dx * m, Y[o] - dy * m
                end
            end
        end
        -- the legs stay inside: they push the front edge forward and the back edge back
        if limit then keepTop(X, Y) end
        legsPush(X, Y, N, 1, true); legsPush(X, Y, 1, -1, true)
        for q = 2, N * W do
            if Y[q] < ground and q % W ~= 1 then
                -- (a strip that lies flat is drawn half its width above and below its line)
                local dx, dy = X[q] - X[q - 1], Y[q] - Y[q - 1]
                local d = sqrt(dx * dx + dy * dy)
                local low = floorY + thick * clamp((abs(dx) - 0.3 * d) / (0.6 * d + 0.0001), 0, 1)
                if Y[q] < low then Y[q] = low; X[q] = X[q] + (OX[q] - X[q]) * grip end
            end
        end
    end
    local r = 1 / h
    for q = 2, N * W do
        if q % W ~= 1 then
            local u, v = (X[q] - OX[q]) * r, (Y[q] - OY[q]) * r
            if u > vm then u = vm elseif u < -vm then u = -vm end
            if v > vm then v = vm elseif v < -vm then v = -vm end
            U[q], V[q] = u, v
        end
    end
end
-- one drawn picture: the cloth moves on by the time since the last one, hanging on the foreseen way of its body
local FREE, MIY = {}, {}
for j = 1, W do FREE[j] = (j > 1) and (CONFIG.GLIDE[j - 1] or 1) or 0 end
local function clothStep()
    if not B.ok then return end
    sizes(S.melon.size)
    if S.fresh or not fin(X[2]) or not fin(Y[N * W]) then S.fresh = false; S.jx = nil; setBody(NEW); hang() end
    if S.jx then
        for q = 1, N * W do X[q], Y[q] = X[q] + S.jx, Y[q] + S.jy end
        S.jx = nil
    end
    if S.dt > CONFIG.CLOTH_STEP then                    -- (a slow picture: two smaller steps)
        for i = 1, 12 do local a, b = WAS[i], WAY[i]; MIX[i] = (a and b) and (a + b) * 0.5 or b end
        setBody(MIX); clothTick(S.dt * 0.5)
        setBody(WAY); clothTick(S.dt * 0.5)
    else
        setBody(WAY); clothTick(S.dt)
    end
    -- the game draws the body at its last step, so the waist is drawn there too; further down the cloth keeps to the even way more and more
    local ox, oy = NEW[1] - WAY[1], NEW[2] - WAY[2]
    setBody(NEW)
    for i = 1, N do
        local a = (i - 1) * W
        DX[a + 1], DY[a + 1] = waistPoint(i)
        for j = 2, W do
            local q, r = a + j, 1 - FREE[j]
            DX[q], DY[q] = X[q] + ox * r, Y[q] + oy * r
        end
    end
    -- no leg shows through its edges: they are drawn outside of the legs as these are on the screen now. The strips between go along,
    -- the less the further they are from that edge, so no gap opens beside it
    local last = (N - 1) * W
    for j = 1, W do MIX[j], MIX[W + j], MIY[j], MIY[W + j] = DX[last + j], DX[j], DY[last + j], DY[j] end
    legLines(1)
    legsPush(DX, DY, N, 1, false); legsPush(DX, DY, 1, -1, false)
    local floorY = B.floor
    for j = 2, W do
        local fx, fy, bx, by = DX[last + j] - MIX[j], DY[last + j] - MIY[j], DX[j] - MIX[W + j], DY[j] - MIY[W + j]
        for i = 1, N do
            local q, p = (i - 1) * W + j, (i - 1) / (N - 1)
            if p > 0 and p < 1 then DX[q], DY[q] = DX[q] + fx * p + bx * (1 - p), DY[q] + fy * p + by * (1 - p) end
            if DY[q] < floorY then DY[q] = max(DY[q], min(Y[q], floorY)) end    -- (never through the ground)
        end
    end
end
local function drawCloth()
    if not B.ok then
        if S.shown then S.shown = false; for k = 1, TOTAL do hide(PIC[k]) end end
        return
    end
    if nPic == 0 then return end
    S.shown = true
    local X, Y = DX, DY
    local s, f, px = B.s, B.face, CONFIG.PIXEL
    local tex, w0, h0, lap = CONFIG.TEX.cloth, CONFIG.WINDOW[1] * px * s, CONFIG.WINDOW[2] * px * CONFIG.LENGTH * s, 2 * CONFIG.LAP * px * CONFIG.LENGTH * s
    for i = 1, N do
        local k = (i - 1) * W
        for j = 1, M do
            local c = PIC[(i - 1) * M + j]
            if c then
                local q = k + j
                local x1, y1, x2, y2 = X[q], Y[q], X[q + 1], Y[q + 1]
                local dx, dy = x2 - x1, y2 - y1
                local len = sqrt(dx * dx + dy * dy)
                if len < 0.001 then
                    -- both ends on one spot: a very short piece that points where the piece above it points
                    if j > 1 then dx, dy = x1 - X[q - 1], y1 - Y[q - 1] end
                    len = sqrt(dx * dx + dy * dy)
                    if len < 0.001 then dx, dy, len = 0, -1, 1 end
                    dx, dy, len = dx / len * 0.001, dy / len * 0.001, 0.001
                end
                -- it gets wider when the way to the strips beside it, measured across the link, is more than their pictures cover
                -- (the two edges keep their width: the strip next to an edge closes the gap on its own)
                local wide = 1
                if i > 1 and i < N then
                    local r, a, b = 1.03 / (len * HALFS[j]), q - W, q + W
                    local n1, n2 = abs((X[a] - x1) * dy - (Y[a] - y1) * dx) * r, abs((X[a + 1] - x2) * dy - (Y[a + 1] - y2) * dx) * r
                    if n2 > n1 then n1 = n2 end
                    if i == 2 then n1 = n1 - 1 else n1 = n1 * 0.5 end
                    if n1 > wide then wide = n1 end
                    n1, n2 = abs((X[b] - x1) * dy - (Y[b] - y1) * dx) * r, abs((X[b + 1] - x2) * dy - (Y[b + 1] - y2) * dx) * r
                    if n2 > n1 then n1 = n2 end
                    if i == N - 1 then n1 = n1 - 1 else n1 = n1 * 0.5 end
                    if n1 > wide then wide = n1 end
                end
                local rest = LEN[q + 1]
                draw(c, tex, (x1 + x2) * 0.5, (y1 + y2) * 0.5, math.deg(atan2(dx, -dy)) - RA[q + 1] * f, w0 * wide * f, h0 * (len + lap) / (rest + lap))
            end
        end
    end
    -- the top piece turns with the waist and covers where the strips begin
    local T = CONFIG.TOP
    local fwd, up = (T[3] - CONFIG.AXIS) * px * s * f, -T[4] * px * CONFIG.LENGTH * s
    draw(PIC[TOTAL], CONFIG.TEX.band, B.x + B.uy * fwd + B.ux * up, B.y - B.ux * fwd + B.uy * up, math.deg(atan2(-B.ux, B.uy)), T[1] * px * s * f, T[2] * px * CONFIG.LENGTH * s)
end

---------------------------------------------------------------------
-- 5. ITS CHIP DOES NOT BURN: a burnt chip would stop everything, so it is felt now and then and cooled
---------------------------------------------------------------------
local FIRE = { temp = nil, t = 0, holdT = 0 }
local function fireWatch()
    if S.t < FIRE.t then return end
    FIRE.t = S.t + 0.33
    local id = inputs and inputs.entity and inputs.entity[CONFIG.CHIP_INPUT]
    local e = id and id ~= 0 and toEntity(id) or nil
    if not e then return end
    if S.t >= FIRE.holdT then FIRE.holdT = S.t + 2; call(e, "freeze", 1); call(e, "setCollisionEnabled", 0) end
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
    if S.t - q.t >= 5 then q.t = S.t; log("[Blue Skirt][error] " .. name .. " (" .. q.n .. "x): " .. tostring(err)) end
end
-- one piece of work for each picture the game draws. Several ticks fall into the same picture: the game's clock stands still meanwhile,
-- and such a tick has nothing new to show. Should the clock never move at all, the script counts its own ticks (and goes back to the
-- game's clock as soon as that one runs).
local CLOCK = { own = 0 }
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
            if S.key and g > S.t and g - S.t < CONFIG.LEAST_TIME and g - S.t < CONFIG.LEAST_TIME * speed() then return nil end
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
    local t = newPicture()
    if not t then return end
    if not S.key then S.key = tostring(math.random(1, 1000000000)); S.t = t - 1 / 60 end
    local dt = t - S.t
    if dt <= 0 or dt > 0.25 then dt = 1 / 60 end        -- (the clock was set back, or the game stood still for a while)
    S.dt = min(dt, 0.05); S.t = t
    S.calls = S.calls + (BUD.n / (S.dt * 60) - S.calls) * 0.3   -- (the calls of the last few pictures, as if 60 were drawn a second)
    local busy = clamp((S.calls - CONFIG.BUSY[1]) / (CONFIG.BUSY[2] - CONFIG.BUSY[1]), 0, 1)
    for k = 1, 3 do OFF[k] = CONFIG.SEND_CALM[k] + (CONFIG.SEND_BUSY[k] - CONFIG.SEND_CALM[k]) * busy end
    BUD.n = 0
    run("pictures", picturesStep)
    run("melon", melonStep)
    run("body", readBody)
    run("cloth", clothStep)
    run("drawing", drawCloth)
    run("fire watch", fireWatch)
end
function OnInit() log("[Blue Skirt] " .. CONFIG.NAME .. " loaded: take a leg of the melon and turn it") end
function OnTick()
    local ok, err = pcall(tick)
    if not ok then log("[Blue Skirt][error] tick: " .. tostring(err)) end
end
function OnSpawned(requestId, entities, reason)
    local ok, err = pcall(function()
        if requestId ~= S.req then return end
        S.req = nil
        local e = seqLen(entities) > 0 and toEntity(entities[1]) or nil
        if e then wear(e) else log("[Blue Skirt] the melon did not come: " .. tostring(reason)) end
    end)
    if not ok then log("[Blue Skirt][error] OnSpawned: " .. tostring(err)) end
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
