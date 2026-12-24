"""Compose roach_emperor.lua: shared helper blocks from toxic_melon.lua + the Roach Emperor parts."""
import sys
src = open(sys.argv[1], encoding="utf-8").read().split("\n")
head = open(sys.argv[2], encoding="utf-8").read()
tail = open(sys.argv[3], encoding="utf-8").read()
L = lambda a, b: "\n".join(src[a - 1:b])
blocks = [
    L(136, 227),            # 1. safe helpers + TEXEL + atan2
    "---------------------------------------------------------------------\n-- 2. STATE\n---------------------------------------------------------------------",
    "@STATE@",
    L(251, 256),            # ord()
    "@KINDS@",
    L(274, 365),            # carriers: kindOf .. refreshClaims
    L(366, 410),            # 4. sound
    L(429, 561),            # 5. living + 6. poison (infestation)
    "---------------------------------------------------------------------\n-- 7. THE MELON UNDER THE EMPEROR\n---------------------------------------------------------------------",
    L(603, 614),            # melonPos, melonFeetY
    L(674, 684),            # partSize
    L(734, 742),            # setMelonVisible, lerpAngle
    L(909, 959),            # 8. droplets
    L(1054, 1078),          # updateClouds
    L(1110, 1117),          # pressed()
]
body = "\n".join(blocks)
REPL = [ ("toxic_claims", "roach_claims"),
             # alive or not: by the game's untranslated body-part names first, then the English name
             ("c = isLivingName(nameOf(Entity(rid)) .. \" \" .. nameOf(Entity(id)))",
              "c = livingThing(rid, id)"),
             # never hand the game a broken number from the shared draw helper
             ("""    if flipY then sy = -sy end
    if c.sx == nil or abs(sx - c.sx)""",
              """    if flipY then sy = -sy end
    if x ~= x or y ~= y or sx ~= sx or sy ~= sy or abs(x) > 1e5 or abs(y) > 1e5 then return end
    if c.sx == nil or abs(sx - c.sx)"""),
             ("-- 6. POISON (tint green, damage over time, drips)", "-- 6. INFESTATION (tint, damage over time)"),
             ("-- 5. LIVING THINGS (found slowly in the background, never the toxic melon itself)",
              "-- 5. LIVING THINGS (found slowly in the background, never the emperor itself)"),
             ("-- 8. DROPLETS (spray, drips): moved by the chip, they poison what they touch",
              "-- 8. ACID DROPLETS: moved by the chip, they infest what they touch"),
             ("poison(T[1], S.form and 1.5 or 1)", "poison(T[1], 1)"),
             ('log("[Toxic] poison sprites ready: " .. S.nCar .. "/" .. TOTAL_CAR .. " (droplets " .. #S.pool.drop\n                .. ", puddles " .. #S.pool.puddle .. ", gas " .. #S.pool.puff .. ", bubbles " .. #S.pool.bubble .. ")")',
              'log("[Toxic] sprites ready: " .. S.nCar .. "/" .. TOTAL_CAR .. " (your textures " .. (function() local n = #(S.pool.skin or {}); for _ in pairs(S.skin) do n = n + 1 end; return n end)()\n                .. "/" .. #SKIN .. ", roaches " .. #S.pool.roach .. ", bile " .. #S.pool.drop .. ", smoke " .. #S.pool.puff .. ")")'),
             ("this game version does not report health: poison only tints",
              "this game version does not report health: bites only tint"),
             # the background scan also finds objects the roaches may melt, and never other emperors
             ("    return S.own[rid] or (S.melon and S.melon.rootId == rid)\n",
              "    return S.own[rid] or (S.melon and S.melon.rootId == rid) or (otherEmperor and otherEmperor(rid))\n"),
             ("""                if c then
                    local R = L.roots[rid]
                    if not R then R = {}; L.roots[rid] = R end
                    R.seen = S.t
                end""",
              """                if c then
                    local R = L.roots[rid]
                    if not R then R = {}; L.roots[rid] = R end
                    R.seen = S.t
                elseif propOk and propOk(rid) then
                    local R = L.props[rid]
                    if not R then R = {}; L.props[rid] = R end
                    R.seen = S.t
                end"""),
             ("""    for rid, R in pairs(L.roots) do
        if S.t - (R.seen or 0) > 4 or not isValid(Entity(rid)) then L.roots[rid] = nil end
    end""",
              """    for rid, R in pairs(L.roots) do
        if S.t - (R.seen or 0) > 4 or isOwnRoot(rid) or not isValid(Entity(rid)) then L.roots[rid] = nil end
    end
    for rid, R in pairs(L.props) do
        if S.t - (R.seen or 0) > 4 or isOwnRoot(rid) or not isValid(Entity(rid)) then L.props[rid] = nil end
    end"""),
             ("    local R = S.life.roots[rid]\n    if R and R.parts and S.t - (R.partsT or -9) < 2 then return R.parts end",
              "    local R = S.life.roots[rid] or S.life.props[rid]\n    if R and R.parts and S.t - (R.partsT or -9) < 2 then return R.parts end")]

