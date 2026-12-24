--[[
  BLUE OUTFIT for Melon Sandbox: a long cape, two wide sleeves and your blue skirt together on one melon, all of it cloth with physics.

  WHAT IT DOES: it makes a melon and dresses it. One script moves everything.
    THE SKIRT hangs on the waist with the legs inside: a leg that turns forward lifts the front of it, a leg that turns back lifts the
    back, and when the leg goes down the cloth falls and swings.
    THE CAPE hangs from the shoulders behind the back and lies over the skirt. It streams out when the melon runs or flies, flaps in the
    wind it makes, and falls over the head when the melon hangs upside down.
    THE SLEEVES are wide tubes on both arms: a raised arm makes a curtain that swings, and an arm that points up lets it fall back.

  TRY IT: take an arm or a leg with your finger and turn it. Let the melon walk (its own menu), throw it, or hang it upside down.

  SMOOTH: every picture the phone draws shows the cloth in a new place. The game itself moves a melon's body only about 40 times a second,
  so the script foresees the body's way between two of those steps and lets the cloth hang on that even way.

  LIGHT ON THE GAME: 86 pictures moved by one chip, at most CALL_BUDGET game calls for one drawn picture, and next to no memory (section 1).
]]
local CONFIG = {
    NAME            = "Blue Outfit",
    TICKS           = 75,               -- how many times a second the chip looks for a new picture to draw (the save is built with the same
                                        -- number). A little more than the 60 pictures a phone draws, so none is missed. It works once per
                                        -- drawn picture: the ticks between cost nothing.

    -- WHAT THE MELON WEARS (true / false)
    CAPE            = true,             -- the cape and its collar
    SLEEVES         = true,             -- both sleeves
    SKIRT           = true,             -- the skirt

    -- THE MELON THAT WEARS IT
    MELON_ALIAS     = "living_melon",   -- the game's own name for it
    MELON_AT        = { 0, 0.8 },       -- where it appears, from the middle of the screen
    MELON_TRIES     = 4, MELON_RETRY = 3,

    -- THE CLOTHS. The skirt is measured on your picture: SHAPE = the rows where its joints are, and its left and right edge there. The cape
    -- and the sleeves on mine: LEFT and RIGHT = the edges at the top and at the hem, BULGE = how much they curve, TOP = the row of the
    -- first joint, HEMS = the last row of every strip. AXIS = the column over the middle of the waist, body or arm.
    PIXEL           = 0.5 / 51.1,       -- one pixel of a picture in metres (half as big as a pixel of the melon)
    CLOTHS = {
        {   KIND = "skirt", STRIPS = 6, LINKS = 6, ORDER = 11300,       -- drawing order of the first link (+10 for each next one)
            AXIS = 14, SHAPE = { { 4, 4.6, 22 }, { 16, 3.4, 23.2 }, { 28, 2.2, 24 }, { 40, 1, 24 }, { 52, 0, 24 }, { 64, 0, 24 }, { 76, 0, 24 } },
            WINDOW = { 12, 18 }, REACH = 2.5, LAP = 3,                  -- a piece's window on the picture; what it covers of its neighbours
            LENGTH = 0.863,             -- 1 = as long as drawn (longer than the melon's legs); this just touches the ground
            GRAVITY = 9.0, AIR = 1.2, AIR_FAST = 2.4, AIR_ALONG = 0.75, OPEN = 0.125, WIND = 0.35, FLAP = 0, FLAP_SPEED = 15, FLAP_WAVE = 1,
            LIFT = 0, SPREAD = 0, HOLD = 0.14, TOGETHER = 0.30, EDGE = 0.35, TURN_BACK = 28, TURN_FRONT = 28, SLACK = 0.55, STIFF = 1.45, THICK = 0.040,
            RUB = { 0.30, 0.75 },       -- how much cloth that lies on a leg sticks to it: on a leg that hangs, and on one that is raised
            BACK = 0.032, FRONT = 0.032, UPPER = 0,                     -- the middle of the edge strips stays this far from the middle of a leg
            GLIDE = { 0.17, 0.33, 0.50, 0.67, 0.83, 1 } },              -- from the top to the hem: 0 = drawn exactly on the jumping body, 1 = even
        {   KIND = "cape", STRIPS = 4, LINKS = 7, ORDER = 10800,
            AXIS = 21, TOP = 3, HEMS = { 94, 94, 94, 94 }, LEFT = { 8.6, 0 }, RIGHT = { 19, 23 }, BULGE = { 1.6, 0.64 },
            WINDOW = { 14, 19 }, REACH = 2.5, LAP = 3,
            LENGTH = 1,                 -- 1 = down to the shins; bigger = longer
            GRAVITY = 9.0,              -- its weight
            AIR = 1.2, AIR_FAST = 2.4,  -- how much the air holds it back when it moves slowly, and how much more the faster it goes
            AIR_ALONG = 0.35,           -- how much of the air round the body goes with it (1 = nothing streams behind, 0 = it streams most)
            OPEN = 0.10,                -- how far two strips can be apart at the hem before the cloth between them is pulled tight
            WIND = 0.35,                -- a breath of wind, so it is never quite still
            FLAP = 5.0, FLAP_SPEED = 15, FLAP_WAVE = 1.0,       -- how hard it flaps at speed, how quickly, and how long the waves are
            BREADTH = 1.3,              -- the wind fills it: at speed it opens towards the hem this wide (1 = as wide as it hangs)
            LIFT = 2.5,                 -- in a fall the air from below blows it away from the back, so it opens instead of crumpling
            SPREAD = 0.8,               -- where it lies on the ground it slides out flat behind the melon this fast (metres a second)
            HOLD = 0.14,                -- how much the first link follows the lean of the body, or, on a body that is upside down, its own
                                        -- weight (0..1)
            TOGETHER = 0.30, EDGE = 0.35,                       -- how much a strip follows the two beside it, and the two edges
            TURN_BACK = 45, TURN_FRONT = 12,                    -- right under the collar it goes no further than this to the back / front
            SLACK = 0.55,               -- a crumpled link is still this long (of its full length)
            STIFF = 1.45,               -- two links that follow each other never fold closer than this (2 = no bend at all)
            THICK = 0.030,              -- the line of a strip that lies flat on the ground is this far above it
            RUB = { 0.10, 0.10 },       -- how much it sticks to the body (0..1)
            BACK = 0.066, FRONT = -0.050,                       -- its back edge stays this far behind the middle of the body, its front edge
                                        -- goes no further than this (minus = in front of it)
            LEGS = 0.020, LEGS_FRONT = -0.030,                  -- the same behind the legs: the back edge behind both, the rest behind
                                        -- the one that is further in front
            LEG_UP = 70,                -- a leg raised further to the front than this does not touch the cape
            OVER = 0.020, OVER_FRONT = -0.090,                  -- it lies on the skirt: its back edge stays this far outside of the skirt's
                                        -- back edge, its front edge can go this far behind the skirt
            GLIDE = { 0.14, 0.29, 0.43, 0.57, 0.71, 0.86, 1 } }, -- from the collar to the hem: 0 = drawn exactly on the jumping body, 1 = even
        {   KIND = "sleeve", ARM = 1, STRIPS = 3, LINKS = 3, ORDER = 11810,
            AXIS = 11, TOP = 3, HEMS = { 35, 31, 26 }, LEFT = { 5, 0 }, RIGHT = { 17, 21.5 }, BULGE = { 0.8, 0.32 },
            WINDOW = { 16, 18 }, REACH = 2.5, LAP = 3, LENGTH = 1,
            GRAVITY = 9.0, AIR = 1.2, AIR_FAST = 2.4, AIR_ALONG = 0.75, OPEN = 0.12, WIND = 0.30, FLAP = 0, FLAP_SPEED = 15, FLAP_WAVE = 1,
            LIFT = 0, SPREAD = 0, HOLD = 0.10, TOGETHER = 0.30, EDGE = 0.35, TURN_BACK = 36, TURN_FRONT = 28, SLACK = 0.55, STIFF = 1.45, THICK = 0.030,
            RUB = { 0.30, 0.75 },       -- how much cloth that lies on the arm sticks to it: on an arm that hangs, and on one that is raised
            BACK = 0.026, FRONT = 0.026, UPPER = 0.040,         -- the middle of the edge strips stays this far from the middle of the forearm,
                                        -- and from the upper arm when the sleeve falls back over it
            GLIDE = { 0.33, 0.67, 1 } },
        {   KIND = "sleeve", ARM = 2, SAME = 3, ORDER = 11110 },        -- the far sleeve: like the near one, drawn behind the body
    },
    -- the stiff pieces: a tube on each upper arm, the collar, and the top of the skirt. SIZE in pixels of the picture, UP = how far its
    -- middle is above the shoulder joint (sleeve) or above the middle of the chest (collar), in metres; AT = where the middle of the
    -- skirt's top piece is in the skirt's picture
    UPPER           = { SIZE = { 13, 33 }, UP = -0.122, ORDER = { 11900, 11290 } },
    COLLAR          = { SIZE = { 26, 15 }, UP = 0.063, ORDER = 11950 },
    BAND            = { SIZE = { 24, 12 }, AT = { 12, 6 }, ORDER = 11700 },
    ORD_NEAR_ARM    = 11760,            -- the near arm is drawn at this order (+1, +2), in front of the skirt and behind its sleeve
    ORD_FAR_ARM     = 11100,            -- the far arm: behind the body, in front of the cape
    BEHIND          = "BackGroundItem", -- the game's own layer for things behind the melon: the cape, the far arm and the far sleeve

    -- THE BODY INSIDE (metres, for a melon of size 1)
    HIP_DOWN        = 0.072,            -- the hip joint, this far below the middle of the waist
    LEG_LEN         = 0.26,             -- hip to knee, and knee to ankle
    FOOT            = 0.055,            -- the sole is this far below the ankle
    LEG_LIMIT       = 155,              -- a leg turned further than this no longer pushes the cloth
    NECK_UP         = 0.075,            -- the cape hangs from here: this far above the middle of the chest
    SHOULDER_UP     = 0.046,            -- the shoulder joint, above the middle of the chest
    ARM_HALF        = 0.127,            -- shoulder to the middle of the upper arm, and from there to the elbow
    FOREARM         = 0.245,            -- elbow to the fingers

    -- THE CLOTH'S RULES
    ROUNDS          = 3,                -- how many times the rules of the cloth are applied in one step
    -- cloth that got tangled (after a hard jerk its strips can hold each other up) is let go: a sleeve that is thrown back over the elbow
    -- after FREE[1] seconds, cloth that points upwards on a melon that stands calmly after FREE[2]. Then it goes back to where it hangs,
    -- FREE[3] of the way in 1/60 s
    FREE            = { 0.15, 0.35, 0.10 },
    GRIP            = 0.45,             -- how much the ground holds cloth that lies on it (0..1)
    RAISED          = { 55, 90 },       -- between these two angles an arm or a leg counts more and more as raised: the cloth lies on it and gathers
    FALLS           = { 110, 150 },     -- between these two angles the sleeve lets go of the arm and falls back to the shoulder
    MAX_SPEED       = 8,

    -- SMOOTHNESS
    BODY_STEP       = 0.025,            -- the game moves bodies every 0.025 seconds (the script asks the game for it and checks it by itself)
    CLOTH_STEP      = 0.021,            -- the cloth takes no step longer than this
    MIDDLE          = 0.65,             -- the foreseen way between two body steps: 0 = it runs ahead of the body, 1 = it stays behind it
    LEAST_TIME      = 0.007,            -- never more than one drawing in this time (about 140 a second), however fast the game is

    -- THE GAME'S LIMITS
    CALL_BUDGET     = 170,              -- game calls for one drawn picture. Past this no piece is turned or resized any more, but each one is
                                        -- still put in its place, so none is ever left hanging in the air
    -- a picture is only moved, turned or resized again when it is this far off (metres, degrees, share of its size):
    SEND_CALM       = { 0.002, 0.5, 0.04 },   -- while the cloth hangs quietly, so it comes to rest exactly right
    SEND_BUSY       = { 0.008, 7, 0.16 },     -- while everything moves fast, when nobody can see so little
    BUSY            = { 25, 130 },      -- from this many game calls for a picture it goes from the first to the second
    SCAN_PER_TICK   = 8,                -- how many things of the map it looks at in one go while it looks for its pictures
    CHIP_INPUT      = "self_chip", BODY_TEMP = 22, FIRE_HOT = 25,
    EXPOSE_STATE    = false,            -- (for my tests)
}

---------------------------------------------------------------------
-- 1. SAFE HELPERS: every call to the game is counted, and none of them can stop the script
---------------------------------------------------------------------
local abs, sqrt, min, max, floor = math.abs, math.sqrt, math.min, math.max, math.floor
local cos, sin, pi, deg = math.cos, math.sin, math.pi, math.deg
local atan2 = math.atan2 or function(y, x) return math.atan(y, x) end
local log = print or function() end
local TEXEL = 1 / 51.1                  -- metres per picture pixel at scale 1
local BIG = 4                           -- the pieces are stored this many times as big as they were drawn
local BUD = { n = 0 }
local function clamp(v, a, b) if v ~= v then return a end if v < a then return a elseif v > b then return b end return v end
local function fin(v) return type(v) == "number" and v == v and v > -1e6 and v < 1e6 end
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
-- a table that all chips of the map can read and write
local function common(name)
    if type(shared) ~= "table" then return {} end
    if type(shared[name]) ~= "table" then shared[name] = {} end
    return shared[name]
end

local S = { t = 0, dt = 1 / 60, calls = 0, key = nil, err = {}, req = nil, tries = 0, askT = -99, melon = nil, near = false }

---------------------------------------------------------------------
-- 2. THE CLOTHS: every one is a table with its settings D, its points and its resting shape
---------------------------------------------------------------------
local GIVE = 0.3                        -- when a link is too long: the share its upper point moves (the lower one does the rest)
local CLOTH, SLOT, TOTAL = {}, {}, 0    -- SLOT[drawing order] = the number of the picture that has it
local function slot(order, layer)
    TOTAL = TOTAL + 1
    SLOT[order] = { k = TOTAL, layer = layer }
    return TOTAL
end
local function makeCloth(D)
    local N, M = D.STRIPS, D.LINKS
    local W = M + 1                     -- points of a strip: its top point and the end of each link
    local C = { D = D, N = N, M = M, W = W, ok = false, fresh = true, x = 0, y = 0, ux = 0, uy = 1, mx = 0, my = 0, raised = 0, high = 0, curl = 0, loose = 0,
        X = {}, Y = {}, U = {}, V = {}, OX = {}, OY = {}, DX = {}, DY = {},     -- points, their speeds, where they were, where they are drawn
        RX = {}, RY = {}, RL = {}, RDX = {}, RDY = {}, RA = {}, GX = {}, GY = {}, WIDE = {}, HALF = {},
        LEN = {}, LOW = {}, FAR = {}, OPENS = {}, HALFS = {}, L = {}, nL = 0, FX = {}, FY = {}, PIC = {} }
    for q = 1, N * W do C.X[q], C.Y[q], C.U[q], C.V[q], C.OX[q], C.OY[q], C.DX[q], C.DY[q] = 0, 0, 0, 0, 0, 0, 0, 0 end
    for q = 1, 72 do C.L[q] = 0 end
    for q = 1, 2 * W do C.FX[q], C.FY[q] = 0, 0 end
    -- THE RESTING SHAPE, from the picture: RX, RY = every point measured from the middle of the top (forward, up); RL = how long the link
    -- above it is; RDX, RDY = the way that link hangs; RA = its angle in the picture; WIDE = how far the strip beside it can be away;
    -- HALF = how far its picture reaches to each side
    local px, low = CONFIG.PIXEL, 0
    if not D.SHAPE then for i = 1, N do low = max(low, D.HEMS[i]) end end
    local function edges(y)
        local u = clamp((y - D.TOP) / (low - D.TOP), 0, 1)
        local b = sin(pi * u)
        return D.LEFT[1] + (D.LEFT[2] - D.LEFT[1]) * u - D.BULGE[1] * b, D.RIGHT[1] + (D.RIGHT[2] - D.RIGHT[1]) * u + D.BULGE[2] * b
    end
    for j = 1, W do
        local wide = 0
        for i = 1, N do
            local q, x, y = (i - 1) * W + j, 0, 0
            if D.SHAPE then
                local r = D.SHAPE[j]
                wide = (r[3] - r[2]) / N
                x, y = r[2] + wide * (i - 0.5), r[1]
            else
                y = D.TOP + (D.HEMS[i] - D.TOP) * (j - 1) / M
                local a, b = edges(y)
                x, wide = a + (b - a) * (i - 0.5) / N, wide + (b - a) / N / N
            end
            C.RX[q], C.RY[q] = (x - D.AXIS) * px, -(y - (D.TOP or 0)) * px * D.LENGTH
        end
        C.WIDE[j] = wide * px + (D.OPEN - wide * px) * (j - 1) / M
        C.HALF[j] = (wide * 0.5 + D.REACH) * px
    end
    for i = 1, N do
        for j = 2, W do
            local q = (i - 1) * W + j
            local dx, dy = C.RX[q] - C.RX[q - 1], C.RY[q] - C.RY[q - 1]
            local d = sqrt(dx * dx + dy * dy)
            C.RL[q], C.RDX[q], C.RDY[q], C.RA[q] = d, dx / d, dy / d, deg(atan2(dx, -dy))
        end
        -- GX, GY = the pull that makes the whole strip come to rest in just that shape (a link pulls the point above it only
        -- GIVE / (1 - GIVE) as much as the point below it: counted from the hem up)
        local r, below = GIVE / (1 - GIVE), 0
        for j = W, 2, -1 do
            local q, pull = (i - 1) * W + j, 1 + r * below
            C.GX[q], C.GY[q] = C.RDX[q] * pull, C.RDY[q] * pull
            if j < W then C.GX[q], C.GY[q] = C.GX[q] - C.RDX[q + 1] * r * below, C.GY[q] - C.RDY[q + 1] * r * below end
            below = pull
        end
    end
    C.FREE = { 0 }
    for j = 2, W do C.FREE[j] = D.GLIDE[j - 1] or 1 end
    C.first = TOTAL + 1
    for k = 0, N * M - 1 do slot(D.ORDER + k * 10, (D.KIND == "cape" or D.ARM == 2) and CONFIG.BEHIND or nil) end
    return C
end
do
    for _, D in ipairs(CONFIG.CLOTHS) do
        if D.SAME then for k, v in pairs(CONFIG.CLOTHS[D.SAME]) do if D[k] == nil then D[k] = v end end end
        if (D.KIND == "skirt" and CONFIG.SKIRT) or (D.KIND == "cape" and CONFIG.CAPE) or (D.KIND == "sleeve" and CONFIG.SLEEVES) then
            CLOTH[#CLOTH + 1] = makeCloth(D)
        end
    end
end
local STIFFS = {}                       -- the stiff pieces: the two upper sleeves, the collar and the top of the skirt
if CONFIG.SLEEVES then
    STIFFS[1] = { arm = 1, D = CONFIG.UPPER, k = slot(CONFIG.UPPER.ORDER[1]) }
    STIFFS[2] = { arm = 2, D = CONFIG.UPPER, k = slot(CONFIG.UPPER.ORDER[2], CONFIG.BEHIND) }
end
if CONFIG.CAPE then STIFFS[3] = { D = CONFIG.COLLAR, k = slot(CONFIG.COLLAR.ORDER) } end
if CONFIG.SKIRT then STIFFS[4] = { D = CONFIG.BAND, k = slot(CONFIG.BAND.ORDER) } end
if CONFIG.EXPOSE_STATE then __skirt_state = S; __skirt_bud = BUD; __cs_cloth = CLOTH end

---------------------------------------------------------------------
-- 3. ITS PICTURES: hidden one-part things in the save, found by their drawing order. Each one is kept by one script only.
---------------------------------------------------------------------
local PIC, nPic = {}, 0
local SCAN = { i = 0, passes = 0 }
local function tryPicture(v)
    local e = toEntity(v)
    if not e then return end
    BUD.n = BUD.n + 1
    local ok, _, o = pcall(e.getSortingLayer, e)             -- (looked at once only: nothing to keep)
    if not ok or not fin(o) then return end
    o = floor(o + 0.5)
    local s = SLOT[o]
    if not s or PIC[s.k] then return end
    local cl = common("outfit_claims")
    local q = cl[e._id]
    if type(q) == "table" and q.key ~= S.key and abs(S.t - (q.t or -99)) < 2.5 then SCAN.busy = true; return end
    cl[e._id] = { key = S.key, t = S.t }
    -- (its place, turn and size in the game: numbers that nothing has, so all of it is sent the first time it is drawn)
    PIC[s.k] = { e = e, pos = e.setPosition, ang = e.setAngle, scl = e.setScale, x = 1e9, y = 1e9, a = 1e4, sx = 0, sy = 0 }; nPic = nPic + 1
    call(e, "setDraggable", 0); call(e, "freeze", 1); call(e, "setCollisionEnabled", 0); call(e, "setVisible", 0)
    if s.layer then call(e, "setSortingLayer", s.layer, o) end
end
local function picturesStep()
    if SCAN.done then
        -- (its claims are renewed once a second)
        if S.t >= (SCAN.keepT or 0) then
            SCAN.keepT = S.t + 1
            local cl = common("outfit_claims")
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
        if not ok or type(l) ~= "table" then SCAN.done = true; log("[Outfit] the game gives no list of things: no pictures"); return end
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
            log("[Outfit] pictures ready: " .. nPic .. "/" .. TOTAL)
        end
    end
end
local function hide(c) if c and c.vis ~= false then c.vis = false; call(c.e, "setVisible", 0) end end
-- draws a picture of pw x ph pixels w x h metres big at (x, y), turned a degrees; only what really changed is sent to the game
local OFF = { 0.002, 0.5, 0.04 }        -- how far off a picture may be right now (metres, degrees, share of its size)
local function draw(c, pw, ph, x, y, a, w, h)
    if not c then return end
    local z = x + y + a + w + h
    if z ~= z or z > 1e6 or z < -1e6 then return end                        -- (not a number: never sent to the game)
    local off, e, n = OFF, c.e, BUD.n
    if not c.vis and n >= CONFIG.CALL_BUDGET then return end               -- (not shown yet: it can wait for the next picture)
    local d = off[1]
    local dx, dy = x - c.x, y - c.y
    if dx > d or dx < -d or dy > d or dy < -d then c.x, c.y = x, y; n = n + 1; pcall(c.pos, e, x, y) end
    -- (its turn and its size can wait when the game calls run out: its place cannot, or it would hang in the air)
    if n < CONFIG.CALL_BUDGET or not c.vis then
        local turn = a - c.a
        if turn < 0 then turn = -turn end
        if turn > 180 then turn = turn - 360; if turn < 0 then turn = -turn end end
        if turn > off[2] then c.a = a; n = n + 1; pcall(c.ang, e, a) end
        local sx, sy = w / (pw * BIG * TEXEL), h / (ph * BIG * TEXEL)
        dx, dy, d = sx - c.sx, sy - c.sy, off[3]
        local lx, ly = c.sx * d, c.sy * d
        if lx < 0 then lx = -lx end
        if dx > lx or dx < -lx or dy > ly or dy < -ly then c.sx, c.sy = sx, sy; n = n + 1; pcall(c.scl, e, sx, sy) end
    end
    BUD.n = n
    if not c.vis then c.vis = true; call(e, "setVisible", 1) end
end

---------------------------------------------------------------------
-- 4. THE MELON: made once, its body parts are learnt by name
---------------------------------------------------------------------
local WANTED = { lowerbody = "waist", middlebody = "belly", upperbody = "chest", legf = "thighF", lowerlegf = "shinF", legb = "thighB", lowerlegb = "shinB",
    armf = "armF", handf = "handF", armb = "armB", handb = "handB", footf = "footF", footb = "footB" }
local function learnParts(R)
    local seen, list, n = {}, { R.root }, 1
    seen[R.id] = true
    local i = 1
    while i <= n and i <= 40 do
        local p = list[i]
        local nm = string.lower(tostring(call(p, "getName") or ""))
        local slotName = WANTED[nm]
        if slotName and not R[slotName] then R[slotName] = p end
        local ch = call(p, "getChildren")
        for q = 1, min(seqLen(ch), 16) do
            local id = idOf(ch[q])
            if id and id ~= 0 and id ~= -1 and not seen[id] then seen[id] = true; n = n + 1; list[n] = ent(id) end
        end
        i = i + 1
    end
    R.n = n
end
-- how big this melon is (they are not all the same height): waist to belly and belly to chest. Only a body in one piece counts: then both
-- say the same. A bent one looks a little smaller than it is, so the biggest look is kept.
local function measure(R)
    local x1, y1 = getPos(R.waist); local x2, y2 = getPos(R.belly); local x3, y3 = getPos(R.chest)
    if not (x1 and x2 and x3) then return end
    local a, b = sqrt((x2 - x1) ^ 2 + (y2 - y1) ^ 2) / 0.176, sqrt((x3 - x2) ^ 2 + (y3 - y2) ^ 2) / 0.176
    if b > a then a, b = b, a end
    if b > 0.65 and a < 1.6 and a - b < 0.08 and (not R.sized or a > R.size) then R.size, R.sized = clamp(a, 0.7, 1.5), true end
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
    if sure and not (R.waist and R.chest and R.armF) then return false end      -- (some other thing has its number now)
    S.melon, S.fresh = R, true
    log("[Outfit] the melon is there" .. (R.waist and "" or ": waiting for its body"))
    return true
end
-- when the game starts this script again, it takes its own melon back instead of making a second one
local function takeBack()
    local list, wait = common("outfit_wearers"), false
    for k, q in pairs(list) do
        if type(q) == "table" and q.key ~= S.key then
            local age = S.t - (q.t or -99)
            if age >= 0 and age <= 1.5 and not q.free then wait = true          -- (another outfit of the map, or its own from a moment ago)
            else
                list[k] = nil
                local e = ent(tonumber(k) or 0)
                if isValid(e) and wear(e, true) then return true, wait end
            end
        end
    end
    return false, wait
end
-- the near arm is drawn in front of everything else on the body, the far arm behind it (in front of the cape)
local ARMS = { { "armF", 1 }, { "handF", 2 }, { "armB", 3 }, { "handB", 4 } }
local function raiseArms(R)
    if R.armUp or not (R.armF and R.handF and R.armB and R.handB) then return end
    R.armUp = {}
    for i = 1, 4 do
        local p = R[ARMS[i][1]]
        local l, o = call(p, "getSortingLayer")
        if fin(o) then
            R.armUp[i] = { p, l, o }
            if i <= 2 then call(p, "setSortingLayer", l, CONFIG.ORD_NEAR_ARM + i)
            elseif CONFIG.SLEEVES or CONFIG.CAPE then call(p, "setSortingLayer", CONFIG.BEHIND, CONFIG.ORD_FAR_ARM + i - 3) end
        end
    end
end
local function melonStep()
    local R = S.melon
    if not R then
        if S.gone then return end
        if not S.adopted then
            S.bornT = S.bornT or S.t
            local found, wait = takeBack()
            if found then S.adopted = true; return end
            if (wait and S.t - S.bornT < 2) or S.t - S.bornT < 0.3 then return end
            S.adopted = true
        end
        if S.t - S.askT < CONFIG.MELON_RETRY or S.tries >= CONFIG.MELON_TRIES or not (spawn and spawn.create) then return end
        S.askT, S.tries = S.t, S.tries + 1
        local x, y = camPos()
        BUD.n = BUD.n + 1
        local ok, id = pcall(spawn.create, CONFIG.MELON_ALIAS, x + CONFIG.MELON_AT[1], y + CONFIG.MELON_AT[2])
        if ok and id and id ~= 0 then S.req = id else log("[Outfit] the game did not make a melon: " .. tostring(id)) end
        return
    end
    -- (a melon that was just made can still be growing its parts)
    if not (R.waist and R.chest and R.handB and R.handF) and S.t - R.t0 < 6 and S.t >= (R.moreT or 0) then R.moreT = S.t + 0.25; learnParts(R) end
    if not R.waist or not R.chest then return end
    if S.t >= (R.lookT or 0) then
        R.lookT = S.t + 0.5
        R.there = isValid(R.waist)
        facing(R)
        if S.t - R.t0 < 4 then measure(R) end
        local w = common("outfit_wearers"); local k = tostring(R.id)
        local q = w[k]; if type(q) ~= "table" then q = {}; w[k] = q end
        q.key, q.t, q.free = S.key, S.t, nil
        raiseArms(R)
    end
end

---------------------------------------------------------------------
-- 5. WHERE THE BODY IS
---------------------------------------------------------------------
-- THE BODY'S OWN STEPS. The phone draws about 60 pictures a second (some 90 or 120), but the game moves a body only about 40 times a
-- second. Seen from the cloth a walking melon jumps, jumps, stands still, jumps, jumps, stands still. So the script finds out when the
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
-- NEW and OLD = the places of its parts (x, y each) at the last body step and at the one before; WAY = the foreseen places in this picture
local PARTS = { "waist", "belly", "chest", "thighF", "shinF", "thighB", "shinB", "armF", "handF", "armB", "handB" }
local nP = 22
local NEW, OLD, GOT, WAY, WAS, MIX = {}, {}, {}, {}, {}, {}
for i = 1, nP do NEW[i], OLD[i], GOT[i], WAY[i], WAS[i], MIX[i] = false, false, false, false, false, false end
-- B = the hips (x, y; ux, uy = the way up the lower body) and the chest (cx, cy; cux, cuy = the way up the upper body); LEG, ARM = its limbs
local B = { ok = false, vx = 0, vy = 0 }
local LEG = { { on = false }, { on = false } }
local ARM = { { on = false }, { on = false } }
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
    L.turn = deg(atan2(fwd, down))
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
-- an arm: (dx, dy) = the way down the upper arm, (ex, ey) = the elbow, (gx, gy) = the way down the forearm, (ux, uy) = the way up the sleeve
local function readArm(A, P, i, s)
    A.on, A.low = false, false
    local mx, my = P[i], P[i + 1]
    if not mx then return end
    local sx, sy = B.cx + B.cux * CONFIG.SHOULDER_UP * s, B.cy + B.cuy * CONFIG.SHOULDER_UP * s
    local dx, dy = mx - sx, my - sy
    local d = sqrt(dx * dx + dy * dy)
    if d > 0.07 * s and d < 0.19 * s then dx, dy = dx / d, dy / d
    elseif A.torn then dx, dy = sin(A.torn), -cos(A.torn)       -- (torn off: it keeps its sleeve)
    else dx, dy = -B.cux, -B.cuy end
    local half = CONFIG.ARM_HALF * s
    A.on, A.dx, A.dy, A.x, A.y = true, dx, dy, mx - dx * half, my - dy * half
    local ex, ey = mx + dx * half, my + dy * half
    A.ex, A.ey, A.ux, A.uy = ex, ey, -dx, -dy
    local hx, hy = P[i + 2], P[i + 3]
    if not hx then return end
    local gx, gy = hx - ex, hy - ey
    d = sqrt(gx * gx + gy * gy)
    if d < 0.04 * s or d > 0.23 * s then return end     -- (its forearm is gone: the sleeve hangs empty)
    A.low, A.gx, A.gy = true, gx / d, gy / d
    local ux, uy = -(dx + A.gx), -(dy + A.gy)           -- (at a bent elbow the sleeve turns by half of the bend)
    d = sqrt(ux * ux + uy * uy)
    if d > 0.2 then A.ux, A.uy = ux / d, uy / d end
end
local function setBody(P)                               -- P = NEW (where it is drawn) or WAY (where the cloth sees it)
    local R = S.melon
    local s, x, y, bx, by, cx, cy = R.size, P[1], P[2], P[3], P[4], P[5], P[6]
    local ux, uy = 0, 1
    local d = bx and sqrt((bx - x) ^ 2 + (by - y) ^ 2) or 0
    if d > 0.05 and d < 0.4 * s then ux, uy = (bx - x) / d, (by - y) / d
    elseif S.hipTurn then ux, uy = -sin(S.hipTurn), cos(S.hipTurn) end      -- (its belly is gone: the turn of the hips will do)
    B.x, B.y, B.ux, B.uy, B.s, B.face = x, y, ux, uy, s, R.face
    B.hx, B.hy = x - ux * CONFIG.HIP_DOWN * s, y - uy * CONFIG.HIP_DOWN * s
    readLeg(LEG[1], P, 7, B.hx, B.hy, s, R.face)
    readLeg(LEG[2], P, 11, B.hx, B.hy, s, R.face)
    -- the chest, from the belly up
    d = (bx and cx) and sqrt((cx - bx) ^ 2 + (cy - by) ^ 2) or 0
    if d > 0.05 and d < 0.4 * s then ux, uy = (cx - bx) / d, (cy - by) / d; B.whole = true
    else
        B.whole = false
        if S.chestTurn then ux, uy = -sin(S.chestTurn), cos(S.chestTurn) end
    end
    B.up = cx and true or false
    if cx then
        B.cx, B.cy, B.cux, B.cuy = cx, cy, ux, uy
        B.bx, B.by = B.whole and bx or nil, B.whole and by or nil
        readArm(ARM[1], P, 15, s); readArm(ARM[2], P, 19, s)
    else ARM[1].on, ARM[2].on = false, false end
    -- where each cloth hangs
    for n = 1, #CLOTH do
        local C = CLOTH[n]
        local kind = C.D.KIND
        if kind == "skirt" then C.ok, C.x, C.y, C.ux, C.uy = true, x, y, B.ux, B.uy
        elseif kind == "cape" then
            C.ok = B.up
            if B.up then C.x, C.y, C.ux, C.uy = cx + ux * CONFIG.NECK_UP * s, cy + uy * CONFIG.NECK_UP * s, ux, uy end
        else
            local A = ARM[C.D.ARM]
            C.ok = A.on
            if A.on then C.x, C.y, C.ux, C.uy = A.ex, A.ey, A.ux, A.uy end
        end
    end
end
-- where the ground is (the script cannot ask the game): the lowest place its body reached round here. A melon that lies still lies on
-- something, so then it is right under its body.
local function findGround(H)
    local s, uy = B.s, B.uy
    local low = B.y - 0.082 * s + min(0, uy * 0.62 * s)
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
    if not (R and R.waist and R.chest) or R.there == false then
        if R and R.there == false then
            if S.t >= (R.goneT or 0) then R.goneT = S.t + 0.02; R.lost = R.lost + 1 end
            if R.lost > 3 then S.melon, S.gone = nil, true; log("[Outfit] its melon is gone") end
        end
        return
    end
    R.lost = 0
    -- its places in this picture. Is any of them somewhere else than at its last step? Then it took one
    local first = S.fresh or not NEW[1]
    local moved = first
    for i = 1, 11 do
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
        for i = 1, nP do OLD[i] = first and GOT[i] or NEW[i]; NEW[i] = GOT[i] end
        S.hipTurn, S.chestTurn = nil, nil
        local x, y = NEW[1], NEW[2]
        if not NEW[3] or abs(NEW[3] - x) + abs(NEW[4] - y) > 0.6 then local a = call(R.waist, "getAngle"); if fin(a) then S.hipTurn = a * pi / 180 end end
        if NEW[5] and (not NEW[3] or abs(NEW[5] - NEW[3]) + abs(NEW[6] - NEW[4]) > 0.6) then
            local a = call(R.chest, "getAngle"); if fin(a) then S.chestTurn = a * pi / 180 end
        end
        for c = 1, 2 do                                    -- (an arm that was torn off: the game tells how it is turned)
            local A, i = ARM[c], 11 + 4 * c
            A.torn = nil
            if NEW[i] and NEW[5] and (NEW[i] - NEW[5]) ^ 2 + (NEW[i + 1] - NEW[6]) ^ 2 > (0.26 * R.size) ^ 2 then
                local a = call(R[PARTS[6 + 2 * c]], "getAngle"); if fin(a) then A.torn = a * pi / 180 end
            end
        end
        local mx, my = x - OLD[1], y - OLD[2]
        if abs(mx) > 0.9 or abs(my) > 0.9 then             -- (put somewhere else in one go: the cloth goes with it)
            S.jx, S.jy = mx, my
            for i = 1, nP - 1, 2 do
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
    for i = 1, nP do
        local n, o = NEW[i], OLD[i]
        WAS[i] = WAY[i]
        WAY[i] = (n and o) and n + (n - o) * k or n
    end
end

---------------------------------------------------------------------
-- 6. THE CLOTH. Points X, Y (strip by strip, top point first) with their speeds U, V. For every picture: each point flies on by
--    itself, then the rules pull it back: links keep their length, strips stay beside each other, the body stays inside.
---------------------------------------------------------------------
local function topPoint(C, i)
    local q, s = (i - 1) * C.W + 1, B.s
    local fwd, up = C.RX[q] * s * B.face, C.RY[q] * s
    local x, y = C.x + C.uy * fwd + C.ux * up, C.y - C.ux * fwd + C.uy * up
    if C.D.KIND ~= "skirt" then y = max(y, B.floor + C.D.THICK * s) end      -- (never in the ground)
    return x, y
end
-- the cloth as it hangs by itself (when it first appears)
local function hang(C)
    local s, open = B.s, B.face * C.uy
    for i = 1, C.N do
        local k = (i - 1) * C.W
        local x, y = topPoint(C, i)
        for j = 1, C.W do
            local q = k + j
            if j > 1 then x, y = x + C.RDX[q] * C.RL[q] * open * s, y + C.RDY[q] * C.RL[q] * s end
            C.X[q], C.Y[q], C.U[q], C.V[q] = x, y, 0, 0
        end
    end
    C.lx, C.ly = C.x, C.y
end
-- the measures of the cloth on this melon: how long each link is (LEN), how far it may go slack (LOW), how far apart a point and the one
-- after the next stay (FAR), how far the pleats open (OPENS, squared), how wide the pictures are at each link (HALFS)
local function sizes(C, s)
    if C.sized == s then return end
    C.sized = s
    for q = 1, C.N * C.W do local l = (C.RL[q] or 0) * s; C.LEN[q], C.LOW[q], C.FAR[q] = l, l * C.D.SLACK, l * C.D.STIFF end
    for j = 1, C.W do C.OPENS[j], C.HALFS[j] = (C.WIDE[j] * s) ^ 2, (C.HALF[j] + (C.HALF[j + 1] or C.HALF[j])) * 0.5 * s end
end
-- the body inside as lines. C.L holds six numbers for each: x, y, direction x, y, length, hold on the cloth.
-- the skirt: both thighs and shins. The cape: neck to belly, belly to hips (nBack lines), the thighs and shins (up to nLegs), then the back
-- edge of the skirt. A sleeve: elbow to fingers, then shoulder to elbow
local function addLine(C, x, y, dx, dy, len, rub)
    local p, L = C.nL * 6, C.L
    L[p + 1], L[p + 2], L[p + 3], L[p + 4], L[p + 5], L[p + 6] = x, y, dx, dy, len, rub
    C.nL = C.nL + 1
end
local function lineTo(C, x1, y1, x2, y2, rub)
    local dx, dy = x2 - x1, y2 - y1
    local d = sqrt(dx * dx + dy * dy)
    if d > 0.01 then addLine(C, x1, y1, dx / d, dy / d, d, rub) end
end
local function lines(C, k60)
    local D, s = C.D, B.s
    C.nL = 0
    if D.KIND == "skirt" then
        for n = 1, 2 do
            local L = LEG[n]
            if L.on then
                local rub = 1 - (1 - D.RUB[1] - (D.RUB[2] - D.RUB[1]) * L.raised) ^ k60
                addLine(C, L.x1, L.y1, L.dx, L.dy, L.len, rub)
                if L.low then addLine(C, L.x2, L.y2, L.ex, L.ey, L.len + CONFIG.FOOT * s, rub) end
            end
        end
        C.nBack = C.nL
    elseif D.KIND == "cape" then
        local rub = 1 - (1 - D.RUB[1]) ^ k60
        if B.whole and B.bx then
            lineTo(C, C.x, C.y, B.bx, B.by, rub); lineTo(C, B.bx, B.by, B.hx, B.hy, rub)
        else addLine(C, C.x, C.y, -C.ux, -C.uy, 0.2 * s, rub) end                  -- (torn in two: only the chest is left of it)
        C.nBack, C.nFront = C.nL, C.nL
        if B.whole then
            local P, Q = LEG[1], LEG[2]
            P, Q = P.on and P.turn < D.LEG_UP and P, Q.on and Q.turn < D.LEG_UP and Q
            if Q and (not P or Q.turn > P.turn) then P, Q = Q, P end               -- P = the thigh that is further in front
            local p, q = P and P.low and P, Q and Q.low and Q                       -- p = the shin that is further in front
            if q and (not p or (q.x2 + q.x3 - p.x2 - p.x3) * B.face * B.uy > 0) then p, q = q, p end
            if P then addLine(C, P.x1, P.y1, P.dx, P.dy, P.len, rub) end
            if p then addLine(C, p.x2, p.y2, p.ex, p.ey, p.len, rub) end
            C.nFront = C.nL
            if Q then addLine(C, Q.x1, Q.y1, Q.dx, Q.dy, Q.len, rub) end
            if q then addLine(C, q.x2, q.y2, q.ex, q.ey, q.len, rub) end
        end
        C.nLegs = C.nL
        -- the skirt under it: only where its back edge hangs down or lies backwards (crumpled cloth carries nothing), under an upright body
        local K = CLOTH[1]
        if K.D.KIND == "skirt" and not K.fresh and B.whole and B.uy > 0.3 then
            local X, Y, f, ux, uy = K.X, K.Y, B.face, B.ux, B.uy
            for q = 1, K.M do
                local dx, dy = X[q + 1] - X[q], Y[q + 1] - Y[q]
                local d = sqrt(dx * dx + dy * dy)
                if d > 0.02 and (dx * uy - dy * ux) * f < 0.5 * d and dx * ux + dy * uy < 0.5 * d then
                    addLine(C, X[q], Y[q], dx / d, dy / d, d, rub)
                end
            end
        end
    else
        local A = ARM[D.ARM]
        C.nBack = 0
        if A.low then
            local a = deg(atan2(abs(A.gx), -A.gy))                                 -- 0 = the forearm hangs, 90 = level, 180 = it points up
            local rub = D.RUB[1] + (D.RUB[2] - D.RUB[1]) * C.raised
            rub = rub * (1 - 0.9 * clamp((a - CONFIG.FALLS[1]) / (CONFIG.FALLS[2] - CONFIG.FALLS[1]), 0, 1))
            addLine(C, A.ex, A.ey, A.gx, A.gy, CONFIG.FOREARM * s, 1 - (1 - rub) ^ k60)
        end
        C.nBack = C.nL
        addLine(C, A.x, A.y, A.dx, A.dy, 2 * CONFIG.ARM_HALF * s, 0)
    end
end
-- keeps strip i outside of the lines from .. to (way = 1: on their front side, -1: on their back side), gap metres away from them (less
-- than 0 = it may go that far to the other side). Cloth that lies on a limb goes with it and slides along it only slowly.
-- X, Y = the points to push (the cloth itself, or only the picture that is about to be drawn)
local function push(C, X, Y, i, way, gap0, from, to, slides)
    local L, OX, OY, k, W = C.L, C.OX, C.OY, (i - 1) * C.W, C.W
    way = way * B.face
    local reach = max(gap0, 0)
    for n = from, to do
        local p = (n - 1) * 6
        local ax, ay, dx, dy, len, rub = L[p + 1], L[p + 2], L[p + 3], L[p + 4], L[p + 5], L[p + 6]
        local nx, ny = -dy * way, dx * way             -- the side of the limb this strip lies on
        for q = k + 2, k + W do
            local x, y = X[q], Y[q]
            local rx, ry = x - ax, y - ay
            local out = rx * nx + ry * ny
            if out < gap0 then
                local along, gap = rx * dx + ry * dy, gap0
                if along >= 0 and along <= len + reach then
                    if along > len then gap = sqrt(max(0, gap * gap - (along - len) * (along - len))) end      -- (round the end)
                    if out < gap then
                        local slide = slides and ((x - OX[q] - C.mx) * dx + (y - OY[q] - C.my) * dy) * rub or 0
                        X[q], Y[q] = x + nx * (gap - out) - dx * slide, y + ny * (gap - out) - dy * slide
                    end
                end
            end
        end
    end
end
-- right under its top the cloth cannot stick out: its first link stays between the limb inside, the way the top points and the way it
-- hangs, and TURN_BACK / TURN_FRONT more. (angles as seen from the top: 0 = straight down, forward = plus)
local function topLimits(C)
    local D = C.D
    local hangs = deg(atan2(C.ux * B.face, C.uy))
    local lo, hi = min(0, hangs), max(0, hangs)
    C.raised = 0
    if D.KIND == "skirt" then
        for n = 1, 2 do
            local L = LEG[n]
            if L.on then
                lo, hi = min(lo, L.turn), max(hi, L.turn)
                L.raised = clamp((abs(L.turn) - CONFIG.RAISED[1]) / (CONFIG.RAISED[2] - CONFIG.RAISED[1]), 0, 1)
                C.raised = max(C.raised, L.raised)
            end
        end
    elseif D.KIND == "sleeve" then
        local A = ARM[D.ARM]
        if A.low then
            local turn = deg(atan2((A.gx * C.uy - A.gy * C.ux) * B.face, -(A.gx * C.ux + A.gy * C.uy)))
            lo, hi = min(lo, turn), max(hi, turn)
            C.raised = clamp((deg(atan2(abs(A.gx), -A.gy)) - CONFIG.RAISED[1]) / (CONFIG.RAISED[2] - CONFIG.RAISED[1]), 0, 1)
        end
    end
    C.lo, C.hi, C.limit = (lo - D.TURN_BACK) * pi / 180, (hi + D.TURN_FRONT) * pi / 180, C.uy > 0.2
end
local function keepTop(C, X, Y)
    local f, ux, uy, lo, hi, W = B.face, C.ux, C.uy, C.lo, C.hi, C.W
    for i = 1, C.N do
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
-- TANGLED CLOTH: a sleeve that a hard jerk threw back over the elbow would stay there like a saddle, its front edge in front of the arm, its
-- back edge behind it, each one held up by the other. A hem that was curled up by a hard landing would stay curled the same way.
-- C.loose = how far the strips let go of each other (0 .. 1) and are drawn back to where they hang, until nothing is up there any more
local function letGo(C, h)
    local kind, X, Y, LEN, W, M, FREE = C.D.KIND, C.X, C.Y, C.LEN, C.W, C.M, CONFIG.FREE
    local A = kind == "sleeve" and ARM[C.D.ARM]
    local calm = B.vx * B.vx + B.vy * B.vy < 0.25
    if A then calm = calm and A.low and A.gy < -0.7
    elseif kind == "skirt" then                                             -- (on a raised thigh or a shin folded up it may lie as it likes)
        calm = calm and B.uy > 0.7 and C.raised == 0
        for i = 1, 2 do local L = LEG[i]; if L.low and L.ey > -0.6 then calm = false end end
    else calm = calm and B.uy > 0.7 and not (LEG[1].on and LEG[1].turn < -40) and not (LEG[2].on and LEG[2].turn < -40) end
    -- 1. any link that points upwards, though it could hang
    local curl = false
    if calm then
        local most = (C.curl > 0) and 0.05 or 0.25
        for k = 0, (C.N - 1) * W, W do
            for q = k + 2, k + W do
                if Y[q] - Y[q - 1] > most * LEN[q] then curl = true; break end
            end
            if curl then break end
        end
    end
    if curl then                                                            -- (cloth that reaches the ground lies there in folds: no tangle)
        local ux, uy, f = C.ux, C.uy, B.face
        for k = 0, (C.N - 1) * W, W do
            local y = Y[k + 1]
            for q = k + 2, k + W do y = y + (uy * C.RDY[q] - ux * C.RDX[q] * f) * LEN[q] end
            if y < B.floor - 0.04 * B.s then curl = false; break end
        end
    end
    C.curl = curl and C.curl + h or 0
    -- 2. a sleeve whose hem is on the other side of the elbow than the hand, and does not hang (on a raised arm it belongs there, and so it
    -- does in a fall)
    local back = 0
    if A and A.low and A.gy < 0.1 and C.my > -2 * h then
        for i = 1, C.N do
            local b = i * W
            local dx, dy, len = X[b] - X[b - M], Y[b] - Y[b - M], LEN[b] * M
            if dy > (C.high > 0 and -0.6 or -0.3) * len then back = max(back, -(dx * A.gx + dy * A.gy) / len + (C.high > 0 and 0.2 or 0)) end
        end
    end
    C.high = (back > 0.2) and C.high + h or 0
    C.loose = max(clamp((C.high - FREE[1]) * 10, 0, 1), clamp((C.curl - FREE[2]) * 10, 0, 1), C.loose - 5 * h)
end
local function clothTick(C, h)
    -- (lists and numbers used thousands of times a second are kept close at hand)
    local D, N, M, W = C.D, C.N, C.M, C.W
    local X, Y, U, V, OX, OY, GX, GY, LEN, LOW, FAR, OPENS = C.X, C.Y, C.U, C.V, C.OX, C.OY, C.GX, C.GY, C.LEN, C.LOW, C.FAR, C.OPENS
    local RDX, RDY = C.RDX, C.RDY
    local sz, f, ux, uy, k60 = B.s, B.face, C.ux, C.uy, h * 60
    -- (the numbers in the settings are meant for 60 cloth steps a second: k60 fits them to the real length of a step)
    local open, hold = f * uy, 1 - (1 - D.HOLD) ^ k60
    local cape, sleeve = D.KIND == "cape", D.KIND == "sleeve"
    local drop = (cape or sleeve) and hold * clamp(0.3 - uy, 0, 1) or 0
    hold = hold * clamp(0.5 + uy, 0, 1)
    local speed = sqrt(B.vx * B.vx + B.vy * B.vy)
    local g, vm = D.GRAVITY, CONFIG.MAX_SPEED + speed
    local ax, ay = B.vx * D.AIR_ALONG, B.vy * D.AIR_ALONG       -- the air round the body
    local air, fast, breath = D.AIR, D.AIR_FAST, D.WIND
    -- at speed the cape flaps: waves run down it from the collar to the hem, stronger the faster it goes
    local flap = D.FLAP * clamp(speed * (1 - D.AIR_ALONG) - 0.3, 0, 3)
    -- in a fall the air from below gets under it and blows it away from the back
    local lift = D.LIFT * clamp(-(B.vx * ux + B.vy * uy) - 0.8, 0, 4) * h / W
    local liftX, liftY = -f * uy * lift, f * ux * lift
    if cape or sleeve then C.mx, C.my = C.x - C.lx, C.y - C.ly else C.mx, C.my = B.vx * h, B.vy * h end
    C.lx, C.ly = C.x, C.y
    letGo(C, h)
    local loose = C.loose
    -- every point flies on by itself: its weight pulls it the way its strip hangs, the wind breathes on it
    for i = 1, N do
        local k = (i - 1) * W
        local wind = breath * (sin(S.t * 1.3 + i * 0.5) + 0.5 * sin(S.t * 2.9 + i * 0.9)) / W
        for j = 2, W do
            local q = k + j
            local x, y = X[q], Y[q]
            local u, v = U[q] - ax, V[q] - ay
            local keep = 1 / (1 + (air + fast * sqrt(u * u + v * v)) * h)
            u = ax + u * keep + (g * GX[q] * open + wind * j) * h + liftX * j
            v = ay + v * keep + g * GY[q] * h + liftY * j
            if flap > 0 then
                local dx, dy = x - OX[k + 1], y - OY[k + 1]
                local d = sqrt(dx * dx + dy * dy) + 0.0001
                local push2 = flap * j / W * sin(S.t * D.FLAP_SPEED - j * D.FLAP_WAVE + i * 0.35) / d * h
                u, v = u - dy * push2, v + dx * push2
            end
            if u > vm then u = vm elseif u < -vm then u = -vm end
            if v > vm then v = vm elseif v < -vm then v = -vm end
            OX[q], OY[q] = x, y
            X[q], Y[q] = x + u * h, y + v * h
        end
        X[k + 1], Y[k + 1] = topPoint(C, i)
        OX[k + 1], OY[k + 1] = X[k + 1], Y[k + 1]
        if loose > 0 then                                                   -- (tangled: see letGo)
            local x, y, back = X[k + 1], Y[k + 1], loose * (1 - (1 - CONFIG.FREE[3]) ^ k60)
            for q = k + 2, k + W do
                x, y = x + (ux * RDY[q] + uy * RDX[q] * f) * LEN[q], y + (uy * RDY[q] - ux * RDX[q] * f) * LEN[q]
                X[q], Y[q] = X[q] + (x - X[q]) * back, Y[q] + (y - Y[q]) * back
            end
        end
        -- the first link leans with the body a little
        local q = k + 2
        local L = LEN[q]
        local cx, cy = ux * RDY[q] + uy * RDX[q] * f, uy * RDY[q] - ux * RDX[q] * f
        X[q] = X[q] + (X[k + 1] + cx * L - X[q]) * hold
        Y[q] = Y[q] + (Y[k + 1] + cy * L - Y[q]) * hold
        -- (on a body that is upside down it falls by its own weight. Without this the cloth props itself up over the top and stays there)
        if drop > 0 then
            X[q] = X[q] + (X[k + 1] - X[q]) * drop
            Y[q] = Y[q] + (Y[k + 1] - L - Y[q]) * drop
        end
    end
    topLimits(C)
    lines(C, k60)
    local nBack, nLegs, nL = C.nBack, C.nLegs, C.nL
    local tog, grip = 1 - (1 - D.TOGETHER) ^ k60, 1 - (1 - CONFIG.GRIP) ^ k60
    local edge, raised, stiff, limit = tog * D.EDGE * (1 - loose), C.raised, D.STIFF * 0.5, C.limit
    local apart, tight = (1 + 4 * loose) ^ 2, 1 - loose
    local spread = D.SPREAD * h / CONFIG.ROUNDS * (open + ux)       -- (behind a standing melon, towards the feet of a lying one)
    local floorY, thick = B.floor, D.THICK * sz
    local ground = floorY + thick
    local last = (N - 1) * W
    -- THE WIND FILLS THE CAPE: without this its strips would close to one thin line behind a running melon. side = which way round it opens:
    -- it stays the way it is open now, unless the collar clearly wants it the other way round
    local fill, side, RX = cape and D.BREADTH * clamp(speed * (1 - D.AIR_ALONG) - 0.3, 0, 1) * sz / M or 0, f, C.RX
    if fill > 0 then
        local dx, dy = X[W] - X[1] + X[last + W] - X[last + 1], Y[W] - Y[1] + Y[last + W] - Y[last + 1]
        local d = (sqrt(dx * dx + dy * dy) + 0.0001) * f
        local nx, ny = -dy / d, dx / d
        if ((X[last + W] - X[W]) * nx + (Y[last + W] - Y[W]) * ny) / ((RX[last + W] - RX[W]) * sz) + (nx * uy - ny * ux) * f < 0 then side = -f end
    end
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
                local dx, dy, far = x1 - x2, y1 - y2, FAR[q] * tight
                local d = dx * dx + dy * dy
                if d < far * far then
                    d = sqrt(d)
                    -- (over a raised arm it is measured on the links as long as they are now: pushed together they gather, they do not stand up)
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
        for i = 2, N - 1 do
            local a = (i - 1) * W + 1
            local x0, y0, x1, y1, x2, y2 = X[a], Y[a], X[a - W], Y[a - W], X[a + W], Y[a + W]
            for q = a + 1, a + M do
                local x, y = X[q], Y[q]
                if not sleeve then
                    X[q] = x + ((X[q - W] + X[q + W]) * 0.5 - x) * tog
                    Y[q] = y + ((Y[q - W] + Y[q + W]) * 0.5 - y) * tog
                else
                    -- (a sleeve can open wide: the strip between hangs as far from its top as the two beside it, so the hem is a curve)
                    local ax, ay, bx, by = X[q - W] - x1, Y[q - W] - y1, X[q + W] - x2, Y[q + W] - y2
                    local mx, my = ax + bx, ay + by
                    local d, r = sqrt(mx * mx + my * my), sqrt(ax * ax + ay * ay) + sqrt(bx * bx + by * by)
                    r = (d > 0.2 * r) and r / d * 0.5 or 0.5
                    X[q] = x + (x0 + mx * r - x) * tog
                    Y[q] = y + (y0 + my * r - y) * tog
                end
            end
        end
        -- ...and the two edges are pulled along by the cloth beside them (a limb that pushes is stronger)
        if N > 2 then
            for a = 2, W do
                local b = last + a
                X[a] = X[a] + (2 * X[a + W] - X[a + 2 * W] - X[a]) * edge; Y[a] = Y[a] + (2 * Y[a + W] - Y[a + 2 * W] - Y[a]) * edge
                X[b] = X[b] + (2 * X[b - W] - X[b - 2 * W] - X[b]) * edge; Y[b] = Y[b] + (2 * Y[b - W] - Y[b - 2 * W] - Y[b]) * edge
            end
        end
        if fill > 0 then
            for i = 1, N - 1 do
                local k = (i - 1) * W
                for j = 2, W do
                    local q, o = k + j, k + j + W
                    local dx, dy = X[q] - X[q - 1] + X[o] - X[o - 1], Y[q] - Y[q - 1] + Y[o] - Y[o - 1]
                    local d = (sqrt(dx * dx + dy * dy) + 0.0001) * side
                    local nx, ny = -dy / d, dx / d
                    local m = (RX[o] - RX[q]) * fill * (j - 1) - (X[o] - X[q]) * nx - (Y[o] - Y[q]) * ny
                    if m > 0 then
                        m = m * 0.3
                        X[q], Y[q], X[o], Y[o] = X[q] - nx * m, Y[q] - ny * m, X[o] + nx * m, Y[o] + ny * m
                    end
                end
            end
        end
        -- the pleats open only so far: then a strip pulls the next one with it
        for i = 1, N - 1 do
            local k = (i - 1) * W
            for j = 2, W do
                local q, o = k + j, k + j + W
                local dx, dy = X[o] - X[q], Y[o] - Y[q]
                local d = dx * dx + dy * dy
                local most = OPENS[j] * apart
                if d > most then
                    local m = 0.5 - 0.5 * sqrt(most / d)
                    X[q], Y[q], X[o], Y[o] = X[q] + dx * m, Y[q] + dy * m, X[o] - dx * m, Y[o] - dy * m
                end
            end
        end
        if limit then keepTop(C, X, Y) end
        if cape then
            -- the back pushes the whole cape: its back edge stays outside, its front edge can go round the side a little
            for i = 1, N do push(C, X, Y, i, -1, (D.BACK + (D.FRONT - D.BACK) * (i - 1) / (N - 1)) * sz, 1, nBack, true) end
            if nLegs > nBack then
                push(C, X, Y, 1, -1, D.LEGS * sz, nBack + 1, nLegs, true)
                for i = 2, N do push(C, X, Y, i, -1, (D.LEGS + (D.LEGS_FRONT - D.LEGS) * (i - 1) / (N - 1)) * sz, nBack + 1, C.nFront, true) end
            end
            -- ...and it lies on the skirt
            if nL > nLegs then
                for i = 1, N do push(C, X, Y, i, -1, (D.OVER + (D.OVER_FRONT - D.OVER) * (i - 1) / (N - 1)) * sz, nLegs + 1, nL, true) end
            end
        else
            -- the legs stay inside the skirt, the arm inside its sleeve (the upper arm too when the sleeve falls back over it)
            push(C, X, Y, N, 1, D.UPPER * sz, nBack + 1, nL, false); push(C, X, Y, 1, -1, D.UPPER * sz, nBack + 1, nL, false)
            if nBack > 0 then push(C, X, Y, N, 1, D.FRONT * sz, 1, nBack, true); push(C, X, Y, 1, -1, D.BACK * sz, 1, nBack, true) end
        end
        for q = 2, N * W do
            if Y[q] < ground and q % W ~= 1 then
                -- (a strip that lies flat is drawn half its width above and below its line)
                local dx, dy = X[q] - X[q - 1], Y[q] - Y[q - 1]
                local d = sqrt(dx * dx + dy * dy)
                local low = floorY + thick * clamp((abs(dx) - 0.3 * d) / (0.6 * d + 0.0001), 0, 1)
                if Y[q] < low then
                    Y[q] = low
                    X[q] = X[q] + (OX[q] - X[q]) * grip
                    if d < 0.97 * LEN[q] or dx * spread > 0 then X[q] = X[q] - spread end      -- (as long as it is slack or folded)
                end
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
-- where the points are drawn: the game draws the body at its last step, so the top of a cloth is drawn there too; further down the cloth
-- keeps to the even way more and more
local function place(C)
    local N, W, X, Y, DX, DY, FREE = C.N, C.W, C.X, C.Y, C.DX, C.DY, C.FREE
    local ox, oy = C.x - C.lx, C.y - C.ly
    for i = 1, N do
        local a = (i - 1) * W
        DX[a + 1], DY[a + 1] = topPoint(C, i)
        for j = 2, W do
            local q, r = a + j, 1 - FREE[j]
            DX[q], DY[q] = X[q] + ox * r, Y[q] + oy * r
        end
    end
    local floorY = B.floor
    if C.D.KIND == "skirt" or (C.D.KIND == "sleeve" and ARM[C.D.ARM].low) then
        -- no arm or leg shows through the edges of its cloth: they are drawn outside of the limb as it is on the screen now. The strips
        -- between go along, the less the further they are from that edge, so no gap opens beside it
        local FX, FY, last = C.FX, C.FY, (N - 1) * W
        for j = 1, W do FX[j], FX[W + j], FY[j], FY[W + j] = DX[last + j], DX[j], DY[last + j], DY[j] end
        lines(C, 1)
        push(C, DX, DY, N, 1, C.D.FRONT * B.s, 1, C.nBack, false); push(C, DX, DY, 1, -1, C.D.BACK * B.s, 1, C.nBack, false)
        for j = 2, W do
            local fx, fy, bx, by = DX[last + j] - FX[j], DY[last + j] - FY[j], DX[j] - FX[W + j], DY[j] - FY[W + j]
            for i = 2, N - 1 do
                local q, p = (i - 1) * W + j, (i - 1) / (N - 1)
                DX[q], DY[q] = DX[q] + fx * p + bx * (1 - p), DY[q] + fy * p + by * (1 - p)
            end
        end
    end
    for q = 2, N * W do
        if DY[q] < floorY then DY[q] = max(DY[q], min(Y[q], floorY)) end            -- (never through the ground)
    end
end
-- one drawn picture: every cloth moves on by the time since the last one, hanging on the foreseen way of its body
local function clothStep()
    if not B.ok then return end
    local nC, s = #CLOTH, S.melon.size
    if S.fresh then
        for n = 1, nC do CLOTH[n].fresh = true end
        S.fresh, S.jx = false, nil
    end
    if S.jx then
        for n = 1, nC do
            local C = CLOTH[n]
            for q = 1, C.N * C.W do C.X[q], C.Y[q] = C.X[q] + S.jx, C.Y[q] + S.jy end
            if C.lx then C.lx, C.ly = C.lx + S.jx, C.ly + S.jy end
        end
        S.jx = nil
    end
    local parts = (S.dt > CONFIG.CLOTH_STEP) and 2 or 1                               -- (a slow picture: two smaller steps)
    for p = 1, parts do
        if p < parts then
            for i = 1, nP do local a, b = WAS[i], WAY[i]; MIX[i] = (a and b) and (a + b) * 0.5 or b end
            setBody(MIX)
        else setBody(WAY) end
        for n = 1, nC do
            local C = CLOTH[n]
            if C.ok then
                sizes(C, s)
                if C.fresh or not fin(C.X[2]) or not fin(C.Y[C.N * C.W]) then C.fresh = false; hang(C) end
                clothTick(C, S.dt / parts)
            else C.fresh = true end
        end
    end
    setBody(NEW)
    for n = 1, nC do local C = CLOTH[n]; if C.ok and not C.fresh then place(C) end end
end

---------------------------------------------------------------------
-- 7. DRAWING
---------------------------------------------------------------------
local function drawCloth(C)
    local D, N, M, W, X, Y, HALFS, LEN, RA = C.D, C.N, C.M, C.W, C.DX, C.DY, C.HALFS, C.LEN, C.RA
    local s, f, px = B.s, B.face, CONFIG.PIXEL
    local pw, ph = D.WINDOW[1], D.WINDOW[2]
    local w0, h0, lap = pw * px * s, ph * px * D.LENGTH * s, 2 * D.LAP * px * D.LENGTH * s
    for i = 1, N do
        local k = (i - 1) * W
        for j = 1, M do
            local c = PIC[C.first + (i - 1) * M + j - 1]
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
                draw(c, pw, ph, (x1 + x2) * 0.5, (y1 + y2) * 0.5, deg(atan2(dx, -dy)) - RA[q + 1] * f, w0 * wide * f, h0 * (len + lap) / (LEN[q + 1] + lap))
            end
        end
    end
end
local function drawAll()
    if not B.ok then
        if S.shown then S.shown = false; for k = 1, TOTAL do hide(PIC[k]) end end
        return
    end
    if nPic == 0 then return end
    S.shown = true
    local s, f, px = B.s, B.face, CONFIG.PIXEL
    -- the stiff pieces first: they are the nearest to the body
    for n = 1, 4 do
        local T = STIFFS[n]
        local c = T and PIC[T.k]
        if c then
            local w, h = T.D.SIZE[1], T.D.SIZE[2]
            local A = T.arm and ARM[T.arm]
            if T.D.AT then
                -- the top of the skirt turns with the waist and covers where its strips begin
                local K = CONFIG.CLOTHS[1]
                local fwd, up = (T.D.AT[1] - K.AXIS) * px * s * f, -T.D.AT[2] * px * K.LENGTH * s
                draw(c, w, h, B.x + B.uy * fwd + B.ux * up, B.y - B.ux * fwd + B.uy * up, deg(atan2(-B.ux, B.uy)), w * px * s * f, h * px * K.LENGTH * s)
            elseif A and A.on then
                draw(c, w, h, A.x - A.dx * T.D.UP * s, A.y - A.dy * T.D.UP * s, deg(atan2(A.dx, -A.dy)), w * px * s * f, h * px * s)
            elseif not A and B.up then
                local x, y, wide = B.cx + B.cux * T.D.UP * s, B.cy + B.cuy * T.D.UP * s, 1
                -- (on a melon that lies down the collar is pressed flat against the ground, not into it)
                local side = w * px * 0.5 * s * abs(B.cux)
                local deep = min(B.floor - (y - side), side * 0.9)
                if deep > 0.002 then
                    local m = deep * 0.5 / B.cux
                    wide, x, y = 1 - deep * 0.5 / side, x - B.cuy * m, y + deep * 0.5
                end
                draw(c, w, h, x, y, deg(atan2(-B.cux, B.cuy)), w * px * s * f * wide, h * px * s)
            else hide(c) end
        end
    end
    for n = 1, #CLOTH do
        local C = CLOTH[n]
        if C.ok and not C.fresh then drawCloth(C)
        else for k = C.first, C.first + C.N * C.M - 1 do hide(PIC[k]) end end
    end
end

---------------------------------------------------------------------
-- 8. ITS CHIP DOES NOT BURN: a burnt chip would stop everything, so it is felt now and then and cooled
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
-- 9. MAIN LOOP: each system runs by itself, so one that fails never stops the rest
---------------------------------------------------------------------
local function run(name, f)
    local ok, err = pcall(f)
    if ok then return end
    local q = S.err[name]
    if not q then q = { n = 0, t = -99 }; S.err[name] = q end
    q.n = q.n + 1
    if S.t - q.t >= 5 then q.t = S.t; log("[Outfit][error] " .. name .. " (" .. q.n .. "x): " .. tostring(err)) end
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
    run("drawing", drawAll)
    run("fire watch", fireWatch)
end
function OnInit() log("[Outfit] " .. CONFIG.NAME .. " loaded: take an arm or a leg of the melon and turn it") end
function OnTick()
    local ok, err = pcall(tick)
    if not ok then log("[Outfit][error] tick: " .. tostring(err)) end
end
function OnSpawned(requestId, entities, reason)
    local ok, err = pcall(function()
        if requestId ~= S.req then return end
        S.req = nil
        local e = seqLen(entities) > 0 and toEntity(entities[1]) or nil
        if e then wear(e) else log("[Outfit] the melon did not come: " .. tostring(reason)) end
    end)
    if not ok then log("[Outfit][error] OnSpawned: " .. tostring(err)) end
end
-- the chip is taken away or switched off: the clothes go with it, and the arms are drawn as before
local function teardown()
    pcall(function()
        for k = 1, TOTAL do hide(PIC[k]) end
        local cl = common("outfit_claims")
        for k = 1, TOTAL do if PIC[k] then cl[PIC[k].e._id] = nil end end
        local R = S.melon
        if R then
            local q = common("outfit_wearers")[tostring(R.id)]
            if q then q.free = true end
            if R.armUp then for i = 1, 4 do local a = R.armUp[i]; if a then call(a[1], "setSortingLayer", a[2], a[3]) end end; R.armUp = nil end
        end
    end)
end
function OnDestroy() teardown() end
function OnDeactivated() teardown() end
