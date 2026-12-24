--[[
  SCP-3008 (the endless furniture store) for the Melon Sandbox Lua Chip
  Based on "SCP-3008" by Mortos, from the SCP Wiki (https://scpwiki.com/scp-3008),
  licensed CC BY-SA 3.0. This adaptation is shared under the same licence.
  All the pictures are original (no real store's name, logo or products).

  AN ENDLESS FURNITURE STORE
    * Behind everything the chip draws a store that never ends: rows of bookcases, giant stock
      shelves, beds, sofas, tables and wardrobes, ceiling lamps and overhead signs that name the
      sections ("EXCHANGE AND RETURNS", "PICKUP", "CHECKOUTS", "TROLLEYS", "AISLE 630", ...).
      Wherever the camera goes, more store appears. Each morning the layout is different.
    * DAY: the lights are on. NIGHT: the lights go out with a loud electrical THUNK and it goes dark.
      A chime plays shortly before closing time. The store has no weather and no other way to tell
      the time.

  THE STAFF (SCP-3008-2)
    * Faceless people in a yellow shirt and blue trousers, every one with different, wrong
      proportions: too tall or too short, long arms, short legs, huge hands.
    * They come at NIGHT. They run at any living thing they find "like rabid dogs", politely asking it
      to leave the store, grab its head and pull it off. Then they go for the next one.
    * They do not bleed. Hit hard enough (a fast object, an explosion, a blade) they go down like a
      normal person, and their bodies stay: they never rot. Dead staff draw MORE staff the next night,
      and every night more of them come.
    * At dawn they are gone. (DAY STAFF button: the wiki's version, where by day they wander the aisles
      ignoring everyone, and only fight back if attacked.)

  Buttons:  LIGHTS  DAY STAFF  RESET
    LIGHTS     closes the store now (or opens it again in the morning)
    DAY STAFF  on: staff wander the store by day too, peaceful unless attacked (as the wiki describes)
    RESET      morning, no staff, no bodies, a new store layout

  How it is built (methods learned from the SCP-049 / SCP-096 / Roach Emperor saves):
    * everything is drawn with sprite carriers (hidden one-part objects in the save, found by their
      sorting order); the store sits behind the melons, the staff in front of them
    * every staff member walks on its own invisible block (a hidden crate) with planted-foot steps
    * a hidden Living trigger lists the living things; each staff member carries a hidden trigger that
      lists what touches it (that is how it knows it was hit)
    * a head is pulled off by yanking it while the body is pushed the other way, until the game's joint
      breaks; parts are never deleted
    * hidden synthesizers make the sounds
]]

local CONFIG = {
    -- THE DAY: seconds of light and of darkness (the store's clock)
    DAY_TIME        = 150,
    NIGHT_TIME      = 120,
    START_AT        = 105,              -- the clock when the save loads (the store closes at DAY_TIME)
    CHIME_BEFORE    = 12,               -- the closing chime plays this many seconds before the lights go out
    NIGHT_DARK      = 0.92,             -- how dark the night is outside the small patch you can still see (0..1)
    NIGHT_SIZE      = { 170, 102 },     -- the darkness picture (metres); it follows the camera
    DAWN_FADE       = 2.5,              -- seconds the darkness takes to lift
    LAMP_CASCADE    = 1.8,              -- at dawn the lamps come on from the middle outwards over this many seconds
    RESHUFFLE       = true,             -- the store's layout changes every morning

    -- THE STORE (metres)
    VIEW            = 26,               -- the store is drawn this far either side of the camera
    SLOT            = 3.0,              -- one piece of furniture per slot
    SECTION         = 39,               -- a section of the store (bookcases, beds, ...) is this long
    LAMP_GAP        = 4.5,
    LAMP_HEIGHT     = 8.2,              -- the lamps hang this high above the floor
    SIGN_HEIGHT     = 6.0,
    PILLAR_GAP      = 19.5,
    WALL_TILE       = { 10, 14 },       -- one tile of the back wall
    EMPTY_SLOTS     = 0.18,             -- share of slots left empty (aisles)
    SIZES = { bookcase = { 1.6, 2.4 }, rack = { 5.6, 6.2 }, bed = { 2.3, 0.96 }, sofa = { 2.2, 1.0 },
              table = { 1.9, 0.97 }, wardrobe = { 1.8, 2.5 }, boxes = { 1.5, 1.29 },
              lamp = { 1.0, 1.5 }, cone = { 4.4, 7.0 }, sign = { 6.0, 1.8 }, pillar = { 0.6, 14 } },
    PROBE_INPUT     = "probe",          -- a hidden block that finds the floor under the camera
    PROBE_SIZE      = { 0.40, 0.14 },

    -- THE STAFF
    STAFF_COUNT     = 6,                -- most staff at once (one puppet each in the save)
    FIRST_NIGHT     = 4,                -- staff that come on the first night...
    NIGHT_GROWTH    = 2,                -- ...and this many more every night after ("the attacks got worse")
    CORPSE_PULL     = 0.5,              -- each dead staff body near the camera brings this many more
    MAX_PER_NIGHT   = 30,               -- most staff in one night ("20 or 30 of them")
    ARRIVE_EVERY    = { 2.5, 6.0 },     -- seconds between two of them coming out of the aisles
    SPAWN_DIST      = 17,               -- they come from this far left or right of the camera, out of sight
    DAY_STAFF       = false,            -- false: staff only at night; true: they wander by day too (the wiki)
    DAY_COUNT       = 3,                -- how many wander by day when DAY STAFF is on
    STAFF_HP        = 100,
    RUN_SPEED       = { 3.8, 5.2 },     -- metres per second when they charge
    WALK_SPEED      = { 0.7, 1.1 },     -- when they wander by day
    LEAVE_SPEED     = 2.6,              -- at dawn they walk off into the aisles
    ACCEL           = 0.16,
    HOP_SPEED       = 6.5,              -- when something blocks them they hop over it
    -- the wrong proportions: each one gets a random value in each range
    PROP = { height = { 0.82, 1.28 }, legs = { 0.62, 1.22 }, arms = { 0.85, 1.75 }, head = { 0.72, 1.35 },
             hands = { 1.0, 1.9 }, torso = { 0.85, 1.35 }, width = { 0.8, 1.25 } },
    -- body pieces at height 1 (metres): width, length
    HEAD_SIZE = { 0.34, 0.40 }, TORSO_SIZE = { 0.44, 0.64 }, HIPS_SIZE = { 0.44, 0.26 },
    UARM_SIZE = { 0.14, 0.36 }, FARM_SIZE = { 0.17, 0.46 }, THIGH_SIZE = { 0.19, 0.44 },
    SHIN_SIZE = { 0.15, 0.46 }, FOOT_SIZE = { 0.31, 0.12 },
    FAR_SHADE       = 0.68,
    STEP_CYCLE      = 1.35,             -- metres per full step cycle at height 1
    STANCE          = 0.55,
    STEP_LIFT       = 0.16,
    STEP_BOB        = 0.04,
    WALKER_SIZE     = { 0.55, 0.30 },   -- the invisible block each one walks on
    TRIG_HIT        = { 1.1, 2.3 },     -- the trigger each one carries (what touches it)

    -- THE ATTACK: they grab the head and pull it off
    REACH_K         = 0.88,             -- they grab when the head is within this share of their arm's reach
    STOP_DIST       = 0.45,             -- how close they stand to the one they grab
    TEAR_SPEED      = 15,               -- how hard the head is yanked (higher = comes off sooner)
    TEAR_LIFT       = 0.55,             -- they lift the head up as they pull
    TEAR_TIME       = 3.0,              -- seconds before they pull harder...
    TEAR_HARDER     = 1.7,              -- ...this many times harder
    TEAR_GIVE_UP    = 7.0,              -- if the head still holds after this long, the body is finished off anyway
    TEAR_DAMAGE     = 25,               -- per second, to the head while they pull
    HOLD_HEAD       = 1.2,              -- seconds they hold the head up before dropping it
    TARGET_SHARE    = 2,                -- at most this many staff on one victim
    SPEAK_EVERY     = { 5, 10 },        -- seconds between two of their polite announcements
    BUBBLE_TIME     = 2.4,

    -- HURTING THEM
    HIT_SPEED       = 7,                -- something touching them faster than this hurts them...
    HIT_DAMAGE      = 6,                -- ...this much per m/s above HIT_SPEED
    KICK_SPEED      = 6,                -- a sudden kick to their block (explosion, bullet, crash) over this...
    KICK_DAMAGE     = 7,                -- ...hurts this much per m/s above KICK_SPEED
    BLADE_SPEED     = 1.5,              -- a blade touching them faster than this...
    BLADE_DAMAGE    = 100,              -- ...does this ("they go down like a normal person once stabbed")
    BLADE_WORDS     = { "knife", "sword", "blade", "axe", "spear", "katana", "machete", "dagger", "bayonet",
                        "saber", "sabre", "scythe", "cleaver", "pike", "halberd" },
    CORPSE_MAX      = 12,               -- bodies drawn at once (the oldest is reused after that)
    FALL_TIME       = 0.55,

    -- colours (red, green, blue)
    SKIN            = { 0.87, 0.77, 0.69 },
    LAMP_OFF        = { 0.28, 0.28, 0.32 },

    -- tracking
    TRIG_LIVING     = { 80, 30 },
    SCAN_EVERY      = 0.25,
    TRIG_LIST_MAX   = 400,
    MAX_ROOTS       = 40,
    MAX_PARTS       = 24,
    HEAD_WORDS      = { "head" },
    BODY_WORDS      = { "upperbody", "upper body", "torso", "chest", "body" },
    NOT_LIVING_KEYWORDS = { "chip", "synth", "controller", "trigger", "lamp", "sensor" },

    -- blood (the victims bleed; the staff never do)
    BLOOD_ON        = true,
    BLOOD_SIZE      = 0.5,
    BLOOD_LIFE      = 0.7,
    BLOOD_GROW      = 0.7,
    BLOOD_SPEED     = { 0.6, 2.6 },

    -- work limit per tick: the staff always run; effects and the store use what is left
    CALL_BUDGET     = 120,
    SEND_POS        = 0.008, SEND_ANG = 0.9, SEND_SCALE = 0.04, SEND_ALPHA = 0.06,

    -- buttons (the names on the panel)
    PAD_INPUT       = "pad",
    BUTTON_NAMES = { lights = "LIGHTS", daystaff = "DAY STAFF", reset = "RESET" },
    BUTTON_ORDER = { "lights", "daystaff", "reset" },

    -- sound: 8 hidden synthesizers
    SOUND_ON        = true,
    SOUND_VOLUME    = 1.0,
    NOTE_MIN        = 0.05,
    SYNTH_INPUTS = { "synth", "synth2", "synth3", "synth4", "synth5", "synth6", "synth7", "synth8" },
    WAVE = { sine = 0, square = 1, triangle = 2, noise = 3 },
    -- { seconds, wave, start pitch, pitch change per second, lowest, highest, wobble, wobble speed,
    --   volume, fade-in seconds, hold seconds, fade-out seconds }      (pitch: A4 = 1)
    CUE = {
        thunk    = { 0.55, "square",   0.12, -0.05, 0.06, 0.14, 0.01, 30, 100, 0.002, 0.10, 0.42 },
        thunk2   = { 0.40, "noise",    0.35, -0.60, 0.06, 0.40, 0,    0,  100, 0.002, 0.06, 0.32 },
        thunk3   = { 0.70, "triangle", 0.09, -0.02, 0.06, 0.10, 0,    0,  100, 0.002, 0.15, 0.50 },
        hum      = { 2.60, "square",   0.26, 0.00,  0.25, 0.27, 0.004, 50, 34, 0.60,  1.00, 1.00 },
        ding     = { 1.10, "sine",     1.68, 0.00,  1.60, 1.70, 0.004, 5, 80, 0.01,  0.20, 0.85 },
        dong     = { 1.40, "sine",     1.26, 0.00,  1.20, 1.30, 0.004, 5, 80, 0.01,  0.25, 1.10 },
        step     = { 0.08, "triangle", 0.30, -1.20, 0.12, 0.32, 0,    0,  55, 0.003, 0.01, 0.06 },
        voice    = { 0.90, "square",   0.46, 0.00,  0.40, 0.52, 0.05, 7,  40, 0.05,  0.65, 0.20 },
        voice2   = { 0.90, "triangle", 0.62, -0.05, 0.50, 0.66, 0.06, 9,  40, 0.05,  0.65, 0.20 },
        crunch   = { 0.30, "noise",    0.90, -2.40, 0.25, 1.00, 0,    0,  95, 0.004, 0.06, 0.22 },
        snap     = { 0.16, "triangle", 0.70, -2.50, 0.12, 0.75, 0,    0,  95, 0.003, 0.03, 0.12 },
        pop      = { 0.25, "sine",     0.40, -1.20, 0.12, 0.42, 0,    0,  90, 0.004, 0.05, 0.18 },
        thud     = { 0.45, "triangle", 0.20, -0.25, 0.08, 0.22, 0,    0,  100, 0.004, 0.08, 0.35 },
        hit      = { 0.14, "noise",    0.70, -3.00, 0.20, 0.75, 0,    0,  80, 0.003, 0.02, 0.10 },
    },
    CUE_JITTER   = 0.05,
    CUE_THUNK    = { "thunk", "thunk2", "thunk3" },
    CUE_LIGHTS   = { "hum", "ding" },
    CUE_CHIME    = { "ding" },
    CUE_CHIME2   = { "dong" },
    CUE_STEP     = { "step" },
    CUE_SPEAK    = { "voice", "voice2" },
    CUE_GRAB     = { "hit", "snap" },
    CUE_TEAR     = { "crunch", "snap", "pop" },
    CUE_HURT     = { "hit" },
    CUE_DIE      = { "thud", "hit" },

    -- sprite carriers in the save, found by their sorting order (orders step by 10).
    -- The store has NEGATIVE orders so it is drawn behind the melons; the staff and effects in front.
    ORD_WALL = -30000, N_WALL = 7, ORD_PILLAR = -29800, N_PILLAR = 4, ORD_CONE = -29700, N_CONE = 13,
    ORD_RACK = -29500, N_RACK = 8, ORD_BOOKCASE = -29400, N_BOOKCASE = 18, ORD_WARDROBE = -29200, N_WARDROBE = 10,
    ORD_BED = -29000, N_BED = 10, ORD_SOFA = -28800, N_SOFA = 10, ORD_TABLE = -28600, N_TABLE = 10,
    ORD_BOXES = -28400, N_BOXES = 10, ORD_LAMP = -28200, N_LAMP = 13,
    ORD_SIGN1 = -28000, N_SIGN1 = 2, ORD_SIGN2 = -27980, N_SIGN2 = 2, ORD_SIGN3 = -27960, N_SIGN3 = 2,
    ORD_SIGN4 = -27940, N_SIGN4 = 2, ORD_SIGN5 = -27920, N_SIGN5 = 2, ORD_SIGN6 = -27900, N_SIGN6 = 2,
    ORD_SIGN7 = -27880, N_SIGN7 = 2, ORD_SIGN8 = -27860, N_SIGN8 = 2, ORD_SIGN9 = -27840, N_SIGN9 = 2,
    ORD_SIGN10 = -27820, N_SIGN10 = 2,
    ORD_CORPSE = -20000, N_CORPSE = 12,
    -- the staff: far limbs, then the body, then near limbs (one of each per staff member)
    ORD_FARMB = 20000, N_FARMB = 6, ORD_UARMB = 20100, N_UARMB = 6,
    ORD_THIGHB = 20200, N_THIGHB = 6, ORD_SHINB = 20300, N_SHINB = 6, ORD_FOOTB = 20400, N_FOOTB = 6,
    ORD_HIPS = 20500, N_HIPS = 6, ORD_TORSO = 20600, N_TORSO = 6, ORD_HEAD = 20700, N_HEAD = 6,
    ORD_THIGHF = 20800, N_THIGHF = 6, ORD_SHINF = 20900, N_SHINF = 6, ORD_FOOTF = 21000, N_FOOTF = 6,
    ORD_UARMF = 21100, N_UARMF = 6, ORD_FARMF = 21200, N_FARMF = 6,
    ORD_DUST = 26000, N_DUST = 14, ORD_SPARK = 26200, N_SPARK = 8, ORD_RING = 26300, N_RING = 4,
    ORD_SHARD = 26400, N_SHARD = 10,
    ORD_BLOOD1 = 26600, N_BLOOD1 = 3, ORD_BLOOD2 = 26700, N_BLOOD2 = 3,
    ORD_BLOOD3 = 26800, N_BLOOD3 = 3, ORD_BLOOD4 = 26900, N_BLOOD4 = 3,
    ORD_NIGHT = 30000, N_NIGHT = 1,
    ORD_BUBBLE1 = 31000, N_BUBBLE1 = 2, ORD_BUBBLE2 = 31100, N_BUBBLE2 = 2,
    ORD_BUBBLE3 = 31200, N_BUBBLE3 = 2, ORD_BUBBLE4 = 31300, N_BUBBLE4 = 2,
    TEX_PX = { wall = { 320, 448 }, pillar = { 24, 448 }, cone = { 128, 192 }, rack = { 200, 220 },
               bookcase = { 80, 120 }, wardrobe = { 80, 110 }, bed = { 120, 50 }, sofa = { 110, 50 },
               table = { 90, 46 }, boxes = { 70, 60 }, lamp = { 40, 60 },
               sign1 = { 300, 90 }, sign2 = { 300, 90 }, sign3 = { 300, 90 }, sign4 = { 300, 90 }, sign5 = { 300, 90 },
               sign6 = { 300, 90 }, sign7 = { 300, 90 }, sign8 = { 300, 90 }, sign9 = { 300, 90 }, sign10 = { 300, 90 },
               corpse = { 200, 56 },
               farmB = { 22, 60 }, farmF = { 22, 60 }, uarmB = { 18, 48 }, uarmF = { 18, 48 },
               thighB = { 22, 52 }, thighF = { 22, 52 }, shinB = { 18, 56 }, shinF = { 18, 56 },
               footB = { 34, 14 }, footF = { 34, 14 }, hips = { 48, 28 }, torso = { 48, 80 }, head = { 40, 48 },
               dust = { 48, 40 }, spark = { 48, 48 }, ring = { 128, 128 }, shard = { 20, 20 },
               blood1 = { 77, 77 }, blood2 = { 77, 79 }, blood3 = { 87, 78 }, blood4 = { 77, 89 },
               night = { 400, 240 },
               bubble1 = { 335, 63 }, bubble2 = { 358, 68 }, bubble3 = { 370, 63 }, bubble4 = { 369, 68 } },
    BUBBLE_TAIL = 16,                   -- pixels of the bubble picture below its box (the pointer)
    CARRIER_SCAN_PER_TICK = 150,

    DEBUG = false,
    EXPOSE_STATE = false,
}
