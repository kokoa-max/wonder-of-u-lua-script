--[[
  LASER MELON for the Melon Sandbox Lua Chip
  A green melon with a laser emitter on its face. LASER switches the beam on and off: while it is
  on, a red laser with a yellow and orange glow fires without stopping. It burns through whatever
  it hits first: the thing heats up, glows, sparks, smokes and sheds debris, then bursts and is
  deleted, and the beam goes on to the next thing behind it.

  Buttons on the panel:  LASER  TURN  RESET     + the AIM joystick
    LASER   on: a short charge, then the beam fires until you press LASER again
    TURN    turns the melon's head (and the beam) the other way
    RESET   switches the beam off; if its melon is gone, a new one appears
    AIM     the beam points where you push the stick; let go and it points the way the melon
            faces (it tilts with the melon's head, and turns when the melon walks the other way)

  How it is built (the methods of the SCP-049 / SCP-682 saves):
    * the chip spawns an ordinary living melon and draws your head texture and the emitter over its
      head with sprite carriers (hidden one-part objects in the save, found by their sorting order)
    * two hidden Triggers follow the melon and list everything around it, living or not
    * the beam is checked against those lists: the nearest thing in its path stops it and heats up;
      living parts also lose health. At full heat the thing is deleted (delete, or spawn.destroy)
    * the melon itself, the chip, its panel and its helpers are never hit, and neither is
      anything bigger than MAX_SIZE (the ground, walls)
    * 12 hidden synthesizers make the charge, the hum, the impacts and the blasts
]]

local CONFIG = {
    -- the melon
    MELON_ALIAS     = "living_melon",
    SPAWN_AT        = { 0.0, 1.5 },     -- where it appears, from the camera's centre
    SPAWN_TRIES     = 3,
    SPAWN_RETRY     = 4,                -- seconds to wait for the game before asking again
    HEAD_SCALE      = 1.25,             -- your head texture is drawn this much bigger than the melon's head
    HIDE_REAL_HEAD  = true,             -- hide the melon's own head under your texture
    EYE_AT          = { 0.30, 0.02 },   -- where the beam starts, from the head's middle (fraction of its size)

    -- the laser
    LASER_CHARGE    = 0.45,             -- seconds of charging before it fires
    LASER_RANGE     = 40,               -- metres
    LASER_WIDTH     = 0.9,              -- metres: things this close to the beam's line are hit
    LASER_GLOW      = 2.0,              -- the yellow glow around it (only a look)
    LASER_GROW      = 0.12,             -- seconds for the beam to shoot out to its full length
    LASER_COL       = { 1.0, 0.25, 0.12 },
    GLOW_COL        = { 1.0, 0.85, 0.25 },
    BEAM_FOLLOWS_HEAD = true,           -- without the stick, the beam tilts with the melon's head
    HEAD_TILT_MAX   = 70,               -- but never more than this many degrees
    FACE_FROM_WALK  = 1.2,              -- the melon walking faster than this (m/s) turns it that way
    AIM_SPEED       = 0.35,             -- how quickly the beam follows the stick (0..1 per frame)
    EMITTER_SIZE    = 0.42,             -- metres, the emitter on its face

    -- burning through things
    BURN_TIME       = 0.8,              -- seconds of beam an average object takes to burst
    BURN_LIVING     = 0.45,             -- the same for a living body part
    BURN_SIZE_MIN   = 0.6, BURN_SIZE_MAX = 3.0,   -- bigger objects take longer (times BURN_TIME)
    LIVING_DPS      = 160,              -- health per second a living part loses in the beam
    SHAKE           = 1.6,              -- how hard a burning object jolts (m/s)
    PIERCE          = false,            -- true: the beam goes through everything and burns it all at once
    HOT_MAX         = 12,               -- things followed in the beam's path at once

    -- deleting
    DELETE_LIVING   = true,
    DELETE_OBJECTS  = true,
    DELETE_WHOLE_BODY = false,          -- true: a living thing the beam burns through is erased whole
    MAX_SIZE        = 30,               -- metres: bigger things (the ground, the map) are never hit
    NEVER_DELETE    = { "ground", "terrain", "map", "chip", "lua", "trigger", "synth", "controller",
                        "sensor", "wire", "pad" },
    CHECK_PER_TICK  = 30,               -- how many things it looks at per frame while firing
    DELETE_PER_TICK = 6,                -- how many it deletes per frame (the rest wait a frame)
    DELETE_DELAY    = 0.05,
    LIST_MAX        = 600,

    -- effects (all drawn with the save's sprite carriers; capped so they never lag)
    MOTES_PER_SEC   = 20,               -- energy particles running along the beam
    SPARK_EVERY     = 0.06,             -- sparks at the impact point
    DEBRIS_EVERY    = 0.10,             -- debris flying off a burning thing
    SMOKE_EVERY     = 0.22,             -- smoke rising from it
    SMOKE_COL       = { 0.32, 0.30, 0.30 },
    EMBER_COL       = { 1.0, 0.55, 0.15 },
    FX_HALF         = true,             -- each particle is redrawn every other frame (half the work)

    -- the stick
    JOY_NAME        = "AIM",
    JOY_DEAD        = 0.2,

    -- tracking (two hidden Triggers, the method of the SCP saves): big enough for the whole beam
    TRIG_LIVING     = { 90, 50 },
    TRIG_ALL        = { 90, 50 },
    SCAN_EVERY      = 0.3,
    TRIG_LIST_MAX   = 600,
    MAX_ROOTS       = 40,
    MAX_PARTS       = 24,
    NOT_LIVING_KEYWORDS = { "chip", "synth", "controller", "trigger" },

    -- work limit per tick
    CALL_BUDGET     = 90,               -- the effects stop adding more once a frame has made this many game calls
    SEND_POS        = 0.006, SEND_ANG = 0.8, SEND_SCALE = 0.05, SEND_ALPHA = 0.07,

    -- buttons (the names on the panel)
    PAD_INPUT       = "pad",
    BUTTON_NAMES = { laser = "LASER", turn = "TURN", reset = "RESET" },
    BUTTON_ORDER = { "laser", "turn", "reset" },

    -- effects
    BOLT_COL        = { 1.0, 0.35, 0.25 },
    BLOOD_ON = false, BLOOD_SIZE = 0.5, BLOOD_LIFE = 0.6, BLOOD_GROW = 0.6, BLOOD_SPEED = { 0.6, 2.4 },

    -- sound: 12 hidden synthesizers
    SOUND_ON        = true,
    SOUND_VOLUME    = 1.0,
    NOTE_MIN        = 0.05,
    SYNTH_INPUTS = { "synth", "synth2", "synth3", "synth4", "synth5", "synth6",
                     "synth7", "synth8", "synth9", "synth10", "synth11", "synth12" },
    WAVE = { sine = 0, square = 1, triangle = 2, noise = 3 },
    -- { seconds, wave, start pitch, pitch change per second, lowest, highest, wobble, wobble speed,
    --   volume, fade-in seconds, hold seconds, fade-out seconds }      (pitch: A4 = 1)
    CUES_ON = true,
    CUE = {
        charge   = { 0.50, "sine",     0.35, 3.20,  0.35, 1.90, 0.05, 30, 85, 0.02,  0.40, 0.08 },
        charge2  = { 0.50, "square",   0.18, 1.60,  0.18, 0.95, 0,    0,  60, 0.02,  0.40, 0.08 },
        zapup    = { 0.35, "noise",    0.60, 3.00,  0.60, 2.00, 0.10, 40, 55, 0.05,  0.20, 0.10 },
        blast    = { 0.60, "noise",    0.90, -0.80, 0.30, 1.00, 0,    0,  100, 0.005, 0.20, 0.35 },
        boom     = { 0.80, "sine",     0.32, -0.22, 0.08, 0.36, 0,    0,  95, 0.01,  0.30, 0.45 },
        hum      = { 0.42, "square",   0.24, 0,     0.20, 0.28, 0.03, 22, 80, 0.03,  0.30, 0.09 },
        buzz     = { 0.42, "noise",    1.30, 0,     1.10, 1.50, 0.10, 40, 62, 0.03,  0.30, 0.09 },
        sizzle   = { 0.26, "noise",    2.40, -1.5,  1.20, 2.60, 0.20, 50, 62, 0.01,  0.12, 0.12 },
        crackle  = { 0.20, "square",   1.50, -4.0,  0.50, 1.60, 0.25, 60, 58, 0.003, 0.05, 0.12 },
        pop      = { 0.30, "triangle", 0.70, -1.80, 0.14, 0.78, 0,    0,  90, 0.006, 0.06, 0.20 },
        crumble  = { 0.45, "noise",    0.60, -1.00, 0.15, 0.70, 0.10, 30, 90, 0.005, 0.10, 0.30 },
        thud     = { 0.50, "sine",     0.28, -0.30, 0.08, 0.30, 0,    0,  95, 0.005, 0.15, 0.30 },
        wind     = { 0.60, "sine",     1.00, -1.50, 0.15, 1.00, 0,    0,  75, 0.01,  0.10, 0.45 },
    },
    CUE_JITTER   = 0.06,
    CUE_CHARGE   = { "charge", "charge2", "zapup" },
    CUE_FIRE     = { "blast", "boom" },
    CUE_HUM      = { "hum", "buzz" },
    CUE_IMPACT   = { "sizzle", "crackle" },
    CUE_DESTROY  = { "pop", "crumble", "thud" },
    CUE_END      = { "wind" },
    HUM_EVERY    = 0.36,
    IMPACT_EVERY = 0.24,

    -- sprite carriers in the save, found by their sorting order (orders step by 10)
    ORD_SMOKE = 24800, N_SMOKE = 8,      -- under the beam
    ORD_BEAM = 25000, N_BEAM = 3,       -- the glow, the beam and its red core
    ORD_MOTE = 25040, N_MOTE = 12,
    ORD_FLARE = 25300, N_FLARE = 4,     -- at the emitter and at the impact point
    ORD_HEAD = 25350, N_HEAD = 1,
    ORD_EMITTER = 25360, N_EMITTER = 1,
    ORD_BURST = 25400, N_BURST = 4,     -- explosions
    ORD_RING = 25500, N_RING = 4,
    ORD_SPARK = 25600, N_SPARK = 8, 
    ORD_SHARD = 25800, N_SHARD = 20,
    TEX_PX = { head = { 22, 20 }, beam = { 32, 64 }, flare = { 64, 64 }, burst = { 64, 64 }, mote = { 16, 16 },
               emitter = { 32, 32 }, ring = { 128, 128 }, spark = { 48, 48 }, shard = { 20, 20 }, smoke = { 48, 40 } },
    CARRIER_SCAN_PER_TICK = 120,

    EXPOSE_STATE = false,
}
