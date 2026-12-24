import sys; sys.path.insert(0, '/tmp/claude-0/s/411227670288/scratchpad/yoru/y2')
from ed import rep
Y = '/home/user/yoru/'
# ---- the settings
rep('1_config.lua', [
('''    FIRE_SIZE       = 1.0,              -- how big the flames above his head are
    FIRE_EVERY      = 0.40,             -- a new flame shoots up every so many seconds...
    FIRE_LIFE       = 0.90,             -- ...and lives so long (at most 2.4 times the number above)
    FIRE_SIDES      = 0.90,             -- the threads that run down both sides of his body: how long each lives
    FIRE_LEAN       = 1.7,              -- how much it blows back when he is quick
''',
'''    FIRE_SIZE       = 1.0,              -- how big the flames above his head are
    FIRE_EVERY      = 0.44,             -- a new flame shoots up every so many seconds...
    FIRE_LIFE       = 0.80,             -- ...and lives so long (at most 2.4 times the number above)
    FIRE_MIDDLE     = 1.0,              -- the bright light around his waist, hips and legs: how strong it is...
    FIRE_SIDES      = 0.90,             -- ...and how long each of its shapes lives
    FIRE_LEAN       = 1.7,              -- how much it blows back when he is quick
    -- the thin pale slashes that circle round him in this light, only a few
    SWIRL           = 0.75,             -- how strong they are (0 = none)
    SWIRL_EVERY     = { 0.9, 2.0 },     -- one every so many seconds (from, to)
    SWIRL_LIFE      = 0.95,             -- how long one can be seen
    SWIRL_SIZE      = 1.0,              -- how big
    SWIRL_COLOR     = { 1, 1, 1 },      -- red, green, blue from 0 to 1 (1, 1, 1 = pale white and lavender, as drawn)
'''),
('''        { "footB", "foot", 8255 }, { "shinB", "shin", 8260 }, { "thighB", "thigh", 8270 },
        { "footF", "foot", 8280 }, { "shinF", "shin", 8290 }, { "thighF", "thigh", 8300 },
''',
'''        { "footB", "foot", 8255 }, { "shinB", "shin", 8260 }, { "footF", "foot", 8280 }, { "shinF", "shin", 8290 },      -- (the white robe always hides his thighs: they are not in the save)
'''),
('''      -- (the golden fire: the first moments of a flame, the threads beside his body, four flames)
''', '''      -- (the golden fire: the first moments of a flame, the light around his middle, four flames)
        { "swirlB", "swirlB", 7958, 1 }, { "swirlF", "swirlF", 8920, 1 },                                 -- (the thin slashes around him: what lies behind him, what lies in front of him)
'''),
])
# ---- his body: no thighs
rep('5_body.lua', [
('''    put("thighB", J.hx, J.hy, boneAngle(J.hx, J.hy, J.kx2, J.ky2))
''', ''),
('''    put("thighF", J.hx, J.hy, boneAngle(J.hx, J.hy, J.kx1, J.ky1))
''', ''),
])
rep(Y + 'tools/build_yoru_save.py', [('assert len(pics) == 18, len(pics)', 'assert len(pics) == 16, len(pics)')])
rep(Y + 'tools/draw_effects.py', [("'side1', 'side2', 'trail1'", "'side1', 'side2', 'swirlB', 'swirlF', 'trail1'")])
# ---- the fire
rep('8b_second.lua', [
('''    -- THE GOLDEN FIRE NEVER STANDS STILL. It is made of single flames, and each one lives its own short life: it shoots up behind his head as a plate of soft gold with a few
    -- wisps (fire0); then dark holes open in it and grow, and squeeze the light into thin bright threads (fire1 to fire4: four different ones); at last it grows a little darker and goes
    -- out, and by then the next one already stands inside it. So there are always two or three of them, never the same ones, never of the same size. Threads of the same light
    -- run down both sides of his body to the ground (side1, side2), one always coming while the other one goes. The flames follow his head, also when he kneels, sits or leans;
    -- when he is quick they blow back
''',
'''    -- THE GOLDEN FIRE NEVER STANDS STILL. Above his head it is made of single flames, and each one lives its own short life: it shoots up as a soft closed plate of gold (fire0), then it
    -- opens into one to three slim pointed tongues that stand right on the crown of his head (fire1 to fire4: four different ones, one is forked like an antler), thin threads leave them,
    -- loop out beside his head and come back to his body; at last it grows a little darker and goes out, and the next one is already there.
    -- THE GOLDEN LOOK AROUND HIS MIDDLE: the brightest light burns right beside his waist and hips (side1: low, side2: high), with a thin bright rim that bulges out like a leaf; one
    -- shape is always coming while the other one goes, now one side is stronger, now the other. All of it follows him when he kneels, sits or leans; when he is quick it blows back
'''),
('''    local SI = { { kind = "side1" }, { kind = "side2" } }
''',
'''    local SI = { { kind = "side1" }, { kind = "side2" } }
    local MID = -15                                         -- (his clothes reach further back than forwards: a mirrored side picture is moved by so much, so it still lies right beside him)
    -- THE SLASHES AROUND HIM: a bundle of thin pale lines runs once round him, first in front of him, then behind him, hangs in the air for a moment, sinks and is gone; then there is
    -- a pause. Most of them circle round his waist and hips, some round his feet or his chest
    local Sw = { t0 = nil, nextT = 0, { kind = "swirlF" }, { kind = "swirlB" } }
    local SWM, SWH = 0.5 * PXM / TEXEL, 0.5 * EFFECT.swirlF[1] * 0.5 * PXM       -- (one pixel of these pictures = 0.5 of yours; half their length)
'''),
('''    function K.fireStep(dt)
        local gone = S.hidden or not S.A.x or not J.nx
''',
'''    -- one half of a circle of slashes. it opens from one end (open: 0..1), lies (x, y) in the world, turned by rot
    local function sweep(q, x, y, rot, dir, open, size, flat, al)
        if al < 0.02 then
            if q.c and q.c.vis then sprColor(q.c, 1, 1, 1, 0) end
            return
        end
        if not q.c then q.c = take(q.kind) end
        if not q.c then return end
        local C, a = CONFIG.SWIRL_COLOR, rot * D2R
        local d = -dir * SWH * size * (1 - open)            -- (the end where it began stays where it is)
        K.fine(q.c, x + d * cos(a), y + d * sin(a), rot, dir * SWM * size * max(0.04, open), SWM * size * flat, C[1], C[2], C[3], al)
    end
    local function swirl(t, dt, on, f)
        local q = Sw
        if not q.t0 then
            if t < q.nextT then return end
            if not (on and not S.act and CONFIG.SWIRL > 0) then q.nextT = t + 0.25; return end
            q.t0, q.life = t, CONFIG.SWIRL_LIFE * rand(0.85, 1.15)
            local w = math.random()
            -- how high (pixels of your pictures above his feet), how big, how flat
            if w < 0.55 then q.y, q.size, q.flat = J.hy + rand(-14, 16), rand(0.74, 0.92), rand(0.75, 1.10)
            elseif w < 0.80 then q.y, q.size, q.flat = rand(16, 34), rand(1.00, 1.25), rand(0.65, 0.90)
            else q.y, q.size, q.flat = J.hy + (J.ny - J.hy) * rand(0.50, 0.80), rand(0.62, 0.78), rand(0.85, 1.20) end
            q.size, q.x = q.size * CONFIG.SWIRL_SIZE, J.hx * 0.6 - 5
            q.dir, q.rot = (math.random() < 0.5) and -1 or 1, rand(5, 15) * ((math.random() < 0.5) and -1 or 1)
        end
        local a = t - q.t0
        local g = a / q.life
        if g >= 1 or not on then
            q.t0, q.nextT = nil, t + rand(CONFIG.SWIRL_EVERY[1], CONFIG.SWIRL_EVERY[2])
            off(q[1]); off(q[2])
            return
        end
        local x, y = K.W(q.x, q.y - 9 * g * g)
        local al = CONFIG.SWIRL * (1 - rise(g, 0.30, 1)) * min(1, Fi.now)
        local size, rot = q.size * (0.94 + 0.12 * g), q.rot + q.dir * 5 * g
        sweep(q[1], x, y, rot, q.dir, rise(a, -0.03, 0.13), size, q.flat, al * rise(a, 0, 0.05))
        sweep(q[2], x, y, rot, -q.dir, rise(a, 0.09, 0.26), size, q.flat, al * 0.8 * rise(a, 0.09, 0.15))
    end
    function K.fireStep(dt)
        local gone = S.hidden or not S.A.x or not J.nx
'''),
('''                off(Yo); Yo.q = nil
            end
            return
''',
'''                off(Yo); Yo.q = nil
                off(Sw[1]); off(Sw[2]); Sw.t0 = nil
            end
            return
'''),
('''        -- the threads beside his body. They are as high as he is just now: lower when he kneels or sits
''', '''        -- the light around his middle. It is as high as he is just now: lower when he kneels or sits
'''),
('''        x0, y0 = K.W(J.nx * 0.35, 0)
        for i = 1, 2 do
            q = SI[i]
            if q.t0 then
                local g = (t - q.t0) / q.life
                if g < 1 then
                    burn(q, x0, S.A.y - 6 * PXM, TALL, Fi.tilt * 0.6 - f * lean * 0.45 + 0.8 * sin(t * 3), q.m * q.w * (1 + 0.35 * (1 - tall)) * (0.94 + 0.10 * g), q.h * tall * (0.82 + 0.32 * g) * (0.7 + 0.3 * now1),
                         rise(g, 0.60, 1) * 0.72, rise(g, 0.55, 1) * 0.77, rise(g, 0, 0.32) * (1 - rise(g, 0.62, 1)) * now1 * 0.95)
                end
            end
        end
''',
'''        for i = 1, 2 do
            q = SI[i]
            if q.t0 then
                local g = (t - q.t0) / q.life
                if g < 1 then
                    x0, y0 = K.W(J.nx * 0.35 + ((q.m < 0) and MID or 0), 0)
                    burn(q, x0, S.A.y - 6 * PXM, TALL, Fi.tilt * 0.6 - f * lean * 0.45 + 0.8 * sin(t * 3), f * q.m * q.w * (1 + 0.35 * (1 - tall)) * (0.96 + 0.09 * g), q.h * tall * (0.90 + 0.18 * g) * (0.7 + 0.3 * now1),
                         rise(g, 0.60, 1) * 0.60, rise(g, 0.55, 1) * 0.65, rise(g, 0, 0.34) * (1 - rise(g, 0.60, 1)) * now1 * CONFIG.FIRE_MIDDLE)
                end
            end
        end
        swirl(t, dt, not gone and now1 > 0.6 and not S.rush, f)
'''),
])
print('ok')
