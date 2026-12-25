--[[
  YORU for Melon Sandbox: a very quick samurai with an afterimage power

  One hidden block carries him along the floor; he is drawn from your pictures on a skeleton around it, so nothing of him
  is a ragdoll and nothing can come apart.

  CLOTH WITH PHYSICS: the blue robe, the white cloth on his waist, both sleeves, the cloth in front of his face and the cord
  with the gold end hang from him as real cloth: they fall, swing, stream behind him when he is quick, and his legs and arms
  push them.

  YOUR PANEL (comes with the save):
    joystick  he walks calmly with straight legs (KNEE), one hand on the scabbard, the other arm almost still (ARM_SWING), a pale shadow
              of himself behind him, and stops when you let go
    RUN       on / off: with it the joystick makes him shoot along: one still frame of him, bent far forward with a hand on the handle and one
              knee in front, that stretches forwards and backwards with every push (RUN_FRAME, RUN_STRETCH), the red line of his eye behind him
    SLASH     three big cuts with one hand, the first one straight out of the scabbard. Each cut is repeated a moment later by
              an afterimage that stands where he made it. If a living is a few metres away he is in front of it at once.
              For the last cut he turns once round himself, and it hits both sides. The cuts are thin light with torn dark ink
              behind it, and no two of them look the same (SLASH_LOOK).
    DASH      dash cut: he crosses several metres in an instant, leaves a row of fading copies behind and cuts everyone in
              his way
    DRAW      quick draw, his huge cut: he stands still with a hand on the sword and it gets dark, then he is suddenly behind
              everyone in one big flash. They stand frozen in it. The cuts only appear when the sword clicks back into the
              scabbard.
    STORM     shadow storm, a whole area (STORM_AREA metres to both sides): everybody in it is lifted off the ground and cannot
              move, his afterimages cut them all from everywhere, quicker and quicker. Then silence, and then his own cut
              through everybody.
  WHEN HE HITS, everything stands still for a moment (HIT_STOP), and the camera gets a push (SHAKE_ON, KICK).
    JUMP      jump. Only this button makes him jump, he never does it by himself
    AUTO      he fights on his own (on/off). Using the joystick or a button takes control back.
  BY ITSELF:  DODGE. A bullet or a blow goes through an afterimage and he is suddenly behind the attacker.
              Then he needs DODGE_PAUSE seconds before he can do it again; what hits him in between hurts him.
  GLITCH:     his afterimages are blue and white with thin coloured edges, and he flickers for a moment whenever he does
              something. GLITCH below sets how strong that is.

  HIS HEALTH: 300 (HEALTH). The more he has lost, the more blood is on his clothes. Blood flies out of every wound, his and theirs, as a fan of
              streaks that falls to the ground (BLOOD_FAN).
  BEING HURT: a hit that really costs him health shows in one still frame: he leans back on one leg with a hand pressed on his face
              (HURT_FRAME, HURT_TIME). His body stops on the spot meanwhile (HURT_STOP); DASH and attacks work all the time.
  HIS SECOND PHASE: at 0 he sinks to one knee, tears the cloth off his bloody face and gets up again: 3000 new health (HEALTH2), golden fire burns all around him
              (flames, white and yellow inside, soft orange at their edges, empty space between them: FIRE), a flat whirl of pale
              blue ribbons that runs round his feet like water (BLUE), a red light behind his eye, he flickers all the time, and everything he does is quicker, stronger and
              reaches further (P2 below).
              THE BUTTONS CHANGE with him: DRAW and STORM are gone from your screen, and three stronger moves are there instead (golden rim):
                RAMPAGE  he raises the sword, then he races back and forth through everybody, a huge ring of light at every pass; he stands
                         still for a moment, and then comes one cut across the whole picture
                AIR CUTS he sits down and does not move any more, he only flickers. His afterimages do all the work: SIT_CUTS single cuts close
                         around him, quicker and quicker, each one by an afterimage of its own; at the end a whole row of them cuts to both sides at once
                WHITE CUT your camera goes right up to his face, all colours are gone, a light runs through his eye. Then it shoots far out: the whole world is
                         white, everybody and everything in it is black, he too, and one huge white cut like the stroke of a brush comes down across the
                         whole picture. The cut gets thin, and ANYTHING in its way is gone for good: livings, loose pieces, houses, weapons, machines, and
                         other creatures made from saves with everything that belongs to them. Only he himself and the ground stay
                         (WHITE_DELETE = false: they are only hurt). After every third one comes his LAST ATTACK by itself: he stands in one place inside a
                         huge ball of white cuts (LAST_SIZE).
                         WHAT HE HAS ERASED CANNOT COME BACK: whatever of the same kind you spawn afterwards is cut away the moment it appears, for as long
                         as he is on the map (BAN = false: it can come back)
              And the two he keeps are stronger:
                SLASH    five cuts, and two more that fly off and go through everything as far as FLY_FAR metres
                DASH     much further and stronger, a huge bundle of light: through everybody, and back through them again
              He dodges again after 0.6 seconds instead of 2.5 (P2.DODGE_PAUSE), and after a dodge he cuts back at once.
              But he BLEEDS OUT: every 3 seconds he loses 20 health by himself (P2.DRAIN, P2.DRAIN_EVERY). He turns red and coughs blood, but that never stops him.
  At 0 again he falls and breaks up into afterimages. Press any button and he is back, as he was at the start.
  He does not burn, and he does not fall through the ground.

  Settings are below. Distances in metres unless they say pixels, times in seconds, angles in degrees
  (0 = straight down, 90 = straight ahead, 180 = straight up).
]]
local CONFIG = {
    NAME            = "Yoru",

    -- SIZE: metres for one pixel of your picture (he is 206 pixels tall: 0.0084 makes him 1.73 m)
    PX              = 0.0084,
    SPAWN_OFFSET    = { 0.0, 1.5 },

    -- MOVING
    WALK_SPEED      = 2.0,              -- (metres a second) quick, but calm: this is how the joystick moves him...
    RUN_SPEED       = 10,               -- ...and this while RUN is on
    RUN_LEAST       = 0.5,              -- RUN is on and the joystick is only pushed a little: this part of RUN_SPEED
    START_RUN       = false,            -- RUN is on from the start
    JOY_FULL        = 0.9,              -- the joystick pushed so far counts as all the way
    ACCEL           = 0.16,             -- how quickly he reaches his speed (0..1 in 1/60 s)
    TURN_TIME       = 0.08,
    JUMP_SPEED      = 7.2, JUMP_COOLDOWN = 0.45,
    WALK_LEAST      = 1.35,             -- the joystick is only pushed a little: this speed (any slower, and the friction of the floor would hold him)
    JOY_NAME        = "MOVE", JOY_DEAD = 0.18,
    JOY_FLAT        = 0.4,              -- the joystick pulled down or up: he only walks when it points at least so much to the side for that
    JOY_JUMP        = false, JOY_UP = 0.75,     -- true: the joystick pushed up makes him jump too, not only the JUMP button
    JOY_STALE       = 0.6,              -- (only if the game does not tell whether your thumb is on the joystick: the very same value for so long means it is not)
    WANDER_SPEED    = 1.5,

    -- HIS WALK is quiet: short steps, his feet hardly leave the ground, his body stays level and his arms just hang. (HIS RUN is one still frame, see below.)
    -- { walking, on the way into the run }
    STRIDE          = { 122, 138 },     -- pixels of ground for two steps
    STEPS           = { 1.65, 5.8 },     -- so many double steps a second at most: when he is quicker than that he glides, and his legs stay calm
    STANCE          = { 0.64, 0.62 },   -- the part of that time a foot stands on the ground
    STEP_LIFT       = { 3.5, 5 },       -- how high a foot is lifted (pixels)
    HEEL            = { 7, 10 },        -- a foot comes down with its toes up so far (degrees)...
    TOES            = { 13, 19 },       -- ...and leaves the ground with its heel up so far
    KNEE            = { 5, 7 },         -- HIS LEGS STAY STRAIGHT: his knees bend this much at most (degrees; 40 = a normal walk), so the white robe hangs calmly
    CROUCH          = { 0.6, 2.4 },     -- how much lower his hips are
    BOB             = { 0.7, 0.3 },     -- how much they go up and down
    LEAN            = { 0.5, 2.5 },     -- how far he leans forward
    BOW             = { 3, 2 },         -- how far his head is bowed
    ARM_SWING       = { 7, 7 },         -- how far his near arm swings to the front and to the back (degrees): only a little...
    SHEATH_HAND     = true,             -- ...and his far hand rests on the scabbard whenever he stands or walks (false: it swings too)
    ARM_FRONT       = { 2.4, 1.8 },     -- ...an arm that swings to the front bends a little more at the elbow (pixels shorter)...
    ARM_BLADE       = 0.45,             -- ...and the drawn sword goes along with so much of it (his wrist is loose)
    ARM_HANG        = { -3, -7 },       -- his arms hang so far behind him (degrees)...
    ARM_BEND        = { 1.3, 2.0 },     -- ...and are bent so much (pixels shorter)
    LOOSE           = 0.45,             -- his wrists are loose: a hand that holds nothing hangs down this much of the way
    RUN_BLEND       = { 3.0, 5.0 },     -- between these speeds the walk turns into the run
    -- HIS RUN IS ONE STILL FRAME, a single picture of him: bent far forward, one hand on the handle, the scabbard level behind him, one knee forward, the other leg stretched out
    -- (tools/bake_frame.py puts it together out of his own pieces). It is the picture that moves: with every push his front shoots ahead while his rear still waits, then the rear
    -- comes after. So he gets long and short again, forwards and backwards, at (almost) the same height; and he gets very long when he starts and short when he stops
    RUN_FRAME       = true,             -- false: his jointed body runs in the pose RUN_POSE instead
    RUN_STRETCH     = 2.0,              -- how far he stretches forwards and backwards (0 = not at all, 3 = half as much again)
    RUN_SQUASH      = 0.06,             -- how much of that also goes up and down (0 = nothing: he always stays the same height; 0.6 = flat when he is long, tall when he is short)
    RUN_PUSH        = 0.36,             -- seconds from one push to the next
    RUN_HOP         = 0,                -- so high each of them lifts him off the ground (metres)
    RUN_FROM        = 3.4,              -- from this speed on he is the picture (m/s)
    -- the pose of his jointed body on the way into the run and out of it (degrees and picture pixels; f1, f2 = near and far foot: how far from his hips, how high, how far its toes point down)
    RUN_POSE        = { lean = 50, drop = 58, hx = 0, head = -2, sc = 2, f1 = { -124, 8, -62 }, f2 = { -120, 2, -56 } },
    RUN_AIR         = 2.4,              -- running, his cloths feel the air only this strongly (m/s): they stream behind him, but do not stand out like a flag
    RUN_PULL        = 16,               -- ...and a sudden start or stop tugs at them only this hard (m/s in one second)
    WALK_WIND       = 0.9,              -- walking, a slow wind goes through his clothes (m/s)
    IDLE_EVERY      = { 6, 11 },        -- standing still he moves a little now and then

    -- THE SWORD: he only ever holds it with his near hand
    GRIP            = 8.5,              -- where his hand holds it (pixels from the guard towards the end of the handle)
    SHEATH_GRIP     = 5,                -- where his far hand holds the scabbard (pixels behind the guard)
    HAND            = 8.75,             -- from his wrist to the middle of his fist (pixels)
    WRIST           = 62,               -- his fist lies across the handle and turns with it: so far his wrist bends at most
    READY           = { -2, 68.6, 48 }, -- THE DRAWN SWORD AT REST: his arm just hangs (its angle at the shoulder, how far his hand is from it), the blade points low ahead
    SHEATHE_AFTER   = 2.6,              -- when nothing happens for so long he puts it away
    FAR_SHADE       = 0.74,             -- his far arm and leg are this much darker

    -- THE CLOTHS. Their resting shape comes from your pictures (2_shapes.lua). OPEN = how far two strips can be apart at the hem, BACK / FRONT = how
    -- far the middle of the back / front strip stays from the middle of the leg or arm inside, in pixels. HUG = how much a sleeve goes along with
    -- the arm (standing, running)
    CLOTHS = {
        skirt  = { GRAVITY = 9.0, AIR = 1.2, AIR_FAST = 2.4, AIR_ALONG = 0.75, OPEN = 26, WIND = 0.30, FLAP = 0, FLAP_SPEED = 15, FLAP_WAVE = 1.0,
                   BREADTH = 0, LIFT = 0, SPREAD = 0, HOLD = 0.14, TOGETHER = 0.12, EDGE = 0.10, TURN_BACK = 28, TURN_FRONT = 28,
                   SLACK = 0.55, STIFF = 1.45, THICK = 4, RUB = { 0.30, 0.75 }, SLIDE = 1.0, SHINS = 4, BACK = 6, FRONT = 6,
                   -- THE WHITE ROBE NEVER LEAVES HIS LEGS: only the feet and a little above them show. All in picture pixels, one number for each
                   -- row from the belt (1) to the hem (6). ROWS = how far down the leg each row is, BENT = the same on a bent leg (closer together
                   -- round the knee); FRONT, BACK = how far the cloth's strips are from the middle of the leg; ROUND = it goes round a bent knee in a bow that
                   -- begins so far before it; BULGE = the knee pushes that bow out: how far along it (times ROUND), how strongly; KNEE = when he sits
                   -- on his heels it stays at least so far in front of his knees (so they never show);
                   -- SAG = how far it hangs down from a raised leg; STREAM, FLUTTER = how far it streams and flutters behind the legs at a run;
                   -- LAG = how far it may swing behind a quick leg; WEB = how it is stretched between the legs; WIDEST = the widest gap it closes; LEG = half a leg;
                   -- OUT = how far the outer edges stand out; RAGGED = the ragged strip at the back ends here; HIP = a raised thigh lifts it so far at the belt
                   WRAP = {
                       APART = 14, ROWS = { 0, 20, 44, 68, 92, 115 }, BENT = { 0, 22, 42, 63, 87, 115 },
                       FRONT = { 6, 7, 7.5, 8, 8, 8 }, BACK = { 6, 8, 9, 10, 10.5, 10.5 }, ROUND = 36, BULGE = { 1.35, 1.0 }, KNEE = 13, LAND = 0.4,
                       SAG = { 0, 4, 6, 8, 8, 9 }, PRESS = 2.5, STREAM = { 0, 1, 2, 4, 6, 8 }, FLUTTER = { 0, 0.3, 0.7, 1.2, 1.8, 2.4 },
                       LAG = { 0, 2, 3, 3.5, 4, 4.5 }, SPRING = { 24, 0.45 }, WEB = { 6, 24, 0.333, 24 }, WIDEST = 60, LEG = 11.5, OUT = 7.5, RAGGED = 113, HIP = 5,
                   } },
        robe   = { GRAVITY = 9.0, AIR = 1.1, AIR_FAST = 2.2, AIR_ALONG = 0.30, OPEN = 20, WIND = 0.40, FLAP = 5.0, FLAP_SPEED = 16, FLAP_WAVE = 1.1,
                   BREADTH = 1.25, LIFT = 1.4, SPREAD = 0.6, HOLD = 0.12, TOGETHER = 0.30, EDGE = 0.35, TURN_BACK = 62, TURN_FRONT = 14,
                   SLACK = 0.55, STIFF = 1.80, THICK = 3.4, RUB = { 0.10, 0.10 }, BACK = 7, FRONT = -12, LEGS = 8, LEGS_FRONT = -12 },
        sleeve = { GRAVITY = 9.0, OPEN = 16, WIND = 0.5, SLACK = 0.55, STIFF = 1.45, THICK = 3, BACK = 2.2, FRONT = 2.5,
                   -- THE SLEEVES GO ROUND THE ELBOW IN A BOW (pixels; one number for each row from the elbow to the hem): ROUND = it begins so far before the
                   -- elbow; ELBOW = the elbow pushes it out so strongly; CAP = it covers it so far up; HANG = how much of it hangs straight down from a level arm, SAG = and how much lower; SLIPS = with
                   -- the forearm raised from .. to these angles it slips back by this share; OVER = between these angles behind him the wide part changes to
                   -- the other side of the arm; SPRING, LAG = how quickly and how far it swings after the arm; AIR, STREAM = how far it streams in the wind of
                   -- his way; FLUTTER = how much it flutters in it
                   WRAP = { ROUND = 17, ELBOW = 0.55, CAP = 9, HANG = 0.75, SAG = { 0, 1.5, 3, 5 }, SLIPS = { 70, 165, 0.45 }, OVER = { -12, -52 }, SPRING = { 15, 0.34 },
                            LAG = { 0, 5, 11, 17 }, AIR = 0.32, STREAM = { 0, 2, 6, 11 }, FLUTTER = 1.6 } },
        veil   = { GRAVITY = 9.0, AIR = 3.0, AIR_FAST = 2.6, AIR_ALONG = 0.45, OPEN = 20, WIND = 0.55, FLAP = 1.4, FLAP_SPEED = 23, FLAP_WAVE = 1.2,
                   BREADTH = 0, LIFT = 1.2, SPREAD = 0, HOLD = 0.16, TOGETHER = 0, EDGE = 0, TURN_BACK = 6, TURN_FRONT = 26,
                   SLACK = 0.70, STIFF = 1.55, THICK = 2, RUB = { 0, 0 }, BACK = -99, FRONT = 0 },
        cord   = { GRAVITY = 16.0, AIR = 10.0, AIR_FAST = 0.6, AIR_ALONG = 0.72, OPEN = 20, WIND = 0.20, FLAP = 0.8, FLAP_SPEED = 15, FLAP_WAVE = 1.1,
                   BREADTH = 0, LIFT = 0, SPREAD = 0, HOLD = 0.08, TOGETHER = 0, EDGE = 0, TURN_BACK = 40, TURN_FRONT = 14,
                   SLACK = 0.80, STIFF = 1.30, THICK = 2, RUB = { 0, 0 }, BACK = -99, FRONT = -99 },
    },
    ROUNDS          = 3,                -- how many times the rules of the cloth are applied in one step
    FALL            = 1.5,              -- when he falls or jumps the air lifts his cloths at most this strongly (m/s)
    FALL_WEIGHT     = 9,                -- so much heavier his cloths are while he is in the air, so that they do not float up over his shoulders
    GRIP_GROUND     = 0.45,             -- how much the ground holds cloth that lies on it (0..1)
    RAISED          = { 55, 90 },       -- between these two angles a leg counts more and more as raised: the cloth lies on it
    FREE            = { 0.35, 0.10 },   -- a hem curled up: let go after so long, and back so quickly
    MAX_SPEED       = 9,
    CLOTH_STEP      = 0.021,            -- the cloth takes no step longer than this

    -- THE GLITCH: his afterimages are blue and white, with a thin red and yellow edge on one side and a light blue one on the other, and they flicker;
    -- he himself flickers for a moment whenever he does something
    GLITCH          = 1.0,              -- how strong it is (0 = none, 2 = twice as strong: for a second phase)
    GLITCH_TIME     = 0.09,             -- he flickers this long
    GLITCH_SHIFT    = 4.0,              -- parts of him jump aside this far at most (pixels)
    GLITCH_BANDS    = { 0.05, 0.20 },   -- ...in stripes this high (metres)
    GLITCH_IDLE     = { 5, 11 },        -- standing still he flickers once in so many seconds
    GLITCH_STEP     = 0.075,            -- an afterimage changes its colour after this time...
    GLITCH_JUMP     = 2.5,              -- ...and jumps this far (pixels)
    GLITCH_RGB      = { { 1, 1, 1 }, { 0.62, 0.80, 1 }, { 1, 1, 1 }, { 0.80, 0.92, 1 } },   -- an afterimage is lit in these colours in turn (white = as it is painted); the next one begins one further on
    GLITCH_EDGE     = 3.0,              -- in those moments he has such an edge himself: so many pixels wide
    GLITCH_LIGHT    = 0.034,            -- the first moment of a cut or a shine is light blue (one in three is red first), then it has its own colours

    -- AFTERIMAGES: whole pictures of him in one pose, made with the save. They fade in FADE seconds
    FADE            = 0.45,
    COPY_ALPHA      = 0.85,
    RUN_COPIES      = { 7.0, 0.36, 0.75 },    -- faster than this he leaves one behind with every push; it lives so long, this strong
    RUN_LINES       = 0.10,             -- ...and a thin line of light shoots past him every so many seconds
    WALK_SHADOW     = { 0.30, 0.42 },   -- walking, a pale blue shadow of himself follows him: so far behind (metres), so strong (0 = none)
    WALK_MIST       = 0.30,             -- ...and mist creeps along the ground: so strong

    -- HOW HARD EVERYTHING HITS
    HIT_STOP        = 1.0,              -- when his sword bites, everything stands still for a moment: how much of it (0 = never, 2 = twice as long)
    SWING_LONG      = 0.22,             -- in the middle of a swing the blade is drawn this much longer (0.22 = 22 %)

    -- SLASH: three cuts
    SLASH_SEEK      = 6.0,              -- a living up to this far away: he is in front of it at once...
    SLASH_NEAR      = 1.30,             -- ...this far from it
    SLASH_REACH     = 2.10,             -- the blade cuts this far from his shoulder
    SLASH_DAMAGE    = { 32, 34, 60 },
    SLASH_ECHO      = { 0.15, 0.4 },    -- the afterimage repeats a cut after this time, with this part of its damage
    SLASH_PUSH      = { { 1.2, 2.6 }, { 1.6, -1.5 }, { 10, 5 } },      -- how fast they are thrown by each cut: along, and up
    SLASH_COOLDOWN  = 0.12,
    -- HOW ITS CUTS LOOK: a razor-thin light that drags torn black ink behind it. Every cut has a few looks that take turns, so that no two of them, and no two SLASHes, are the same.
    -- { picture (inkA = a hook, inkB = a bow), how far before him and how high the middle of its curve is (metres), where its bulge points (degrees: 0 = ahead, 90 = up), which end of it
    -- is torn (1 = the left one, looking along the bulge; -1 = the right one), how far the light is from the middle (metres), stretched so much along the bulge, and across it }
    SLASH_LOOK = {
        { { "inkA", 0.55, 1.45, 30, -1, 1.80, 1.00, 1.00 }, { "inkB", 1.30, 1.75, -62, -1, 1.65, 0.80, 1.20 }, { "inkA", 0.95, 1.20, 58, -1, 1.75, 1.30, 0.68 } },       -- up out of the scabbard: a hook, a bowl, a tall narrow arch
        { { "inkB", 0.40, 1.25, 26, 1, 1.90, 1.00, 1.00 }, { "inkA", 1.30, 0.75, 76, 1, 1.75, 1.12, 0.82 }, { "inkA", 0.80, 1.40, -6, 1, 1.85, 0.78, 1.12 } },         -- down: a bow, a roof over the living, a steep hook
        { { "inkB", 0.60, 1.00, 5, 1, 2.60, 1.00, 0.29 }, { "inkA", 0.80, 1.10, 9, -1, 2.50, 1.00, 0.38 }, { "inkB", 0.70, 0.95, -8, -1, 2.70, 1.00, 0.24 } },          -- the spin: flat round him...
        { { "inkA", 1.55, 1.25, 38, 1, 1.90, 1.00, 1.00 }, { "inkB", 1.60, 1.30, 76, 1, 1.85, 1.10, 1.00 }, { "inkA", 1.50, 1.45, -20, -1, 1.85, 0.95, 1.05 } },       -- ...and a big one right after it
        { { "inkA", 0, 1.10, 6, -1, 1.65, 0.76, 1.10 }, { "inkB", 0, 1.10, -6, 1, 1.70, 0.70, 1.10 } },         -- the two that fly off
    },
    SLASH_WILD      = 1.0,              -- every one lies a little differently again (0 = always exactly like above)
    SLASH_HAIRS     = 0.90,             -- the loose dark hairs that are left when the ink falls apart: how strong (0 = none)
    -- what the afterimage does to the living, in turns: a cross of light, a slanting stroke, a needle in a flat ring, the stroke the other way
    SLASH_ECHO_LOOK = { "stroke", "cross", "back", "needle" },
    -- DASH: the dash cut
    DASH_FAR        = 7,                -- metres, if nobody is in the way...
    DASH_PAST       = 2.0,              -- ...through a living: he stops this far behind it
    DASH_MIN        = 4, DASH_MAX = 12,
    DASH_TIME       = 0.10,             -- he needs this long for it
    DASH_DAMAGE     = 80,
    DASH_PUSH       = { 5.5, 4.2 },     -- they are thrown so fast along his way, and up
    DASH_COOLDOWN   = 0.55,
    DASH_DROP       = 15,               -- if there is no ground where he comes out he is put back after this fall
    -- DRAW: the quick draw
    DRAW_STANCE     = 0.62,             -- he stands still with a hand on the sword, and it gets dark
    DRAW_FREEZE     = 0.52,             -- the huge cut: for so long everything stands still in its light
    DRAW_FAR        = 10,               -- everyone up to this far ahead of him is cut
    DRAW_PAST       = 1.8,              -- he comes out this far behind the last one
    DRAW_EMPTY      = 6,                -- nobody there: so far
    DRAW_SHEATHE    = 0.80,             -- the sword goes back slowly; they stand still all this time
    DRAW_DAMAGE     = 110,
    DRAW_PUSH       = { 4.0, 4.6 },
    DRAW_MOST       = 5,                -- livings at once
    DRAW_COOLDOWN   = 1.2,
    -- THE HUGE CUTS (all of these are metres)
    BEAM            = { 1.9, 1.1, 2.2 },    -- how thick the bundle of light is: of DRAW, of DASH, of the last cut of STORM
    BEAM_PAST       = { 4.0, 1.4 },     -- ...and how far it goes past both ends of his way: of DRAW, of the others
    WEB             = 11.5,             -- the cuts that cross each other: how big
    NIGHT           = 0.70,             -- how dark blue it gets around him for a huge cut (0 = not at all .. 1 = nothing else can be seen)
    NIGHT_COLOR     = { 0.012, 0.024, 0.235 },
    NIGHT_SIZE      = 5.6,              -- the darkness is this many times as big as its picture (10 metres). Looking from far away it grows until it fills the screen
    FLASH           = 0.55,             -- the first moment of the two huge cuts (DRAW, the end of STORM) is one short flash: so bright (0 = no flash at all)
    -- STORM: the shadow storm. Everybody round him is caught in it at once
    STORM_AREA      = 12,               -- it reaches this far to both sides of him (metres)
    STORM_HIGH      = 5,                -- ...and so high
    STORM_MOST      = 10,               -- so many livings at once
    STORM_CUTS      = 26,               -- cuts of his afterimages, all over the area...
    STORM_TIME      = 2.3,              -- ...in this time (they come quicker and quicker)
    STORM_DAMAGE    = 11,               -- each
    STORM_HUSH      = 0.34,             -- then nothing moves and nothing can be heard, for so long
    STORM_LAST      = 120,              -- his own cut at the end: it hits everybody
    STORM_PUSH      = { 8, 7 },         -- they are thrown so fast: away from him, and up
    STORM_LIFT      = 0.45,             -- they hang about this far above the ground
    STORM_COOLDOWN  = 2.5,

    -- HIS SECOND PHASE. The first time his health is at 0 he does not fall: he tears the cloth off his face and gets up again
    PHASE2          = true,             -- false: there is no second phase, he falls the first time
    START_PHASE2    = false,            -- he is in it from the start
    HEALTH2         = 3000,             -- his health in it
    P2 = {
        DRAIN       = 20,               -- HE BLEEDS OUT in it: by himself he loses so much health...
        DRAIN_EVERY = 3,                -- ...once in so many seconds (0 = never). With 20 every 3 seconds his 3000 last for seven and a half minutes
        SWIFT       = 1.4,              -- all his moves are so many times as quick
        DAMAGE      = 1.6,              -- ...hurt so many times as much
        REACH       = 1.2,              -- ...and reach so much further
        PACE        = 1.25,             -- he walks and runs so much quicker
        FLICKER     = { 0.22, 0.80 },   -- he flickers by himself once in so many seconds, also while he stands and walks...
        FLICKER_P   = 0.95,             -- ...so strongly
        DODGE_PAUSE = 0.60,             -- (and after a dodge he always cuts back)
        SLASHES     = { 1, 2, 1, 2, 3, 1, 2 },  -- SLASH: which of the three cuts come one after the other...
        SLASH_BLINK = 3,                -- ...before this one he is suddenly on the other side of the living (0 = never)
        SLASH_FLY   = 2,                -- ...and the last so many fly off (see FLY_ below)
        DASH_BACK   = true,             -- DASH: when it hit somebody he comes back through them
        DASH_FAR    = 1.7,              -- ...it goes so many times as far
        DASH_DAMAGE = 2.0, DASH_PUSH = 1.7,     -- ...hurts so many times as much, and throws them so many times as hard
        DASH_BEAM   = 2.0,              -- ...in a bundle of light so many times as thick
        DASH_WAIT   = 0.30,             -- ...and is ready again after so long
        AUTO_WAIT   = { 0.15, 0.55 },
        SHEATHE     = false,            -- he puts the sword away when nothing happens
    },
    WAKE            = { 0.55, 0.60, 0.50, 0.62, 0.80 },     -- how it starts (seconds): he sinks down, kneels, his hand goes to the cloth, his bare face, he gets up in the fire
    WAKE_PUSH       = { 6, 9, 6 },      -- the fire throws everybody back who is so near (metres), so fast: along, and up
    -- the golden fire around him: it burns upwards all the time and never stands still
    FIRE            = 1.0,              -- how strong it is (0 = none)
    FIRE_SIZE       = 1.0,              -- how big it is
    FIRE_SPEED      = 1.25,             -- how fast it burns upwards (metres a second; it gets quicker by itself when he moves or strikes)
    FIRE_LEAN       = 1.7,              -- how much it blows back when he is quick
    FIRE_RUN        = 64, FIRE_BACK = 0.40,     -- ...and in his run it streams back along him like the tail of a comet: leaning so far (degrees), beginning so far behind his front (metres)
    FIRE_COLOR      = { 1, 1, 1 },      -- red, green, blue from 0 to 1 (1, 1, 1 = as drawn: yellow and white inside, orange outside)
    GLOW_LIGHT      = 0.35,             -- the aura GLOWS: besides the soft shine drawn round its flames there is one of the game's own lamps, hidden in him, that lights up what is near
                                        -- him (you see that one best on a dark map). How bright it is (0 = switched off .. 1). Brightness and colour are stored in the save, so
                                        -- changes to them only count when the save is built again; 0 always works
    GLOW_COLOR      = { 1, 0.67, 0.36 },   -- soft orange, like the shine round the flames
    GLOW_SHAKE      = 0.05,             -- its light trembles a little, like a fire (metres)
    GLINT           = 1.0,              -- THE LIGHT ON HIS SWORD before a strike: how big (0 = only the thin line of light)
    -- THE BLUE AURA: a flat whirl of thin, pale blue ribbons that runs round his feet like water. In the second form it is there all the time, in both forms it bursts out when he readies a strike
    BLUE            = 1.0,              -- how strong (0 = none)
    BLUE_STAND      = 0.92,             -- ...so much of it while he stands in the second form (1 = as strong as at a strike)
    BLUE_WALK       = 0.70,             -- ...and so much while he walks or runs
    BLUE_SIZE       = 1.0,              -- how big (1 = about 4 metres wide)
    BLUE_SPEED      = 1.0,              -- how quickly it runs round him
    BLUE_LIFE       = 1.0,              -- how long it stays at a strike (1 = about half a second)
    BLUE_COLOR      = { 1, 1, 1 },      -- red, green, blue from 0 to 1 (1, 1, 1 = as drawn: pale blue with white edges)
    -- the red line his eye leaves behind: so many seconds of his way, at most so many metres; how thick (pixels of your pictures: 1 = about 8 millimetres); how strong; how far its end swings (metres)
    TRAIL           = 0.42, TRAIL_LONG = 3.0, TRAIL_THICK = 1.3, TRAIL_ALPHA = 1.0, TRAIL_SWING = 0.035,
    TRAIL_RUN       = 4.2,              -- ...in his run it gets this long (metres)...
    TRAIL_FIRST     = 0.80,             -- ...and there it is also seen in his first form, this strong (0 = only in the second form)
    -- the blood on him: chest, arm, blue robe, white cloth: each comes when he has lost this part of his health; how strong
    STAINS          = { 0.15, 0.35, 0.55, 0.75 }, STAIN_ALPHA = 0.95,
    DRIP            = { 1.2, 3.0 },     -- in his second phase a drop falls from his chin once in so many seconds

    -- THE CUTS THAT FLY OFF (the last two of SLASH, the end of DASH): so far (metres), so fast (metres a second), so big, their damage, how they throw
    FLY_FAR         = 20, FLY_SPEED = 34, FLY_SIZE = 1.7, FLY_DAMAGE = 55, FLY_PUSH = { 6, 4.5 },
    -- RAMPAGE (second phase, DRAW): back and forth through everybody
    RAMPAGE_FAR     = 13,               -- whoever is so near (metres, on both sides)
    RAMPAGE_PAST    = 2.4,              -- he goes so far past the last one each time
    RAMPAGE_RISE    = 0.36,             -- he raises the sword
    RAMPAGE_CUTS    = 7, RAMPAGE_PASS = 0.12,       -- so many times, each so long (seconds)
    RAMPAGE_DAMAGE  = 24,               -- each time
    RAMPAGE_WAIT    = 0.26,             -- then he stands still...
    RAMPAGE_FREEZE  = 0.36,             -- ...and the huge cut: everything stands still in its light for so long
    RAMPAGE_LAST    = 150, RAMPAGE_PUSH = { 9, 7 },
    RAMPAGE_MOST    = 8, RAMPAGE_COOLDOWN = 2.0,
    -- AIR CUTS (second phase, in the place of STORM): he sits and does not move, his afterimages cut
    SIT_FAR         = 13,               -- the cuts that fly on and the last one reach so far (metres, on both sides)...
    SIT_NEAR        = 2.6,              -- ...all the others are a storm right round him: so far from him (metres)
    SIT_DOWN        = 0.28, SIT_STILL = 0.45,       -- he sits down; then a light runs along his sword
    SIT_CUTS        = 160,              -- so many single cuts, each by an afterimage of its own...
    SIT_TIME        = 3.4,              -- ...all of them in this time: they come quicker and quicker
    SIT_BALL        = { 0.10, 0.055 },  -- ...and whole balls of cuts round him, one so often (seconds; in the beginning and at the end), in this colour
    SIT_COLOR       = { 0.80, 0.94, 1 },
    SIT_FRONT       = 0.5,              -- ...and so strong are the ones in front of him (1 = he is hardly seen in there)
    SIT_SIZE        = { 0.9, 1.35 },    -- how big the single cuts are, in the beginning and at the end (1 = as big as those of his own sword)
    SIT_DAMAGE      = 11,               -- each
    SIT_GLITCH      = { 0.055, 0.60 },  -- he flickers so often (seconds), and a torn picture of him jumps so far aside (metres, at most)
    SIT_SPEED       = 36,               -- some of the cuts fly on, so fast
    SIT_HUSH        = 0.32,             -- then silence...
    SIT_LAST        = 150,              -- ...and all at once
    SIT_PUSH        = { 10, 7 },
    SIT_MOST        = 8,                -- so many livings at once
    SIT_COOLDOWN    = 3.0,
    -- THE WHITE CUT (second phase)
    WHITE_FAR       = 18,               -- everything that is so near is in its way (metres, on both sides)...
    WHITE_HIGH      = { -1.9, 2.1 },    -- ...when it is not lower or higher than this below or above the cut. Of a thing any part of it counts: a whole house is gone, too
    WHITE_HUGE      = 32,               -- (what is bigger than this many metres is a part of the map and stays; so does a floor under his feet)
    -- the ground and whatever else belongs to the map: things with such names stay (none of the game's own items is called like that)...
    WHITE_NEVER     = { "ground", "terrain", "map", "floor", "border", "boundary", "barrier", "collider", "platform", "landscape", "environment", "background" },
    WHITE_SPARE     = {},               -- ...and these. Nothing at first, he deletes anything. If something is to stay, write a part of its name here, for example { "camera", "lamp" }
    WHITE_GEAR      = { "trigger", "synth", "controller", "sensor" },           -- (what the chip of another creature works with: it goes together with that chip...
    WHITE_GEAR_AT   = 9,                -- ...if it lies so near to it, in metres)
    WHITE_AT        = 1.12,             -- (what is in its way is counted from this height over the ground)
    WHITE_LINE      = { 36, 1.30, 0.25 },       -- the cut itself: how long, how thick in its first moment, how thick at the end (metres)
    WHITE_SLANT     = 19,               -- it comes down slanting by so many degrees, from high above him to the ground behind those in front of him (0 = level)
    WHITE_MIDDLE    = { 5.0, 1.4 },     -- its middle: so far in front of him, so high over the ground
    WHITE_EDGE      = { 1.12, 0.07 },   -- its torn black edges, without them nobody would see a white cut in a white world: how wide for the thickness of the cut, and how much more (metres)
    WHITE_WORLD     = 0.97,             -- the whole world is white, and everything in it is black (1 = pure white, less = greyer)
    WHITE_NEAR      = 0.42,             -- the camera goes to his face
    WHITE_FACE      = 0.86,             -- his face
    WHITE_FLASH     = 0.05,             -- the whole screen is white
    WHITE_OUT       = 0.24,             -- the camera shoots out
    WHITE_BLACK     = 0.50,             -- (all together with the way out:) the cut stands there, broad, and everybody and everything in the white world is black
    WHITE_WHITE     = 0.78,             -- the cut gets thin, one after the other is gone, the white world is empty
    WHITE_BACK      = 0.50,             -- light, colours and camera come back
    WHITE_ZOOM      = 4.9,              -- so far out it shoots: half the height of the picture (metres)
    WHITE_LOOK_AT   = 2.9,              -- ...and it looks at this height over the ground
    WHITE_CAMERA    = true,             -- false: your camera stays where it is
    WHITE_DELETE    = true,             -- everything in its way is gone for good (false: it is only hurt by WHITE_LAST and thrown)
    WHITE_THINGS    = true,             -- things too (houses, boxes, weapons, vehicles, machines, other creatures made from saves), not only livings
    WHITE_MOST      = 300,              -- so many livings and things at most...
    WHITE_PIECES    = 150,              -- ...and so many loose pieces of bodies that lie about
    WHITE_LAST      = 400, WHITE_PUSH = { 8, 8 },
    -- WHAT HE HAS ERASED CANNOT COME BACK: he remembers the kind of everything his white cut and his last attack have deleted. Spawn something of that kind again, anywhere on the map, and it
    -- turns white, the white cut goes through it, and it is gone. (Nothing can be taken out of the spawn menu by a script, so it is there for a moment.) Everything is allowed again as soon as you
    -- take him off the map; a new Yoru has erased nothing yet
    BAN             = true,             -- (false: it can be spawned again as before)
    BAN_ENDS        = false,            -- true: it ends when he falls at 0 health
    BAN_WAIT        = 0.18,             -- it is white for so long, then the cut comes (seconds)
    BAN_CUT         = { 36, 0.60, 0.34 },       -- that cut: how long, how thick at first (metres), and after how many seconds it has closed
    BAN_LOOK        = { 0.06, 1.2, 0.3 },       -- he counts what is on the map so often; he looks through all of it at least so often; and so often in a game that
                                        -- cannot count (seconds. The last two five times as long if the game's list is made of objects instead of numbers: that is a lot of garbage)
    BAN_NOT         = { "bullet", "pellet", "projectile", "casing", "shell", "arrow", "nail|", "laserbeam", "blood", "debris", "splinter" },     -- never forbidden: what weapons fire, blood, splinters
    BAN_THINGS      = { "armchair", "armor", "football", "resizable", "headphone" },    -- (things with a part of a body in their name: a loose limb is never forbidden, but these are)
    LIVING_SORTS    = { "living_melon", "living_pumpkin", "living_corn", "living_apple", "living_cactus", "living_tomato", "living_dragon_fruit", "living_robot", "living_coral" },
    WHITE_COOLDOWN  = 5,
    -- THE LAST ATTACK: the third WHITE CUT goes over into it by itself. He stands in one place, and a great ball of white cuts goes through everything round him; then the count begins again
    LAST_AFTER      = 3,                -- it comes with this white cut (3 = with every third one, 0 = never)
    LAST_SIZE       = 8,                -- the ball reaches so far from him (metres, in every direction)
    LAST_RISE       = 0.50,             -- he gathers himself, the ball opens
    LAST_TIME       = 3.4,              -- so long he cuts (seconds)
    LAST_BEAT       = 0.07,             -- he himself is in the next cut so often...
    LAST_BALL       = 0.05,             -- ...and so often there is a new ball of cuts
    LAST_FRONT      = 0.55,             -- so strong are the cuts of the ball that are in front of him (1 = he is hardly seen in there)
    LAST_DAMAGE     = 45,               -- each cut that hits a living; a moment later it is gone (WHITE_DELETE, WHITE_THINGS, WHITE_SPARE and WHITE_NEVER count here, too)
    LAST_HUSH       = 0.38,             -- then silence, and at last the whole ball at once
    LAST_BACK       = 0.60,             -- light, colours and camera come back
    LAST_DARK       = 0.90,             -- how dark the world is meanwhile (0..1)
    LAST_ZOOM       = 0.72,             -- so far out the camera goes: half the height of the picture, as a part of LAST_SIZE (WHITE_CAMERA = false: it stays where it is)
    WHITE_AUTO      = 20,               -- on his own (AUTO) he does it once in so many seconds at most
    WHITE_LOOK      = 14,               -- (so many looks at the map, or parts made black, in one picture)
    WHITE_TORN      = { { 1, 0.36, 0.32 }, { 0.40, 1, 1 } },
    WHITE_POSE      = { 68, 28, 180, 0 },      -- the sword upright before his face: his arm's angle, how far his hand is out (pixels), the blade's angle, his head
    WHITE_END       = { f1 = 58, f2 = -62, drop = 30, lean = 22, a1 = 92, r1 = 69, b = 91, a2 = -66 },       -- how he stands after the cut
    -- DODGE
    DODGE_ON        = true,
    DODGE_PAUSE     = 2.5,
    DODGE_SEEK      = 11,               -- the attacker is looked for this far away
    DODGE_BEHIND    = 1.15,             -- he appears this far behind it
    DODGE_AWAY      = 2.6,              -- nobody to be seen: he is this far away from where he was
    DODGE_STRIKE    = false,            -- he cuts back at once, also when you control him
    DODGE_STRIKE_AUTO = true,           -- ...while he fights on his own

    -- REAL BLADES: hidden things of the game itself, driven through whatever he cuts: real wounds, and the game's own (loud) sound of a hit
    REAL_BLADES     = true,
    BLADE           = "energy_saber",   -- for the heavy cuts (the last of the three, dash, quick draw, the end of the storm): it cuts limbs off
    BLADE_LIGHT     = "sword",          -- for all the others
    BLADE_POOL      = { 3, 4 },         -- so many of each are kept ready
    BLADE_GAP       = 0.18, BLADE_LIFE = 0.30, BLADE_TIP = 0,
    SABER_SWITCH    = true, SABER_SPEED = 26, SABER_BACK = 0.40,
    PARK_Y          = 90,

    BLOOD_SIZE      = 0.075,            -- a drop (metres)
    BLOOD_FAN       = 1.0,              -- THE BLOOD THAT FLIES out of a cut, a fan of streaks like the game's own: how big (0 = none)...
    BLOOD_LIFE      = 0.56,             -- ...and how long it can be seen (seconds)

    -- AUTO: fighting on his own
    START_AUTO      = false,
    AUTO_SEEK       = 16,
    AUTO_WAIT       = { 0.5, 1.3 },     -- the pause between two moves

    -- HIS LIFE
    HEALTH          = 300,
    DAMAGE_TAKEN    = 1.0,              -- the damage of the game's weapons counts this many times
    REGEN           = 0,                -- health a second he gets back when he has not been hurt for 4 seconds (0 = none)
    HIT_LEAST       = 6,                -- a hit that the game gives no damage for counts as this much
    HIT_IGNORE      = 0.8,              -- less than this is no hit
    HIT_TOUCH       = 8,                -- damage while something slow only leans on him counts from this much
    HIT_RUN         = 25,               -- ...and this hard while he runs into them
    HIT_MOST        = 200,              -- one hit never takes more than this
    HURT_BLUNT      = true,             -- fists, bats, hammers, thrown and falling things hurt him too
    BLUNT_DAMAGE    = 2.0,              -- x how fast it came at him x its weight
    BLUNT_SPEED     = 4, BLUNT_SLOW = 2.5, BLUNT_FAST = 25, BLUNT_HEAVY = { 0.7, 12 },
    BLUNT_GAP       = 0.3, BLUNT_MINE = 0.9, BLUNT_LOOK = { 3.2, 8 }, BLUNT_LOOKS = 4, BLUNT_SUDDEN = 10,
    BLUNT_NOT       = { "bullet", "pellet", "laserbeam" },
    BLUNT_TOOLS     = { "saw", "drill", "grind" },
    HURT_RED        = { 1.0, 0.30, 0.30 }, HURT_FLASH = 0.16,

    -- BEING HURT IS ONE STILL FRAME, like his run: he leans back on one leg, the other knee drawn up, a hand pressed on his face (tools/bake_frame.py puts it together out of
    -- his own pieces). The hit throws the picture back and squashes it, and it springs back. Meanwhile his body stops where it is; an attack he has begun goes on.
    HURT_FRAME      = true,             -- false: his jointed body takes the pose HURT_POSE instead
    HURT_TIME       = 0.38,             -- so long he is held in it (seconds; 0 = without it)
    HURT_STRETCH    = 1.0,              -- how much the hit throws it about and squashes it (0 = not at all, 2 = twice as much)
    HURT_LEAST      = 3,                -- a hit weaker than this does not show it
    HURT_STOP       = 0.38,             -- ...and his body stops on the spot for so long (seconds; 0 = he walks on). A dash or an attack is possible all the time
    HURT_STOP_AGAIN = 0.35,             -- under constant fire he is himself again and can move for so long before the next one
    HURT_IN_MOVE    = { -10, -8 },      -- in the middle of an attack only his body and his head jerk back, this far (degrees; { 0, 0 } = not at all)
    -- his jointed body on the way out of it (degrees and pixels of the picture; + = leaning forward, bowed; a1, r1 = near hand: angle and distance from the shoulder, e = 1: its elbow stands
    -- out behind him; f1, f2 = near and far foot: how far from his hips, how high, + = toes up)
    HURT_POSE       = { lean = -5, drop = 3, hx = 0, head = 16, a1 = 44, r1 = 50, e = -1, f1 = { 15, 0, 0 }, f2 = { -7, 0, 0 } },
    -- AT 0 HEALTH in his second form he falls flat on his face, spits blood, there is blood all over him, and he stays lying there
    DIE_FALL        = { 0.46, 0.52 },   -- so long he still stands and coughs up blood, then so long he falls (seconds)
    DIE_SLIDE       = 0.30,             -- his feet slip back this far as he falls (metres)
    DIE_COUGHS      = { 0.75, 1.55, 2.75 },     -- lying there he spits blood once more after so many seconds each ({} = never)
    DIE_BLOOD       = 1.0,              -- how much blood bursts out of him (0 = none, 2 = twice as big)
    DIE_SOAK        = 1.7,              -- so long it takes until there is blood all over him and a pool under him (seconds; 0 = without it)
    REVIVE_AFTER    = 1.6,              -- any button this long after he has hit the ground brings him back
    REVIVE_TIME     = 0,                -- (more than 0: he comes back by himself after so many seconds)

    -- WHAT CARRIES HIM: hidden blocks and devices of the save
    WALKER_INPUT    = "walker", SPARE_INPUT = "spare", CHIP_INPUT = "self_chip", PAD_INPUT = "pad", LAMP_INPUT = "lamp",
    WALKER_SIZE     = { 0.42, 0.26 },
    STUCK_STEP      = 1.7, STUCK_TRIES = 2,     -- something low is in his way and he does not get on: a push upwards (metres a second: 1.7 lifts him a hand's breadth), so often at most
    FALL_LIMIT      = 400,
    SINK            = 22, SINK_BURNT = 3,       -- fallen this far below where he last stood and out of the picture: he is put back
    SPARE_ALIAS     = "metal_plate", HIT_ALIAS = "plastic_plate",
    CHIP_LIES       = 0.13,
    HITBOX          = { { k = "upper", w = 0.30 }, { k = "legs", w = 0.26 } },
    HB_SEND_POS     = 0.01, HB_SEND_ANG = 1.0,
    HB_FLOOR_GAP    = 0.08,             -- the block over his legs ends this far above the block he stands on (they must never touch: see 15)
    HB_LEAST        = 0.15, HB_RISING = 2.0,    -- shorter than this, or rising faster than this (a jump), it is not solid
    -- fire: what carries him is felt in turns, put out and cooled at once
    FIRE_PROOF      = 14, FIRE_HOT = 25, FIRE_WATCH = 2, BODY_TEMP = 22,

    -- PANEL
    BUTTONS         = { "slash", "dash", "draw", "storm", "rampage", "aircuts", "white", "jump", "run", "auto" },
    BUTTON_NAMES    = { slash = "SLASH", dash = "DASH", draw = "DRAW", storm = "STORM", rampage = "RAMPAGE", aircuts = "AIR CUTS", white = "WHITE CUT", jump = "JUMP", run = "RUN", auto = "AUTO" },
    BUTTON_FORM     = { draw = 1, storm = 1, rampage = 2, aircuts = 2, white = 2 },   -- these are only on your screen in his first / in his second form

    -- WHO IS AROUND
    TRIG_LIVING     = { 40, 18, 1 }, TRIG_ALL = { 14, 10, 3 },
    SCAN_EVERY      = 0.25, TRIG_LIST_MAX = 200, TRIG_WIGGLE = 0.04, KEEP_FAR = 45, MAP_EVERY = 3, WHOLE_PARTS = 4,
    MAX_ROOTS       = 12, MAX_OBJS = 10, MAX_PARTS = 24, OBJ_MAX_SIZE = 3.5,
    BODY_WORDS      = { "head", "body", "arm", "leg", "hand", "foot", "torso", "neck" },
    LIVING_MIN_PARTS = 3, CLASSIFY_PER_SCAN = 1,
    NOT_LIVING_KEYWORDS = { "chip", "trigger", "synth", "controller", "lamp", "sensor" },
    NEVER_TOUCH     = { "ground", "floor", "terrain", "map", "wall", "chip", "lua", "trigger", "synth", "controller" },

    -- THE LOAD: the chip ticks this often a second (the builder reads it from here), but works once for each picture the game draws
    TICKS           = 61,
    LEAST_TIME      = 0.010,            -- never more than one drawing in this time
    CALL_BUDGET     = 165,              -- game calls for one drawn picture: past this no piece is turned or resized any more, only moved
    -- a piece is only moved, turned or resized again when it is this far off (metres, degrees, share of its size)
    SEND_CALM       = { 0.002, 0.5, 0.04 },     -- while everything hangs quietly
    SEND_BUSY       = { 0.006, 6, 0.14 },       -- while everything moves fast
    BUSY            = { 60, 120 },
    SEND_POS        = 0.003, SEND_ANG = 0.6, SEND_SCALE = 0.04,     -- (his body, the sword and the effects: always this exact)
    SEND_ALPHA      = 0.05, COLOR_AGAIN = 4,
    PARK_HIDDEN     = true, PARK_UP = 45,
    CARRIER_SCAN_PER_TICK = 12,
    FOLLOW          = { 0.07, 0.25 },   -- how softly the drawing follows the hidden block (sideways, up-down: 0..1 in 1/60 s)
    SHAKE_ON        = true,
    SHAKE           = 0.75,             -- how much the camera trembles when he hits (0 = not at all)
    KICK            = 0.70,             -- how far a big hit pushes the camera along the cut (0 = not at all)

    -- SOUND: hidden synthesizers (and, for every hit, the game's own sound of the real blade above). ONE OF THEM ALONE IS VERY QUIET IN THE GAME, so there are 20, and a
    -- cut uses nearly all of them at once: a hard burst of hiss (torn air) and STEEL, high notes that do not fit together, like a blade that is struck or torn.
    -- NOTHING SLIDES UP OR DOWN IN PITCH: that is what sounds like rubber. A recipe:
    -- { kind, its notes (or, for hiss, how many synthesizers), volume, fade-in, hold, fade-out (seconds), comes so much later, trembles so much (0..1), so fast, shreds }
    -- (the same note twice or three times = several synthesizers play it together, that is much louder. Note 1 = 880 Hz, 2.99 is the highest; a phone's speaker cannot play less than about 0.4. A volume below 50 = a small sound that is never made much louder.
    --  shreds: its notes jump about sixty times a second, by up to this share: metal that is torn, not metal that sings)
    SOUND_ON        = true,
    SOUND_VOLUME    = 1.0,              -- everything louder or quieter (0.5 = half)
    SOUND_LIMIT     = 400,              -- the synthesizers' highest volume as it is stored in the save (the game's own is 100). If the game takes it, the hard sounds are
    SOUND_BOOST     = 4,                -- played so many times louder; the chip asks the game once at the start. If the game does not take it, everything stays at 100 %
    SYNTH_INPUTS    = { "synth", "synth2", "synth3", "synth4", "synth5", "synth6", "synth7", "synth8", "synth9", "synth10",
                        "synth11", "synth12", "synth13", "synth14", "synth15", "synth16", "synth17", "synth18", "synth19", "synth20" },
    WAVE = { sine = 0, square = 1, triangle = 2, noise = 3 },
    CUE = {
        -- his steps: a dry tap of the sole
        step     = { "noise",    2,                    49, 0.001, 0.012, 0.040 },
        step2    = { "noise",    4,                    49, 0.001, 0.018, 0.050 },
        -- TORN AIR: the crack of the tip; the swing that swells up and falls; a long tear; what is left in the air
        whip     = { "noise",    5,                   100, 0.001, 0.032, 0.080 },
        swish    = { "noise",    3,                   100, 0.030, 0.030, 0.150 },
        swish2   = { "noise",    3,                   100, 0.035, 0.070, 0.220 },
        tear     = { "noise",    4,                   100, 0.001, 0.130, 0.240, 0, 0.75, 110 },
        hack     = { "noise",    4,                   100, 0.001, 0.090, 0.320 },
        tail     = { "noise",    2,                    80, 0.010, 0.300, 1.100, 0.10, 0.25, 19 },
        -- TORN STEEL: the bite of a cut. The same note from three synthesizers, together they are up to three times as loud
        shred    = { "square",   { 2.99, 2.99, 2.99 }, 100, 0.001, 0.045, 0.080, 0, 0, 0, 0.25 },
        shred2   = { "square",   { 2.72, 2.72, 2.72 }, 100, 0.001, 0.050, 0.090, 0, 0, 0, 0.32 },
        shred3   = { "square",   { 2.99, 2.99, 2.99 }, 100, 0.001, 0.140, 0.280, 0, 0.35, 95, 0.36 },
        shred4   = { "square",   { 2.30, 2.30 },       100, 0.001, 0.110, 0.240, 0, 0.35, 120, 0.34 },
        -- STRUCK STEEL (every note twice): short and hard, long for the biggest cuts, and a thin one that rings on
        steel1   = { "square",   { 2.99, 2.99, 2.57, 2.57, 2.25, 2.25 }, 100, 0.001, 0.034, 0.110 },
        steel2   = { "square",   { 2.83, 2.83, 2.45, 2.45, 2.08, 2.08 }, 100, 0.001, 0.034, 0.100 },
        steel3   = { "square",   { 2.69, 2.69, 2.16, 2.16 }, 100, 0.001, 0.028, 0.090 },
        long1    = { "square",   { 2.99, 2.99, 2.57, 2.57, 2.16, 2.16 }, 100, 0.001, 0.080, 0.520, 0, 0, 0, 0.05 },
        ring     = { "square",   { 2.99, 2.45 },       60, 0.001, 0.070, 0.750, 0, 0, 0, 0.04 },
        ring2    = { "square",   { 2.69, 2.00, 1.59 }, 55, 0.001, 0.040, 0.480 },
        -- ...and very short, for cuts that follow each other faster than one can count
        snip1    = { "square",   { 2.99, 2.45 },       100, 0.001, 0.016, 0.046 },
        snip2    = { "square",   { 2.69, 2.25 },       100, 0.001, 0.016, 0.046 },
        snip3    = { "square",   { 2.83, 2.08 },       100, 0.001, 0.016, 0.046 },
        flit     = { "noise",    5,                   100, 0.001, 0.016, 0.050 },
        -- THE WEIGHT of a heavy blow, and the flesh
        weight   = { "square",   { 1.06, 1.06, 1.06 }, 100, 0.001, 0.040, 0.110, 0, 0, 0, 0.22 },
        weight2  = { "square",   { 0.68, 0.68, 0.68 }, 100, 0.001, 0.060, 0.200, 0, 0, 0, 0.16 },
        rip      = { "noise",    4,                   100, 0.001, 0.060, 0.120, 0, 0.80, 150 },
        crack    = { "noise",    2,                   100, 0.001, 0.020, 0.050 },
        -- the sword comes out of the scabbard: it scrapes, two steps of steel, it rings
        scrape   = { "noise",    5,                   100, 0.012, 0.070, 0.100, 0, 0.55, 150 },
        shing    = { "square",   { 2.45, 2.45, 2.00, 2.00 }, 90, 0.030, 0.020, 0.090 },
        shing2   = { "square",   { 2.99, 2.99, 2.57, 2.57, 2.25, 2.25 }, 95, 0.020, 0.050, 0.380, 0.045 },
        -- he is gone (the air closes), he is there
        gulp     = { "noise",    6,                   100, 0.055, 0.010, 0.012 },
        snap     = { "noise",    6,                   100, 0.001, 0.016, 0.050, 0.060 },
        snap2    = { "square",   { 2.83, 2.16, 1.50 }, 80, 0.001, 0.010, 0.040, 0.060 },
        -- before a big cut: the air is drawn in, a thin glassy tone, his heart (a dry knock)
        coil     = { "noise",    8,                   100, 0.090, 0.020, 0.015 },
        air      = { "noise",    4,                    80, 0.300, 0.240, 0.080, 0, 0.30, 13 },
        hum      = { "triangle", { 2.99, 2.83, 2.69 }, 26, 0.250, 0.300, 0.070 },
        gather   = { "noise",    8,                   100, 0.260, 0.070, 0.030 },
        gather2  = { "noise",    5,                   100, 0.300, 0.030, 0.030, 0, 0.80, 75 },
        heart    = { "square",   { 0.56, 0.52, 0.48 }, 80, 0.001, 0.024, 0.050, 0.06 },
        heart2   = { "square",   { 0.52, 0.48, 0.45 }, 80, 0.001, 0.030, 0.060, 0.24 },
        beat     = { "square",   { 0.56, 0.52, 0.48 }, 100, 0.001, 0.036, 0.070 },
        beat2    = { "square",   { 0.52, 0.48, 0.45 }, 90, 0.001, 0.036, 0.080, 0.17 },
        -- the sword goes back: it slides, it clicks
        slide    = { "noise",    4,                    55, 0.050, 0.500, 0.110, 0, 0.50, 48 },
        click    = { "square",   { 2.69, 2.69, 1.93, 1.93 }, 90, 0.001, 0.010, 0.040 },
        click2   = { "noise",    5,                   100, 0.001, 0.012, 0.050 },
        -- the rest
        flick    = { "noise",    5,                    90, 0.015, 0.030, 0.080, 0.05 },
        spray    = { "noise",    4,                    80, 0.004, 0.040, 0.076, 0.12, 0.70, 90 },
        thud     = { "square",   { 0.56, 0.56, 0.48 }, 90, 0.001, 0.030, 0.070 },
        glitch   = { "square",   { 2.57, 1.93, 1.36 }, 49, 0.001, 0.045, 0.024, 0, 0.90, 190, 0.40 },
        fade     = { "triangle", { 2.57, 2.08, 1.64 }, 80, 0.050, 0.300, 0.550, 0, 0.60, 17 },
        back     = { "triangle", { 2.45, 1.87, 1.50 }, 90, 0.420, 0.060, 0.120, 0, 0.40, 60 },
        -- the second phase: the cloth tears; the fire bursts out of the ground; a cut that flies over the ground
        cloth    = { "noise",    8,                   100, 0.002, 0.170, 0.130, 0, 0.80, 100 },
        cloth2   = { "noise",    5,                    90, 0.002, 0.100, 0.120, 0.05, 0.90, 62 },
        roar     = { "noise",    4,                   100, 0.030, 0.520, 0.950, 0, 0.30, 11 },
        roar2    = { "noise",    3,                    95, 0.020, 0.460, 0.820, 0, 0.55, 23 },
        wave     = { "noise",    6,                   100, 0.020, 0.090, 0.230 },
        -- the white cut; something is gone
        white    = { "triangle", { 2.99, 2.45, 2.00 }, 90, 0.001, 0.400, 0.700 },
        white2   = { "noise",    3,                   100, 0.001, 0.200, 0.400 },
        gone     = { "triangle", { 2.69, 2.16, 1.75 }, 90, 0.030, 0.280, 0.780, 0, 0.50, 31 },
        gone2    = { "noise",    5,                    90, 0.050, 0.250, 0.600, 0, 0.40, 31 },
    },
    CUE_JITTER   = 0.05,                -- every time a little lower, by up to this much
    CUE_STEP     = { "step" }, CUE_RUN = { "step2" },
    CUE_DRAWN    = { "scrape", "shing", "shing2", "ring" },                             -- out of the scabbard
    CUE_CUT1     = { "shred", "steel1", "shred2", "whip", "swish" },                    -- his cuts: the first, the second, the last and hardest
    CUE_CUT2     = { "shred2", "steel2", "shred", "whip", "swish2" },
    CUE_CUT3     = { "shred", "shred2", "steel1", "hack", "ring", "crack" },
    CUE_QUICK1   = { "shred", "snip1", "flit" }, CUE_QUICK2 = { "shred2", "snip2", "flit" }, CUE_QUICK3 = { "shred", "snip3", "flit" },     -- (cuts that rain down: AIR CUTS, STORM, the last attack)
    CUE_BITE     = { "shred", "weight", "rip" },                                        -- it bites into something
    CUE_SLAM     = { "long1", "weight", "weight2", "hack" },                  -- a heavy hit, on top of it
    CUE_ECHO     = { "swish" },
    CUE_BLINK    = { "gulp", "snap", "snap2" },
    CUE_COIL     = { "coil" },
    CUE_DASH     = { "shred3", "steel1", "shred4", "tear", "swish2" },
    CUE_STANCE   = { "air", "heart", "heart2" }, CUE_STILL = { "hum" }, CUE_THUMB = { "click", "ring2" },
    CUE_DRAWCUT  = { "scrape", "shing2", "shred", "tear", "crack" }, CUE_HUGE = { "long1", "shred3", "shred4", "weight", "hack", "tail" },
    CUE_SLIDE    = { "slide" },
    CUE_CLICK    = { "click", "click2", "steel3", "ring2" },
    CUE_CUTS     = { "steel1", "shred3", "shred4", "weight", "rip" },           -- everybody at once
    CUE_STORM    = { "gather", "gather2", "heart" },
    CUE_LAST     = { "long1", "shred3", "shred4", "weight", "hack", "tail" },
    CUE_FLICK    = { "flick", "spray" },
    CUE_SHEATHE  = { "click", "click2", "ring2" },
    CUE_GLITCH   = { "glitch" },
    CUE_JUMP     = { "swish", "swish" }, CUE_LAND = { "thud", "step2" },
    CUE_HURT     = { "weight", "rip", "crack" }, CUE_DRAIN = { "rip", "beat", "beat2" },
    CUE_WAKE     = { "weight", "weight2", "hack", "thud", "tail" }, CUE_BEAT = { "beat", "beat2" }, CUE_RIP = { "cloth", "cloth2", "swish2" },
    CUE_FIRE     = { "long1", "weight2", "hack", "roar", "roar2" },
    CUE_SIT      = { "air", "hum", "heart", "heart2" }, CUE_SITLAST = { "long1", "shred3", "shred4", "weight", "hack", "tail" },
    CUE_FLY      = { "shred", "steel2", "shred2", "wave", "crack" },                     -- a cut flies off
    CUE_RISE     = { "gather", "gather2", "hum", "heart" }, CUE_PASS = { "shred", "steel2", "shred4", "tear", "swish2" }, CUE_RAMPAGE = { "long1", "shred3", "shred4", "weight", "hack", "tail" },
    CUE_WHITENEAR = { "scrape", "air", "hum" }, CUE_WHITEFACE = { "beat", "beat2", "hum" }, CUE_WHITEEYE = { "shing", "shing2", "ring" }, CUE_WHITEBACK = { "back", "tail" },
    CUE_BAN      = { "shred", "snip1", "rip" },
    CUE_LASTCUT  = { "shred3", "steel1", "shred4", "tear", "swish2" }, CUE_LASTEND = { "long1", "shred3", "weight2", "hack", "white" },
    CUE_WHITE    = { "long1", "shred3", "weight", "white2", "white" }, CUE_GONE = { "gone", "gone2", "ring" },
    CUE_DOWN     = { "weight", "rip", "crack", "spray", "heart2" },                      -- at 0 health: the last hit; he spits blood; he hits the ground; the sword falls out of his hand
    CUE_SPIT     = { "spray", "rip" }, CUE_FALL = { "weight2", "weight", "hack", "thud", "rip", "tail" }, CUE_CLACK = { "steel3", "click2" },
    CUE_BACK     = { "back", "shing" },

    -- PICTURES: each drawn piece is one hidden object in the save, found by its sorting order (a higher order is drawn on top).
    -- { piece, picture, order }
    PIECES = {
        { "uarmB", "uarm", 8200 }, { "fistB", "fistB", 8205 }, { "foreB", "fore", 8210 }, { "scabbard", "scabbard", 8250 },
        { "footB", "foot", 8255 }, { "shinB", "shin", 8260 }, { "footF", "foot", 8280 }, { "shinF", "shin", 8290 },      -- (the white robe always hides his thighs: they are not in the save)
        { "head", "head", 8710 }, { "head2", "headB", 8715 }, { "body", "body", 8720 },         -- (head2: his bloody face without the cloth)
        { "sword", "sword", 8815 }, { "foreF", "fore", 8820 }, { "uarmF", "uarm", 8890 }, { "handF", "hand", 8900 }, { "handC", "handC", 8905 },
    },
    SWORD_BEHIND    = 8245,             -- in the scabbard the sword is drawn behind it
    CLOTH_LIES      = 5,                -- as he lies on the ground the middle of each piece of his clothes is at least so high above it (pixels of your pictures)
    HEAD_FRONT      = 8907,             -- lying on the ground his head is drawn in front of his near arm
    FIST_FRONT      = 8722,             -- while his far hand holds the scabbard, its fingers lie round it in front of his belly
    -- { which cloth, on which limb (0 = his body, 1 = near arm, 2 = far arm), order of its first picture (+10 for each next one) }
    WORN = {
        { "sleeveB", 2, 8220 }, { "skirt", 0, 8310 }, { "robe", 0, 8510 }, { "cord", 0, 8730 }, { "veil", 0, 8780 }, { "sleeve", 1, 8830 },
    },
    -- { effect, picture, order of the first, how many }
    FX = {
        { "night", "night", 7900, 1 }, { "wmelon", "wmelon", 7905, 1 }, { "web", "web", 7910, 1 }, { "beam", "beam", 7930, 2 },
        { "ball1", "ball1", 7936, 1 },                                  -- (a ball of cuts behind him; ball2: before him)
        { "flow1", "flow1", 7941, 1 }, { "flow2", "flow2", 7943, 1 }, { "flow3", "flow3", 7945, 1 }, { "flow4", "flow4", 7947, 1 },      -- (the golden fire: six moments of it)
        { "flow5", "flow5", 7949, 1 }, { "flow6", "flow6", 7951, 1 },
        { "smoke", "smoke", 8010, 2 }, { "c_run", "c_run", 8040, 1 },
        { "c_dash", "c_dash", 8100, 2 }, { "c_cutA", "c_cutA", 8150, 2 }, { "c_cutB", "c_cutB", 8170, 2 }, { "c_stand", "c_stand", 8190, 1 },
        { "c_sit", "c_sit", 8193, 1 }, { "fig", "fig", 8196, 1 }, { "face", "face", 8801, 1 },        -- (he as he sits; the white cut: he as a black figure, his face)
        { "inkA", "inkA", 8197, 1 }, { "inkB", "inkB", 8198, 1 },      -- (the cuts of SLASH: behind him, so that the ink never hides him)
        { "stain4", "stain4", 8485, 1 }, { "stain3", "stain3", 8695, 1 }, { "stain1", "stain1", 8725, 1 }, { "stain2", "stain2", 8895, 1 },     -- (each right in front of what it is on)
        { "run", "run", 8775, 1 }, { "hurt", "hurt", 8811, 1 }, { "trail", "trail", 8803, 1 },          -- (the still frames of his run and of a hit: before his head, the first behind the cloth of his face; the red line of his eye)
        { "whirlB1", "whirlB1", 7955, 1 }, { "whirlB2", "whirlB2", 7956, 1 }, { "whirlF1", "whirlF1", 8920, 1 }, { "whirlF2", "whirlF2", 8921, 1 },      -- (the blue whirl: what runs past behind him, what runs past in front of him)
        { "blood", "blood", 8930, 1 }, { "gore1", "gore1", 8946, 1 }, { "gore2", "gore2", 8948, 1 }, { "gore3", "gore3", 8950, 1 }, { "gore4", "gore4", 8952, 1 }, { "ring", "ring", 8980, 2 },
        { "arc",   "arc",   9000, 3 }, { "line", "line", 9035, 3 }, { "spark", "spark", 9065, 1 }, { "shards", "shards", 9080, 1 }, { "bars", "bars", 9100, 1 },
        { "gored", "gored", 9105, 1 },                                  -- (the blood all over him as he lies on the ground, and the pool under him)
        { "wcut", "wcut", 9120, 1 }, { "ball2", "ball2", 9125, 1 },
    },

    EXPOSE_STATE = false,
}
