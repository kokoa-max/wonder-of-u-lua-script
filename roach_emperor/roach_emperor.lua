--[[
  ROACH EMPEROR for the Melon Sandbox Lua Chip
  A towering roach lord built from YOUR 11 textures, drawn over a hidden living melon and scaled up
  around its feet, so the whole figure moves with the melon's real physics.
    * ROACH SWARM  a stream of roaches pours out from under its robe, splits up over EVERY living thing
                   it tracks, climbs on them and dissolves whatever it clings to: living limbs rot away
                   and fall off, objects shrink, blacken and melt. Then the roaches come back and heal it
    * ARM STAB     its brown arm (your 11th texture) stretches across the room, impales a living thing,
                   lifts it and throws it off
    * ACID SPIT    a spray of green bile from its head the way it faces
    * MIASMA       a choking brown cloud that hurts living things inside it
    * AUTO         on: it tracks every living thing on the map, walks to the nearest and uses all its
                   powers by itself (swarms go after all of them at once)
    * TURN         flip which way it faces (it also faces the way it walks)
    * WALKING      real steps drawn with your leg, lower-leg and feet textures: feet stay planted, lift in
                   an arc and swing forward, knees bend, the body bobs, footsteps sound
    * SPEECH       your three bubbles CONSUME, MARCH and PROCREATE pop up above its head with a low,
                   raspy syllable voice (PROCREATE when a swarm pours out, CONSUME when it stabs, melts or
                   is provoked, MARCH when it sets off after someone)
    * REACTIONS    tap it and it flinches, turns on you and sends a swarm; anything that stands and looks
                   at it becomes its next victim

  The save holds: this chip, a UI Controller with the buttons, three hidden Synthesizers for sound
  and the sprite carriers (your 11 textures, roaches, bile drops, smoke puffs, trail roaches and dust,
  the brown haze and the flying roaches).
  The chip spawns its own living melon (or uses one wired into "melon").

  API used: Entity methods (getPosition, getAngle, getScale, getBaseSize, setVelocity, setColor, getColor,
  getHealth, setHealth, setScale, setVisible, setSortingLayer ...), entity.findAll, spawn.create + OnSpawned,
  mechanic.setValue / setActivation for the synthesizers, shared (so several chips do not fight),
  camera.getPosition, env.time.
--]]

---------------------------------------------------------------------
-- 0. CONFIGURATION
---------------------------------------------------------------------
local CONFIG = {
    MELON_INPUT     = "melon",
    -- HITBOX: one invisible solid block in the save that follows his chest and head, so things hit his upper
    -- body too. It is ALWAYS kept above the top of the hidden melon (a solid block inside the melon shoves it
    -- every tick and can fling it until the game freezes), and switched off if he is ever moving too fast.
    HITBOX_ON       = false,                -- true = an invisible solid block on his chest (switched off: suspected crash)
    HITBOX_INPUTS   = { "hitbox" },
    HITBOX_BOXES    = { { x = 2, y = 205, w = 58, h = 72 } },    -- chest and head (texture px, centre and size)
    HITBOX_CLEAR    = 0.10,                 -- gap kept between the block and the top of the hidden melon
    HITBOX_MAX_LIFT = 0.45,                 -- if it would have to rise more than this to clear the melon: off
    SAFE_SPEED      = 30,                   -- faster than this (m/s) = something went wrong: brake, block off
    PAD_INPUT       = "pad",                -- the button panel itself (backup way to read the buttons)
    MELON_ALIAS     = "living_melon",
    SPAWN_OFFSET    = { 0.0, 1.5 },
    SPAWN_RETRY     = 2.5,
    SPAWN_TRIES     = 5,
    HEAVY_EVERY     = 1,                -- area checks, scanning and effects every tick (the chip runs 30 a second)
    DIAG_STAGES     = false,            -- crash test: switch the systems on one stage at a time
    DIAG_STEP       = 6,                -- crash test: seconds each stage lasts (a row of roaches shows the stage)

    LIVING_KEYWORDS = { "human", "living", "melon", "pumpkin", "corn", "apple", "cactus",
                        "tomato", "dragon", "robot", "coral", "zombie", "android", "golem" },
    NOT_LIVING_KEYWORDS = { "juice", "flag", "seed", "staff", "flask", "syringe", "clothes",
                            "cooler", "lamp", "nature_", "light_melon", "watermelon", "lua", "chip" },
    LIVING_MIN_PARTS = 3,                   -- a thing with at least this many of the game's body parts is alive
    LIVING_SCAN_PER_TICK = 20,
    -- never dissolved, whatever their name (devices, chips, map pieces)
    NEVER_DISSOLVE  = { "lua", "chip", "synth", "controller", "lamp", "light", "trigger", "sensor",
                        "generator", "wire", "button", "joystick", "display", "label", "screen",
                        "camera", "ground", "terrain", "background", "map", "spawn", "rangefinder" },
    MAX_TARGET_PARTS = 24,

    -- BODY: your textures are drawn at SKIN_PPU pixels per world unit (100 = 100 texture pixels make 1 unit)
    -- and put together on a frame measured in texture pixels (RIG below), like your reference picture.
    -- The hidden melon only carries him along; it no longer decides his shape.
    SKIN_PPU        = 100,
    SKIN_SCALE      = 1.0,              -- extra size on every texture (1 = exactly SKIN_PPU)
    SIZE            = 1.5,              -- scales his effects (aura, trail, steps, bubbles); 2.2 was the old giant
    -- the frame, in texture pixels: x forward (the way he faces), y up from the ground
    RIG = {
        hip       = { 0, 148 },         -- where the legs join (5th texture hangs from here)
        hipSpread = 5,                  -- front hip a little forward, back hip a little back
        lower     = { 1, 166 },         -- centre of the lower body (4th)
        middle    = { 2, 189 },         -- centre of the middle body (3rd)
        neck      = { 2, 212 },         -- the chest and robe hang from here (2nd)
        head      = { 8, 226 },         -- the head's pin (1st)
        shoulderF = { 9, 200 },         -- front arm: 8th + 9th
        shoulderB = { -6, 203 },        -- back arm: 10th + 11th
        upperArm  = 30,                 -- shoulder to elbow
        armHang   = { 6, -6 },          -- resting angle of the front and back upper arm (degrees, + = forward)
        forearmHang = { -4, 4 },        -- the forearms bend a little from there
        armSwing  = 14,                 -- how far the arms swing as he walks (degrees)
        robeSway  = 4,                  -- how far the robe swings as he walks (degrees)
        breathe   = 1.5,                -- slow rise and fall of the upper body (texture pixels)
    },
    HIDE_MELON      = true,             -- hide the melon once the textures are found
    ROBE_SWAY       = 0.5,              -- the long chest robe follows half of the torso's tilt (hangs like cloth)

    -- WALKING (steps drawn by the chip; the hidden melon only carries the body)
    STEP_LEGS       = true,             -- false: the leg textures follow the melon's own legs instead
    KEEP_UPRIGHT    = true,             -- the hidden melon's body never tips over
    THIGH_PX        = 38,               -- leg bones in texture pixels: hip to knee, knee to ankle,
    SHIN_PX         = 40,
    ANKLE_PX        = 72,               -- and ankle to sole (the tall 7th texture)
    STRIDE          = 1.8,              -- one full step cycle (scaled by SIZE / 2.2)
    STANCE          = 0.62,             -- part of the cycle a foot stays planted
    STEP_LIFT       = 0.30,             -- how high a foot lifts
    STAND_FEET      = { 0.16, -0.12 },  -- where the front and back foot rest when standing still
    BOB             = 0.07,             -- how much the body dips on each step
    FOOT_TILT       = 0.20,             -- how much the feet follow the lower legs' angle
    WANDER          = true,             -- auto with nothing alive: patrols slowly back and forth

    -- SPEECH (your bubble images; the save holds one of each)
    TALK_ON         = true,
    SAY_LINES       = { "consume", "march", "procreate" },
    SAY_PX          = { consume = {179, 67}, march = {179, 67}, procreate = {179, 67} },
    SAY             = { consume = { dur = 1.6, shake = 0.030 },
                        march = { dur = 1.4, shake = 0.006 },
                        procreate = { dur = 1.8, shake = 0.015 } },
    BUBBLE_PX       = 0.0085,           -- world units per bubble pixel (179 px wide = about 1.5 units)
    BUBBLE_UP       = 1.15,             -- how far above its head the bubble sits (scaled by SIZE / 2.2)
    CHATTER         = { 9, 18 },        -- seconds between lines when nothing happens (auto on)

    -- REACTIONS
    TAP_ON          = true,             -- tapping it provokes it
    WATCH_DIST      = 10,               -- living things this close that look at it become its target
    PROVOKE_TIME    = 6,                -- s it stays fixed on whoever provoked it

    -- INFESTATION (on whatever the roaches, the bile or the miasma touch)
    POISON_TINT     = { 0.80, 0.62, 0.46 },  -- dirty brown
    POISON_TIME     = 4.0,
    POISON_DPS      = 5,                -- health lost per second, per body part
    POISON_STEP     = 0.25,
    POISON_DRIP     = 0.0,

    -- AUTO (tracks every living thing, walks to the nearest and uses its powers)
    AUTO            = true,
    WALK_SPEED      = 1.3,
    TRACK_RANGE     = 400,              -- tracks living things this far away (400 = the whole map)
    SIGHT           = 14,               -- uses its powers on things this close
    KEEP_DIST       = 3.5,              -- stops walking this close (its arm reaches further)
    AUTO_SPIT_DIST  = 5.5,
    AUTO_MIASMA_DIST = 3.5,
    AUTO_STAB_DIST  = 6.5,

    -- ROACH SWARM
    SWARM_COOLDOWN  = 4.0,
    SWARM_COUNT     = 20,               -- roaches per swarm (the save holds 60)
    SWARM_TARGETS   = 8,                -- one swarm splits over up to 8 living things
    ROACH_SPEED     = 4.5,
    ROACH_SIZE      = 0.30,             -- length of one roach (world units)
    ROACH_CLING     = 4.0,              -- s a roach stays on its victim
    ROACH_BITE      = 0.5,              -- s between bites
    ROACH_DAMAGE    = 3,                -- health per bite
    ROACH_HEAL      = 4,                -- health a returning roach gives back to the emperor (per part)
    ROACH_LIFE      = 16,

    -- DISSOLVING (whatever a roach clings to)
    DISSOLVE_LIVING = 0.08,             -- per bite: a living limb is gone after about 12 bites
    DISSOLVE_PROP   = 0.10,             -- per bite on a 1 x 1 object (bigger objects take longer)
    DISSOLVE_PROPS  = true,             -- false: roaches leave objects alone
    PROP_SHARE      = 0.25,             -- part of each swarm sent at objects while living things are around
    DELETE_GAP      = 0.15,             -- seconds between two things vanishing
    DISSOLVE_MAX_SIZE = 8,              -- objects bigger than this (world units) are never dissolved
    DISSOLVE_TINT   = { 0.30, 0.24, 0.10 },  -- colour things rot towards
    DISSOLVE_SHRINK = 0,                -- objects shrink by this much before they vanish (0: they only darken)
    FIZZ            = 0.35,             -- chance of a bubbling bile drop per bite

    -- ACID SPIT
    SPRAY_COOLDOWN  = 1.4,
    SPRAY_DROPS     = 12,
    SPRAY_SPEED     = 8.0,
    SPRAY_SPREAD    = 12,
    SPRAY_PUSH      = 1.2,
    DROP_LIFE       = 1.3,
    DROP_GRAVITY    = 9.0,
    DROP_SIZE       = 0.16,
    HIT_RADIUS      = 0.35,

    -- ARM STAB (your 11th texture, the brown back arm, stretches out to the victim)
    STAB_PART       = "HandB",
    STAB_TIP        = { 104, 128 },     -- the claw tip pixel of that texture
    STAB_REACH      = 7.5,              -- longest stretch (world units)
    STAB_COOLDOWN   = 2.2,
    STAB_WINDUP     = 0.22,             -- s pulling back
    STAB_OUT        = 0.14,             -- s shooting out
    STAB_HOLD       = 0.50,             -- s holding the victim up on the claw
    STAB_BACK       = 0.30,             -- s pulling back in
    STAB_DAMAGE     = 45,               -- health taken from the stabbed part
    STAB_LIFT       = 1.2,              -- how high it lifts the victim
    STAB_FLING      = 8.0,              -- speed the victim is thrown off the claw
    STAB_DISSOLVE   = 0.35,             -- the stabbed limb also starts to dissolve

    -- MIASMA
    CLOUD_COOLDOWN  = 7.0,
    CLOUD_LIFE      = 7.0,
    CLOUD_RADIUS    = 2.6,
    CLOUD_PUFFS     = 14,

    -- devices
    SYNTH_INPUT     = "synth", SYNTH2_INPUT = "synth2", SYNTH3_INPUT = "synth3",
    VOICE_SAY       = 2,                -- synthesizer that speaks (1-3)
    BUTTONS         = { swarm = "swarm", spit = "spit", miasma = "miasma", stab = "stab", auto = "auto", turn = "turn",
                        transform = "transform", jump = "jump" },
    -- the buttons' names on the panel (used to read them straight from the panel if a wire is missing)
    BUTTON_NAMES    = { transform = "TRANSFORM", swarm = "ROACH SWARM", stab = "ARM STAB", spit = "ACID SPIT",
                        miasma = "MIASMA", auto = "AUTO ON/OFF", turn = "TURN", jump = "JUMP" },
    -- the same buttons in their order on the panel (used if the game reports different names)
    BUTTON_ORDER    = { "transform", "swarm", "stab", "spit", "miasma", "auto", "turn", "jump" },
    -- JOYSTICK: the stick on the left of the screen walks him; flick it up (or press JUMP) to jump
    JOY_NAME        = "MOVE",               -- the joystick's name on the panel
    JOY_ANGLE_INPUT = "joy_angle",          -- backup wires from the joystick (angle + "is held")
    JOY_ACTIVE_INPUT = "joy_active",
    JOY_ANGLE_OFFSET = 0,                   -- backup only: add this many degrees if left/right come out wrong
    JOY_DEAD        = 0.20,                 -- ignore the stick when it is pushed less than this
    JOY_SPEED       = 2.6,                  -- walking speed with the stick pushed all the way (m/s)
    JOY_ACCEL       = 0.35,                 -- how quickly he reaches that speed (0..1, per 1/60 s)
    JOY_HOLD        = 1.5,                  -- after you let go, auto mode waits this long before it walks him again
    JOY_UP_JUMPS    = true,                 -- flicking the stick up makes him jump
    JOY_UP          = 0.70,                 -- how far up counts as a flick
    -- JUMP
    JUMP_SPEED      = 7.5,                  -- upward speed at take-off (m/s); about 2.8 m high in normal gravity
    JUMP_COOLDOWN   = 0.45,
    JUMP_TUCK       = 32,                   -- how high his feet tuck up in the air (texture px)
    JUMP_DUST       = 3,                    -- dust puffs from each foot at take-off and landing
    JUMP_SHAKE      = 0.10,                 -- camera shake when he lands (0 = none)
    JUMP_MAX_AIR    = 5,                    -- seconds; after this he counts as landed whatever happens

    -- WALKING TRAIL: every step kicks up dust and drops roaches that scuttle off behind him
    TRAIL_ON          = true,
    TRAIL_PUFFS       = 2,              -- dust puffs per step
    TRAIL_ROACH_CHANCE = 1.6,           -- roaches per step: 1.6 = one, often two (0 = none)
    TRAIL_ROACH_LIFE  = { 2.5, 4.5 },   -- s before a trail roach hides in the ground
    TRAIL_ROACH_SPEED = 2.4,
    TRAIL_ROACH_SIZE  = 0.24,
    -- the smoke at his feet: your trail smoke image, rolling back off each step along the ground,
    -- swirling, billowing out and lifting as it thins away
    TRAIL_SMOKE_LIFE  = { 2.0, 3.0 },   -- s a puff lasts
    TRAIL_SMOKE_SIZE  = { 0.55, 0.85 }, -- width when it appears; it grows to about 2.4x as it thins out
    TRAIL_SMOKE_ALPHA = 0.90,
    TRAIL_SMOKE_PUSH  = { 0.5, 1.2 },   -- how fast a step throws it back behind him (it slows down)
    TRAIL_SMOKE_SWIRL = 0.20,           -- how much it sways and curls as it drifts
    TRAIL_SMOKE_RISE  = 0.22,           -- how fast it lifts (slow at first: it hugs the ground)

    -- AURA: a light haze of brown smoke rising around him, and roaches flying round him
    AURA_ON         = true,
    AURA_ALPHA      = 0.60,             -- how thick the haze is (0 to 1)
    AURA_FRONT      = 0.55,             -- puffs passing in front of him are this much thinner, so he stays visible
    AURA_WIDTH      = { 0.30, 0.60 },   -- how far out the haze swirls, x his height
    AURA_PUFF_SIZE  = { 0.26, 0.42 },   -- puff size, x his height
    AURA_LIFE       = { 3.0, 5.0 },     -- s for a puff to rise from his feet to his head and thin out
    FLY_ON          = true,
    FLY_SIZE        = 0.28,             -- length of a flying roach (world units)
    FLY_ORBIT       = { 0.45, 0.80 },   -- how far out they fly, x his height
    FLY_SPEED       = { 0.9, 1.8 },     -- how fast they circle (turns per s is about this / 6)
    FLY_FLAP        = 38,               -- wing beat speed
    FLY_FOLLOW      = 3.0,              -- how quickly they catch up when he walks (lower = they trail behind)

    -- TRANSFORMATION: smoke and roaches close in on the melon, his body builds up inside the swirling
    -- cocoon from the feet up, then it bursts and he stands revealed (TRANSFORM turns him back the same way)
    TRANSFORM_ON_SPAWN = true,          -- play it when he first appears (false = he appears at once)
    TF_GATHER       = 1.2,              -- s: smoke and roaches close in on the melon
    TF_BUILD        = 1.6,              -- s: his body builds up inside the cocoon
    TF_BURST        = 1.0,              -- s: the cocoon bursts open
    TF_PUFFS        = 10,               -- smoke puffs in the cocoon (borrowed from MIASMA while it plays)
    TF_ROACHES      = 20,               -- roaches swarming up the cocoon (borrowed from the swarm while it plays)
    TF_WIDTH        = 0.34,             -- how wide the cocoon swirls, x his height
    TF_SHAKE        = 0.22,             -- camera shake when it bursts (0 = none)
    TF_SAY          = "march",          -- what he says when he is revealed ("" = nothing)

    -- SOUND: { voice (1-3), start (s), note, wave, volume (0-100), length (s) }
    SOUND_ON        = true,
    SOUND_VOLUME    = 1.0,
    WAVE = { SINE = 0, SQUARE = 1, TRIANGLE = 2, NOISE = 3 },
    SND_SWARM  = { {1, 0.00, "C7", "NOISE", 45, 0.05}, {1, 0.08, "G6", "NOISE", 45, 0.05}, {1, 0.16, "C7", "NOISE", 45, 0.05},
                   {1, 0.24, "A6", "NOISE", 40, 0.05}, {1, 0.32, "C7", "NOISE", 40, 0.05}, {1, 0.40, "F6", "NOISE", 35, 0.05},
                   {3, 0.00, "C3", "SQUARE", 40, 0.35}, {2, 0.10, "E4", "TRIANGLE", 30, 0.30} },
    SND_SPIT   = { {1, 0.00, "E6", "NOISE", 70, 0.20}, {2, 0.00, "A3", "TRIANGLE", 45, 0.12}, {2, 0.12, "E3", "TRIANGLE", 35, 0.12} },
    SND_MIASMA = { {1, 0.00, "C3", "NOISE", 65, 0.70}, {1, 0.70, "G2", "NOISE", 40, 0.70}, {3, 0.00, "C2", "SQUARE", 35, 0.90} },
    SND_BITE   = { {2, 0.00, "D7", "NOISE", 30, 0.03} },
    SND_HIT    = { {2, 0.00, "A6", "NOISE", 35, 0.04} },
    SND_AUTO   = { {2, 0.00, "C5", "TRIANGLE", 40, 0.08}, {2, 0.09, "G5", "TRIANGLE", 40, 0.10} },
    SND_HOME   = { {2, 0.00, "G6", "SINE", 18, 0.04} },
    SND_STAB_OUT = { {1, 0.00, "A6", "NOISE", 55, 0.10}, {2, 0.00, "E5", "TRIANGLE", 35, 0.10}, {2, 0.06, "B4", "TRIANGLE", 30, 0.08} },
    SND_STAB_HIT = { {3, 0.00, "C2", "SQUARE", 60, 0.18}, {1, 0.00, "F5", "NOISE", 60, 0.12}, {2, 0.05, "G3", "TRIANGLE", 40, 0.20} },
    -- transformation: a swarming hiss over a rising rumble, then a crash as the cocoon bursts
    SND_TF_GATHER = { {3, 0.00, "C2", "TRIANGLE", 55, 0.45}, {3, 0.45, "D2", "TRIANGLE", 60, 0.45}, {3, 0.90, "E2", "TRIANGLE", 65, 0.45},
                      {3, 1.35, "G2", "TRIANGLE", 70, 0.45}, {3, 1.80, "A2", "TRIANGLE", 75, 0.45}, {3, 2.25, "C3", "TRIANGLE", 80, 0.50},
                      {1, 0.00, "C6", "NOISE", 22, 0.70}, {1, 0.70, "D6", "NOISE", 30, 0.70}, {1, 1.40, "E6", "NOISE", 38, 0.70},
                      {1, 2.10, "G6", "NOISE", 45, 0.65} },
    SND_TF_BURST  = { {1, 0.00, "C5", "NOISE", 85, 0.40}, {3, 0.00, "C2", "SQUARE", 80, 0.30}, {2, 0.04, "G2", "SQUARE", 60, 0.25},
                      {2, 0.30, "D2", "SQUARE", 45, 0.30}, {3, 0.30, "G1", "NOISE", 55, 0.35} },
    SND_TF_FADE   = { {1, 0.00, "G6", "NOISE", 35, 0.40}, {1, 0.40, "E6", "NOISE", 28, 0.40}, {3, 0.00, "C3", "TRIANGLE", 50, 0.50},
                      {3, 0.50, "G2", "TRIANGLE", 40, 0.60} },
    SND_JUMP   = { {3, 0.00, "G2", "TRIANGLE", 60, 0.10}, {1, 0.00, "C6", "NOISE", 35, 0.12}, {1, 0.06, "G6", "NOISE", 25, 0.10} },
    SND_LAND   = { {3, 0.00, "C2", "SQUARE", 70, 0.12}, {3, 0.10, "G1", "TRIANGLE", 60, 0.14}, {1, 0.00, "C5", "NOISE", 55, 0.18} },
    SND_STEP   = { {3, 0.00, "C2", "TRIANGLE", 70, 0.07}, {3, 0.07, "G1", "NOISE", 40, 0.06} },
    -- the voice: one blip per syllable, low and raspy (a square wave with a noise rasp under it)
    SND_SAY = {
        consume   = { {2, 0.00, "D3", "SQUARE", 70, 0.15}, {1, 0.00, "C4", "NOISE", 28, 0.15},
                      {2, 0.21, "A2", "SQUARE", 78, 0.32}, {1, 0.21, "G3", "NOISE", 30, 0.30} },
        march     = { {2, 0.00, "G2", "SQUARE", 78, 0.40}, {1, 0.00, "D4", "NOISE", 32, 0.36} },
        procreate = { {2, 0.00, "E3", "SQUARE", 66, 0.12}, {1, 0.00, "B3", "NOISE", 26, 0.12},
                      {2, 0.17, "C3", "SQUARE", 72, 0.14}, {1, 0.17, "G3", "NOISE", 28, 0.14},
                      {2, 0.36, "G2", "SQUARE", 78, 0.32}, {1, 0.36, "D3", "NOISE", 30, 0.30} },
    },
    SND_MELT   = { {1, 0.00, "C6", "NOISE", 30, 0.25}, {2, 0.05, "E7", "SINE", 15, 0.05}, {2, 0.16, "C7", "SINE", 15, 0.05} },

    -- sprite carriers in the save (sorting orders)
    ORD_SKIN  = 21000,                  -- 14 carriers: your textures (see SKIN below)
    ORD_ROACH = 26000, N_ROACH = 60,
    ORD_DROP  = 26700, N_DROP = 40,
    ORD_PUFF  = 27200, N_PUFF = 16,
    ORD_SAY   = 27500,                  -- 3 carriers: your speech bubbles, in SAY_LINES order
    ORD_TRAIL  = 28400, N_TRAIL  = 16,  -- roaches left behind as he walks
    ORD_DUST   = 28600, N_DUST   = 16,  -- smoke left at his feet as he walks (your trail smoke image)
    ORD_AURA   = 28800, N_AURA   = 10,  -- the brown haze around him
    ORD_FLY    = 29000, N_FLY    = 8,   -- roaches flying round him
    -- the miasma and the aura use your 3 smoke images (in turn); the walking smoke uses your trail smoke image
    TEX_PX = { roach = {14, 7}, drop = {10, 14}, puff = {92, 92},
               trail = {14, 7}, dust = {124, 91}, aura = {92, 92}, fly = {24, 16} },
    SCAN_PER_TICK   = 40,

    DEBUG = false, EXPOSE_STATE = false,
}