# --- memory: the game warns a chip that throws memory away too fast, so the hot paths allocate nothing ---
REPL += [
    # call(): no table per call (it runs thousands of times a second)
    ("""    local r = { pcall(f, e, ...) }
    if not r[1] then return nil end
    return unpack(r, 2)""",
     """    local ok, a, b, c, d = pcall(f, e, ...)
    if not ok then return nil end
    return a, b, c, d"""),
    # sprites: only tell the game when the position or angle really changed
    ("""local function sprDraw(c, x, y, a, w, h, alpha, flipY)""",
     """local function sprMove(c, x, y, a)
    a = a or 0
    if not (SF.fin(x) and SF.fin(y) and SF.fin(a)) then SF.stop("move"); return end
    if c.px == nil or abs(x - c.px) > 0.002 or abs(y - c.py) > 0.002 then
        c.px, c.py = x, y; pcall(c.e.setPosition, c.e, x, y)
    end
    if c.pa == nil or abs(a - c.pa) > 0.25 then c.pa = a; pcall(c.e.setAngle, c.e, a) end
end
local function sprDraw(c, x, y, a, w, h, alpha, flipY)"""),
    ("""    pcall(c.e.setPosition, c.e, x, y)
    pcall(c.e.setAngle, c.e, a or 0)
    if alpha and""", """    sprMove(c, x, y, a)
    if alpha and"""),
    # drops: the living parts to hit are gathered 10 times a second (not every tick), into reused tables
    ("""    -- the living parts to test against, gathered once per tick
    local targets = {}
    for rid in pairs(S.life.roots) do
        local parts = rootParts(rid)
        for i = 1, #parts do
            local x, y = getPos(parts[i])
            if x then targets[#targets + 1] = { rid, x, y, parts[i] } end
        end
    end
    local keep, R2 = {}, CONFIG.HIT_RADIUS * CONFIG.HIT_RADIUS""",
     """    -- the living parts to test against, gathered 10 times a second into reused tables
    local hurting = false
    for i = 1, #S.drops do if S.drops[i].hurts then hurting = true; break end end
    local targets = S.dropT or {}
    S.dropT = targets
    if hurting and S.t >= (S.dropTT or -1) then
        S.dropTT = S.t + 0.1
        local n = 0
        for rid in pairs(S.life.roots) do
            local parts = rootParts(rid)
            for i = 1, min(#parts, 16) do
                local x, y = getPos(parts[i])
                if x then
                    n = n + 1
                    local T = targets[n] or {}
                    targets[n] = T
                    T[1], T[2], T[3], T[4] = rid, x, y, parts[i]
                end
            end
        end
        for j = #targets, n + 1, -1 do targets[j] = nil end
    end
    if not hurting then for j = #targets, 1, -1 do targets[j] = nil end end
    local keep, R2 = {}, CONFIG.HIT_RADIUS * CONFIG.HIT_RADIUS"""),
    # clouds: poison what is inside 4 times a second, with one test made per cloud
    ("""            local R = CONFIG.CLOUD_RADIUS * grow
            poisonArea(function(x, y) return (x - C.x) ^ 2 + ((y - C.y) / 0.8) ^ 2 < R * R end, 0.8)""",
     """            C.R = CONFIG.CLOUD_RADIUS * grow
            if S.t >= (C.hitT or -1) then
                C.hitT = S.t + 0.25
                C.test = C.test or function(x, y) return (x - C.x) ^ 2 + ((y - C.y) / 0.8) ^ 2 < C.R * C.R end
                poisonArea(C.test, 0.8)
            end"""),
    # tracking: forgetting gone things is checked twice a second, not on every scan tick
    ("""    for rid, R in pairs(L.roots) do
        if S.t - (R.seen or 0) > 4 or isOwnRoot(rid) or not isValid(Entity(rid)) then L.roots[rid] = nil end
    end
    for rid, R in pairs(L.props) do""",
     """    if S.t < (L.pruneT or -1) then return end
    L.pruneT = S.t + 0.5
    -- what each thing is gets worked out again every 30 s, so the list never grows without end
    if S.t >= (L.clsT or 0) then L.clsT = S.t + 30; L.cls = {} end
    for rid, R in pairs(L.roots) do
        if S.t - (R.seen or 0) > 4 or isOwnRoot(rid) or not isValid(Entity(rid)) then L.roots[rid] = nil end
    end
    for rid, R in pairs(L.props) do"""),
]
REPL.append(("    while t[n + 1] ~= nil do n = n + 1 end", "    while n < 256 and t[n + 1] ~= nil do n = n + 1 end"))
REPL.append(("local function clamp(v, a, b) if v < a then return a elseif v > b then return b end return v end",
"""local function clamp(v, a, b) if v ~= v then return a end if v < a then return a elseif v > b then return b end return v end
-- SAFETY LAYER: a NaN (not-a-number) or an absurd value handed to the game's physics can lock the whole game,
-- so every number the chip sends (positions, speeds, sizes, angles, colours, camera, sound) is checked first.
-- (kept in the one SF table, so the chip stays far below Lua's limit of 200 names)
function SF.fin(v) return type(v) == "number" and v == v and v > -1e6 and v < 1e6 end
function SF.finAll(...)
    for i = 1, select("#", ...) do
        local v = select(i, ...)
        if type(v) == "number" and not SF.fin(v) then return false end
    end
    return true
end
function SF.stop(what) SF.blocked[what] = (SF.blocked[what] or 0) + 1 end
function SF.vel(e, vx, vy)
    if e == nil or not SF.fin(vx) or not SF.fin(vy) then SF.stop("speed"); return end
    local M = SF.VMAX
    if vx > M then vx = M elseif vx < -M then vx = -M end
    if vy > M then vy = M elseif vy < -M then vy = -M end
    pcall(e.setVelocity, e, vx, vy)
end
function SF.scale(e, sx, sy)
    if e == nil or not SF.fin(sx) or not SF.fin(sy) or abs(sx) > 500 or abs(sy) > 500 then SF.stop("size"); return end
    if abs(sx) < 0.001 then sx = (sx < 0) and -0.001 or 0.001 end
    if abs(sy) < 0.001 then sy = (sy < 0) and -0.001 or 0.001 end
    pcall(e.setScale, e, sx, sy)
end
function SF.set(e, method, ...)
    if e == nil or not SF.finAll(...) then SF.stop(method); return end
    local f = e[method]
    if f then pcall(f, e, ...) end
end
function SF.cam(x, y)
    if not (SF.fin(x) and SF.fin(y)) or type(camera) ~= "table" or not camera.setPosition then SF.stop("camera"); return end
    pcall(camera.setPosition, x, y)
end"""))
REPL.append(("""    local ok, x, y = pcall(e.getPosition, e)
    if ok and type(x) == "number" and type(y) == "number" then return x, y end
    return nil""", """    local ok, x, y = pcall(e.getPosition, e)
    if ok and SF.fin(x) and SF.fin(y) then return x, y end
    return nil"""))
