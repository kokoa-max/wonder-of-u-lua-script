--[[
  CHAINED WRAITH for Melon Sandbox
  A real living (a melon the chip spawns) wearing your textures. It floats off the ground and never
  walks: its legs just hang. Two chains run from its torso down to its feet; when it attacks, a clawed
  hand forms at the end of a chain and the chain pulls taut from the torso to the hand.
  It can be hurt, torn apart and killed like any living: every texture rides on its own body part.

  Settings are below. Distances are in metres, times in seconds.
]]
local CONFIG = {
    NAME            = "Chained Wraith",

    -- THE BODY: a melon from the game wears your textures
    MELON_ALIAS     = "living_melon",
    SPAWN_OFFSET    = { 0.0, 2.0 },     -- from the camera's centre
    SPAWN_RETRY     = 2.5,
    SPAWN_TRIES     = 5,
    HIDE_MELON      = true,             -- hide the melon's own look (its parts stay real and solid)
    PX              = 0.0062,           -- metres per texture pixel (bigger = a bigger wraith)
    -- your textures in the order you sent them; pin = the pixel (from the top-left) that sits on the
    -- middle of the body part; rank = drawing order (low = behind)
    SKIN = {
        { kind = "legB",   tex = 5, part = "LegB",       pin = { 14, 22 } },
        { kind = "shinB",  tex = 6, part = "LowerLegB",  pin = { 13, 20 } },
        { kind = "footB",  tex = 7, part = "FootB",      pin = { 28, 8 } },
        { kind = "legF",   tex = 5, part = "LegF",       pin = { 14, 22 } },
        { kind = "shinF",  tex = 6, part = "LowerLegF",  pin = { 13, 20 } },
        { kind = "footF",  tex = 7, part = "FootF",      pin = { 28, 8 } },
        { kind = "waist",  tex = 4, part = "LowerBody",  pin = { 40, 14 } },
        { kind = "middle", tex = 3, part = "MiddleBody", pin = { 31, 16 } },
        { kind = "torso",  tex = 2, part = "UpperBody",  pin = { 20, 21 } },
        { kind = "head",   tex = 1, part = "Head",       pin = { 52, 27 } },
    },
    SKIN_TURN       = true,             -- textures turn with their body part

    -- FLOATING
    HOVER           = 1.45,             -- height of its torso above the floor
    BOB             = 0.07,             -- how far it drifts up and down
    BOB_SPEED       = 1.7,
    HOLD            = 5.5,              -- how hard it keeps its height
    MAX_RISE        = 3.5,
    DRIFT_SPEED     = 1.2,              -- fastest it glides sideways
    DRIFT_ACCEL     = 2.2,
    UPRIGHT         = 9,                -- how hard the torso and head stay upright
    LEG_TRAIL       = 0.6,              -- the hanging legs trail behind when it glides
    WANDER          = true,             -- drifts about when nothing is near
    WANDER_RANGE    = 4.0,              -- from where it was spawned

    -- WHO IT ATTACKS
    HOSTILE         = true,             -- attacks any living that comes close (false = only those that hurt it)
    SIGHT           = 9.0,              -- sees livings this far away
    AGGRO           = 5.0,              -- attacks inside this range (it always fights back when hurt)
    KEEP_AWAY       = 2.6,              -- the distance it likes to keep from its target
    GRUDGE_TIME     = 12,               -- how long it chases one that hurt it

    -- THE CHAINS: from the torso down to the feet, or to a hand while one is out
    CHAIN_REACH     = 5.0,              -- longest a chain stretches
    LINK_STEP       = 0.62,             -- link spacing (part of a link's height)
    CHAIN_SAG       = 0.18,             -- slack in a hanging chain
    CHAIN_SWAY      = 0.05,

    -- THE HANDS: formed from nothing at the end of a chain
    HAND_SIZE       = 1.0,
    HAND_PIN        = { 66, 8 },        -- the wrist pixel in the hand texture (where the chain is fixed)
    HAND_TIP        = { 64, 100 },      -- the claw tips
    FORM_TIME       = 0.35,             -- a hand takes shape
    LUNGE_TIME      = 0.22,             -- it flies at the target
    HOLD_TIME       = 0.18,             -- it stays a moment after a swipe
    BACK_TIME       = 0.35,             -- it returns
    FADE_TIME       = 0.30,             -- and comes apart again
    COOLDOWN        = { 0.9, 1.6 },     -- between attacks (random in this range)
    SWIPE_DAMAGE    = 28,               -- each part the claws rake
    SWIPE_PARTS     = 3,
    SWIPE_PUSH      = 7.0,
    GRAB_CHANCE     = 0.35,             -- sometimes it grabs instead of swiping
    GRAB_TIME       = 1.1,              -- holds and lifts the victim
    GRAB_LIFT       = 2.2,
    GRAB_SQUEEZE    = 9,                -- damage per second while held
    SLAM_DAMAGE     = 30,
    SLAM_SPEED      = 14,
    HIT_BOX         = 0.45,             -- half size of the box the claws hit

    -- ITS LIFE: it is a real living, so it takes damage, loses parts and dies like one
    TOUGHNESS       = 0.5,              -- it takes this share of every hit (1 = like a normal melon)
    HURT_FLASH      = 0.25,
    DEATH_FADE      = 2.5,              -- a dead wraith's textures grey out over this time

    -- living detection (the game's Living trigger) and safety limits
    TRIG_LIVING     = { 26, 14 },
    SCAN_EVERY      = 0.25,
    TRIG_LIST_MAX   = 40,
    MAX_ROOTS       = 16,
    MAX_PARTS       = 24,
    NOT_LIVING_KEYWORDS = { "chip", "trigger", "synth", "controller", "crate", "box" },
    PROBE_INPUT     = "probe",          -- a hidden block that finds the floor under it
    PROBE_SIZE      = { 0.40, 0.14 },
    CALL_BUDGET     = 110,
    SEND_POS        = 0.004, SEND_ANG = 0.3, SEND_SCALE = 0.05, SEND_ALPHA = 0.07,

    -- sound: 4 hidden synthesizers
    SOUND_ON        = true,
    SOUND_VOLUME    = 1.0,
    NOTE_MIN        = 0.05,
    SYNTH_INPUTS    = { "synth", "synth2", "synth3", "synth4" },
    WAVE = { sine = 0, square = 1, triangle = 2, noise = 3 },
    -- { seconds, wave, start pitch, pitch change per second, lowest, highest, wobble, wobble speed,
    --   volume, fade-in, hold, fade-out }      (pitch: A4 = 1)
    CUE = {
        clink    = { 0.10, "square",   2.60, -3.0,  1.80, 2.80, 0,    0,  45, 0.002, 0.02, 0.07 },
        clink2   = { 0.12, "triangle", 2.90, -2.0,  2.20, 3.00, 0.10, 40, 55, 0.002, 0.02, 0.09 },
        rattle   = { 0.40, "noise",    1.60, -1.0,  1.00, 1.80, 0.30, 30, 40, 0.01,  0.15, 0.20 },
        form     = { 0.45, "sine",     0.25, 0.50,  0.20, 0.50, 0.03, 9,  70, 0.08,  0.15, 0.20 },
        whoosh   = { 0.25, "noise",    0.50, 1.60,  0.40, 1.00, 0,    0,  60, 0.02,  0.06, 0.16 },
        rake     = { 0.22, "triangle", 0.80, -2.2,  0.20, 0.90, 0,    0,  85, 0.004, 0.05, 0.16 },
        slam     = { 0.35, "sine",     0.30, -0.5,  0.08, 0.34, 0,    0,  95, 0.005, 0.08, 0.25 },
        wail     = { 1.10, "sine",     0.62, -0.25, 0.30, 0.70, 0.04, 6,  60, 0.15,  0.45, 0.45 },
        hurt     = { 0.30, "triangle", 0.50, -0.9,  0.16, 0.60, 0,    0,  70, 0.008, 0.07, 0.20 },
    },
    CUE_JITTER   = 0.08,
    CUE_FORM     = { "form", "rattle" },
    CUE_LUNGE    = { "whoosh", "clink" },
    CUE_HIT      = { "rake", "clink2" },
    CUE_SLAM     = { "slam", "rake" },
    CUE_BACK     = { "clink", "clink2" },
    CUE_HURT     = { "hurt" },
    CUE_DEATH    = { "wail", "rattle", "slam" },

    -- sprite carriers in the save, found by their sorting order (orders step by 10)
    ORD_HANDB  = 26000, ORD_LINKAB = 26100, N_LINK = 24, ORD_LINKBB = 26400,
    ORD_LEGB   = 26700, ORD_SHINB = 26710, ORD_FOOTB = 26720,
    ORD_LEGF   = 26730, ORD_SHINF = 26740, ORD_FOOTF = 26750,
    ORD_WAIST  = 26760, ORD_MIDDLE = 26770, ORD_TORSO = 26780, ORD_HEAD = 26790,
    ORD_LINKAF = 26800, ORD_LINKBF = 27100, ORD_HANDF = 27400,
    -- pixel size of each texture (c01.png ... c10.png)
    TEX_SIZE = { { 66, 137 }, { 40, 41 }, { 50, 32 }, { 81, 168 }, { 33, 44 }, { 34, 44 }, { 57, 98 },
                 { 8, 14 }, { 12, 15 }, { 117, 160 } },
    CARRIER_SCAN_PER_TICK = 120,

    EXPOSE_STATE = false,
}
