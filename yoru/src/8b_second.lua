
---------------------------------------------------------------------
-- 33. HIS SECOND PHASE. The first time his health is at 0 he sinks to one knee, the sword's tip in the ground. His hand goes to the cloth before his face and
--     tears it off, and below it there is blood. Then golden fire bursts out of the ground, and he gets up again. K.setPhase = everything that is different
---------------------------------------------------------------------
function K.fullHealth() return (S.phase == 2) and CONFIG.HEALTH2 or CONFIG.HEALTH end
do
    local VEIL = nil                                        -- the cloth before his face
    for n = 1, seqLen(CLOTH) do if CLOTH[n].kind == "veil" then VEIL = CLOTH[n] end end
    local Fl = { vx = 0, vy = 0, t0 = 0 }                   -- how it flies when it has been torn off
    local function veilGone()
        VEIL.mode = "gone"
        for k = 1, VEIL.N * VEIL.M do if VEIL.PIC[k] then sprHide(VEIL.PIC[k]) end end
    end
    -- THE BUTTONS ON YOUR SCREEN change with him (CONFIG.BUTTON_FORM). This chip has two outputs for that, wired to "Element shown" of the buttons that
    -- exist in only one of his forms: 1 = you see it, 0 = you don't. (The game hands out new, empty outputs each tick: so they are written in every one)
    local function tell(two)
        outputs.num.form1 = two and 0 or 1
        outputs.num.form2 = two and 1 or 0
    end
    local bad = 0
    function K.showButtons()
        if bad >= 5 and S.frame % 60 ~= 1 then return end   -- (it did not work: from now on it only tries again once a second)
        BUD.n = BUD.n + 2
        local ok, why = pcall(tell, S.phase == 2)
        if ok then bad = 0; return end
        bad = bad + 1
        if bad == 1 then log("[Yoru] the buttons on the screen cannot change: " .. tostring(why)) end
    end
    function K.setPhase(n)
        local F, Q, two = S.F, CONFIG.P2, n == 2
        S.phase, S.bare, S.whites = n, two, 0
        F.swift, F.dmg, F.reach, F.pace = two and Q.SWIFT or 1, two and Q.DAMAGE or 1, two and Q.REACH or 1, two and Q.PACE or 1
        F.dodge = two and Q.DODGE_PAUSE or CONFIG.DODGE_PAUSE
        S.gz.idleT = nil
        K.fire(two and 1 or 0)
        if VEIL then
            if two then if not VEIL.mode then veilGone() end
            else VEIL.mode, VEIL.fresh, S.tint.k = nil, true, -1 end
        end
    end
    -- THE CLOTH ONCE IT IS OFF: first it hangs from his hand, then it flies away, falls slowly like a leaf and is gone. (While he wears it: section 13)
    function K.veilStep(C)
        if C.mode == "gone" then return end
        local dt, X, Y, U, V = S.dt, C.X, C.Y, C.U, C.V
        local age = S.t - Fl.t0
        if C.mode == "hand" then
            local x, y = K.W(J.hx1, J.hy1)
            Fl.t0, C.x, C.y = S.t, x, y
        else
            Fl.vx, Fl.vy = Fl.vx * max(0, 1 - 1.5 * dt), max(Fl.vy - 6.5 * dt, -1.1)
            C.x, C.y = C.x + (Fl.vx + 0.9 * sin(age * 6.5)) * dt, max(C.y + Fl.vy * dt, S.A.y + 0.03)
        end
        X[1], Y[1] = C.x, C.y
        for q = 2, C.W do
            -- (every other point is pulled along by the one before it, and the air holds it back)
            local x, y = X[q], Y[q]
            local keep = max(0, 1 - 4 * dt)
            local x1 = x + (U[q] * keep + 1.4 * sin(age * 19 - q * 1.3) * dt * 9) * dt
            local y1 = max(y + (V[q] * keep - 7 * dt) * dt, S.A.y + 0.02)
            local dx, dy = x1 - X[q - 1], y1 - Y[q - 1]
            local d, L = sqrt(dx * dx + dy * dy), C.LEN[q]
            if d > L then x1, y1 = X[q - 1] + dx / d * L, Y[q - 1] + dy / d * L end
            U[q], V[q] = clamp((x1 - x) / dt, -9, 9), clamp((y1 - y) / dt, -9, 9)
            X[q], Y[q] = x1, y1
        end
        if C.mode == "fly" and age > 1.0 then
            local al = 1 - (age - 1.0) / 0.7
            if al <= 0.02 then veilGone()
            else for k = 1, C.N * C.M do if C.PIC[k] then sprColor(C.PIC[k], 1, 1, 1, al) end end end
        end
    end
    -- his near hand goes to the point (x, y) of his body; k = how far it is there
    local function handTo(x, y, k)
        local b, r = boneAngle(J.sx, J.sy, x, y), sqrt((x - J.sx) ^ 2 + (y - J.sy) ^ 2)
        if b < -90 then b = b + 360 end
        T.a1, T.r1 = lerp(T.a1, b, k), lerp(T.r1, r, k)
    end
    function K.startWake()
        if S.down or S.phase == 2 or (S.act and S.act.kind == "wake") then return end
        if S.act then K.endAct() end
        K.letAllGo(); K.drawOff()
        S.act = { kind = "wake", t0 = S.t, still = true, faces = true }
        S.next, S.wantVx = nil, 0
        S.safeT = S.t + 60                                  -- (nobody can hurt him now)
        if not S.sword then K.swordOut(true); playCues(CONFIG.CUE_DRAWN) end
        K.flash(0.6); K.shake(0.14, 0.30); K.hitStop(0.14)
        playCues(CONFIG.CUE_WAKE)
        K.glitch(1.4)
        K.night(0.8, 6)
        S.n.wakes = (S.n.wakes or 0) + 1
        log("[Yoru] his health is at 0: his second phase begins")
    end
    function K.wakeStep(A)
        if S.air and not A.knelt then A.t0 = S.t; return end                -- (he comes down first)
        local W, f = CONFIG.WAKE, S.face
        local t1 = W[1]
        local t2 = t1 + W[2]
        local t3 = t2 + W[3]
        local t4 = t3 + W[4]
        local q = S.t - A.t0
        -- HIS BODY: down on one knee, breathing hard, his head low; later he lifts it, and at last he gets up
        local k = easeIO(q / (t1 * 0.85))
        local rise = (q > t4) and easeIO((q - t4) / (W[5] * 0.55)) or 0
        local br = sin(S.t * 5.4) * k * (1 - rise)
        T.quick = (rise > 0) and 1.6 or 1.3
        K.stance(lerp(30, 40, rise), lerp(-34, -40, k) - 6 * rise, lerp(lerp(10, 47, k), 13, rise) + 1.2 * br, lerp(lerp(8, 17, k), 4, rise) + 1.6 * br, 1)
        T.f2p = -52 * k * (1 - rise)
        T.head = lerp(26 * k, (q < t3) and 15 or -7, easeIO((q - t2) / 0.5) * (1 - rise))
        T.a1, T.r1, T.b, T.gk = lerp(20, 58, k), lerp(66, 58, k), lerp(50, 16, k), 1
        T.a2, T.r2 = lerp(8, 30, k), 60
        if q > t1 and not A.knelt then
            -- the sword stands in the ground: from now on by itself
            A.knelt = true
            S.stuck = { x = J.hx1, y = J.hy1, b = P.b }
            playCues(CONFIG.CUE_LAND); K.sparkAt(S.A.x + f * 0.9, S.A.y + 0.05, 0.7); K.dustAt(S.A.x + f * 0.6, S.A.y, 1, 0.8)
        end
        -- it is very quiet: only his heart; blood drips from his face, he flickers
        if A.knelt and q < t4 then
            if q > (A.beatT or 0) then
                A.beatT = q + lerp(0.62, 0.34, clamp(q / t4, 0, 1))
                playCues(CONFIG.CUE_BEAT); K.shake(0.02, 0.12)
                local x, y = K.W(J.nx + 9, J.ny + 2)
                K.bleed(x, y, 1, f, -0.6, 0.05)
            end
            if q > (A.flickT or 0) then A.flickT = q + rand(0.10, 0.26); K.glitch(rand(0.6, 1.3)) end
        end
        local Q = S.stuck
        if Q and q < t3 then
            -- HIS HAND goes up to the cloth and closes round it
            local z = easeIO((q - t2) / (W[3] * 0.62))
            local h = J.headA * D2R
            handTo(Q.x, Q.y, 1)
            handTo(J.nx + 12 * cos(h) + 5 * sin(h), J.ny - 12 * sin(h) + 5 * cos(h) + ((z > 0.98) and 0.7 * sin(S.t * 60) or 0), z)
            T.gk, T.b = 1 - z, Q.b
        elseif q >= t3 and Q then
            local z = q - t3
            if not A.torn then
                -- IT TEARS
                A.torn = true
                S.bare = true
                if VEIL then VEIL.mode = "hand" end
                playCues(CONFIG.CUE_RIP)
                K.glitch(1.5); K.shake(0.07, 0.16); K.kick(f * 0.14, 0.04)
                local x, y = K.W(J.nx + 8, J.ny + 8)
                K.gore(x, y, 0.9, (f > 0) and 12 or 168); K.bleed(x, y, 2, f, 0.8, 0.07)
            end
            if VEIL and VEIL.mode == "hand" and z > 0.13 then VEIL.mode, Fl.vx, Fl.vy, Fl.t0 = "fly", f * 3.6, 2.5, S.t end
            -- (his arm shoots out with it, then his hand goes back to the sword)
            if z < 0.34 then
                T.quick, T.gk = 3.2, 0
                T.a1, T.r1 = lerp(118, 88, easeIO(z / 0.12)), 69
            else
                handTo(Q.x, Q.y, 1)
                T.gk, T.b = easeIO((z - 0.34) / 0.2), Q.b
            end
        end
        if q < t4 then return end
        if not A.burst then
            -- FIRE BURSTS OUT OF THE GROUND
            A.burst = true
            S.stuck = nil
            P.b, P.gk = Q and Q.b or 16, 1
            K.setPhase(2); K.fire(1, 1.0)
            S.hp = CONFIG.HEALTH2
            local x, y = S.A.x, S.A.y
            local GOLD = { 1, 0.86, 0.50 }
            K.flash(1, true); K.night(0.55, W[5] + 0.2)
            K.ring(x, y + 0.14, 9, 0.07, 0, 1, 0.16, 0.45, false, 0, 0.16); K.ring(x, y + 0.9, 4.6, 0.26, f * -5, f, 0.10, 0.25, true)
            K.smoke(x + 1.0, y + 0.5, 4.2, 1.1, 5, GOLD, 0.8); K.smoke(x - 1.0, y + 0.5, 4.2, 1.1, -5, GOLD, 0.8)
            K.shardsAt(x, y + 1.0, 5.5, 0.8)
            K.copyAt("c_cutA", x, y, f, 0.5, 0.8, 0, -f * 6, 0); K.copyAt("c_cutB", x, y, f, 0.5, 0.8, 0, f * 6, 0)
            K.shine(nil, nil, f, 10, 178, 0.10, 0.24, 1.5, 1, 0.03)
            K.glitch(1.8); K.shake(0.22, 0.55); K.kick(0, 0.30)
            playCues(CONFIG.CUE_FIRE)
            -- whoever is near is thrown back
            local G = CONFIG.WAKE_PUSH
            for _, R in pairs(S.life.roots) do
                if R.x and not (R.gone or R.piece) and abs(R.x - x) < G[1] and abs(R.y - y - 1) < 3 then
                    local d = 1 - 0.5 * abs(R.x - x) / G[1]
                    pushBody(R, ((R.x >= x) and 1 or -1) * G[2] * d, G[3] * d)
                end
            end
            log(string.format("[Yoru] second phase: health %d. RAMPAGE, AIR CUTS and WHITE CUT are on your screen now", CONFIG.HEALTH2))
        end
        -- he gets up: the sword comes out of the ground and up in one wide swing, then he lets it hang
        local z = q - t4
        if z < 0.42 then
            local e = 1 - (1 - clamp((z - 0.02) / 0.16, 0, 1)) ^ 2.2
            T.a1, T.r1, T.b, T.gk = lerp(58, 122, e), 69, lerp(16, 172, e), 1
            T.a2, T.r2 = lerp(30, -48, e), 62
            T.quick = 2.6
        else K.flick(A, (z - 0.42) / 0.30) end
        if z >= W[5] then
            S.safeT = S.t + 0.5
            K.night(0)
            K.endAct()
        end
    end
