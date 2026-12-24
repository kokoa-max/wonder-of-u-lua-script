--[[
  ROACH EMPEROR (v2, rebuilt) for the Melon Sandbox Lua Chip
  A roach lord drawn with YOUR 11 textures over a hidden living melon. The melon gives him real physics;
  the chip draws your textures on a skeleton, walks his legs, and runs his powers.

  Buttons (on the panel the save brings):
    TRANSFORM    melon <-> emperor, with a smoke-and-roach cocoon
    ROACH SWARM  roaches pour out, run to living things, bite them and dissolve them limb by limb
    ARM STAB     the brown arm stretches out, impales the nearest living thing, lifts it and throws it
    ACID SPIT    a spray of green bile from his head
    MIASMA       a brown cloud that hurts living things inside it
    AUTO ON/OFF  he hunts by himself: walks to the nearest living thing and uses his powers
    TURN         face the other way
    JUMP         jump (flicking the joystick up also jumps)
    joystick     walk left and right

  Built only from things that already work in your game (Midas, Toxic Melon and the first Roach Emperor):
  sprite carriers found by sorting order, synthesizers driven with mechanic.setValue/setActivation,
  buttons and joystick read with uicontrol.getValue, spawn.create + OnSpawned for the melon.
  Safety: every system runs in its own pcall, so one failing part can never stop the others;
  every loop has a fixed limit; every number is checked before it reaches the game;
  dissolved limbs are hidden, never deleted.
--]]
---------------------------------------------------------------------
-- 0. CONFIGURATION
---------------------------------------------------------------------
local CONFIG = {
    -- wires (the save connects these)
    PAD_INPUT       = "pad",
    SYNTH_INPUT     = "synth", SYNTH2_INPUT = "synth2", SYNTH3_INPUT = "synth3",
    -- the melon he lives in
    MELON_ALIAS     = "living_melon",
    SPAWN_OFFSET    = { 0.0, 1.5 },     -- from the camera's centre
    SPAWN_RETRY     = 2.5,              -- s between tries
    SPAWN_TRIES     = 5,
    KEEP_UPRIGHT    = true,             -- the hidden melon never tips over
    HIDE_MELON      = true,             -- the melon is hidden while he is the emperor
    TRANSFORM_ON_SPAWN = true,          -- he transforms by himself when he first appears

    -- BODY: your textures at SKIN_PPU pixels per world unit, on a skeleton measured in texture pixels
    SKIN_PPU        = 100,
    SKIN_SCALE      = 1.0,
    SIZE            = 1.5,              -- scales effects (steps, bubbles, aura)
    ROBE_SWAY       = 0.5,
    RIG = {
        hip       = { 0, 148 }, hipSpread = 5,
        lower     = { 1, 166 }, middle = { 2, 189 }, neck = { 2, 212 }, head = { 8, 226 },
        shoulderF = { 9, 200 }, shoulderB = { -6, 203 },
        upperArm  = 30,
        armHang   = { 6, -6 }, forearmHang = { -4, 4 },
        armSwing  = 14, robeSway = 4, breathe = 1.5,
    },
    -- WALKING (the steps are drawn by the chip)
    THIGH_PX        = 38, SHIN_PX = 40, ANKLE_PX = 72,
    STRIDE          = 1.8,
    STANCE          = 0.62,
    STEP_LIFT       = 0.30,
    STAND_FEET      = { 0.16, -0.12 },
    BOB             = 0.07,
    FOOT_TILT       = 0.20,

    -- LIVING THINGS (found slowly in the background)
    LIVING_KEYWORDS = { "human", "living", "melon", "pumpkin", "corn", "apple", "cactus",
                        "tomato", "dragon", "robot", "coral", "zombie", "android", "golem" },
    NEVER_PREY      = { "roach", "broom" },   -- the game's own roaches (from the Old Broom) are his, never prey
    NOT_LIVING_KEYWORDS = { "roach", "broom", "juice", "flag", "seed", "staff", "flask", "syringe", "clothes",
                            "cooler", "lamp", "nature_", "light_melon", "watermelon", "lua", "chip" },
    BODY_WORDS      = { "head", "upperbody", "middlebody", "lowerbody", "legf", "legb", "armf", "armb",
                        "handf", "handb", "footf", "footb" },
    LIVING_MIN_PARTS = 3,               -- this many of the game's body-part names = alive (any language)
    SCAN_EVERY      = 1.0,              -- s between looks at what the triggers see
    SCAN_PER_TICK   = 10,               -- entries checked per tick
    -- Two hidden Triggers ride with him (the method the SCP saves use). The game itself lists what
    -- is inside them, so the chip never has to ask for every object on the map.
    TRIG_LIVING     = { 50, 20 },       -- m: the Living trigger (who is around)
    TRIG_ALL        = { 20, 8 },        -- m: the All trigger (objects the roaches may eat)
    TRIG_LIST_MAX   = 400,              -- entries read from the triggers per look
    FINDALL_EVERY   = 20,               -- s: only if the triggers are missing, the slow whole-map list
    MAX_ROOTS       = 40,               -- living things tracked at once
    MAX_PROPS       = 12,               -- loose objects kept in mind for the roaches (never crowd out living things)
    MAX_PARTS       = 20,               -- parts read per living thing

    -- AUTO
    AUTO            = true,
    WALK_SPEED      = 1.3,
    KEEP_DIST       = 3.5,              -- stops walking this close
    AUTO_STAB_DIST  = 9.0,
    AUTO_SPIT_DIST  = 5.5,
    AUTO_MIASMA_DIST = 3.5,
    WANDER          = true,             -- nothing alive: patrols slowly

    -- JOYSTICK AND JUMP
    JOY_NAME        = "MOVE",
    JOY_DEAD        = 0.20,
    JOY_SPEED       = 2.6,
    JOY_ACCEL       = 0.35,
    JOY_HOLD        = 1.5,              -- after you let go, auto waits this long
    JOY_UP_JUMPS    = true,
    JOY_UP          = 0.70,
    JUMP_SPEED      = 7.5,
    JUMP_COOLDOWN   = 0.45,
    JUMP_TUCK       = 32,
    JUMP_MAX_AIR    = 4,
    BUTTONS         = { swarm = "swarm", spit = "spit", miasma = "miasma", stab = "stab", auto = "auto", turn = "turn",
                        transform = "transform", jump = "jump", slam = "slam" },
    BUTTON_NAMES    = { transform = "TRANSFORM", swarm = "ROACH SWARM", stab = "ARM STAB", spit = "ACID SPIT",
                        miasma = "MIASMA", auto = "AUTO ON/OFF", turn = "TURN", jump = "JUMP", slam = "GRAB SLAM" },
    BUTTON_ORDER    = { "transform", "swarm", "stab", "spit", "miasma", "auto", "turn", "slam", "jump" },

    -- THE GAME'S OWN ROACH STAFF ("Old Broom")
    -- The chip spawns one hidden Old Broom, carries it to a victim and switches it on, so the
    -- GAME makes its real dissolving roaches there. If your game will not let a chip switch the
    -- broom on, the console says so and only the sprite swarm below is used.
    STAFF_ON        = true,
    STAFF_ALIAS     = "old_broom",
    STAFF_PULSE     = 0.6,              -- s the broom stays switched on per swarm
    STAFF_COOLDOWN  = 6.0,              -- s between broom swarms
    STAFF_MIN_DIST  = 3.5,              -- never fire the broom closer than this to the emperor
    STAFF_HEIGHT    = 0.6,              -- m above the victim where the broom appears
    STAFF_HIDDEN    = true,             -- hide the broom itself (false = see it, to check it works)
    STAFF_PARK      = { 0, 60 },        -- where the broom waits (m from the emperor), out of sight
    SPRITE_SWARM    = true,             -- also send the drawn roaches (false = broom only)

    -- ROACH SWARM AND DISSOLVING
    SWARM_COOLDOWN  = 4.0,
    SWARM_COUNT     = 14,               -- roaches per swarm (the save holds 60)
    SWARM_TARGETS   = 6,                -- one swarm splits over up to this many living things
    ROACH_SPEED     = 4.5,
    ROACH_SIZE      = 0.30,
    ROACH_CLING     = 4.0,              -- s on a victim
    ROACH_BITE      = 0.5,              -- s between bites
    ROACH_DAMAGE    = 3,
    ROACH_LIFE      = 14,
    DISSOLVE_BITES  = 10,               -- bites before a limb is gone
    DISSOLVE_GAP    = 0.25,             -- s between two limbs vanishing
    DISSOLVE_PROPS  = true,             -- roaches also eat small loose objects when nothing alive is left
    PROP_MAX_SIZE   = 4,                -- objects bigger than this (world units) are never eaten
    ROT_TINT        = { 0.42, 0.33, 0.20 },  -- colour a bitten limb rots towards

    -- ARM STAB (your 11th texture stretches out)
    STAB_PART       = "HandB",
    STAB_TIP        = { 104, 128 },     -- claw tip pixel of that texture
    STAB_REACH      = 12.0,
    STAB_COOLDOWN   = 2.0,
    STAB_WINDUP     = 0.22, STAB_OUT = 0.14, STAB_HOLD = 0.90, STAB_BACK = 0.30,
    STAB_DAMAGE     = 60,               -- health taken from the stabbed part
    STAB_SPLASH     = 15,               -- health taken from every other part of the victim
    STAB_TEAR       = true,             -- while it hangs on the claw, the limb is yanked until its joint breaks
    TEAR_SPEED      = 16,               -- how hard it is yanked (higher = tears sooner)
    -- BLOOD (red drops from the wound: a spurt on the hit, then it pours while the victim hangs on the claw)
    BLOOD_ON        = true,
    BLOOD_BURST     = 10,               -- drops in the spurt when the claw goes in
    BLOOD_POUR      = 0.08,             -- s between drops while it pours
    BLOOD_TIME      = 2.5,              -- s it keeps pouring from the wound (and from the stump if the limb tears off)
    BLOOD_SPEED     = 4.5,              -- how fast the spurt sprays
    BLOOD_SIZE      = 0.14,             -- size of one drop
    BLOOD_GRAVITY   = 12,
    BLOOD_SPLAT     = 3.0,              -- s a splat stays on the ground before it fades
    BLOOD_BITE      = true,             -- a roach bite on a living thing also draws a drop
    STAB_LIFT       = 1.2,
    STAB_FLING      = 8.0,
    STAB_MISS       = 6.0,

    -- GRAB SLAM: the GREEN arm stretches out, grabs a living thing and slams it into the ground again and again
    SLAM_PART       = "HandF",
    SLAM_TIP        = { 68, 125 },      -- hand pixel of that texture
    SLAM_REACH      = 9.0,
    SLAM_TIMES      = 4,                -- slams before the throw
    SLAM_DAMAGE     = 14,               -- health taken from every part of the victim at each slam
    SLAM_GRAB_DMG   = 8,
    SLAM_HIGH       = 3.4,              -- m above the ground it is lifted to
    SLAM_LOW        = 0.35,             -- m above the ground counts as hitting it
    SLAM_SIDE       = 2.2,              -- m in front of his elbow where he holds it
    SLAM_PULL       = 16,               -- how hard it is dragged to the hand
    SLAM_FLING      = 12,
    SLAM_COOLDOWN   = 3.0,
    SLAM_REACH_T    = 0.24, SLAM_LIFT_T = 0.35, SLAM_DOWN_T = 0.18, SLAM_UP_T = 0.26,
    AUTO_SLAM_DIST  = 6.5,              -- nothing in reach: the arm lashes out this far and comes back

    -- ACID SPIT
    SPRAY_COOLDOWN  = 1.4,
    SPRAY_DROPS     = 12,
    SPRAY_SPEED     = 8.0,
    SPRAY_SPREAD    = 12,
    DROP_LIFE       = 1.3,
    DROP_GRAVITY    = 9.0,
    DROP_SIZE       = 0.16,
    DROP_DAMAGE     = 4,
    HIT_RADIUS      = 0.45,

    -- MIASMA
    CLOUD_COOLDOWN  = 7.0,
    CLOUD_LIFE      = 7.0,
    CLOUD_RADIUS    = 2.6,
    CLOUD_PUFFS     = 10,
    CLOUD_DAMAGE    = 3,                -- per part, twice a second

    -- SPEECH (your bubbles)
    TALK_ON         = true,
    SAY_LINES       = { "consume", "march", "procreate" },
    SAY_PX          = { consume = {179, 67}, march = {179, 67}, procreate = {179, 67} },
    SAY_TIME        = { consume = 1.6, march = 1.4, procreate = 1.8 },
    BUBBLE_PX       = 0.0085,
    BUBBLE_UP       = 1.15,
    CHATTER         = { 9, 18 },

    -- EFFECTS
    TRAIL_ON        = true,             -- dust and a roach at every step
    AURA_ON         = true,             -- brown haze and flying roaches around him
    AURA_ALPHA      = 0.55,
    TF_TIME         = 2.6,              -- s the transformation takes

    -- SOUND: { voice (1-3), start (s), note, wave, volume (0-100), length (s) }
    SOUND_ON        = true,
    SOUND_VOLUME    = 1.0,
    NOTE_MIN        = 0.07,             -- s: shortest note (two ticks), so the game always hears it
    WAVE = { SINE = 0, SQUARE = 1, TRIANGLE = 2, NOISE = 3 },
    SND_SWARM  = { {1, 0.00, "C7", "NOISE", 45, 0.05}, {1, 0.08, "G6", "NOISE", 45, 0.05}, {1, 0.16, "C7", "NOISE", 45, 0.05},
                   {1, 0.24, "A6", "NOISE", 40, 0.05}, {3, 0.00, "C3", "SQUARE", 40, 0.35} },
    SND_SPIT   = { {1, 0.00, "E6", "NOISE", 70, 0.20}, {2, 0.00, "A3", "TRIANGLE", 45, 0.12} },
    SND_MIASMA = { {1, 0.00, "C3", "NOISE", 65, 0.70}, {3, 0.00, "C2", "SQUARE", 35, 0.90} },
    SND_BITE   = { {2, 0.00, "D7", "NOISE", 30, 0.03} },
    SND_MELT   = { {1, 0.00, "C6", "NOISE", 30, 0.25}, {2, 0.05, "E7", "SINE", 15, 0.05} },
    SND_AUTO   = { {2, 0.00, "C5", "TRIANGLE", 40, 0.08}, {2, 0.09, "G5", "TRIANGLE", 40, 0.10} },
    -- COCKROACH SOUNDS (voice, delay s, note, wave, volume, length s)
    -- the stab: a breathy hiss while the arm draws back ...
    SND_STAB_WIND = { {1, 0.00, "F6", "NOISE", 42, 0.20}, {2, 0.04, "D7", "NOISE", 18, 0.03}, {2, 0.11, "A6", "NOISE", 16, 0.03} },
    -- ... a fast leg-chitter and a swish as it shoots out ...
    SND_STAB_OUT = { {1, 0.00, "A6", "NOISE", 55, 0.09}, {2, 0.00, "E7", "NOISE", 40, 0.025}, {2, 0.035, "B6", "NOISE", 36, 0.025},
                     {2, 0.07, "F7", "NOISE", 34, 0.025}, {2, 0.105, "C7", "NOISE", 30, 0.025} },
    -- ... and a wet, crackling crunch as the claw goes in, then a long angry hiss
    SND_STAB_HIT = { {3, 0.00, "C2", "SQUARE", 60, 0.12}, {1, 0.00, "F5", "NOISE", 66, 0.07}, {2, 0.02, "C5", "NOISE", 52, 0.05},
                     {1, 0.09, "A5", "NOISE", 46, 0.04}, {2, 0.12, "E6", "NOISE", 40, 0.03}, {1, 0.15, "C6", "NOISE", 38, 0.03},
                     {1, 0.22, "D6", "NOISE", 34, 0.40} },
    SND_SLAM_GRAB  = { {1, 0.00, "E6", "NOISE", 45, 0.15}, {2, 0.02, "D7", "NOISE", 30, 0.03}, {2, 0.06, "A6", "NOISE", 28, 0.03},
                       {2, 0.10, "F7", "NOISE", 26, 0.03} },
    SND_SLAM_HIT   = { {3, 0.00, "C2", "SQUARE", 75, 0.16}, {1, 0.00, "D5", "NOISE", 70, 0.10}, {2, 0.03, "G4", "NOISE", 55, 0.08},
                       {1, 0.12, "B5", "NOISE", 40, 0.05} },
    SND_SLAM_THROW = { {1, 0.00, "G6", "NOISE", 50, 0.14}, {2, 0.05, "C7", "NOISE", 30, 0.05} },
    SND_TEAR     = { {3, 0.00, "D2", "SQUARE", 60, 0.10}, {1, 0.00, "G5", "NOISE", 65, 0.06}, {2, 0.03, "D6", "NOISE", 55, 0.04},
                     {1, 0.07, "B5", "NOISE", 50, 0.05}, {2, 0.10, "F6", "NOISE", 45, 0.03} },
    SND_TF     = { {3, 0.00, "C2", "TRIANGLE", 55, 0.6}, {3, 0.6, "E2", "TRIANGLE", 65, 0.6}, {3, 1.2, "G2", "TRIANGLE", 75, 0.6},
                   {1, 0.00, "C6", "NOISE", 25, 0.9}, {1, 0.9, "E6", "NOISE", 35, 0.9},
                   {1, 2.0, "C5", "NOISE", 80, 0.35}, {3, 2.0, "C2", "SQUARE", 75, 0.3} },
    SND_JUMP   = { {3, 0.00, "G2", "TRIANGLE", 60, 0.10}, {1, 0.00, "C6", "NOISE", 35, 0.12} },
    SND_LAND   = { {3, 0.00, "C2", "SQUARE", 70, 0.12}, {1, 0.00, "C5", "NOISE", 50, 0.15} },
    -- every step: a soft thud and a dry skitter of many little legs
    SND_STEP   = { {3, 0.00, "C2", "TRIANGLE", 45, 0.06}, {1, 0.00, "D7", "NOISE", 24, 0.022}, {2, 0.03, "G7", "NOISE", 20, 0.018},
                   {1, 0.06, "B6", "NOISE", 22, 0.020}, {2, 0.09, "E7", "NOISE", 17, 0.018}, {1, 0.12, "C7", "NOISE", 14, 0.018} },
    SND_SAY = {
        consume   = { {2, 0.00, "D3", "SQUARE", 70, 0.15}, {1, 0.00, "C4", "NOISE", 28, 0.15},
                      {2, 0.21, "A2", "SQUARE", 78, 0.32} },
        march     = { {2, 0.00, "G2", "SQUARE", 78, 0.40}, {1, 0.00, "D4", "NOISE", 32, 0.36} },
        procreate = { {2, 0.00, "E3", "SQUARE", 66, 0.12}, {2, 0.17, "C3", "SQUARE", 72, 0.14},
                      {2, 0.36, "G2", "SQUARE", 78, 0.32} },
    },

    -- sprite carriers in the save (sorting orders; the save builder reads these)
    ORD_SKIN  = 21000,
    ORD_ROACH = 26000, N_ROACH = 60,
    ORD_DROP  = 26700, N_DROP = 40,
    ORD_PUFF  = 27200, N_PUFF = 16,
    ORD_SAY   = 27500,
    ORD_TRAIL = 28400, N_TRAIL = 16,
    ORD_DUST  = 28600, N_DUST = 16,
    ORD_AURA  = 28800, N_AURA = 10,
    ORD_FLY   = 29000, N_FLY = 8,
    ORD_BLOOD = 29200, N_BLOOD = 40,
    TEX_PX = { roach = {14, 7}, drop = {10, 14}, puff = {92, 92},
               trail = {14, 7}, dust = {124, 91}, aura = {92, 92}, fly = {24, 16}, blood = {6, 6} },
    CARRIER_SCAN_PER_TICK = 25,
    -- WORK LIMIT: the most calls to the game per tick. Body, controls and the stab always come first;
    -- effects that do not fit wait for the next tick. Lower it if the chip still overloads.
    CALL_BUDGET     = 70,
    -- MEMORY OVERLOAD: every value sent to the game uses memory, so only changes big enough to see are sent
    SEND_POS        = 0.006,            -- m
    SEND_ANG        = 0.8,              -- degrees
    SEND_SCALE      = 0.05,             -- 5 %
    SEND_ALPHA      = 0.07,
    DEBUG = false, EXPOSE_STATE = false,
}
