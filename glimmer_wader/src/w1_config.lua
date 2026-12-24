--[[
  GLIMMER WADER for the Melon Sandbox Lua Chip
  An original creature: a tall, long-legged teal wader with one violet eye and a glowing lure that
  hangs from a stalk on its forehead. It walks around on its own (or with the joystick).

  Its lure shines. A living thing that LOOKS INTO THE LIGHT (stands facing it, close enough) is
  dazzled: a blinding light flares over its head, it stops fighting and walks straight to the wader,
  and when it is close enough the wader dips its neck and eats it.

  Buttons on the panel:  LIGHT  EAT  AUTO  TURN  RESET     + the MOVE joystick
    LIGHT   the lure shines or goes dark (dark: nobody new is dazzled and the dazzled wake up)
    EAT     it eats the nearest living thing within reach of its beak, dazzled or not
    AUTO    on: it wanders by itself and waits for the dazzled to come to it
    TURN    it faces the other way
    RESET   back to the middle of the screen, everything stopped
    MOVE    the stick walks it left and right (AUTO waits while you use it)

  How it is built (the methods of the SCP-049 / SCP-096 saves):
    * the wader is drawn with sprite carriers (hidden one-part objects in the save, found by their
      sorting order); there is no ragdoll to break
    * one invisible solid block stands on the floor and carries it; its legs step with planted feet
      (two-bone reaching), the same walk as the Roach Emperor
    * which way a living thing faces is read from its legs (where its feet point), like SCP-096
    * a dazzled body walks because every few ticks its parts get a sideways speed toward the wader
    * eaten parts are hidden (made invisible, untouchable and frozen), never deleted
    * two hidden Triggers list the living things around it; hidden synthesizers make its sounds
]]

