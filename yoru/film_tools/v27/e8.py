import sys; sys.path.insert(0, '/tmp/claude-0/s/411227670288/scratchpad/yoru/y2')
from ed import rep
rep('1_config.lua', [
('''        { "wcut", "wcut", 9120, 1 }, { "ball2", "ball2", 9125, 1 },
''', '''        { "gored", "gored", 9105, 1 },                                  -- (the blood all over him as he lies on the ground, and the pool under him)
        { "wcut", "wcut", 9120, 1 }, { "ball2", "ball2", 9125, 1 },
'''),
('''    DIE_BLOOD       = 1.0,              -- how much blood bursts out of him (0 = none, 2 = twice as big)
''', '''    DIE_BLOOD       = 1.0,              -- how much blood bursts out of him (0 = none, 2 = twice as big)
    DIE_SOAK        = 1.7,              -- so long it takes until there is blood all over him and a pool under him (seconds; 0 = without it)
'''),
])
rep('8_moves.lua', [
('''    -- a point of his body, wherever it is now
''',
'''    -- THE BLOOD ALL OVER HIM (tools/draw_fallen.py drew it on him just as he lies there) and the pool under him: one picture, in front of him and of the edge of the ground
    local soak
    local function soaked(al)
        if al < 0.02 or CONFIG.DIE_SOAK <= 0 then
            if soak then ecall(soak.e, "setSortingLayer", "Default", soak.ord); give(soak); soak = nil end
            return
        end
        if not soak then
            soak = take("gored")
            if not soak then return end
            BUD.n = BUD.n + 1
            ecall(soak.e, "setSortingLayer", "FrontGroundItem", soak.ord)
        end
        local E, f = EFFECT.gored, S.face
        local m = E.px * PXM
        K.fine(soak, S.A.x + f * (E[1] / 2 - E.at[1]) * m, S.A.y + (E.at[2] - E[2] / 2) * m, 0, f * m / TEXEL, m / TEXEL, 1, 1, 1, al)
    end
    -- a point of his body, wherever it is now
'''),
('''            if k < 0.35 then S.body = clamp(1 - k / 0.35, 0.05, 1); T.quick = 0; return end        -- what lies there breaks up...
''',
'''            soaked(1 - k / 0.35)
            if k < 0.35 then S.body = clamp(1 - k / 0.35, 0.05, 1); T.quick = 0; return end        -- what lies there breaks up...
'''),
('''        if not w and z > 1.2 and Q.tw < 0.02 then D.still = true end''',
'''        if z > 0.08 then local k = clamp((z - 0.08) / max(0.01, CONFIG.DIE_SOAK), 0, 1); soaked(k * (2 - k)) end
        if not w and z > 1.2 and Q.tw < 0.02 then D.still = true end'''),
])
rep('/home/user/yoru/tools/draw_effects.py', [
('''for k in COPIES: out.append(''',
'''# the blood all over him as he lies on the ground (at = the point on the floor where he stood; px: as above): draw_fallen.py
q = os.path.join(TEX, 'gored.json')
if not os.path.exists(q): os.system('"%s" -I "%s" "%s"' % (sys.executable, os.path.join(os.path.dirname(os.path.abspath(__file__)), 'draw_fallen.py'), TEX))
F = json.load(open(q)); out.append('    gored = { %d, %d, at = { %g, %g }, px = %g },' % ((F['w'], F['h']) + tuple(F['at']) + (F['px'],)))
for k in COPIES: out.append('''),
])
rep('/home/user/yoru/tools/build_yoru_save.py', [
('''assert len(pics) * TPS <= 7690, ("more than the real game takes", len(pics), TPS)      # (125 x 61 = 7625 ran on the user's phone, 183 x 60 = 10980 was too much; 126 x 61 is one picture more: the white outline)''',
'''assert len(pics) * TPS <= 7750, ("more than the real game takes", len(pics), TPS)      # (126 x 61 = 7686 ran on the user's phone, 183 x 60 = 10980 was too much; 127 x 61 is one picture more: the blood all over him, only seen at his end)'''),
])
p = '/home/user/yoru/tools/draw_fallen.py'; s = open(p).read()
for a, b in [('''def outline(skip=()):
    m = np.zeros((H, W), bool); yy, xx = np.mgrid[0:H, 0:W]; px, py = (X0 + xx + .5) * PXM, (TOP - yy - .5) * PXM
    for n, x, y, a, sx, sy in json.load(open(os.path.join(HERE, 'fallen_pose.json'))):
''', '''def outline(L, skip=()):
    m = np.zeros((H, W), bool); yy, xx = np.mgrid[0:H, 0:W]; px, py = (X0 + xx + .5) * PXM, (TOP - yy - .5) * PXM
    for n, x, y, a, sx, sy in L:
'''),
 ("HIM = outline(('sword', 'scabbard')); GROUND = TOP ", '''HIM = np.logical_and.reduce([outline(L, ('sword', 'scabbard')) for L in json.load(open(os.path.join(HERE, 'fallen_pose.json')))])     # (several falls: only where he is in all of them)
GROUND = TOP '''),
 ("top = 11.5 * np.exp(-((X - 170) / 27) ** 2)", "top = 8.4 * np.exp(-((X - 170) / 27) ** 2)"),
 ("wet = np.where(HIM & (Y > 0), wet, 0) ", "wet = np.where(np.hypot(X - EYE[0], (Y - EYE[1]) * 1.25) < 3.6, 0, wet)      # (his red eye stays free)\nwet = np.where(HIM & (Y > 0), wet, 0) "),
 ("PXM, TEXEL = .0084, 1 / 51.1 ", "EYE = (167.5, 7.0)                                           # where his eye is, in his pixels\nPXM, TEXEL = .0084, 1 / 51.1 ")]:
    assert s.count(a) == 1, (s.count(a), a[:70]); s = s.replace(a, b)
open(p, 'w').write(s)
