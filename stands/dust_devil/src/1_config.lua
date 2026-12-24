--[[
  DUST DEVIL, a stand for Melon Sandbox. Its power is the SPIN: everything it hits keeps turning.

  A melon spawns as its user and the stand whirls out of the dust behind it. It floats, it only moves and fights inside
  a sphere of 3 metres round its user (LEASH), and while it is out its user is wrapped in an aura with your kanji
  floating up round it.

  YOUR PANEL (comes with the save):
    joystick  sends the stand about inside its 3 m sphere (it comes back when you let go)
    STAND     calls it out of a whirl of dust / sends it away again
    PUNCH     one blow a press: left, right, an uppercut that lifts, a kick that sends it flying
    DRILL     its forearm starts to spin like a drill: it bores into the living, then hurls it away SPINNING, and the
              spin stays in the living for SPIN_TIME seconds and goes on hurting it
    BARRAGE   it catches the living, holds it still in the air and buries it under a storm of fists that go right through
              it; the living is let go only by the last, drilling blow
    SCREWS    five spinning screws that steer after the living, bore in, and keep turning in it
    TWISTER   it whirls round on its axis and throws out a whirlwind that lifts livings and loose things, whirls them
              about and slams them down
    GUARD     a great spinning wheel in front of its user, up / down. It also guards BY ITSELF the moment its user is
              attacked or something flies at it
    AUTO      it fights by itself whoever comes near its user, on / off
    RESET     everything back to the start; a new user if the old one is dead
  With nobody in reach every move is still made, into the air. A move pressed while it is away calls it out first.

  STAND AND USER ARE ONE: the damage one takes, the other feels. Both are far tougher than a normal melon: only part of
  every hit is kept (DURABILITY, still less behind the guard), its user is never thrown far, and a deadly blow is
  survived once every few seconds. If its user dies all the same, the stand crumbles to dust with it.

  OTHER STANDS (The Gold and the older ones too): blows that meet in the air clash, barrages against barrages are decided
  by the last punch, and a blow that lands on another stand hurts its user.

  LIGHT ON THE GAME: 30 ticks a second, about 100 pictures, a limited number of game calls a tick (CALL_BUDGET). Making
  these bigger brings the game's MEMORY OVERLOAD warning.

  Settings are below. Distances in metres unless they say pixels, times in seconds, angles in degrees.
]]
local CONFIG = {
    NAME            = "Dust Devil",
    TICKS           = 30,

    -- SIZE: metres per picture pixel (it is about 195 pixels tall: 0.0105 makes it 2 m)
    PX              = 0.0105,

    -- ITS USER: a melon that spawns with it
    MELON_ALIAS     = "living_melon",
    USER_SPAWN      = { -1.0, 0.8 },    -- where it appears, from the middle of the screen
    USER_TRIES      = 4,                -- if the game gives it none after so many tries, it takes the nearest living
    USER_RETRY      = 3,
    FOLLOW_OFFSET   = { 0.85, 0.88 },   -- where it floats: behind its user, and above its chest
    LEASH           = 3,                -- it only moves and fights this close to its user
    REACH_MAX       = 3.9,              -- ...so it can hit what is this close to its user
    SMOOTH          = { 0.26, 0.09 },   -- how softly it glides: at rest, and in a fight (seconds)
    BOB             = 0.055,            -- how much it bobs as it floats
    RETURN_AFTER    = 0.9,              -- after a move it stays this long, then floats back

    -- STAND AND USER ARE ONE
    DURABILITY      = 0.4,              -- the share of every hit that its user really takes (1 = like a normal melon)
    GUARD_TAKEN     = 0.12,             -- ...behind the guard
    LAST_STAND      = 6,                -- a deadly blow is survived once in this many seconds (0 = never)...
    LAST_STAND_HP   = 45,               -- ...with this much health left
    KNOCK_MAX       = 4.5,              -- its user is never thrown faster than this (m/s)...
    KNOCK_MAX_GUARD = 1.8,              -- ...behind the guard
    STAND_HITBOX    = { 0.6, 1.1 },     -- half its width and height: what flies into it hurts it
    IMPACT_DAMAGE   = 1.2,              -- damage for each m/s of what flies into it
    THREAT_RANGE    = 4.5, THREAT_SPEED = 6,

    -- SUMMON: the pieces whirl in out of a spiral, one after another
    SUMMON_TIME     = 0.95, DISMISS_TIME = 0.7, DEATH_TIME = 1.8,

    -- PUNCH: { left, right, uppercut, kick }. The first three keep it in reach, the kick sends it flying
    PUNCH_TIME      = { 0.30, 0.30, 0.46, 0.44 },
    PUNCH_DAMAGE    = { 15, 15, 22, 30 },
    PUNCH_PUSH      = { { 1.6, 0.5 }, { 1.6, 0.5 }, { 0.8, 6.0 }, { 16, 4.5 } },      -- forward, up (m/s)
    PUNCH_REACH     = 0.95,
    PUNCH_COMBO     = 1.1,              -- a press within this time is the next blow of the row
    HIT_STOP        = 0.07,             -- a heavy blow stands still this long as it lands

    -- DRILL
    DRILL_WIND      = 0.34, DRILL_THRUST = 0.12, DRILL_BORE = 0.85,
    DRILL_REACH     = 1.35,             -- how far in front of its chest it holds the living it bores into
    DRILL_DAMAGE    = 7, DRILL_EVERY = 0.1, DRILL_END = 30,
    DRILL_LAUNCH    = { 17, 7 },
    DRILL_COOLDOWN  = 2.5,
    SPIN_TIME       = 4.5,              -- the spin stays in the living this long...
    SPIN_DAMAGE     = 5, SPIN_EVERY = 0.35,
    SPIN_TURN       = 520,              -- ...and turns it this fast (degrees a second)
    SPIN_SIZE       = 1.0,

    -- BARRAGE
    BARRAGE_TIME    = 2.8,
    BARRAGE_HOLD    = 1.2,              -- the living is held this far in front of its chest...
    BARRAGE_LOW     = -0.12,            -- ...this much higher or lower
    BARRAGE_CATCH   = 2.0,
    BARRAGE_EVERY   = 0.085,            -- a blow lands this often
    BARRAGE_DAMAGE  = 6, BARRAGE_HARD = 13, BARRAGE_HARD_EVERY = 4,
    BARRAGE_END     = 35,
    BARRAGE_THROW   = true,             -- the last blow hurls it away (false: it drops to the ground)
    BARRAGE_LAUNCH  = { 20, 8 },
    BARRAGE_COOLDOWN = 4,
    FISTS           = 9,                -- how many flying fists are drawn at once
    FIST_SIZE       = 1.05, FIST_SPREAD = 0.78, FIST_LIFE = 0.13,
    HOLD_PULL       = 11, HOLD_MAX = 13, LIMB_KICK = { 4, 8 }, LIMB_DAMP = 0.5,

    -- SCREWS
    SCREW_COUNT     = 5, SCREW_EVERY = 0.06, SCREW_SPEED = 16, SCREW_FAN = 70, SCREW_STEER = 420,    -- (degrees a second it can turn after its prey)
    SCREW_SEEK      = 13, SCREW_LIFE = 1.1, SCREW_SIZE = 1.15,
    SCREW_DAMAGE    = 14, SCREW_IN = 3.2, SCREW_TURN_DAMAGE = 4, SCREW_TURN_EVERY = 0.45,
    SCREW_COOLDOWN  = 1.6,

    -- TWISTER
    TWISTER_WHIRL   = 0.55,             -- it turns round on its axis this long, then the whirlwind is there
    TWISTER_TIME    = 3.2, TWISTER_HEIGHT = 2.7, TWISTER_WIDTH = { 0.55, 2.2 },
    TWISTER_RADIUS  = 1.7, TWISTER_LIFT = 1.9,
    TWISTER_LIVINGS = 3, TWISTER_THINGS = 4,
    TWISTER_DAMAGE  = 4, TWISTER_EVERY = 0.4, TWISTER_SLAM = 34, TWISTER_SLAM_SPEED = 19,
    TWISTER_COOLDOWN = 6,

    -- GUARD
    GUARD_FRONT     = 0.95,             -- how far in front of its user it floats
    GUARD_MAX       = 8, GUARD_REST = 1.5,                      -- how long it can hold the wheel, and how long it rests after that
    GUARD_AUTO      = true, GUARD_AUTO_TIME = 1.3,              -- it guards by itself when its user is attacked
    GUARD_AFTER     = 1.2,              -- (after you put the guard down it waits this long before it guards by itself)
    GUARD_PUSH      = 8, GUARD_EVERY = 0.22,
    RUSH_DIST       = 2.2, RUSH_SPEED = 4,

    -- AUTO
    START_AUTO      = false,
    AUTO_RANGE      = 3.7,              -- it goes for livings this close to its user...
    AUTO_SCREWS     = 9,                -- ...and shoots at those this close

    -- REAL BLADES: hidden real spears of the game are driven through what the drill, the screws and the barrage hit
    REAL_BLADES     = true, BLADE = "spear", BLADE_POOL = 3, BLADE_GAP = 0.25, BLADE_EVERY = 3,
    BLADE_SPEED     = 30, BLADE_BACK = 0.45, BLADE_LIFE = 0.1, BLADE_TIP = 0,
    PARK_Y          = 90,

    -- OTHER STANDS (the same numbers as in The Gold, so a clash is fair)
    CLASH_RANGE     = 2.8,
    CLASH_POWER     = { jab = 1.5, punch = 3.0, stab = 2.2, barrage = 1.0 },
    CLASH_FIRST     = 0.4, CLASH_MARGIN = 0.5, CLASH_HOLD = 0.3, CLASH_END = 25,
    STAGGER_DIST    = 1.0, STAND_ROOM = 0.9,

    -- THE AURA of its user, and your kanji
    AURA_ON         = true, AURA_COL = { 0.30, 0.95, 0.88 }, AURA_SIZE = { 1.5, 2.4 }, AURA_ALPHA = 0.36, AURA_DROP = -0.25,
    AURA_WISP       = 0.2,
    KANJI_ON        = true, KANJI_EVERY = 0.55, KANJI_SIZE = { 0.55, 0.85 }, KANJI_LIFE = 1.15,

    -- BLOOD, SHAKE
    BLOOD_ON        = true, BLOOD_SIZE = 0.5, BLOOD_LIFE = 0.55,
    SHAKE_ON        = true,

    -- ITS SKELETON, in the pixels of its pictures: a = the joint it hangs from, b = the joint at its other end
    BONE = {
        head  = { a = { 34.5, 40 }, b = { 34, 10 } }, chest = { a = { 24.5, 40 }, b = { 25, 6 } }, mid = { a = { 16, 25 }, b = { 16, 3 } },
        hips  = { a = { 19, 16 }, b = { 19, 4 } },    uarm  = { a = { 12, 7 }, b = { 13, 33 } },   farm = { a = { 15, 7 }, b = { 15, 56 } },
        thigh = { a = { 14, 8 }, b = { 15, 45 } },    shin  = { a = { 13, 9 }, b = { 13, 51 } },   boot = { a = { 13.5, 4 }, b = { 13.5, 22 } },
        wheel = { a = { 18, 18 }, b = { 18, 30 } },
        strip1 = { a = { 8.5, 1 }, b = { 8.5, 55 } }, strip2 = { a = { 8, 1 }, b = { 8, 55 } },    strip3 = { a = { 7, 1 }, b = { 7, 55 } },
    },
    SHOULDER        = { F = { 15, 14 }, B = { 36, 12 } },       -- on the chest's picture
    HIP             = { F = { 14.5, 20 }, B = { 24.5, 18 } },   -- on the hips' picture
    STRIP_AT        = { { 11, 6 }, { 8, 6 }, { 31, 6 } },
    CHEST_UP        = 52,               -- the middle of its chest is this many pixels above its waist joint (that is "where it is")
    BACK_SHADE      = 0.62,             -- its far arm and leg are this much darker

    -- YOUR LIVINGS AND THINGS: how it senses them (two hidden Triggers of the game)
    TRIG_LIVING     = { 34, 16, 0 }, TRIG_ALL = { 14, 10, 1 }, TRIG_WIGGLE = 0.04, TRIG_LIST_MAX = 200,
    SCAN_EVERY      = 0.25, KEEP_FAR = 40, MAP_EVERY = 3, WHOLE_PARTS = 4, MAX_ROOTS = 12, MAX_OBJS = 10, MAX_PARTS = 24,
    BODY_WORDS      = { "head", "body", "arm", "leg", "hand", "foot", "torso", "neck" }, LIVING_MIN_PARTS = 3, CLASSIFY_PER_SCAN = 1,
    NOT_LIVING_KEYWORDS = { "chip", "trigger", "synth", "controller", "lamp", "sensor" },
    NEVER_TOUCH     = { "ground", "floor", "terrain", "map", "wall", "chip", "lua", "trigger", "synth", "controller" },
    OBJ_MAX_SIZE    = 3.0,

    -- WORK LIMIT: at most this many game calls a tick (effects wait first); if the game is slow the limit goes down by itself
    CALL_BUDGET     = 112, GOVERNOR = true, GOVERNOR_STEP = 0.18, GOVERNOR_STEPS = 3,
    SEND_POS        = 0.005, SEND_ANG = 0.5, SEND_SCALE = 0.05, SEND_ALPHA = 0.07, COLOR_AGAIN = 4,
    PARK_HIDDEN     = true, PARK_UP = 45, CARRIER_SCAN_PER_TICK = 12,
    BODY_TEMP       = 22, FIRE_HOT = 25,                        -- (the chip itself is kept cool: a burnt chip stops everything)

    -- THE PANEL
    PAD_INPUT       = "pad", CHIP_INPUT = "self_chip", JOY_NAME = "MOVE", JOY_DEAD = 0.2, JOY_SPEED = 7.5, JOY_HOLD = 1.2,
    BUTTONS         = { "stand", "punch", "drill", "barrage", "screws", "twister", "guard", "auto", "reset" },
    BUTTON_NAMES    = { stand = "STAND", punch = "PUNCH", drill = "DRILL", barrage = "BARRAGE", screws = "SCREWS", twister = "TWISTER", guard = "GUARD", auto = "AUTO", reset = "RESET" },

    -- SOUND: 6 hidden synthesizers. { seconds, wave, pitch it starts at, change a second, lowest, highest, wobble, wobble speed,
    -- volume, fade in, hold, fade out }  (pitch 1 = the note A4)
    SOUND_ON        = true, SOUND_VOLUME = 1.0, NOTE_MIN = 0.05, CUE_JITTER = 0.08,
    SYNTH_INPUTS    = { "synth", "synth2", "synth3", "synth4", "synth5", "synth6" },
    WAVE            = { sine = 0, square = 1, triangle = 2, noise = 3 },
    CUE = {
        thud     = { 0.24, "sine",     0.24, -0.72, 0.06, 0.28, 0,    0,   96, 0.006, 0.05, 0.18 },
        strike   = { 0.24, "triangle", 0.56, -1.50, 0.14, 0.64, 0,    0,   90, 0.008, 0.05, 0.18 },
        slap     = { 0.20, "triangle", 0.44, -1.35, 0.12, 0.60, 0,    0,   80, 0.008, 0.04, 0.15 },
        smash    = { 0.34, "triangle", 0.22, -0.52, 0.07, 0.28, 0,    0,   96, 0.008, 0.09, 0.24 },
        crack    = { 0.26, "triangle", 0.72, -1.85, 0.14, 0.78, 0,    0,   90, 0.008, 0.06, 0.19 },
        hurt     = { 0.30, "sine",     0.54, -0.92, 0.16, 0.66, 0,    0,   84, 0.008, 0.07, 0.22 },
        breakup  = { 0.52, "triangle", 0.62, -0.85, 0.14, 0.72, 0.09, 34,  90, 0.01,  0.16, 0.35 },
        boom     = { 1.10, "sine",     0.32, -0.22, 0.07, 0.36, 0,    0,   98, 0.02,  0.38, 0.70 },
        whoosh   = { 0.24, "noise",    0.45, 1.70,  0.30, 1.10, 0,    0,   66, 0.03,  0.05, 0.16 },
        whirlUp  = { 0.95, "noise",    0.14, 0.95,  0.12, 1.10, 0.05, 22,  84, 0.12,  0.45, 0.38 },
        whirlDown = { 0.70, "noise",   0.90, -1.05, 0.12, 0.95, 0.05, 22,  78, 0.03,  0.25, 0.40 },
        spinUp   = { 0.50, "square",   0.22, 1.45,  0.20, 0.95, 0.03, 60,  58, 0.05,  0.33, 0.12 },
        drill    = { 0.95, "square",   0.86, 0.12,  0.80, 1.00, 0.06, 95,  60, 0.02,  0.78, 0.15 },
        grind    = { 0.90, "noise",    0.80, -0.30, 0.45, 0.95, 0.22, 70,  78, 0.01,  0.72, 0.17 },
        zing     = { 0.16, "triangle", 1.50, 4.00,  1.40, 2.30, 0.20, 90,  70, 0.004, 0.03, 0.12 },
        ding     = { 0.18, "sine",     2.20, -1.60, 1.40, 2.40, 0,    0,   64, 0.002, 0.02, 0.15 },
        wind     = { 1.50, "noise",    0.15, 0.08,  0.10, 0.40, 0.06, 9,   86, 0.20,  0.85, 0.45 },
        wheel    = { 0.45, "triangle", 0.45, 1.10,  0.40, 1.00, 0.20, 120, 74, 0.01,  0.25, 0.18 },
        clang    = { 0.34, "square",   0.95, -0.70, 0.55, 1.00, 0.12, 160, 64, 0.003, 0.05, 0.28 },
        bell     = { 0.90, "sine",     1.50, -0.20, 1.20, 1.60, 0,    0,   72, 0.005, 0.20, 0.68 },
    },
    -- which of them play together (at most 6)
    SND_SUMMON = { "whirlUp", "boom" }, SND_READY = { "strike", "bell" }, SND_AWAY = { "whirlDown" }, SND_DEATH = { "breakup", "whirlDown" },
    SND_SWING = { "whoosh" }, SND_JAB = { "strike", "thud" }, SND_KICK = { "smash", "crack" }, SND_UPPER = { "smash", "crack", "boom" },
    SND_SPINUP = { "spinUp" }, SND_THRUST = { "whoosh" }, SND_DRILL = { "drill", "grind" }, SND_LAUNCH = { "smash", "crack", "boom" },
    SND_FAST = { "slap" }, SND_HARD = { "strike", "thud" }, SND_SCREWS = { "zing", "whoosh" }, SND_SCREW_IN = { "ding", "slap" },
    SND_TWIST = { "whirlUp" }, SND_WIND = { "wind" }, SND_SLAM = { "boom", "smash" }, SND_GUARD = { "wheel" }, SND_DEFLECT = { "clang" },
    SND_HURT = { "hurt" }, SND_CLASH = { "clang", "smash", "boom" }, SND_CLASH_FAST = { "clang" }, SND_NOTYET = { "thud" }, SND_AUTO = { "bell" },

    -- ITS PICTURES (sizes in pixels), and in which order they lie over each other (every picture holder in the save is found
    -- by its order: o, o + 10, o + 20 ...)
    TEX = {
        d_head = { 62, 44 }, d_chest = { 50, 44 }, d_mid = { 32, 28 }, d_hips = { 38, 28 }, d_wheel = { 36, 36 }, d_uarm = { 25, 38 }, d_farm = { 30, 60 },
        d_thigh = { 29, 50 }, d_shin = { 26, 56 }, d_boot = { 42, 23 }, d_strip1 = { 17, 60 }, d_strip2 = { 16, 60 }, d_strip3 = { 14, 60 },
        x_fist = { 78, 32 }, x_drill1 = { 112, 64 }, x_drill2 = { 112, 64 }, x_drill3 = { 112, 64 }, x_spin = { 96, 96 }, x_screw = { 50, 16 }, x_wind = { 128, 44 },
        x_star = { 64, 64 }, x_shield = { 136, 136 }, ring = { 128, 128 }, dust = { 48, 40 }, shard = { 20, 20 }, orb = { 32, 32 }, aura = { 64, 96 },
        kanji1 = { 128, 113 }, kanji2 = { 128, 89 }, kanji3 = { 81, 128 }, kanji4 = { 128, 104 }, kanji5 = { 111, 128 },
        blood1 = { 77, 77 }, blood2 = { 77, 79 }, blood3 = { 87, 78 }, blood4 = { 77, 89 },
    },
    PIECES = {
        { kind = "uarmB",  tex = "d_uarm",   o = 15000 }, { kind = "farmB",  tex = "d_farm",   o = 15010 }, { kind = "wheelB", tex = "d_wheel",  o = 15020 },
        { kind = "shinB",  tex = "d_shin",   o = 15030 }, { kind = "thighB", tex = "d_thigh",  o = 15040 }, { kind = "bootB",  tex = "d_boot",   o = 15050 },
        { kind = "strip2", tex = "d_strip2", o = 15060 }, { kind = "mid",    tex = "d_mid",    o = 15070 }, { kind = "shinF",  tex = "d_shin",   o = 15080 },
        { kind = "thighF", tex = "d_thigh",  o = 15090 }, { kind = "bootF",  tex = "d_boot",   o = 15100 }, { kind = "hips",   tex = "d_hips",   o = 15110 },
        { kind = "strip1", tex = "d_strip1", o = 15120 }, { kind = "strip3", tex = "d_strip3", o = 15130 }, { kind = "head",   tex = "d_head",   o = 15140 },
        { kind = "chest",  tex = "d_chest",  o = 15150 }, { kind = "uarmF",  tex = "d_uarm",   o = 15160 }, { kind = "farmF",  tex = "d_farm",   o = 15170 },
        { kind = "wheelF", tex = "d_wheel",  o = 15180 },
    },
    FX = {
        { k = "aura",   tex = "aura",     o = 14000, n = 2 }, { k = "orb",    tex = "orb",      o = 14050, n = 5 },
        { k = "kanji1", tex = "kanji1",   o = 14100, n = 2 }, { k = "kanji2", tex = "kanji2",   o = 14120, n = 2 }, { k = "kanji3", tex = "kanji3",   o = 14140, n = 2 },
        { k = "kanji4", tex = "kanji4",   o = 14160, n = 2 }, { k = "kanji5", tex = "kanji5",   o = 14180, n = 2 },
        { k = "fist",   tex = "x_fist",   o = 16000, n = 9 }, { k = "shield", tex = "x_shield", o = 16150, n = 1 },
        { k = "drill1", tex = "x_drill1", o = 16200, n = 1 }, { k = "drill2", tex = "x_drill2", o = 16210, n = 1 }, { k = "drill3", tex = "x_drill3", o = 16220, n = 1 },
        { k = "screw",  tex = "x_screw",  o = 16300, n = 6 }, { k = "ring",   tex = "ring",     o = 16500, n = 3 }, { k = "dust",   tex = "dust",     o = 16600, n = 7 },
        { k = "shard",  tex = "shard",    o = 16700, n = 6 },
        { k = "blood1", tex = "blood1",   o = 16800, n = 3 }, { k = "blood2", tex = "blood2",   o = 16830, n = 3 }, { k = "blood3", tex = "blood3",   o = 16860, n = 3 },
        { k = "blood4", tex = "blood4",   o = 16890, n = 3 }, { k = "star",   tex = "x_star",   o = 17000, n = 6 }, { k = "spin",   tex = "x_spin",   o = 17100, n = 4 },
        { k = "wind",   tex = "x_wind",   o = 17200, n = 9 },
    },
    EXPOSE_STATE = false,
}