end

---------------------------------------------------------------------
-- 34. THE GOLDEN FIRE that burns behind him, the red light his eye leaves behind, the blood on his clothes
---------------------------------------------------------------------
-- a picture that is always sent as exactly as possible (light that moved in little steps would look like paper)
do
    function K.fine(c, x, y, a, sx, sy, r, g, b, al)
        if not (fin(x) and fin(y) and fin(a) and fin(sx) and fin(sy)) then return end
        if c.px == nil or abs(x - c.px) > 0.004 or abs(y - c.py) > 0.004 then c.px, c.py = x, y; sendPos(c.e, x, y) end
        if c.pa == nil or abs(a - c.pa) > 0.4 then c.pa = a; sendAng(c.e, a) end
        if c.sx == nil or abs(sx - c.sx) > abs(c.sx) * 0.008 or abs(sy - c.sy) > abs(c.sy) * 0.006 then c.sx, c.sy = sx, sy; setScale(c.e, sx, sy) end
        sprColor(c, r, g, b, al)
        if c.vis ~= true then sprShow(c) end
    end
end
do
    -- THE GOLDEN FIRE IS ONE FIRE. There are no flames that jump up, fade and are changed for others: tongues tear off, rise, get thinner and go out, new ones follow, without a break.
    -- tools/draw_fire.py drew six moments of it, each a little later than the one before. Here every picture RISES WITH THE FIRE (and gets narrower on its way, just like the flames in it)
    -- while it melts into the next one, so the change can't be seen. Three of them always melt together, and their shares always add up to the same: with two, the soft glow would throb.
    -- After the sixth comes the first one again, mirrored: that makes twelve steps, and then it starts again.
    -- It belongs to all of him: bright at his middle, long tongues on both sides and over his head, empty space between them. It gets lower when he kneels or sits, follows him when he bends,
    -- blows back when he is quick, breathes a little, burns quicker when he strikes, and shoots up for a moment when K.fire gives it a flare
    local STEPS, LONG, NARROW = 6, 1.7, 0.25                -- (the same numbers as in tools/draw_fire.py: how many pictures, how far it rises in the whole loop, how fast its lines come together)
    local PIX, LOW = 0.0054, -0.10                          -- (one pixel of these pictures in metres, their lower edge against his feet)
    local RISE = LONG / (2 * STEPS)                         -- from one picture to the next it rises so far
    local M, MID = PIX / TEXEL, LOW + EFFECT.flow1[2] * PIX * 0.5
    local FLOW = {}
    for i = 1, STEPS do FLOW[i] = { kind = "flow" .. i } end
    local Fi = { to = 0, now = 0, flare = 0, t = 0, at = 0, off = 0, tilt = 0, bend = 0, tall = 1, on = false, litT = -1 }
    -- how strong it burns from now on (v: 0 = it goes out); flare: for a moment it shoots up
    function K.fire(v, flare)
        Fi.to = v * CONFIG.FIRE
        if flare then Fi.flare = flare * CONFIG.FIRE end
    end
    local function rise(v, a, b) v = clamp((v - a) / (b - a), 0, 1); return v * v * (3 - 2 * v) end
    local function off(q) if q.c then give(q.c); q.c = nil end end
    -- picture number m (0..11; from 6 on they are mirrored), e = how many steps it is past its own moment (-1.5..1.5)
    local function layer(m, e, x, y, wide, high, rot, al)
        local q = FLOW[m % STEPS + 1]
        local w = (abs(e) < 1.5) and cos(e * 1.0472) or 0   -- (squared, the shares of three neighbours add up to 1.5 at every moment)
        al = al * w * w
        if al < 0.012 then off(q); return end
        if not q.c then q.c = take(q.kind) end
        if not q.c then return end
        if q.c.al and abs(al - q.c.al) > 0.01 then q.c.al = -1 end      -- (small changes are normally not sent; here they are, or the shares would not add up and the glow would throb)
        local C, a = CONFIG.FIRE_COLOR, rot * D2R
        local up = (MID + e * RISE) * high - Fi.hip         -- (it turns round his hips, not round his feet)
        K.fine(q.c, x - up * sin(a), y + Fi.hip + up * cos(a), rot, ((m >= STEPS) and -M or M) * wide * math.exp(-NARROW * e * RISE), M * high, C[1], C[2], C[3], al)
    end
    -- THE REAL LIGHT: one of the game's own lamps, hidden in him. It shines while the aura burns (not in the white cut: there the world is only black and white), trembles a little, and is
    -- looked after every 2 s in case somebody switched it. While it is off it also waits far above him, so it can't shine there even if the game should not take the switch
    local function lamp(on, t, x, y)
        local id = devId(CONFIG.LAMP_INPUT)
        if not id then return end
        on = on and CONFIG.GLOW_LIGHT > 0
        if Fi.lit ~= on or S.t >= Fi.litT then
            Fi.lit, Fi.litT = on, S.t + 2
            mact(id, on)
            if not on then sendPos(ent(id), S.A.x or 0, (S.A.y or 0) + CONFIG.PARK_Y) end
        end
        if on then
            local j = CONFIG.GLOW_SHAKE
            sendPos(ent(id), x + j * sin(t * 13.7), y + j * sin(t * 19.1 + 1))
        end
    end
    function K.fireStep(dt)
        local gone = S.hidden or not S.A.x or not J.nx
        local want = gone and 0 or Fi.to * clamp(S.body or 1, 0, 1)
        Fi.now = Fi.now + clamp(want - Fi.now, -(gone and 9 or 3.2) * dt, 3.8 * dt)
        Fi.flare = max(0, Fi.flare - 1.3 * dt)
        S.goldNow = Fi.now
        if Fi.now < 0.02 then
            if Fi.on then
                Fi.on = false
                for i = 1, STEPS do off(FLOW[i]) end
            end
            lamp(false)
            return
        end
        if not J.nx then return end
        local t, now1 = Fi.t + dt, min(1, Fi.now)
        Fi.t = t
        local f = (S.fs < 0) and -1 or 1
        local v = S.rush and S.rush.dir * 14 or S.vx or 0
        -- where it stands: between his hips and his head, a little behind him (his clothes reach further back than forwards), and when he is quick it trails a finger behind him.
        -- how it leans: back from the wind, and with him when he bends. how high it is: as high as he is just now
        local offX = f * ((J.hx * 0.35 + J.nx * 0.65) * PXM - 0.045) - clamp(v * 0.006, -0.04, 0.04)
        local tilt, bend = clamp(v * CONFIG.FIRE_LEAN, -12, 12), clamp(-f * (P.lean or 0) * 0.40, -14, 14)
        local run = S.oneFrame == "run" and clamp(abs(v) / 8, 0, 1) or 0                             -- (in his run it streams back along him)
        tilt, bend, offX = lerp(tilt, ((v < 0) and -1 or 1) * CONFIG.FIRE_RUN, run), bend * (1 - run), offX - f * CONFIG.FIRE_BACK * run
        local tall = 0.22 + 0.78 * clamp((J.ny + 28) / 206, 0.40, 1.05)
        if not Fi.on then
            Fi.on, Fi.at = true, math.random() * 2 * STEPS
            Fi.off, Fi.tilt, Fi.bend, Fi.tall = offX, tilt, bend, tall
        end
        local k = perTick(0.16, dt)
        Fi.off, Fi.tilt, Fi.bend, Fi.tall = Fi.off + (offX - Fi.off) * k, Fi.tilt + (tilt - Fi.tilt) * k, Fi.bend + (bend - Fi.bend) * k, Fi.tall + (tall - Fi.tall) * k
        -- how far it has burnt upwards
        Fi.at = (Fi.at + CONFIG.FIRE_SPEED * (1 + 0.14 * min(7, abs(v)) + 1.4 * Fi.flare + 0.6 * max(0, Fi.now - 1) + 0.15 * sin(t * 0.9)) * dt / RISE) % (2 * STEPS)
        -- how big: it breathes, it shoots up in a flare, and when it lights up it grows out of the ground
        local more = max(0, Fi.now - 1)
        local wide = CONFIG.FIRE_SIZE * (1 + 0.025 * sin(t * 1.7) + 0.012 * sin(t * 4.1) + 0.10 * Fi.flare + 0.16 * more) * (0.80 + 0.20 * now1)
        local high = (1 + (CONFIG.FIRE_SIZE - 1) * 0.8) * Fi.tall * (1 + 0.018 * sin(t * 1.3 + 2) + 0.010 * sin(t * 3.7) + 0.24 * Fi.flare + 0.20 * more) * (0.55 + 0.45 * now1)
        Fi.hip = J.hy * PXM
        local x, y, rot = S.A.x + Fi.off, S.A.y, Fi.tilt + Fi.bend + 1.5 * sin(t * 1.3) + 0.7 * sin(t * 2.9 + 1)
        local n = floor(Fi.at)
        local e = Fi.at - n
        local first = (e < 0.5) and -1 or 0
        for i = 1, STEPS do
            if FLOW[i].c and (i - 1 - n - first) % STEPS > 2 then off(FLOW[i]) end
        end
        for d = first, first + 2 do layer((n + d) % (2 * STEPS), e - d, x, y, wide, high, rot, now1) end
        lamp(now1 > 0.35 and not (S.act and S.act.kind == "white"), t, x, y + Fi.hip)
    end