REPL.append(("""    local ok, x, y = pcall(e.getVelocity, e)
    if ok and type(x) == "number" and type(y) == "number" then return x, y end
    return 0, 0""", """    local ok, x, y = pcall(e.getVelocity, e)
    if ok and SF.fin(x) and SF.fin(y) then return x, y end
    return 0, 0"""))
REPL.append(("local function mset(id, key, v) if id and mechanic and mechanic.setValue then pcall(mechanic.setValue, id, key, v) end end",
"local function mset(id, key, v)\n    if type(v) == \"number\" and not SF.fin(v) then SF.stop(\"sound\"); return end\n    if id and mechanic and mechanic.setValue then pcall(mechanic.setValue, id, key, v) end\nend"))
REPL.append(("local glowReady, glowOn = false, false\n", ""))
for a, b in REPL:
    assert a in body, "composer: text not found: " + a[:70]
    body = body.replace(a, b)
import re as _re
for nm in ("lastErrT", "nextClaim", "healthWarned"):
    body = _re.sub(r"(?<![\w.])" + nm + r"\b", "SF." + nm, body)
assert body.count("local SF.lastErrT = -10\n") == 1 and body.count("local SF.nextClaim = 0\n") == 1 and body.count("local SF.healthWarned = false\n") == 1
body = body.replace("local SF.lastErrT = -10\n", "local SF = { blocked = {}, lastErrT = -10, VMAX = 80 }   -- small shared state and the safety layer below\n")
body = body.replace("local SF.nextClaim = 0\n", "SF.nextClaim = 0\n").replace("local SF.healthWarned = false\n", "SF.healthWarned = false\n")
body = body.replace("[Toxic]", "[Roach]")
parts = head.split("@BODY@")
state, kinds = tail.split("@@STATE@@")[1].split("@@KINDS@@")
kinds, rest = kinds.split("@@REST@@")
body = body.replace("@STATE@", state.strip("\n")).replace("@KINDS@", kinds.strip("\n"))
out = parts[0] + body + "\n" + rest.lstrip("\n")
import re
def route(pattern, repl, text):
    new, n = re.subn(pattern, repl, text)
    return new, n
