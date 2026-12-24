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

@BODY@
