--[[ Sprite carrier demo: shows two custom PNG sprites stored inside the save.
     Each carrier is a Human ragdoll whose "Head" has a unique sorting order.
     The chip finds them with getSortingLayer(), deletes their unused parts,
     and then draws the sprites with setScale / setPosition / setAngle. ]]
local ORDERS = { [20000] = "coin", [20010] = "star" }
local SIZE   = { coin = 1.2, star = 1.0 }   -- world units across
local TEXEL  = 1 / 51.1                     -- world units per texture pixel at scale 1
local PIXELS = { coin = 64, star = 64 }     -- sprite widths in pixels

local car, done, t0 = {}, false, nil
local function call(e, m, ...) local ok, a, b, c = pcall(e[m], e, ...); if ok then return a, b, c end end

local function scan()
    local ok, all = pcall(entity.findAll)
    if not ok or type(all) ~= "table" then ok, all = pcall(entity.all_id) end
    if not ok or type(all) ~= "table" then return end
    for i = 1, #all do
        local v = all[i]
        local e = type(v) == "table" and v or Entity(v)
        if call(e, "getName") == "Head" then
            local _, order = call(e, "getSortingLayer")
            local key = type(order) == "number" and ORDERS[math.floor(order + 0.5)]
            if key and not car[key] then
                car[key] = e
                call(e, "freeze", 1); call(e, "setCollisionEnabled", 0)
                call(e, "setDraggable", 0); call(e, "setVisible", 0)
                -- delete the 13 unused body parts of this carrier
                local root = call(e, "getRoot")
                local kids = root and call(root, "getChildren") or nil
                local queue = { root }
                while #queue > 0 do
                    local p = table.remove(queue)
                    local ch = p and call(p, "getChildren")
                    if type(ch) == "table" then
                        for k = 1, #ch do
                            local c = type(ch[k]) == "table" and ch[k] or Entity(ch[k])
                            queue[#queue + 1] = c
                            if call(c, "getId") ~= call(e, "getId") then call(c, "delete") end
                        end
                    end
                end
                print("[Sprite] found carrier '" .. key .. "' (order " .. tostring(order) .. ")")
            end
        end
    end
end

function OnTick()
    local t = env.time()
    t0 = t0 or t
    if not done then
        scan()
        if (car.coin and car.star) or t - t0 > 3 then
            done = true
            print("[Sprite] carriers ready: coin=" .. tostring(car.coin ~= nil) .. " star=" .. tostring(car.star ~= nil))
        end
        return
    end
    local cx, cy = camera.getPosition()
    local k = 0
    for key, e in pairs(car) do
        local a = t * 1.2 + k * math.pi
        local s = SIZE[key] / (PIXELS[key] * TEXEL)
        call(e, "setScale", s, s)
        call(e, "setPosition", cx + math.cos(a) * 2, cy + 1 + math.sin(a) * 1)
        call(e, "setAngle", (t * 90) % 360)
        call(e, "setVisible", 1)
        k = k + 1
    end
end