end
do
    -- THE BLUE AURA: a flat whirl of thin, pale blue ribbons that runs round his feet like water. tools/draw_whirl.py drew two different whirls, each in two halves: what runs past in front of him
    -- (whirlF) and what runs past behind him (whirlB). In front they run the way he looks, behind him back again.
    -- Every half comes out of nothing, its front end runs ahead, its rear end follows, it gets wider and flatter and dissolves, then it begins again. While the one whirl dissolves the other
    -- one is at its best and their shares always add up to 1, so it never stops and never blinks.
    -- In the second form it is there all the time, a little weaker while he walks. In both forms it bursts out when he readies a strike (K.blue). When he is suddenly somewhere else, it stays
    -- behind for a moment and runs out where he was
    local PIX, MID = 0.0094, 0.27                           -- (one pixel of these pictures in metres, their middle above his feet: the same numbers as in tools/draw_whirl.py)
    local HALF = EFFECT.whirlF1[1] * PIX * 0.5
    local Wh = { now = 0, open = 0, till = -9, big = 1, most = 1,
        { kind = "whirlF1", at = 0.40, way = 1 }, { kind = "whirlB1", at = 0.15, way = -1 }, { kind = "whirlF2", at = 0.90, way = 1 }, { kind = "whirlB2", at = 0.65, way = -1 } }
    local function off(p) if p.c then give(p.c); p.c = nil end end
    -- life: so long it stays at its strongest (seconds); size: how big
    function K.blue(life, size)
        if CONFIG.BLUE <= 0 or S.hidden or not J.nx then return end
        Wh.till, Wh.most = S.t + life * CONFIG.BLUE_LIFE, size or 1
    end
    function K.whirlStep(dt)
        local q = Wh
        local x, y, v = S.A.x, S.A.y, abs(S.vx or 0)
        local burst, want = S.t < q.till, 0
        if q.x and x and (S.rush or abs(x - q.x) > 0.9 or abs(y - q.y) > 0.9) then q.free = true end
        if q.free and q.now < 0.03 then q.free = false; q.x = nil end
        if x and J.nx and CONFIG.BLUE > 0 and not (S.hidden or S.rush or S.down or q.free or (S.act and S.act.kind == "white")) then
            q.x, q.y = x, y
            want = burst and 1 or min(1, S.goldNow or 0) * lerp(CONFIG.BLUE_STAND, CONFIG.BLUE_WALK, clamp(v / 1.5, 0, 1))
            want = want * clamp(S.body or 1, 0, 1) * (S.air and 0.35 or 1)              -- (it lies on the ground: when he jumps it nearly goes)
        end
        q.now = q.now + clamp(want - q.now, -(q.free and 6 or 2.2) * dt, (burst and 10 or 1.6) * dt)
        if q.now < 0.015 or not q.x then
            if q.on then q.on = false; for i = 1, 4 do off(q[i]) end end
            q.open = 0
            return
        end
        q.on = true
        -- it spreads out from his feet, quicker when he strikes; then it is a little bigger, and it runs quicker
        q.open = min(1, q.open + (burst and 5.5 or 1.6) * dt)
        q.big = q.big + ((burst and q.most * 1.08 or 1) - q.big) * perTick(0.10, dt)
        local size = CONFIG.BLUE_SIZE * q.big * (1 - 0.62 * (1 - q.open) ^ 2.4)
        local run, C = dt * CONFIG.BLUE_SPEED * (burst and 1.8 or 1 + 0.10 * min(5, v)) / 1.35, CONFIG.BLUE_COLOR
        for i = 1, 4 do
            local p = q[i]
            p.at = p.at + run
            if p.at >= 1 or not p.dir then p.at, p.dir = p.at % 1, (S.fs < 0) and -1 or 1 end      -- (it begins again: which way does he look now)
            local g = p.at
            local s = sin(g * pi)
            local al = min(1, CONFIG.BLUE * q.now) * s * s
            if al < 0.012 then off(p)
            else
                if not p.c then p.c = take(p.kind) end
                if p.c then
                    if p.c.al and abs(al - p.c.al) > 0.01 then p.c.al = -1 end          -- (send every step, or the shares would not add up)
                    -- its rear end waits and then follows, its front end runs ahead and slows down (-1 .. 1 = from the one end of the whirl to the other)
                    local rear, front = -1 + 0.50 * g ^ 2.2, 1.14 - 0.74 * (1 - g) ^ 2.2
                    local tall = (1.10 - 0.20 * g) * (0.75 + 0.25 * size)
                    K.fine(p.c, q.x + p.dir * p.way * (front + rear) * 0.5 * HALF * size, q.y + MID * tall, 0, p.dir * (front - rear) * 0.5 * size * PIX / TEXEL, tall * PIX / TEXEL, C[1], C[2], C[3], al)
                end
            end
        end
    end
