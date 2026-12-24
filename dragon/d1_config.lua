--[[
  STORM DRAGON for the Melon Sandbox Lua Chip
  A flying dragon drawn from your picture (head, body, tail and claws cut from it), steered with a
  joystick. It throws lightning at living things and destroys objects with it.

  Buttons on the panel:  LIGHTNING  STORM  BITE  AUTO  RESET     + the MOVE joystick
    LIGHTNING  a bolt from its mouth at the nearest living thing (it jumps on to others close by);
               with nothing alive in reach it strikes the nearest object and destroys it
    STORM      bolts rain from the sky on everything around it: living things and objects
    BITE       it lunges at the nearest living thing, bites it and throws it
    AUTO       on: it hunts by itself (the stick still takes over while you use it)
    RESET      back to the middle of the screen, everything stopped

  How it is built (the methods of the SCP-049 / SCP-682 saves):
    * the dragon is drawn with sprite carriers (hidden one-part objects in the save, found by their
      sorting order); there is no ragdoll to break. Its body follows the path its head flies along.
    * two hidden Triggers follow it: one lists living things, one lists everything (for objects)
    * damage is setHealth on the hit parts; objects are removed with delete (or spawn.destroy)
    * 12 hidden synthesizers make the thunder
]]

local CONFIG = {
    -- the dragon's size and shape (metres)
    DRAGON_SIZE     = 1.0,              -- everything below scales with this
    HEAD_SIZE       = { 1.50, 1.58 },   -- the head picture (keeps your picture's proportions)
    SEG_N           = 12,               -- body pieces
    SEG_SIZE        = { 0.76, 0.74 },   -- the thickest body piece (length, thickness)
    SEG_GAP         = 0.42,             -- distance between body pieces along its path (less = more overlap)
    SEG_TAPER       = 0.45,             -- the last body piece is this much thinner than the first
    NECK_BACK       = 0.45,             -- the first body piece sits this far behind the head's centre
    TAIL_SIZE       = { 1.05, 0.61 },
    CLAW_SIZE       = { 0.62, 0.53 },
    CLAW_ON         = { 3, 8 },         -- the claws hang under these body pieces
    RIPPLE          = 0.10,             -- how much its body ripples (metres)
    RIPPLE_SPEED    = 5.0,

    -- flying
    START_OFFSET    = { 0.0, 3.0 },     -- where it appears, from the camera's centre
    FLY_SPEED       = 6.5,              -- metres per second at full stick
    FLY_ACCEL       = 0.16,             -- how quickly it reaches that speed (0..1 per frame)
    HOVER           = 0.35,             -- the slow loop it flies when the stick is let go (metres)
    FLOOR_Y         = nil,              -- set a number to keep it above this height (nil = anywhere)
    JOY_NAME        = "MOVE",
    JOY_DEAD        = 0.18,
    JOY_HOLD        = 1.5,              -- after you let go of the stick, AUTO waits this long
    TILT            = 35,               -- the head tilts up to this many degrees when it climbs or dives

    -- AUTO
    AUTO_START      = false,
    HUNT_RANGE      = 30,               -- it goes after living things this close
    HUNT_DIST       = 5.5,              -- and keeps this far from them, a little above
    HUNT_HEIGHT     = 2.5,

    -- LIGHTNING
    BOLT_RANGE      = 14,               -- how far a bolt reaches
    BOLT_DAMAGE     = 70,               -- to the part it hits
    BOLT_SPLASH     = 18,               -- to every other part of that body
    BOLT_PUSH       = 9,
    BOLT_CHAINS     = 2,                -- it jumps on to this many more living things...
    CHAIN_RANGE     = 4.5,              -- ...within this distance
    BOLT_LIFE       = 0.35,             -- how long a bolt stays on the screen
    BOLT_STEPS      = 8,                -- zigzag pieces per bolt
    BOLT_ZIG        = 0.35,             -- how far the zigzag strays (fraction of a piece)
    BOLT_WIDTH      = 0.30,
    BOLT_COOLDOWN   = 0.7,
    BURN_TINT       = { 0.42, 0.38, 0.40 },   -- living parts hit by a bolt are darkened (a multiply)
    BURN_ON         = true,

    -- destroying objects
    DESTROY_OBJECTS = true,
    OBJ_MAX_SIZE    = 6.0,              -- metres: bigger things (the ground, walls) are never destroyed
    NEVER_DESTROY   = { "ground", "floor", "terrain", "map", "wall", "chip", "lua", "trigger", "synth",
                        "controller", "sensor", "lamp", "button", "wire", "pad" },

    -- STORM
    STORM_BOLTS     = 8,
    STORM_TIME      = 2.2,
    STORM_RADIUS    = 12,
    STORM_HEIGHT    = 9,                -- bolts start this far above what they hit
    STORM_COOLDOWN  = 8,

    -- BITE
    BITE_RANGE      = 9,
    BITE_DAMAGE     = 55,
    BITE_SPLASH     = 10,
    BITE_THROW      = { 16, 10 },
    BITE_COOLDOWN   = 2.0,
    BITE_TIME       = 0.75,

    -- colours of the effects (red, green, blue)
    BOLT_COL        = { 1.0, 0.92, 0.96 },
    RED             = { 1.0, 0.25, 0.30 },

    -- blood
    BLOOD_ON        = true,
    BLOOD_SIZE      = 0.5,
    BLOOD_LIFE      = 0.6,
    BLOOD_GROW      = 0.6,
    BLOOD_SPEED     = { 0.6, 2.4 },

    -- tracking (two hidden Triggers, the method of the SCP saves)
    TRIG_LIVING     = { 70, 30 },
    TRIG_ALL        = { 34, 18 },
    SCAN_EVERY      = 0.25,
    OBJ_EVERY       = 0.5,              -- how often it looks at the objects around it
    OBJ_MAX         = 60,
    TRIG_LIST_MAX   = 400,
    MAX_ROOTS       = 40,
    MAX_PARTS       = 24,
    NOT_LIVING_KEYWORDS = { "chip", "synth", "controller", "trigger", "lamp", "sensor", "broom", "roach" },

    -- work limit per tick: the body, buttons and the current power always run; effects use what is left
    CALL_BUDGET     = 90,
    SEND_POS        = 0.006, SEND_ANG = 0.8, SEND_SCALE = 0.05, SEND_ALPHA = 0.07,

    -- buttons (the names on the panel)
    PAD_INPUT       = "pad",
    BUTTON_NAMES = { lightning = "LIGHTNING", storm = "STORM", bite = "BITE", auto = "AUTO", reset = "RESET" },
    BUTTON_ORDER = { "lightning", "storm", "bite", "auto", "reset" },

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
        zap      = { 0.30, "noise",    1.60, -2.50, 0.40, 1.80, 0,    0,  96, 0.003, 0.08, 0.20 },
        crackle  = { 0.45, "square",   1.20, -1.60, 0.30, 1.40, 0.20, 60, 70, 0.005, 0.15, 0.28 },
        thunder  = { 1.40, "noise",    0.30, -0.15, 0.08, 0.34, 0.06, 7,  100, 0.02, 0.40, 0.95 },
        rumble   = { 1.20, "sine",     0.18, -0.08, 0.06, 0.20, 0.03, 5,  94, 0.06,  0.40, 0.70 },
        boom     = { 1.18, "sine",     0.32, -0.22, 0.08, 0.36, 0,    0,  90, 0.04,  0.38, 0.76 },
        crack    = { 0.26, "triangle", 0.72, -1.85, 0.14, 0.78, 0,    0,  88, 0.008, 0.06, 0.19 },
        smash    = { 0.34, "triangle", 0.22, -0.52, 0.07, 0.28, 0,    0,  92, 0.008, 0.09, 0.24 },
        crumble  = { 0.40, "triangle", 0.70, -1.50, 0.10, 0.80, 0.10, 50, 92, 0.005, 0.08, 0.30 },
        roar     = { 1.10, "square",   0.30, -0.10, 0.18, 0.34, 0.08, 14, 84, 0.08,  0.50, 0.45 },
        growl    = { 0.80, "triangle", 0.20, -0.05, 0.12, 0.24, 0.10, 18, 80, 0.06,  0.35, 0.35 },
        snap     = { 0.20, "triangle", 0.60, -1.80, 0.12, 0.70, 0,    0,  90, 0.004, 0.04, 0.14 },
        whoosh   = { 0.30, "triangle", 0.40, 1.40,  0.30, 0.80, 0,    0,  70, 0.02,  0.08, 0.18 },
        hurt     = { 0.30, "sine",     0.54, -0.92, 0.16, 0.66, 0,    0,  80, 0.008, 0.07, 0.22 },
    },
    CUE_JITTER   = 0.08,
    CUE_BOLT     = { "zap", "crackle", "crack" },
    CUE_BOLT_HIT = { "thunder", "boom" },
    CUE_DESTROY  = { "crumble", "smash" },
    CUE_STORM    = { "rumble", "thunder", "roar" },
    CUE_BITE     = { "growl", "whoosh" },
    CUE_BITE_HIT = { "snap", "crack", "hurt" },
    CUE_ROAR     = { "roar", "rumble" },

    -- sprite carriers in the save, found by their sorting order (orders step by 10)
    -- the far claw and tail behind, then the body from tail to neck, the head, the near claw, effects
    ORD_SCORCH = 24000, N_SCORCH = 8,
    ORD_CLAWB = 24100, N_CLAWB = 1,
    ORD_TAIL = 24110, N_TAIL = 1,
    ORD_SEG = 24200, N_SEG = 12,        -- piece 1 (the neck) has the highest order
    ORD_HEAD = 24400, N_HEAD = 1,
    ORD_CLAWF = 24410, N_CLAWF = 1,
    ORD_BOLT = 24500, N_BOLT = 64,
    ORD_GLOW = 25200, N_GLOW = 10,
    ORD_RING = 25400, N_RING = 5,
    ORD_DUST = 25500, N_DUST = 12,
    ORD_SPARK = 25700, N_SPARK = 16,
    ORD_SHARD = 25900, N_SHARD = 20,
    ORD_BLOOD1 = 26200, N_BLOOD1 = 5, ORD_BLOOD2 = 26300, N_BLOOD2 = 5,
    ORD_BLOOD3 = 26400, N_BLOOD3 = 5, ORD_BLOOD4 = 26500, N_BLOOD4 = 5,
    ORD_ORB = 26600, N_ORB = 12,
    TEX_PX = { head = { 243, 256 }, seg = { 192, 188 }, tail = { 192, 112 }, clawF = { 160, 136 }, clawB = { 160, 136 },
               bolt = { 64, 16 }, glow = { 64, 64 }, scorch = { 48, 24 }, ring = { 128, 128 }, dust = { 48, 40 },
               spark = { 48, 48 }, shard = { 20, 20 }, orb = { 32, 32 },
               blood1 = { 77, 77 }, blood2 = { 77, 79 }, blood3 = { 87, 78 }, blood4 = { 77, 89 } },
    CARRIER_SCAN_PER_TICK = 120,

    EXPOSE_STATE = false,
}
