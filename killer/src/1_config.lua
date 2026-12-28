--[[
    OUTIS, a killer for Melon Sandbox (Lua chip)

    Nobody (that is what his name means) wears a black suit so that he leaves no traces, and white gloves so that he leaves no scent. His only weapon is a golden handle with a chain. For every
    attack a number from 1 to 9 rolls above his head, and a black liquid pours out of the handle and takes the shape of that weapon:

        1  lance             a straight thrust that throws you far away
        2  hatchet           up from below while he already turns his back to you; or he sinks into a flat disc of ink and is behind you
        3  stiletto          on one leg, then one very quick stab
        4  bastard sword     in both hands from behind his head down to the ground; or low through you with violet lightning round his legs
        5  rapier            drawn back like a bow, straight through you
        6  hammer            he leaps and comes down with it: the ground jumps, everybody near is thrown up
        7  greatsword        longer than he is tall; one huge blow down from his shoulder
        8  whip              it catches you from far away and pulls you to him
        9  scythe            behind you, and once all the way round him

    WHO HE GOES FOR: exactly one living carries his mark, and he stays on that one. Whoever hits him gets an answer: greatsword, lance, bastard sword.
    THE GOLDEN PHASE: golden flames, blue cuts. Eight quick attacks into the whole group (the one with the mark is kept for the end), then the scythe and one last cut across the whole screen.

    YOUR BUTTONS: joystick (he walks calmly) - ATTACK (press it again and again: he goes on with the next weapon, up to four in a row) - GOLDEN - MARK (the next living) - RUN - JUMP -
    AUTO (he fights on his own; touch the joystick and you have control again).

    All settings are below. Lengths are metres, times are seconds. Nothing under the settings has to be changed.
]]
---------------------------------------------------------------------
-- 0. SETTINGS
---------------------------------------------------------------------
local CONFIG = {
    NAME            = "Outis",
    PX              = 0.0084,           -- metres for one pixel of his drawing: 208 pixels tall = 1.75 m
    SPAWN_OFFSET    = { 0.0, 1.5 },     -- where he appears, seen from the chip
    -- MOVING
    WALK_SPEED      = 1.7,              -- his calm walk
    WALK_LEAST      = 0.7,              -- ...when the joystick is only just pushed
    RUN_SPEED       = 7.0,              -- with RUN on
    RUN_LEAST       = 0.6,
    START_RUN       = false,            -- RUN is on from the start
    ACCEL           = 0.16,             -- how quickly he reaches his speed (0..1 in 1/60 s)
    JUMP_SPEED      = 7.5, JUMP_COOLDOWN = 0.5,
    TURN_TIME       = 0.12,
    JOY_NAME        = "MOVE", JOY_DEAD = 0.18, JOY_FULL = 0.92, JOY_FLAT = 0.5, JOY_UP = 0.72,
    JOY_JUMP        = false,            -- true: he also jumps when the joystick is pushed up
    JOY_STALE       = 0.6,              -- (only if the game does not tell whether your thumb is on the joystick: the very same value for so long means it is not)

    -- HIS WEAPONS --------------------------------------------------
    WEAPONS         = { 1, 2, 3, 4, 5, 6, 7, 8, 9 },        -- which numbers can come (never the same one twice in a row)
    MOVES           = { { 1 }, { 2, 10 }, { 3 }, { 4, 11 }, { 5 }, { 6 }, { 7 }, { 8 }, { 9 } },     -- the hatchet and the bastard sword have two moves each; one of them is taken by chance
    --                  lance hatch. stil. bast. rapier hammer great. whip  scythe  hatchet 2, bastard sword 2
    DAMAGE          = { 85,   70,   60,   110,  80,   130,  150,  65,   90,   75,   85 },
    REACH           = { 2.35, 1.50, 1.85, 1.90, 1.95, 1.75, 2.60, 3.25, 2.10, 1.50, 1.95 },     -- how far it hits, from his middle
    STAND           = { 1.60, 0.95, 1.30, 1.20, 1.30, 1.20, 1.70, 2.35, 0.85, 0.80, 1.20 },     -- how far from his target he stands when he strikes
    THROW           = { { 13.0, 3.0 }, { 1.5, 6.0 }, { 2.0, 0.6 }, { 5.0, 3.5 }, { 2.5, 2.0 }, { 2.0, 7.5 }, { 3.0, -4.0 }, { -6.5, 1.6 }, { 4.5, 3.0 }, { 4.0, 2.0 }, { 3.0, 2.2 } },     -- how fast who he hits flies off (along his way, up)
    HEAVY           = { true, false, false, true, false, true, true, false, true, false, false },    -- a hard hit: more blood, a big burst of fire, everything stands still for longer
    HAMMER_WIDE     = 1.9,              -- the hammer: so far to both sides of where it lands everybody is hit
    LEAP            = 1.15,             -- ...and so high he leaps with it
    WHIP_HOLDS      = 0.45,             -- the whip keeps who it caught for so long, while it pulls
    ROLL_TIME       = 0.34,             -- the number rolls for so long before the first attack...
    ROLL_NEXT       = 0.15,             -- ...and before each further one
    NUMBER_STAYS    = 0.75,             -- then it stays above his head
    FORM_TIME       = 0.20,             -- the liquid needs so long to take the shape of the weapon
    MELT_TIME       = 0.22,             -- ...and to flow back into the handle
    STRETCH         = 1.0,              -- how much his weapons are drawn out while they move (0 = never, 1 = as I made it, 1.5 = more). Standing still they always look exactly as they are drawn
    CHAIN_MOST      = 4,                -- so many attacks in a row at most (ATTACK pressed again and again)
    SPEED           = 1.0,              -- everything he does with a weapon, quicker or slower
    SEEK            = 16,               -- so far he looks for a target
    COOLDOWN        = 0.25,             -- after the last attack of a row
    RUN_IN          = 26,               -- how fast he shoots at his target (metres a second)
    SIDES           = 0.45,             -- so often he is on the other side of his target for the next attack
    HITS_FRIENDS    = true,             -- whoever stands in the way of a weapon is hit too, not only his target
    -- his answer when somebody hits him
    COUNTER         = true,
    COUNTER_WITH    = { 7, 1, 4 },      -- these weapons, one after the other
    COUNTER_LEAST   = 4,                -- a hit has to hurt so much
    COUNTER_PAUSE   = 5,                -- seconds until he answers again
    COUNTER_FAR     = 14,               -- the one who is nearest within this distance gets it
    COUNTER_AUTO    = false,            -- true: he only answers while AUTO is on
    -- THE GOLDEN PHASE
    GOLDEN_COOLDOWN = 12,
    GOLDEN_HITS     = 8,                -- so many quick attacks...
    GOLDEN_SPEED    = 1.55,             -- ...so much quicker than usual
    GOLDEN_DAMAGE   = 1.25,             -- everything hurts so much more in it
    GOLDEN_FLURRY   = 5,                -- then the scythe goes round so many times
    GOLDEN_LAST     = 420,              -- the damage of the last cut
    GOLDEN_WIDE     = 9,                -- so far to both sides the last cut goes
    GOLDEN_BLUE     = { 0.55, 0.78, 1.0 },      -- the colour of all cuts in it
    WEAPON_BLUE     = { 0.72, 0.86, 1.25 },     -- ...and of the liquid
    GOLDEN_FAR      = 9,                -- how far around his target the others may be
    -- HIS MARK
    MARK_ON         = true,
    MARK_SIZE       = 0.52,

    -- THE GAME'S OWN BLADES go along with his weapon, hidden: they make real wounds and cut limbs off
    REAL_BLADES     = true,
    BLADE           = "energy_saber",   -- for the heavy cuts: it cuts limbs off
    BLADE_LIGHT     = "sword",          -- for all the others
    BLADE_POOL      = { 3, 4 },         -- so many of each are kept ready
    BLADE_GAP       = 0.18, BLADE_LIFE = 0.30, BLADE_TIP = 0,
    SABER_SWITCH    = true, SABER_SPEED = 26, SABER_BACK = 0.40,
    PARK_Y          = 90,
    BLOOD_SIZE      = 0.10,             -- a drop (metres)
    BLOOD_FAN       = 1.0,              -- the blood that flies out of a cut: how big (0 = none)...
    BLOOD_LIFE      = 0.56,             -- ...and how long it can be seen (seconds)

    -- AUTO: he fights on his own
    START_AUTO      = false,
    AUTO_SEEK       = 24,
    AUTO_WAIT       = { 0.5, 1.1 },     -- he stands before his target and only looks at it for so long
    AUTO_GOLDEN     = 26,               -- about so many seconds between two golden phases in AUTO
    AUTO_FAR        = 3.2,              -- he walks until he is so near, the rest is one dash
    AUTO_CHASE      = 1.4,              -- he walks after somebody for so long at most, then he is simply there
    AUTO_ROW        = { 1, 2, 3, 4 },   -- so many attacks in a row the first time, the second time ... then from the beginning
    AUTO_RUN        = 9,                -- further away than this he runs
    WANDER_SPEED    = 1.0,

    -- HEALTH
    HEALTH          = 1000,
    REGEN           = 0,                -- health back each second when nothing hit him for 4 seconds
    DAMAGE_TAKEN    = 1.0, HIT_MOST = 400,
    HIT_LEAST       = 6,                -- a hit that the game gives no damage for counts as this much
    HIT_IGNORE      = 0.8,              -- less than this is no hit
    HIT_TOUCH       = 8,                -- damage while something slow only leans on him counts from this much
    HIT_RUN         = 25,               -- ...and this hard while he runs into them
    HURT_BLUNT      = true,             -- fists, bats, hammers, thrown and falling things hurt him too
    BLUNT_DAMAGE    = 2.0,              -- x how fast it came at him x its weight
    BLUNT_SPEED     = 4, BLUNT_SLOW = 2.5, BLUNT_FAST = 25, BLUNT_HEAVY = { 0.7, 12 },
    BLUNT_GAP       = 0.3, BLUNT_MINE = 0.9, BLUNT_LOOK = { 3.2, 8 }, BLUNT_LOOKS = 4, BLUNT_SUDDEN = 10,
    BLUNT_NOT       = { "bullet", "pellet", "laserbeam" },
    BLUNT_TOOLS     = { "saw", "drill", "grind" },
    HURT_FLASH      = 0.22, HURT_RED = { 1.0, 0.36, 0.32 },
    HURT_TIME       = 0.34,             -- so long he staggers
    HURT_LEAST      = 4,                -- (only a hit that hurts so much)
    HURT_AGAIN      = 0.5,              -- (under constant fire he is himself again for so long between two of them)
    FALL            = { 0.34, 0.42 },   -- at 0 health: he sways for so long, then he needs so long to fall on his back
    POOL            = 1.55,             -- the pool of ink that runs out under him: how wide (metres to each side, 0 = none)
    REVIVE_AFTER    = 1.4,              -- lying on the ground: after so long any button brings him back
    REVIVE_TIME     = 0,                -- more than 0: he comes back by himself after so many seconds

    -- HOW HE MOVES (pixels of his drawing, degrees)
    STRIDE          = { 108, 330 },     -- a double step: walking, running
    STEPS           = { 1.15, 2.7 },    -- double steps a second at most
    STANCE          = { 0.60, 0.34 },   -- the part of a step a foot is on the ground
    STEP_LIFT       = { 6, 34 }, HEEL = { 11, 12 }, TOES = { 22, 58 },
    CROUCH          = { 1.5, 15 }, BOB = { 1.4, 4.0 },
    LEAN            = { 1.5, 30 },      -- how far he bends forward
    RUN_BLEND       = { 2.6, 5.0 },     -- from this speed on he runs
    ARM_SWING       = { 9, 13 },        -- how far his arms swing
    ARM_BEND        = { 7, 24 },        -- how much his elbows bend
    ARM_BACK        = { 0, 62 },        -- running they trail behind him
    LOOK            = { 0.85, 0.80 },   -- how much his head stays upright when he bends
    BENT            = 24,               -- a knee or an elbow that is bent more than this comes to a sharp corner
    SHOULDER        = { 6, 4, 5 },      -- his shoulder is not nailed to his chest: so far it slides forward, back and up when he moves his arm
    IDLE_EVERY      = { 5, 10 },        -- now and then, when he only stands there, he looks at the handle or round himself

    -- EFFECTS
    COPY_ALPHA      = 0.80, FADE = 0.30,
    COPY_INK        = { 0.13, 0.15, 0.24 }, COPY_BLUE = { 0.40, 0.62, 1.0 },            -- the colour of the copies he leaves behind, normally and in the golden phase
    NIGHT           = 0.80,             -- how dark it gets for the last cut
    HIT_STOP        = 1.0,              -- how much of the moment in which everything stands still when he hits
    SHAKE_ON        = true,
    SHAKE           = 0.75,             -- how much the camera trembles when he hits (0 = not at all)
    KICK            = 0.70,             -- how far a big hit pushes the camera along the cut (0 = not at all)
    CAMERA          = true,             -- the camera goes nearer for the last cut of the golden phase (false: it stays where you have it)
    FLAMES          = 1.0,              -- how high the golden flames are (0 = none)

    -- SOUND: hidden synthesizers. Struck and torn steel, the hiss of the air, the gurgle of the liquid, dry ticks for the number
    SOUND_ON        = true,
    SOUND_VOLUME    = 1.0,              -- everything louder or quieter (0.5 = half)
    SOUND_BOOST     = 4,                -- played so many times louder; the chip asks the game once at the start. If the game does not take it, everything stays at 100 %
    SOUND_LIMIT     = 400,
    SYNTH_INPUTS    = { "synth", "synth2", "synth3", "synth4", "synth5", "synth6", "synth7", "synth8", "synth9", "synth10",
                        "synth11", "synth12", "synth13", "synth14", "synth15", "synth16", "synth17", "synth18", "synth19", "synth20" },
    WAVE = { sine = 0, square = 1, triangle = 2, noise = 3 },
    -- one sound: { its wave, its notes (or how many synthesizers hiss together), volume, fades in, stays, dies away, comes later, trembles (0..1), how fast, how torn }
    CUE = {
        step     = { "noise",    2,                    46, 0.001, 0.012, 0.040 },
        step2    = { "noise",    4,                    49, 0.001, 0.018, 0.050 },
        heel     = { "square",   { 0.90, 0.68 },       34, 0.001, 0.008, 0.030 },
        thud     = { "square",   { 0.56, 0.56, 0.48 }, 90, 0.001, 0.030, 0.070 },
        -- the number rolls (dry ticks), and stands
        tick     = { "square",   { 2.30, 1.70 },       62, 0.001, 0.007, 0.020 },
        tock     = { "square",   { 2.99, 2.24, 1.50 }, 95, 0.001, 0.014, 0.070 },
        coin     = { "square",   { 2.99, 2.67 },       60, 0.001, 0.040, 0.420, 0.03, 0, 0, 0.02 },
        -- the liquid: it gurgles out of the handle, snaps tight, and is swallowed again
        gurgle   = { "triangle", { 0.62, 0.50, 0.40 }, 95, 0.020, 0.120, 0.060, 0, 0.85, 70, 0.55 },
        slosh    = { "noise",    3,                    70, 0.030, 0.060, 0.080, 0, 0.70, 55 },
        tight    = { "noise",    5,                   100, 0.001, 0.012, 0.045 },
        gulp     = { "triangle", { 0.80, 0.60 },       80, 0.010, 0.050, 0.060, 0.02, 0.60, 48, 0.50 },
        chain    = { "square",   { 2.83, 2.24 },       44, 0.001, 0.006, 0.034, 0.04 },
        chain2   = { "square",   { 2.52, 2.99 },       38, 0.001, 0.006, 0.034, 0.11 },
        -- TORN AIR
        whip     = { "noise",    5,                   100, 0.001, 0.032, 0.080 },
        swish    = { "noise",    3,                   100, 0.030, 0.030, 0.150 },
        swish2   = { "noise",    3,                   100, 0.035, 0.070, 0.220 },
        tear     = { "noise",    4,                   100, 0.001, 0.130, 0.240, 0, 0.75, 110 },
        hack     = { "noise",    4,                   100, 0.001, 0.090, 0.320 },
        tail     = { "noise",    2,                    80, 0.010, 0.300, 1.100, 0.10, 0.25, 19 },
        -- TORN AND STRUCK STEEL
        shred    = { "square",   { 2.99, 2.99, 2.99 }, 100, 0.001, 0.045, 0.080, 0, 0, 0, 0.25 },
        shred2   = { "square",   { 2.72, 2.72, 2.72 }, 100, 0.001, 0.050, 0.090, 0, 0, 0, 0.32 },
        shred3   = { "square",   { 2.99, 2.99, 2.99 }, 100, 0.001, 0.140, 0.280, 0, 0.35, 95, 0.36 },
        shred4   = { "square",   { 2.30, 2.30 },       100, 0.001, 0.110, 0.240, 0, 0.35, 120, 0.34 },
        steel1   = { "square",   { 2.99, 2.99, 2.57, 2.57, 2.25, 2.25 }, 100, 0.001, 0.034, 0.110 },
        steel2   = { "square",   { 2.83, 2.83, 2.45, 2.45, 2.08, 2.08 }, 100, 0.001, 0.034, 0.100 },
        steel3   = { "square",   { 2.69, 2.69, 2.16, 2.16 }, 100, 0.001, 0.028, 0.090 },
        long1    = { "square",   { 2.99, 2.99, 2.57, 2.57, 2.16, 2.16 }, 100, 0.001, 0.080, 0.520, 0, 0, 0, 0.05 },
        ring     = { "square",   { 2.99, 2.45 },       60, 0.001, 0.070, 0.750, 0, 0, 0, 0.04 },
        needle   = { "square",   { 2.99, 2.99, 2.83 }, 100, 0.001, 0.020, 0.130 },
        snip     = { "square",   { 2.99, 2.45 },       100, 0.001, 0.016, 0.046 },
        -- the whip: its end is faster than sound, that is the crack; the hammer: a block of steel on the ground
        lash     = { "noise",    8,                   100, 0.001, 0.008, 0.036, 0.03 },
        lash2    = { "square",   { 2.99, 2.99, 2.24 }, 100, 0.001, 0.008, 0.050, 0.03, 0, 0, 0.20 },
        bang     = { "square",   { 1.68, 1.12, 0.75, 0.56 }, 100, 0.001, 0.050, 0.420, 0, 0, 0, 0.10 },
        -- THE WEIGHT of a heavy blow, and the flesh
        weight   = { "square",   { 1.06, 1.06, 1.06 }, 100, 0.001, 0.040, 0.110, 0, 0, 0, 0.22 },
        weight2  = { "square",   { 0.68, 0.68, 0.68 }, 100, 0.001, 0.060, 0.200, 0, 0, 0, 0.16 },
        quake    = { "square",   { 0.50, 0.46, 0.42 }, 100, 0.001, 0.110, 0.420, 0.01, 0.55, 60, 0.20 },
        rip      = { "noise",    4,                   100, 0.001, 0.060, 0.120, 0, 0.80, 150 },
        crack    = { "noise",    2,                   100, 0.001, 0.020, 0.050 },
        spray    = { "noise",    4,                    80, 0.004, 0.040, 0.076, 0.12, 0.70, 90 },
        -- he is gone, he is there
        close    = { "noise",    6,                   100, 0.055, 0.010, 0.012 },
        snap     = { "noise",    6,                   100, 0.001, 0.016, 0.050, 0.060 },
        snap2    = { "square",   { 2.83, 2.16, 1.50 }, 80, 0.001, 0.010, 0.040, 0.060 },
        bolt     = { "noise",    5,                   100, 0.001, 0.090, 0.120, 0, 0.95, 240 },
        bolt2    = { "square",   { 1.90, 1.27 },       80, 0.001, 0.060, 0.090, 0, 0.95, 190, 0.60 },
        -- the golden phase
        gather   = { "noise",    8,                   100, 0.260, 0.070, 0.030 },
        heart    = { "square",   { 0.56, 0.52, 0.48 }, 80, 0.001, 0.024, 0.050, 0.06 },
        heart2   = { "square",   { 0.52, 0.48, 0.45 }, 80, 0.001, 0.030, 0.060, 0.24 },
        roar     = { "noise",    6,                   100, 0.040, 0.260, 0.900, 0, 0.45, 23 },
        gold     = { "square",   { 2.99, 2.24, 1.50 }, 78, 0.020, 0.080, 0.900, 0.05, 0, 0, 0.02 },
        hum      = { "triangle", { 2.99, 2.83, 2.69 }, 26, 0.250, 0.300, 0.070 },
        void     = { "triangle", { 0.40, 0.42, 0.60 }, 90, 0.060, 0.500, 0.300, 0, 0.30, 9 },
    },
    CUE_JITTER   = 0.05,                -- every time a little lower, by up to this much
    CUE_STEP     = { "step", "heel" }, CUE_RUN = { "step2" }, CUE_JUMP = { "swish" }, CUE_LAND = { "thud", "step2" },
    CUE_TICK     = { "tick" }, CUE_NUMBER = { "tock", "coin" },
    CUE_POUR     = { "gurgle", "slosh", "chain" }, CUE_TIGHT = { "tight", "chain2" }, CUE_MELT = { "gulp" },
    CUE_GO       = { "close", "swish2" }, CUE_GONE = { "close", "gulp" }, CUE_THERE = { "snap", "snap2" },
    CUE_BITE     = { "shred", "weight", "rip" }, CUE_SLAM = { "long1", "weight", "weight2", "hack" },
    CUE_SWING    = {                    -- the sound of each move (the numbers of MOVES)
        { "crack", "shred3", "tear" }, { "whip", "steel2", "swish" }, { "needle", "crack" }, { "whip", "long1", "swish2" }, { "needle", "tear", "swish2" }, { "swish2", "whip", "tear" },
        { "whip", "weight2", "swish2", "quake" }, { "lash", "lash2", "chain", "swish" }, { "shred4", "steel2", "swish2" }, { "whip", "steel1", "swish" }, { "bolt", "steel1", "tear" },
    },
    CUE_HAMMER   = { "bang", "quake", "weight2", "weight", "hack" }, CUE_PULL = { "chain", "chain2", "swish" },
    CUE_BOLT     = { "bolt", "bolt2" },
    CUE_HURT     = { "weight", "rip", "crack" }, CUE_ANSWER = { "heart", "heart2", "chain" },
    CUE_WAKE     = { "gather", "gold", "heart", "heart2" }, CUE_FLARE = { "roar", "long1", "weight2" }, CUE_ROUND = { "shred4", "steel2", "swish" },
    CUE_HIGH     = { "ring", "hum" }, CUE_DARK = { "void" }, CUE_LAST = { "long1", "shred3", "shred4", "weight", "hack", "tail" }, CUE_AFTER = { "quake", "spray", "tail" },
    CUE_DOWN     = { "weight", "rip", "crack", "spray", "heart2" }, CUE_FALL = { "weight2", "weight", "hack", "thud", "rip", "tail" }, CUE_BACK = { "snap", "gold" },
    CUE_BUTTON   = { "tick", "chain" },

    -- HIS PICTURES in the save: { piece, picture, drawing order }. The higher the number, the further in front
    -- (a second number: his far forearm in front of his chest, or a weapon behind his head)
    PIECES = {
        { "hand_far", "hand_far", 5700, 5820 }, { "elbow_far", "elbow_far", 5702, 5822 }, { "fore_far", "fore_far", 5705, 5825 }, { "arm_far", "arm_far", 5710 },
        { "foot_far", "foot_far", 5715 }, { "knee_far", "knee_far", 5717 }, { "shin_far", "shin_far", 5720 }, { "thigh_far", "thigh_far", 5725 },
        { "foot", "foot", 5730 }, { "knee", "knee", 5732 }, { "shin", "shin", 5735 }, { "thigh", "thigh", 5740 }, { "waist", "waist", 5745 }, { "belly", "belly", 5750 },
        { "head", "head", 5770 }, { "chest", "chest", 5775 }, { "handle", "handle", 5850 }, { "hand", "hand", 5855 }, { "elbow", "elbow", 5857 }, { "fore", "fore", 5860 }, { "arm", "arm", 5865 },
    },
    -- the effects: { name, picture, drawing order of the first one (each further one 10 more), how many }
    FX = {
        { "night", "night", 5400, 1 }, { "floor", "night", 5401, 1 }, { "disc", "disc", 5410, 1 }, { "ringB", "ringB", 5420, 1 }, { "smoke", "smoke", 5430, 2 },
        { "flame1", "flame1", 5451, 1 }, { "flame2", "flame2", 5452, 1 }, { "flame3", "flame3", 5453, 1 }, { "flame4", "flame4", 5454, 1 },
        { "c_run", "c_run", 5460, 2 }, { "c_cut", "c_cut", 5480, 2 }, { "c_stand", "c_stand", 5500, 1 }, { "feather", "feather", 5510, 1 }, { "bolt", "bolt", 5520, 2 },
        { "cutK", "cutK", 5540, 2 }, { "rib1", "rib1", 6000, 2 }, { "rib2", "rib2", 6020, 1 }, { "flakes", "flakes", 6030, 2 },
        { "blood", "blood", 6050, 8 }, { "gore1", "gore1", 6131, 1 }, { "gore2", "gore2", 6132, 1 }, { "gore3", "gore3", 6133, 1 }, { "gore4", "gore4", 6134, 1 },
        { "ringF", "ringF", 6140, 1 }, { "shock", "shock", 6150, 2 },
        -- (the big lights lie behind him and his weapon, so that both stand out dark against them)
        { "blast", "blast", 5560, 1 }, { "thrust", "thrust", 5570, 2 }, { "cutA", "cutA", 5590, 2 }, { "cutB", "cutB", 5610, 2 },
        { "sparks", "sparks", 6240, 2 }, { "glow", "glow", 6260, 2 }, { "star", "star", 6280, 2 }, { "mark", "mark", 6300, 1 }, { "giant", "giant", 6310, 1 },
        { "n1", "n1", 6320, 1 }, { "n2", "n2", 6330, 1 }, { "n3", "n3", 6340, 1 }, { "n4", "n4", 6350, 1 }, { "n5", "n5", 6360, 1 }, { "n6", "n6", 6370, 1 }, { "n7", "n7", 6380, 1 }, { "n8", "n8", 6390, 1 },
        { "n9", "n9", 6400, 1 },
        -- the liquid weapons: three moments in which each one takes its shape, and the finished one (w8e = the whip stretched out). They lie in front of his body, behind the handle and his fingers
        { "w1a", "w1a", 5780, 1 }, { "w1b", "w1b", 5781, 1 }, { "w1c", "w1c", 5782, 1 }, { "w1d", "w1d", 5783, 1 },
        { "w2a", "w2a", 5784, 1 }, { "w2b", "w2b", 5785, 1 }, { "w2c", "w2c", 5786, 1 }, { "w2d", "w2d", 5787, 1 },
        { "w3a", "w3a", 5788, 1 }, { "w3b", "w3b", 5789, 1 }, { "w3c", "w3c", 5790, 1 }, { "w3d", "w3d", 5791, 1 },
        { "w4a", "w4a", 5792, 1, 5751 }, { "w4b", "w4b", 5793, 1, 5752 }, { "w4c", "w4c", 5794, 1, 5753 }, { "w4d", "w4d", 5795, 1, 5754 },
        { "w5a", "w5a", 5796, 1 }, { "w5b", "w5b", 5797, 1 }, { "w5c", "w5c", 5798, 1 }, { "w5d", "w5d", 5799, 1 },
        { "w6a", "w6a", 5800, 1, 5755 }, { "w6b", "w6b", 5801, 1, 5756 }, { "w6c", "w6c", 5802, 1, 5757 }, { "w6d", "w6d", 5803, 1, 5758 },
        { "w7a", "w7a", 5804, 1, 5759 }, { "w7b", "w7b", 5805, 1, 5760 }, { "w7c", "w7c", 5806, 1, 5761 }, { "w7d", "w7d", 5807, 1, 5762 },
        { "w8a", "w8a", 5808, 1 }, { "w8b", "w8b", 5809, 1 }, { "w8c", "w8c", 5810, 1 }, { "w8d", "w8d", 5811, 1 }, { "w8e", "w8e", 5812, 1 },
        { "w9a", "w9a", 5813, 1, 5763 }, { "w9b", "w9b", 5814, 1, 5764 }, { "w9c", "w9c", 5815, 1, 5765 }, { "w9d", "w9d", 5816, 1, 5766 },
    },

    -- THE BLOCKS he consists of for the game (hidden)
    WALKER_INPUT    = "walker", SPARE_INPUT = "spare", CHIP_INPUT = "self_chip", PAD_INPUT = "pad",
    WALKER_SIZE     = { 0.42, 0.26 },
    STUCK_STEP      = 1.7, STUCK_TRIES = 2,     -- something low is in his way and he does not get on: a push upwards, so often at most
    FALL_LIMIT      = 400,
    SINK            = 22, SINK_BURNT = 3,       -- fallen this far below where he last stood and out of the picture: he is put back
    SPARE_ALIAS     = "metal_plate", HIT_ALIAS = "plastic_plate",
    CHIP_LIES       = 0.13,
    HITBOX          = { { k = "upper", w = 0.30 }, { k = "legs", w = 0.26 } },
    HB_SEND_POS     = 0.01, HB_SEND_ANG = 1.0,
    HB_FLOOR_GAP    = 0.08,             -- the block over his legs ends this far above the block he stands on (they must never touch)
    HB_LEAST        = 0.15, HB_RISING = 2.0,
    DASH_DROP       = 2.5,              -- no ground where he shot to: he is put back when he has fallen so far
    FIRE_PROOF      = 14, FIRE_HOT = 25, FIRE_WATCH = 2, BODY_TEMP = 22,
    BUTTONS         = { "attack", "golden", "mark", "run", "jump", "auto" },
    BUTTON_NAMES    = { attack = "ATTACK", golden = "GOLDEN", mark = "MARK", run = "RUN", jump = "JUMP", auto = "AUTO" },
    -- WHAT IS AROUND HIM
    TRIG_LIVING     = { 40, 18, 1 }, TRIG_ALL = { 14, 10, 3 },
    SCAN_EVERY      = 0.25, TRIG_LIST_MAX = 200, TRIG_WIGGLE = 0.04, KEEP_FAR = 45, MAP_EVERY = 3, WHOLE_PARTS = 4,
    MAX_ROOTS       = 12, MAX_OBJS = 10, MAX_PARTS = 24, OBJ_MAX_SIZE = 3.5,
    BODY_WORDS      = { "head", "body", "arm", "leg", "hand", "foot", "torso", "neck" },
    LIVING_MIN_PARTS = 3, CLASSIFY_PER_SCAN = 1,
    NOT_LIVING_KEYWORDS = { "chip", "trigger", "synth", "controller", "lamp", "sensor" },
    NEVER_TOUCH     = { "ground", "floor", "terrain", "map", "wall", "chip", "lua", "trigger", "synth", "controller" },

    -- HOW OFTEN THE GAME IS TOLD SOMETHING (more is smoother, less is lighter)
    TICKS           = 61,
    LEAST_TIME      = 0.010,            -- never more than one drawing in this time
    CALL_BUDGET     = 165,              -- game calls for one drawn picture: past this no piece is turned or resized any more, only moved
    SEND_CALM       = { 0.002, 0.5, 0.04 },     -- while everything is quiet
    SEND_BUSY       = { 0.006, 6, 0.14 },       -- while everything moves fast
    BUSY            = { 60, 120 },
    SEND_POS        = 0.003, SEND_ANG = 0.6, SEND_SCALE = 0.04,
    SEND_ALPHA      = 0.05, COLOR_AGAIN = 4,
    PARK_HIDDEN     = true, PARK_UP = 45,
    CARRIER_SCAN_PER_TICK = 12,
    FOLLOW          = { 0.07, 0.25 },   -- how softly the drawing follows the hidden block (sideways, up-down: 0..1 in 1/60 s)
    EXPOSE_STATE    = false,
}
