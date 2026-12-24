--[[
  WENDIGO for Melon Sandbox  (version 2: a puppet body, the way the working SCP and golem saves do it)

  One hidden block walks on the floor. The whole wendigo is drawn from your textures on a connected
  skeleton around that block, so the pieces never come apart. Hidden solid blocks sit over the head,
  chest, belly, upper and lower legs and upper and lower arms: those are its colliders. Shoot or hit
  them and it gets hurt there.

  It tracks livings on its own, walks and runs after them and slashes with its claws. It grabs one and
  rips it in half, then opens its jaw and eats the pieces, and it can take the shape of the living it
  just killed. It has a health pool: at 0 it falls down, then gets back up after a while. A limb that
  takes too much damage breaks: the limb hangs loose and a bone shows between the two pieces.

  Settings are below. Distances are in metres unless they say pixels, times in seconds, angles in degrees.
]]
local CONFIG = {
    NAME            = "Wendigo",

    -- SIZE: metres per texture pixel (the whole wendigo is about 330 pixels tall: 0.0104 makes it ~3.4 m)
    PX              = 0.0104,
    SPAWN_OFFSET    = { 0.0, 1.0 },     -- where it appears, from the camera's centre
    FALL_LIMIT      = 400,              -- brought back to the camera if its walker falls further than this

    -- THE WALKER: the hidden block that carries it (gravity on, does not turn, solid)
    WALKER_INPUT    = "walker",
    WALKER_SIZE     = { 0.50, 0.28 },
    STUCK_HOP       = 6.5,              -- a small hop when it is stuck against something

    -- THE SKELETON, in texture pixels. Every piece has a top joint (a) and a bottom joint (b) in its own
    -- picture; the next piece's joint is put on it, so the pieces always touch. ov = overlap in pixels.
    SKIN = {
        { kind = "handB",  tex = "w11",       a = { 24, 2 },  b = { 30, 50 } },
        { kind = "foreB",  tex = "w10",       a = { 13, 2 },  b = { 17, 67 } },
        { kind = "uarmB",  tex = "w09",       a = { 16, 11 }, b = { 15, 66 } },
        { kind = "footB",  tex = "w08",       a = { 22, 2 },  b = { 22, 30 } },
        { kind = "shinB",  tex = "w07",       a = { 28, 5 },  b = { 21, 97 } },
        { kind = "thighB", tex = "w06",       a = { 16, 2 },  b = { 18, 50 } },
        { kind = "waist",  tex = "w05",       a = { 16, 2 },  b = { 16, 28 } },
        { kind = "middle", tex = "w04",       a = { 12, 2 },  b = { 15, 28 } },
        { kind = "footF",  tex = "w08",       a = { 22, 2 },  b = { 22, 30 } },
        { kind = "shinF",  tex = "w07",       a = { 28, 5 },  b = { 21, 97 } },
        { kind = "thighF", tex = "w06",       a = { 16, 2 },  b = { 18, 50 } },
        { kind = "torso",  tex = "w03",       a = { 27, 5 },  b = { 28, 52 } },
        { kind = "neck",   tex = "w02",       a = { 11, 3 },  b = { 11, 20 } },
        { kind = "jaw",    tex = "w01_jaw",   a = { 28, 38 }, b = { 28, 38 } },
        { kind = "skull",  tex = "w01_skull", a = { 28, 38 }, b = { 28, 38 } },
        { kind = "uarmF",  tex = "w09",       a = { 16, 11 }, b = { 15, 66 } },
        { kind = "foreF",  tex = "w10",       a = { 13, 2 },  b = { 17, 67 } },
        { kind = "handF",  tex = "w11",       a = { 24, 2 },  b = { 30, 50 } },
    },
    SPINE_OV        = 4,                -- the spine pieces overlap this many pixels
    LIMB_OV         = 3,
    FOOT_H          = 29,               -- ankle height over the floor (pixels)
    SHOULDER        = { 24, 15 },       -- the shoulder on the torso picture
    SHOULDER_BACK   = { 31, 13 },       -- the far shoulder (a little further back)
    HIP_SPREAD      = 5,                -- the two hips sit this far apart (pixels)
    JAW_HINGE       = { 40, 46 },       -- the jaw turns about this pixel of the head picture
    MOUTH           = { 66, 47 },       -- where food goes (head picture)
    JAW_OPEN        = 30,               -- how wide the mouth opens
    BACK_SHADE      = 0.58,             -- the far arm and leg are drawn darker

    -- POSTURE (degrees forward from upright): a hunched, creeping stance
    LEAN_WAIST      = 4,
    LEAN_MIDDLE     = 10,
    LEAN_TORSO      = 22,
    LEAN_NECK       = 40,
    HEAD_PITCH      = -8,
    BREATHE         = 2.5,              -- slow breathing (pixels)

    -- WALKING AND RUNNING
    WALK_SPEED      = 1.6,
    RUN_SPEED       = 6.2,
    RUN_FROM        = 4.0,              -- runs at a target further than this
    ACCEL           = 7.0,
    STRIDE          = { 105, 190 },     -- pixels of ground per step cycle: walking, running
    STANCE          = { 0.62, 0.42 },   -- share of the cycle a foot is on the ground
    STEP_LIFT       = { 26, 48 },
    BOB             = { 5, 12 },
    RUN_LEAN        = 16,               -- extra lean when it runs
    ARM_SWING       = { 16, 40 },
    KNEE_BEND       = 0.95,             -- standing leg length (share of full length)
    WANDER_RANGE    = 6,
    TURN_TIME       = 0.16,

    -- COLLIDERS: hidden solid blocks over the body. { name, from joint, to joint, width (m), share of the
    -- bone it covers } ; each one is wired to the chip as hb1, hb2, ...
    HITBOX = {
        { k = "head",   w = 0.50 }, { k = "chest",  w = 0.56 }, { k = "belly",  w = 0.40 },
        { k = "thighF", w = 0.24 }, { k = "thighB", w = 0.24 }, { k = "shinF",  w = 0.20 }, { k = "shinB",  w = 0.20 },
        { k = "uarmF",  w = 0.20 }, { k = "uarmB",  w = 0.20 }, { k = "foreF",  w = 0.18 }, { k = "foreB",  w = 0.18 },
    },
    HB_FLOOR_GAP    = 0.07,             -- a collider this close to its walker block is made non-solid
    HB_SEND_POS     = 0.01, HB_SEND_ANG = 1.5,

    -- HOW IT MOVES WHEN IT IS NOT ATTACKING (original animations, built on traits horror games often
    -- give the wendigo: a hunched, twitchy stance, sniffing the air, a low stalk and a sprint on all fours)
    TWITCH_EVERY    = { 1.2, 3.5 },     -- seconds between idle twitches, sniffs and stares
    TWITCH_SNAP     = 0.07,             -- a twitch snaps the head this fast
    SNIFF_TIME      = 1.4,
    QUAD_FROM       = 0.65,             -- drops onto all fours above this share of its running speed
    QUAD_HIP        = 118,              -- hip height on all fours (pixels)
    QUAD_LEAN       = 52,               -- extra forward lean on all fours
    HAND_FLOOR      = 34,               -- hands land this high over the floor (pixels; the claws reach lower)
    STALK_HIP       = 0.80,             -- leg length used while stalking (crouched low)
    STALK_LEAN      = 22,
    STALK_SPEED     = 0.8,

    -- YOUR CONTROLS: a panel with a joystick and buttons comes with the save.
    --   joystick       walk (push it all the way to run); hold it down to stalk; flick it up to jump
    --   SLASH          claw swipe
    --   RIP            grab the living in front and rip it in half
    --   EAT            eat what it holds, or a body lying next to it
    --   SHIFT          take the shape of its last kill (press again to burst out)
    --   ROAR           roar
    --   JUMP           jump
    --   STALK          crouch and creep (on/off)
    --   AUTO           let it hunt on its own (on/off). Using the joystick or a button takes control back.
    PAD_INPUT       = "pad",
    JOY_NAME        = "MOVE",
    JOY_DEAD        = 0.20,
    JOY_RUN         = 0.85,             -- the stick pushed this far runs
    JOY_UP          = 0.70,
    JOY_DOWN        = -0.60,
    JUMP_SPEED      = 6.2,              -- about 2 m high
    JUMP_COOLDOWN   = 0.6,
    START_AUTO      = true,             -- hunts on its own until you touch the controls
    BUTTONS         = { "slash", "rip", "eat", "shift", "roar", "jump", "stalk", "auto" },
    BUTTON_NAMES    = { slash = "SLASH", rip = "RIP", eat = "EAT", shift = "SHIFT", roar = "ROAR", jump = "JUMP",
                        stalk = "STALK", auto = "AUTO" },

    -- WHO IT HUNTS
    SIGHT           = 30,
    TRIG_LIVING     = { 70, 30 },

    -- SLASH: a claw swipe that cuts and throws
    SLASH_RANGE     = 2.2,
    SLASH_DAMAGE    = 28,
    SLASH_PARTS     = 4,
    SLASH_PUSH      = 8,
    SLASH_DASH      = 4.5,
    SLASH_TIMES     = { 0.24, 0.12, 0.26 },   -- wind-up, strike, recover
    SLASH_COOLDOWN  = 0.5,
    SLASH_BOX       = { 1.2, 1.4 },     -- half width and half height of what a swipe hits
    SLASH_FX_SIZE   = 2.1,

    -- RIP IN HALF: both hands grab the living, one by the chest and one by the hips, and pull
    RIP_RANGE       = 1.75,
    RIP_CHANCE      = 0.45,             -- chance each attack is a rip (always, once its target is weak)
    RIP_WEAK_HP     = 45,
    RIP_GRAB_TIME   = 0.35,
    RIP_TIME        = 1.4,
    RIP_DPS         = 45,
    RIP_TORN        = 0.45,             -- torn once the halves are this much further apart than normal
    RIP_COOLDOWN    = 3.0,

    -- EATING: opens its jaw and eats a kill piece by piece
    EAT_CORPSES     = true,
    EAT_PARTS       = 3,
    CHEWS           = 4,
    CHEW_TIME       = 0.32,
    EAT_HEAL        = 70,
    EAT_RANGE       = 6,

    -- SHAPESHIFT: a copy of the living it grabs is made; after eating, it walks in that shape
    SHAPESHIFT      = true,
    SHIFT_TIME      = 0.7,
    DISGUISE_TIME   = 25,
    REVEAL_RANGE    = 1.9,
    DISGUISE_SPEED  = 0.9,
    COPY_PARK_Y     = 90,               -- the copy waits this far above the map until it is used

    -- ITS LIFE
    HEALTH          = 500,
    DAMAGE_TAKEN    = 1.0,              -- share of each collider's lost health taken off its health
    REGEN           = 4,                -- health per second, 3 s after the last hit
    DOWN_TIME       = 7,                -- lies at 0 health this long, then gets back up
    REVIVE_HP       = 0.6,
    LIMB_BREAK      = 60,               -- damage to one limb collider that breaks that limb
    LIMB_HEAL       = 20,               -- a broken limb sets itself back after this long
    LIMP            = 0.55,             -- speed with one broken leg
    BONE_LEN        = 0.24,
    BONE_GAP        = 0.10,             -- the broken piece hangs this far off
    HURT_FLASH      = 0.2,
    STAGGER_DMG     = 25,               -- one hit this big makes it flinch

    -- EFFECTS
    BLOOD_SIZE      = 0.55, BLOOD_LIFE = 0.65, BLOOD_SPEED = { 0.6, 2.6 },
    SHAKE_ON        = true,

    -- living detection and safety limits
    SCAN_EVERY      = 0.25,
    TRIG_LIST_MAX   = 60,
    MAX_ROOTS       = 16,
    MAX_PARTS       = 24,
    NOT_LIVING_KEYWORDS = { "chip", "trigger", "synth", "controller", "crate", "box" },
    CALL_BUDGET     = 150,
    SEND_POS        = 0.004, SEND_ANG = 0.3, SEND_SCALE = 0.04, SEND_ALPHA = 0.07,

    -- sound: 6 hidden synthesizers
    SOUND_ON        = true,
    SOUND_VOLUME    = 1.0,
    NOTE_MIN        = 0.05,
    SYNTH_INPUTS    = { "synth", "synth2", "synth3", "synth4", "synth5", "synth6" },
    WAVE = { sine = 0, square = 1, triangle = 2, noise = 3 },
    -- { seconds, wave, start pitch, pitch change per second, lowest, highest, wobble, wobble speed,
    --   volume, fade-in, hold, fade-out }      (pitch: A4 = 1)
    CUE = {
        roar     = { 1.10, "square",   0.30, -0.10, 0.18, 0.34, 0.05, 23, 85, 0.06,  0.60, 0.40 },
        roar2    = { 1.00, "noise",    0.55, -0.20, 0.30, 0.60, 0.08, 31, 65, 0.05,  0.55, 0.40 },
        growl    = { 0.60, "triangle", 0.22, 0.0,   0.18, 0.26, 0.04, 28, 55, 0.08,  0.30, 0.20 },
        whoosh   = { 0.20, "noise",    0.60, 2.0,   0.50, 1.20, 0,    0,  60, 0.02,  0.05, 0.12 },
        slash    = { 0.18, "triangle", 0.90, -2.6,  0.20, 1.00, 0,    0,  85, 0.004, 0.04, 0.13 },
        tear     = { 0.70, "noise",    0.80, -0.6,  0.30, 0.90, 0.20, 17, 80, 0.03,  0.40, 0.25 },
        crunch   = { 0.16, "noise",    1.30, -3.0,  0.40, 1.40, 0,    0,  80, 0.002, 0.04, 0.11 },
        snap     = { 0.12, "square",   1.80, -6.0,  0.50, 1.90, 0,    0,  80, 0.002, 0.02, 0.09 },
        thud     = { 0.35, "sine",     0.30, -0.45, 0.08, 0.34, 0,    0,  95, 0.005, 0.08, 0.25 },
        hurt     = { 0.30, "triangle", 0.45, -0.8,  0.16, 0.50, 0,    0,  70, 0.008, 0.07, 0.20 },
        shift    = { 0.60, "sine",     0.25, 1.20,  0.20, 1.00, 0.10, 12, 60, 0.05,  0.30, 0.25 },
        step     = { 0.08, "noise",    0.35, -1.0,  0.20, 0.40, 0,    0,  40, 0.002, 0.02, 0.05 },
    },
    CUE_JITTER   = 0.08,
    CUE_ROAR     = { "roar", "roar2" },
    CUE_GROWL    = { "growl" },
    CUE_SLASH    = { "whoosh", "slash" },
    CUE_HIT      = { "slash", "crunch" },
    CUE_TEAR     = { "tear", "growl" },
    CUE_RIPPED   = { "tear", "snap", "crunch" },
    CUE_CHEW     = { "crunch" },
    CUE_BREAK    = { "snap", "crunch" },
    CUE_SET      = { "snap" },
    CUE_HURT     = { "hurt" },
    CUE_DOWN     = { "thud", "hurt" },
    CUE_SHIFT    = { "shift", "crunch" },
    CUE_STEP     = { "step" },

    -- sprite carriers in the save, found by their sorting order (orders step by 10)
    ORD_HANDB = 27000, ORD_FOREB = 27010, ORD_UARMB = 27020, ORD_FOOTB = 27030, ORD_SHINB = 27040,
    ORD_THIGHB = 27050, ORD_WAIST = 27060, ORD_MIDDLE = 27070, ORD_FOOTF = 27080, ORD_SHINF = 27090,
    ORD_THIGHF = 27100, ORD_TORSO = 27110, ORD_NECK = 27120, ORD_JAW = 27130, ORD_SKULL = 27140,
    ORD_UARMF = 27150, ORD_FOREF = 27160, ORD_HANDF = 27170,
    -- effects: { kind, picture, first sorting order, how many }
    FX = {
        { k = "bone",   tex = "w12",    o = 27300, n = 10 },
        { k = "dust",   tex = "dust",   o = 27500, n = 12 },
        { k = "blood1", tex = "blood1", o = 27700, n = 4 },
        { k = "blood2", tex = "blood2", o = 27800, n = 4 },
        { k = "blood3", tex = "blood3", o = 27900, n = 4 },
        { k = "blood4", tex = "blood4", o = 28000, n = 4 },
        { k = "slash",  tex = "slash",  o = 28200, n = 3 },
    },
    -- pixel size of each texture
    TEX = { w01_skull = { 91, 59 }, w01_jaw = { 91, 59 }, w02 = { 21, 23 }, w03 = { 66, 59 }, w04 = { 32, 31 },
            w05 = { 34, 32 }, w06 = { 31, 53 }, w07 = { 48, 100 }, w08 = { 57, 39 }, w09 = { 36, 69 },
            w10 = { 44, 70 }, w11 = { 63, 64 }, w12 = { 26, 22 }, dust = { 48, 40 }, blood1 = { 77, 77 },
            blood2 = { 77, 79 }, blood3 = { 87, 78 }, blood4 = { 77, 89 }, slash = { 128, 96 } },
    BONE_PX         = { 9, 8 },         -- the bone's own pixels inside its picture (the rest is empty)
    CARRIER_SCAN_PER_TICK = 120,

    EXPOSE_STATE = false,
}
