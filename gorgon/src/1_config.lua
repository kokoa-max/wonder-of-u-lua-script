--[[
  GORGON MELON for Melon Sandbox: the game's own melon with living snakes for hair. Whoever looks into his eyes turns to stone.

  THE BUTTON (one, on the right side of the screen)
    TAKE OFF   one of his snakes bites the bandage and pulls it off his eyes. From now on every living that looks at them recoils in fright and turns to stone,
               from the head down to the feet. The snake keeps the bandage in its mouth.
    PUT ON     his snake lays the bandage over his eyes again: nobody is in danger any more. Whoever is stone stays stone.

  THE RULES OF HIS LOOK
    * Every living that looks towards him turns to stone, on both sides of him (his snakes look after his back). One that looks away hears the snakes hiss, turns round after a
      moment, and then it is too late (TURN_ROUND = false: it is safe for as long as it looks away).
    * Something tall between his eyes and theirs protects them (WALLS_PROTECT).
    * Livings that lie on the ground or fly through the air are safe until they stand.
    * A living that you are still dragging out of the menu is not there yet: nothing happens to it before you have let go of it and it has landed (see WHO IS REALLY THERE).
    * As in the old story, the power is in the head: it still works when it is cut off.

  THE STATUES are the livings themselves: each one keeps its own body and its own shape (a cactus keeps its spikes), turns dark and is covered with single stone pixels, one on each
  pixel of its body. CUSTOM MODS have bodies of their own, so they are covered with many rocks instead: each part of a mod is measured, and its rocks are as wide and as long as that
  part is. All statues stay where they are for ever. Hit one hard with something heavy and it breaks: a hard hit knocks its upper half off, a very hard one breaks all of it.

  HE IS A REAL MELON of the game, and you see it as it is: its own head, its own skin, its health, its blood and its own walking. The script only adds the snakes, the bandage and a
  small light in its eye. Pull him, throw him, let him walk: the snakes and the ends of the bandage swing with him. If he is gone, the button makes a new one.

  Everything important can be changed right here.
]]
local CONFIG = {
    NAME            = "Gorgon Melon",
    TICKS           = 120,              -- how many times a second the chip looks for a new picture to draw (the save is built with the same number)

    -- HIS LOOK ----------------------------------------------------------------------------------------------------------------------------------------------
    START_BANDAGED  = true,             -- he wears the bandage at the start
    RANGE           = 12,               -- so far his look reaches (metres)
    RANGE_UP        = 4,                -- ... and so far up or down
    GAZE_TIME       = 0.25,             -- a living that looks towards him turns to stone after so many seconds
    TURN_ROUND      = true,             -- a living with its back to him turns round and looks (false: it is safe while it looks away)
    TURN_TIME       = 1.1,              -- ... after so many seconds
    WALLS_PROTECT   = true,             -- something tall between his eyes and theirs protects them
    WALL_MIN        = 0.9,              -- things smaller than this never protect (metres)
    AT_ONCE         = 2,                -- so many turn to stone at the same time
    MAX_SPEED       = 3.5,              -- livings that fly faster than this wait until they have landed (metres a second)
    UPRIGHT         = 0.55,             -- how upright a living must stand (1 = straight, 0 = lying)
    FALLING         = 0.8, LANDED = 0.2,                    -- one that falls faster than this (metres a second) is safe until it has been on its feet for so many seconds

    -- WHO IS REALLY THERE? While you drag a living out of the menu the game shows a see-through copy of it, keeps that copy, and makes every new living of that kind from it. So the
    -- copy must never be touched: whatever is done to it, every one you place later is born with it. A copy is perfectly stiff. A real living never is: it sways, its neck bends a
    -- little all the time. Nobody can turn to stone before he has moved by himself
    LIFE_BEND       = 0.25,             -- a neck that has bent by so many degrees belongs to somebody who lives (a real one needs a tenth of a second for it)
    LIFE_FRESH      = 1.5,              -- ... and it must have done so in the last so many seconds
    PUSH            = 0.5,              -- one that stands there without the least movement gets a tiny push against its hand: a real arm gives way (metres a second)
    HAND_TIME       = 3,                -- a new one is not even looked at while a finger is on the screen (for so many seconds at most: you may be holding a joystick)

    -- THE STATUES -------------------------------------------------------------------------------------------------------------------------------------------
    BREAKABLE       = true,             -- hard hits break them
    BREAK_SPEED     = 6.0,              -- how fast the thing must be that hits it (metres a second)
    BREAK_IMPULSE   = 8.0,              -- its speed x its weight must be at least this
    BREAK_WHOLE     = 2.2,              -- so many times harder: all of the statue breaks, not only its upper half
    BREAK_GRACE     = 0.6,              -- a fresh statue cannot break for so many seconds
    BREAK_HEALTH    = 0.30,             -- it also breaks when so much of its health is gone all at once (explosions)
    -- the living's own colours are made dark (1 = as they are, 0 = black). Red, green and blue always by the same amount: so nothing can turn blue, whatever picture a mod or your
    -- own skins put on it. SKIN_DARK = its skin while it turns; REST_DARK = what still sticks out when the stone lies on it: hair, clothes, a tail, a leaf, the spikes of a cactus
    SKIN_DARK       = 0.40, REST_DARK = 0.28,
    -- CUSTOM MODS and everybody else who is not built like the game's melon (and the game's own livings when all twelve statues of stone pixels are standing) are covered with groups of
    -- fitted stones: one group for each part of the body, made as wide and as long as that part. (When all stones are used up, a living only turns dark and stays frozen)
    ROCKS           = true,             -- (false: every living gets the stone pixels of a melon)
    ROCK_DIFFERENT  = 0.035,            -- a body whose parts are so far from the ones of his own melon (metres, on average) counts as built differently
    ROCK_GROW       = 1.10,             -- the picture of a part is a little bigger than the box it touches things with: so are its rocks
    ROCK_BACK       = 0.74,             -- the rocks on the arm and the leg behind are darker (1 = as drawn)
    ROCK_STRETCH    = { 0.42, 2.8 },    -- so small and so big a group of stones may get (1 = as drawn)
    ROCK_ORDER      = 3300, ROCK_MOST = 40,                 -- their drawing order while they lie on somebody (16 numbers for each statue); more than all groups of one kind
    TURN_TO_STONE   = 1.05,             -- so many seconds it takes, from the first fright to the last stone pixel

    -- THE BANDAGE ------------------------------------------------------------------------------------------------------------------------------------------
    BANDAGE_TIME    = 0.95,             -- so many seconds it takes to pull it off or lay it on
    NOTICE          = 7,                -- with the bandage on the snakes turn to livings that come nearer than this (they smell them)

    -- THE MELON --------------------------------------------------------------------------------------------------------------------------------------------
    MELON_ALIAS     = "living_melon",   -- the game's own name for it
    MELON_AT        = { 0, 0.8 },       -- where he appears, from the middle of the screen (metres)
    MELON_TRIES     = 5, MELON_RETRY = 2.5,

    -- HIS SNAKES -----------------------------------------------------------------------------------------------------------------------------------------
    -- on = the part of the body it grows from; at = where on it (metres, forward and up from its middle); dir = which way it goes there (degrees, 0 = forward,
    -- 90 = up); up = which side its back is on (1 or -1); rise = how it lifts itself when his eyes are bare (degrees); sway = how much it winds, speed = how quickly;
    -- long = how long it is (1 = as drawn); turns = it swings over to the other side when somebody is there
    SNAKES = {
        -- his hair, behind the head (dark ones). The first one carries the bandage: it has more joints, because it has to bend all the way back to the knot
        { name = "carrier", on = "Head", kind = "hc", at = { -0.092, 0.050 }, dir = 172, bend = { -22, -14, -10 }, up = -1, rise = -16, sway = 10, speed = 2.1 },
        { on = "Head", kind = "hb", at = { -0.098, -0.046 }, dir = 204, up = -1, rise = -20, sway = 9,  speed = 1.9 },
        { on = "Head", kind = "hy", at = {  0.020, 0.100 }, dir = 98,  up = 1,  rise = 4,   sway = 10, speed = 2.3, long = 1.15, turns = true },
        -- his hair, in front (green ones)
        { on = "Head", kind = "ha", at = { -0.086, 0.082 }, dir = 150, up = -1, rise = -12, sway = 10, speed = 2.2 },
        { on = "Head", kind = "hx", at = { -0.048, 0.096 }, dir = 108, up = -1, rise = -4,  sway = 11, speed = 2.7, long = 1.05 },
        { on = "Head", kind = "ha", at = { -0.004, 0.100 }, dir = 84,  up = -1, rise = 0,   sway = 11, speed = 2.4, long = 1.1, turns = true },
        { on = "Head", kind = "hx", at = {  0.040, 0.096 }, dir = 78,  up = 1,  rise = 8,   sway = 11, speed = 2.9 },
        { on = "Head", kind = "ha", at = {  0.080, 0.080 }, dir = 26,  up = 1,  rise = 16,  sway = 10, speed = 2.5, long = 0.95 },
        -- the big golden one, wound round his leg and his belly
        { name = "gold", on = "MiddleBody", kind = "g", at = { 0.078, 0.074 }, dir = 60, up = 1, rise = 6, sway = 7, speed = 1.5, turns = true },
        -- a green one round his arm, a dark one round his leg
        { on = "HandF", kind = "hd", at = { 0.052, 0.046 }, dir = 38, up = 1,  rise = 14,  sway = 10, speed = 2.0 },
        { on = "LowerLegF", kind = "he", at = { 0.044, 0.016 }, dir = 44, up = 1,  rise = 14,  sway = 9,  speed = 1.7 },
    },
    -- the pieces of each kind of snake: { picture, how long (dots of the picture), how much it turns from its root to its end (degrees, + = its back is on the outside) }; the last
    -- one is its head: { picture, the place of its neck joint, seen from the middle of the picture (dots, forward and up), which way the neck goes there (degrees), its mouth }
    BODY = {
        ha = { { "ha_a", 10, 80 }, { "ha_b", 9, -80 }, { "ha_head", -6.6, -2.4, 48, 8.0, -1.0, "ha_bite" } },                        -- winds, its head goes on along its way
        hx = { { "ha_b", 9, -80 }, { "ha_a", 10, 80 }, { "ha_head", -6.6, -2.4, 48, 8.0, -1.0, "ha_bite" } },                        -- rises and bends its head over
        hb = { { "hb_a", 10, 80 }, { "hb_b", 9, -80 }, { "hb_head", -6.6, -2.4, 48, 8.0, -1.0, "hb_bite" } },
        hy = { { "hb_b", 9, -80 }, { "hb_a", 10, 80 }, { "hb_head", -6.6, -2.4, 48, 8.0, -1.0, "hb_bite" } },
        hc = { { "hb_link", 7, 0 }, { "hb_link", 7, 0 }, { "hb_link", 7, 0 }, { "hb_head", -6.6, -2.4, 48, 8.0, -1.0, "hb_bite" } },
        hd = { { "ha_b2", 9, -80 }, { "ha_head2", -6.6, -2.4, 48, 8.0, -1.0 } },
        he = { { "hb_b2", 9, -80 }, { "hb_head2", -6.6, -2.4, 48, 8.0, -1.0 } },
        g  = { { "g_b", 15, -84 }, { "g_a", 14, 84 }, { "g_head", -9.6, -2.5, 19, 11.5, 0.0, "g_bite" } },
    },
    GRAB            = { 150, 215, 285, 368 },               -- how the carrier bends when it bites into the knot (degrees)
    SOFT            = 1.0,              -- how much the snakes swing when he moves (0 = stiff)
    HISS_EVERY      = { 2.5, 6.0 },     -- now and then one of them hisses, after so many seconds
    HISS_ALERT      = { 0.35, 0.9 },    -- ... while his eyes are bare and somebody is near

    -- WHERE THE COILS LIE on his body: picture, part of the body, forward, up (metres from its middle)
    COILS = {
        { "g_thigh", "LegF", 0.000, -0.030 }, { "g_coil", "MiddleBody", 0.000, 0.010 }, { "a_arm", "HandF", 0.000, 0.000 }, { "b_arm", "LowerLegF", 0.000, -0.030 },
    },
    TAIL_AT         = { "LegF", -0.055, -0.085, 236 },      -- the golden one's tail: part, forward, up, which way it hangs

    -- HIS HEAD: where things sit on it (metres, forward and up from its middle)
    EYE_AT          = { 0.049, 0.010 },                     -- (the black dot of the game's own melon)
    MANE_AT         = { 0.000, 0.000 },
    BAND_AT         = { 0.000, 0.008 },
    KNOT_AT         = { -0.112, 0.004 },
    GLOW_SIZE       = 0.30, GLOW_LIGHT = 1.0,               -- the light in his eye (metres; 0..1)

    -- THE PICTURES: { kind, first drawing order (+10 for each next one), how many }. Lower numbers are drawn behind higher ones; the game's own livings are between -2 and 2.
    -- (Those below 0 belong behind him: as soon as they are found they get BEHIND + 1, + 2 ... )
    BEHIND = -20,
    PICS = {
        { "hb_link", -990, 3 }, { "hb_a", -960, 2 }, { "hb_b", -940, 2 }, { "hb_head", -920, 3 }, { "hb_bite", -890, 1 }, { "mane", -880, 1 }, { "g_tail", -870, 1 },
        { "stone1_low", 3000, 4 }, { "stone1_top", 3040, 4 }, { "stone2_low", 3080, 4 }, { "stone2_top", 3120, 4 }, { "stone3_low", 3160, 4 }, { "stone3_top", 3200, 4 },
        -- (the rocks for the mods, 14 groups for each of them. Orders 3300 to 3590 are kept free for them: there they go while they lie on somebody)
        { "rkc1", 4500, 6 }, { "rkc2", 4560, 6 }, { "rka1", 4620, 11 }, { "rka2", 4730, 11 }, { "rkl1", 4840, 8 }, { "rkl2", 4920, 8 }, { "rkb1", 5000, 9 }, { "rkb2", 5090, 9 },
        { "rkh1", 5180, 6 }, { "rks1", 5240, 10 },
        { "g_thigh", 3600, 1 }, { "b_arm", 3610, 1 }, { "hb_b2", 3620, 1 }, { "hb_head2", 3630, 1 }, { "g_coil", 3640, 1 },
        { "a_arm", 3710, 1 }, { "ha_b2", 3720, 1 }, { "ha_head2", 3730, 1 }, { "g_a", 3740, 1 }, { "g_b", 3750, 1 }, { "g_head", 3760, 1 }, { "g_bite", 3770, 1 },
        { "glow", 3780, 1 }, { "tail1", 3790, 2 }, { "tail2", 3810, 2 }, { "band", 3830, 1 }, { "knot", 3840, 1 },
        { "ha_a", 3850, 5 }, { "ha_b", 3900, 5 }, { "ha_head", 3950, 5 }, { "ha_bite", 4000, 2 },
        { "rock1", 4300, 2 }, { "rock2", 4320, 2 }, { "rock3", 4340, 2 }, { "rock4", 4360, 2 }, { "dust", 4380, 3 }, { "grit", 4410, 2 }, { "glint", 4430, 2 },
    },

    -- SOUND --------------------------------------------------------------------------------------------------------------------------------------------------
    SOUND_ON        = true,
    SOUND_VOLUME    = 1.0,              -- everything louder or quieter (0.5 = half)
    SOUND_LIMIT     = 400,              -- the synthesizers' highest volume as it is stored in the save (the game's own is 100). If the game takes it, the sounds are
    SOUND_BOOST     = 3,                -- played so many times louder; the chip asks the game once at the start. If the game does not take it, everything stays at 100 %
    CUE_JITTER      = 0.05,             -- each time a little different (0..1)
    SYNTH_INPUTS    = { "synth", "synth2", "synth3", "synth4", "synth5", "synth6", "synth7", "synth8" },
    WAVE = { sine = 0, square = 1, triangle = 2, noise = 3 },
    -- a sound: { kind, its notes (or, for hiss, how many synthesizers), volume, fade-in, hold, fade-out (seconds), comes so much later, trembles so much (0..1), so fast }
    CUE = {
        hiss    = { "noise",    2,                 62, 0.050, 0.120, 0.260, 0, 0.30, 70 },
        hissall = { "noise",    3,                100, 0.060, 0.420, 0.620, 0, 0.35, 64 },
        rattle  = { "noise",    1,                 60, 0.030, 0.500, 0.300, 0.10, 0.95, 150 },
        cloth   = { "noise",    2,                 60, 0.020, 0.050, 0.120 },
        cloth2  = { "noise",    2,                 55, 0.010, 0.030, 0.110, 0.40 },
        ting    = { "sine",     { 2.90 },          80, 0.002, 0.040, 0.520 },
        dread   = { "triangle", { 0.50, 0.53, 0.75 }, 90, 0.120, 0.250, 0.900 },
        grind   = { "noise",    2,                100, 0.050, 0.420, 0.180, 0.10, 0.85, 95 },
        crack1  = { "square",   { 0.62 },         100, 0.001, 0.012, 0.040, 0.12 },
        crack2  = { "square",   { 0.48 },         100, 0.001, 0.014, 0.050, 0.30 },
        crack3  = { "square",   { 0.40 },         100, 0.001, 0.016, 0.060, 0.47 },
        thud    = { "square",   { 0.40, 0.40 },   100, 0.001, 0.030, 0.140, 0.72 },
        burst   = { "noise",    3,                100, 0.001, 0.060, 0.420 },
        burst2  = { "square",   { 0.40, 0.52 },   100, 0.001, 0.040, 0.160 },
        pebble  = { "noise",    1,                 70, 0.001, 0.010, 0.030, 0.36 },
        pebble2 = { "noise",    1,                 60, 0.001, 0.010, 0.030, 0.55 },
        pebble3 = { "noise",    1,                 45, 0.001, 0.010, 0.030, 0.78 },
    },
    CUE_HISS        = { "hiss" },
    CUE_OFF         = { "cloth", "cloth2" },
    CUE_BARE        = { "hissall", "dread", "rattle" },
    CUE_ON          = { "cloth", "cloth2" },
    CUE_CAUGHT      = { "ting", "grind", "crack1", "crack2", "crack3", "thud" },
    CUE_BREAK       = { "burst", "burst2", "pebble", "pebble2", "pebble3" },

    -- WIRES AND THE PANEL -------------------------------------------------------------------------------------------------------------------------------------
    CHIP_INPUT      = "self_chip", PAD_INPUT = "pad",
    BUTTON_NAMES    = { off = "TAKE OFF", on = "PUT ON" },

    -- LOOKING ROUND --------------------------------------------------------------------------------------------------------------------------------------------
    SCAN_EVERY      = 2.0,              -- the list of all things of the map is looked through this often (seconds), and at once when something new has appeared
    COUNT_EVERY     = 0.15,             -- the game is asked this often how many things there are (seconds)
    ASK_AGAIN       = { 0.4, 1.5, 6, 40 },                  -- a thing that did not look like a living is looked at again after so many seconds
    LOOK_NEAR       = 0.07, LOOK_FAR = 0.35,                -- a living near him is looked at this often (seconds), others this often
    MAX_LIVINGS     = 32, MAX_WALLS = 24,

    -- SMOOTHNESS AND THE GAME'S LIMITS --------------------------------------------------------------------------------------------------------------------------
    LEAST_TIME      = 0.006,            -- never more than one drawing in this time (about 160 a second), however fast the game is
    CALL_BUDGET     = 120,              -- game calls for one drawn picture. Past this nothing is turned or resized any more, but each piece still goes to its place
    -- a picture is only moved, turned or resized again when it is this far off (metres, degrees, share of its size): less than that nobody can see
    SEND_CALM       = { 0.0022, 1.1, 0.03 }, SEND_BUSY = { 0.007, 7, 0.12 }, BUSY = { 30, 110 },
    -- when the game holds the chip up because of its memory (MEMORY OVERLOAD), it does less by itself: so many times larger steps, and so many seconds between two drawings
    EASY            = { { 2, 0.015 }, { 3.5, 0.03 }, { 6, 0.06 } }, EASY_GAP = 0.35, EASY_BACK = 25,      -- (after so many quiet seconds he tries it the full way again)
    PARK_UP         = 40,               -- hidden pictures wait this far above him
    BODY_TEMP       = 22, FIRE_HOT = 25,
    EXPOSE_STATE    = false,            -- (for my tests)
}
