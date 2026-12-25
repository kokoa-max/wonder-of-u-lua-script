import sys; sys.path.insert(0, '/tmp/claude-0/s/411227670288/scratchpad/yoru/y2')
from ed import rep
# ---- settings
rep('1_config.lua', [
('''    DOWN_TIME       = 1.25,             -- at 0 health: he sinks to one knee, then he breaks up into afterimages
    REVIVE_AFTER    = 1.0,              -- any button this long after that brings him back
''',
'''    -- AT 0 HEALTH in his second form he falls flat on his face, spits blood, there is blood all over him, and he stays lying there
    FALL            = { 0.46, 0.52 },   -- so long he still stands and coughs up blood, then so long he falls (seconds)
    FALL_SLIDE      = 0.30,             -- his feet slip back this far as he falls (metres)
    FALL_COUGHS     = { 0.75, 1.55, 2.75 },     -- lying there he spits blood once more after so many seconds each ({} = never)
    FALL_BLOOD      = 1.0,              -- how much blood bursts out of him (0 = none, 2 = twice as big)
    REVIVE_AFTER    = 1.6,              -- any button this long after he has hit the ground brings him back
'''),
])
# ---- his body: all of him is turned about the tips of his toes
rep('5_body.lua', [
('''-- a point of his body in the world
function K.W(x, y)''',
'''-- HE FALLS (section 29): everything of him, just as he stands there, is turned about the tips of his toes. S.fell = { a = how far (degrees: 0 = upright,
-- 90 = flat on his face), c, s = its cosine and sine, px = where his toes are, dx = how far they have slipped, dy = how much higher he lies }
function K.fallen(x, y)
    local F = S.fell
    x = x - F.px
    return F.px + F.dx + x * F.c + y * F.s, F.dy - x * F.s + y * F.c
end
-- a point of his body in the world
function K.W(x, y)'''),
('''    m = m or 1
    rot = rot or (b - Q.a0 * m)
''',
'''    m = m or 1
    rot = rot or (b - Q.a0 * m)
    if S.fell and not Q.free then x, y = K.fallen(x, y); rot = rot - S.fell.a end
'''),
('''    if Q then
        -- (its tip is in the ground, it stands there by itself: Q = where the hand was that held it)
        local a = (Q.b + HILT_OFF) * D2R
''',
'''    local L = S.lost
    PIECE.sword.free = L and true or false
    if L then put("sword", L.x, L.y, L.b)                           -- (it slipped out of his hand and lies on the ground)
    elseif Q then
        -- (its tip is in the ground, it stands there by itself: Q = where the hand was that held it)
        local a = (Q.b + HILT_OFF) * D2R
'''),
('''-- the tip of the sword in his hand, in the world
''',
'''-- where the guard of the sword in his hand is (picture pixels)
function K.guardAt()
    local a = (P.b + HILT_OFF) * D2R
    return J.hx1 - sin(a) * CONFIG.GRIP, J.hy1 + cos(a) * CONFIG.GRIP, P.b
end
-- the tip of the sword in his hand, in the world
'''),
])
# ---- his clothes fall with him; the air blows them back, and when he hits the ground they go on for a moment
rep('6_cloth.lua', [
('''    if S.hidden then S.freshCloth = true; return end
    B.face = (S.fs < 0) and -1 or 1
''',
'''    if S.hidden then S.freshCloth = true; return end
    if S.fell and S.fell.still then return end                          -- (he lies on the ground: nothing of him moves any more)
    B.face = (S.fs < 0) and -1 or 1
'''),
('''    else B.last = nil end
''',
'''    else B.last = nil end
    if S.fell then B.vx = B.vx + B.face * S.fell.v; pull = pull + B.face * (S.fell.jolt or 0); S.fell.jolt = nil end
'''),
('''                    if torn and C.kind ~= "skirt" then local d = torn((y1 + y2) * 0.5); x1, x2 = x1 + d, x2 + d end
                    sendLink(c, ax + ((x1 + x2) * 0.5 - ax) * squash, (y1 + y2) * 0.5, a - RA[q + 1] * f,
''',
'''                    if torn and C.kind ~= "skirt" then local d = torn((y1 + y2) * 0.5); x1, x2 = x1 + d, x2 + d end
                    local cx, cy = ax + ((x1 + x2) * 0.5 - ax) * squash, (y1 + y2) * 0.5
                    if S.fell and not C.mode then
                        cx, cy = K.fallen((cx - ax) * f / PXM, (cy - S.A.y) / PXM)
                        cx, cy, a = ax + cx * f * PXM, S.A.y + cy * PXM, a - S.fell.a * f
                    end
                    sendLink(c, cx, cy, a - RA[q + 1] * f,
'''),
])
# ---- the fall itself
s = open('/home/user/yoru/src/8_moves.lua', encoding='utf-8').read()
a = s.index('---------------------------------------------------------------------\n-- 29. AT 0 HEALTH'); b = s.index('---------------------------------------------------------------------\n-- 30. WHICH ACTION GOES ON')
new = open('/tmp/claude-0/s/411227670288/scratchpad/yoru/v27/fall.lua', encoding='utf-8').read()
s = s[:a] + new + s[b:]; open('/home/user/yoru/src/8_moves.lua', 'w', encoding='utf-8').write(s)
