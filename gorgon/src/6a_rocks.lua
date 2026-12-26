---------------------------------------------------------------------
-- 10b. STATUES MADE OF MANY ROCKS, for custom mods. Such a body is not built like the game's melon: its legs are longer, its head or its belly bigger, and no picture of a finished
--      statue fits it. So every part of its body is measured (the game tells where the box is with which a part touches things, and how big its picture is), and a group of fitted
--      stones is laid over each part, as wide and as long as that part, turned like it, and always with its lit side up and to the front
---------------------------------------------------------------------
-- how the parts hang together. JOINT[part] = the part that holds it, the joint seen from the middle of that one (up), and seen from its own middle (forward, up); metres
K.JOINT = { false, { 1, 0.088, 0, -0.088 }, { 2, 0.088, 0, -0.088 }, { 3, 0.094, 0, -0.104 }, { 1, -0.072, 0, 0.13 }, { 5, -0.13, 0, 0.13 }, { 6, -0.13, -0.03, 0.03 },
    { 1, -0.072, 0, 0.13 }, { 8, -0.13, 0, 0.13 }, { 9, -0.13, -0.03, 0.03 }, { 3, 0.046, 0, 0.126 }, { 11, -0.129, 0, 0.129 }, { 3, 0.046, 0, 0.126 }, { 13, -0.129, 0, 0.129 } }