counts = {}
out, counts["setVelocity"] = route(r"pcall\(([A-Za-z_][\w.\[\]]*)\.setVelocity, \1, ", r"SF.vel(\1, ", out)
out, counts["setScale"] = route(r"pcall\(([A-Za-z_][\w.\[\]]*)\.setScale, \1, ", r"SF.scale(\1, ", out)
out, counts["setColor"] = route(r"pcall\(([A-Za-z_][\w.\[\]]*)\.setColor, \1, ", r'SF.set(\1, "setColor", ', out)
out, counts["setAngle"] = route(r"pcall\(([A-Za-z_][\w.\[\]]*)\.setAngle, \1, ", r'SF.set(\1, "setAngle", ', out)
out, counts["setPosition"] = route(r"pcall\(([A-Za-z_][\w.\[\]]*)\.setPosition, \1, ", r'SF.set(\1, "setPosition", ', out)
out, counts["setHealth"] = route(r"pcall\(([A-Za-z_][\w.\[\]]*)\.setHealth, \1, ", r'SF.set(\1, "setHealth", ', out)
out, counts["setGravityScale"] = route(r"pcall\(([A-Za-z_][\w.\[\]]*)\.setGravityScale, \1, ", r'SF.set(\1, "setGravityScale", ', out)
out, counts["camera"] = route(r"pcall\(camera\.setPosition, ", r"SF.cam(", out)
# the definitions themselves must keep the raw calls
for raw, routed in (("pcall(e.setVelocity, e, vx, vy)", "SF.vel(e, vx, vy)"), ("pcall(e.setScale, e, sx, sy)", "SF.scale(e, sx, sy)"),
                    ("pcall(camera.setPosition, x, y)", "SF.cam(x, y)")):
    out = out.replace("    " + routed + "\nend", "    " + raw + "\nend", 1)

# --- SPEED: the game's own wrapper builds a new function on every e.method lookup, and the chip runs a
# per-tick instruction budget, so the hot paths (sprites, positions) use functions bound once per object
# and plain comparisons instead of helper calls.
def swap(old_start, old_end_marker, new, text):
    i = text.index(old_start)
    j = text.index(old_end_marker, i) + len(old_end_marker)
    return text[:i] + new + text[j:]
