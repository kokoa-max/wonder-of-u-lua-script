
---------------------------------------------------------------------
-- 5. THE CAMERA AND THE FLOOR: a small hidden block slides along the floor under the camera, so the
--    store and the staff know where the floor is
---------------------------------------------------------------------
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
local function blockInit(e, size)
    S.own[e._id] = true
    local sx, sy = call(e, "getScale")
    local w, h = call(e, "getSize")
    if fin(sx) and fin(sy) and fin(w) and w > 0.01 and fin(h) and h > 0.01 then
        setScale(e, sx * size[1] / w, sy * size[2] / h)
    end
    pcall(e.setVisible, e, 0); pcall(e.setColor, e, 1, 1, 1, 0); pcall(e.setDraggable, e, 0)
    if e.freezeRotation then pcall(e.freezeRotation, e, 1) end
    pcall(e.setAngle, e, 0)
end
-- a hidden block put away: frozen, untouchable, out of the way
local function blockPark(e)
    pcall(e.setCollisionEnabled, e, 0); pcall(e.freeze, e, 1)
    local cx, cy = camPos()
    pcall(e.setPosition, e, cx, cy + 60)
    BUD.n = BUD.n + 3
end
local function blockWake(e, x, y)
    pcall(e.freeze, e, 0); pcall(e.setGravityScale, e, 1); pcall(e.setCollisionEnabled, e, 1)
    pcall(e.setPosition, e, x, y); pcall(e.setVelocity, e, 0, 0); pcall(e.setAngle, e, 0)
    BUD.n = BUD.n + 6
end
local function probeStep()
    local P = S.probe
    if not P then
        local id = devId(CONFIG.PROBE_INPUT)
        local e = id and ent(id)
        if not (e and isValid(e)) then return end
        blockInit(e, CONFIG.PROBE_SIZE)
        local cx, cy = camPos()
        blockWake(e, cx, cy + 1)
        P = { e = e, h = CONFIG.PROBE_SIZE[2], wakeT = S.t, still = 0 }
        S.probe = P
        log("[3008] the floor finder is ready")
    end
    if not isValid(P.e) then S.probe = nil; return end
    local x, y = getPos(P.e)
    local cx, cy = camPos()
    if not (fin(x) and fin(y)) or abs(x - cx) > 40 or y < cy - 60 or y > cy + 60 then
        blockWake(P.e, cx, cy + 1)                  -- lost (fell off the map): back under the camera
        P.wakeT, P.still = S.t, 0
        return
    end
    local vx, vy = getVel(P.e)
    -- it rests on the floor: not just woken, not falling, and not moving up or down for a few ticks
    if abs(vy) < 0.3 and P.lastY and abs(y - P.lastY) < 0.01 and S.t - P.wakeT > 0.6 then
        P.still = P.still + 1
    else
        P.still = 0
    end
    P.lastY = y
    if P.still >= 3 then
        local f = y - P.h / 2
        if not S.floor or abs(f - S.floor) > 0.04 then S.floor = f end
    end
    -- slide along under the camera
    local want = clamp((cx - x) * 3, -25, 25)
    if abs(want - vx) > 0.3 then setVel(P.e, want, vy) end
end

---------------------------------------------------------------------
-- 6. THE STORE: furniture, lamps, signs, pillars and the back wall, laid out by a fixed recipe from
--    their position, so the store goes on forever and stays the same until morning.
--    Only pieces that come into view get a sprite; those that leave give it back.
---------------------------------------------------------------------
local function hash(a, b)
    local h = (a * 73856093 + b * 19349663 + S.seed * 83492791) % 2147483647
    h = (h * 48271) % 2147483647
    h = (h * 48271) % 2147483647
    return h / 2147483647
