import sys; sys.path.insert(0, '/tmp/claude-0/s/411227670288/scratchpad/yoru/y2')
from ed import rep
rep('8c_second_moves.lua', [
 ("""    -- SOMEBODY OR SOMETHING IS GONE FOR GOOD: every part is deleted, one by one, then what is left of it. Nothing that is his own ever is. (apart: each part is a thing of its own, the pictures
    -- of another creature)
""", """    -- SOMEBODY OR SOMETHING IS GONE FOR GOOD: every part is deleted, one by one, then what is left of it. Nothing that is his own ever is. (claims: these are the pictures of another creature,
    -- each of them is a thing of its own, and that is the table in which they are marked. Marks of something that is gone may still be in it, and its number may belong to something new by now)
"""),
 ("""    local function deleteAll(rid, parts, apart)
        LEFT.n = LEFT.n + 1; LEFT[LEFT.n] = { id = rid, parts = parts, t = S.t + 0.12, tries = 0 }
        for i = seqLen(parts), 1, -1 do
            local p = parts[i]
            local r = apart and p and rootIdOf(p._id) or nil
""", """    function V.picture(e)                                   -- (is it still a picture? It has no body, and it is called like his own ones, or at least it hangs still)
        BUD.n = BUD.n + 2
        if seqLen(call(e, "getChildren")) >= 3 then return false end
        if V.paint and lowName(e) == V.paint then return true end
        local still = call(e, "isFrozen")
        return still ~= 0 and still ~= false
    end
    local function deleteAll(rid, parts, claims)
        if claims then
            local l, n = {}, 0
            for i = 1, seqLen(parts) do
                local p = parts[i]
                if V.picture(p) then n = n + 1; l[n] = p; claims[p._id] = nil end
            end
            if n == 0 then return end
            rid, parts = l[1]._id, l
        end
        LEFT.n = LEFT.n + 1; LEFT[LEFT.n] = { id = rid, parts = parts, t = S.t + 0.12, tries = 0 }
        for i = seqLen(parts), 1, -1 do
            local p = parts[i]
            local r = claims and p and rootIdOf(p._id) or nil
"""),
 ("            if q then q.crew, q.apart, q.quiet = true, true, n % 2 == 1; n = n + 1 end\n", "            if q then q.crew, q.claims, q.quiet = true, t, n % 2 == 1; n = n + 1 end\n"),
 ("            deleteAll(v.rid, v.parts, v.apart)\n", "            deleteAll(v.rid, v.parts, v.claims)\n"),
 ("""        local t, key, word = V.crewOf(id)
        if t then
""", """        local t, key, word = V.crewOf(id)
        if t and key ~= S.key and inWay(x, y) and not V.picture(e) then t = nil end          -- (an old mark: that is something new)
        if t then
"""),
])
s = open('/home/user/yoru/src/8c_second_moves.lua').read(); assert 'apart' not in s.split('-- 39. THE LAST ATTACK')[0].split('local LEFT = {')[1].split('-- HIS FACE')[0].replace('(apart', ''), 'apart is still used'
print('ok')