FAST_SPRITES = """-- each sprite keeps the game functions it needs, bound once (looking them up again costs a new function each time)
local function bindCar(c)
    local e = c.e
    c.fPos, c.fAng, c.fScl, c.fCol, c.fVis = e.setPosition, e.setAngle, e.setScale, e.setColor, e.setVisible
    local px = CONFIG.TEX_PX[c.kind]
    if px then c.iw, c.ih = 1 / (px[1] * TEXEL), 1 / (px[2] * TEXEL) end
    c.bound = true
end
local function sprMove(c, x, y, a)
    if not c.bound then bindCar(c) end
    a = a or 0
    -- never hand the game a broken number (it can lock the physics)
    if x ~= x or y ~= y or a ~= a or x > 1e5 or x < -1e5 or y > 1e5 or y < -1e5 or a > 1e6 or a < -1e6 then SF.stop("move"); return end
    local px, py = c.px, c.py
    if px == nil or x - px > 0.002 or px - x > 0.002 or y - py > 0.002 or py - y > 0.002 then
        c.px, c.py = x, y; pcall(c.fPos, c.e, x, y)
    end
    local pa = c.pa
    if pa == nil or a - pa > 0.25 or pa - a > 0.25 then c.pa = a; pcall(c.fAng, c.e, a) end
end
local function sprDraw(c, x, y, a, w, h, alpha, flipY)
    if not c.bound then bindCar(c) end
    local iw = c.iw
    if not iw then return end
    local sx, sy = w * iw, h * c.ih
    if flipY then sy = -sy end
    if sx ~= sx or sy ~= sy or sx > 500 or sx < -500 or sy > 500 or sy < -500 then SF.stop("size"); return end
    if sx < 0.001 and sx > -0.001 then sx = 0.001 end
    if sy < 0.001 and sy > -0.001 then sy = 0.001 end
    local osx, osy = c.sx, c.sy
    if osx == nil then
        c.sx, c.sy = sx, sy; pcall(c.fScl, c.e, sx, sy)
    else
        local tx = (osx < 0 and -osx or osx) * 0.03 + 0.002
        local ty = (osy < 0 and -osy or osy) * 0.03 + 0.002
        local dx, dy = sx - osx, sy - osy
        if dx > tx or -dx > tx or dy > ty or -dy > ty then c.sx, c.sy = sx, sy; pcall(c.fScl, c.e, sx, sy) end
    end
    sprMove(c, x, y, a)
    if alpha and alpha == alpha then
        local al = c.al
        if al == nil or alpha - al > 0.04 or al - alpha > 0.04 then c.al = alpha; pcall(c.fCol, c.e, 1, 1, 1, alpha) end
    end
    if c.vis ~= true then c.vis = true; pcall(c.fVis, c.e, 1) end
end"""
out = swap("local function sprMove(c, x, y, a)", "    if c.vis ~= true then c.vis = true; pcall(c.e.setVisible, c.e, 1) end\nend", FAST_SPRITES, out)
out = swap("local function sprHide(c)", "\nend", """local function sprHide(c)
    if c.vis ~= false then
        c.vis = false
        if not c.fVis then c.fVis = c.e.setVisible end
        pcall(c.fVis, c.e, 0)
    end
end""", out)
# the safety checks: plain comparisons, no varargs loop
out = swap("function SF.finAll(...)", "\nend", """function SF.bad(v) return type(v) == "number" and (v ~= v or v > 1e6 or v < -1e6) end""", out)
out = swap("function SF.set(e, method, ...)", "\nend", """function SF.set(e, method, a, b, c, d)
    -- no broken number reaches the game: NaN is the only value not equal to itself
    if e == nil or a ~= a or b ~= b or c ~= c or d ~= d then SF.stop(method); return end
    if (type(a) == "number" and (a > 1e6 or a < -1e6)) or (b ~= nil and type(b) == "number" and (b > 1e6 or b < -1e6))
        or (c ~= nil and type(c) == "number" and (c > 1e6 or c < -1e6)) or (d ~= nil and type(d) == "number" and (d > 1e6 or d < -1e6)) then
        SF.stop(method); return
    end
    local f = e[method]
    if not f then return end
    if d ~= nil then pcall(f, e, a, b, c, d) elseif c ~= nil then pcall(f, e, a, b, c)
    elseif b ~= nil then pcall(f, e, a, b) else pcall(f, e, a) end
end""", out)
assert "SF.finAll" not in out, "SF.finAll still used"
# parts lists: at most 2 are worked out per tick (the others keep their old list one tick longer)
out = swap("local function rootParts(rid)", "    if R then R.parts, R.partsT = parts, S.t end\n    return parts\nend", """local function rootParts(rid)
    local R = S.life.roots[rid] or S.life.props[rid]
    if R and R.parts and S.t - (R.partsT or -9) < 2 then return R.parts end
    if S.pbF ~= S.frame then S.pbF, S.pbN = S.frame, 0 end
    if S.pbN >= 2 then return (R and R.parts) or {} end
    S.pbN = S.pbN + 1
    local _, parts = collectParts(Entity(rid), CONFIG.MAX_TARGET_PARTS)
    if R then R.parts, R.partsT = parts, S.t end
    return parts
end""", out)
# tracking: working out what a new thing is (living, or something to eat) costs the most, so at most 3 per
# tick, the rest on the next ticks; the answer is kept for 30 s
out = swap("local function lifeStep()", "    local n = 0\n    while n < CONFIG.LIVING_SCAN_PER_TICK do", """local function lifeStep()
    local L = S.life
    L.clsN = 0
    if not L.list then
        if S.t < L.next then return end
        L.next = S.t + 1.0
        local ok, l = false, nil
        if entity and entity.findAll then ok, l = pcall(entity.findAll) end
        if (not ok or type(l) ~= "table") and entity and entity.all_id then ok, l = pcall(entity.all_id) end
        if not ok or type(l) ~= "table" then return end
        L.list, L.i = l, 0
    end
    local n = 0
    while n < CONFIG.LIVING_SCAN_PER_TICK do""", out)