do
    -- HOME[part] = where its middle is in a living that stands, seen from the hip joint; CELL[part] = how wide and long it is in the game's own melon (metres; both for size 1)
    local HOME = { { 0, 0.072 }, { 0, 0.248 }, { 0, 0.424 }, { 0, 0.622 }, { 0, -0.13 }, { 0, -0.39 }, { 0.03, -0.55 }, { 0, -0.13 }, { 0, -0.39 }, { 0.03, -0.55 },
        { 0, 0.344 }, { 0.01, 0.086 }, { 0, 0.344 }, { 0.01, 0.086 } }
    local CELL = { { 8, 9 }, { 8, 10 }, { 8, 10 }, { 10, 10 }, { 4, 13 }, { 4, 13 }, { 7, 3 }, { 4, 13 }, { 4, 13 }, { 7, 3 }, { 4, 13 }, { 5, 13 }, { 4, 13 }, { 5, 13 } }
    -- what lies in front of what when the game gives two parts the same number: the foot behind first, the arm in front last
    local DEPTH = { 9, 10, 11, 12, 8, 7, 6, 3, 2, 1, 14, 13, 5, 4 }
    local OWN = { form = 1 }                            -- the same measures of his own melon
    -- the groups of stones: { kind, how wide and how long one is as it is drawn (metres), made for a head }
    local KIND, nKIND = {}, 0
    for i = 1, seqLen(CONFIG.PICS) do
        local k = CONFIG.PICS[i][1]
        if string.sub(k, 1, 2) == "rk" then nKIND = nKIND + 1; KIND[nKIND] = { k, TEX[k][1] * NAT * TEXEL, TEX[k][2] * NAT * TEXEL, string.sub(k, 1, 3) == "rkh" } end
    end
    local USED = {}                                     -- USED[number] = this place in the drawing order belongs to a statue

    -- a box round a part, as the game tells it: its middle, its width, its height (form 1). Should a version of the game tell two corners (form 2) or a corner and the size (form 3)
    -- instead, his own melon shows it: there the box of a part has to be where the part is
    local function box(e, what, form)
        local a, b, c, d = call(e, what)
        if not (fin(a) and fin(b) and fin(c) and fin(d)) then return nil end
        if form == 2 then a, b, c, d = (a + c) / 2, (b + d) / 2, abs(c - a), abs(d - b) elseif form == 3 then a, b = a + c / 2, b + d / 2 end
        if c < 0.01 or d < 0.01 or c > 30 or d > 30 then return nil end
        return a, b, c, d
    end
    -- the box round a turned part is bigger than the part. How wide and how long is the part itself? (Near 45 degrees such a box does not tell it: then the shape of its picture does)
    local function unturn(w, h, a, shape)
        local c, s = abs(cos(a * D2R)), abs(sin(a * D2R))
        local sum, k = (w + h) / (c + s), c - s
        local d0 = sum * (shape - 1) / (shape + 1)
        local d1 = abs(k) > 0.05 and clamp((w - h) / k, -0.94 * sum, 0.94 * sum) or d0
        local d = d0 + (d1 - d0) * clamp((abs(k) - 0.15) / 0.25, 0, 1)
        return (sum + d) / 2, (sum - d) / 2
    end
    -- measures one part: B.x, y, a = where it is; ox, oy = the middle of its box, seen from the part; w, h = how wide and long that box is; px, py, pw, ph = the same for its picture
    local function one(B, i, e, form)
        local x, y = getPos(e)
        if not x then return false end
        local a = call(e, "getAngle")
        a = fin(a) and a or 0
        local c, s = cos(a * D2R), sin(a * D2R)
        local pw, ph = call(e, "getSize")
        pw, ph = fin(pw) and abs(pw) or 0, fin(ph) and abs(ph) or 0
        if min(pw, ph) < 0.01 or max(pw, ph) > 30 then pw, ph = 0, 0 end
        local qx, qy, qw, qh = box(e, "getBounds", 1)
        if qx and (abs(qx - x) > 3 or abs(qy - y) > 3) then qx = nil end
        if qx then pw, ph = unturn(qw, qh, a, pw > 0 and pw / ph or 1) end                         -- (a mod can be bigger as a whole: only the box in the world tells that for certain)
        local px, py = 0, 0
        if qx then local dx, dy = qx - x, qy - y; px, py = dx * c + dy * s, dy * c - dx * s end
        local bx, by, bw, bh = box(e, "getColliderBounds", form)
        if bx then
            -- (a box that is much bigger than the picture, or far away from it, holds other parts too: it tells nothing about this one)
            local rw, rh = qw or pw * abs(c) + ph * abs(s), qh or pw * abs(s) + ph * abs(c)
            if pw > 0 and (bw > 1.3 * rw + 0.05 or bh > 1.3 * rh + 0.05 or abs(bx - (qx or x)) > 0.6 * rw + 0.05 or abs(by - (qy or y)) > 0.6 * rh + 0.05) then bx = nil
            elseif abs(bx - x) > 3 or abs(by - y) > 3 then bx = nil end
        end
        B.e[i], B.id[i], B.x[i], B.y[i], B.a[i], B.px[i], B.py[i], B.pw[i], B.ph[i] = e, e._id, x, y, a, px, py, pw, ph
        if bx then
            local dx, dy = bx - x, by - y
            B.ox[i], B.oy[i] = dx * c + dy * s, dy * c - dx * s
            B.w[i], B.h[i] = unturn(bw, bh, a, pw > 0 and pw / ph or 1)
            B.low = min(B.low, by - bh / 2)
            B.real = B.real + 1
        end
        B.n = B.n + 1
        local _, o = call(e, "getSortingLayer")
        B.o[i] = fin(o) and o or 0
        return true
    end
    -- (the last three rows: where the parts are in the pose and which way they are turned; then: which stones come first, which lie in front, how many of each kind it has)
    local function row() return { false, false, false, false, false, false, false, false, false, false, false, false, false, false } end
    local function empty()
        return { n = 0, real = 0, low = 1e9, loose = false, fits = false, J = false, e = row(), id = row(), x = row(), y = row(), a = row(), ox = row(), oy = row(), w = row(), h = row(),
            px = row(), py = row(), pw = row(), ph = row(), o = row(), l = row(), r = row(), b = row(), t = row(), X = row(), Y = row(), A = row(), L = row(), F = row(), C = row() }
    end
    -- (these tables are used again and again: only a statue of rocks keeps its own ones, as long as it stands)
    local SPARE, nSPARE = {}, 0
    local function blank()
        local B = SPARE[nSPARE]
        if B then SPARE[nSPARE] = nil; nSPARE = nSPARE - 1 else B = empty() end
        for k, t in pairs(B) do if type(t) == "table" and k ~= "J" then for i = 1, 30 do if t[i] then t[i] = false end end end end
        B.n, B.real, B.low, B.loose, B.fits = 0, 0, 1e9, false, false
        return B
    end
    function K.notKept(B) if B and nSPARE < 6 then nSPARE = nSPARE + 1; SPARE[nSPARE] = B end end
    -- measures a whole living (while it still moves: the game tells nothing about the box of a thing that is out of its physics)
    function K.boxes(R, form)
        local B = blank()
        if R.n >= 6 then for i = 1, 14 do if R.e[i] then one(B, i, R.e[i], form or OWN.form) end end
        else                                            -- (another kind of creature: its fourteen biggest parts)
            local Q, size = blank(), {}
            for i = 1, min(R.nAll, 30) do
                if one(Q, i, R.all[i], form or OWN.form) then size[i] = Q.w[i] and Q.w[i] * Q.h[i] or 0.5 * Q.pw[i] * Q.ph[i] end
            end
            if Q.real >= 2 then for i = 1, min(R.nAll, 30) do if not Q.w[i] then size[i] = nil end end end                                  -- (what has no box is only the thing that holds the parts together)
            for k = 1, 14 do
                local best, bs = nil, 0.0016
                for i = 1, min(R.nAll, 30) do if size[i] and size[i] > bs then best, bs = i, size[i] end end
                if not best then break end
                size[best] = nil
                for key, t in pairs(Q) do if type(t) == "table" and key ~= "J" then B[key][k] = t[best] or false end end
                B.n = k
                if Q.w[best] then B.real = B.real + 1 end
            end
            B.low, B.loose = Q.low, true
            K.notKept(Q)
        end
        return B
    end
    -- his own melon is measured once: that is what a body of the game looks like to these functions
    function K.learnOwn()
        local R = S.melon
        if not R or R.n < 14 or OWN.id == R.id or (OWN.tries or 0) >= 6 or S.t < (OWN.t or 0) then return end
        OWN.t, OWN.tries = S.t + 1, (OWN.tries or 0) + 1
        local best, bd, bf = nil, 1e9, 1
        for form = 1, 3 do
            local B = K.boxes(R, form)
            local d = 0
            for i = 1, 14 do if B.w[i] then d = d + abs(B.ox[i]) + abs(B.oy[i]) end end
            d = B.real > 0 and d / B.real + (14 - B.real) * 0.02 or 9
            if d < bd - 0.01 then best, bd, bf = B, d, form end
            if d < 0.08 and B.real >= 12 then break end -- (as the game's reference says: nothing else has to be tried)
        end
        if not best then return end
        OWN.B, OWN.form, OWN.id, OWN.z, OWN.f = best, bf, R.id, R.size, R.face
        log("[Gorgon] he knows how a melon is built (" .. best.real .. " of 14 boxes, form " .. bf .. ")")
    end
    -- A CUSTOM MOD? The game has a list of all mods that are installed ("name|number"). A mod also carries that long number in its own name, and the game's own livings are all called
    -- living_melon, living_pumpkin and so on
    local MODS = { n = 0, t = -1e9 }
    local function listed(name)
        if name == "" then return false end
        if S.t - MODS.t > 60 then                       -- (read once a minute at most, and only when a living has a name that tells nothing)
            MODS.t, MODS.n = S.t, 0
            if spawn and spawn.getMods then
                BUD.n = BUD.n + 1
                local ok, l = pcall(spawn.getMods)
                for i = 1, ok and min(seqLen(l), 600) or 0 do if type(l[i]) == "string" then MODS.n = MODS.n + 1; MODS[MODS.n] = string.lower(l[i]) end end
            end
        end
        local q = name .. "|"
        for i = 1, MODS.n do if string.find(MODS[i], q, 1, true) == 1 then return true end end
        return false
    end
    function K.isMod(R)
        local a = string.lower(tostring(call(R.root, "getName") or ""))
        local b = string.lower(tostring(call(R.root, "getLocalizedName") or ""))
        if string.find(a, "%d%d%d%d%d%d%d%d%d%d") or string.find(b, "%d%d%d%d%d%d%d%d%d%d") then return true end
        if string.find(a, "living_", 1, true) then return false end
        if listed(a) or a ~= b and listed(b) then return true end
        local own = S.melon and string.lower(tostring(call(S.melon.root, "getName") or "")) or ""
        return a ~= "" and string.find(own, "living_", 1, true) ~= nil                             -- (only if his own melon shows that the game's names are like that)
    end
    -- IS THIS BODY BUILT LIKE THE GAME'S? How far its parts are from his own ones, on average (metres), and how far the worst of head and trunk
    function K.different(R, B)
        if B.loose then return true end
        local O, z, f = OWN.B, R.size, R.face
        local boxes = B.real >= 9 and (not O or O.real >= 9)
        local sum, n, most = 0, 0, 0
        for i = 1, 14 do
            local w, h, ox, oy = B.w[i], B.h[i], B.ox[i], B.oy[i]
            if not boxes then w, h, ox, oy = B.pw[i], B.ph[i], B.px[i], B.py[i] end
            local W, H, X, Y = CELL[i][1] * TEXEL, CELL[i][2] * TEXEL, 0, 0
            if O and (boxes and O.w[i] or not boxes and O.pw[i]) then
                local q, g = OWN.z, OWN.f
                if boxes then W, H, X, Y = O.w[i] / q, O.h[i] / q, O.ox[i] * g / q, O.oy[i] / q else W, H, X, Y = O.pw[i] / q, O.ph[i] / q, O.px[i] * g / q, O.py[i] / q end
            elseif not boxes then w = nil end
            if w and w > 0 then
                local d = (abs(w / z - W) + abs(h / z - H) + abs(ox * f / z - X) + abs(oy / z - Y)) / 2
                sum, n = sum + d, n + 1
                if i <= 4 and d > most then most = d end
            end
        end
        if n < 7 then return false end
        if O and boxes then                             -- (the boxes of a melon, but pictures of quite another size: a mod that was drawn over the game's own body)
            local q, u, m = OWN.z, 0, 0
            for i = 1, 14 do
                if i ~= 4 and O.pw[i] and O.pw[i] > 0 and B.pw[i] and B.pw[i] > 0 then
                    local r = (B.pw[i] * B.ph[i] * q * q) / (O.pw[i] * O.ph[i] * z * z)
                    if r < 1 then r = 1 / max(r, 0.01) end
                    u, m = u + min(r, 9), m + 1
                end
            end
            if m >= 9 and u / m > 2.2 then return true, sum / n end
        end
        local far = CONFIG.ROCK_DIFFERENT * (boxes and 1 or 2)
        return sum / n > far or most > 3 * far, sum / n
    end

    -- HOW BIG THE STONES ON A PART ARE. A part is drawn a little bigger than its box, hair even more, and a hand can stick out below its forearm. B.l, r, b, t = left, right, bottom
    -- and top of the stones, seen from the part
    local function widen(a, b, pa, pb, need)            -- makes the way from a to b at least so long, inside pa to pb
        local miss = need - (b - a)
        if miss <= 0 then return a, b end
        local ra, rb = max(0, a - pa), max(0, pb - b)
        if ra + rb < 1e-4 then return a, b end
        miss = min(miss, ra + rb)
        return a - miss * ra / (ra + rb), b + miss * rb / (ra + rb)
    end
    -- some mods have a careless box on one leg or arm (none, or one as thin as a stick) and a good one on the other, which is drawn just as big: then the good one counts for both
    local TWIN = { 5, 8, 6, 9, 7, 10, 11, 13, 12, 14 }
    local function twins(B)
        for k = 1, 9, 2 do
            local i, j = TWIN[k], TWIN[k + 1]
            if (B.w[j] and B.w[j] * B.h[j] or 0) < (B.w[i] and B.w[i] * B.h[i] or 0) then i, j = j, i end                                  -- (j = the one with the bigger box)
            if B.x[i] and B.w[j] and B.pw[i] > 0 and abs(B.pw[i] - B.pw[j]) < 0.12 * B.pw[j] and abs(B.ph[i] - B.ph[j]) < 0.12 * B.ph[j]
                and (not B.w[i] or B.w[i] * B.h[i] < 0.6 * B.w[j] * B.h[j]) then
                B.ox[i], B.oy[i], B.w[i], B.h[i] = B.ox[j], B.oy[j], B.w[j], B.h[j]
            end
        end
    end
    local function stones(B, z)
        B.fits = true
        if not B.loose then twins(B) end
        local g, ground = CONFIG.ROCK_GROW, nil
        if B.real < 9 and S.melon and not B.loose then
            local _, y1 = getPos(S.melon.e[7])
            local _, y2 = getPos(S.melon.e[10])
            ground = y1 and y2 and min(y1, y2) - 0.0294 * S.melon.size
            if ground and (not B.y[1] or B.y[1] < ground or B.y[1] > ground + 1.7 * z) then ground = nil end
        end
        for i = 1, 14 do
            if B.x[i] then
                local pw, ph = B.pw[i], B.ph[i]
                local pl, pr, pb, pt = B.px[i] - pw / 2, B.px[i] + pw / 2, B.py[i] - ph / 2, B.py[i] + ph / 2
                local l, r, b, t
                local head, hand, foot = i == 4 and not B.loose, (i == 12 or i == 14) and not B.loose, (i == 7 or i == 10) and not B.loose
                if B.w[i] then
                    local x, y, w, h = B.ox[i], B.oy[i], B.w[i], B.h[i]
                    l, r, b, t = x - w * g / 2, x + w * g / 2, y - h * g / 2, y + h * g / 2
                    if foot and abs(B.a[i]) < 45 then b = y - h / 2 end                             -- (it must not sink into the ground)
                    if pw > 0 then
                        l, r, b, t = max(l, min(pl, x - w / 2)), min(r, max(pr, x + w / 2)), max(b, min(pb, y - h / 2)), min(t, max(pt, y + h / 2))
                        -- (a very small box in a big picture: the drawing is bigger than the box. But a long leg hangs far below the middle of its picture: only the picture round the box counts)
                        l, r = widen(l, r, pl, pr, 0.80 * min(x - pl, pr - x))
                        b, t = widen(b, t, pb, pt, 0.80 * min(y - pb, pt - y))
                        if head then
                            local m = 0.055 * z
                            l, r, b, t = l - clamp((l - pl) * 0.5, 0, m), r + clamp((pr - r) * 0.5, 0, m), b - clamp((b - pb) * 0.25, 0, 0.5 * m), t + clamp((pt - t) * 0.5, 0, m)
                        elseif hand then b = b - clamp((b - pb - 0.05) * 0.5, 0, 0.06 * z) end
                    end
                elseif pw > 0 and (B.loose or i <= 4) then                                          -- (no box: the middle of its picture)
                    l, r, b, t = B.px[i] - 0.39 * pw, B.px[i] + 0.39 * pw, B.py[i] - 0.43 * ph, B.py[i] + 0.43 * ph
                elseif pw > 0 then                      -- (an arm or a leg without a box: from its joint down to the end of its picture)
                    local m = (foot and 0.03 or 0.13) * z
                    l, r, b, t = B.px[i] - 0.32 * pw, B.px[i] + 0.32 * pw, B.py[i] - 0.45 * ph, min(B.py[i] + 0.45 * ph, m)
                    if ground and cos(B.a[i] * D2R) > 0.8 and i >= 5 and i <= 10 then b = max(b, ground - B.y[i]) end
                    if t - b < 0.25 * ph then t = b + (foot and 0.16 or 0.25) * ph end
                end
                if l and r - l > 0.02 and t - b > 0.02 then B.l[i], B.r[i], B.b[i], B.t[i] = l, r, b, t end
            end
        end
    end

    -- THE POSE OF SUCH A BODY. It bends where its parts really meet. Built like the game's melon: in the same joints; longer legs: where the pictures of thigh and shin touch each other.
    -- T.J[part] = the part that holds it, the joint seen from that one (up), from itself (forward, up), and from the holder again (forward); metres, as it stands there
    local X, Y = {}, {}
    local function fit(T)
        local B, z, side = T.shape, T.z, T.R.face
        local JOINT, P = K.JOINT, POSE[T.pose].p
        if not B.J then B.J = { false }; for i = 2, 14 do B.J[i] = { 0, 0, 0, 0, 0 } end end
        local J = B.J
        X[1], Y[1] = B.x[1], B.y[1]
        for i = 2, 14 do
            local q = JOINT[i]
            local h = q[1]
            -- where it is when it stands up straight: at the game's own distance, if this mod keeps to that; else as it stands there now
            local dx, dy = (HOME[i][1] - HOME[h][1]) * side * z, (HOME[i][2] - HOME[h][2]) * z
            local c, s = cos(B.a[h] * D2R), sin(B.a[h] * D2R)
            local ux, uy = B.x[i] - B.x[h], B.y[i] - B.y[h]
            ux, uy = ux * c + uy * s, uy * c - ux * s
            if abs(near180(B.a[i] - B.a[h])) < 30 and abs(ux - dx) + abs(uy - dy) > 0.09 * z then dx, dy = ux, uy end
            X[i], Y[i] = X[h] + dx, Y[h] + dy
            local jx, jy = X[h], Y[h] + q[2] * z
            if B.l[i] and B.l[h] then
                local m = 0.02 * z
                local l, r, b, t = X[i] + B.l[i], X[i] + B.r[i], Y[i] + B.b[i], Y[i] + B.t[i]
                local L, R, U, O = X[h] + B.l[h], X[h] + B.r[h], Y[h] + B.b[h], Y[h] + B.t[h]
                local good = jx > max(l, L) - m and jx < min(r, R) + m and jy > max(b, U) - m and jy < min(t, O) + m
                if not good then
                    jx, jy = (max(l, L) + min(r, R)) / 2, (max(b, U) + min(t, O)) / 2
                    if i == 11 or i == 13 then jy = clamp(t - 0.4 * (r - l), U, O) end             -- (a shoulder sits at the top of the arm)
                end
            end
            local v = J[i]
            v[1], v[2], v[3], v[4], v[5] = h, jy - Y[h], jx - X[i], jy - Y[i], jx - X[h]
        end
        T.J = J
        -- every part in the pose, from the hips outwards
        local gx, gy, ga, f = B.X, B.Y, B.A, T.face
        gx[1], gy[1], ga[1] = 0, 0, f * P[1][3]
        for i = 2, 14 do
            local q = J[i]
            local h = q[1]
            local a = f * P[i][3]
            local c, s = cos(ga[h] * D2R), sin(ga[h] * D2R)
            local jx, jy = gx[h] + c * q[5] - s * q[2], gy[h] + s * q[5] + c * q[2]
            c, s = cos(a * D2R), sin(a * D2R)
            gx[i], gy[i], ga[i] = jx - c * q[3] + s * q[4], jy - s * q[3] - c * q[4], a
        end
        -- its lowest stone lies on the ground, its hips stay where they are
        local low, top = 1e9, -1e9
        for i = 1, 14 do
            if B.l[i] then
                local c, s = cos(ga[i] * D2R), sin(ga[i] * D2R)
                local x, y, w, h = (B.l[i] + B.r[i]) / 2, (B.b[i] + B.t[i]) / 2, B.r[i] - B.l[i], B.t[i] - B.b[i]
                local mid, half = gy[i] + s * x + c * y, (abs(s) * w + abs(c) * h) * 0.5
                if mid - half * 0.94 < low and (i >= 5 and i <= 10 or i == 1) then low = mid - half * 0.94 end
                if mid + half > top then top = mid + half end
            end
        end
        if low > 1e8 then return false end
        for i = 1, 14 do gx[i], gy[i] = gx[i] + B.x[1], gy[i] - low + T.gy end
        T.px, T.py, T.pa, T.tall = gx, gy, ga, max(0.3, top - low)
        return true
    end

    local function free()                               -- how many groups of stones are free
        local n = 0
        for i = 1, nKIND do local P = PIC[KIND[i][1]]; for j = 1, CONFIG.ROCK_MOST do local c = P[j]; if c == nil then break end if not c.used then n = n + 1 end end end
        return n
    end
    -- takes a living for a statue of rocks; gives false if there are not enough stones left
    function K.rockStatue(T, B, stay)
        if not CONFIG.ROCKS or not B or B.n < 3 or free() < min(B.n, 6) then return false end
        if not B.fits then stones(B, T.z) end
        local some = 0
        for i = 1, 14 do if B.l[i] then some = some + 1 end end
        if some < 3 then return false end
        T.shape, T.rk, T.nrk, T.laid = B, row(), 0, 0
        for i = 1, 14 do T.x[i], T.y[i], T.a[i] = B.x[i], B.y[i], B.a[i] end
        T.gx, T.gy = B.x[1] or T.R.x, B.low
        if B.low > 1e8 then                             -- (no boxes: the ground is where its lowest stones end)
            for i = 1, 14 do if B.l[i] then T.gy = min(T.gy, B.y[i] + B.b[i]) end end
        end
        local whole = B.n == 14 and not B.loose and not stay
        if whole then T.pose = S.n.stones % 2 + 1; whole = fit(T) end
        if not whole then                               -- (it stays as it stands)
            T.pose, T.stay = nil, true
            T.px, T.py, T.pa = T.x, T.y, T.a
            local top = -1e9
            for i = 1, 14 do if B.l[i] then top = max(top, B.y[i] + B.t[i]) end end
            T.tall = max(0.3, top - T.gy)
        end
        T.big = clamp(T.tall / 1.3, 0.4, 2.5)
        -- the order in which the stones come (from the head down), and which of them lie in front (as the parts themselves do)
        local L, N, F = B.L, 0, B.F
        for i = 1, 14 do
            if B.l[i] then
                local k = N
                while k > 0 and T.py[L[k]] < T.py[i] do L[k + 1] = L[k]; k = k - 1 end                -- (sorted in from the back)
                L[k + 1] = i; N = N + 1
                local n = 0
                for j = 1, 14 do if B.l[j] and (B.o[j] < B.o[i] or B.o[j] == B.o[i] and DEPTH[j] < DEPTH[i]) then n = n + 1 end end
                F[i] = n
            end
        end
        T.list, T.nList, T.front = L, N, F
        local slot = 0
        while USED[slot] and slot < 17 do slot = slot + 1 end
        USED[slot] = T; T.slot = slot
        return true
    end

    -- WHICH GROUP? The free one whose shape is nearest to the part, whose stones have about their own size on it, and that this statue does not have yet; it may lie on its side or be
    -- mirrored, but its light has to come from the front and from above
    local function pick(T, w, h, a, head)
        local f, lo, hi = T.face, CONFIG.ROCK_STRETCH[1], CONFIG.ROCK_STRETCH[2]
        local up, upM, ul, side, sideM, sl = 0, 1, -9, 90, 1, -9
        for q = 0, 7 do
            local turn, m = 90 * (q % 4), q < 4 and 1 or -1
            local g = (a + turn) * D2R
            local c, s = cos(g), sin(g)
            local light = (m * 0.68 * c - 0.73 * s) * f * 0.68 + (m * 0.68 * s + 0.73 * c) * 0.73
            if turn % 180 == 0 then if light > ul then up, upM, ul = turn, m, light end elseif light > sl then side, sideM, sl = turn, m, light end
        end
        local best, bi, kx, ky, turn, bc = nil, 0, 1, 1, 0, 1e9
        for i = 1, nKIND do
            local k = KIND[i]
            local P, any = PIC[k[1]], false
            for j = 1, CONFIG.ROCK_MOST do local c = P[j]; if c == nil then break end if not c.used then any = true; break end end
            if any then
                for q = 1, 2 do
                    local x, y = (q == 1 and w or h) / k[2], (q == 1 and h or w) / k[3]
                    local r, z = x / y, x * y
                    if r < 1 then r = 1 / r end
                    if z < 1 then z = 1 / z end
                    local far = max(0, lo / min(x, y) - 1) + max(0, max(x, y) / hi - 1)             -- (it cannot be made so small or so big)
                    local cost = min(r - 1, 4) + 0.25 * min(z - 1, 4) + 0.10 * (T.shape.C[i] or 0) + ((k[4] ~= head) and 0.6 or 0) - 0.35 * (q == 1 and ul or sl) + 6 * min(far, 3)
                    if cost < bc then best, bi, bc, kx, ky, turn = k[1], i, cost, x * (q == 1 and upM or sideM), y, (q == 1 and up or side) end
                end
            end
        end
        if best then T.shape.C[bi] = (T.shape.C[bi] or 0) + 1 end
        return best, kx, ky, turn
    end
    -- lays the stones on part i, where that part really is now
    local function lay(T, i)
        local B, e = T.shape, T.shape.e[i]
        local x, y = getPos(e)
        if not x then return end
        local a = call(e, "getAngle")
        a = fin(a) and a or T.pa[i]
        local w, h = B.r[i] - B.l[i], B.t[i] - B.b[i]
        local kind, kx, ky, turn = pick(T, w, h, a, i == 4 and not B.loose)
        local c = kind and take(kind)
        if not c then return end
        local lo, hi = CONFIG.ROCK_STRETCH[1], CONFIG.ROCK_STRETCH[2]
        local cs, sn, ox, oy = cos(a * D2R), sin(a * D2R), (B.l[i] + B.r[i]) / 2, (B.b[i] + B.t[i]) / 2
        kx, ky = sign(kx) * clamp(abs(kx), lo, hi), clamp(ky, lo, hi)
        local rx, ry = x + ox * cs - oy * sn, y + ox * sn + oy * cs
        if i >= 5 and i <= 10 and not B.loose then      -- (the stones of a leg or a foot stand on the ground, never in it)
            local tx, g = TEX[kind], (a + turn) * D2R
            local half = (abs(sin(g)) * abs(kx) * tx[1] + abs(cos(g)) * ky * tx[2]) * NAT * TEXEL * 0.47
            if ry - half < T.gy then ry = T.gy + half end
        end
        T.nrk = T.nrk + 1
        T.rk[T.nrk] = c
        c.part, c.rx, c.ry, c.ra, c.rkx, c.rky, c.rt, c.rset = i, rx, ry, a + turn, kx, ky, S.t, false
        local back = not B.loose and i >= 8 and (i <= 10 or i >= 13)
        c.tone, c.al = back and CONFIG.ROCK_BACK or 1, -1
        c.at = CONFIG.ROCK_ORDER + 16 * T.slot + T.front[i]
        call(c.e, "setSortingLayer", "Default", c.at)
    end
    local POP = 0.13                                    -- (seconds: a group jumps into its place)
    -- lays all stones that belong there after the share u (0..1) of the time, and lets the last ones settle; gives true when nothing moves any more
    function K.layRocks(T, u)
        local n = min(T.nList, floor(u * T.nList + 0.999))
        for _ = 1, 2 do if T.laid < n then T.laid = T.laid + 1; lay(T, T.list[T.laid]) end end
        local still = T.laid >= T.nList
        for j = 1, T.nrk do
            local c = T.rk[j]
            if not c.rset then
                local k = (S.t - c.rt) / POP
                if k >= 1 then c.rset = true; draw(c, c.rx, c.ry, c.ra, c.rkx, c.rky, 1)
                else
                    still = false
                    local s = 0.55 + 0.45 * (1 + 2.1 * (k - 1) ^ 3 + 1.1 * (k - 1) ^ 2)
                    draw(c, c.rx, c.ry, c.ra, c.rkx * s, c.rky * s, min(1, 0.4 + 2 * k))
                end
            end
        end
        return still
    end
    function K.keepRocks(T) for j = 1, T.nrk do local c = T.rk[j]; if c.rset then draw(c, c.rx, c.ry, c.ra, c.rkx, c.rky, 1) end end end
    -- THE STATUE FALLS TO PIECES: the groups of stones come off (all of them, or only those of the parts in the list) and fly away from the hit
    function K.dropRocks(T, only, vx, vy, quiet)
        local n = 0
        for j = 1, T.nrk do
            local c = T.rk[j]
            local off = not only
            if only then for k = 1, seqLen(only) do if only[k] == c.part then off = true end end end
            if not off then n = n + 1; T.rk[n] = c
            elseif quiet then give(c)
            else
                local tx = TEX[c.kind]
                local d = min(abs(c.rkx) * tx[1], abs(c.rky) * tx[2]) * NAT * TEXEL
                K.tumble(c, { x = c.rx, y = c.ry, a = c.ra, kx = c.rkx, ky = c.rky, vx = vx * rand(0.10, 0.32) + rand(-1.1, 1.1), vy = vy * 0.2 + rand(0.2, 2.2), va = rand(-200, 200), g = 9.8,
                    floor = T.gy + 0.36 * d, s0 = 1, s1 = 1, life = rand(2.0, 2.8) })
            end
        end
        for j = n + 1, T.nrk do T.rk[j] = false end
        T.nrk = n
    end
    function K.endRocks(T)
        if T.slot and USED[T.slot] == T then USED[T.slot] = nil end
        if T.shape and T.nrk == 0 then K.notKept(T.shape); T.shape, T.rk = nil, nil end
    end
    -- the notes of such a statue (numbers only), and how a script that is started again builds it up once more
    function K.rockNote(T)
        local B = T.shape
        return { id = B.id, l = B.l, r = B.r, b = B.b, t = B.t, o = B.o, loose = B.loose }
    end
    function K.rockAgain(T, q, half)
        if type(q) ~= "table" or type(q.id) ~= "table" then return false end
        local B = blank()
        B.loose, B.fits = q.loose, true
        for i = 1, 14 do
            local e = q.id[i] and ent(q.id[i])
            local x, y = getPos(e)
            if x then
                local a = call(e, "getAngle")
                B.e[i], B.id[i], B.x[i], B.y[i], B.a[i], B.o[i], B.n = e, e._id, x, y, fin(a) and a or 0, q.o[i] or 0, B.n + 1
                if not (half and (i >= 2 and i <= 4 or i >= 11)) then B.l[i], B.r[i], B.b[i], B.t[i] = q.l[i], q.r[i], q.b[i], q.t[i] end
            end
        end
        B.low = T.gy
        return K.rockStatue(T, B, true)
    end
end