-- SKIN: which of your textures covers which melon part.
--   w, h      texture size in pixels
--   pin       the texture pixel (x right, y down) that sits on the part
--   at        where on the part: 0 = its centre, 0.5 = its top end, -0.5 = its bottom end
--   rank      draw order (higher = in front)
--   sway      the texture follows only this much of the part's tilt (1 = all of it)
local SKIN = {
    -- your textures in the order you sent them: 1 head, 2 chest, 3 middle body, 4 lower body,
    -- 5 legs, 6 lower legs, 7 feet, 8 upper arm front, 9 arm front, 10 upper arm back, 11 arm back.
    -- pin = the pixel (x, y from the top-left) that sits on the joint; at = where on the part:
    -- 0.5 = top joint (shoulder, hip, elbow, knee), 0 = middle, -0.5 = bottom (sole).
    -- rank = drawing order, low = behind. Back limbs are drawn behind the body, front limbs in front.
    { file = "r10.png",  part = "ArmB",       w = 56,  h = 55,  pin = {28, 30},  at = 0.45, rank = 1 },
    { file = "r11.png",  part = "HandB",      w = 115, h = 153, pin = {60, 4},   at = 0.5,  rank = 2 },
    { file = "r07.png",  part = "FootB",      w = 55,  h = 92,  pin = {25, 77},  at = -0.5, rank = 3 },
    { file = "r06.png",  part = "LowerLegB",  w = 33,  h = 44,  pin = {15, 3},   at = 0.5,  rank = 4 },
    { file = "r05.png",  part = "LegB",       w = 51,  h = 42,  pin = {14, 3},   at = 0.5,  rank = 5 },
    { file = "r02.png",  part = "UpperBody",  w = 167, h = 250, pin = {105, 46}, at = 0.5,  rank = 6, sway = CONFIG.ROBE_SWAY },
    { file = "r04.png",  part = "LowerBody",  w = 41,  h = 25,  pin = {13, 12},  at = 0,    rank = 7 },
    { file = "r03.png",  part = "MiddleBody", w = 44,  h = 32,  pin = {14, 15},  at = 0,    rank = 8 },
    { file = "r07.png",  part = "FootF",      w = 55,  h = 92,  pin = {25, 77},  at = -0.5, rank = 9 },
    { file = "r06.png",  part = "LowerLegF",  w = 33,  h = 44,  pin = {15, 3},   at = 0.5,  rank = 10 },
    { file = "r05.png",  part = "LegF",       w = 51,  h = 42,  pin = {14, 3},   at = 0.5,  rank = 11 },
    { file = "r01.png",  part = "Head",       w = 44,  h = 82,  pin = {17, 68},  at = 0,    rank = 12 },
    { file = "r08.png",  part = "ArmF",       w = 83,  h = 70,  pin = {40, 40},  at = 0.45, rank = 13 },
    { file = "r09.png",  part = "HandF",      w = 94,  h = 146, pin = {32, 4},   at = 0.5,  rank = 14 },
}
-- other names the game may use for the same part
local PART_ALIASES = { HandF = { "LowerArmF", "ForearmF" }, HandB = { "LowerArmB", "ForearmB" } }

-- 1. SAFE HELPERS
---------------------------------------------------------------------
local unpack = table.unpack or unpack
local abs, sqrt, min, max, floor = math.abs, math.sqrt, math.min, math.max, math.floor
local cos, sin, pi = math.cos, math.sin, math.pi
local rnd = math.random
local log = print or function() end
local SF = { blocked = {}, lastErrT = -10, VMAX = 80 }   -- small shared state and the safety layer below

local function dbg(...) if CONFIG.DEBUG then log("[Roach]", ...) end end
local function reportError(where, err, t)
    if (t or 0) - SF.lastErrT >= 1 then
        SF.lastErrT = t or 0
        log("[Roach][error] " .. tostring(where) .. ": " .. tostring(err))
    end
end
local function truthy(v)
    if v == nil or v == false then return false end
    if type(v) == "number" then return v ~= 0 end
    return true