end
-- the sections: each has its own furniture (the bookcase section is nothing but bookcases)
local THEMES = {
    { name = "bookcases", sign = 7, kinds = { "bookcase" } },
    { name = "storage", sign = 10, kinds = { "rack", "boxes" } },
    { name = "bedrooms", sign = 6, kinds = { "bed", "wardrobe", "bed", "boxes" } },
    { name = "living", sign = 8, kinds = { "sofa", "bookcase", "table", "sofa" } },
    { name = "dining", sign = 9, kinds = { "table", "wardrobe", "table" } },
}
local LANDMARKS = { 1, 2, 3, 4, 5 }          -- EXCHANGE AND RETURNS, PICKUP, CHECKOUTS, TROLLEYS, AISLE 630
local function themeAt(k) return THEMES[floor(hash(k, 11) * seqLen(THEMES)) + 1] end
local function signAt(k)
    if hash(k, 17) < 0.45 then return LANDMARKS[floor(hash(k, 19) * seqLen(LANDMARKS)) + 1] end
    return themeAt(k).sign
end
-- what stands in slot j (nil = an empty aisle)
local function slotKind(j)
    local x = j * CONFIG.SLOT
    local th = themeAt(floor(x / CONFIG.SECTION))
    if hash(j, 3) < CONFIG.EMPTY_SLOTS then return nil end
    local k = th.kinds[floor(hash(j, 5) * seqLen(th.kinds)) + 1]
    if k == "rack" and j % 2 ~= 0 then return "boxes" end      -- a rack takes two slots
    return k
end
local function decoPlace(key, kind, x, y, w, h, lit)
    local D = S.deco
    local d = D[key]
    if d and d.kind ~= kind then give(d.c); D[key] = nil; d = nil end
    if not d then
        if over() then return end
        local c = take(kind)
        if not c then return end
        d = { c = c, kind = kind }
        D[key] = d
    end
    d.seen = S.decoPass
    if d.x ~= x or d.y ~= y or d.w ~= w then
        d.x, d.y, d.w = x, y, w
        sprDraw(d.c, x, y, 0, w, h)
    end
    if lit ~= nil and d.lit ~= lit then
        d.lit = lit
        if lit then sprColor(d.c, 1, 1, 1, 1) else local C = CONFIG.LAMP_OFF; sprColor(d.c, C[1], C[2], C[3], 1) end
    end
end
-- is lamp i lit? (all off at night; at dawn they come on from the middle outwards)
local function lampLit(x)
    if S.night then return false end
    local since = S.t - S.dawnT
    if since > CONFIG.LAMP_CASCADE then return true end
    local cx = camPos()
    return abs(x - cx) / CONFIG.VIEW <= since / CONFIG.LAMP_CASCADE
end
local function decoStep()
    if not fin(S.floor) then return end
    local cx = camPos()
    local F = S.floor
    -- the floor moved (another level), or a new morning: lay everything out again
    if S.decoFloor == nil or abs(F - S.decoFloor) > 0.25 or S.decoSeed ~= S.seed then
        for k, d in pairs(S.deco) do give(d.c); S.deco[k] = nil end
        S.decoFloor, S.decoSeed = F, S.seed
    end
    F = S.decoFloor
    if S.t < S.decoT and not S.lampsChanging then return end
    S.decoT = S.t + 0.2
    S.decoPass = (S.decoPass or 0) + 1
    local V, Z = CONFIG.VIEW, CONFIG.SIZES
    local x0, x1 = cx - V, cx + V
    -- the back wall and the pillars
    local TW, TH = CONFIG.WALL_TILE[1], CONFIG.WALL_TILE[2]
    for i = floor(x0 / TW), floor(x1 / TW) do
        decoPlace("w" .. i, "wall", (i + 0.5) * TW, F - 0.6 + TH / 2, TW + 0.05, TH)
    end
    local PG = CONFIG.PILLAR_GAP
    for i = floor(x0 / PG), floor(x1 / PG) do
        decoPlace("p" .. i, "pillar", i * PG + PG * 0.5, F - 0.6 + Z.pillar[2] / 2, Z.pillar[1], Z.pillar[2])
    end
    -- the furniture
    local SL = CONFIG.SLOT
    for j = floor(x0 / SL), floor(x1 / SL) do
        local kind = slotKind(j)
        if kind then
            local w, h = Z[kind][1], Z[kind][2]
            local x = (j + 0.5) * SL
            if kind == "rack" then x = (j + 1) * SL end
            x = x + (hash(j, 7) - 0.5) * 0.5
            decoPlace("s" .. j, kind, x, F + h / 2, (hash(j, 9) < 0.5) and w or -w, h)
        elseif S.deco["s" .. j] then
            give(S.deco["s" .. j].c); S.deco["s" .. j] = nil
        end
    end
    -- the lamps and the light under them
    local LG, LH = CONFIG.LAMP_GAP, CONFIG.LAMP_HEIGHT
    local anyChanging = false
    for i = floor(x0 / LG), floor(x1 / LG) do
        local x = (i + 0.5) * LG
        local lit = lampLit(x)
        decoPlace("l" .. i, "lamp", x, F + LH - Z.lamp[2] / 2, Z.lamp[1], Z.lamp[2], lit)
        if lit then
            decoPlace("c" .. i, "cone", x, F + LH - Z.lamp[2] - Z.cone[2] / 2 + 0.05, Z.cone[1], Z.cone[2])
        elseif S.deco["c" .. i] then
            give(S.deco["c" .. i].c); S.deco["c" .. i] = nil
        end
        if not S.night and S.t - S.dawnT <= CONFIG.LAMP_CASCADE then anyChanging = true end
    end
    S.lampsChanging = anyChanging
    -- the overhead sign of each section
    local SC = CONFIG.SECTION
    for k = floor(x0 / SC) - 1, floor(x1 / SC) + 1 do
        local x = (k + 0.5) * SC
        if abs(x - cx) < V + Z.sign[1] then
            decoPlace("g" .. k, "sign" .. signAt(k), x, F + CONFIG.SIGN_HEIGHT, Z.sign[1], Z.sign[2])
        end
    end
    -- whatever went out of view gives its sprite back
    for key, d in pairs(S.deco) do
        if d.seen ~= S.decoPass then give(d.c); S.deco[key] = nil end
    end