out = swap("        local v = L.list[L.i + 1]\n        if v == nil then L.list = nil; break end\n        L.i = L.i + 1; n = n + 1",
           "                    R.seen = S.t\n                end\n            end\n        end\n    end", """        local v = L.list[L.i + 1]
        if v == nil then L.list = nil; break end
        local id = idOf(v)
        if id and not S.own[id] then
            local rid = rootIdOf(id)
            if not isOwnRoot(rid) then
                local c = L.cls[rid]
                if c == nil then
                    if L.clsN >= 3 then break end          -- this one is looked at on the next tick
                    L.clsN = L.clsN + 1
                    c = livingThing(rid, id)
                    if not c then c = (propOk and propOk(rid)) and "prop" or false end
                    L.cls[rid] = c
                end
                if c == true then
                    local R = L.roots[rid]
                    if not R then R = {}; L.roots[rid] = R end
                    R.seen = S.t
                elseif c == "prop" then
                    local R = L.props[rid]
                    if not R then R = {}; L.props[rid] = R end
                    R.seen = S.t
                end
            end
        end
        L.i = L.i + 1; n = n + 1
    end""", out)
# acid drops: half of them move per busy tick, each with its own time step
out = swap("    local keep, R2 = {}, CONFIG.HIT_RADIUS * CONFIG.HIT_RADIUS\n    for i = 1, #S.drops do", "    S.drops = keep\nend", """    local keep, R2 = {}, CONFIG.HIT_RADIUS * CONFIG.HIT_RADIUS
    for i = 1, #S.drops do
        local d = S.drops[i]
        local dt = SF.due(d, i)
        local dead = S.t - d.t0 > CONFIG.DROP_LIFE
        if dt and not dead then
            d.vy = d.vy - CONFIG.DROP_GRAVITY * dt
            d.x, d.y = d.x + d.vx * dt, d.y + d.vy * dt
            if d.hurts then
                for j = 1, #targets do
                    local T = targets[j]
                    if (T[2] - d.x) ^ 2 + (T[3] - d.y) ^ 2 < R2 then
                        poison(T[1], 1)
                        local p = T[4]
                        local ax, ay = getVel(p)
                        SF.vel(p, ax + d.vx * 0.1 * CONFIG.SPRAY_PUSH, ay + d.vy * 0.05 * CONFIG.SPRAY_PUSH)
                        dead = true; break
                    end
                end
            end
        end
        if dead then
            give(d.c)
        else
            if dt then
                local a = math.deg(atan2(d.vx, -d.vy))
                local px = CONFIG.TEX_PX.drop
                sprDraw(d.c, d.x, d.y, a, d.size * px[1] / px[2], d.size, 1)
            end
            keep[#keep + 1] = d
        end
    end
    S.drops = keep
end""", out)
# positions and speeds: the bound function is kept on the object
out = swap("local function getPos(e)", "\nend", """local function getPos(e)
    if e == nil then return nil end
    local f = e.fGP                    -- bound once and kept on the object (plain field: the game has no rawget)
    if f == nil then f = e.getPosition; e.fGP = f or false end
    if not f then return nil end
    local ok, x, y = pcall(f, e)
    if ok and type(x) == "number" and x == x and y == y and x > -1e6 and x < 1e6 and y > -1e6 and y < 1e6 then return x, y end
    return nil
end""", out)
out = swap("local function getVel(e)", "\nend", """local function getVel(e)
    if e == nil then return 0, 0 end
    local f = e.fGV                    -- bound once and kept on the object (plain field: the game has no rawget)
    if f == nil then f = e.getVelocity; e.fGV = f or false end
    if not f then return 0, 0 end
    local ok, x, y = pcall(f, e)
    if ok and type(x) == "number" and x == x and y == y and x > -1e6 and x < 1e6 and y > -1e6 and y < 1e6 then return x, y end
    return 0, 0
end""", out)

# --- PEAKS: work that grew with the number of living things on the map is capped per tick
def rep_out(a, b):
    global out
    assert out.count(a) == 1, (out.count(a), a[:80]); out = out.replace(a, b)
# a new victim's tint is a lot of colour changes: at most 2 new victims per tick, damage ticks spread out
rep_out("""    if P then P.untilT = max(P.untilT, S.t + dur); return end
    local parts = rootParts(rid)""", """    if P then P.untilT = max(P.untilT, S.t + dur); return end
    if S.poF ~= S.frame then S.poF, S.poN = S.frame, 0 end
    if S.poN >= 2 then return end
    S.poN = S.poN + 1
    local parts = rootParts(rid)""")
