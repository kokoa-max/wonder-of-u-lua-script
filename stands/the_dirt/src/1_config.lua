--[[
  STAND TEMPLATE for the Melon Sandbox Lua Chip
  The base every new stand is built on. What every stand gets:
    - a drawn body (14 sprite parts) that floats behind its own melon user and turns with it;
      without a user it walks on the floor on an invisible block, like the SCP saves
    - STAND (out / away), AUTO (fights by itself), RESET, a MOVE joystick
    - ATTACK (jab combo + heavy punch) and BARRAGE (the held beatdown with real blows)
    - an AI that guards its user, chases, attacks and uses your powers by "role"
    - blood, hit kanji, dust, sparks, rings, camera shake and synthesizer sounds
  To make a new stand you only edit:
    1. NAME and the colours below
    2. BUTTON_ORDER below (which buttons, in which order)
    3. 7_powers.lua: which ready-made powers it has, and its own new powers
    4. the pictures in textures/ (body parts s_*.png, button icons in textures/buttons/)
  Every system runs in its own pcall and every tick has a work limit.
]]

local CONFIG = {
    NAME            = "The Gold", -- shown in the console; the save's name comes from the builder
    -- the stand's look
    STAND_ALPHA     = 0.95,             -- 1 = solid, lower = more ghostly
    BACK_SHADE      = 0.70,             -- the far arm and leg are drawn this much darker
    STAND_SIZE      = 1.0,              -- 1 = about 1.9 m tall
    -- the stand's skeleton in metres at STAND_SIZE 1, chest centre = (0, 0), facing right
    -- {x, y, width, height} for the trunk and head; limbs: length and width
    BODY = {
        head  = { 0, 0.37, 0.52, 0.52 }, chest = { 0, 0, 0.46, 0.30 },
        mid   = { 0, -0.20, 0.40, 0.25 }, low  = { 0, -0.39, 0.42, 0.25 },
        shoulder = { 0, 0.08 }, hip = { 0, -0.45 }, backShift = -0.05,
        uarm  = { 0.34, 0.15 }, farm = { 0.44, 0.16 },        -- the forearm includes the fist
        thigh = { 0.34, 0.19 }, shin = { 0.34, 0.16 }, foot = { 0.32, 0.15 },
    },

    -- the walker: one invisible solid block that stands on the floor; the drawn body follows it
    WALKER_INPUT    = "walker",
    WALKER_SIZE     = { 0.40, 0.50 },   -- metres
    SPAWN_OFFSET    = { 0.0, 1.0 },     -- where it appears, from the camera's centre

    -- its user: a melon it floats behind and fights for (like a stand). If the melon is gone,
    -- the stand walks and fights on its own.
    FOLLOW_USER     = true,
    MELON_ALIAS     = "living_melon",   -- what it spawns as its user
    USER_SPAWN      = { -1.2, 1.5 },    -- where the user appears, from the camera's centre
    USER_SPAWN_TRIES = 3,
    USER_SPAWN_RETRY = 4,               -- seconds to wait for the game before asking again
    FOLLOW_OFFSET   = { 0.75, 0.55 },   -- behind the user and above its chest (metres)
    FOLLOW_SPEED    = 0.2,              -- how quickly it glides to its place (0..1 per frame)
    FLOAT_BOB       = 0.07,             -- how much it bobs while floating
    FOLLOW_ENGAGE   = 3.8,                -- it fights things this close to its user
    LEASH           = 3,                -- the furthest it goes from its user
    HOP_HOLD        = 2.5,              -- after a hop it stays there this long, then glides back
    FALL_LIMIT      = 400,              -- further than this from the camera: it is brought back

    -- walking and looking
    WALK_SPEED      = 2.0,
    RUN_SPEED       = 3.4,              -- when the target is far
    ACCEL           = 0.25,
    STRIDE          = 0.55,             -- metres per step (sets how fast the legs move)
    HEAD_TURN       = 26,               -- degrees the head turns up or down toward its target
    LOOK_RANGE      = 14,

    -- the stick and AUTO
    AUTO_START      = true,
    JOY_NAME        = "MOVE",
    JOY_DEAD        = 0.2,
    JOY_HOLD        = 1.5,              -- after you let go of the stick, AUTO waits this long

    -- fighting by itself
    ENGAGE_RANGE    = 14,               -- goes after living things this close
    ATTACK_DIST     = 1.05,             -- stops this far from the target's body and punches
    CHASE_FAR       = 8,                -- a target further than this: the AI may use a "chase" power
    CHASE_HIGH      = 2.2,              -- ...or one this far above or below it
    WANDER          = true,             -- strolls about when there is nothing to fight
    POSE_AFTER      = 6,                -- seconds standing still before it strikes a pose
    POSE_TIME       = 2.4,
    THREAT_RANGE    = 3.5,              -- something rushing at it from this close...
    THREAT_SPEED    = 7,                -- ...this fast makes it guard (or hop away)

    -- ATTACK: the jab combo
    JAB_TIME        = 0.26,
    JAB_REACH       = 1.25,
    JAB_DAMAGE      = 9,
    JAB_PUSH        = 4,
    COMBO_LEN       = 3,
    COMBO_PAUSE     = 0.35,
    -- every third combo ends with the HEAVY PUNCH
    HEAVY_WIND      = 0.4,
    HEAVY_STRIKE    = 0.12,
    HEAVY_RANGE     = 2.2,
    HEAVY_DAMAGE    = 60,               -- to the part it hits
    HEAVY_SPLASH    = 15,               -- to every other part of the target
    HEAVY_LAUNCH    = { 24, 9 },        -- sideways, up
    HEAVY_COOLDOWN  = 2.0,

    -- BARRAGE
    BARRAGE_TIME    = 2.6,
    BARRAGE_RATE    = 9,                -- punches per second per arm
    BARRAGE_HIT_EVERY = 0.075,          -- one punch lands this often, each with its own sound
    BARRAGE_RANGE   = 1.9,
    BARRAGE_HEIGHT  = 1.5,
    BARRAGE_DAMAGE  = 7,
    BARRAGE_PUSH    = 4.5,
    BARRAGE_CATCH   = 2.6,              -- catches an enemy this close and holds it up in front
    HOLD_DIST       = 1.15,
    HOLD_PULL       = 10,
    HOLD_MAX_SPEED  = 14,
    HOLD_KEEP       = 0.12,
    BARRAGE_KICK    = { 6, 10 },
    FLAIL_UPDOWN    = 5,
    LIMB_DAMP       = 0.55,
    TRUNK_KICK      = 1.5,
    TRUNK_SHARE     = 0.2,
    HEAVY_EVERY     = 4,
    HEAVY_HIT_DAMAGE = 12,
    RECOIL          = 0.22,
    BARRAGE_FINISH  = { 22, 9 },
    FINISH_DAMAGE   = 25,
    BARRAGE_COOLDOWN = 5,
    FISTS_PER_SEC   = 40,

    -- camera shake on big hits (false = never touch the camera)
    SHAKE_ON        = true,
    SHAKE_HIT       = 0.06,
    SHAKE_FINISH    = 0.22,
    SHAKE_TIME      = 0.12,

    -- real blunt hits: hidden solid blocks thrown into the victim (the method of the SCP-106 save)
    STRIKE_ON       = true,
    STRIKE_SPEED    = 22,
    STRIKE_SIZE     = 0.24,
    STRIKE_FROM     = 0.45,
    STRIKE_TIME     = 0.07,
    STRIKE_INPUTS   = { "striker1", "striker2", "striker3", "striker4" },

    -- DIMENSION HOP
    HOP_OPEN        = 0.35,             -- sinking into the rift
    HOP_GONE        = 0.30,             -- between worlds
    HOP_EMERGE      = 0.35,             -- stepping out of the other rift
    HOP_DIST        = 7,                -- with no target: this far ahead
    HOP_RANGE       = 20,               -- hops to a target this close
    HOP_BEHIND      = 1.0,              -- comes out this far behind the target
    HOP_COOLDOWN    = 2.0,

    -- PARALLEL COPY
    COPY_RANGE      = 9,
    COPY_COOLDOWN   = 6,
    ECHO_TIME       = 9,                -- the copy of the stand fights this long, then goes home
    ECHO_EVERY      = 0.42,             -- one punch this often
    ECHO_DAMAGE     = 8,
    ECHO_PUSH       = 5,                -- toward the real stand: the target is caught between the two
    ECHO_ALPHA      = 0.62,
    ECHO_TINT       = { 1.0, 0.42, 0.95 },
    ECHO_SPEED      = 3.2,
    OBJ_TINT        = { 0.78, 0.38, 1.0, 0.8 },      -- the copied object: violet and see-through
    OBJ_MAX_SIZE    = 4.0,              -- metres: bigger things cannot be copied
    OBJ_MAX_PARTS   = 8,
    OBJ_SPEED       = 13,               -- the copy is thrown at the original this fast
    CRUMBLE_DIST    = 0.85,             -- when the two are this close, both crumble away
    OBJ_TIMEOUT     = 3.0,
    NEVER_COPY      = { "ground", "floor", "terrain", "map", "wall", "chip", "lua", "trigger", "synth",
                        "controller", "sensor", "lamp", "button", "wire" },

    -- PHASE GUARD
    GUARD_TIME      = 2.5,
    GUARD_RADIUS    = 2.0,
    GUARD_PUSH      = 12,
    GUARD_COOLDOWN  = 4,

    -- GOLDEN VEIL
    VEIL_TIME       = 15,
    VEIL_RADIUS     = 2.6,
    VEIL_PUSH       = 14,
    VEIL_DAMAGE     = 25,               -- health per second to living parts inside the barrier
    VEIL_POWER      = 2.0,              -- its punches do this much more damage
    VEIL_COOLDOWN   = 10,
    VEIL_TINT       = { 1.3, 1.08, 0.45 },
    VEIL_ORBS       = 10,

    -- colours of the effects (red, green, blue)
    -- the stand's three effect colours (red, green, blue from 0 to 1). The names are only labels:
    -- PURPLE = main colour (rifts, motes), PINK = second colour (AUTO ring, copy), GOLD = third (veil, flashes)
    PURPLE          = { 0.62, 0.22, 1.0 },
    PINK            = { 1.0, 0.36, 0.82 },
    GOLD            = { 1.0, 0.82, 0.22 },

    -- blood
    BLOOD_ON        = true,
    BLOOD_SIZE      = 0.5,
    BLOOD_LIFE      = 0.6,
    BLOOD_GROW      = 0.6,
    BLOOD_SPEED     = { 0.6, 2.4 },

    -- one of your 5 brush-stroke kanji pops up at every hit (textures/kanji1..5.png)
    KANJI_ON        = true,
    KANJI_SIZE      = 0.6,
    KANJI_LIFE      = 0.4,
    KANJI_POP       = 0.7,
    KANJI_RISE      = 0.8,

    -- tracking (two hidden Triggers, the method of the SCP saves)
    TRIG_LIVING     = { 50, 20 },
    TRIG_ALL        = { 14, 8 },
    SCAN_EVERY      = 0.25,
    NEAR_EVERY      = 0.1,              -- how often it looks at what is right around it
    NEAR_MAX        = 30,
    TRIG_LIST_MAX   = 400,
    MAX_ROOTS       = 40,
    MAX_PARTS       = 24,
    NOT_LIVING_KEYWORDS = { "chip", "synth", "controller", "trigger", "lamp", "sensor", "broom", "roach" },
    NEVER_PUSH      = { "ground", "floor", "terrain", "map", "wall", "chip", "lua", "trigger", "synth", "controller" },

    -- work limit per tick: the body, buttons and the current power always run; effects use what is left
    CALL_BUDGET     = 80,
    SEND_POS        = 0.006, SEND_ANG = 0.8, SEND_SCALE = 0.05, SEND_ALPHA = 0.07,

    -- buttons (the names on the panel)
    PAD_INPUT       = "pad",
    -- the buttons, in order (up to 9 fit the panel). stand/auto/reset are built in; every other id
    -- must be a POWER{ id = ... } in 7_powers.lua. Each button's icon: textures/buttons/<id>.png
    BUTTON_ORDER = { "stand", "punch", "heavy", "barrage", "knives", "timestop", "guard", "turn", "reset" },
    BUTTON_NAMES = { stand = "STAND", auto = "AUTO", reset = "RESET" },   -- the rest come from POWER{ label = ... }

    -- sound: 12 hidden synthesizers
    SOUND_ON        = true,
    SOUND_VOLUME    = 1.0,
    NOTE_MIN        = 0.05,
    SYNTH_INPUTS = { "synth", "synth2", "synth3", "synth4", "synth5", "synth6",
                     "synth7", "synth8", "synth9", "synth10", "synth11", "synth12" },
    WAVE = { sine = 0, square = 1, triangle = 2, noise = 3 },
    -- sweep sounds in the style of the SCP-049 save: pitch slides and volume fades, worked out every tick
    -- { seconds, wave, start pitch, pitch change per second, lowest, highest, wobble, wobble speed,
    --   volume, fade-in seconds, hold seconds, fade-out seconds }      (pitch: A4 = 1)
    CUES_ON = true,
    CUE = {
        thud     = { 0.24, "sine",     0.24, -0.72, 0.06, 0.28, 0,    0,  90, 0.006, 0.05, 0.18 },
        strike   = { 0.24, "triangle", 0.56, -1.50, 0.14, 0.64, 0,    0,  86, 0.008, 0.05, 0.18 },
        slap     = { 0.20, "triangle", 0.44, -1.35, 0.12, 0.60, 0,    0,  74, 0.008, 0.04, 0.15 },
        smash    = { 0.34, "triangle", 0.22, -0.52, 0.07, 0.28, 0,    0,  92, 0.008, 0.09, 0.24 },
        crack    = { 0.26, "triangle", 0.72, -1.85, 0.14, 0.78, 0,    0,  88, 0.008, 0.06, 0.19 },
        hurt     = { 0.30, "sine",     0.54, -0.92, 0.16, 0.66, 0,    0,  80, 0.008, 0.07, 0.22 },
        breakup  = { 0.52, "triangle", 0.62, -0.85, 0.14, 0.72, 0.09, 34, 88, 0.01,  0.16, 0.35 },
        erupt    = { 0.96, "triangle", 0.38, -0.28, 0.08, 0.50, 0.05, 24, 100, 0.015, 0.38, 0.56 },
        boom     = { 1.18, "sine",     0.32, -0.22, 0.08, 0.36, 0,    0,  90, 0.04,  0.38, 0.76 },
        whoosh   = { 0.22, "triangle", 0.40, 1.40,  0.30, 0.80, 0,    0,  70, 0.02,  0.05, 0.15 },
        riftOpen = { 0.55, "triangle", 0.30, 1.10,  0.25, 0.95, 0.06, 30, 84, 0.05,  0.15, 0.35 },
        riftClose= { 0.45, "triangle", 0.85, -1.20, 0.20, 0.90, 0.05, 26, 84, 0.01,  0.10, 0.30 },
        riftHum  = { 0.70, "sine",     0.22, 0.05,  0.15, 0.30, 0.04, 9,  76, 0.05,  0.30, 0.30 },
        phase    = { 0.60, "triangle", 0.60, -0.30, 0.30, 0.70, 0.12, 40, 78, 0.02,  0.25, 0.30 },
        veilRise = { 1.00, "triangle", 0.50, 1.00,  0.40, 1.60, 0.05, 20, 88, 0.05,  0.50, 0.40 },
        veilBell = { 0.90, "sine",     1.50, -0.20, 1.20, 1.60, 0,    0,  76, 0.005, 0.20, 0.60 },
        echoCall = { 0.50, "triangle", 0.90, -0.80, 0.40, 1.00, 0.08, 35, 82, 0.02,  0.20, 0.25 },
        crumble  = { 0.40, "triangle", 0.70, -1.50, 0.10, 0.80, 0.10, 50, 92, 0.005, 0.08, 0.30 },
    },
    CUE_JITTER   = 0.08,
    CUE_PUNCH    = { "thud", "strike" },
    CUE_PUNCH2   = { "thud", "slap" },
    CUE_HARD     = { "smash", "crack", "thud", "hurt" },
    CUE_FINISH   = { "boom", "erupt", "breakup", "smash", "hurt" },
    CUE_JAB      = { "whoosh", "thud", "strike" },
    CUE_HEAVY_WIND = { "whoosh", "riftHum" },
    CUE_HEAVY_HIT  = { "boom", "smash", "crack", "hurt" },
    CUE_HOP_OUT  = { "riftOpen", "riftHum" },
    CUE_HOP_IN   = { "riftClose", "thud" },
    CUE_GUARD    = { "phase", "riftHum" },
    CUE_REPEL    = { "slap" },
    CUE_VEIL     = { "veilRise", "veilBell", "riftHum" },
    CUE_VEIL_END = { "riftClose" },
    CUE_COPY     = { "echoCall", "riftOpen" },
    CUE_CRUMBLE  = { "crumble", "smash", "crack" },
    CUE_SUMMON   = { "riftOpen", "veilBell" },
    CUE_BLOCK    = { "slap", "crack" },
    CUE_STAND_HURT = { "hurt", "thud" },
    CUE_CLASH    = { "crack", "smash", "boom" },
    CUE_CLASH_RAPID = { "crack", "strike" },
    CUE_DEATH    = { "riftClose", "breakup", "boom" },

    -- sprite carriers in the save, found by their sorting order (orders step by 10)
    -- rifts behind everything; then the copy's body; then the stand's body, back to front; then effects
    ORD_RIFT = 19000, N_RIFT = 4,
    ORD_UARMB2 = 19600, N_UARMB2 = 1, ORD_FARMB2 = 19610, N_FARMB2 = 1, ORD_THIGHB2 = 19620, N_THIGHB2 = 1,
    ORD_SHINB2 = 19630, N_SHINB2 = 1, ORD_FOOTB2 = 19640, N_FOOTB2 = 1, ORD_LOW2 = 19650, N_LOW2 = 1,
    ORD_MID2 = 19660, N_MID2 = 1, ORD_CHEST2 = 19670, N_CHEST2 = 1, ORD_HEAD2 = 19680, N_HEAD2 = 1,
    ORD_THIGHF2 = 19690, N_THIGHF2 = 1, ORD_SHINF2 = 19700, N_SHINF2 = 1, ORD_FOOTF2 = 19710, N_FOOTF2 = 1,
    ORD_UARMF2 = 19720, N_UARMF2 = 1, ORD_FARMF2 = 19730, N_FARMF2 = 1,
    ORD_UARMB = 20100, N_UARMB = 1, ORD_FARMB = 20110, N_FARMB = 1,
    ORD_THIGHB = 20120, N_THIGHB = 1, ORD_SHINB = 20130, N_SHINB = 1, ORD_FOOTB = 20140, N_FOOTB = 1,
    ORD_LOW = 20200, N_LOW = 1, ORD_MID = 20210, N_MID = 1, ORD_CHEST = 20220, N_CHEST = 1, ORD_HEAD = 20230, N_HEAD = 1,
    ORD_THIGHF = 20300, N_THIGHF = 1, ORD_SHINF = 20310, N_SHINF = 1, ORD_FOOTF = 20320, N_FOOTF = 1,
    ORD_UARMF = 20400, N_UARMF = 1, ORD_FARMF = 20410, N_FARMF = 1,
    ORD_FIST = 21000, N_FIST = 16,
    ORD_RING = 21400, N_RING = 5,
    ORD_DUST = 21600, N_DUST = 12,
    ORD_SPARK = 21800, N_SPARK = 12,
    ORD_BLOOD1 = 22000, N_BLOOD1 = 5,
    ORD_BLOOD2 = 22100, N_BLOOD2 = 5,
    ORD_BLOOD3 = 22200, N_BLOOD3 = 5,
    ORD_BLOOD4 = 22300, N_BLOOD4 = 5,
    ORD_KANJI1 = 22500, N_KANJI1 = 6, ORD_KANJI2 = 22600, N_KANJI2 = 6, ORD_KANJI3 = 22700, N_KANJI3 = 6,
    ORD_KANJI4 = 22800, N_KANJI4 = 6, ORD_KANJI5 = 22900, N_KANJI5 = 6,
    ORD_KNIFE = 21200, N_KNIFE = 14,
    ORD_TINT = 32000, N_TINT = 1,
    ORD_ORB = 23200, N_ORB = 24,
    ORD_SHARD = 23500, N_SHARD = 16,
    TEX_PX = { fist = { 64, 48 }, ring = { 128, 128 }, dust = { 48, 40 }, spark = { 48, 48 },
               blood1 = { 77, 77 }, blood2 = { 77, 79 }, blood3 = { 87, 78 }, blood4 = { 77, 89 },
               kanji1 = { 128, 113 }, kanji2 = { 128, 89 }, kanji3 = { 81, 128 }, kanji4 = { 128, 104 },
               kanji5 = { 111, 128 }, aura = { 64, 96 }, knife = { 64, 16 }, tint = { 16, 16 }, rift = { 40, 128 }, orb = { 32, 32 }, shard = { 20, 20 },
               head = { 40, 40 }, chest = { 36, 24 }, mid = { 32, 20 }, low = { 34, 20 },
               uarmF = { 14, 32 }, uarmB = { 14, 32 }, farmF = { 14, 40 }, farmB = { 14, 40 },
               thighF = { 16, 30 }, thighB = { 16, 30 }, shinF = { 14, 30 }, shinB = { 14, 30 },
               footF = { 26, 12 }, footB = { 26, 12 } },
    CARRIER_SCAN_PER_TICK = 120,

    -- STAND SYSTEM (5_system.lua)
    SUMMON_TIME     = 0.8,              -- seconds to appear (parts fade in from the chest out)
    DISMISS_TIME    = 0.6,              -- seconds to go away
    REVEAL_ORDER    = { chest = 0, mid = 0.05, low = 0.1, head = 0.15, uarmF = 0.2, uarmB = 0.2, thighF = 0.25,
                        thighB = 0.25, farmF = 0.3, farmB = 0.3, shinF = 0.35, shinB = 0.35, footF = 0.4, footB = 0.4 },
    STATE_NAMES     = { jab = "punch", punch = "heavy punch", barrage = "barrage", stab = "stab", hop = "hop", copy = "copy" },
    LOG_STATES      = false,            -- true: every state change is written to the console
    -- targets and flying in
    TARGET_RANGE    = 14,               -- how far from its user TARGET (and a pressed move) looks for a target
    TARGET_COL      = { 1.0, 0.3, 0.3 },
    REACH_MAX       = 3.8,                -- a pressed move flies at most this far from its user
    APPROACH_TIME   = 2.5,              -- seconds it may take to reach the target before the move is dropped
    RETURN_AFTER    = 0.4,              -- seconds after a move before it floats back to its user
    -- the link with its user
    LINK_USER       = true,             -- the stand dies when its user dies or is gone
    LINK_EVERY      = 3,                -- ticks between health checks of its user
    DURABILITY      = 0.8,              -- share of every hit its user really takes (0.6 = 40% tougher)
    GUARD_TAKEN     = 0.25,             -- ...while guarding from the front
    DEATH_AT        = 0.08,             -- its user counts as dead below this share of its full health
    STAND_HITBOX    = { 0.55, 1.1 },    -- half width and half height of the stand's body (metres)
    IMPACT_DAMAGE   = 1.2,              -- damage per m/s when something flies into the stand
    KNOCK_MAX       = 5,                -- its user is never thrown faster than this (m/s)
    KNOCK_MAX_GUARD = 2.5,                -- ...while guarding
    HURT_TINT       = { 1.6, 0.55, 0.55 },
    GUARD_TINT      = { 0.85, 1.0, 1.25 },
    GUARD_COL       = { 0.55, 0.85, 1.0 },
    -- the aura around its user
    AURA_ON         = true,
    AURA_COL        = { 0.95, 0.75, 0.25 },
    AURA_SIZE       = { 1.5, 2.4 },     -- metres
    AURA_DROP       = -0.35,            -- from its user's chest down to the aura's centre
    AURA_ALPHA      = 0.38,
    AURA_WISP_EVERY = 0.12,
    -- clashes with other stands
    CLASH_RANGE     = 2.8,              -- two stands this close, swinging at each other, clash
    CLASH_POWER     = { jab = 1.5, punch = 3.0, stab = 2.2, barrage = 1.0 },
    CLASH_FIRST     = 0.4,              -- bonus for the stand that started its move first
    CLASH_MARGIN    = 0.5,              -- a blow must be this much stronger to win the clash
    CLASH_HOLD      = 0.3,
    CLASH_COL       = { 1.0, 0.95, 0.7 },
    STAGGER_DIST    = 1.0,
    STAND_ROOM      = 0.85,             -- two stands keep at least this far apart
    -- death
    DEATH_TIME      = 1.6,
    DEATH_TINT      = { 0.55, 0.55, 0.6 },
    -- barrage after-images (the "fist" picture): size, where they start and how they spread
    FIST_SIZE       = { 0.62, 0.47 },
    FIST_FROM       = { 0.1, 0.9 },
    FIST_HEIGHT     = -0.1,
    FIST_SPREAD     = 0.65,
    FIST_TILT       = 12,
    ORD_AURA = 23900, N_AURA = 2,

    -- KNIVES
    KNIFE_COUNT     = 7,
    KNIFE_SPREAD    = 26,               -- degrees of the fan
    KNIFE_SPEED     = 24,
    KNIFE_DAMAGE    = 12,
    KNIFE_LIFE      = 1.6,              -- seconds of flight
    KNIFE_STICK     = 4,                -- seconds a knife stays stuck in a body
    KNIFE_SIZE      = { 0.62, 0.16 },
    KNIFE_TS_DIST   = 1.1,              -- in stopped time, a knife flies this far and hangs there
    KNIVES_COOLDOWN = 1.2,
    -- TIME STOP
    TS_TIME         = 5,                -- seconds
    TS_COOLDOWN     = 10,
    TS_TINT         = { 0.55, 0.62, 0.85, 0.38 },
    TS_PER_TICK     = 25,               -- objects frozen per tick (it spreads over a few ticks)
    TS_RESCAN       = 0.5,              -- newcomers are frozen too
    TS_PUSH_MAX     = 22,               -- the most knock-back one part can save up while time is stopped
    NEVER_FREEZE    = { "ground", "floor", "terrain", "map", "wall", "chip", "lua" },
    SND_KNIFE    = { {1,0,"E6","noise",76,0.06}, {2,0.03,"B6","sine",51,0.05}, {1,0.09,"D6","noise",68,0.05} },
    SND_KNIFE_HIT = { {3,0,"G5","triangle",76,0.05} },
    SND_TS_START = { {2,0,"C5","sine",100,0.12}, {2,0.12,"G4","sine",100,0.12}, {2,0.24,"C4","sine",100,0.12},
                     {2,0.36,"G3","sine",100,0.14}, {2,0.5,"C3","sine",100,0.4}, {3,0,"C3","triangle",100,0.9},
                     {1,0.05,"C7","noise",60,0.3} },
    SND_TICK     = { {1,0,"C6","square",37,0.03} },
    SND_TOCK     = { {1,0,"G5","square",37,0.03} },
    SND_TS_END   = { {2,0,"C3","sine",100,0.1}, {2,0.1,"G3","sine",100,0.1}, {2,0.2,"C4","sine",100,0.1},
                     {2,0.3,"G4","sine",100,0.1}, {2,0.4,"C5","sine",100,0.25}, {3,0,"G3","triangle",100,0.5} },
    EXPOSE_STATE = false,
}