local CONFIG = {
    -- its shape (metres, facing right)
    WADER_SIZE      = 1.0,              -- everything below scales with this
    BODY_SIZE       = { 1.30, 0.81 },
    BODY_HEIGHT     = 1.52,             -- the middle of its body above the floor
    TAIL_SIZE       = { 0.74, 0.45 },
    TAIL_AT         = { -0.80, 0.12 },  -- the middle of the tail, from the middle of the body
    NECK_SIZE       = { 0.30, 0.90 },
    NECK_AT         = { 0.44, 0.16 },   -- the bottom of the neck, from the middle of the body
    NECK_LEAN       = 8,                -- the neck leans forward this many degrees when it stands
    HEAD_SIZE       = { 1.10, 0.46 },
    HEAD_JOINT      = { 0.22, 0.50 },   -- where the neck meets the head picture (0..1 from its top left)
    STALK_SIZE      = { 0.40, 0.56 },
    STALK_JOINT     = { 0.20, 0.18 },   -- where the stalk grows from the head picture (0..1 from its top left)
    LURE_SIZE       = { 0.22, 0.30 },
    HIP_AT          = { 0.06, -0.20 },  -- the leg joint, from the middle of the body
    LEG_SPREAD      = 0.10,             -- the far leg sits this much further back
    THIGH_SIZE      = { 0.19, 0.53 },   -- width, length (joint to knee)
    SHIN_SIZE       = { 0.11, 0.80 },   -- width, length (knee to ankle)
    FOOT_SIZE       = { 0.46, 0.14 },
    FAR_SHADE       = 0.62,             -- the far leg is this much darker

    -- walking (the steps are drawn by the chip; the feet stay planted)
    WALKER_INPUT    = "walker",
    WALKER_SIZE     = { 1.10, 0.30 },   -- the invisible block that carries it
    SPAWN_OFFSET    = { 0.0, 1.0 },     -- where it appears, from the camera's centre
    FALL_LIMIT      = 120,
    WALK_SPEED      = 1.3,              -- metres per second at full stick
    WANDER_SPEED    = 0.8,              -- metres per second when it wanders by itself
    ACCEL           = 0.10,
    STEP_CYCLE      = 1.6,              -- metres walked per full step cycle (two steps)
    STANCE          = 0.62,             -- share of a cycle each foot stays planted
    STEP_LIFT       = 0.26,             -- how high a foot lifts as it swings forward
    STEP_BOB        = 0.04,             -- how far the body dips at each step
    JOY_NAME        = "MOVE",
    JOY_DEAD        = 0.18,
    JOY_HOLD        = 2.0,              -- after you let go of the stick, AUTO waits this long

    -- AUTO: wandering
    AUTO_START      = true,
    WANDER_RANGE    = 6,                -- it wanders this far either side of where it started
    WANDER_PAUSE    = { 2.0, 5.0 },     -- seconds it stands still between walks

    -- THE LURE
    LIGHT_START     = true,
    GLOW_SIZE       = 1.6,              -- the light around the lure (metres)
    GLOW_PULSE      = 0.18,             -- how much it pulses
    LURE_RANGE      = 11,               -- living things this close can be dazzled...
    LURE_HEIGHT     = 5,                -- ...if they are no more than this far above or below it
    LOOK_TIME       = 0.8,              -- seconds a living thing must look into the light
    LOOK_NO_LEGS    = 4,                -- something whose facing can't be read counts as looking this close
    MAX_DAZZLED     = 4,                -- most living things dazzled at once
    WAKE_RANGE      = 18,               -- a dazzled one further than this wakes up

    -- the dazzle (your light picture over its head)
    DAZZLE_SIZE     = 1.5,              -- metres
    DAZZLE_SPIN     = 25,               -- degrees per second it turns
    DAZZLE_TINT     = { 1.0, 0.96, 0.70 }, -- a dazzled body is tinted this colour (a multiply)
    LURE_WALK       = 1.1,              -- metres per second a dazzled body walks to the wader
    LURE_EVERY      = 3,                -- its parts get their speed every this many ticks
    LURE_LIFT       = 0.5,              -- a little upward help for its head, so it walks upright

    -- EATING
    EAT_REACH       = 1.6,              -- the beak reaches this far in front of its body
    EAT_BITES       = 3,
    EAT_BITE_TIME   = 0.45,             -- seconds per bite
    EAT_DAMAGE      = 45,               -- per bite, to every part of the one it eats
    EAT_DIP_TIME    = 0.5,              -- seconds the neck takes to dip down
    EAT_COOLDOWN    = 1.5,
    EAT_PULL        = 6,                -- how hard the victim is pulled into the beak

    -- colours of the effects (red, green, blue)
    GOLD            = { 1.0, 0.86, 0.35 },
    PALE            = { 1.0, 0.97, 0.80 },
    TEAL            = { 0.45, 0.85, 0.80 },

    -- blood
    BLOOD_ON        = true,
    BLOOD_SIZE      = 0.45,
    BLOOD_LIFE      = 0.6,
    BLOOD_GROW      = 0.6,
    BLOOD_SPEED     = { 0.6, 2.4 },

    -- tracking (two hidden Triggers, the method of the SCP saves)
    TRIG_LIVING     = { 60, 24 },
    TRIG_ALL        = { 10, 8 },
    SCAN_EVERY      = 0.25,
    LOOK_EVERY      = 0.2,              -- how often it checks who is looking at the light
    TRIG_LIST_MAX   = 400,
    MAX_ROOTS       = 40,
    MAX_PARTS       = 24,
    NOT_LIVING_KEYWORDS = { "chip", "synth", "controller", "trigger", "lamp", "sensor", "broom", "roach" },

    -- work limit per tick: the body, buttons and the current action always run; effects use what is left
    CALL_BUDGET     = 110,
    SEND_POS        = 0.006, SEND_ANG = 0.8, SEND_SCALE = 0.05, SEND_ALPHA = 0.07,

    -- buttons (the names on the panel)
    PAD_INPUT       = "pad",
    BUTTON_NAMES = { light = "LIGHT", eat = "EAT", auto = "AUTO", turn = "TURN", reset = "RESET" },
    BUTTON_ORDER = { "light", "eat", "auto", "turn", "reset" },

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
        chime    = { 0.90, "sine",     2.00, 0.00,  1.90, 2.10, 0.03, 6,  70, 0.01,  0.20, 0.65 },
        chime2   = { 0.90, "sine",     2.52, 0.00,  2.40, 2.60, 0.03, 7,  62, 0.03,  0.20, 0.65 },
        shimmer  = { 1.20, "triangle", 3.00, 0.60,  2.60, 4.20, 0.25, 18, 55, 0.10,  0.40, 0.70 },
        hum      = { 1.40, "sine",     0.75, 0.00,  0.70, 0.80, 0.04, 3,  60, 0.20,  0.60, 0.60 },
        step     = { 0.12, "triangle", 0.30, -1.0,  0.15, 0.32, 0,    0,  60, 0.004, 0.02, 0.09 },
        tick     = { 0.08, "square",   1.80, -6.0,  0.80, 1.90, 0,    0,  45, 0.002, 0.01, 0.06 },
        croak    = { 0.70, "square",   0.42, -0.10, 0.34, 0.46, 0.10, 22, 75, 0.03,  0.30, 0.35 },
        chomp    = { 0.22, "noise",    0.90, -2.50, 0.30, 1.00, 0,    0,  92, 0.004, 0.05, 0.16 },
        crunch   = { 0.30, "triangle", 0.50, -1.20, 0.12, 0.60, 0.20, 40, 90, 0.006, 0.08, 0.20 },
        gulp     = { 0.55, "sine",     0.50, -0.70, 0.18, 0.55, 0.05, 9,  92, 0.02,  0.15, 0.36 },
        snap     = { 0.20, "triangle", 0.60, -1.80, 0.12, 0.70, 0,    0,  90, 0.004, 0.04, 0.14 },
    },
    CUE_JITTER   = 0.06,
    CUE_LIGHT_ON = { "chime", "chime2", "hum" },
    CUE_LIGHT_OFF= { "gulp" },
    CUE_DAZZLE   = { "shimmer", "chime2" },
    CUE_STEP     = { "step", "tick" },
    CUE_DIP      = { "croak" },
    CUE_BITE     = { "chomp", "crunch", "snap" },
    CUE_SWALLOW  = { "gulp", "chime" },

    -- sprite carriers in the save, found by their sorting order (orders step by 10)
    -- far leg, tail, body, neck, head, stalk, lure, glow, near leg, then the effects in front
    ORD_THIGHB = 24000, N_THIGHB = 1, ORD_SHINB = 24010, N_SHINB = 1, ORD_FOOTB = 24020, N_FOOTB = 1,
    ORD_TAIL = 24100, N_TAIL = 1,
    ORD_BODY = 24110, N_BODY = 1,
    ORD_NECK = 24120, N_NECK = 1,
    ORD_STALK = 24130, N_STALK = 1,
    ORD_HEAD = 24140, N_HEAD = 1,
    ORD_LURE = 24150, N_LURE = 1,
    ORD_GLOW = 24160, N_GLOW = 1,
    ORD_THIGHF = 24200, N_THIGHF = 1, ORD_SHINF = 24210, N_SHINF = 1, ORD_FOOTF = 24220, N_FOOTF = 1,
    ORD_DAZE = 24300, N_DAZE = 4,
    ORD_RING = 24400, N_RING = 5,
    ORD_DUST = 24500, N_DUST = 12,
    ORD_SPARK = 24700, N_SPARK = 10,
    ORD_SHARD = 24900, N_SHARD = 12,
    ORD_BLOOD1 = 25100, N_BLOOD1 = 4, ORD_BLOOD2 = 25200, N_BLOOD2 = 4,
    ORD_BLOOD3 = 25300, N_BLOOD3 = 4, ORD_BLOOD4 = 25400, N_BLOOD4 = 4,
    ORD_ORB = 25500, N_ORB = 24,
    TEX_PX = { body = { 96, 60 }, tail = { 56, 34 }, neck = { 34, 100 }, head = { 96, 40 }, stalk = { 40, 56 },
               lure = { 24, 32 }, glow = { 256, 244 }, daze = { 256, 244 },
               thighF = { 18, 50 }, thighB = { 18, 50 }, shinF = { 10, 72 }, shinB = { 10, 72 },
               footF = { 40, 12 }, footB = { 40, 12 },
               ring = { 128, 128 }, dust = { 48, 40 }, spark = { 48, 48 }, shard = { 20, 20 }, orb = { 32, 32 },
               blood1 = { 77, 77 }, blood2 = { 77, 79 }, blood3 = { 87, 78 }, blood4 = { 77, 89 } },
    CARRIER_SCAN_PER_TICK = 120,

    EXPOSE_STATE = false,
}