rep_out("""untilT = S.t + dur, nextT = S.t + CONFIG.POISON_STEP }""", """untilT = S.t + dur, nextT = S.t + CONFIG.POISON_STEP * (0.5 + math.random()) }""")
rep_out("""local function updatePoison()
    for rid, P in pairs(S.poisoned) do""", """local function updatePoison()
    local steps = 0                                 -- at most 3 victims take their damage tick per tick
    for rid, P in pairs(S.poisoned) do""")
rep_out("""        elseif S.t >= P.nextT then
            P.nextT = S.t + CONFIG.POISON_STEP""", """        elseif S.t >= P.nextT and steps < 3 then
            steps = steps + 1
            P.nextT = S.t + CONFIG.POISON_STEP""")
# a cloud only looks at living things whose middle is near it, and not at ones still well poisoned
out = swap("local function poisonArea(test, strength)", "\n    end\nend", """local function poisonArea(test, strength, cx, cy, reach)
    local rr = reach and (reach + 2) ^ 2
    for rid in pairs(S.life.roots) do
        local P = S.poisoned[rid]
        local skip = P and P.untilT - S.t > CONFIG.POISON_TIME * 0.5
        if not skip and rr and SF.rc then
            local x, y = SF.rc(rid)
            skip = x == nil or (x - cx) ^ 2 + (y - cy) ^ 2 > rr
        end
        if not skip then
            local parts = rootParts(rid)
            for i = 1, #parts do
                local x, y = getPos(parts[i])
                if x and test(x, y) then poison(rid, strength); break end
            end
        end
    end
end""", out)
rep_out("""                poisonArea(C.test, 0.8)""", """                poisonArea(C.test, 0.8, C.x, C.y, C.R)""")
# spit drops: one box per living thing near the drops, so a drop only checks the parts of things it is inside
out = swap("local function updateDrops(dt)", "    S.drops = keep\nend", """local function updateDrops(dt)
    if #S.drops == 0 then return end
    -- the living things the drops can reach, gathered 10 times a second into reused tables:
    -- a box around each one, then its parts, so a drop only looks closely at what it is inside the box of
    local hurting = false
    local ax0, ax1, ay0, ay1 = 1e9, -1e9, 1e9, -1e9
    for i = 1, #S.drops do
        local d = S.drops[i]
        if d.hurts then
            hurting = true
            if d.x < ax0 then ax0 = d.x end
            if d.x > ax1 then ax1 = d.x end
            if d.y < ay0 then ay0 = d.y end
            if d.y > ay1 then ay1 = d.y end
        end
    end
    local targets, boxes = S.dropT or {}, S.dropB or {}
    S.dropT, S.dropB = targets, boxes
    if hurting and S.t >= (S.dropTT or -1) and SF.rc then
        S.dropTT = S.t + 0.1
        ax0, ax1, ay0, ay1 = ax0 - 4, ax1 + 4, ay0 - 4, ay1 + 4
        local n, nb, hr = 0, 0, CONFIG.HIT_RADIUS
        for rid in pairs(S.life.roots) do
            if nb >= 8 then break end
            local cx, cy = SF.rc(rid)
            if cx and cx > ax0 and cx < ax1 and cy > ay0 and cy < ay1 then
                local parts = rootParts(rid)
                local first, bx0, bx1, by0, by1 = n + 1, 1e9, -1e9, 1e9, -1e9
                for i = 1, min(#parts, 16) do
                    local x, y = getPos(parts[i])
                    if x then
                        n = n + 1
                        local T = targets[n] or {}
                        targets[n] = T
                        T[1], T[2], T[3], T[4] = rid, x, y, parts[i]
                        if x < bx0 then bx0 = x end
                        if x > bx1 then bx1 = x end
                        if y < by0 then by0 = y end
                        if y > by1 then by1 = y end
                    end
                end
                if n >= first then
                    nb = nb + 1
                    local B = boxes[nb] or {}
                    boxes[nb] = B
                    B[1], B[2], B[3], B[4], B[5], B[6] = bx0 - hr, bx1 + hr, by0 - hr, by1 + hr, first, n
                end
            end
        end
        for j = #targets, n + 1, -1 do targets[j] = nil end
        for j = #boxes, nb + 1, -1 do boxes[j] = nil end
    end
    if not hurting then
        for j = #targets, 1, -1 do targets[j] = nil end
        for j = #boxes, 1, -1 do boxes[j] = nil end
    end
    local keep, R2 = {}, CONFIG.HIT_RADIUS * CONFIG.HIT_RADIUS
    for i = 1, #S.drops do
        local d = S.drops[i]
        local dt = SF.due(d, i)
        local dead = S.t - d.t0 > CONFIG.DROP_LIFE
        if dt and not dead then
            d.vy = d.vy - CONFIG.DROP_GRAVITY * dt
            d.x, d.y = d.x + d.vx * dt, d.y + d.vy * dt
            if d.hurts then
                local x, y = d.x, d.y
                for b = 1, #boxes do
                    local B = boxes[b]
                    if x > B[1] and x < B[2] and y > B[3] and y < B[4] then
                        for j = B[5], B[6] do
                            local T = targets[j]
                            local ex, ey = T[2] - x, T[3] - y
                            if ex * ex + ey * ey < R2 then
                                poison(T[1], 1)
                                local p = T[4]
                                local vx, vy = getVel(p)
                                SF.vel(p, vx + d.vx * 0.1 * CONFIG.SPRAY_PUSH, vy + d.vy * 0.05 * CONFIG.SPRAY_PUSH)
                                dead = true; break
                            end
                        end
                        if dead then break end
                    end
                end
            end
        end
        if dead then
            give(d.c)
        else
            if dt then
                local a = math.deg(atan2(d.vx, -d.vy))
                local px = CONFIG.TEX_PX.drop
                sprDraw(d.c, d.x, d.y, a, d.size * px[1] / px[2], d.size, 1)
            end
            keep[#keep + 1] = d
        end
    end
    S.drops = keep
end""", out)
assert "SF.rc = rootCenter" in out
rep_out("""    for v = 1, 3 do table.sort(S.voices[v].q, function(a, b) return a.t < b.t end) end""", """    for v = 1, 3 do
        local q = S.voices[v].q
        for j = #q, 25, -1 do q[j] = nil end        -- never more than 24 notes waiting
        SF.isort(q, "t")
    end""")
