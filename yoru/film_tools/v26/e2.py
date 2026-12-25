import sys; sys.path.insert(0, '/tmp/claude-0/s/411227670288/scratchpad/yoru/y2')
from ed import rep
rep('8c_second_moves.lua', [
 ("""    local LEFT = { n = 0, all = 0 }                         -- (what was deleted""", """    local V = { n = 0, x = 0, y = 0, feet = 0, till = 0, pieces = 0, seen = {}, have = {} }           -- (what is in its way, see below. Most of the functions of these three parts are kept in it, too)
    local LEFT = { n = 0, all = 0 }                         -- (what was deleted"""),
 ("""    local V = { n = 0, x = 0, y = 0, feet = 0, till = 0, pieces = 0, seen = {}, have = {} }
    local MAP =""", """    local MAP ="""),
 ("    local function deleteOne(e)\n", "    function V.del(e)\n"),
 ("            deleteOne(p)\n            if r and r ~= p._id and not S.gone[r] then deleteOne(ent(r)) end\n", "            V.del(p)\n            if r and r ~= p._id and not S.gone[r] then V.del(ent(r)) end\n"),
 ("        if e and isValid(e) then deleteOne(e) end\n", "        if e and isValid(e) then V.del(e) end\n"),
 ("    local function putAway(e)\n", "    function V.putAway(e)\n"),
 ('ecall(p, "delete") else putAway(p) end', 'ecall(p, "delete") else V.putAway(p) end'),
])
print('ok')