end
local function clamp(v, a, b) if v ~= v then return a end if v < a then return a elseif v > b then return b end return v end
-- SAFETY LAYER: a NaN (not-a-number) or an absurd value handed to the game's physics can lock the whole game,
-- so every number the chip sends (positions, speeds, sizes, angles, colours, camera, sound) is checked first.
-- (kept in the one SF table, so the chip stays far below Lua's limit of 200 names)
function SF.fin(v) return type(v) == "number" and v == v and v > -1e6 and v < 1e6 end
function SF.bad(v) return type(v) == "number" and (v ~= v or v > 1e6 or v < -1e6) end
function SF.stop(what) SF.blocked[what] = (SF.blocked[what] or 0) + 1 end
function SF.vel(e, vx, vy)
    if e == nil or not SF.fin(vx) or not SF.fin(vy) then SF.stop("speed"); return end
    local M = SF.VMAX
    if vx > M then vx = M elseif vx < -M then vx = -M end
    if vy > M then vy = M elseif vy < -M then vy = -M end
    pcall(e.setVelocity, e, vx, vy)
end
function SF.scale(e, sx, sy)
    if e == nil or not SF.fin(sx) or not SF.fin(sy) or abs(sx) > 500 or abs(sy) > 500 then SF.stop("size"); return end
    if abs(sx) < 0.001 then sx = (sx < 0) and -0.001 or 0.001 end
    if abs(sy) < 0.001 then sy = (sy < 0) and -0.001 or 0.001 end
    pcall(e.setScale, e, sx, sy)
end
function SF.set(e, method, a, b, c, d)
    -- no broken number reaches the game: NaN is the only value not equal to itself
    if e == nil or a ~= a or b ~= b or c ~= c or d ~= d then SF.stop(method); return end
    if (type(a) == "number" and (a > 1e6 or a < -1e6)) or (b ~= nil and type(b) == "number" and (b > 1e6 or b < -1e6))
        or (c ~= nil and type(c) == "number" and (c > 1e6 or c < -1e6)) or (d ~= nil and type(d) == "number" and (d > 1e6 or d < -1e6)) then
        SF.stop(method); return
    end
    local f = e[method]
    if not f then return end
    if d ~= nil then pcall(f, e, a, b, c, d) elseif c ~= nil then pcall(f, e, a, b, c)
    elseif b ~= nil then pcall(f, e, a, b) else pcall(f, e, a) end
end
function SF.cam(x, y)
    if not (SF.fin(x) and SF.fin(y)) or type(camera) ~= "table" or not camera.setPosition then SF.stop("camera"); return end
    pcall(camera.setPosition, x, y)
end
local function seqLen(t)
    if type(t) ~= "table" then return 0 end
    if type(__lua_seq_len) == "function" then return __lua_seq_len(t) end
    local n = 0
    while n < 256 and t[n + 1] ~= nil do n = n + 1 end
    return n
end
local function toEntity(v)
    local t = type(v)
    if t == "number" then
        if v == 0 or v ~= v then return nil end
        return Entity(v)
    elseif t == "table" and not v._nil and v._id ~= nil then
        return v
    end
    return nil
end
local function idOf(v)
    if type(v) == "number" then return v end
    if type(v) == "table" and v._id ~= nil and not v._nil then return v._id end
    return nil
end
local function call(e, method, ...)
    if e == nil then return nil end
    local f = e[method]
    if f == nil then return nil end
    local ok, a, b, c, d = pcall(f, e, ...)
    if not ok then return nil end
    return a, b, c, d
end
local function isValid(e) return e ~= nil and truthy(call(e, "isValid")) end
local function getPos(e)
    if e == nil then return nil end
    local f = e.fGP                    -- bound once and kept on the object (plain field: the game has no rawget)
    if f == nil then f = e.getPosition; e.fGP = f or false end
    if not f then return nil end
    local ok, x, y = pcall(f, e)
    if ok and type(x) == "number" and x == x and y == y and x > -1e6 and x < 1e6 and y > -1e6 and y < 1e6 then return x, y end
    return nil
end
local function getVel(e)
    if e == nil then return 0, 0 end
    local f = e.fGV                    -- bound once and kept on the object (plain field: the game has no rawget)
    if f == nil then f = e.getVelocity; e.fGV = f or false end
    if not f then return 0, 0 end
    local ok, x, y = pcall(f, e)
    if ok and type(x) == "number" and x == x and y == y and x > -1e6 and x < 1e6 and y > -1e6 and y < 1e6 then return x, y end
    return 0, 0
end
local function rootIdOf(id)
    local r = idOf(call(Entity(id), "getRoot"))
    if r == nil or r == 0 or r == -1 then return id end
    return r
end
local function nameOf(e)
    return string.lower(tostring(call(e, "getName") or "") .. " "
        .. tostring(call(e, "getLocalizedName") or ""))
end
local function containsAny(s, list)
    for i = 1, #list do
        if string.find(s, list[i], 1, true) then return true end
    end
    return false
end
local function now()
    if env and env.time then
        local ok, t = pcall(env.time)
        if ok and type(t) == "number" then return t end
    end
    return nil
end


local TEXEL = 1 / 51.1      -- world units per texture pixel at scale 1

local atan2 = math.atan2 or function(y, x) return math.atan(y, x) end

---------------------------------------------------------------------
-- 2. STATE
---------------------------------------------------------------------
local S = {
    t = 0, dt = 0.033, key = nil, frame = 0,
    melon = nil,            -- { rootId, parts, set, core, head, byName, hp0 }
    spawnPending = 0, spawnTries = 0, spawnAt = -99,
    own = {},
    pool = { skin = {}, roach = {}, drop = {}, puff = {}, say = {}, trail = {}, dust = {}, aura = {}, fly = {} },
    trail = {}, dust = {}, lastTrailT = nil,  -- walking trail: roaches and dust left behind
    auraP = {}, flies = {}, auraC = nil, auraShown = false,
    form = "melon", tf = nil, tfPending = false, bindT = 0, shake = nil,   -- transformation
    sayCar = {},            -- line name -> its bubble carrier
    talk = { cur = nil, t0 = -9, endT = -9, q = {}, last = nil, nextT = 6 },
    legs = { dist = 0, lastX = nil, gk = 0, spd = 0, pu = { 0, 0 }, J = {} },
    gy = nil, bob = 0, flinch = 0, hurt = 0, hpSum = nil,
    ptr = { down = false }, watch = {}, prio = nil, prioT = -9, watchCd = 0, meltSayT = 0,
    marchTarget = nil, wander = { t = 0, v = 0 },
    skin = {},              -- slot -> carrier
    allCar = {}, nCar = 0,
    scan = { list = nil, i = 0, passes = 0, done = false },
    life = { list = nil, i = 0, next = 0, cls = {}, roots = {}, props = {}, pcls = {} },
    poisoned = {},
    drops = {}, clouds = {}, roaches = {},
    cd = { swarm = 0, spray = 0, cloud = 0, stab = 0 },
    dis = {},               -- entity id -> how far it has dissolved
    stab = nil,             -- the arm stab in progress
    tracked = 0, melted = 0, track = { t = -9, list = {} },
    skinBase = nil, lastRoachT = nil,
    auto = CONFIG.AUTO, face = 1, turnHold = 0, melonHidden = false,
    target = nil, buttons = {}, status = "loading", nextChitter = 0,
}
S.blocked = SF.blocked                 -- how many broken numbers the safety layer stopped
if CONFIG.EXPOSE_STATE then __roach_state = S end
local propOk, otherEmperor, doJump, livingThing, isDevice      -- defined further down
-- test saves switch the systems on one stage at a time (always on in the normal save)
local function on(k) return not CONFIG.DIAG_STAGES or (S.stage or 0) >= k end
local say                       -- speech, defined in 8e (melting and stabbing use it earlier)
local trailStep                 -- walking trail, defined in 9c (each footstep calls it)
local slotReveal                -- transformation: how much of each texture shows, defined in 9e
local function ord(e)
    local _, o = call(e, "getSortingLayer")
    if type(o) == "number" then return floor(o + 0.5) end
    return nil
end

---------------------------------------------------------------------
-- 3. SPRITE CARRIERS (hidden one-part objects in the save, found by their sorting order)
---------------------------------------------------------------------
local KINDS = {
    { k = "skin",  o = CONFIG.ORD_SKIN,  n = #SKIN },
    { k = "roach", o = CONFIG.ORD_ROACH, n = CONFIG.N_ROACH },
    { k = "drop",  o = CONFIG.ORD_DROP,  n = CONFIG.N_DROP },
    { k = "puff",  o = CONFIG.ORD_PUFF,  n = CONFIG.N_PUFF },
    { k = "say",   o = CONFIG.ORD_SAY,   n = #CONFIG.SAY_LINES },
    { k = "trail", o = CONFIG.ORD_TRAIL, n = CONFIG.N_TRAIL },
    { k = "dust",  o = CONFIG.ORD_DUST,  n = CONFIG.N_DUST },
    { k = "aura",  o = CONFIG.ORD_AURA,  n = CONFIG.N_AURA },
    { k = "fly",   o = CONFIG.ORD_FLY,   n = CONFIG.N_FLY },
}
local TOTAL_CAR = #SKIN + CONFIG.N_ROACH + CONFIG.N_DROP + CONFIG.N_PUFF + #CONFIG.SAY_LINES
                + CONFIG.N_TRAIL + CONFIG.N_DUST + CONFIG.N_AURA + CONFIG.N_FLY
local function kindOf(o)
    for i = 1, #KINDS do
        local K = KINDS[i]
        if o >= K.o and o < K.o + K.n * 10 and (o - K.o) % 10 == 0 then return K.k end
    end
    return nil
end
local function claims()
    if type(shared) ~= "table" then return {} end
    if type(shared.roach_claims) ~= "table" then shared.roach_claims = {} end
    return shared.roach_claims
end
local function sprHide(c)
    if c.vis ~= false then
        c.vis = false
        if not c.fVis then c.fVis = c.e.setVisible end
        pcall(c.fVis, c.e, 0)
    end
end
-- each sprite keeps the game functions it needs, bound once (looking them up again costs a new function each time)
local function bindCar(c)
    local e = c.e
    c.fPos, c.fAng, c.fScl, c.fCol, c.fVis = e.setPosition, e.setAngle, e.setScale, e.setColor, e.setVisible
    local px = CONFIG.TEX_PX[c.kind]
    if px then c.iw, c.ih = 1 / (px[1] * TEXEL), 1 / (px[2] * TEXEL) end
    c.bound = true
end
local function sprMove(c, x, y, a)
    if not c.bound then bindCar(c) end
    a = a or 0
    -- never hand the game a broken number (it can lock the physics)
    if x ~= x or y ~= y or a ~= a or x > 1e5 or x < -1e5 or y > 1e5 or y < -1e5 or a > 1e6 or a < -1e6 then SF.stop("move"); return end
    local px, py = c.px, c.py
    if px == nil or x - px > 0.002 or px - x > 0.002 or y - py > 0.002 or py - y > 0.002 then
        c.px, c.py = x, y; pcall(c.fPos, c.e, x, y)
    end
    local pa = c.pa
    if pa == nil or a - pa > 0.25 or pa - a > 0.25 then c.pa = a; pcall(c.fAng, c.e, a) end
end
local function sprDraw(c, x, y, a, w, h, alpha, flipY)
    if not c.bound then bindCar(c) end
    local iw = c.iw
    if not iw then return end
    local sx, sy = w * iw, h * c.ih
    if flipY then sy = -sy end
    if sx ~= sx or sy ~= sy or sx > 500 or sx < -500 or sy > 500 or sy < -500 then SF.stop("size"); return end
    if sx < 0.001 and sx > -0.001 then sx = 0.001 end
    if sy < 0.001 and sy > -0.001 then sy = 0.001 end
    local osx, osy = c.sx, c.sy
    if osx == nil then
        c.sx, c.sy = sx, sy; pcall(c.fScl, c.e, sx, sy)
    else
        local tx = (osx < 0 and -osx or osx) * 0.03 + 0.002
        local ty = (osy < 0 and -osy or osy) * 0.03 + 0.002
        local dx, dy = sx - osx, sy - osy
        if dx > tx or -dx > tx or dy > ty or -dy > ty then c.sx, c.sy = sx, sy; pcall(c.fScl, c.e, sx, sy) end
    end
    sprMove(c, x, y, a)
    if alpha and alpha == alpha then
        local al = c.al
        if al == nil or alpha - al > 0.04 or al - alpha > 0.04 then c.al = alpha; pcall(c.fCol, c.e, 1, 1, 1, alpha) end
    end
    if c.vis ~= true then c.vis = true; pcall(c.fVis, c.e, 1) end
end
local function take(kind)
    local p = S.pool[kind]
    local c = p[#p]
    if c then p[#p] = nil end
    if c and not isValid(c.e) then return take(kind) end
    return c
end
local function give(c)
    if not c then return end
    sprHide(c)
    local p = S.pool[c.kind]; p[#p + 1] = c
end
local function tryCarrier(v)
    local e = toEntity(v)
    if not e or S.own[e._id] then return end
    local o = ord(e)
    local kind = o and kindOf(o)
    if not kind then return end
    local cl = claims()
    local c0 = cl[e._id]
    if type(c0) == "table" and c0.key ~= S.key and S.t - (c0.t or -99) < 5 then return end
    cl[e._id] = { key = S.key, t = S.t }
    local c = { e = e, kind = kind }
    S.own[e._id] = true
    S.allCar[#S.allCar + 1] = c
    S.nCar = S.nCar + 1
    pcall(e.setDraggable, e, 0)
    pcall(e.freeze, e, 1); pcall(e.setCollisionEnabled, e, 0); SF.set(e, "setGravityScale", 0)
    pcall(e.setVisible, e, 0); c.vis = false
    local p = S.pool[kind]; p[#p + 1] = c
end
local function scanStep()
    local sc = S.scan
    if sc.done then return end
    if not sc.list then
        local ok, l = false, nil
        if entity and entity.findAll then ok, l = pcall(entity.findAll) end
        if (not ok or type(l) ~= "table") and entity and entity.all_id then ok, l = pcall(entity.all_id) end
        if not ok or type(l) ~= "table" then sc.done = true; log("[Roach] the world list is not available: no effects"); return end
        sc.list, sc.i, sc.passes = l, 0, sc.passes + 1
    end
    local n = 0
    while n < CONFIG.SCAN_PER_TICK and S.nCar < TOTAL_CAR do
        local v = sc.list[sc.i + 1]
        if v == nil then break end
        sc.i = sc.i + 1; n = n + 1
        pcall(tryCarrier, v)
    end
    if S.nCar >= TOTAL_CAR or sc.list[sc.i + 1] == nil then
        sc.list = nil
        if S.nCar >= TOTAL_CAR or sc.passes >= 2 then
            sc.done = true
            log("[Roach] sprites ready: " .. S.nCar .. "/" .. TOTAL_CAR .. " (your textures " .. (function() local n = #(S.pool.skin or {}); for _ in pairs(S.skin) do n = n + 1 end; return n end)()
                .. "/" .. #SKIN .. ", roaches " .. #S.pool.roach .. ", bile " .. #S.pool.drop .. ", smoke " .. #S.pool.puff .. ")")
        end
    end
end
SF.nextClaim = 0
local function refreshClaims()
    if S.t < SF.nextClaim then return end
    SF.nextClaim = S.t + 2
    local cl = claims()
    for i = 1, #S.allCar do cl[S.allCar[i].e._id] = { key = S.key, t = S.t } end
end

---------------------------------------------------------------------
-- 4. SOUND AND LIGHT (hidden devices, driven with mechanic.*)
---------------------------------------------------------------------
local function devId(name)
    if type(inputs) ~= "table" or type(inputs.entity) ~= "table" then return nil end
    return idOf(inputs.entity[name])
end
local function mset(id, key, v)
    if type(v) == "number" and not SF.fin(v) then SF.stop("sound"); return end
    if id and mechanic and mechanic.setValue then pcall(mechanic.setValue, id, key, v) end
end
local function mact(id, on) if id and mechanic and mechanic.setActivation then pcall(mechanic.setActivation, id, on and 1 or 0) end end

local VOICE_INPUTS = { CONFIG.SYNTH_INPUT, CONFIG.SYNTH2_INPUT, CONFIG.SYNTH3_INPUT }
S.voices = {}
for v = 1, 3 do S.voices[v] = { q = {}, offAt = 0, on = false } end
local function playSound(list)
    if not CONFIG.SOUND_ON or type(list) ~= "table" then return end
    for k = 1, #list do
        local n = list[k]
        local V = S.voices[n[1]]
        if V then
            V.q[#V.q + 1] = { t = S.t + n[2], note = n[3], wave = CONFIG.WAVE[n[4]] or 0,
                              vol = clamp(n[5] * CONFIG.SOUND_VOLUME, 0, 100), len = n[6] }
        end
    end
    for v = 1, 3 do
        local q = S.voices[v].q
        for j = #q, 25, -1 do q[j] = nil end        -- never more than 24 notes waiting
        SF.isort(q, "t")
    end
end
local function updateSound()
    for v = 1, 3 do
        local V = S.voices[v]
        local id = devId(VOICE_INPUTS[v])
        if V.on and S.t >= V.offAt then V.on = false; mact(id, false) end
        local e = V.q[1]
        if e and S.t >= e.t then
            table.remove(V.q, 1)
            if V.on then
                V.on = false; mact(id, false); e.t = S.t + 0.001; table.insert(V.q, 1, e)
            elseif id then
                mset(id, "wave type", e.wave); mset(id, "volume", e.vol)
                mset(id, "pitch", 1); mset(id, "music note", e.note)
                mact(id, true)
                V.on, V.offAt = true, S.t + e.len
            end
        end
    end
end
---------------------------------------------------------------------
-- 5. LIVING THINGS (found slowly in the background, never the emperor itself)
---------------------------------------------------------------------
local function collectParts(e, cap)
    local rootId = rootIdOf(e._id)
    local parts, set = {}, {}
    local function add(id)
        if id and id ~= 0 and id ~= -1 and not set[id] then set[id] = true; parts[#parts + 1] = Entity(id) end
    end
    add(rootId); add(e._id)
    local qi = 1
    while qi <= #parts and #parts < (cap or 48) do
        local ch = call(parts[qi], "getChildren")
        for i = 1, min(seqLen(ch), 32) do add(idOf(ch[i])) end
        qi = qi + 1
    end
    return rootId, parts, set
end
local function isLivingName(names)
    if containsAny(names, CONFIG.NOT_LIVING_KEYWORDS) and not string.find(names, "living", 1, true) then return false end
    return containsAny(names, CONFIG.LIVING_KEYWORDS)
end
local function isOwnRoot(rid)
    return S.own[rid] or (S.melon and S.melon.rootId == rid) or (otherEmperor and otherEmperor(rid))
end
local function lifeStep()
    local L = S.life
    L.clsN = 0
    if not L.list then
        if S.t < L.next then return end
        L.next = S.t + 1.0
        local ok, l = false, nil
        if entity and entity.findAll then ok, l = pcall(entity.findAll) end
        if (not ok or type(l) ~= "table") and entity and entity.all_id then ok, l = pcall(entity.all_id) end
        if not ok or type(l) ~= "table" then return end
        L.list, L.i = l, 0
    end
    local n = 0
    while n < CONFIG.LIVING_SCAN_PER_TICK do
        local v = L.list[L.i + 1]
        if v == nil then L.list = nil; break end
        local id = idOf(v)
        if id and not S.own[id] then
            local rid = rootIdOf(id)
            if not isOwnRoot(rid) then
                local c = L.cls[rid]
                if c == nil then
                    if L.clsN >= 3 then break end          -- this one is looked at on the next tick
                    L.clsN = L.clsN + 1
                    c = livingThing(rid, id)
                    if not c then c = (propOk and propOk(rid)) and "prop" or false end
                    L.cls[rid] = c
                end
                if c == true then
                    local R = L.roots[rid]
                    if not R then R = {}; L.roots[rid] = R end
                    R.seen = S.t
                elseif c == "prop" then
                    local R = L.props[rid]
                    if not R then R = {}; L.props[rid] = R end
                    R.seen = S.t
                end
            end
        end
        L.i = L.i + 1; n = n + 1
    end
    -- forget things not seen for a while or gone: a list of what to check is taken every 0.5 s,
    -- then checked 12 a tick (instead of everything in one tick)
    local Q = L.pq or {}
    L.pq = Q
    if not L.pqi or L.pqi > #Q then
        if S.t < (L.pruneT or -1) then return end
        L.pruneT = S.t + 0.5
        -- what each thing is gets worked out again every 30 s, so the list never grows without end
        if S.t >= (L.clsT or 0) then L.clsT = S.t + 30; L.cls = {} end
        local m = 0
        for rid in pairs(L.roots) do m = m + 1; Q[m] = rid end
        for rid in pairs(L.props) do m = m + 1; Q[m] = rid end
        for j = #Q, m + 1, -1 do Q[j] = nil end
        L.pqi = 1
    end
    local last = min(#Q, L.pqi + 11)
    for k = L.pqi, last do
        local rid = Q[k]
        local R = L.roots[rid] or L.props[rid]
        if R and (S.t - (R.seen or 0) > 4 or isOwnRoot(rid) or not isValid(Entity(rid))) then
            L.roots[rid] = nil; L.props[rid] = nil
        end
    end
    L.pqi = last + 1
end
local function rootParts(rid)
    local R = S.life.roots[rid] or S.life.props[rid]
    if R and R.parts and S.t - (R.partsT or -9) < 2 then return R.parts end
    if S.pbF ~= S.frame then S.pbF, S.pbN = S.frame, 0 end
    if S.pbN >= 2 then return (R and R.parts) or {} end
    S.pbN = S.pbN + 1
    local _, parts = collectParts(Entity(rid), CONFIG.MAX_TARGET_PARTS)
    if R then R.parts, R.partsT = parts, S.t end
    return parts
end

---------------------------------------------------------------------
-- 6. INFESTATION (tint, damage over time)
---------------------------------------------------------------------
local spawnDrop -- forward
local function poison(rid, strength)
    if isOwnRoot(rid) then return end
    local P = S.poisoned[rid]
    local dur = CONFIG.POISON_TIME * (strength or 1)
    if P then P.untilT = max(P.untilT, S.t + dur); return end
    if S.poF ~= S.frame then S.poF, S.poN = S.frame, 0 end
    if S.poN >= 2 then return end
    S.poN = S.poN + 1
    local parts = rootParts(rid)
    local cols = {}
    local g = CONFIG.POISON_TINT
    for i = 1, #parts do
        local r, gg, b = call(parts[i], "getColor")
        cols[i] = (type(r) == "number") and { r, gg, b } or { 1, 1, 1 }
        SF.set(parts[i], "setColor", cols[i][1] * g[1], cols[i][2] * g[2], cols[i][3] * g[3], 1)
    end
    S.poisoned[rid] = { parts = parts, cols = cols, untilT = S.t + dur, nextT = S.t + CONFIG.POISON_STEP * (0.5 + math.random()) }
    playSound(CONFIG.SND_HIT)
    dbg("poisoned " .. tostring(rid))
end
SF.healthWarned = false
local function updatePoison()
    local steps = 0                                 -- at most 3 victims take their damage tick per tick
    for rid, P in pairs(S.poisoned) do
        if not isValid(Entity(rid)) then
            S.poisoned[rid] = nil
        elseif S.t >= P.untilT then
            for i = 1, #P.parts do
                local c = P.cols[i]
                if isValid(P.parts[i]) then SF.set(P.parts[i], "setColor", c[1], c[2], c[3], 1) end
            end
            S.poisoned[rid] = nil
        elseif S.t >= P.nextT and steps < 3 then
            steps = steps + 1
            P.nextT = S.t + CONFIG.POISON_STEP
            local dmg = CONFIG.POISON_DPS * CONFIG.POISON_STEP
            for i = 1, #P.parts do
                local p = P.parts[i]
                local ok, h = pcall(p.getHealth, p)
                if ok and type(h) == "number" then
                    SF.set(p, "setHealth", max(0, h - dmg))
                elseif not SF.healthWarned then
                    SF.healthWarned = true; log("[Roach] this game version does not report health: bites only tint")
                end
            end
            if math.random() < CONFIG.POISON_DRIP and #P.parts > 0 then
                local x, y = getPos(P.parts[math.random(1, #P.parts)])
                if x then spawnDrop(x, y - 0.1, (math.random() - 0.5) * 0.6, -0.5, false) end
            end
        end
    end
end
-- every living thing with a part inside a test(x, y) area gets poisoned
local function poisonArea(test, strength, cx, cy, reach)
    local rr = reach and (reach + 2) ^ 2
    for rid in pairs(S.life.roots) do
        local P = S.poisoned[rid]
        local skip = P and P.untilT - S.t > CONFIG.POISON_TIME * 0.5
        if not skip and rr and SF.rc then
            local x, y = SF.rc(rid)
            skip = x == nil or (x - cx) ^ 2 + (y - cy) ^ 2 > rr
        end
        if not skip then
            local parts = rootParts(rid)
            for i = 1, #parts do
                local x, y = getPos(parts[i])
                if x and test(x, y) then poison(rid, strength); break end
            end
        end
    end
end

---------------------------------------------------------------------
-- 7. THE MELON UNDER THE EMPEROR
---------------------------------------------------------------------
local function melonPos()
    if not S.melon then return nil end
    return getPos(S.melon.core)
end
local function melonFeetY()
    local lo
    for i = 1, #S.melon.parts do
        local _, y = getPos(S.melon.parts[i])
        if y and (not lo or y < lo) then lo = y end
    end
    return lo
end
local function partSize(p)
    local ok, w, h = pcall(p.getBaseSize, p)
    if ok and type(w) == "number" and type(h) == "number" and w > 0.02 and h > 0.02 and w < 4 and h < 4 then
        local sx, sy = call(p, "getScale")
        sx = type(sx) == "number" and abs(sx) or 1; sy = type(sy) == "number" and abs(sy) or sx
        return w * sx, h * sy
    end
    local ok2, _, _, W, H = pcall(p.getBounds, p)
    if ok2 and type(W) == "number" and type(H) == "number" and W > 0 and H > 0 then return W, H end
    return 0.3, 0.3
end
local function setMelonVisible(on)
    if not S.melon or S.melonHidden == (not on) then return end
    S.melonHidden = not on
    for i = 1, #S.melon.parts do pcall(S.melon.parts[i].setVisible, S.melon.parts[i], on and 1 or 0) end
end
local function lerpAngle(a, b, k)
    local d = (b - a + 180) % 360 - 180
    return a + d * k
end
---------------------------------------------------------------------
-- 8. ACID DROPLETS: moved by the chip, they infest what they touch
---------------------------------------------------------------------
spawnDrop = function(x, y, vx, vy, hurts)
    local c = take("drop")
    if not c then return false end
    S.drops[#S.drops + 1] = { c = c, x = x, y = y, vx = vx, vy = vy, t0 = S.t, hurts = hurts,
                              size = CONFIG.DROP_SIZE * (0.75 + math.random() * 0.5) }
    return true
end
local function updateDrops(dt)
    if #S.drops == 0 then return end
    -- the living things the drops can reach, gathered 10 times a second into reused tables:
    -- a box around each one, then its parts, so a drop only looks closely at what it is inside the box of
    local hurting = false
    local ax0, ax1, ay0, ay1 = 1e9, -1e9, 1e9, -1e9
    for i = 1, #S.drops do
        local d = S.drops[i]
        if d.hurts then
            hurting = true
            if d.x < ax0 then ax0 = d.x end
            if d.x > ax1 then ax1 = d.x end
            if d.y < ay0 then ay0 = d.y end
            if d.y > ay1 then ay1 = d.y end
        end
    end
    local targets, boxes = S.dropT or {}, S.dropB or {}
    S.dropT, S.dropB = targets, boxes
    if hurting and S.t >= (S.dropTT or -1) and SF.rc then
        S.dropTT = S.t + 0.1
        ax0, ax1, ay0, ay1 = ax0 - 4, ax1 + 4, ay0 - 4, ay1 + 4
        local n, nb, hr = 0, 0, CONFIG.HIT_RADIUS
        for rid in pairs(S.life.roots) do
            if nb >= 8 then break end
            local cx, cy = SF.rc(rid)
            if cx and cx > ax0 and cx < ax1 and cy > ay0 and cy < ay1 then
                local parts = rootParts(rid)
                local first, bx0, bx1, by0, by1 = n + 1, 1e9, -1e9, 1e9, -1e9
                for i = 1, min(#parts, 16) do
                    local x, y = getPos(parts[i])
                    if x then
                        n = n + 1
                        local T = targets[n] or {}
                        targets[n] = T
                        T[1], T[2], T[3], T[4] = rid, x, y, parts[i]
                        if x < bx0 then bx0 = x end
                        if x > bx1 then bx1 = x end
                        if y < by0 then by0 = y end
                        if y > by1 then by1 = y end
                    end
                end
                if n >= first then
                    nb = nb + 1
                    local B = boxes[nb] or {}
                    boxes[nb] = B
                    B[1], B[2], B[3], B[4], B[5], B[6] = bx0 - hr, bx1 + hr, by0 - hr, by1 + hr, first, n
                end
            end
        end
        for j = #targets, n + 1, -1 do targets[j] = nil end
        for j = #boxes, nb + 1, -1 do boxes[j] = nil end
    end
    if not hurting then
        for j = #targets, 1, -1 do targets[j] = nil end
        for j = #boxes, 1, -1 do boxes[j] = nil end
    end
    local keep, R2 = {}, CONFIG.HIT_RADIUS * CONFIG.HIT_RADIUS
    for i = 1, #S.drops do
        local d = S.drops[i]
        local dt = SF.due(d, i)
        local dead = S.t - d.t0 > CONFIG.DROP_LIFE
        if dt and not dead then
            d.vy = d.vy - CONFIG.DROP_GRAVITY * dt
            d.x, d.y = d.x + d.vx * dt, d.y + d.vy * dt
            if d.hurts then
                local x, y = d.x, d.y
                for b = 1, #boxes do
                    local B = boxes[b]
                    if x > B[1] and x < B[2] and y > B[3] and y < B[4] then
                        for j = B[5], B[6] do
                            local T = targets[j]
                            local ex, ey = T[2] - x, T[3] - y
                            if ex * ex + ey * ey < R2 then
                                poison(T[1], 1)
                                local p = T[4]
                                local vx, vy = getVel(p)
                                SF.vel(p, vx + d.vx * 0.1 * CONFIG.SPRAY_PUSH, vy + d.vy * 0.05 * CONFIG.SPRAY_PUSH)
                                dead = true; break
                            end
                        end
                        if dead then break end
                    end
                end
            end
        end
        if dead then
            give(d.c)
        else
            if dt then
                local a = math.deg(atan2(d.vx, -d.vy))
                local px = CONFIG.TEX_PX.drop
                sprDraw(d.c, d.x, d.y, a, d.size * px[1] / px[2], d.size, 1)
            end
            keep[#keep + 1] = d
        end
    end
    S.drops = keep
end

local function updateClouds()
    local keep = {}
    for i = 1, #S.clouds do
        local C = S.clouds[i]
        local age = S.t - C.t0
        if age > CONFIG.CLOUD_LIFE then
            for k = 1, #C.puffs do give(C.puffs[k].c) end
        else
            local grow = min(1, age / 0.8)
            local fade = age > CONFIG.CLOUD_LIFE - 1.5 and (CONFIG.CLOUD_LIFE - age) / 1.5 or 1
            C.y = C.y + 0.08 * S.dt * CONFIG.HEAVY_EVERY
            for k = 1, #C.puffs do
                local p = C.puffs[k]
                p.a = p.a + p.w * S.dt * CONFIG.HEAVY_EVERY
                local r = p.r * grow
                local sz = p.s * (0.6 + 0.4 * grow) * (1 + 0.08 * sin(S.t * 2 + p.ph))
                sprDraw(p.c, C.x + cos(p.a) * r, C.y + sin(p.a) * r * 0.6, p.a * 20, sz, sz, 0.75 * fade)
            end
            C.R = CONFIG.CLOUD_RADIUS * grow
            if S.t >= (C.hitT or -1) then
                C.hitT = S.t + 0.25
                C.test = C.test or function(x, y) return (x - C.x) ^ 2 + ((y - C.y) / 0.8) ^ 2 < C.R * C.R end
                poisonArea(C.test, 0.8, C.x, C.y, C.R)
            end
            keep[#keep + 1] = C
        end
    end
    S.clouds = keep
end
local function pressed(name)
    local t = type(inputs) == "table" and inputs.num
    local v = type(t) == "table" and t[name]
    local down = type(v) == "number" and v > 0.5
    local was = S.buttons[name] == true
    S.buttons[name] = down
    return down and not was
end
-- a blend written for 60 ticks a second, made the same at any tick rate
local function perTick(k) return 1 - (1 - k) ^ (min(0.1, S.dt) * 60) end

-- the skin carriers are not pooled: each one is a fixed slot (its sorting order says which)
local function adoptSkin()
    local P = S.pool.skin
    if not P then return end
    for i = 1, #P do
        local c = P[i]
        local o = ord(c.e)
        local slot = o and floor((o - CONFIG.ORD_SKIN) / 10 + 0.5) + 1
        if slot and SKIN[slot] and not S.skin[slot] then
            S.skin[slot] = c; c.slot = slot; c.baseOrd = o
            local ln = call(c.e, "getSortingLayer"); c.baseLayer = (type(ln) == "string" and ln ~= "") and ln or "Default"
        end
    end
    S.pool.skin = {}
end

---------------------------------------------------------------------
-- 7b. BINDING THE MELON
---------------------------------------------------------------------
-- speech bubbles: each carrier's sorting order says which line it is
local function adoptSay()
    local P = S.pool.say
    if not P or #P == 0 then return end
    for i = 1, #P do
        local c = P[i]
        local o = ord(c.e)
        local k = o and floor((o - CONFIG.ORD_SAY) / 10 + 0.5) + 1
        local name = k and CONFIG.SAY_LINES[k]
        if name and not S.sayCar[name] then S.sayCar[name] = c end
    end
    S.pool.say = {}
end
local function partName(p)
    return tostring(call(p, "getName") or "")
end
local function bindMelon(e)
    if not e then return end
    local rootId, parts, set = collectParts(e)
    local core, bm, head = parts[1], -1, nil
    local byName, hp0 = {}, {}
    for i = 1, #parts do
        local p = parts[i]
        local m = call(p, "getMass")
        if type(m) == "number" and m > bm then core, bm = p, m end
        S.own[p._id] = true
        local nm = partName(p)
        byName[nm] = p
        if string.find(string.lower(nm), "head", 1, true) then head = p end
        local h = call(p, "getHealth")
        if type(h) == "number" then hp0[p._id] = h end
    end
    S.own[rootId] = true
    for name, alts in pairs(PART_ALIASES) do
        if not byName[name] then
            for k = 1, #alts do if byName[alts[k]] then byName[name] = byName[alts[k]]; break end end
        end
    end
    S.melon = { rootId = rootId, parts = parts, set = set, core = core, head = head or core, byName = byName, hp0 = hp0 }
    if CONFIG.KEEP_UPRIGHT then pcall(core.freezeRotation, core, 1); SF.set(core, "setAngle", 0) end
    S.legs.lastX, S.gy, S.hpSum = nil, nil, nil
    S.melonHidden = false
    S.tf, S.bindT = nil, S.t
    if CONFIG.TRANSFORM_ON_SPAWN then S.form, S.tfPending = "melon", true else S.form, S.tfPending = "emperor", false end
    local missing = {}
    for i = 1, #SKIN do if not byName[SKIN[i].part] then missing[#missing + 1] = SKIN[i].part end end
    if #missing > 0 then
        local names = {}
        for i = 1, min(#parts, 20) do names[#names + 1] = partName(parts[i]) end
        log("[Roach] no part named " .. table.concat(missing, ", ") .. ". Parts: " .. table.concat(names, ", "))
    end
    log("[Roach] the emperor rises: " .. #parts .. " parts")
end

function OnSpawned(requestId, entities, reason)
    local ok, err = pcall(function()
        local n = (type(entities) == "table") and seqLen(entities) or 0
        local first = n > 0 and toEntity(entities[1])
        if S.spawnPending <= 0 or not first then
            if S.spawnPending > 0 and n == 0 then log("[Roach] could not spawn the melon: " .. tostring(reason)) end
            return
        end
        S.spawnPending = S.spawnPending - 1
        if S.melon then
            local id = idOf(first)
            local r = id and Entity(rootIdOf(id)) or first
            pcall(r.delete, r)
            return
        end
        bindMelon(first)
    end)
    if not ok then reportError("OnSpawned", err, S.t) end
end
local function ensureMelon()
    if S.melon and S.t < (S.melonOkT or -1) then return true end
    if S.melon and isValid(S.melon.core) then S.melonOkT = S.t + 0.5; return true end
    if S.melon then log("[Roach] the emperor's body is gone"); S.melon = nil end
    local wired = type(inputs) == "table" and type(inputs.entity) == "table" and toEntity(inputs.entity[CONFIG.MELON_INPUT])
    if wired and isValid(wired) then bindMelon(wired); return true end
    if spawn and spawn.create and S.spawnTries < CONFIG.SPAWN_TRIES and S.t - S.spawnAt >= CONFIG.SPAWN_RETRY then
        S.spawnTries = S.spawnTries + 1; S.spawnAt = S.t
        if S.spawnTries > 1 then log("[Roach] the melon has not appeared yet, spawning it again (try " .. S.spawnTries .. ")") end
        local x, y = 0, 0
        if camera and camera.getPosition then
            local ok, cx, cy = pcall(camera.getPosition)
            if ok and type(cx) == "number" then x, y = cx, cy end
        end
        if not (SF.fin(x) and SF.fin(y)) then x, y = 0, 0 end      -- never spawn at a broken position
        local ok = pcall(spawn.create, CONFIG.MELON_ALIAS, x + CONFIG.SPAWN_OFFSET[1], y + CONFIG.SPAWN_OFFSET[2])
        if ok then S.spawnPending = S.spawnPending + 1 else log("[Roach] spawn.create failed") end
    end
    return false
end

---------------------------------------------------------------------
-- 7c. THE EMPEROR'S LOOK: your textures, scaled up around the melon's feet
---------------------------------------------------------------------
-- the frame shared by every texture this tick: ground anchor, mirroring
local V = { ax = 0, ay = 0, K = 1, mirror = false, f = 1 }
local function frame()
    local m = S.melon
    local ax = getPos(m.core)
    local fy = melonFeetY() or 0
    if not S.gy or S.air or fy < S.gy or abs(fy - S.gy) > 2 then S.gy = fy      -- in the air: follow the feet exactly
    else S.gy = S.gy + (fy - S.gy) * min(1, S.dt * 2.5) end
    V.ax, V.ay = ax or 0, S.gy
    V.K = CONFIG.SIZE
    local psx = call(m.core, "getScale")
    local gm = (type(psx) == "number" and psx < 0) and -1 or 1
    V.f = S.face
    V.mirror = (gm ~= S.face)
end
-- where a point of the melon appears on the emperor
local function vpoint(x, y)
    local X, Y = V.ax + V.K * (x - V.ax), V.ay + V.K * (y - V.ay)
    if V.mirror then X = V.ax - (X - V.ax) end
    return X, Y
end
local function vpos(p)
    local x, y = getPos(p)
    if not x then return nil end
    return vpoint(x, y)
end
local STAB_SLOT = nil
for i = 1, #SKIN do if SKIN[i].part == CONFIG.STAB_PART then STAB_SLOT = i end end
---------------------------------------------------------------------
-- 7a. THE FRAME: every texture is placed on a skeleton measured in texture pixels (CONFIG.RIG),
-- drawn at SKIN_PPU pixels per unit. Built in his own frame (x forward, y up from the ground) and
-- turned to the world in one place, so every part (the chest included) mirrors the same way.
---------------------------------------------------------------------
local function skinU() return CONFIG.SKIN_SCALE / CONFIG.SKIN_PPU end
local function rigPoint(lx, ly)
    local u = skinU()
    return V.ax + S.face * lx * u, V.ay + ly * u
end
local RJ = {}           -- this tick's joints: { world x, world y, world angle }
local function rigPose()
    local R = CONFIG.RIG
    local L = S.legs
    local gk = (L and L.gk) or 0
    local ph = (L and L.C and L.C > 0) and (L.dist / L.C) or 0
    local bob = S.bob or 0
    local br = R.breathe * sin(S.t * 1.7)
    local fl = S.flinch or 0
    local lean = 14 * fl                                   -- + = top tilts back (he recoils)
    local f = S.face
    local function P(q, dx, dy, a)
        local X, Y = rigPoint(q[1] + (dx or 0) - 22 * fl, q[2] + (dy or 0) + br)
        return { X, Y + bob, f * (a or 0) }
    end
    local sw = sin(2 * pi * ph) * gk
    RJ.lower = P(R.lower, 0, 0, lean * 0.2)
    RJ.middle = P(R.middle, 0, 0, lean * 0.45)
    RJ.neck = P(R.neck, 0, 0, lean * 0.6 + R.robeSway * sw)
    RJ.head = P(R.head, 0, 0.6 * sin(S.t * 2.3), lean + 1.5 * sin(S.t * 0.9))
    -- arms: hang from the shoulders and swing against the legs
    local u = skinU()
    for k, side in ipairs({ "F", "B" }) do
        local sh = (k == 1) and R.shoulderF or R.shoulderB
        local th = R.armHang[k] + ((k == 1) and 1 or -1) * R.armSwing * sw + lean * 0.6
        local s0 = P(sh, 0, 0, th)
        local ex, ey = s0[1] + f * sin(math.rad(th)) * R.upperArm * u, s0[2] - cos(math.rad(th)) * R.upperArm * u
        local fa = th + R.forearmHang[k] + ((k == 1) and 1 or -1) * 0.5 * R.armSwing * sin(2 * pi * ph - 0.6) * gk
        RJ["up" .. side] = s0
        RJ["fore" .. side] = { ex, ey, f * fa }
    end
end
local RIG_OF = { Head = "head", UpperBody = "neck", MiddleBody = "middle", LowerBody = "lower",
                 ArmF = "upF", HandF = "foreF", ArmB = "upB", HandB = "foreB" }
local function rigAnchor(d)
    local j = RJ[RIG_OF[d.part] or ""]
    if not j then return nil end
    return j[1], j[2], j[3]
end
-- where his head is (for speech, spit and effects)
local function headPos()
    if RJ.head then return RJ.head[1], RJ.head[2] end
    local u = skinU()
    return V.ax, V.ay + CONFIG.RIG.head[2] * u
end
local drawStab -- forward
-- the point of a part where its texture is pinned, on the big emperor
local function anchorOf(d, p)
    local x, y = getPos(p)
    if not x then return nil end
    local a = call(p, "getAngle")
    a = type(a) == "number" and a or 0
    if d.at ~= 0 then
        local _, h = partSize(p)
        local r = math.rad(a)
        x, y = x - sin(r) * h * d.at, y + cos(r) * h * d.at
    end
    local X, Y = vpoint(x, y)
    local A = a * (d.sway or 1)
    if V.mirror then A = -A end
    return X, Y, A
end
---------------------------------------------------------------------
-- 7b. WALKING: steps worked out by the chip (the hidden melon only carries the body along)
---------------------------------------------------------------------
-- two bones from a hip to a foot: where the knee goes (bent towards +x, the way it faces)
local function solveKnee(tx, ty, L1, L2)
    local d = sqrt(tx * tx + ty * ty)
    if d < 1e-4 then tx, ty, d = 0, -1e-4, 1e-4 end
    local far, near = (L1 + L2) * 0.999, abs(L1 - L2) + 0.01
    if d > far then tx, ty, d = tx / d * far, ty / d * far, far
    elseif d < near then tx, ty, d = tx / d * near, ty / d * near, near end
    local c = clamp((L1 * L1 + d * d - L2 * L2) / (2 * L1 * d), -1, 1)
    local a = atan2(ty, tx) + math.acos(c)
    return cos(a) * L1, sin(a) * L1, tx, ty
end
local function easeIO(q) return q * q * (3 - 2 * q) end
-- angle that turns a texture's "down" along the bone from (x1,y1) to (x2,y2)
local function boneAngle(x1, y1, x2, y2) return math.deg(atan2(x2 - x1, -(y2 - y1))) end
-- which melon part each walking slot replaces, and which side it is on
local LEG_ROLE = { LegF = { "hip", 1 }, LowerLegF = { "knee", 1 }, FootF = { "sole", 1 },
                   LegB = { "hip", 2 }, LowerLegB = { "knee", 2 }, FootB = { "sole", 2 } }
local function legPose(dt)
    local L = S.legs
    local m = S.melon
    local K = V.K / 2.2
    -- how far and how fast the body has really moved (works whatever moves it)
    local x = getPos(m.core)
    if not x then return end
    if L.lastX then
        local dx = abs(x - L.lastX)
        if S.air then L.spd = L.spd * (1 - min(1, dt * 8))             -- in the air: no steps
        elseif dx < 1.5 then L.dist = L.dist + dx; L.spd = L.spd + (dx / max(dt, 0.001) - L.spd) * min(1, dt * 8) end
    end
    L.lastX = x
    L.gk = L.gk + (clamp(L.spd / 0.35, 0, 1) - L.gk) * min(1, dt * 6)
    local u0 = skinU()
    local L1, L2, AH = CONFIG.THIGH_PX * u0, CONFIG.SHIN_PX * u0, CONFIG.ANKLE_PX * u0
    local C = CONFIG.STRIDE * K
    L.C = C
    local D = CONFIG.STANCE
    local half = D * C * 0.5
    local ph = L.dist / C
    local ground = V.ay - 0.05
    local f = S.face
    for leg = 1, 2 do
        -- the hip: where the melon's leg joins its body (or a standing height if that leg is gone)
        local R = CONFIG.RIG
        local hx, hy = rigPoint(R.hip[1] + ((leg == 1) and R.hipSpread or -R.hipSpread) - 22 * (S.flinch or 0), R.hip[2])
        hy = hy + (S.bob or 0)
        -- the foot: planted and sliding back under the body, then lifted in an arc and swung forward
        local u = (ph + ((leg == 1) and 0 or 0.5)) % 1
        local fx, fy
        if u < D then fx, fy = half - 2 * half * u / D, 0
        else local q = (u - D) / (1 - D); fx, fy = -half + 2 * half * easeIO(q), CONFIG.STEP_LIFT * K * sin(pi * q) end
        local touch = L.gk > 0.5 and L.pu[leg] > 0.75 and u < 0.25     -- this foot just landed
        if CONFIG.SOUND_ON and touch then playSound(CONFIG.SND_STEP) end
        L.pu[leg] = u
        local st = CONFIG.STAND_FEET[leg] * K
        fx, fy = st + (fx - st) * L.gk, fy * L.gk
        if S.air then fy = fy + CONFIG.JUMP_TUCK * u0 * (S.air.tuck or 0) * ((leg == 1) and 1 or 0.75) end
        local sx, sy = V.ax + f * fx, ground + fy
        -- knee by two-bone solving, in a frame where +x is the way it faces
        local kx, ky, ax, ay = solveKnee(f * (sx - hx), (sy + AH) - hy, L1, L2)
        local J = L.J[leg] or {}
        J.hx, J.hy = hx, hy
        J.kx, J.ky = hx + f * kx, hy + ky
        J.ax, J.ay = hx + f * ax, hy + ay
        J.sx, J.sy = J.ax, J.ay - AH
        L.J[leg] = J
        if touch and trailStep then trailStep(leg, J.sx, ground) end
    end
    -- the body dips twice per step cycle
    S.bob = -CONFIG.BOB * K * L.gk * (1 - cos(4 * pi * ph)) * 0.5
end
-- where a walking slot goes: the joint it hangs from and the bone it follows
local function legAnchor(d)
    local role = LEG_ROLE[d.part]
    local J = role and S.legs.J[role[2]]
    if not J or not J.kx then return nil end
    if role[1] == "hip" then return J.hx, J.hy, boneAngle(J.hx, J.hy, J.kx, J.ky) end
    if role[1] == "knee" then return J.kx, J.ky, boneAngle(J.kx, J.ky, J.ax, J.ay) end
    return J.sx, J.sy, boneAngle(J.kx, J.ky, J.ax, J.ay) * CONFIG.FOOT_TILT
end
-- puts a texture with its pin on (X, Y), turned by A
local function placeSprite(c, d, X, Y, A, SCL, u)
    local ox, oy = (d.pin[1] - d.w * 0.5) * u * V.f, (d.h * 0.5 - d.pin[2]) * u
    local r = math.rad(A)
    local cx, cy = X - (ox * cos(r) - oy * sin(r)), Y - (ox * sin(r) + oy * cos(r))
    -- never hand the game a broken number (it can hang the physics)
    if cx ~= cx or cy ~= cy or A ~= A or abs(cx) > 1e5 or abs(cy) > 1e5 then return end
    local sx, sy = SCL * V.f, SCL
    if c.sx ~= sx or c.sy ~= sy or S.t - (c.sxT or -9) > 1 then
        c.sx, c.sy, c.sxT = sx, sy, S.t; SF.scale(c.e, sx, sy)
    end
    sprMove(c, cx, cy, A)
end

local function skinDraw()
    local m = S.melon
    local u = skinU()
    local SCL = u / TEXEL
    local base = S.skinBase
    for slot, c in pairs(S.skin) do
        local d = SKIN[slot]
        local gone = false
        if S.t >= (c.okT or -1) then c.okT = S.t + 0.8 + math.random() * 0.4; gone = not isValid(c.e) end
        if gone then
            S.skin[slot] = nil
        elseif slotReveal(slot) <= 0 then
            if c.vis ~= false then c.vis = false; pcall(c.e.setVisible, c.e, 0) end
        else
            local rev = slotReveal(slot)
            local walk = CONFIG.STEP_LEGS and LEG_ROLE[d.part]
            local X, Y, A
            if walk then X, Y, A = legAnchor(d) else X, Y, A = rigAnchor(d) end
            if X then
                if slot == STAB_SLOT and S.stab then
                    drawStab(c, d, X, Y, A, SCL, u)
                else
                    -- while transforming, each piece grows into place from its joint and fades in
                    local g = (rev < 1) and (0.5 + 0.5 * (1 - (1 - rev) ^ 2)) or 1
                    placeSprite(c, d, X, Y, A, SCL * g, u * g)
                end
                local al = (rev < 1) and rev or 1
                if c.tfa ~= al and (al == 1 or c.tfa == nil or abs(al - c.tfa) > 0.04) then
                    c.tfa = al; SF.set(c.e, "setColor", 1, 1, 1, al)
                end
                if c.vis ~= true then
                    c.vis = true
                    pcall(c.e.setVisible, c.e, 1)
                    if not base then
                        local ln, o = call(m.core, "getSortingLayer")
                        base = { (type(ln) == "string" and ln ~= "") and ln or c.baseLayer or "Default", type(o) == "number" and o or 0 }
                        S.skinBase = base
                    end
                end
                -- the stabbing arm comes to the front while it strikes
                local rk = (slot == STAB_SLOT and S.stab) and 15 or d.rank
                if c.rk ~= rk and base then
                    c.rk = rk
                    pcall(c.e.setSortingLayer, c.e, base[1], base[2] + floor(rk * 2))
                end
            end
        end
    end
    -- hide the melon once its look is in place
    local covered = (S.form == "emperor" and not S.tf) or (S.tf and S.tf.hideMelon)
    local want = CONFIG.HIDE_MELON and next(S.skin) ~= nil and covered and true or false
    if want ~= S.melonHidden then setMelonVisible(not want) end
end
local function skinRelease()
    for slot, c in pairs(S.skin) do
        if isValid(c.e) then
            pcall(c.e.setVisible, c.e, 0)
            if c.baseOrd then pcall(c.e.setSortingLayer, c.e, c.baseLayer or "Default", c.baseOrd) end
        end
    end
end

---------------------------------------------------------------------
-- 8b. TARGETS AND WALKING
---------------------------------------------------------------------
local RC = {}           -- this tick's centres: rid -> { frame, x, y, lowest y }
local function rootCenter(rid)
    if S.frame >= (S.rcSweep or 0) then           -- forget targets not asked about for a while, so this never grows
        S.rcSweep = S.frame + 120
        for k, M in pairs(RC) do if S.frame - M[1] > 60 then RC[k] = nil end end
    end
    local M = RC[rid]
    if M and M[1] == S.frame then return M[2], M[3], M[4] end
    local parts = rootParts(rid)
    local sx, sy, n, lo = 0, 0, 0, nil
    local np = #parts
    local n3 = (np <= 3) and np or 3
    for i = 1, n3 do
        local p = (np <= 3) and parts[i] or ((i == 1) and parts[1] or ((i == 2) and parts[floor(np / 2) + 1] or parts[np]))
        local x, y = getPos(p)
        if x then sx, sy, n = sx + x, sy + y, n + 1; if not lo or y < lo then lo = y end end
    end
    if not M then M = {}; RC[rid] = M end
    M[1] = S.frame
    if n == 0 then M[2], M[3], M[4] = nil, nil, nil; return nil end
    M[2], M[3], M[4] = sx / n, sy / n, lo
    return M[2], M[3], M[4]
end
SF.rc = rootCenter
-- a living thing counts as alive until its head (or every part) has no health left
local function aliveRoot(rid)
    local R = S.life.roots[rid]
    if not R then return false end
    if R.dead then return false end         -- once dead it stays dead (even when its head has melted)
    if R.aliveT and S.t - R.aliveT < 0.8 then return R.alive end
    local parts = rootParts(rid)
    local known, any, headDead = false, false, false
    -- its head (found once) and 3 other parts, taken in turn, instead of every part each time
    if R.headP and not isValid(R.headP) then R.headP = nil end
    if R.headP == nil then
        if S.lrF ~= S.frame then S.lrF, S.lrN = S.frame, 0 end
        if S.lrN >= 8 then return R.alive ~= false end      -- looked up next tick
        S.lrN = S.lrN + 4
        R.headP = false
        for i = 1, #parts do
            if string.find(string.lower(tostring(call(parts[i], "getName") or "")), "head", 1, true) then R.headP = parts[i]; break end
        end
    end
    local check = {}
    if R.headP then check[1] = R.headP end
    local np = #parts
    R.rr = (R.rr or 0)
    for k = 1, min(3, np) do R.rr = R.rr % np + 1; check[#check + 1] = parts[R.rr] end
    for i = 1, #check do
        local h = call(check[i], "getHealth")
        if type(h) == "number" then
            known = true
            if h > 0 then
                if check[i] ~= R.headP then any = true end
            elseif check[i] == R.headP then headDead = true end
        end
    end
    if R.headP and not headDead then
        local h = call(R.headP, "getHealth")
        if type(h) == "number" and h > 0 then any = true end
    end
    R.alive = #parts > 0 and (not known or (any and not headDead))
    R.aliveT = S.t
    if not R.alive and #parts > 0 then R.dead = true end
    return R.alive
end
-- EVERY living thing on the map, nearest first (refreshed 4 times a second)
local function trackList()
    local T = S.track
    if S.t - T.t < 0.25 then return T.list end
    local list = {}
    local cy = V.ay + 1.2 * V.K * 0.5
    for rid, Rr in pairs(S.life.roots) do
        local x, y = rootCenter(rid)
        -- spread out when each thing's list of parts is refreshed, so they don't all refresh in one tick
        if Rr.partsT and not Rr.jit then Rr.jit = true; Rr.partsT = Rr.partsT - math.random() * 1.6 end
        if x and abs(x - V.ax) < CONFIG.TRACK_RANGE and aliveRoot(rid) then
            local dx, dy = x - V.ax, (y - cy) * 0.5
            list[#list + 1] = { rid = rid, x = x, y = y, d = sqrt(dx * dx + dy * dy) }
        end
    end
    SF.isort(list, "d")
    -- whoever provoked it (tapped, looked at it) is hunted first for a while
    if S.prio and S.t < S.prioT then
        for i = 2, #list do
            if list[i].rid == S.prio then table.insert(list, 1, table.remove(list, i)); break end
        end
    end
    T.t, T.list = S.t, list
    S.tracked = #list
    return list
end
-- corpses and objects close to the emperor (what the roaches clean up)
local function leftovers()
    local out = {}
    local reach = CONFIG.SIGHT * 1.5
    for rid in pairs(S.life.roots) do
        if not aliveRoot(rid) then
            local x = rootCenter(rid)
            if x and abs(x - V.ax) < reach then out[#out + 1] = { rid = rid, d = abs(x - V.ax) } end
        end
    end
    if CONFIG.DISSOLVE_PROPS then
        for rid in pairs(S.life.props) do
            local x = rootCenter(rid)
            if x and abs(x - V.ax) < reach then out[#out + 1] = { rid = rid, d = abs(x - V.ax) } end
        end
    end
    SF.isort(out, "d")
    return out
end
local function nearestTarget()
    local T = trackList()[1]
    if not T then return nil end
    return T.rid, T.d, T.x
end
local function updateFacing()
    if S.stab then return end
    local vx = getVel(S.melon.core)
    if S.t >= S.turnHold and abs(vx) > 0.6 then S.face = vx > 0 and 1 or -1 end
end

---------------------------------------------------------------------
-- 8c. OTHER EMPERORS AND WHAT MAY BE DISSOLVED
---------------------------------------------------------------------
local function emperors()
    if type(shared) ~= "table" then return {} end
    local t = shared.roach_emperors
    if type(t) ~= "table" then t = {}; shared.roach_emperors = t end
    return t
end
otherEmperor = function(rid)
    if S.empF ~= S.frame then S.empF, S.empT = S.frame, emperors() end
    local t = S.empT[rid]
    return type(t) == "table" and t.key ~= S.key and S.t - (t.t or -99) < 5
end
local function registerEmperor()
    if not S.melon then return end
    local E = emperors()
    local m = E[S.melon.rootId]
    if type(m) ~= "table" or m.key ~= S.key then m = {}; E[S.melon.rootId] = m end
    m.key, m.t = S.key, S.t
end
-- objects the roaches may melt: not a device, not a sprite carrier, not huge, not an emperor
-- never food, whatever the game calls it in your language: this chip itself, everything wired to it (the
-- button panel, the synthesizers, the hitbox), the emperor, the sprites, and anything invisible
local WIRED = { t = -99, set = {} }
local function protected(id)
    if not id then return true end
    if S.t - WIRED.t > 1 then
        WIRED.t, WIRED.set = S.t, {}
        local function add(v)
            local i = idOf(v)
            if i then WIRED.set[i] = true; local r = rootIdOf(i); if r then WIRED.set[r] = true end end
        end
        if type(inputs) == "table" and type(inputs.entity) == "table" then
            for _, v in pairs(inputs.entity) do add(v) end
        end
        if type(__CHIP_ENTITY_ID) == "number" then add(__CHIP_ENTITY_ID) end
    end
    if WIRED.set[id] or S.own[id] or claims()[id] then return true end
    local rid = rootIdOf(id)
    if rid and (WIRED.set[rid] or isOwnRoot(rid) or claims()[rid]) then return true end
    local e = Entity(id)
    local vis = call(e, "isVisible")
    if vis == false or vis == 0 then return true end
    return false
end
-- IS IT ALIVE? Works in any language: a creature is built from the game's own body parts (Head, UpperBody,
-- LegF, ArmB...). Those part names are never translated, so they are checked first; the item's own name
-- (melon, human, zombie...) only helps when the game gives it in English.
local BODY_WORDS = { "head", "upperbody", "middlebody", "lowerbody", "legf", "legb", "armf", "armb",
                     "handf", "handb", "footf", "footb" }
livingThing = function(rid, id)
    local e = Entity(rid)
    if not isValid(e) or protected(rid) or isDevice(rid) then return false end
    local _, parts = collectParts(e, 16)
    local seen, hits = {}, 0
    for i = 1, #parts do
        local n = string.gsub(string.lower(tostring(call(parts[i], "getName") or "")), "[^%a]", "")
        for k = 1, #BODY_WORDS do
            local w = BODY_WORDS[k]
            if not seen[w] and string.find(n, w, 1, true) then seen[w] = true; hits = hits + 1 end
        end
        if hits >= CONFIG.LIVING_MIN_PARTS then return true end
    end
    return isLivingName(nameOf(e) .. " " .. nameOf(Entity(id)))
end
-- a game device (chip, controller, synthesizer, lamp, sensor...) or a thing the player cannot drag
-- (the game's own objects) is never eaten, whatever its name
isDevice = function(id)
    if mechanic and mechanic.has then
        local ok, r = pcall(mechanic.has, id)
        if ok and (r == true or r == 1) then return true end
    end
    local U = uicontrol or UIControl
    if U and U.hasUIControl then
        local ok, r = pcall(U.hasUIControl, id)
        if ok and (r == true or r == 1) then return true end
    end
    return false
end
-- on a busy tick each effect moves only half of its sprites (the other half next tick), so no single
-- tick asks the game for too much; returns the time since this one last moved, or nil to skip it now
-- a sort that always finishes, whatever the numbers (a broken distance in table.sort can make it run forever)
function SF.isort(list, f)
    local n = #list
    if n > 200 then n = 200 end
    for i = 2, n do
        local v = list[i]
        local k = v[f]
        if type(k) ~= "number" or k ~= k then k = 1e18; v[f] = k end
        local j = i - 1
        while j >= 1 do
            local kj = list[j][f]
            if type(kj) ~= "number" or kj ~= kj then kj = 1e18; list[j][f] = kj end
            if kj <= k then break end
            list[j + 1] = list[j]; j = j - 1
        end
        list[j + 1] = v
    end
end
function SF.due(o, i)
    if S.busy and (i + S.frame) % 2 == 1 then return nil end
    local d = S.t - (o.lt or (S.t - S.dt))
    o.lt = S.t
    if d > 0.2 then d = 0.2 elseif d < 0 then d = 0 end
    return d
end
-- a part that melted leaves the cached list (instead of making the whole list be worked out again)
function SF.dropPart(Rr, p)
    local ps = Rr and Rr.parts
    if not ps or not p then return end
    for k = #ps, 1, -1 do if ps[k] == p or ps[k]._id == p._id then table.remove(ps, k) end end
end
function SF.edible(e, rid)
    if isDevice(rid) or (e._id ~= rid and isDevice(e._id)) then return false end
    local dr = call(e, "isDraggable")
    if dr == false or dr == 0 then return false end
    local vis = call(e, "isVisible")
    if vis == false or vis == 0 then return false end
    return true
end
-- the real size of a thing, or nil when the game will not say (then it is left alone)
function SF.size(p)
    local ok, w, h = pcall(p.getBaseSize, p)
    if ok and type(w) == "number" and type(h) == "number" and w > 0 and h > 0 then
        local sx, sy = call(p, "getScale")
        sx = type(sx) == "number" and abs(sx) or 1; sy = type(sy) == "number" and abs(sy) or sx
        return w * sx, h * sy
    end
    local ok2, _, _, W, H = pcall(p.getBounds, p)
    if ok2 and type(W) == "number" and type(H) == "number" and W > 0 and H > 0 then return W, H end
    return nil
end
propOk = function(rid)
    if not CONFIG.DISSOLVE_PROPS then return false end
    local L = S.life
    local c = L.pcls[rid]
    if c ~= nil then return c end
    c = false
    local e = Entity(rid)
    if isValid(e) and not isOwnRoot(rid) and not claims()[rid] and not protected(rid) and SF.edible(e, rid) then
        local o = ord(e)
        if not (o and o >= 20000) and not containsAny(nameOf(e), CONFIG.NEVER_DISSOLVE) then
            local w, h = SF.size(e)
            c = (w ~= nil) and w <= CONFIG.DISSOLVE_MAX_SIZE and h <= CONFIG.DISSOLVE_MAX_SIZE
        end
    end
    L.pcls[rid] = c
    return c
end

---------------------------------------------------------------------
-- 8d. DISSOLVING: whatever a roach clings to rots away
---------------------------------------------------------------------
local function fizz(x, y, n)
    for k = 1, n or 1 do
        spawnDrop(x + (math.random() - 0.5) * 0.25, y + 0.05, (math.random() - 0.5) * 1.4, 1.0 + math.random() * 1.6, false)
    end
end
-- adds to how far a part has dissolved; returns true once it is gone
local function dissolve(p, amount, living)
    if not isValid(p) then return true end
    local id = p._id
    if protected(id) then S.dis[id] = nil; return true end      -- last check before anything is melted
    local D = S.dis[id]
    if not D then
        if isDevice(id) or not SF.edible(p, id) then S.dis[id] = nil; return true end
        local r, g, b = call(p, "getColor")
        local sx, sy = call(p, "getScale")
        D = { amt = 0, col = (type(r) == "number") and { r, g or r, b or r } or { 1, 1, 1 },
              sx = type(sx) == "number" and sx or nil, sy = type(sy) == "number" and sy or (type(sx) == "number" and sx or nil) }
        S.dis[id] = D
    end
    D.amt = D.amt + amount
    local k = min(1, D.amt)
    if not living then
        -- objects blacken and shrink as they melt (living limbs keep the infestation tint)
        local T, c = CONFIG.DISSOLVE_TINT, D.col
        SF.set(p, "setColor", c[1] + (T[1] - c[1]) * k, c[2] + (T[2] - c[2]) * k, c[3] + (T[3] - c[3]) * k, 1)
        if D.sx and CONFIG.DISSOLVE_SHRINK > 0 then
            local f = 1 - CONFIG.DISSOLVE_SHRINK * k
            SF.scale(p, D.sx * f, D.sy * f)
        end
    end
    local x, y = getPos(p)
    if x and math.random() < CONFIG.FIZZ then fizz(x, y, 1) end
    if D.amt >= 1 then
        -- one thing vanishes at a time, never a pile in the same instant
        if S.t < (S.delT or -1) then D.amt = 1; return false end
        S.delT = S.t + CONFIG.DELETE_GAP
        if x then fizz(x, y, 4) end
        pcall(p.delete, p)
        S.dis[id] = nil
        S.melted = S.melted + 1
        playSound(CONFIG.SND_MELT)
        if S.t >= S.meltSayT then S.meltSayT = S.t + 7; say("consume") end
        dbg("dissolved " .. tostring(id))
        return true
    end
    return false
end
local function pruneDissolve()
    for id, D in pairs(S.dis) do
        if not isValid(Entity(id)) then S.dis[id] = nil end
    end
end

---------------------------------------------------------------------
-- 8e. SPEECH: your bubbles above its head and a raspy syllable voice
---------------------------------------------------------------------
local function talkStart(name)
    local T = S.talk
    if T.cur and T.cur ~= name then sprHide(S.sayCar[T.cur]) end
    T.cur, T.t0, T.last = name, S.t, name
    T.endT = S.t + ((CONFIG.SAY[name] and CONFIG.SAY[name].dur) or 1.5)
    local snd = CONFIG.SND_SAY[name]
    if snd then playSound(snd) end
    log("[Roach] " .. string.upper(name))
end
-- now = true: cut in at once; otherwise wait in a short queue (never the same line twice in a row)
say = function(name, now)
    if not CONFIG.TALK_ON or not S.sayCar[name] then return end
    local T = S.talk
    if now then T.q = {}; talkStart(name); return end
    if T.cur or #T.q > 0 then
        if #T.q < 2 and T.q[#T.q] ~= name and T.cur ~= name then T.q[#T.q + 1] = name end
        return
    end
    if T.last == name and S.t - T.endT < 3 then return end
    talkStart(name)
end
local function talkStep()
    local T = S.talk
    if not T.cur then
        if #T.q > 0 and S.t - T.endT > 0.25 then talkStart(table.remove(T.q, 1)) end
        return
    end
    local c = S.sayCar[T.cur]
    if S.t > T.endT or not c then if c then sprHide(c) end; T.cur = nil; return end
    local t, K = S.t - T.t0, V.K / 2.2
    -- pops in with a small overshoot, shrinks away at the end
    local pop = 1
    if t < 0.16 then local q = t / 0.16; pop = 0.6 + 0.4 * (1 + 2.2 * (q - 1) ^ 3 + 1.2 * (q - 1) ^ 2) end
    local left = T.endT - S.t
    if left < 0.15 then pop = pop * max(0.2, left / 0.15) end
    local sh = ((CONFIG.SAY[T.cur] and CONFIG.SAY[T.cur].shake) or 0) + 0.03 * S.hurt
    local jx, jy = 0, 0
    if sh > 0.001 then local j = floor(S.t * 14); jx, jy = sh * sin(j * 3.7), sh * cos(j * 2.9) end
    local hx, hy = headPos()
    local px = CONFIG.SAY_PX[T.cur] or { 180, 70 }
    local scl = CONFIG.BUBBLE_PX / TEXEL * pop
    local bx = hx + S.face * 0.25 * K + jx
    local by = hy + S.bob + CONFIG.BUBBLE_UP * K + jy
    -- never mirrored, so the words always read the right way
    if c.sx ~= scl then c.sx, c.sy = scl, scl; SF.scale(c.e, scl, scl) end
    sprMove(c, bx, by + px[2] * CONFIG.BUBBLE_PX * pop * 0.5, 0)
    local r = 1 - 0.55 * S.hurt
    if c.al ~= r then c.al = r; SF.set(c.e, "setColor", 1, r, r, 1) end
    if c.vis ~= true then c.vis = true; pcall(c.e.setVisible, c.e, 1) end
    if S.skinBase and c.rk ~= 40 then c.rk = 40; pcall(c.e.setSortingLayer, c.e, S.skinBase[1], S.skinBase[2] + 40) end
end

---------------------------------------------------------------------
-- 8f. REACTIONS: being tapped, being looked at, being hurt
---------------------------------------------------------------------
local function provoke(rid, x)
    if x and S.t >= S.turnHold - 0.5 then S.face = (x > V.ax) and 1 or -1; S.turnHold = S.t + 1.0 end
    if rid then S.prio, S.prioT = rid, S.t + CONFIG.PROVOKE_TIME end
end
-- a short tap on its body (not a drag): it flinches, turns on you and sends a swarm
local function tapStep()
    if not CONFIG.TAP_ON or not input or not input.pointerDown then return end
    local okd, d = pcall(input.pointerDown)
    if not okd then return end
    local down = (d == true) or (type(d) == "number" and d ~= 0)
    local P = S.ptr
    local px, py
    if down then
        local okp, a, b = pcall(input.pointerPos)
        if okp then
            if type(a) == "table" then a, b = a.x or a[1], a.y or a[2] end
            if type(a) == "number" and type(b) == "number" then px, py = a, b end
        end
    end
    if down and not P.down then P.down, P.t0, P.x0, P.y0, P.x1, P.y1 = true, S.t, px, py, px, py
    elseif down and P.down then P.x1, P.y1 = px or P.x1, py or P.y1
    elseif not down and P.down then
        P.down = false
        local short = S.t - (P.t0 or 0) < 0.4
        local still = P.x0 and P.x1 and ((P.x1 - P.x0) ^ 2 + (P.y1 - P.y0) ^ 2) < 0.09
        local K = V.K / 2.2
        local cx, cy, rad = V.ax, V.ay + 1.9 * K, 1.5 * K
        if short and still and P.x0 and (P.x0 - cx) ^ 2 + (P.y0 - cy) ^ 2 < rad * rad then
            S.flinch, S.hurt = 1, max(S.hurt, 0.6)
            provoke(nil, P.x0)
            say("consume", true)
            S.cd.swarm = 0
            dbg("tapped")
        end
    end
end
-- which way a living thing faces, read from its legs: a foot sits in front of its lower leg
local ROLE = {}
local function legRole(p)
    local id = p._id
    local r = ROLE[id]
    if r == nil then
        -- at most 8 new parts are read per tick, so a crowd of new melons is spread over a few ticks
        if S.lrF ~= S.frame then S.lrF, S.lrN = S.frame, 0 end
        if S.lrN >= 8 then return nil end
        S.lrN = S.lrN + 1
        local n = string.lower(tostring(call(p, "getName") or ""))
        if string.find(n, "foot", 1, true) then r = "foot"
        elseif string.find(n, "lowerleg", 1, true) or string.find(n, "lower leg", 1, true) or string.find(n, "shin", 1, true) then r = "shin"
        else r = false end
        ROLE[id] = r
    end
    return r
end
local function facingOf(rid)
    local parts = rootParts(rid)
    local fx, nf, lx, nl = 0, 0, 0, 0
    for i = 1, #parts do
        local r = legRole(parts[i])
        if r then
            local x = getPos(parts[i])
            if x then if r == "foot" then fx, nf = fx + x, nf + 1 else lx, nl = lx + x, nl + 1 end end
        end
    end
    if nf == 0 or nl == 0 then return nil end
    local d = fx / nf - lx / nl
    if abs(d) < 0.015 then return nil end
    return d > 0 and 1 or -1
end
-- anything close that stands and looks at it becomes its next victim (two matching looks needed)
local function watchStep()
    if S.t < (S.watchNext or 0) then return end
    S.watchNext = S.t + 0.25
    local live = (S.track and S.track.list) or {}
    for i = 1, min(#live, 6) do
        local T = live[i]
        if T.d < CONFIG.WATCH_DIST then
            local f = facingOf(T.rid)
            local W = S.watch[T.rid] or { looking = false, n = 0 }
            local look = f ~= nil and f == ((V.ax > T.x) and 1 or -1)
            if look ~= W.looking then
                W.n = W.n + 1
                if W.n >= 2 then
                    W.looking, W.n = look, 0
                    if look and S.t >= S.watchCd then
                        S.watchCd = S.t + 5
                        provoke(T.rid, T.x)
                        say("consume")
                        dbg("being watched by " .. tostring(T.rid))
                    end
                end
            else W.n = 0 end
            S.watch[T.rid] = W
        end
    end
end
-- its own health falling makes the bubble flash red and it lashes out with a line
local function hurtStep()
    local sum = 0
    for id, h0 in pairs(S.melon.hp0) do
        local h = call(Entity(id), "getHealth")
        if type(h) == "number" then sum = sum + h end
    end
    if S.hpSum and sum < S.hpSum - 2 then
        S.hurt = 1
        if S.t >= (S.hurtSayT or 0) then S.hurtSayT = S.t + 4; say("consume", true) end
    end
    S.hpSum = sum
end

---------------------------------------------------------------------
-- 9. ABILITIES
---------------------------------------------------------------------
local function doSpray()
    if S.t < S.cd.spray then return false end
    local hx, hy = headPos()
    if not hx then return false end
    S.cd.spray = S.t + CONFIG.SPRAY_COOLDOWN
    for k = 1, CONFIG.SPRAY_DROPS do
        local a = math.rad((math.random() - 0.5) * 2 * CONFIG.SPRAY_SPREAD + 4)
        local sp = CONFIG.SPRAY_SPEED * (0.8 + math.random() * 0.4)
        local lag = (k / CONFIG.SPRAY_DROPS) * 0.25
        spawnDrop(hx + S.face * (0.35 + lag), hy - 0.15, S.face * cos(a) * sp, sin(a) * sp, true)
    end
    playSound(CONFIG.SND_SPIT)
    return true
end
local function doCloud()
    if S.t < S.cd.cloud then return false end
    local x, y = vpos(S.melon.core)
    if not x then return false end
    S.cd.cloud = S.t + CONFIG.CLOUD_COOLDOWN
    local cl = { x = x + S.face * 1.4, y = y + 0.2, t0 = S.t, puffs = {} }
    for k = 1, CONFIG.CLOUD_PUFFS do
        local c = take("puff")
        if not c then break end
        cl.puffs[#cl.puffs + 1] = { c = c, a = math.random() * 2 * pi, r = math.random() * CONFIG.CLOUD_RADIUS * 0.75,
                                   s = 0.9 + math.random() * 0.9, w = (math.random() - 0.5) * 0.8, ph = math.random() * 6 }
    end
    S.clouds[#S.clouds + 1] = cl
    playSound(CONFIG.SND_MIASMA)
    return true
end
-- ROACH SWARM: roaches pour out under the robe and run at living things
-- something new for a roach: a living thing first, else a corpse or an object nearby
local function pickVictim(nearX)
    local live = trackList()
    if #live > 0 then
        if not nearX then return live[math.random(1, min(3, #live))].rid end
        local best, bd = nil, 1e9
        for i = 1, #live do
            local d = abs(live[i].x - nearX)
            if d < bd then best, bd = live[i].rid, d end
        end
        return best
    end
    local rest = leftovers()
    if #rest > 0 then return rest[math.random(1, min(3, #rest))].rid end
    return nil
end
local function doSwarm()
    if S.t < S.cd.swarm then return false end
    local live = trackList()
    local rest = leftovers()
    if #live == 0 and #rest == 0 then return false end
    S.cd.swarm = S.t + CONFIG.SWARM_COOLDOWN
    local nT = min(#live, CONFIG.SWARM_TARGETS)
    local n = 0
    for k = 1, CONFIG.SWARM_COUNT do
        local c = take("roach")
        if not c then break end
        n = n + 1
        -- every tracked living thing gets its share; some go and melt the corpses and objects around
        local rid
        if nT > 0 and (#rest == 0 or math.random() >= CONFIG.PROP_SHARE) then
            rid = live[(k - 1) % nT + 1].rid
        elseif #rest > 0 then
            rid = rest[(k - 1) % min(#rest, 4) + 1].rid
        end
        local dir = (math.random() < 0.8) and S.face or -S.face
        S.roaches[#S.roaches + 1] = { c = c, x = V.ax + (math.random() - 0.5) * 1.4, y = V.ay + 0.05, dir = dir,
            st = "run", t0 = S.t, wait = S.t + k * 0.04, spd = CONFIG.ROACH_SPEED * (0.75 + math.random() * 0.5),
            rid = rid, ph = math.random() * 6, a = 0 }
    end
    if n > 0 then playSound(CONFIG.SND_SWARM); say("procreate") end
    return n > 0
end
local function healEmperor(amount)
    local m = S.melon
    for i = 1, #m.parts do
        local p = m.parts[i]
        local h0 = m.hp0[p._id]
        local h = call(p, "getHealth")
        if h0 and type(h) == "number" and h < h0 then SF.set(p, "setHealth", min(h0, h + amount)) end
    end
end
local function updateRoaches(dt)
    if #S.roaches == 0 then return end
    local L = CONFIG.ROACH_SIZE
    local keep = {}
    for i = 1, #S.roaches do
        local R = S.roaches[i]
        local done = S.t - R.t0 > CONFIG.ROACH_LIFE
        local dt = (not done) and SF.due(R, i)
        if dt and S.t >= R.wait then
            if R.st == "run" then
                local tx, _, ty = nil, nil, nil
                if R.rid and (S.life.roots[R.rid] or S.life.props[R.rid]) then tx, _, ty = rootCenter(R.rid) end
                if not tx then
                    R.rid = pickVictim(R.x)
                    if not R.rid then R.st = "back" end
                else
                    R.dir = (tx > R.x) and 1 or -1
                    R.x = R.x + R.dir * R.spd * dt
                    R.y = R.y + ((ty or V.ay) + 0.04 - R.y) * min(1, dt * 6)
                    R.a = 0
                    if abs(tx - R.x) < 0.35 then
                        local parts = rootParts(R.rid)
                        if #parts > 0 then
                            -- limbs first: the part holding the rest together goes last
                            R.p = parts[(#parts > 1) and math.random(2, #parts) or 1]
                            R.lpx = nil
                            local pw, ph = partSize(R.p)
                            R.area = sqrt(max(0.01, pw * ph))
                            R.ox, R.oy = (math.random() - 0.5) * 0.2, (math.random() - 0.5) * 0.2
                            R.oa = (math.random() - 0.5) * 120
                            R.st, R.endT, R.nextBite = "cling", S.t + CONFIG.ROACH_CLING * (0.7 + math.random() * 0.6), S.t + 0.2
                        else R.st = "back" end
                    end
                end
            elseif R.st == "cling" then
                -- where the part it holds is: read every other tick (half the roaches each tick)
                local px, py, pa
                if R.lpx and (i + S.frame) % 2 == 1 then
                    px, py, pa = R.lpx, R.lpy, R.lpa
                else
                    px, py = getPos(R.p)
                    if px then
                        pa = call(R.p, "getAngle"); pa = type(pa) == "number" and pa or 0
                        R.lpx, R.lpy, R.lpa = px, py, pa
                    end
                end
                local gone = not px
                if not gone and S.t >= (R.okT or -1) then R.okT = S.t + 0.5; gone = not isValid(R.p) end
                if gone then
                    R.lpx = nil
                    R.st = "run"            -- what it held is gone: find more of it, or something else
                elseif S.t > R.endT then
                    R.st = "back"
                else
                    local r = math.rad(pa)
                    R.x, R.y = px + R.ox * cos(r) - R.oy * sin(r), py + R.ox * sin(r) + R.oy * cos(r)
                    R.a = pa + R.oa + sin(S.t * 25 + R.ph) * 8
                    if S.t >= R.nextBite then
                        R.nextBite = S.t + CONFIG.ROACH_BITE
                        local living = S.life.roots[R.rid] ~= nil
                        if living then
                            poison(R.rid, 1)
                            local h = call(R.p, "getHealth")
                            if type(h) == "number" then SF.set(R.p, "setHealth", max(0, h - CONFIG.ROACH_DAMAGE)) end
                        end
                        local amt = living and CONFIG.DISSOLVE_LIVING or CONFIG.DISSOLVE_PROP / max(0.5, R.area or 1)
                        if dissolve(R.p, amt, living) then
                            local Rr = S.life.roots[R.rid] or S.life.props[R.rid]
                            if Rr then SF.dropPart(Rr, R.p); Rr.aliveT = nil end
                            R.st = "run"
                        end
                        if S.t >= S.nextChitter then S.nextChitter = S.t + 0.25; playSound(CONFIG.SND_BITE) end
                    end
                end
            else -- back home under the robe
                R.dir = (V.ax > R.x) and 1 or -1
                R.x = R.x + R.dir * R.spd * 1.2 * dt
                R.y = R.y + (V.ay + 0.04 - R.y) * min(1, dt * 5)
                R.a = R.a * (1 - min(1, dt * 8))
                if abs(V.ax - R.x) < 0.5 then
                    done = true
                    healEmperor(CONFIG.ROACH_HEAL)
                    if S.t >= S.nextChitter then S.nextChitter = S.t + 0.3; playSound(CONFIG.SND_HOME) end
                end
            end
        end
        if done then
            give(R.c)
        else
            if dt and S.t >= R.wait then
                -- scuttle: a tiny hop every few frames looks like running legs
                local hop = (R.st ~= "cling") and abs(sin(S.t * 40 + R.ph)) * 0.02 or 0
                local w = L * ((R.st == "cling") and 1 or R.dir)
                sprDraw(R.c, R.x, R.y + hop, R.a, w, L * 0.5, 1)
            end
            keep[#keep + 1] = R
        end
    end
    S.roaches = keep
end

---------------------------------------------------------------------
-- 9c. WALKING TRAIL: each footstep kicks up dust and drops roaches that scuttle off behind him
---------------------------------------------------------------------
local function rnd(r) return r[1] + math.random() * (r[2] - r[1]) end
-- moves a carrier in front of (rel > 0) or behind (rel < 0) the emperor's body; its saved order is kept
-- so it can be put back when the chip is removed
local function setOrd(c, rel)
    local base = S.skinBase
    if not base or c.rel == rel then return end
    if not c.homeOrd then
        local ln, o = call(c.e, "getSortingLayer")
        c.homeOrd = type(o) == "number" and o or nil
        c.homeLayer = (type(ln) == "string" and ln ~= "") and ln or "Default"
    end
    c.rel = rel
    pcall(c.e.setSortingLayer, c.e, base[1], base[2] + rel)
end
-- a free carrier of this kind, or the oldest one in use (so the trail never runs dry)
local function takeOrReuse(kind, list)
    local c = take(kind)
    if c then return c end
    local old = table.remove(list, 1)
    return old and old.c
end
-- a puff of smoke at his foot, thrown back behind him by the step
local function dustPuff(x, y, K)
    local c = takeOrReuse("dust", S.dust)
    if not c then return end
    local s0 = rnd(CONFIG.TRAIL_SMOKE_SIZE) * K
    S.dust[#S.dust + 1] = { c = c, x = x - S.face * 0.12 * K, y = y + s0 * (CONFIG.TEX_PX.dust[2] / CONFIG.TEX_PX.dust[1]) * 0.3, s0 = s0, t0 = S.t,
        life = rnd(CONFIG.TRAIL_SMOKE_LIFE), rot = (math.random() - 0.5) * 16, rw = (math.random() - 0.5) * 24,
        vx = -S.face * rnd(CONFIG.TRAIL_SMOKE_PUSH) * K + (math.random() - 0.5) * 0.25,
        flip = (math.random() < 0.5) and -1 or 1, ph = math.random() * 6, wob = 0.6 + math.random() * 0.8 }
    setOrd(c, -1)                       -- the smoke stays behind his legs
end
local function trailRoach(x, y)
    local c = takeOrReuse("trail", S.trail)
    if not c then return end
    S.trail[#S.trail + 1] = { c = c, x = x + (math.random() - 0.5) * 0.3, y = y + 0.04, t0 = S.t,
        life = rnd(CONFIG.TRAIL_ROACH_LIFE), dir = (math.random() < 0.7) and -S.face or S.face,
        spd = CONFIG.TRAIL_ROACH_SPEED * (0.6 + math.random() * 0.6), turnT = S.t + 0.2 + math.random() * 0.6,
        ph = math.random() * 6 }
end
trailStep = function(leg, x, y)
    if not CONFIG.TRAIL_ON then return end
    local K = V.K / 2.2
    for k = 1, CONFIG.TRAIL_PUFFS do dustPuff(x + (math.random() - 0.5) * 0.4 * K, y + 0.12 * K, K) end
    local ch = CONFIG.TRAIL_ROACH_CHANCE
    while ch > 0 do
        if math.random() < ch then trailRoach(x, V.ay) end
        ch = ch - 1
    end
end
-- the smoke at his feet moves every tick: rolls back along the ground, slows, sways and curls,
-- billows out from flat and wide to round, lifts and thins away
local function updateDust(dt)
    if #S.dust == 0 then return end
    local keep = {}
    local sw = CONFIG.TRAIL_SMOKE_SWIRL
    for i = 1, #S.dust do
        local P = S.dust[i]
        local q = (S.t - P.t0) / P.life
        if q >= 1 then give(P.c)
        else
            P.vx = P.vx * (1 - min(1, dt * 1.3))                        -- the push from the step dies away
            local sway = sin(S.t * 2.3 * P.wob + P.ph)
            P.x = P.x + (P.vx + sway * sw * P.wob) * dt
            P.y = P.y + (CONFIG.TRAIL_SMOKE_RISE * (0.25 + 1.5 * q) + cos(S.t * 1.8 + P.ph) * sw * 0.3) * dt
            P.rot = P.rot + (P.rw + sway * 18 * sw) * dt                  -- curls as it sways
            local grow = 1 + 1.4 * (1 - (1 - q) ^ 2)
            local w = P.s0 * grow * (1.25 - 0.3 * q)                      -- flat and wide on the ground, rounder as it lifts
            local h = P.s0 * (CONFIG.TEX_PX.dust[2] / CONFIG.TEX_PX.dust[1]) * grow * (0.7 + 0.35 * q)
            local al = CONFIG.TRAIL_SMOKE_ALPHA * min(1, q * 7) * (1 - q) ^ 1.2
            sprDraw(P.c, P.x, P.y, P.rot, w * P.flip, h, al)
            keep[#keep + 1] = P
        end
    end
    S.dust = keep
end
local function updateTrail(dt)
    if #S.trail > 0 then
        local keep = {}
        local L = CONFIG.TRAIL_ROACH_SIZE
        for i = 1, #S.trail do
            local R = S.trail[i]
            local age = S.t - R.t0
            if age >= R.life then give(R.c)
            else
                -- real roaches dart, freeze, and dart again, now and then the other way
                if S.t >= R.turnT then
                    R.turnT = S.t + 0.25 + math.random() * 0.7
                    if math.random() < 0.25 then R.dir = -R.dir end
                    R.spd = (math.random() < 0.15) and 0 or CONFIG.TRAIL_ROACH_SPEED * (0.5 + math.random() * 0.8)
                end
                R.x = R.x + R.dir * R.spd * dt
                local fade = min(1, (R.life - age) / 0.5)           -- the last half second it sinks into the ground
                local hop = (R.spd > 0) and abs(sin(S.t * 40 + R.ph)) * 0.02 or 0
                sprDraw(R.c, R.x, R.y + hop - (1 - fade) * 0.06, 0, L * R.dir, L * 0.5 * (0.3 + 0.7 * fade), fade)
                keep[#keep + 1] = R
            end
        end
        S.trail = keep
    end
end

---------------------------------------------------------------------
-- 9d. AURA: brown haze rising round him and roaches flying circles round him
--     (puffs and roaches on the far side are drawn behind him, the near side in front)
---------------------------------------------------------------------
local function newAuraPuff(P, fresh)
    P.life = rnd(CONFIG.AURA_LIFE)
    P.t0 = S.t - (fresh and math.random() * P.life or 0)   -- the first ones start at different heights
    P.th = math.random() * 2 * pi
    P.w = ((math.random() < 0.5) and -1 or 1) * (0.4 + math.random() * 0.5)
    P.r, P.s = rnd(CONFIG.AURA_WIDTH), rnd(CONFIG.AURA_PUFF_SIZE)
    P.rot, P.rw = math.random() * 360, (math.random() - 0.5) * 40
end
local function newFly(c)
    return { c = c, th = math.random() * 2 * pi, w = ((math.random() < 0.5) and -1 or 1) * rnd(CONFIG.FLY_SPEED),
             r = rnd(CONFIG.FLY_ORBIT), hy = 0.3 + math.random() * 0.7, ph = math.random() * 6,
             nextT = S.t + 1 + math.random() * 3, dir = 1, ang = 0 }
end
local function auraHide()
    if not S.auraShown then return end
    S.auraShown = false
    for i = 1, #S.auraP do sprHide(S.auraP[i].c) end
    for i = 1, #S.flies do sprHide(S.flies[i].c) end
end
local function auraStep(dt)
    if not (CONFIG.AURA_ON or CONFIG.FLY_ON) then return end
    -- claim the carriers as the scan finds them
    if CONFIG.AURA_ON then
        while #S.auraP < CONFIG.N_AURA do
            local c = take("aura"); if not c then break end
            local P = { c = c }; newAuraPuff(P, true); S.auraP[#S.auraP + 1] = P
        end
    end
    if CONFIG.FLY_ON then
        while #S.flies < CONFIG.N_FLY do
            local c = take("fly"); if not c then break end
            S.flies[#S.flies + 1] = newFly(c)
        end
    end
    -- his height, from the ground to his head
    local K = V.K / 2.2
    local _, hy = headPos()
    local H = (hy and hy - V.ay > 0.4) and (hy - V.ay) or 2.4 * K
    local cx, gy = V.ax, V.ay
    -- the haze lags a little behind him, so it trails when he walks
    local C = S.auraC
    if not C or abs(cx - C.x) > 6 then C = { x = cx, y = gy }; S.auraC = C end
    local k = min(1, dt * 4)
    C.x, C.y = C.x + (cx - C.x) * k, C.y + (gy - C.y) * k
    S.auraShown = true
    for i = 1, #S.auraP do
        local P = S.auraP[i]
        local dt = SF.due(P, i)
        if dt then
            local q = (S.t - P.t0) / P.life
            if q >= 1 then newAuraPuff(P, false); q = 0 end
            P.th = P.th + P.w * dt
            P.rot = P.rot + P.rw * dt
            local depth = sin(P.th)
            local x = C.x + cos(P.th) * P.r * H * (0.7 + 0.3 * q)       -- spreads out as it rises
            local y = C.y + H * (0.02 + 0.95 * q) + depth * 0.06 * H
            local sz = P.s * H * (0.7 + 0.6 * q)
            local near = 1 - (1 - CONFIG.AURA_FRONT) * clamp(depth * 3, 0, 1)
            setOrd(P.c, (depth > 0) and 33 or -1)
            sprDraw(P.c, x, y, P.rot, sz, sz, CONFIG.AURA_ALPHA * sin(pi * q) ^ 0.8 * near)
        end
    end
    for i = 1, #S.flies do
        local F = S.flies[i]
        local dt = SF.due(F, i)
        if dt then
        -- every few seconds it changes course: wider or tighter, higher or lower, sometimes back the other way
        if S.t >= F.nextT then
            F.nextT = S.t + 1.5 + math.random() * 3
            F.r, F.hy = rnd(CONFIG.FLY_ORBIT), 0.3 + math.random() * 0.7
            if math.random() < 0.3 then F.w = -F.w end
        end
        F.th = F.th + F.w * dt
        -- each roach circles its own centre, which chases him (so they stream after him when he walks)
        if not F.cx or abs(cx - F.cx) > 8 then F.cx, F.cy = cx, gy end
        local kf = min(1, dt * CONFIG.FLY_FOLLOW)
        F.cx, F.cy = F.cx + (cx - F.cx) * kf, F.cy + (gy - F.cy) * kf
        F.rr = (F.rr or F.r) + (F.r - (F.rr or F.r)) * min(1, dt * 1.5)
        F.hh = (F.hh or F.hy) + (F.hy - (F.hh or F.hy)) * min(1, dt * 1.5)
        local depth = sin(F.th)
        local x = F.cx + cos(F.th) * F.rr * H + sin(S.t * 2.7 + F.ph) * 0.05 * H
        local y = F.cy + H * F.hh + depth * 0.12 * H + sin(S.t * 3.3 + F.ph * 1.7) * 0.10
        -- nose along the way it flies
        if F.px then
            local vx, vy = x - F.px, y - F.py
            if abs(vx) + abs(vy) > 1e-4 then
                F.dir = (vx >= 0) and 1 or -1
                local A = (F.dir > 0) and math.deg(atan2(vy, vx)) or math.deg(atan2(-vy, -vx))
                F.ang = F.ang + (clamp(A, -40, 40) - F.ang) * min(1, dt * 10)
            end
        end
        F.px, F.py = x, y
        local flap = 0.65 + 0.35 * abs(sin(S.t * CONFIG.FLY_FLAP + F.ph))   -- wings beating
        local L = CONFIG.FLY_SIZE * (1 + 0.18 * depth)                       -- nearer ones look bigger
        setOrd(F.c, (depth > 0) and 35 or -2)
        sprDraw(F.c, x, y, F.ang, L * F.dir, L * (16 / 24) * flap, 1)
        end
    end
end

---------------------------------------------------------------------
-- 9e. TRANSFORMATION: smoke and roaches close in on the melon, a swirling cocoon of smoke rises,
--     his body builds up inside it from the feet to the head, then it bursts open and he stands revealed.
--     Turning back plays it the other way: the cocoon swallows him from the head down and leaves the melon.
---------------------------------------------------------------------
-- how high each texture sits on him (0 = feet, 1 = head): it builds up in this order
local TF_LEVEL = { FootF = 0, FootB = 0, LowerLegF = 0.12, LowerLegB = 0.12, LegF = 0.25, LegB = 0.25,
                   LowerBody = 0.38, MiddleBody = 0.5, UpperBody = 0.6, ArmF = 0.68, ArmB = 0.68,
                   HandF = 0.76, HandB = 0.76, Head = 0.9 }
local function tfPhase()
    local T = S.tf
    local t = S.t - T.t0
    local G, B = CONFIG.TF_GATHER, CONFIG.TF_BUILD
    if t < G then return "gather", t / G, t end
    if t < G + B then return "build", (t - G) / B, t end
    return "burst", min(1, (t - G - B) / CONFIG.TF_BURST), t
end
slotReveal = function(slot)
    if not S.tf then return (S.form == "emperor") and 1 or 0 end
    local ph, q = tfPhase()
    local up = S.tf.dir > 0
    if ph == "gather" then return up and 0 or 1 end
    if ph == "burst" then return up and 1 or 0 end
    local L = TF_LEVEL[SKIN[slot].part] or 0.5
    if up then return clamp((q - L * 0.75) / 0.25, 0, 1) end
    return 1 - clamp((q - (1 - L) * 0.75) / 0.25, 0, 1)     -- turning back: the head goes first
end
-- his height as the emperor, and the melon's own height
local function emperorHeight()
    local _, hy = headPos()
    return (hy and hy - V.ay > 0.4) and (hy - V.ay) or 2.4 * V.K / 2.2
end
local function melonHeight()
    local _, hy = getPos(S.melon.head)
    return (hy and hy - V.ay > 0.2) and (hy - V.ay) or 1.0
end
-- camera shake that puts the camera back where it was (only when the camera is not following something)
local function shakeStep()
    local K = S.shake
    if not K then return end
    local left = 1 - (S.t - K.t0) / 0.45
    if left <= 0 then
        SF.cam(K.x, K.y); S.shake = nil; return
    end
    local a = (K.amp or CONFIG.TF_SHAKE) * left
    SF.cam(K.x + (math.random() - 0.5) * 2 * a, K.y + (math.random() - 0.5) * 2 * a)
end
local function startShake(amp)
    if (amp or CONFIG.TF_SHAKE) <= 0 or S.shake or type(camera) ~= "table" or not camera.getPosition or not camera.setPosition then return end
    if camera.isFollowing then
        local ok, f = pcall(camera.isFollowing)
        if ok and f then return end
    end
    local ok, x, y = pcall(camera.getPosition)
    if ok and type(x) == "number" and type(y) == "number" then S.shake = { t0 = S.t, x = x, y = y, amp = amp } end
end
local function tfStart(dir)
    if S.tf or not S.melon then return false end
    local cx = V.ax
    local T = { dir = dir, t0 = S.t, puffs = {}, roaches = {}, hideMelon = (dir < 0), burst = false }
    S.stab = nil
    for k = 1, CONFIG.TF_PUFFS do
        local c = take("puff"); if not c then break end
        T.puffs[#T.puffs + 1] = { c = c, th = math.random() * 2 * pi, hf = (k - 0.5) / CONFIG.TF_PUFFS,
            w = ((math.random() < 0.5) and -1 or 1) * (1.6 + math.random() * 1.6), r0 = 2.5 + math.random() * 2.0,
            rc = 0.7 + math.random() * 0.45, s = 0.75 + math.random() * 0.5, ph = math.random() * 6, rot = math.random() * 360,
            sp = 3 + math.random() * 3 }
    end
    for k = 1, CONFIG.TF_ROACHES do
        local c = take("roach"); if not c then break end
        local side = (k % 2 == 0) and 1 or -1
        T.roaches[#T.roaches + 1] = { c = c, x0 = cx + side * (3 + math.random() * 4), arr = 0.55 + math.random() * 0.45,
            th = math.random() * 2 * pi, w = ((math.random() < 0.5) and -1 or 1) * (2.5 + math.random() * 2),
            top = 0.35 + math.random() * 0.65, ph = math.random() * 6,
            vx = 0, vy = 0, fx = 0, fy = 0 }
    end
    S.tf = T
    if dir > 0 then
        local core = S.melon.core
        if CONFIG.KEEP_UPRIGHT then pcall(core.freezeRotation, core, 1); SF.set(core, "setAngle", 0) end
    else
        auraHide()
    end
    playSound(CONFIG.SND_TF_GATHER)
    log("[Roach] " .. ((dir > 0) and "the melon transforms into the Roach Emperor" or "the Roach Emperor turns back into a melon"))
    return true
end
local function tfFinish()
    local T = S.tf
    for i = 1, #T.puffs do give(T.puffs[i].c) end
    for i = 1, #T.roaches do give(T.roaches[i].c) end
    S.form = (T.dir > 0) and "emperor" or "melon"
    S.tf = nil
    if S.form == "melon" then
        -- a plain melon again: it can fall over and tumble like any melon
        pcall(S.melon.core.freezeRotation, S.melon.core, 0)
    end
end
local function tfStep(dt)
    local T = S.tf
    if not T then return end
    local ph, q, t = tfPhase()
    local up = T.dir > 0
    local cx, gy = V.ax, V.ay
    local HE, HM = emperorHeight(), melonHeight()
    -- the cocoon's height: from the melon's size to his (or back down)
    local bq = (ph == "gather") and 0 or ((ph == "build") and q or 1)
    local colH = up and (HM * 1.3 + (HE * 1.05 - HM * 1.3) * easeIO(bq)) or (HE * 1.05 + (HM * 1.3 - HE * 1.05) * easeIO(bq))
    local W = HE * CONFIG.TF_WIDTH
    -- he holds still while it happens
    local core = S.melon.core
    local vx, vy = getVel(core)
    if vx then SF.vel(core, 0, vy) end
    -- the melon disappears once the cocoon is thick, and comes back the same way
    if ph == "build" then T.hideMelon = up and (q > 0.3) or (q < 0.7) end
    if ph == "burst" and not T.burst then
        T.burst = true
        T.hideMelon = up
        if up then
            playSound(CONFIG.SND_TF_BURST); startShake()
            if CONFIG.TF_SAY ~= "" then say(CONFIG.TF_SAY, true) end
            S.form = "emperor"
            -- the flying roaches burst out from his middle and spread into their circles
            for i = 1, #S.flies do
                local F = S.flies[i]; F.rr, F.hh, F.cx, F.cy = 0.02, 0.5, cx, gy
            end
            -- a ring of smoke rolls out along the ground both ways
            for k = 1, 6 do
                local P0 = #S.dust
                dustPuff(cx, gy, V.K / 2.2)
                local P = S.dust[#S.dust]
                if P and #S.dust > P0 then P.vx = ((k % 2 == 0) and 1 or -1) * (2.5 + math.random() * 1.5) end
            end
        else
            playSound(CONFIG.SND_TF_FADE)
        end
        -- where each puff and roach bursts away to
        for i = 1, #T.puffs do
            local P = T.puffs[i]
            P.bx, P.by = cx + cos(P.th) * P.rc * W, gy + P.hf * colH
        end
        for i = 1, #T.roaches do
            local R = T.roaches[i]
            local a = R.th
            R.fx, R.fy = R.x or cx, R.y or gy
            if up then R.vx, R.vy = cos(a) * (3 + math.random() * 3), 2 + math.random() * 3
            else R.vx, R.vy = ((cos(a) >= 0) and 1 or -1) * (1.5 + math.random() * 1.5), 0 end
        end
    end
    -- the smoke
    for i = 1, #T.puffs do
        local P = T.puffs[i]
        local dt = SF.due(P, i)
        if dt then
        local x, y, sz, al, rot
        if ph == "gather" then
            local e = easeIO(q)
            P.th = P.th + P.w * dt * (0.4 + q)
            local r = P.r0 + (P.rc * W - P.r0) * e
            x, y = cx + cos(P.th) * r, gy + P.hf * colH * (0.3 + 0.7 * e)
            sz, al = P.s * (0.6 + 0.5 * e), 0.9 * min(1, q * 1.6)
        elseif ph == "build" then
            P.th = P.th + P.w * dt * 1.5
            local r = P.rc * W * (1 + 0.12 * sin(S.t * 3 + P.ph))
            x, y = cx + cos(P.th) * r, gy + P.hf * colH + sin(S.t * 2.4 + P.ph) * 0.08
            sz, al = P.s * (1.1 + 0.15 * sin(S.t * 4 + P.ph)), 0.9
        else
            local e = 1 - (1 - q) ^ 2
            local dist = up and P.sp * e or P.sp * 0.3 * e
            x, y = P.bx + cos(P.th) * dist, P.by + (up and 0.6 or 0.4) * e
            sz, al = P.s * (1.1 + (up and 1.2 or 0.6) * e), 0.9 * (1 - q) ^ 1.3
        end
        P.rot = P.rot + 40 * dt
        local front = sin(P.th) > 0
        setOrd(P.c, front and 33 or -1)
        sprDraw(P.c, x, y, P.rot, sz, sz, al)
        end
    end
    -- the roaches
    local L = CONFIG.ROACH_SIZE
    for i = 1, #T.roaches do
        local R = T.roaches[i]
        local dt = SF.due(R, i)
        if dt then
        local x, y, a, w, al = cx, gy, 0, L, 1
        if ph == "gather" then
            -- they pour in along the ground from both sides
            local e = clamp(q / R.arr, 0, 1)
            local tx = cx + cos(R.th) * W * 0.6
            x, y = R.x0 + (tx - R.x0) * e, gy + 0.04 + abs(sin(S.t * 40 + R.ph)) * 0.02
            w = (tx > R.x0) and L or -L
            if not up then al = min(1, q * 3) end
        elseif ph == "build" then
            -- and swarm up and round the cocoon
            R.th = R.th + R.w * dt
            local hq = up and clamp(q * 1.4, 0, 1) or clamp(1 - q * 1.2, 0, 1)
            x, y = cx + cos(R.th) * W * 0.6, gy + 0.04 + colH * R.top * hq
            a = (R.w * -sin(R.th) >= 0) and 70 or 110         -- nose up as they climb
            w = L
        else
            if up then
                -- flung out when it bursts, tumbling, then gone
                R.vy = R.vy - 9 * dt
                R.fx, R.fy = R.fx + R.vx * dt, max(gy + 0.04, R.fy + R.vy * dt)
                x, y, a = R.fx, R.fy, (S.t * 600 + R.ph * 60) % 360
            else
                -- they run off along the ground and sink away
                R.fx, R.fy = R.fx + R.vx * dt, gy + 0.04
                x, y = R.fx, R.fy
                w = (R.vx >= 0) and L or -L
            end
            al = (1 - q) ^ 1.2
        end
        R.x, R.y = x, y
        local front = sin(R.th) > 0 or ph ~= "build"
        setOrd(R.c, front and 34 or -2)
        sprDraw(R.c, x, y, a, w, L * 0.5, al)
        end
    end
    if t >= CONFIG.TF_GATHER + CONFIG.TF_BUILD + CONFIG.TF_BURST then tfFinish() end
end
-- a fresh body transforms once its textures have been found (or after a few seconds with what there is)
local function tfAutoStart()
    if not S.tfPending or S.tf or not S.melon then return end
    local n = 0
    for _ in pairs(S.skin) do n = n + 1 end
    -- waits until every sprite is found (the cocoon borrows smoke and roaches), or 6 s at most
    if (n >= #SKIN and S.scan.done) or (n > 0 and S.t - S.bindT > 6) then
        S.tfPending = false
        if not tfStart(1) then S.form = "emperor" end
    elseif S.t - S.bindT > 12 then
        S.tfPending = false; S.form = "emperor"       -- no textures at all: nothing to transform into
    end
end

---------------------------------------------------------------------
-- 9b. ARM STAB: the brown arm stretches out to a living thing, impales it, lifts it and throws it off
---------------------------------------------------------------------
-- the stab arm's own length, pin to claw tip, at the current size
local function armLen(u)
    local d = SKIN[STAB_SLOT]
    local dx, dy = (CONFIG.STAB_TIP[1] - d.pin[1]) * u, (CONFIG.STAB_TIP[2] - d.pin[2]) * u
    return sqrt(dx * dx + dy * dy)
end
local function stabElbow()
    local d = STAB_SLOT and SKIN[STAB_SLOT]
    if not d then return nil end
    return rigAnchor(d)
end
local function startStab(rid)
    if not STAB_SLOT then S.stabWhy = "no arm texture to stab with"; return false end
    if S.stab then S.stabWhy = "already stabbing"; return false end
    if S.t < S.cd.stab then S.stabWhy = "cooling down"; return false end
    if not rid then S.stabWhy = "no living thing found"; return false end
    local ex, ey = stabElbow()
    local cx, cy = V.ax, V.ay + 1.2 * V.K * 0.5
    -- the part of the victim closest to the arm
    local parts = rootParts(rid)
    local best, bd = nil, CONFIG.STAB_REACH
    for i = 1, #parts do
        local x, y = getPos(parts[i])
        if x then
            local d = ex and sqrt((x - ex) ^ 2 + (y - ey) ^ 2) or 1e9
            local d2 = sqrt((x - cx) ^ 2 + (y - cy) ^ 2)        -- from the middle of his body (backup)
            if d2 < d then d = d2 end
            if d == d and d < bd then best, bd = parts[i], d end
        end
    end
    if not best then S.stabWhy = "nearest living thing is out of reach"; return false end
    S.cd.stab = S.t + CONFIG.STAB_COOLDOWN + CONFIG.STAB_WINDUP + CONFIG.STAB_OUT + CONFIG.STAB_HOLD + CONFIG.STAB_BACK
    local bx, by = getPos(best)
    if S.t >= S.turnHold then S.face = (bx > V.ax) and 1 or -1 end
    S.stab = { rid = rid, p = best, ph = "windup", t0 = S.t, ax = bx, ay = by, blend = 0 }
    say("consume")
    return true
end
local function stabHit(st)
    local p = st.p
    poison(st.rid, 1.5)
    local h = call(p, "getHealth")
    if type(h) == "number" then SF.set(p, "setHealth", max(0, h - CONFIG.STAB_DAMAGE)) end
    local x, y = getPos(p)
    if x then
        for k = 1, 6 do spawnDrop(x, y, (math.random() - 0.5) * 3 + S.face * 1.5, 1 + math.random() * 2.5, false) end
    end
    if dissolve(p, CONFIG.STAB_DISSOLVE, true) then
        local Rr = S.life.roots[st.rid]
        if Rr then SF.dropPart(Rr, p); Rr.aliveT = nil end
    end
    playSound(CONFIG.SND_STAB_HIT)
    dbg("stab hit " .. tostring(st.rid))
end
-- moves the stab along: wind-up, shoot out, hold the victim up, throw it, pull back in
local function updateStab()
    local st = S.stab
    if not st then return end
    local L0 = armLen(skinU())
    local ex, ey = stabElbow()
    if not ex then ex, ey = V.ax, V.ay + 1.2 * V.K * 0.5 end      -- arm position unknown: strike from his middle
    local px, py = nil, nil
    if isValid(st.p) then px, py = getPos(st.p) end
    if not px and (st.ph == "windup" or st.ph == "out") then
        st.ph, st.t0, st.from = "back", S.t, st.len or L0       -- victim gone: pull back
    end
    local el = S.t - st.t0
    if st.ph == "windup" then
        st.ax, st.ay = px, py
        local k = min(1, el / CONFIG.STAB_WINDUP)
        st.len, st.blend = L0 * (1 - 0.25 * sin(k * pi * 0.5)), k
        if k >= 1 then st.ph, st.t0 = "out", S.t; playSound(CONFIG.SND_STAB_OUT) end
    elseif st.ph == "out" then
        st.ax, st.ay = px, py
        local k = min(1, el / CONFIG.STAB_OUT)
        k = 1 - (1 - k) ^ 2
        local D = sqrt((px - ex) ^ 2 + (py - ey) ^ 2)
        local reach = min(D, CONFIG.STAB_REACH)
        local start = L0 * 0.75
        st.len, st.blend = start + (reach - start) * k, 1
        if k >= 1 then
            st.t0 = S.t
            if D <= CONFIG.STAB_REACH + 0.3 then
                st.ph, st.hx, st.hy = "hold", px, py
                stabHit(st)
            else
                st.ph, st.from = "back", st.len                -- it got away
            end
        end
    elseif st.ph == "hold" then
        local k = min(1, el / CONFIG.STAB_HOLD)
        local tx, ty = st.hx, st.hy + CONFIG.STAB_LIFT * sin(k * pi * 0.5)
        if px then SF.vel(st.p, (tx - px) * 14, (ty - py) * 14) end
        st.ax, st.ay = tx, ty
        st.len = min(CONFIG.STAB_REACH + 0.3, sqrt((tx - ex) ^ 2 + (ty - ey) ^ 2))
        if k >= 1 then
            if px then SF.vel(st.p, S.face * CONFIG.STAB_FLING, CONFIG.STAB_FLING * 0.45) end
            st.ph, st.t0, st.from = "back", S.t, st.len
        end
    else -- back
        local k = min(1, el / CONFIG.STAB_BACK)
        local e = 1 - (1 - k) ^ 2
        st.len, st.blend = st.from + (L0 - st.from) * e, 1 - e
        if k >= 1 then S.stab = nil end
    end
end
-- draws the stab arm from the elbow to its target, stretched along its own length
drawStab = function(c, d, X, Y, A, SCL, u)
    local st = S.stab
    local f = V.f
    local dxp, dyp = CONFIG.STAB_TIP[1] - d.pin[1], CONFIG.STAB_TIP[2] - d.pin[2]
    -- direction the arm hangs normally, and the direction to the target
    local r0 = math.rad(A)
    local nx, ny = dxp * f, -dyp
    local nxr, nyr = nx * cos(r0) - ny * sin(r0), nx * sin(r0) + ny * cos(r0)
    local nl = sqrt(nxr * nxr + nyr * nyr)
    nxr, nyr = nxr / nl, nyr / nl
    local tx, ty = (st.ax or X) - X, (st.ay or Y) - Y
    local tl = sqrt(tx * tx + ty * ty)
    if tl < 0.01 then tx, ty, tl = nxr, nyr, 1 end
    tx, ty = tx / tl, ty / tl
    local b = st.blend or 1
    local dx, dy = nxr + (tx - nxr) * b, nyr + (ty - nyr) * b
    -- stretch: the claw tip ends exactly st.len away from the elbow
    local len = st.len or armLen(u)
    local wx = dxp * u
    local k = sqrt(max(0, len * len - wx * wx)) / max(0.001, dyp * u)
    k = clamp(k, 0.3, 12)
    local lx, ly = dxp * u * f, -dyp * u * k
    local Ad = math.deg(atan2(dy, dx) - atan2(ly, lx))
    local ox, oy = (d.pin[1] - d.w * 0.5) * u * f, (d.h * 0.5 - d.pin[2]) * u * k
    local r = math.rad(Ad)
    local cx, cy = X - (ox * cos(r) - oy * sin(r)), Y - (ox * sin(r) + oy * cos(r))
    local sx, sy = SCL * f, SCL * k
    if c.sx ~= sx or c.sy ~= sy then c.sx, c.sy = sx, sy; SF.scale(c.e, sx, sy) end
    sprMove(c, cx, cy, Ad)
end

---------------------------------------------------------------------
-- 10. AUTO AND BUTTONS
---------------------------------------------------------------------
-- walk: every part of the hidden melon gets the same sideways speed, so the legs cannot drag him to a stop
function SF.drive(want, k)
    local m = S.melon
    if not m then return end
    for i = 1, min(#m.parts, 24) do
        local p = m.parts[i]
        local vx, vy = getVel(p)
        if type(vx) == "number" then SF.vel(p, vx + (want - vx) * k, vy) end
    end
end
local function autoStep()
    if not S.auto then return end
    local rid, d, tx = nearestTarget()
    S.target = rid
    -- swarms go out whenever anything is left to eat, near or far
    if on(8) then doSwarm() end
    local core = S.melon.core
    local manual = S.t - (S.joyT or -99) < CONFIG.JOY_HOLD     -- you are walking him with the stick
    if not rid then
        -- nothing alive: patrol slowly back and forth, now and then standing still
        if CONFIG.WANDER then
            local W = S.wander
            if S.t >= W.t then
                W.t = S.t + 2.5 + math.random() * 3.5
                if math.random() < 0.3 then W.v = 0
                else
                    W.v = ((math.random() < 0.5) and -1 or 1) * CONFIG.WALK_SPEED * 0.6
                    if S.t >= S.turnHold and not manual then S.face = W.v > 0 and 1 or -1 end
                    if math.random() < 0.4 then say("march") end
                end
            end
            local vx, vy = getVel(core)
            if not manual then SF.drive(W.v, perTick(0.3)) end
        end
        S.marchTarget = nil
        return
    end
    if rid ~= S.marchTarget and d > CONFIG.KEEP_DIST + 1 then S.marchTarget = rid; say("march") end
    local dir = (tx > V.ax) and 1 or -1
    if S.t >= S.turnHold and not S.stab and not manual then S.face = dir end
    local vx, vy = getVel(core)
    if d > CONFIG.KEEP_DIST and not S.stab and not manual then
        SF.drive(dir * CONFIG.WALK_SPEED, perTick(0.3))
    end
    if not on(8) then return end
    if d < CONFIG.AUTO_STAB_DIST then startStab(rid) end
    if d < CONFIG.AUTO_SPIT_DIST and not S.stab then doSpray() end
    if d < CONFIG.AUTO_MIASMA_DIST then doCloud() end
end
-- a button reads as down if its wire says so, or (backup) if the panel itself says so
local PAD = { els = nil, t = -99, dead = false }
local function padDown(gate)
    if PAD.dead or not CONFIG.PAD_INPUT then return false end
    local U = uicontrol or UIControl
    local id = devId(CONFIG.PAD_INPUT)
    if not id or type(U) ~= "table" or type(U.getValue) ~= "function" then return false end
    if not PAD.els or (not next(PAD.els) and S.t - PAD.t > 3) then
        PAD.t, PAD.els, PAD.order = S.t, {}, {}
        local ok, list = pcall(U.getElements, id)
        if ok and type(list) == "table" then
            for _, v in ipairs(list) do
                if type(v) == "string" then
                    local nm, typ, eid = string.match(v, "^([^|]*)|([^|]*)|([^|]*)")
                    if nm then
                        local key = (eid and eid ~= "") and eid or nm
                        PAD.els[string.upper(nm)] = key
                        local t = string.lower((typ or "") .. " " .. nm)
                        if string.find(t, "joy", 1, true) then PAD.joy = PAD.joy or key
                        elseif string.find(t, "button", 1, true) then PAD.order[#PAD.order + 1] = key end
                    end
                end
            end
        end
    end
    local el = PAD.els[string.upper((CONFIG.BUTTON_NAMES or {})[gate] or gate)]
    if not el and PAD.order then
        -- the names did not match: take the button in the same place on the panel
        for i, g in ipairs(CONFIG.BUTTON_ORDER or {}) do if g == gate then el = PAD.order[i]; break end end
    end
    if not el then return false end
    local ok, v = pcall(U.getValue, id, el, "Button is down")
    if not ok then PAD.dead = true; return false end
    return (type(v) == "number" and v > 0.5) or v == true
end
local function btn(gate)
    local t = type(inputs) == "table" and inputs.num
    local v = type(t) == "table" and t[gate]
    local down = (type(v) == "number" and v > 0.5) or padDown(gate)
    local was = S.buttons[gate] == true
    S.buttons[gate] = down
    return down and not was
end
---------------------------------------------------------------------
-- 10b. JOYSTICK AND JUMP
---------------------------------------------------------------------
-- a joystick value can come back as two numbers, a table or a vector object: turn it into x, y
local function vec2(a, b)
    if type(a) == "number" and type(b) == "number" then return a, b end
    if type(a) == "table" then
        local x, y = a.x or a[1], a.y or a[2]
        if type(x) == "number" and type(y) == "number" then return x, y end
    end
    if type(a) == "userdata" then
        local ok, x, y = pcall(function() return a.x, a.y end)
        if ok and type(x) == "number" and type(y) == "number" then return x, y end
    end
    if type(a) == "string" then
        local x, y = string.match(a, "([%-%d%.eE]+)%s*,%s*([%-%d%.eE]+)")
        if x then return tonumber(x), tonumber(y) end
    end
    return nil
end
local JOY = { el = nil, t = -99, dead = false, how = nil }
local function joyHow(how)
    if JOY.how ~= how then
        JOY.how = how
        log("[Roach] joystick read from " .. (how == "panel" and "the panel" or "its angle wire"))
    end
end
-- the stick's direction: x (left -1 .. right 1), y (down -1 .. up 1)
local function joyRead()
    local px, py
    local U = uicontrol or UIControl
    local id = devId(CONFIG.PAD_INPUT)
    if id and not JOY.dead and type(U) == "table" and type(U.getValue) == "function" then
        if not JOY.el and S.t - JOY.t > 3 then
            JOY.t = S.t
            local ok, list = pcall(U.getElements, id)
            if ok and type(list) == "table" then
                local first
                for _, v in ipairs(list) do
                    if type(v) == "string" then
                        local nm, typ, eid = string.match(v, "^([^|]*)|([^|]*)|([^|]*)")
                        local key = nm and ((eid and eid ~= "") and eid or nm)
                        if nm and string.upper(nm) == string.upper(CONFIG.JOY_NAME) then JOY.el = key end
                        if nm and not first and string.find(string.lower((typ or "") .. " " .. nm), "joy", 1, true) then first = key end
                    end
                end
                JOY.el = JOY.el or first     -- the names did not match: the first joystick on the panel
            end
        end
        if JOY.el then
            local ok, a, b = pcall(U.getValue, id, JOY.el, "Joystick Direction")
            if ok then px, py = vec2(a, b) else JOY.dead = true end
            -- the stick can report NaN (not a number), for example while it is hidden: count that as let go
            if px ~= nil and not (SF.fin(px) and SF.fin(py)) then px, py = 0, 0 end
            if px then px, py = clamp(px, -1, 1), clamp(py, -1, 1) end
        end
    end
    -- backup: the wires from the stick ("is held" + angle)
    local t = type(inputs) == "table" and inputs.num
    local act = type(t) == "table" and t[CONFIG.JOY_ACTIVE_INPUT]
    local ang = type(t) == "table" and t[CONFIG.JOY_ANGLE_INPUT]
    local held = type(act) == "number" and act > 0.5
    if px and (px * px + py * py > CONFIG.JOY_DEAD * CONFIG.JOY_DEAD or not held) then
        joyHow("panel"); return px, py
    end
    if held and SF.fin(ang) then
        joyHow("wires")
        local r = math.rad(ang + CONFIG.JOY_ANGLE_OFFSET)
        return cos(r), sin(r)
    end
    return 0, 0
end
-- dust from both feet (take-off and landing)
local function feetDust()
    local K = V.K / 2.2
    for k = 1, CONFIG.JUMP_DUST do
        dustPuff(V.ax + (math.random() - 0.5) * 0.6 * K, V.ay + 0.05, K)
    end
end
doJump = function()
    if S.form ~= "emperor" or S.tf or not S.melon then return false end
    if S.air or S.t < (S.jumpReady or 0) then return false end
    local core = S.melon.core
    local vx, vy = getVel(core)
    if type(vy) == "number" and abs(vy) > 1.5 then S.status = "can't jump while falling"; return false end
    -- every part of the hidden melon goes up together, so the ragdoll leaves the ground in one piece
    for k = 1, min(#S.melon.parts, 24) do
        local p = S.melon.parts[k]
        local pvx = getVel(p)
        SF.vel(p, (type(pvx) == "number" and pvx) or vx or 0, CONFIG.JUMP_SPEED)
    end
    S.air = { t0 = S.t, still = 0, tuck = 0, fell = false }
    S.jumpReady = S.t + CONFIG.JUMP_COOLDOWN
    playSound(CONFIG.SND_JUMP)
    feetDust()
    return true
end
-- in the air: tuck the feet, and notice the landing (it must have come down, then stopped)
local function airStep()
    local A = S.air
    if not A then return end
    A.tuck = min(1, A.tuck + S.dt * 6)
    local _, vy = getVel(S.melon.core)
    vy = type(vy) == "number" and vy or 0
    -- it has landed once it came down and then stopped (the top of the jump is NOT a landing),
    -- or if it has been still for half a second (it landed on something without falling)
    if vy < -0.5 then A.fell = true end
    if A.fell and abs(vy) < 0.6 then A.still = A.still + 1 else A.still = 0 end
    if abs(vy) < 0.3 then A.calm = (A.calm or 0) + S.dt else A.calm = 0 end
    if (S.t - A.t0 > 0.15 and A.still >= 2) or A.calm > 0.5 or S.t - A.t0 > CONFIG.JUMP_MAX_AIR then
        S.air = nil
        S.landT = S.t
        playSound(CONFIG.SND_LAND)
        feetDust()
        if CONFIG.JUMP_SHAKE > 0 then startShake(CONFIG.JUMP_SHAKE) end
    end
end
-- the stick walks him; letting go stops him; a flick up jumps
local function controlStep()
    local x, y = joyRead()
    local J = S.joyS
    if not J then J = { up = false, held = false, stopT = -1 }; S.joyS = J end
    local up = CONFIG.JOY_UP_JUMPS and y > CONFIG.JOY_UP and abs(y) > abs(x) * 0.8
    if up and not J.up then doJump() end
    J.up = up
    local core = S.melon.core
    if abs(x) < CONFIG.JOY_DEAD then
        if J.held then J.held = false; J.stopT = S.t + 0.25 end
        if S.t < J.stopT and not S.air then
            local vx, vy = getVel(core)
            if type(vx) == "number" then SF.drive(0, 0.4) end
        end
        return
    end
    J.held = true
    S.joyT = S.t
    local vx, vy = getVel(core)
    if type(vx) ~= "number" then return end
    local want = clamp(x, -1, 1) * CONFIG.JOY_SPEED
    local acc = S.air and CONFIG.JOY_ACCEL * 0.4 or CONFIG.JOY_ACCEL
    SF.drive(want, perTick(acc))
    if not S.stab then S.face = (x > 0) and 1 or -1; S.turnHold = max(S.turnHold or 0, S.t + 0.3) end
end
local function readButtons()
    local B = CONFIG.BUTTONS
    local sw, sp, mi, au, tu = btn(B.swarm), btn(B.spit), btn(B.miasma), btn(B.auto), btn(B.turn)
    local sb = btn(B.stab)
    local tf = btn(B.transform)
    local ju = btn(B.jump)
    if au then S.auto = not S.auto; playSound(CONFIG.SND_AUTO); log("[Roach] auto " .. (S.auto and "ON" or "OFF")) end
    if not S.melon then return end
    if tf then
        S.tfPending = false
        if S.tf then S.status = "already transforming"
        else tfStart((S.form == "emperor") and -1 or 1) end
    end
    if S.form ~= "emperor" or S.tf then return end      -- a plain melon (or one transforming) has no powers
    if tu then S.face = -S.face; S.turnHold = S.t + 2.0 end
    if ju and not doJump() and not S.air then S.status = "jump not ready" end
    if sw and not doSwarm() then S.status = "swarm cooling down" end
    if sp and not doSpray() then S.status = "spit cooling down" end
    if mi and not doCloud() then S.status = "miasma cooling down" end
    if sb then
        local rid = nearestTarget()
        if not startStab(rid) then S.status = "no stab: " .. tostring(S.stabWhy); log("[Roach] STAB did not happen: " .. tostring(S.stabWhy)) end
    end
end

---------------------------------------------------------------------
-- 11. MAIN LOOP
---------------------------------------------------------------------
local HB = {}
-- the top of the hidden melon (highest part + half its height), so the block never sits inside it
S.partHalf = {}
local function melonTop()
    local m = S.melon
    if not m then return nil end
    local top
    for k = 1, min(#m.parts, 24) do
        local p = m.parts[k]
        local x, y = getPos(p)            -- the real position (vpos is the scaled drawing frame)
        if y and y == y and abs(y) < 1e5 then
            local h = S.partHalf[p._id]
            if not h then
                local bw, bh = call(p, "getBaseSize")
                local sx, sy = call(p, "getScale")
                h = (type(bh) == "number" and bh > 0) and bh * 0.5 * abs(tonumber(sy) or 1) or 0.3
                if h > 1.5 then h = 0.3 end      -- a size in pixels, not metres: use a safe guess
                S.partHalf[p._id] = h
            end
            if not top or y + h > top then top = y + h end
        end
    end
    return top
end
-- something shoved the body far too fast: brake it and keep the block off for a moment
local function safetyStep()
    local m = S.melon
    if not (m and m.core) then return end
    local vx, vy = getVel(m.core)
    if not vx then return end
    local sp = math.sqrt(vx * vx + vy * vy)
    if sp ~= sp or sp > CONFIG.SAFE_SPEED then
        S.hbOffT = S.t + 1.5
        for k = 1, min(#m.parts, 24) do SF.vel(m.parts[k], 0, 0) end
        if not S.warnFast then S.warnFast = true; log("[Roach] his body was flung too fast: braked it, upper-body block paused") end
    end
end
local function hitboxStep(on)
    if not CONFIG.HITBOX_ON then on = false end
    if on and S.t < (S.hbOffT or -1) then on = false end
    local top = on and melonTop() or nil
    if on and not top then on = false end
    for i, name in ipairs(CONFIG.HITBOX_INPUTS or {}) do
        local id = devId(name)
        local box = CONFIG.HITBOX_BOXES[i]
        local H = HB[i]
        if id and box and (not H or H.id ~= id) then
            local e = Entity(id)
            if isValid(e) then
                H = { id = id, e = e }
                HB[i] = H
                S.own[id] = true
                local r = call(e, "getRootId") or call(e, "getRoot")
                if type(r) == "number" then S.own[r] = true end
                pcall(e.setCollisionEnabled, e, 0); H.on = false
                if e.setVisible then pcall(e.setVisible, e, 0) end
                SF.set(e, "setColor", 1, 1, 1, 0)
                pcall(e.freeze, e, 1)
                if e.setGravityScale then SF.set(e, "setGravityScale", 0) end
                if e.setDraggable then pcall(e.setDraggable, e, 0) end
                local bw, bh = call(e, "getBaseSize")
                local u = skinU()
                if type(bw) == "number" and bw > 0 and type(bh) == "number" and bh > 0 then
                    local sx, sy = box.w * u / bw, box.h * u / bh
                    if sx > 0.01 and sx < 50 and sy > 0.01 and sy < 50 then SF.scale(e, sx, sy) end
                end
            end
        end
        if H and isValid(H.e) then
            local want = on
            local X, Y
            if want then
                local u = skinU()
                X, Y = rigPoint(box.x - 22 * (S.flinch or 0), box.y)
                Y = Y + (S.bob or 0)
                -- keep its bottom above the melon's top; if that lifts it too far from his chest, switch it off
                local need = top + CONFIG.HITBOX_CLEAR + box.h * u * 0.5
                if Y < need then
                    if need - Y > CONFIG.HITBOX_MAX_LIFT then want = false else Y = need end
                end
                if X ~= X or Y ~= Y or abs(X) > 1e5 or abs(Y) > 1e5 then want = false end
            end
            if want then
                -- move it first, then switch collision on, so it is never solid inside the melon
                if not H.x or abs(X - H.x) > 0.01 or abs(Y - H.y) > 0.01 then
                    H.x, H.y = X, Y
                    SF.set(H.e, "setPosition", X, Y)
                    SF.set(H.e, "setAngle", 0)
                end
                if not H.on then H.on = true; pcall(H.e.setCollisionEnabled, H.e, 1) end
            elseif H.on ~= false then
                H.on = false; pcall(H.e.setCollisionEnabled, H.e, 0)
            end
        end
    end
end
-- the block is part of him: it goes when the chip goes
local function hitboxRelease()
    for i, H in pairs(HB) do
        if H and isValid(H.e) then pcall(H.e.delete, H.e) end
        HB[i] = nil
    end
end

-- crash test: the systems come on in stages, and a row of roaches above him shows the stage
-- 1 melon and scanning | 2 body and transformation | 3 sound | 4 camera shake
-- 5 effects (aura, smoke, trail, roaches, drops, speech) | 6 tracking and auto mode | 7 buttons and joystick
local function diagStep(have)
    if not CONFIG.DIAG_STAGES or not have then return end
    if not S.stage then S.stage, S.diagT = 1, S.t; log("[Roach] TEST stage 1: melon and scanning") end
    if S.stage < 9 and not S.tf and S.t - S.diagT >= CONFIG.DIAG_STEP then
        S.stage, S.diagT = S.stage + 1, S.t
        local names = { "", "body and transformation", "sound", "camera shake", "effects", "tracking (no walking)",
                        "auto walking", "swarms, stabs and melting", "buttons and joystick" }
        log("[Roach] TEST stage " .. S.stage .. ": " .. names[S.stage])
    end
    S.diagC = S.diagC or {}
    while #S.diagC < 9 do
        local c = take("roach"); if not c then break end
        S.diagC[#S.diagC + 1] = c
    end
    local x, y = getPos(S.melon.core)
    if not x then return end
    for i = 1, #S.diagC do
        local c = S.diagC[i]
        -- a row of roaches beside his body: one per stage reached
        if i <= S.stage then sprDraw(c, x + 1.6 + i * 0.42, y + 0.6, 0, 0.42, 0.21, 1) else sprHide(c) end
    end
end
local function tick()
    local t = now()
    local prev = S.t
    if t then S.t = t else S.t = S.t + 0.033 end
    S.dt = clamp(S.t - prev, 0.001, 0.1)
    if not S.key then S.key = tostring(math.random(1, 1e9)) .. "@" .. tostring(S.t) end
    S.frame = S.frame + 1
    S.busy = (S.tf ~= nil) or (#S.roaches + #S.drops > 16)
    local every = max(1, CONFIG.HEAVY_EVERY)
    local heavy = (S.frame % every) == 0
    local heavy2 = (S.frame % every) == ((every > 1) and 1 or 0)
    if heavy then scanStep(); adoptSkin(); adoptSay(); refreshClaims(); if on(6) then lifeStep() end; registerEmperor() end
    local have = ensureMelon()
    diagStep(have)
    if on(9) then readButtons() end
    if have and on(2) then
        local emperor = (S.form == "emperor") and not S.tf
        if emperor and on(9) then controlStep(); airStep() else S.air = nil end
        updateFacing()
        frame()
        tfAutoStart()
        if CONFIG.STEP_LEGS and (S.form == "emperor" or S.tf) then legPose(S.dt) end
        S.flinch = max(0, S.flinch - S.dt * 3)
        S.hurt = max(0, S.hurt - S.dt * 1.6)
        rigPose()
        updateStab()
        skinDraw()
        safetyStep()
        hitboxStep(S.form == "emperor" and not S.tf)
        if emperor and on(9) then tapStep() end
        if on(5) then talkStep() end
        tfStep(S.dt)
        if on(4) then shakeStep() end
        if S.form == "emperor" and on(5) then auraStep(S.dt) else auraHide() end
        if on(5) then updateDust(S.dt) end
        if heavy2 and on(5) then
            -- 60 roaches are moved 30 times a second, on the ticks between the looking-around ticks
            updateRoaches(S.t - (S.lastRoachT or S.t))
            S.lastRoachT = S.t
            updateClouds(); updatePoison()
            updateTrail(S.t - (S.lastTrailT or S.t))
            S.lastTrailT = S.t
        end
        if heavy and on(6) then
            if emperor and on(7) then autoStep() end
            if emperor and on(7) then
                watchStep()
                if S.frame % 8 == 0 then hurtStep() end
            end
            if S.frame % 60 == 0 then pruneDissolve() end
            -- idle chatter while it hunts
            if emperor and on(7) and S.auto and not S.talk.cur and S.t >= S.talk.nextT then
                S.talk.nextT = S.t + CONFIG.CHATTER[1] + math.random() * (CONFIG.CHATTER[2] - CONFIG.CHATTER[1])
                local opts = {}
                for _, n in ipairs(CONFIG.SAY_LINES) do if n ~= S.talk.last then opts[#opts + 1] = n end end
                if #opts > 0 then say(opts[math.random(1, #opts)]) end
            end
        end
        if on(5) then updateDrops(S.dt) end
    elseif have then
        -- crash test, stage 1: just the melon
    else
        auraHide()
        hitboxStep(false)
        for i = 1, #S.dust do give(S.dust[i].c) end
        S.dust = {}
    end
    if on(3) then updateSound() end
    if type(outputs) == "table" and type(outputs.string) == "table" and S.t >= (S.statusT or -1) then
        S.statusT = S.t + 0.5
        pcall(function()
            local n = 0; for _ in pairs(S.poisoned) do n = n + 1 end
            S.status = ((S.form == "melon" and not S.tf) and "MELON | " or (S.tf and "TRANSFORMING | " or ""))
                .. (S.auto and "AUTO" or "manual") .. " | tracking " .. S.tracked .. " | roaches out " .. #S.roaches
                .. " | infested " .. n .. " | melted " .. S.melted .. (S.stab and " | STAB" or "")
            outputs.string.status = S.status
            outputs.num.infested = n
            outputs.num.tracked = S.tracked
        end)
    end
end

function OnInit() log("[Roach] Roach Emperor chip loaded") end
function OnTick()
    local ok, err = pcall(tick)
    if not ok then reportError("OnTick", err, S.t) end
end
function OnDestroy()
    for rid, P in pairs(S.poisoned) do
        for i = 1, #P.parts do local c = P.cols[i]; SF.set(P.parts[i], "setColor", c[1], c[2], c[3], 1) end
    end
    skinRelease()
    pcall(hitboxRelease)
    if S.shake then SF.cam(S.shake.x, S.shake.y) end
    if S.melon then pcall(function() local r = Entity(S.melon.rootId); r:delete() end) end
    for i = 1, #S.allCar do
        local c = S.allCar[i]
        pcall(sprHide, c)
        if c.homeOrd then pcall(c.e.setSortingLayer, c.e, c.homeLayer or "Default", c.homeOrd) end
    end
    local cl = claims()
    for i = 1, #S.allCar do cl[S.allCar[i].e._id] = nil end
    for v = 1, 3 do mact(devId(VOICE_INPUTS[v]), false) end
end