end
local function decoClear()
    for k, d in pairs(S.deco) do give(d.c); S.deco[k] = nil end
    S.decoFloor = nil
end

---------------------------------------------------------------------
-- 7. DAY AND NIGHT: the store's clock; the lights go out with a THUNK, and it is dark until morning
---------------------------------------------------------------------
local startNight, startDay           -- the staff (section 9) hook into these
local function lightsOut()
    S.night, S.thunkT = true, S.t
    S.nights = S.nights + 1
    S.clock = CONFIG.DAY_TIME
    playCues(CONFIG.CUE_THUNK)
    log("[3008] THUNK. The lights are out: night " .. S.nights)
    S.decoT = 0
    if startNight then startNight() end
end
local function lightsOn()
    S.night, S.dawnT, S.chimed = false, S.t, false
    S.clock = 0
    if CONFIG.RESHUFFLE then S.seed = S.seed + 1 end
    playCues(CONFIG.CUE_LIGHTS)
    log("[3008] the lights come back on (morning)")
    S.decoT = 0
    if startDay then startDay() end
end
local function clockStep()
    S.clock = S.clock + S.dt
    if not S.night then
        if not S.chimed and S.clock >= CONFIG.DAY_TIME - CONFIG.CHIME_BEFORE then
            S.chimed = true
            playCues(CONFIG.CUE_CHIME)
            S.dongT = S.t + 0.55
            log("[3008] *ding dong* the store closes in " .. CONFIG.CHIME_BEFORE .. " seconds")
        end
        if S.dongT and S.t >= S.dongT then S.dongT = nil; playCues(CONFIG.CUE_CHIME2) end
        if S.clock >= CONFIG.DAY_TIME then lightsOut() end
    elseif S.clock >= CONFIG.DAY_TIME + CONFIG.NIGHT_TIME then
        lightsOn()
    end
end
-- the darkness: a big dark picture over everything with a soft patch in the middle where you can still see
local function nightStep()
    local want
    if S.night then want = CONFIG.NIGHT_DARK
    else want = CONFIG.NIGHT_DARK * clamp(1 - (S.t - S.dawnT) / CONFIG.DAWN_FADE, 0, 1) end
    S.nightA = want
    if want <= 0.01 then
        if S.nightC then give(S.nightC); S.nightC = nil end
        return
    end
    if not S.nightC then S.nightC = take("night") end
    local c = S.nightC
    if not c then return end
    local cx, cy = camPos()
    local N = CONFIG.NIGHT_SIZE
    sprDraw(c, cx, cy, 0, N[1], N[2], want)
end
