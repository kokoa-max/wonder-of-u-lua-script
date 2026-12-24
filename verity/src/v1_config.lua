--[[
  VERITY for Melon Sandbox, built from your 13 textures (a puppet body, like the Wendigo)

  One hidden block walks on the floor and the whole body is drawn from your pictures on a connected
  skeleton around it, so the pieces never come apart. Hidden solid blocks sit over the head, chest,
  belly, legs and arms: those are its colliders. Guns, blades and thrown objects that hit them take
  its health (200). At 0 it collapses; after REVIVE_TIME it gets back up (0 = it stays dead).

  YOUR PANEL (comes with the save):
    joystick   walk (how far you push = how fast); flick it up to jump
    STAB       rushes at the nearest living and launches its arm into its belly, twists, rips back out
    BARRAGE    rushes at the nearest living, grabs it (bending down or reaching up for it), holds it up
               in the air and pounds it with a storm of punches, then one huge punch throws it away
    BRAIN      grabs the living's head, claws it open and pops the brain out (kills it)
    ENTER      climbs inside a body whose brain it popped and walks it like a puppet with the joystick
               (press again to burst back out)
    RUN        sprint on/off (really fast)
    JUMP       jump
    AUTO       let it hunt on its own (on/off). Using the joystick or a button takes control back.

  Settings are below. Distances are in metres unless they say pixels, times in seconds, angles in degrees.
]]
local CONFIG = {
    NAME            = "Verity",

    -- SIZE: metres per texture pixel (Verity is about 265 pixels tall: 0.0085 makes it ~2.25 m)
    PX              = 0.0085,
    SPAWN_OFFSET    = { 0.0, 1.0 },
    FALL_LIMIT      = 400,

    -- THE WALKER: the hidden block that carries it (gravity on, does not turn, solid)
    WALKER_INPUT    = "walker",
    WALKER_SIZE     = { 0.40, 0.24 },
    STUCK_HOP       = 6.0,

    -- THE SKELETON, in texture pixels: every piece has a top joint (a) and a bottom joint (b) in its
    -- own picture; the next piece's joint is put on it, so the pieces always touch.
    -- (listed back to front: this is also the drawing order)
    SKIN = {
        { kind = "handB",  tex = "v11", a = { 11, 5 },  b = { 20, 44 } },
        { kind = "foreB",  tex = "v10", a = { 10, 4 },  b = { 22, 82 } },
        { kind = "uarmB",  tex = "v09", a = { 14, 8 },  b = { 14, 46 } },
        { kind = "footB",  tex = "v08", a = { 11, 7 },  b = { 11, 7 } },
        { kind = "shinB",  tex = "v07", a = { 22, 6 },  b = { 18, 93 } },
        { kind = "thighB", tex = "v06", a = { 15, 3 },  b = { 16, 52 } },
        { kind = "waist",  tex = "v05", a = { 14, 2 },  b = { 13, 27 } },
        { kind = "middle", tex = "v04", a = { 12, 2 },  b = { 12, 25 } },
        { kind = "footF",  tex = "v08", a = { 11, 7 },  b = { 11, 7 } },
        { kind = "shinF",  tex = "v07", a = { 22, 6 },  b = { 18, 93 } },
        { kind = "thighF", tex = "v06", a = { 15, 3 },  b = { 16, 52 } },
        { kind = "torso",  tex = "v03", a = { 14, 2 },  b = { 15, 40 } },
        { kind = "neck",   tex = "v02", a = { 5, 1 },   b = { 11, 14 } },   -- along the strip: head end, chest end
        { kind = "head",   tex = "v01", a = { 12, 34 }, b = { 12, 34 } },   -- the neck goes into the back of the skull
        { kind = "uarmF",  tex = "v09", a = { 14, 8 },  b = { 14, 46 } },
        { kind = "foreF",  tex = "v10", a = { 10, 4 },  b = { 22, 82 } },
        { kind = "handF",  tex = "v11", a = { 11, 5 },  b = { 20, 44 } },
    },
    SPINE_OV        = 3,                -- the spine pieces overlap this many pixels
    FOOT_H          = 11,               -- ankle height over the floor (pixels)
    TOE             = 22,               -- ankle to the ball of the foot (pixels): the heel lifts about it
    SHOULDER        = { 16, 7 },        -- the near shoulder on the chest picture
    SHOULDER_BACK   = { 11, 6 },        -- the far shoulder
    HIP_SPREAD      = 4,
    HEAD_SPOT       = { { 15, 13 }, { 15, 41 } },   -- the head collider, top and bottom (head picture)
    BRAIN_SPOT      = { 15, 18 },       -- where a brain would sit (head picture; used for its own head)
    BACK_SHADE      = 0.62,             -- the far arm and leg are drawn darker

    -- POSTURE (degrees forward from upright): tall and upright, head pushed forward a little
    LEAN_WAIST      = 0,
    LEAN_MIDDLE     = 2,
    LEAN_TORSO      = 3,
    -- head and neck laid out exactly like your picture: the neck leaves the chest picture at NECK_BASE, slants
    -- NECK_ANG degrees forward of the chest and goes into the back of the skull; the head turns with the chest
    NECK_BASE       = { 11, 2 },        -- on the chest picture
    -- copied from your picture: where the neck and head pictures sit on the chest picture (their top-left
    -- corners, in chest-picture pixels from its top-left corner). They stay locked to the chest, as drawn
    NECK_AT         = { 14, -10 },
    HEAD_AT         = { 13, -44 },
    NECK_ANG        = 34,               -- degrees forward of the chest
    NECK_STRETCH    = 1.36,             -- the neck picture drawn this many times longer
    HEAD_PITCH      = 0,
    ARM_HANG        = 3,                -- the arms hang almost straight down
    ELBOW_BEND      = 7,
    BREATHE         = 1.5,
    -- IDLE: standing still it hunches: knees bent, hips back, back curved over, neck and head pushed forward,
    -- the long arms hanging down to its knees
    IDLE_SQUAT      = 10,               -- hips drop this many pixels (bends the knees)
    IDLE_HIPS_BACK  = -7,               -- hips pushed back
    IDLE_HUNCH      = 3,                -- extra forward lean of the back (degrees)
    IDLE_NECK       = 0,                -- neck pushed further forward
    IDLE_HEAD       = 0,                -- head tipped up to look ahead
    IDLE_ARMS       = { 5, -3 },        -- front and back arm hang a little forward / back              -- slow breathing (pixels)

    -- WALKING AND RUNNING (a human gait: heel strike, a planted foot rolling over its toes, a bent knee
    -- in the swing, the hips highest over the planted foot; running has a moment with both feet up)
    WALK_SPEED      = 1.5,
    RUN_SPEED       = 9.0,              -- the RUN button: really fast
    ACCEL           = 7.0,
    STRIDE          = { 185, 330 },     -- pixels of ground per full step cycle: walking, running
    STANCE          = { 0.60, 0.32 },   -- share of the cycle a foot is on the ground
    STEP_LIFT       = { 14, 62 },       -- how high the foot swings
    HEEL_KICK       = { 18, 88 },       -- how far the foot trails up behind early in the swing
    BOB             = { 4, 7 },         -- the hips rise and fall (walking: high over the planted foot)
    RUN_LEAN        = 21,
    ARM_SWING       = { 14, 44 },
    ARM_BACK        = { 2.0, 1.9 },     -- the back swing is this many times bigger: the arms fling far behind its back
    ARM_SPRINT      = -8,               -- running: the arms swing about this angle (a sprinter's: hands from hip to chin)
    ARM_PUMP        = 72,               -- running: elbow bend (about a right angle, like a sprinter)
    KNEE_BEND       = 0.985,            -- standing leg length (share of full length)
    WANDER_RANGE    = 6,
    TURN_TIME       = 0.14,
    LOOK_RANGE      = 9,                -- turns its head toward livings this close

    -- COLLIDERS: hidden solid blocks over the body, wired to the chip as hb1, hb2, ...
    HITBOX = {
        { k = "head",   w = 0.26 }, { k = "chest",  w = 0.30 }, { k = "belly",  w = 0.24 },
        { k = "thighF", w = 0.16 }, { k = "thighB", w = 0.16 }, { k = "shinF",  w = 0.13 }, { k = "shinB",  w = 0.13 },
        { k = "uarmF",  w = 0.12 }, { k = "uarmB",  w = 0.12 }, { k = "foreF",  w = 0.11 }, { k = "foreB",  w = 0.11 },
    },
    HB_FLOOR_GAP    = 0.07,
    HB_SEND_POS     = 0.01, HB_SEND_ANG = 1.5,

    -- YOUR CONTROLS
    PAD_INPUT       = "pad",
    JOY_NAME        = "MOVE",
    JOY_DEAD        = 0.20,
    JOY_UP          = 0.70,
    JUMP_SPEED      = 6.5,
    JUMP_COOLDOWN   = 0.6,
    START_AUTO      = false,            -- you drive it from the start (AUTO lets it hunt on its own)
    BUTTONS         = { "stab", "brain", "barrage", "possess", "run", "jump", "auto" },
    BUTTON_NAMES    = { stab = "STAB", whip = "WHIP", brain = "BRAIN", barrage = "BARRAGE", swing = "SWING", possess = "ENTER", run = "RUN",
                        jump = "JUMP", auto = "AUTO" },

    -- WHO IT SEES
    SIGHT           = 30,
    TRIG_LIVING     = { 70, 30 },
    TRIG_ALL        = { 30, 12 },       -- m: the backup trigger that lists everything near Verity

    -- STAB: the arm shoots forward (it stretches), stabs, twists inside and rips back out
    STAB_RANGE      = 3.4,              -- how far the arm can shoot
    STAB_SEEK       = 10,               -- STAB looks for a living this far away (in front first, then behind)
    STAB_CLOSE      = 1.5,              -- m: it walks in until the living is this close (like the barrage), then stabs
    STAB_BEND       = 1.0,              -- how far it bends down (or reaches up) to a living lower (higher) than its chest
    STAB_CHASE      = 2.6,              -- it rushes in for up to this long until the living is in reach
    STAB_RECHASE    = 2,                -- if the living gets away during the wind-up, it rushes in again (this many times)
    STAB_TOUCH      = 0.5,              -- the claw counts as in once its tip is this close to the living (m)
    STAB_DAMAGE     = 40,
    STAB_TIMES      = { 0.20, 0.11, 0.32, 0.34 },   -- wind-up, shoot, inside (tearing), pull back
    STAB_COOLDOWN   = 0.4,
    -- BARRAGE: it rushes at the living, grabs it (bending down or reaching up for it), holds it up in the
    -- air and pounds it with a storm of punches, then one huge punch throws it away
    BARRAGE_SEEK    = 12,               -- looks for a living this far away (in front first, then behind)
    BARRAGE_CHASE   = 2.6,              -- it rushes at it for up to this long
    BARRAGE_CATCH   = 1.9,              -- it grabs the living once it is this close
    BARRAGE_GRAB    = 0.30,             -- bending down (or reaching up) to grab it, then lifting it into place
    BARRAGE_TIME    = 3.6,              -- seconds of punching
    BARRAGE_RATE    = 12,               -- punches per second
    BARRAGE_RANGE   = 2.4,              -- how far its fists reach (with no one held, it punches the air ahead)
    BARRAGE_DAMAGE  = 7,                -- each punch
    BARRAGE_HEAVY_EVERY = 4,            -- every 4th punch is a heavy one: more damage, a harder jolt, blood
    BARRAGE_HEAVY   = 16,
    BARRAGE_PUSH    = 2.5,
    BARRAGE_FINISH  = 45,               -- the last punch
    BARRAGE_FORCE   = 22,               -- how hard the last punch throws the living (only with BARRAGE_THROW)
    BARRAGE_THROW   = false,            -- false: the living is held through the whole barrage, last punch included,
                                        -- and only dropped at the very end; true: the last punch throws it
    BARRAGE_COOLDOWN = 1.0,
    GHOSTS_PER_SEC  = 26,               -- fist after-images (copies of the punching hand that fade fast)
    GHOST_LIFE      = 0.13,
    GHOST_ALPHA     = 0.45,
    -- REAL BLADES: the game's own spear and sword, hidden, fired through the living as a stab or a punch
    -- lands, so the game itself pierces it, sticks in and makes it bleed (real wounds, not just health)
    REAL_BLADES     = true,
    BLADE_STAB      = "spear",          -- spawn name of the blade a STAB drives in
    BLADE_PUNCH     = "sword",          -- spawn name of the blade a barrage punch drives in
    BLADE_POOL      = 6,                -- this many blades kept ready (hidden, parked far up)
    BLADE_SPEED     = 32,               -- how fast a blade is driven through (m/s)
    BLADE_BACK      = 0.45,             -- it starts this far before the part it is driven into (m)
    BLADE_LIFE      = 0.30,             -- then it is taken away (deleted) after this long
    BLADE_EVERY     = 2,                -- barrage: a blade with every 2nd punch (and every heavy one)
    BLADE_VISIBLE   = false,            -- true: you see the blades (to check they fly the right way)
    BLADE_TIP       = 0,                -- degrees added to a blade's angle if its tip does not lead
    -- the caught living
    BARRAGE_HOLD    = 1.25,             -- held this far in front (m)
    BARRAGE_HOLD_Y  = 0.85,             -- its trunk held this high over the floor (m)
    HOLD_PULL       = 10,               -- how hard it is kept on that spot
    HOLD_MAX        = 14,               -- fastest it is pulled back there (m/s)
    HOLD_KEEP       = 0.15,             -- share of each jolt the trunk keeps (it shakes in place)
    LIMB_DAMP       = 0.35,             -- a punched limb loses this share of its speed each tick (a sharp snap)
    LIMB_SHARE      = 0.6,              -- share of punches that land on an arm, leg or the head
    -- its legs when it fights: a wide stance, knees bent, bouncing with the punches, shuffling its feet
    FIGHT_STANCE    = { 16, -20 },      -- front foot forward, back foot back (pixels)
    FIGHT_SQUAT     = 10,
    FIGHT_SHUFFLE   = 0.42,             -- one foot shuffles every this many seconds
    FIGHT_LIFT      = 10,

    -- BRAIN: grabs the head, claws it open, pops the brain out
    BRAIN_RANGE     = 2.0,
    BRAIN_TIMES     = { 0.30, 0.80, 0.50, 0.40 },  -- grab, claw at the skull (3 strikes), slash it open, let go
    CUT_SLASH       = 0.22,             -- the last slash across the skull lasts this long; halfway, the brain pops out
    STUMP_TIME      = 4.0,              -- the opened skull spurts blood this long
    BRAIN_CLAW_DMG  = 15,
    BRAIN_SIZE      = 0.30,             -- the popped brain's width
    BRAIN_LIE       = 15,               -- the brain lies on the floor this long

    -- ENTER: walking inside a body whose brain it popped
    ENTER_RANGE     = 2.6,
    ENTER_TIME      = 0.6,              -- (old)
    ENTER_TIMES     = { 0.45, 0.65, 0.65, 1.10 },  -- pry the body open, step one leg in, the other leg, sink the rest in
    ENTER_LIFT      = 0.45,             -- how high it lifts each foot over the opening before stepping in (m)
    ENTER_DEPTH     = 0.40,             -- how deep each leg pushes in (m)
    POSSESS_RISE    = 1.1,              -- the body it is in gets up off the floor this long
    POSSESS_WALK    = 1.4,
    POSSESS_RUN     = 4.0,
    POSSESS_STRIDE  = 1.25,             -- the body's step cycle (metres) at walking speed
    CALIBRATE       = true,             -- once, a melon is made far above the map to learn its standing shape
    CALIB_ALIAS     = "living_melon",
    PARK_Y          = 90,
    -- if neither works, this standing shape is used (metres from the UpperBody)
    REST = { Head = { 0.03, 0.20 }, MiddleBody = { 0, -0.176 }, LowerBody = { 0, -0.352 }, ArmF = { 0, -0.08 },
             HandF = { 0.01, -0.338 }, ArmB = { 0, -0.08 }, HandB = { 0.01, -0.338 }, LegF = { 0, -0.554 },
             LowerLegF = { 0, -0.814 }, FootF = { 0.03, -0.974 }, LegB = { 0, -0.554 }, LowerLegB = { 0, -0.814 },
             FootB = { 0.03, -0.974 }, UpperBody = { 0, 0 } },

    -- ITS LIFE
    HEALTH          = 200,
    DAMAGE_TAKEN    = 1.0,              -- share of each collider's lost health taken off its health
    HEAD_MULT       = 1.5,              -- hits on the head count this much more
    REGEN           = 2,                -- health per second, 4 s after the last hit (0 = none)
    REVIVE_TIME     = 10,               -- lies dead this long, then gets back up (0 = stays dead)
    HURT_FLASH      = 0.2,
    STAGGER_DMG     = 25,

    -- EFFECTS
    BLOOD_SIZE      = 0.42, BLOOD_LIFE = 0.65, BLOOD_SPEED = { 0.6, 2.6 },
    SHAKE_ON        = true,

    -- living detection and safety limits
    SCAN_EVERY      = 0.25,
    TRIG_LIST_MAX   = 240,              -- entries of the living sensor read per scan (each living lists ~14 parts)
    MAX_ROOTS       = 16,
    MAX_PARTS       = 24,
    BODY_WORDS      = { "head", "body", "arm", "leg", "hand", "foot", "torso", "neck" },
    LIVING_MIN_PARTS = 3,               -- a body in the backup list is alive if this many kinds of body part are found
    CLASSIFY_PER_SCAN = 4,              -- new bodies from the backup list checked per scan (a quarter second)
    NOT_LIVING_KEYWORDS = { "chip", "trigger", "synth", "controller", "crate", "box" },
    CALL_BUDGET     = 90,
    SEND_POS        = 0.005, SEND_ANG = 0.5, SEND_SCALE = 0.04, SEND_ALPHA = 0.07,

    -- sound: 6 hidden synthesizers
    SOUND_ON        = true,
    SOUND_VOLUME    = 1.0,
    NOTE_MIN        = 0.05,
    SYNTH_INPUTS    = { "synth", "synth2", "synth3", "synth4", "synth5", "synth6" },
    WAVE = { sine = 0, square = 1, triangle = 2, noise = 3 },
    -- { seconds, wave, start pitch, pitch change per second, lowest, highest, wobble, wobble speed,
    --   volume, fade-in, hold, fade-out }      (pitch: A4 = 1)
    CUE = {
        whoosh   = { 0.20, "noise",    0.60, 2.0,   0.50, 1.20, 0,    0,  60, 0.02,  0.05, 0.12 },
        stab     = { 0.14, "noise",    1.10, -3.5,  0.40, 1.20, 0,    0,  85, 0.002, 0.04, 0.09 },
        squelch  = { 0.32, "noise",    0.40, -0.5,  0.20, 0.50, 0.15, 21, 75, 0.01,  0.12, 0.18 },
        tear     = { 0.60, "noise",    0.80, -0.6,  0.30, 0.90, 0.20, 17, 80, 0.03,  0.35, 0.22 },
        crack    = { 0.12, "square",   1.80, -6.0,  0.50, 1.90, 0,    0,  80, 0.002, 0.02, 0.09 },
        crunch   = { 0.16, "noise",    1.30, -3.0,  0.40, 1.40, 0,    0,  80, 0.002, 0.04, 0.11 },
        snap     = { 0.10, "square",   2.20, -9.0,  0.60, 2.30, 0,    0,  75, 0.002, 0.02, 0.07 },
        punch    = { 0.30, "sine",     0.42, -0.9,  0.08, 0.45, 0,    0,  100, 0.003, 0.06, 0.22 },
        pop      = { 0.22, "sine",     0.50, 4.0,   0.40, 1.60, 0,    0,  80, 0.003, 0.05, 0.14 },
        thud     = { 0.35, "sine",     0.30, -0.45, 0.08, 0.34, 0,    0,  95, 0.005, 0.08, 0.25 },
        hurt     = { 0.35, "triangle", 0.40, -0.6,  0.16, 0.45, 0.04, 30, 70, 0.01,  0.10, 0.22 },
        groan    = { 0.90, "triangle", 0.26, -0.08, 0.16, 0.30, 0.03, 9,  60, 0.08,  0.45, 0.35 },
        enter    = { 0.70, "sine",     0.20, 0.9,   0.15, 0.90, 0.12, 14, 65, 0.05,  0.35, 0.25 },
        step     = { 0.07, "noise",    0.30, -1.0,  0.18, 0.35, 0,    0,  35, 0.002, 0.02, 0.04 },
        jab      = { 0.09, "noise",    0.90, -5.0,  0.30, 1.00, 0,    0,  85, 0.002, 0.02, 0.06 },
    },
    CUE_JITTER   = 0.08,
    CUE_STAB     = { "whoosh", "stab" },
    CUE_TEAR     = { "tear", "squelch" },
    CUE_WRAP     = { "snap", "squelch" },
    CUE_PUNCH    = { "punch", "crunch", "crack" },
    CUE_JAB      = { "jab" },
    CUE_CLAW     = { "crunch", "squelch" },
    CUE_POP      = { "pop", "squelch" },
    CUE_HURT     = { "hurt" },
    CUE_DIE      = { "thud", "groan" },
    CUE_ENTER    = { "enter", "squelch" },
    CUE_STEP     = { "step" },

    -- sprite carriers in the save, found by their sorting order (orders step by 10)
    ORD_HANDB = 27000, ORD_FOREB = 27010, ORD_UARMB = 27020, ORD_FOOTB = 27030, ORD_SHINB = 27040,
    ORD_THIGHB = 27050, ORD_WAIST = 27060, ORD_MIDDLE = 27070, ORD_FOOTF = 27080, ORD_SHINF = 27090,
    ORD_THIGHF = 27100, ORD_TORSO = 27110, ORD_NECK = 27120, ORD_HEAD = 27130,
    ORD_UARMF = 27150, ORD_FOREF = 27160, ORD_HANDF = 27170,
    -- effects: { kind, picture, first sorting order, how many }
    FX = {
        { k = "dust",   tex = "dust",   o = 27500, n = 10 },
        { k = "ghost",  tex = "v11",    o = 27700, n = 14 },     -- fist after-images in a barrage (your hand picture)
        { k = "brain",  tex = "brain",  o = 27900, n = 3 },
        { k = "blood1", tex = "blood1", o = 28000, n = 5 },
        { k = "blood2", tex = "blood2", o = 28100, n = 5 },
        { k = "blood3", tex = "blood3", o = 28200, n = 5 },
        { k = "blood4", tex = "blood4", o = 28300, n = 5 },
    },
    -- pixel size of each texture
    TEX = { v01 = { 33, 49 }, v02 = { 15, 15 }, v03 = { 40, 42 }, v04 = { 25, 27 }, v05 = { 30, 29 },
            v06 = { 33, 55 }, v07 = { 47, 96 }, v08 = { 40, 30 }, v09 = { 26, 48 }, v10 = { 38, 86 },
            v11 = { 50, 68 }, brain = { 16, 9 }, dust = { 48, 40 }, blood1 = { 77, 77 },
            blood2 = { 77, 79 }, blood3 = { 87, 78 }, blood4 = { 77, 89 } },
    CARRIER_SCAN_PER_TICK = 12,

    EXPOSE_STATE = false,
}