end
do
    -- THE RED LIGHT: his eye itself stays as you drew it; it only leaves a very fine red line behind, from the eye to where it was TRAIL seconds ago, and the free end of
    -- the line swings a little. The quicker he is, the longer it gets; when he stands still there is none
    local N = 32
    local X, Y, WHEN = {}, {}, {}
    local E = { x = SHAPE.headB.eye[1] - SHAPE.headB.at[1], y = SHAPE.headB.at[2] - SHAPE.headB.eye[2], at = 0, n = 0, c = false, most = CONFIG.TRAIL_ALPHA }
    for i = 1, N do X[i], Y[i], WHEN[i] = 0, 0, -99 end
    function K.trailStep()
        -- (in his first form it is there while he runs, and runs out when he stops)
        if S.oneFrame == "run" then E.ran = S.t end
        local first = CONFIG.TRAIL_FIRST > 0 and S.t - (E.ran or -9) < CONFIG.TRAIL
        if not (S.bare or first) or S.hidden or S.down or not J.nx then
            if E.n > 0 then E.n = 0; if E.c then give(E.c); E.c = false end end
            return
        end
        E.run = clamp((E.run or 0) + (S.oneFrame == "run" and 3 or -3) * S.dt, 0, 1)
        E.most = E.most + clamp((S.bare and CONFIG.TRAIL_ALPHA or CONFIG.TRAIL_FIRST) - E.most, -4 * S.dt, 4 * S.dt)
        local h = J.headA * D2R
        local x = S.A.x + S.fs * (J.nx + E.x * cos(h) + E.y * sin(h)) * PXM
        local y = S.A.y + (J.ny - E.x * sin(h) + E.y * cos(h)) * PXM
        if S.oneFrame and S.eyeT == S.t then x, y = S.eyeX, S.eyeY end       -- (he is one of his still frames: his eye is where it is in that picture)
        E.at, E.n = E.at % N + 1, min(N, E.n + 1)
        X[E.at], Y[E.at], WHEN[E.at] = x, y, S.t
        local MOST = lerp(CONFIG.TRAIL_LONG, CONFIG.TRAIL_RUN, E.run)
        local len, px, py, i = 0, x, y, E.at
        for _ = 2, E.n do
            i = (i - 2) % N + 1
            local age = S.t - WHEN[i]
            if age > CONFIG.TRAIL then break end
            local dx, dy = X[i] - px, Y[i] - py
            local d = sqrt(dx * dx + dy * dy)
            if d > 2.5 then break end                       -- (he was put somewhere else)
            local cut = len + d > MOST
            if cut then local z = (MOST - len) / d; dx, dy, d = dx * z, dy * z, d * z end
            len, px, py = len + d, px + dx, py + dy
            if cut then break end
        end
        local dx, dy = px - x, py - y
        local d = sqrt(dx * dx + dy * dy)
        local al = clamp((min(len, d * 1.25) - 0.08) / 0.30, 0, 1) * E.most            -- (none when his head only shakes on the spot)
        if al < 0.04 or d < 0.03 then if E.c then give(E.c); E.c = false end; return end
        if not E.c then E.c = take("trail") or false end
        if not E.c then return end
        local a = atan2(dy, dx) + CONFIG.TRAIL_SWING * min(1, d) / d * sin(S.t * 5.3)
        K.fine(E.c, x + 0.5 * d * cos(a), y + 0.5 * d * sin(a), deg(a), d / (496 * TEXEL), CONFIG.TRAIL_THICK * PXM / (3.8 * TEXEL), 1, 1, 1, al)
    end