assert "table.sort(" not in out, "a table.sort is left"
# the tidy-up of the scan's lists: a list of what to check is taken every 0.5 s, then checked 12 a tick
rep_out("""    -- forget things not seen for a while or gone
    if S.t < (L.pruneT or -1) then return end
    L.pruneT = S.t + 0.5
    -- what each thing is gets worked out again every 30 s, so the list never grows without end
    if S.t >= (L.clsT or 0) then L.clsT = S.t + 30; L.cls = {} end
    for rid, R in pairs(L.roots) do
        if S.t - (R.seen or 0) > 4 or isOwnRoot(rid) or not isValid(Entity(rid)) then L.roots[rid] = nil end
    end
    for rid, R in pairs(L.props) do
        if S.t - (R.seen or 0) > 4 or isOwnRoot(rid) or not isValid(Entity(rid)) then L.props[rid] = nil end
    end
end""", """    -- forget things not seen for a while or gone: a list of what to check is taken every 0.5 s,
    -- then checked 12 a tick (instead of everything in one tick)
    local Q = L.pq or {}
    L.pq = Q
    if not L.pqi or L.pqi > #Q then
        if S.t < (L.pruneT or -1) then return end
        L.pruneT = S.t + 0.5
        -- what each thing is gets worked out again every 30 s, so the list never grows without end
        if S.t >= (L.clsT or 0) then L.clsT = S.t + 30; L.cls = {} end
        local m = 0
        for rid in pairs(L.roots) do m = m + 1; Q[m] = rid end
        for rid in pairs(L.props) do m = m + 1; Q[m] = rid end
        for j = #Q, m + 1, -1 do Q[j] = nil end
        L.pqi = 1
    end
    local last = min(#Q, L.pqi + 11)
    for k = L.pqi, last do
        local rid = Q[k]
        local R = L.roots[rid] or L.props[rid]
        if R and (S.t - (R.seen or 0) > 4 or isOwnRoot(rid) or not isValid(Entity(rid))) then
            L.roots[rid] = nil; L.props[rid] = nil
        end
    end
    L.pqi = last + 1
end""")

left = re.findall(r"pcall\([^,]*\.(setVelocity|setScale|setColor|setAngle|setPosition)\b", out)
print("routed:", counts, "| raw calls left:", left)
open(sys.argv[4], "w", encoding="utf-8").write(out)
print("composed", sys.argv[4])
