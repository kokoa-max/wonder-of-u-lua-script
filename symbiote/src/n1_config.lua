--[[
  NIGHTGRAFT for Melon Sandbox: an original black symbiote

  A living tangle of black strings (your three string pictures). On its own it is a knot of strings
  that walks on string legs (a hidden block carries it) and goes after the nearest living. When it
  reaches one, it leaps on and laces itself over the body: strings tie every part to the next and
  cross the whole body, and the host turns black part by part (the host is the game's own melon, so
  it keeps all its physics).

  Bonded, it lives on the host's body:
    - it heals the host and makes it far tougher
    - tendrils sprout from the host's back and wave about
    - LASH: a tendril whips out at a living up to 6 m away and cuts it
    - GRAB: a tendril hooks a living, drags it in and hurls it away
    - SPIKES: black spikes burst out all round the host
    - it drives the host toward its prey (AUTO) or you drive it (joystick)
  If the host dies, it slides off and looks for a new one. BOND leaves the host or bonds again.

  Settings are below. Distances in metres, times in seconds, angles in degrees.
]]
local CONFIG = {
    NAME            = "Nightgraft",

    -- THE FREE BLOB: a hidden block crawls on the floor and the blob is drawn on it
    WALKER_INPUT    = "walker",
    WALKER_SIZE     = { 0.45, 0.22 },
    SPAWN_OFFSET    = { 1.5, 1.0 },     -- where it appears, from the camera's centre
    FALL_LIMIT      = 400,
    KNOT_SIZE       = 0.32,             -- radius of the free knot of strings
    KNOT_POINTS     = 8,
    KNOT_LEGS       = 4,
    CREEP_SPEED     = 1.4,
    ACCEL           = 6.0,
    STUCK_HOP       = 4.5,
    WANDER_RANGE    = 4,
    SEEK_RANGE      = 25,               -- goes after a living this far away
    LEAP_RANGE      = 1.6,              -- leaps onto it from this close
    TOUCH_BOND      = 1.0,              -- a living this close (sideways, metres) is bonded with at once, in any mode
    BOND_RANGE      = 6,                -- the BOND button jumps on a living up to this far away
    LEAP_TIME       = 0.45,
    REBOND_WAIT     = 4,                -- after leaving a host it waits this long before bonding again

    -- BONDING
    SPREAD_TIME     = 2.2,              -- the black covers the whole host in this long
    GOO_COLOR       = { 0.12, 0.11, 0.15 },
    SHEEN           = 0,                -- a slow ripple of lighter black over the host (0 = off: it costs a colour call per part each tick)
    MAX_PARTS       = 24,
    HOST_KEYWORDS_NOT = { "chip", "trigger", "synth", "controller", "crate", "box", "wood", "plastic" },

    -- WHAT THE HOST GETS
    HEAL_PER_SEC    = 40,               -- its host heals this much per part per second, all the time it is bonded
    TOUGH           = 0.7,              -- share of each hit it takes back at once (0.7 = the host takes only 30%)
    HOST_SPEED      = 3.2,              -- how fast it drives the host
    HOST_ACCEL      = 0.30,
    JUMP_SPEED      = 7.5,
    JUMP_COOLDOWN   = 0.6,

    -- THE WEB OVER THE HOST: strings between neighbouring parts, crossing ones, and one over each part
    WEB_PER_LINK    = 1,
    WEB_SPREAD      = 0.07,             -- how far from a part's middle a string is tied
    WEB_CROSS       = { { "HandF", "MiddleBody" }, { "HandB", "MiddleBody" }, { "Head", "ArmF" }, { "Head", "ArmB" },
                        { "LegF", "LegB" }, { "LowerLegF", "LowerLegB" }, { "UpperBody", "LowerBody" } },

    -- TENDRILS ON ITS BACK (they wave when idle)
    BACK_TENDRILS   = 3,
    BACK_SEGS       = 4,
    BACK_LEN        = 0.55,

    -- LASH: a tendril whips at a living
    LASH_RANGE      = 6.0,
    LASH_TIME       = { 0.14, 0.10, 0.22 },   -- out, hit, back
    LASH_DAMAGE     = 22,
    LASH_PUSH       = 7,
    LASH_COOLDOWN   = 0.7,
    LASH_SEGS       = 8,

    -- GRAB: a tendril hooks a living, drags it in and throws it
    GRAB_RANGE      = 6.0,
    GRAB_PULL       = 12,
    GRAB_HOLD       = 0.6,
    GRAB_THROW      = { 13, 7 },
    GRAB_DAMAGE     = 30,
    GRAB_COOLDOWN   = 2.5,

    -- SPIKES: strings shoot out all round the host like spikes
    SPIKES          = 8,
    SPIKE_LEN       = 1.1,
    SPIKE_RANGE     = 1.7,
    SPIKE_DAMAGE    = 35,
    SPIKE_PUSH      = 9,
    SPIKE_TIME      = 0.55,
    SPIKE_COOLDOWN  = 3.0,

    -- AUTO: what it does on its own
    START_AUTO      = true,
    AUTO_LASH_FROM  = 2.0,              -- lashes at livings between this and LASH_RANGE
    AUTO_SPIKES_AT  = 2,                -- spikes when this many livings are within SPIKE_RANGE (or 1 hurting the host)
    AUTO_GRAB_CHANCE = 0.25,
    AUTO_KEEP       = 1.3,              -- stops driving at this distance from its prey

    -- YOUR CONTROLS (a panel with a joystick and buttons comes with the save)
    --   joystick   move the host (flick up: jump)
    --   LASH / GRAB / SPIKES   attacks (aimed at the nearest living on the side it faces)
    --   BOND       leave the host / bond to the nearest living
    --   JUMP       jump
    --   AUTO       let it act on its own (on/off). Using the controls takes over.
    PAD_INPUT       = "pad",
    JOY_NAME        = "MOVE",
    JOY_DEAD        = 0.20,
    JOY_UP          = 0.70,
    BUTTONS         = { "lash", "grab", "spikes", "stab", "bond", "jump", "auto" },
    BUTTON_NAMES    = { lash = "LASH", grab = "GRAB", spikes = "SPIKES", stab = "STAB", bond = "BOND", jump = "JUMP", auto = "AUTO" },

    -- living detection and safety limits
    TRIG_LIVING     = { 70, 30 },
    SCAN_EVERY      = 0.25,
    TRIG_LIST_MAX   = 60,
    MAX_ROOTS       = 16,
    NOT_LIVING_KEYWORDS = { "chip", "trigger", "synth", "controller", "crate", "box" },
    CALL_BUDGET     = 70,               -- game calls per tick: the Ungeziefer Kaiser overloaded until it kept to about this
    HOST_GRACE      = 0.6,              -- seconds its host must be unreadable (or dead) before it lets go
    SEND_POS        = 0.004, SEND_ANG = 0.3, SEND_SCALE = 0.04, SEND_ALPHA = 0.07,

    -- EFFECTS
    BLOOD_SIZE      = 0.4, BLOOD_LIFE = 0.6, BLOOD_SPEED = { 0.6, 2.4 },
    SHAKE_ON        = true,

    -- sound: 4 hidden synthesizers
    SOUND_ON        = true,
    SOUND_VOLUME    = 1.0,
    NOTE_MIN        = 0.05,
    SYNTH_INPUTS    = { "synth", "synth2", "synth3", "synth4" },
    WAVE = { sine = 0, square = 1, triangle = 2, noise = 3 },
    -- { seconds, wave, start pitch, pitch change per second, lowest, highest, wobble, wobble speed,
    --   volume, fade-in, hold, fade-out }      (pitch: A4 = 1)
    CUE = {
        squelch  = { 0.25, "noise",    0.35, -0.6,  0.15, 0.40, 0.15, 19, 70, 0.01,  0.10, 0.12 },
        ooze     = { 0.80, "sine",     0.18, 0.05,  0.12, 0.25, 0.04, 7,  50, 0.10,  0.40, 0.30 },
        hiss     = { 0.50, "noise",    0.90, -0.3,  0.50, 1.00, 0.10, 13, 60, 0.05,  0.25, 0.20 },
        whip     = { 0.14, "noise",    0.70, 3.5,   0.50, 1.50, 0,    0,  70, 0.003, 0.04, 0.09 },
        crack    = { 0.10, "square",   1.60, -6.0,  0.50, 1.80, 0,    0,  75, 0.002, 0.02, 0.07 },
        stab     = { 0.20, "triangle", 0.80, -2.2,  0.20, 0.90, 0,    0,  80, 0.004, 0.05, 0.14 },
        growl    = { 0.70, "square",   0.14, -0.02, 0.10, 0.18, 0.06, 23, 55, 0.08,  0.35, 0.25 },
        thud     = { 0.30, "sine",     0.30, -0.45, 0.08, 0.34, 0,    0,  90, 0.005, 0.08, 0.20 },
    },
    CUE_JITTER   = 0.08,
    CUE_BOND     = { "squelch", "hiss", "growl" },
    CUE_LEAVE    = { "squelch", "ooze" },
    CUE_LASH     = { "whip" },
    CUE_HIT      = { "crack", "stab" },
    CUE_GRAB     = { "whip", "squelch" },
    CUE_THROW    = { "whip", "growl" },
    CUE_SPIKES   = { "stab", "hiss", "crack" },
    CUE_CREEP    = { "squelch" },
    CUE_STAB     = { "whip", "stab" },
    CUE_RIP      = { "squelch", "crack" },

    -- STAB: strings shoot out, run each one through a different part of a living, hold it pinned, then rip out
    STAB_RANGE      = 4.5,              -- metres
    STAB_STRINGS    = 5,                -- how many strings stab (each one a different body part)
    STAB_THROUGH    = 0.45,             -- how far each string comes out the other side (metres)
    STAB_TIME       = { 0.13, 0.55, 0.22 }, -- shooting out, holding it pinned, ripping out (seconds)
    STAB_DAMAGE     = 26,               -- to each part a string goes through
    STAB_RIP        = 6,                -- how hard the strings tear out (speed)
    STAB_COOLDOWN   = 1.8,
    AUTO_STAB_CHANCE = 0.45,            -- AUTO: how often it stabs instead of lashing, within stab range

    -- ITS EYE AND SHINE
    EYE_SIZE        = 0.17,             -- width of the white eye on its host's head (metres)
    EYE_FORWARD     = 0.045,            -- how far toward the front of the head it sits
    EYE_UP          = 0.02,
    EYE_FREE_SIZE   = 0.13,             -- the eye in the free knot
    BLINK_EVERY     = { 3, 6 },         -- seconds between blinks
    GLINTS          = 3,                -- soft lights sliding over its black skin
    GLINT_SIZE      = 0.10,
    GLINT_ALPHA     = 0.45,

    -- sprite carriers in the save, found by their sorting order (orders step by 10):
    -- { kind, picture, first sorting order, how many }
    -- your string pictures: the two ends of the line in each one (pixels)
    STRING_THICK    = 0.55,              -- past this size a string only gets longer, not thicker (a string can set its own `thick`)
    STRINGS = {
        { k = "s1", tex = "string1", a = { 10, 38 }, b = { 54, 58 } },
        { k = "s2", tex = "string2", a = { 58, 10 }, b = { 22, 78 } },
        { k = "s3", tex = "string3", a = { 38, 34 }, b = { 46, 90 } },
        -- three more strings drawn for it: a wavy one, a kinked one and a twisted double strand
        { k = "s4", tex = "string4", a = { 10, 30 }, b = { 86, 30 },  thick = 0.30 },
        { k = "s5", tex = "string5", a = { 14, 78 }, b = { 62, 14 },  thick = 0.40 },
        { k = "s6", tex = "string6", a = { 26, 14 }, b = { 26, 98 },  thick = 0.28 },
        -- five more of your strings
        { k = "s7", tex = "string7", a = { 3, 5 }, b = { 60, 25 } },
        { k = "s8", tex = "string8", a = { 3, 12 }, b = { 87, 9 } },
        { k = "s9", tex = "string9", a = { 3, 9 }, b = { 74, 13 } },
        { k = "s10", tex = "string10", a = { 3, 46 }, b = { 62, 6 } },
        { k = "s11", tex = "string11", a = { 3, 7 }, b = { 108, 10 } },
    },
    FX = {
        { k = "s1",     tex = "string1", o = 29000, n = 20 },
        { k = "s2",     tex = "string2", o = 29300, n = 20 },
        { k = "s3",     tex = "string3", o = 29600, n = 20 },
        { k = "s4",     tex = "string4", o = 29900, n = 20 },
        { k = "s5",     tex = "string5", o = 30200, n = 20 },
        { k = "s6",     tex = "string6", o = 30800, n = 20 },
        { k = "s7",     tex = "string7", o = 27000, n = 20 },
        { k = "s8",     tex = "string8", o = 27300, n = 20 },
        { k = "s9",     tex = "string9", o = 27600, n = 20 },
        { k = "s10",     tex = "string10", o = 27900, n = 20 },
        { k = "s11",     tex = "string11", o = 28200, n = 20 },
        { k = "dust",   tex = "dust",   o = 30500, n = 6 },
        { k = "blood1", tex = "blood1", o = 30600, n = 4 },
        { k = "blood2", tex = "blood2", o = 30650, n = 4 },
        { k = "blood3", tex = "blood3", o = 30700, n = 4 },
        { k = "blood4", tex = "blood4", o = 30750, n = 4 },
        { k = "glint",  tex = "glint",  o = 31100, n = 4 },
        { k = "eye",    tex = "eye",    o = 31200, n = 2 },
    },
    TEX = { string1 = { 100, 76 }, string2 = { 68, 108 }, string3 = { 64, 132 }, dust = { 48, 40 },
            string4 = { 96, 56 }, string5 = { 72, 88 }, string6 = { 48, 112 }, eye = { 96, 64 }, glint = { 48, 48 },
            string7 = { 64, 30 }, string8 = { 91, 19 }, string9 = { 78, 18 }, string10 = { 67, 50 }, string11 = { 112, 24 },
            blood1 = { 77, 77 }, blood2 = { 77, 79 }, blood3 = { 87, 78 }, blood4 = { 77, 89 } },
    CARRIER_SCAN_PER_TICK = 30,         -- sprites looked for per tick at load (fewer = no overload at load)

    EXPOSE_STATE = false,
}