end
do
    -- THE BLOOD ON HIM: see-through splashes, each on one piece of him, and it goes wherever that piece goes. They come one after the other as he loses health
    local ON = { false, false, false, false }
    local ST = {}
    for i = 1, 4 do ST[i] = { kind = "stain" .. i, al = 0, c = nil } end
    local function pieceOf(i)
        if i == 1 then return PIECE.body.c elseif i == 2 then return PIECE.uarmF.c end
        if not ON[i] then
            for n = 1, seqLen(CLOTH) do if CLOTH[n].kind == ((i == 3) and "robe" or "skirt") then ON[i] = CLOTH[n] end end
        end
        return ON[i].PIC[(i == 3) and 19 or 18]
    end
    -- on a still frame of him (19b) they lie where they belong in that picture (EFFECT.run.stain, EFFECT.hurt.stain), and right in front of it. Q = that place, as if it was a piece of him
    local Q = { vis = true }
    local function onFrame(i, p)
        local Z = K.frame
        Q.px, Q.py = K.onFrame(p[1], p[2])
        Q.pa, Q.sx, Q.sy = (p[3] + Z.tilt) * Z.f, SC * Z.f * Z.fs * Z.wide * p[4], SC * Z.high * p[5]
        return Q
    end
    local function lift(c, o)
        if (c.up or false) ~= o then c.up = o; call(c.e, "setSortingLayer", "Default", o or c.ord) end
    end
    function K.stainStep()
        local two = S.phase == 2 or (S.act ~= nil and S.act.kind == "wake")
        local lost = S.backT and 0 or two and 1 or 1 - S.hp / CONFIG.HEALTH
        local body = clamp(S.body or 1, 0, 1)
        -- (his face bleeds on: now and then a drop falls from his chin)
        if S.phase == 2 and S.t > (ST.dropT or 0) then
            ST.dropT = S.t + rand(CONFIG.DRIP[1], CONFIG.DRIP[2])
            if not (S.hidden or S.act or S.down) then local x, y = K.W(J.nx + 8, J.ny + 1); K.bleed(x, y, 1, S.face, -0.8, 0.045) end
        end
        for i = 1, 4 do
            local on = S.oneFrame and EFFECT[S.oneFrame].stain or nil
            local q, H = ST[i], on and onFrame(i, on[i]) or pieceOf(i)
            q.al = q.al + clamp(clamp((lost - CONFIG.STAINS[i]) / 0.10, 0, 1) - q.al, -4 * S.dt, 4 * S.dt)
            local c = q.c
            if q.al < 0.03 or S.hidden or not (H and H.vis and H.px and H.sx) then if c then lift(c, false); give(c); q.c = nil end
            else
                if not c then c = take(q.kind); q.c = c end
                if c then
                    lift(c, on and i ~= 2 and K.frame.c.ord + ((i == 1) and 1 or i - 1) or false)      -- (the one on his arm is in front of everything anyway)
                    if c.px ~= H.px or c.py ~= H.py then c.px, c.py = H.px, H.py; sendPos(c.e, c.px, c.py) end
                    if c.pa ~= H.pa then c.pa = H.pa; sendAng(c.e, c.pa) end
                    if c.sx ~= H.sx or c.sy ~= H.sy then c.sx, c.sy = H.sx, H.sy; setScale(c.e, c.sx, c.sy) end
                    sprColor(c, 1, 1, 1, q.al * CONFIG.STAIN_ALPHA * body)
                    if c.vis ~= true then sprShow(c) end
                end
            end
        end
    end
end
